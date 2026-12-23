#######################################
# Bunina Lab Bulk RNA-seq Pipeline    #
# Paired-End Mode                     #
#######################################

========================================
OVERVIEW
========================================
This pipeline processes paired-end bulk RNA-seq FASTQ files through the following steps:

  1. Adapter trimming        (Trimmomatic)
  2. Quality control         (FastQC)
  3. Alignment to genome     (STAR)
  4. Sorting and indexing    (samtools)
  5. Bigwig generation       (bamCoverage / deeptools)
  6. Read counting           (featureCounts / subread)
  7. Cleanup of intermediates

All steps are submitted as SLURM jobs and run in parallel where possible.

========================================
REQUIREMENTS
========================================
1. SLURM workload manager (HPC cluster)
2. Java (system-level, used by Trimmomatic JAR)
   Check with: java -version
3. Conda environment with all required tools.
   Default environment: /fast/AG_Bunina/software_2/conda_envs/rnaseq_env
   Tools included: snakemake=7.7.0, STAR=2.7.8a, samtools=1.19,
                   deeptools=3.5.5, subread=2.0.3, trimmomatic=0.39, fastqc=0.11.9
   To create the environment, see the lab documentation.

========================================
STEP 0 — VERIFY RAW DATA INTEGRITY (BEFORE ANYTHING ELSE)
========================================
Before merging or running the pipeline, verify that all raw FASTQ files
were received intact from the sequencing facility using their provided
MD5 checksum files.

Run from within the pipeline folder:

    bash verify_md5.sh /path/to/raw/sequencing/folder

Example:
    cd /fast/AG_Bunina/snakemake_pipelines/bunina_lab_rna
    bash verify_md5.sh /fast/AG_Bunina/Sequencing_results/250411_LH00253_0232_A22MVYMLT4_A5042_FASTQ

The script will check every FASTQ file against its .md5 checksum and
produce a log file in the pipeline folder with a full pass/fail report.

    - ALL OK              → safe to proceed to merging and the pipeline.
    - FAILURES DETECTED   → do NOT proceed. Contact the sequencing facility
                            and provide the log file.

Note: the raw sequencing folder is never modified by this script.

========================================
QUICK START
========================================
1. Copy the pipeline folder to your desired location:
      cp -rP /fast/AG_Bunina/snakemake_pipelines/bunina_lab_rnaseq_conda /your/destination/

2. Change into the pipeline directory:
      cd /your/destination/bunina_lab_rnaseq_conda

3. Copy or symlink your FASTQ files into the test_data/ folder,
   OR set input_dir in modify_this.sh to your FASTQ directory.

4. Open modify_this.sh and set your parameters:
      vim modify_this.sh

5. Always do a dry run first:
      Set dryRun=true in modify_this.sh, then run:
      bash modify_this.sh

6. If the dry run looks correct, set dryRun=false and run:
      bash modify_this.sh

========================================
FILE STRUCTURE
========================================
bunina_lab_rnaseq_conda/
├── modify_this.sh          <- THE ONLY FILE YOU NEED TO EDIT
├── Snakefile_PE.sh         <- Pipeline workflow logic (do not edit)
├── config.yaml             <- Pipeline configuration (auto-updated by modify_this.sh)
├── params.sh               <- Runtime parameters (auto-updated by modify_this.sh)
├── runSnakefile.sh         <- SLURM submission script (auto-updated by modify_this.sh)
├── runSnakemakeWrapper.sh  <- Snakemake execution wrapper (do not edit)
├── cluster_resource.yaml   <- SLURM resource specifications per rule (do not edit)
├── human_refs/             <- Symlinks to reference files (genome index, GTF)
├── test_data/              <- Symlinks to example FASTQ files for testing
└── README.txt              <- This file

========================================
SAMPLE NAMING CONVENTION
========================================
FASTQ files must follow this naming pattern:
   {SAMPLE_ID}_R1.fastq.gz
   {SAMPLE_ID}_R2.fastq.gz

Examples:
   S01_R1.fastq.gz   S01_R2.fastq.gz
   D19_R1.fastq.gz   D19_R2.fastq.gz

If your files come from multiple sequencing lanes, use the provided
merge_the_input_files.sh script to merge and rename them first.

========================================
PARAMETERS (modify_this.sh)
========================================
Only edit modify_this.sh. Parameters are grouped into three sections:

--- ALWAYS CHANGE ---
  dryRun       Set to true for a test run (recommended first), false for real run.
  input_dir    Path to the folder containing your FASTQ files.
  samples      List of sample IDs matching your FASTQ file prefixes.
               Example: samples=(S01 S02 S03)
  email        Your email address for SLURM job notifications.

--- CHANGE IF NEEDED ---
  outdir          Output directory (default: test_snakemake_out/ inside pipeline folder)
  nCores          Maximum concurrent SLURM jobs (default: 8)
  conda_rna_env   Path to the conda environment (default: shared lab environment)
  STARGENOMELOC   Path to STAR genome index (default: hg38 in human_refs/)
  GTF             Path to GTF annotation file (default: hg38 Ensembl 107 in human_refs/)
  strand          Strand-specificity for featureCounts:
                  2 = reversely stranded (TruSeq dUTP, most common)
                  1 = stranded
                  0 = unstranded

--- DO NOT CHANGE ---
  All tool paths are derived automatically from conda_rna_env.

========================================
OUTPUT STRUCTURE
========================================
outdir/
├── 1.Trimming/             <- Trimmed FASTQ files (removed after pipeline completes)
├── 2.FastQC/               <- FastQC reports (.html and .zip) for each sample
├── 3.ALIGN/                <- STAR alignment BAM files (removed after pipeline completes)
├── 4.Postalignment/        <- Final outputs:
│   ├── {sample}.sorted.bam     sorted BAM file
│   ├── {sample}.sorted.bam.bai BAM index
│   ├── {sample}.sorted.bw      bigwig file for genome browser
│   └── {sample}_counts.txt     gene-level read counts
└── Logs_and_Benchmarks/    <- Log files for all pipeline steps

Note: Trimming (1.Trimming) and alignment (3.ALIGN) directories are automatically
removed after the pipeline completes to save disk space.

========================================
NOTES
========================================
- Always run a dry run (dryRun=true) before the real run to check that all
  paths and sample names are correctly resolved.
- Reference files in human_refs/ and FASTQ files in test_data/ are symlinks.
  The original files are protected and will not be affected if this folder is deleted.
- The pipeline is designed for hg38 (GRCh38) by default. For other genomes,
  update STARGENOMELOC and GTF in modify_this.sh.
- For questions or issues, contact: yusufenes.kazci@mdc-berlin.de
