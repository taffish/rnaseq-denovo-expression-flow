# rnaseq-denovo-expression-flow

`rnaseq-denovo-expression-flow` is the second subflow in the TAFFISH de novo
RNA-seq route. It takes FASTQ samples plus an assembled transcriptome FASTA,
builds a local Salmon index, quantifies each sample, and writes transcript-level
count/TPM matrices.

The default r1 result is transcript-level. Gene-level or pseudo-gene-level
matrices are generated only when the user provides an explicit `tx2gene.tsv` or
transcript cluster map.

Package identity:

- name: `rnaseq-denovo-expression-flow`
- command: `taf-rnaseq-denovo-expression-flow`
- kind: `flow`
- version: `0.2.0-r1`
- license: Apache-2.0
- repository: https://github.com/taffish/rnaseq-denovo-expression-flow

## Flow Position

In the reference route, `rnaseq-expression-flow` quantifies reads against a
reference-derived Salmon index and summarizes known transcript/gene features.
In the de novo route, the reference-derived transcriptome does not exist.
`rnaseq-denovo-assembly-flow` first creates the assembled transcript FASTA, and
this flow turns that FASTA into expression matrices.

```text
samples.tsv + assembled_transcripts.filtered.fa
-> Salmon index
-> Salmon quant
-> transcript_counts.tsv / transcript_tpm.tsv
-> optional gene_counts.tsv / gene_tpm.tsv
-> MultiQC / provenance
```

## Scope

0.2 supports:

- assembled transcript FASTA input from `rnaseq-denovo-assembly-flow`
- single-end or paired-end FASTQ sample tables
- transcript-level Salmon index and quantification
- optional raw FastQC
- optional fastp trimming
- transcript count and TPM matrices
- optional gene/pseudo-gene aggregation from `tx2gene.tsv` or cluster maps
- MultiQC and standard TAFFISH provenance files
- optional expert `@:` passthrough slots for each biological tool call

0.2 does not assemble transcripts, assign biological functions, run DE,
perform enrichment, or infer transcript-to-gene relationships by itself.

## Dependencies

- `taf-fastqc = 0.12.1-r1`
- `taf-fastp = 1.3.3-r3`
- `taf-salmon = 1.11.4-r1`
- `taf-seqkit = 2.13.0-r2`
- `taf-multiqc = 1.35-r2`

## Input Formats

Minimal single-end `samples.tsv`:

```text
sample_id	read1	condition
WT_01	reads/WT_01.fq.gz	WT
KO_01	reads/KO_01.fq.gz	KO
```

Minimal paired-end `samples.tsv`:

```text
sample_id	read1	read2	condition
WT_01	reads/WT_01_R1.fq.gz	reads/WT_01_R2.fq.gz	WT
KO_01	reads/KO_01_R1.fq.gz	reads/KO_01_R2.fq.gz	KO
```

Rules:

- `sample_id` must be unique and use only letters, numbers, dots, underscores,
  and hyphens.
- Relative FASTQ paths are resolved relative to `samples.tsv`.
- `--transcripts` should usually be
  `denovo-assembly-out/03_results/transcripts/assembled_transcripts.filtered.fa`.
- `--tx2gene` and `--cluster-map` are optional and mutually exclusive.

`tx2gene.tsv` format:

```text
tx_id	gene_id
TRINITY_DN1_c0_g1_i1	GENE_OR_CLUSTER_1
```

`cluster_map.tsv` format:

```text
transcript_id	cluster_id
TRINITY_DN1_c0_g1_i1	CLUSTER_1
```

For cluster maps, the output `gene_counts.tsv` uses `gene_id` as a compatibility
column name, but the IDs are pseudo-gene or cluster IDs. Check
`04_reports/matrix_semantics.tsv` before downstream interpretation.

## Usage

Transcript-level default:

```sh
taf-rnaseq-denovo-expression-flow \
  --samples samples.tsv \
  --transcripts denovo-assembly-out/03_results/transcripts/assembled_transcripts.filtered.fa \
  --outdir denovo-expression-out \
  --threads 8 \
  --library-type A
```

With optional trimming:

```sh
taf-rnaseq-denovo-expression-flow \
  --samples samples.tsv \
  --transcripts denovo-assembly-out/03_results/transcripts/assembled_transcripts.filtered.fa \
  --outdir denovo-expression-out \
  --threads 8 \
  --trim
```

With explicit transcript-to-gene mapping:

```sh
taf-rnaseq-denovo-expression-flow \
  --samples samples.tsv \
  --transcripts denovo-assembly-out/03_results/transcripts/assembled_transcripts.filtered.fa \
  --tx2gene tx2gene.tsv \
  --outdir denovo-expression-out \
  --threads 8
```

## Parameters

Required input/output:

- `--samples PATH`: tab-delimited FASTQ sample table.
- `--transcripts PATH`: assembled transcript FASTA.
- `--outdir PATH`, `-o PATH`: output directory. Existing directories are refused
  unless `--force` is used.

Common controls:

- `--threads N`, `-t N`: threads for FastQC, fastp, Salmon, and MultiQC.
  Default: `2`.
- `--library-type TYPE`: Salmon library type. Default: `A`.
- `--kmer N`: Salmon index k-mer size. Default: `31`.
- `--trim`: run fastp and quantify cleaned FASTQ files.
- `--skip-fastqc`: skip raw FASTQ FastQC.
- `--min-assigned-frags N`: Salmon `--minAssignedFrags`. Default: `10`.
- `--tx2gene PATH`: optional transcript-to-gene table.
- `--cluster-map PATH`: optional transcript cluster map, mutually exclusive
  with `--tx2gene`.
- `--force`: replace the standard rnaseq-denovo-expression-flow output files.

## Advanced Per-Step Passthrough

Most users should rely on the stable parameters above. `0.2.0-r1` also exposes
optional `@step:` slots for native tool parameters that are not modeled by the
flow. They default to empty and only affect the named call site when explicitly
supplied:

```sh
taf-rnaseq-denovo-expression-flow ... @salmon-denovo-quant-pe-step: --seqBias @:
```

The general syntax is documented in the
[TAFFISH Flow Developer Guide (English)](https://github.com/taffish/taffish-docs/blob/main/en/taf-flow-developer-guide.en.md)
and [TAFFISH Flow 开发者指南（中文）](https://github.com/taffish/taffish-docs/blob/main/zh/taf-flow-developer-guide.cn.md).

| Slot | Native call site |
| --- | --- |
| `@seqkit-transcript-stats-step: ... @:` | `seqkit stats` transcript statistics |
| `@fastqc-pe-step: ... @:` | FastQC for paired-end FASTQ |
| `@fastqc-se-step: ... @:` | FastQC for single-end FASTQ |
| `@fastp-pe-step: ... @:` | fastp paired-end trimming |
| `@fastp-se-step: ... @:` | fastp single-end trimming |
| `@salmon-denovo-index-step: ... @:` | `salmon index` on assembled transcripts |
| `@salmon-denovo-quant-pe-step: ... @:` | `salmon quant` for paired-end samples |
| `@salmon-denovo-quant-se-step: ... @:` | `salmon quant` for single-end samples |
| `@salmon-denovo-quantmerge-counts-step: ... @:` | `salmon quantmerge` for NumReads |
| `@salmon-denovo-quantmerge-tpm-step: ... @:` | `salmon quantmerge` for TPM |
| `@multiqc-step: ... @:` | MultiQC report generation |

## Output Layout

```text
denovo-expression-out/
  00_inputs/
    samples.tsv
    samples.normalized.tsv
    input_files.tsv
    transcripts.fa
    tx2gene.tsv or cluster_map.tsv
  01_logs/
    flow.log
    steps/
  02_intermediate/
    salmon_index/
    trimmed/
  03_results/
    salmon/
      <sample>/quant.sf
    matrices/
      transcript_counts.tsv
      transcript_tpm.tsv
      gene_counts.tsv
      gene_tpm.tsv
  04_reports/
    quant_files.tsv
    expression_summary.tsv
    matrix_semantics.tsv
    mapping_summary.tsv
    transcript_stats.tsv
    multiqc_report.html
    commands.sh
    versions.tsv
    methods.txt
    flow_summary.tsv
  run.manifest.json
```

Main matrices:

- `transcript_counts.tsv`: Salmon `NumReads` merged by assembled transcript.
- `transcript_tpm.tsv`: Salmon TPM merged by assembled transcript.
- `gene_counts.tsv`: optional sum over `tx2gene` or cluster map.
- `gene_tpm.tsv`: optional sum over `tx2gene` or cluster map.

## Downstream

Transcript-level DE can use:

```text
rnaseq-de-flow \
  --counts denovo-expression-out/03_results/matrices/transcript_counts.tsv \
  --gene-column transcript_id \
  ...
```

Pseudo-gene/gene-level DE can use `gene_counts.tsv` only when a stable mapping
was provided. The mapping source should be reported together with the DE result.

## Data Flow and Contracts

1. Validate FASTQ samples, transcript FASTA, and optional mapping tables.
2. Compute transcript FASTA statistics.
3. Run raw FastQC unless `--skip-fastqc` is set.
4. Optionally trim reads with fastp.
5. Build a local Salmon index from assembled transcripts.
6. Quantify each sample with Salmon.
7. Merge transcript-level counts and TPM with `salmon quantmerge`.
8. Optionally aggregate transcript matrices to gene or cluster level.
9. Write MultiQC, commands, versions, methods, summary, and manifest files.

## Resource Notes

This flow is usually lighter than de novo assembly. The main resource drivers are
FASTQ size, sample count, transcriptome size, and Salmon thread count. Very short
or fragmented test transcriptomes may need a smaller `--kmer`, while real
transcriptomes normally use the default.

Gene-level outputs are only as meaningful as the supplied `tx2gene.tsv` or
cluster map. Without a mapping, downstream analysis should treat transcript IDs
as the feature IDs.

## Boundaries

- This flow does not assemble transcripts. Use `rnaseq-denovo-assembly-flow`.
- This flow does not predict ORFs or assign functions. Use
  `rnaseq-denovo-annotation-flow`.
- This flow does not do DE or enrichment.
- De novo transcript IDs are assembled transcript features, not known reference
  gene identifiers.
- Gene-level outputs are optional and depend entirely on the user-provided
  mapping or clustering.
- The flow does not download transcriptomes, annotations, protein databases,
  gene sets, or other external resources at runtime.

## Troubleshooting

- If Salmon reports too few assigned fragments, check library type, transcript
  FASTA quality, and whether the assembled transcriptome is too small for the
  reads.
- If `gene_counts.tsv` is absent, provide either `--tx2gene` or `--cluster-map`.
- If downstream DE expects `gene_id`, verify `04_reports/matrix_semantics.tsv`
  before interpreting cluster IDs as biological genes.

## Testing

Run the lightweight smoke test from the app directory:

```sh
tests/smoke.sh
```

Run the formal yeast-backed test when central RNA-seq test data are available:

```sh
tests/formal.sh
```

## Formal Test Data

The formal test reuses the central yeast SNF2 FASTQ package. It first calls
`rnaseq-denovo-assembly-flow` to create a small assembled transcriptome from a
yeast FASTQ subset, then runs this flow against that assembled FASTA. No yeast
genome FASTA or GFF3 annotation is passed to the de novo expression flow.

This is an engineering validation of execution and output contracts, not a claim
that de novo assembly is biologically preferable for yeast.

## License and Citation

TAFFISH app packaging: Apache-2.0.

Upstream software keeps its own license terms. See the dependency app records
for FastQC, fastp, Salmon, SeqKit, and MultiQC license details.
