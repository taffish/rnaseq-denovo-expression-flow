rnaseq-denovo-expression-flow 0.1.0-r1

Purpose:
  Quantify RNA-seq FASTQ samples against an assembled de novo transcriptome,
  then write Salmon quant.sf files, transcript-level count/TPM matrices,
  optional pseudo-gene/gene matrices, MultiQC reports, logs, commands,
  versions, methods, and a manifest.

Flow family role:
  This is a TAFFISH RNA-seq subflow. It follows rnaseq-denovo-assembly-flow
  and replaces the Salmon quantification role of rnaseq-expression-flow when
  no reference genome or annotation is available.

Usage:
  taf-rnaseq-denovo-expression-flow \
    --samples samples.tsv \
    --transcripts denovo-assembly-out/03_results/transcripts/assembled_transcripts.filtered.fa \
    --outdir denovo-expression-out \
    [options]

Required inputs:
  --samples PATH
      Tab-delimited FASTQ sample table. Required columns are sample_id and
      read1. Optional read2 enables paired-end mode. Relative read paths are
      resolved relative to the sample table.

  --transcripts PATH
      Assembled transcript FASTA, normally from:
      denovo-assembly-out/03_results/transcripts/assembled_transcripts.filtered.fa

Required output:
  --outdir PATH, -o PATH
      Output directory. The flow refuses to run if PATH already exists unless
      --force is used.

Common options:
  --threads N, -t N
      Threads for FastQC, fastp, Salmon, SeqKit, and MultiQC. Default: 2.

  --library-type TYPE
      Salmon library type. Default: A.

  --quantifier salmon
      Quantifier selection. r1 accepts only salmon.

  --kmer N
      Salmon index k-mer length. Default: 31. Tiny tests may use 15.

  --trim
      Run fastp first and quantify cleaned FASTQ files.

  --skip-fastqc
      Skip raw FASTQ FastQC.

  --min-assigned-frags N
      Salmon --minAssignedFrags value. Default: 10.

  --tx2gene PATH
      Optional transcript-to-gene table with tx_id or transcript_id plus
      gene_id columns. Generates gene_counts.tsv and gene_tpm.tsv.

  --cluster-map PATH
      Optional transcript cluster table with tx_id or transcript_id plus
      cluster_id columns. Generates pseudo-gene gene_counts.tsv and
      gene_tpm.tsv. Do not use together with --tx2gene.

  --force
      Replace the standard rnaseq-denovo-expression-flow output files inside
      an existing output directory.

Sample table examples:
  Single-end:
    sample_id<TAB>read1<TAB>condition
    WT_01<TAB>reads/WT_01.fq.gz<TAB>WT
    KO_01<TAB>reads/KO_01.fq.gz<TAB>KO

  Paired-end:
    sample_id<TAB>read1<TAB>read2<TAB>condition
    WT_01<TAB>reads/WT_R1.fq.gz<TAB>reads/WT_R2.fq.gz<TAB>WT
    KO_01<TAB>reads/KO_R1.fq.gz<TAB>reads/KO_R2.fq.gz<TAB>KO

Output tree:
  <outdir>/00_inputs/samples.tsv
  <outdir>/00_inputs/samples.normalized.tsv
  <outdir>/00_inputs/input_files.tsv
  <outdir>/00_inputs/transcripts.fa
  <outdir>/00_inputs/tx2gene.tsv or cluster_map.tsv
  <outdir>/01_logs/flow.log
  <outdir>/01_logs/steps/
  <outdir>/02_intermediate/salmon_index/
  <outdir>/02_intermediate/trimmed/
  <outdir>/03_results/salmon/<sample>/quant.sf
  <outdir>/03_results/matrices/transcript_counts.tsv
  <outdir>/03_results/matrices/transcript_tpm.tsv
  <outdir>/03_results/matrices/gene_counts.tsv
  <outdir>/03_results/matrices/gene_tpm.tsv
  <outdir>/04_reports/quant_files.tsv
  <outdir>/04_reports/expression_summary.tsv
  <outdir>/04_reports/matrix_semantics.tsv
  <outdir>/04_reports/transcript_stats.tsv
  <outdir>/04_reports/multiqc_report.html
  <outdir>/04_reports/commands.sh
  <outdir>/04_reports/versions.tsv
  <outdir>/04_reports/methods.txt
  <outdir>/04_reports/flow_summary.tsv
  <outdir>/run.manifest.json

Downstream:
  rnaseq-de-flow can use transcript-level counts:
    --counts denovo-expression-out/03_results/matrices/transcript_counts.tsv
    --gene-column transcript_id

  If --tx2gene or --cluster-map was provided, rnaseq-de-flow can also use:
    --counts denovo-expression-out/03_results/matrices/gene_counts.tsv

Dependencies:
  taf-fastqc 0.12.1-r1
  taf-fastp 1.3.3-r3
  taf-salmon 1.11.4-r1
  taf-seqkit 2.13.0-r2
  taf-multiqc 1.35-r2

Boundaries:
  r1 does not assemble transcripts, predict ORFs, assign functional
  annotations, run differential expression, or perform enrichment. The primary
  matrices are transcript-level. gene_counts.tsv is generated only when an
  explicit tx2gene or cluster map is provided, and may represent pseudo-gene
  clusters rather than known reference genes.

Detailed manuals:
  https://github.com/taffish/rnaseq-denovo-expression-flow

Wrapper options:
  -h, --help       Show this help.
  -v, --version    Show package and command version.
  --compile        Print generated shell code instead of running it.
