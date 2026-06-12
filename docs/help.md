rnaseq-denovo-expression-flow 0.2.0-r1

Purpose:
  Quantify RNA-seq FASTQ samples against an assembled de novo transcriptome,
  then write Salmon quant.sf files, transcript-level count/TPM matrices,
  optional pseudo-gene/gene matrices, MultiQC reports, logs, commands,
  versions, methods, and a manifest.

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

Key outputs:
  <outdir>/03_results/salmon/<sample>/quant.sf
      Per-sample Salmon quantification against assembled transcripts.

  <outdir>/03_results/matrices/transcript_counts.tsv
      Transcript-level count matrix.

  <outdir>/03_results/matrices/transcript_tpm.tsv
      Transcript-level TPM matrix.

  <outdir>/03_results/matrices/gene_counts.tsv
      Optional tx2gene or cluster-summed matrix.

  <outdir>/04_reports/matrix_semantics.tsv
      Records whether matrices are transcript-level, gene-level, or cluster-level.

  <outdir>/04_reports/
      quant_files.tsv, expression_summary.tsv, transcript_stats.tsv,
      multiqc_report.html, commands.sh, versions.tsv, methods.txt, and provenance.

Upstream/downstream:
  Upstream:
    rnaseq-denovo-assembly-flow provides assembled_transcripts.filtered.fa.

  Downstream:
    rnaseq-de-flow can use transcript_counts.tsv with --gene-column transcript_id.
    If --tx2gene or --cluster-map was supplied, DE can also use gene_counts.tsv.
    rnaseq-report-flow can collect the de novo expression output directory.

Advanced step passthrough:
  Optional expert slots for native tool parameters. They default to empty
  and are not needed for normal use.

  @seqkit-transcript-stats-step: ... @: seqkit transcript statistics.
  @fastqc-pe-step: ... @: FastQC for paired-end FASTQ.
  @fastqc-se-step: ... @: FastQC for single-end FASTQ.
  @fastp-pe-step: ... @: fastp paired-end trimming.
  @fastp-se-step: ... @: fastp single-end trimming.
  @salmon-denovo-index-step: ... @: salmon index on assembled transcripts.
  @salmon-denovo-quant-pe-step: ... @: salmon quant for paired-end samples.
  @salmon-denovo-quant-se-step: ... @: salmon quant for single-end samples.
  @salmon-denovo-quantmerge-counts-step: ... @: salmon quantmerge NumReads.
  @salmon-denovo-quantmerge-tpm-step: ... @: salmon quantmerge TPM.
  @multiqc-step: ... @: MultiQC report generation.

Sample table examples:
  Single-end:
    sample_id<TAB>read1<TAB>condition
    WT_01<TAB>reads/WT_01.fq.gz<TAB>WT
    KO_01<TAB>reads/KO_01.fq.gz<TAB>KO

  Paired-end:
    sample_id<TAB>read1<TAB>read2<TAB>condition
    WT_01<TAB>reads/WT_R1.fq.gz<TAB>reads/WT_R2.fq.gz<TAB>WT
    KO_01<TAB>reads/KO_R1.fq.gz<TAB>reads/KO_R2.fq.gz<TAB>KO

Boundaries:
  r1 does not assemble transcripts, predict ORFs, assign functional
  annotations, run differential expression, or perform enrichment. The primary
  matrices are transcript-level. gene_counts.tsv is generated only when an
  explicit tx2gene or cluster map is provided, and may represent pseudo-gene
  clusters rather than known reference genes.

Detailed documentation:
  https://github.com/taffish/rnaseq-denovo-expression-flow

Wrapper options:
  -h, --help       Show this help.
  -v, --version    Show package and command version.
  --compile        Print generated shell code instead of running it.
