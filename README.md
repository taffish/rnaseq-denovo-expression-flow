# rnaseq-denovo-expression-flow

`rnaseq-denovo-expression-flow` is the second subflow in the TAFFISH de novo
RNA-seq route. It takes FASTQ samples plus an assembled transcriptome FASTA,
builds a local Salmon index, quantifies each sample, and writes transcript-level
count/TPM matrices.

The default r1 result is transcript-level. Gene-level or pseudo-gene-level
matrices are generated only when the user provides an explicit `tx2gene.tsv` or
transcript cluster map.

## Why this flow exists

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

## Inputs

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

## Outputs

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

## Formal test data

The formal test reuses the central yeast SNF2 FASTQ package. It first calls
`rnaseq-denovo-assembly-flow` to create a small assembled transcriptome from a
yeast FASTQ subset, then runs this flow against that assembled FASTA. No yeast
genome FASTA or GFF3 annotation is passed to the de novo expression flow.

This is an engineering validation of execution and output contracts, not a claim
that de novo assembly is biologically preferable for yeast.

## Dependencies

- `taf-fastqc = 0.12.1-r1`
- `taf-fastp = 1.3.3-r3`
- `taf-salmon = 1.11.4-r1`
- `taf-seqkit = 2.13.0-r2`
- `taf-multiqc = 1.35-r2`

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

## License

TAFFISH app packaging: Apache-2.0.

Upstream software keeps its own license terms. See the dependency app records
for FastQC, fastp, Salmon, SeqKit, and MultiQC license details.
