#!/bin/sh
set -eu

script_dir=$(CDPATH= cd "$(dirname "$0")" && pwd)
project_dir=$(CDPATH= cd "$script_dir/.." && pwd)
bio_apps_dir=$(CDPATH= cd "$project_dir/../../../.." && pwd)
rnaseq_root=$(CDPATH= cd "$project_dir/../.." && pwd)
assembly_flow_dir="$rnaseq_root/subflows/rnaseq-denovo-assembly-flow"
default_data_root=$(CDPATH= cd "$rnaseq_root/test-data/yeast/data/03_results" 2>/dev/null && pwd || printf '%s\n' "$rnaseq_root/test-data/yeast/data/03_results")
data_root=${TAFFISH_RNASEQ_TESTDATA:-$default_data_root}

for target_dir in \
    "$bio_apps_dir/tools/fastqc/target" \
    "$bio_apps_dir/tools/fastp/target" \
    "$bio_apps_dir/tools/multiqc/target" \
    "$bio_apps_dir/tools/salmon/target" \
    "$bio_apps_dir/tools/seqkit/target" \
    "$bio_apps_dir/tools/trinity/target" \
    "$bio_apps_dir/tools/spades/target" \
    "$bio_apps_dir/tools/busco/target" \
    "$assembly_flow_dir/target"
do
    if [ -d "$target_dir" ]; then
        PATH="$target_dir:$PATH"
    fi
done
export PATH

TAFFISH_CONTAINER_BACKEND=${TAFFISH_CONTAINER_BACKEND:-podman}
export TAFFISH_CONTAINER_BACKEND
TAF_HISTORY_MODE=${TAF_HISTORY_MODE:-off}
export TAF_HISTORY_MODE

skip_formal() {
    echo "formal: skipped: $*" >&2
    exit 0
}

if [ ! -d "$data_root" ]; then
    skip_formal "RNA-seq formal data root not found: $data_root"
fi

wt_fastq="$data_root/yeast-snf2-fastq-mini-v1/reads/WT_01.fq.gz"
ko_fastq="$data_root/yeast-snf2-fastq-mini-v1/reads/SNF2KO_01.fq.gz"

[ -s "$wt_fastq" ] || skip_formal "missing yeast WT FASTQ: $wt_fastq"
[ -s "$ko_fastq" ] || skip_formal "missing yeast SNF2KO FASTQ: $ko_fastq"

if ! command -v taf >/dev/null 2>&1; then
    echo "formal: taf command not found in PATH." >&2
    exit 127
fi

for dep in \
    taf-fastqc-v0.12.1-r1 \
    taf-fastp-v1.3.3-r3 \
    taf-multiqc-v1.35-r2 \
    taf-salmon-v1.11.4-r1 \
    taf-seqkit-v2.13.0-r2 \
    taf-trinity-v2.15.2-r2 \
    taf-spades-v4.2.0-r1 \
    taf-busco-v6.0.0-r2
do
    if ! command -v "$dep" >/dev/null 2>&1; then
        echo "formal: dependency wrapper not found in PATH: $dep" >&2
        exit 127
    fi
done

tmpdir=$(mktemp -d "$project_dir/.taf-formal.XXXXXX")
cleanup() {
    cd "$project_dir" 2>/dev/null || :
    rm -rf "$tmpdir"
}
trap cleanup EXIT INT TERM HUP

echo "[FORMAL] build rnaseq-denovo-assembly-flow"
(
    cd "$assembly_flow_dir"
    taf check
    taf build
)

assembly_flow_cmd="$assembly_flow_dir/target/taf-rnaseq-denovo-assembly-flow-v0.1.0-r1"
if [ ! -x "$assembly_flow_cmd" ]; then
    echo "formal: built assembly flow command is missing or not executable: $assembly_flow_cmd" >&2
    exit 1
fi

cd "$project_dir"

echo "[FORMAL] taf check"
taf check

echo "[FORMAL] taf build"
taf build

flow_cmd="$project_dir/target/taf-rnaseq-denovo-expression-flow-v0.1.0-r1"
if [ ! -x "$flow_cmd" ]; then
    echo "formal: built denovo expression flow command is missing or not executable: $flow_cmd" >&2
    exit 1
fi

run_dir="$tmpdir/run"
mkdir -p "$run_dir/reads"

echo "[FORMAL] prepare yeast FASTQ subset"
gzip -cd "$wt_fastq" | awk 'NR <= 8000 { print }' > "$run_dir/reads/WT_01.fq"
gzip -cd "$ko_fastq" | awk 'NR <= 8000 { print }' > "$run_dir/reads/SNF2KO_01.fq"
test -s "$run_dir/reads/WT_01.fq"
test -s "$run_dir/reads/SNF2KO_01.fq"

formal_samples="$run_dir/samples.tsv"
{
    printf 'sample_id\tread1\tcondition\n'
    printf 'WT_01\treads/WT_01.fq\tWT\n'
    printf 'SNF2KO_01\treads/SNF2KO_01.fq\tsnf2_KO\n'
} > "$formal_samples"

echo "[FORMAL] rnaseq-denovo-assembly-flow yeast FASTQ subset"
(
    cd "$run_dir"
    "$assembly_flow_cmd" \
        --samples "$formal_samples" \
        --outdir denovo-assembly-out \
        --threads 2 \
        --max-memory 2G \
        --min-contig-len 100 \
        --skip-fastqc \
        --no-normalize
)

assembled="$run_dir/denovo-assembly-out/03_results/transcripts/assembled_transcripts.filtered.fa"
test -s "$assembled"

echo "[FORMAL] rnaseq-denovo-expression-flow yeast FASTQ subset"
(
    cd "$run_dir"
    "$flow_cmd" \
        --samples "$formal_samples" \
        --transcripts "$assembled" \
        --outdir denovo-expression-out \
        --threads 2 \
        --library-type A \
        --kmer 15 \
        --skip-fastqc \
        --min-assigned-frags 1
)

out="$run_dir/denovo-expression-out"
test -s "$out/02_intermediate/salmon_index/info.json"
test -s "$out/03_results/salmon/WT_01/quant.sf"
test -s "$out/03_results/salmon/SNF2KO_01/quant.sf"
test -s "$out/03_results/matrices/transcript_counts.tsv"
test -s "$out/03_results/matrices/transcript_tpm.tsv"
test -s "$out/04_reports/quant_files.tsv"
test -s "$out/04_reports/expression_summary.tsv"
test -s "$out/04_reports/matrix_semantics.tsv"
test -s "$out/04_reports/multiqc_report.html"
test -s "$out/04_reports/commands.sh"
test -s "$out/04_reports/versions.tsv"
test -s "$out/04_reports/methods.txt"
test -s "$out/04_reports/flow_summary.tsv"
test -s "$out/run.manifest.json"

test ! -e "$out/03_results/matrices/gene_counts.tsv"
grep -F 'sample_count	2' "$out/04_reports/flow_summary.tsv" >/dev/null
grep -F 'mapping_mode	none' "$out/04_reports/flow_summary.tsv" >/dev/null
grep -F 'transcript_counts	denovo_transcript	transcript_id' "$out/04_reports/matrix_semantics.tsv" >/dev/null
grep -F 'taf-salmon-v1.11.4-r1' "$out/04_reports/commands.sh" >/dev/null
grep -F '"flow": "rnaseq-denovo-expression-flow"' "$out/run.manifest.json" >/dev/null
if command -v python3 >/dev/null 2>&1; then
    python3 -m json.tool "$out/run.manifest.json" >/dev/null
fi

echo "[FORMAL] ok"
