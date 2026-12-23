# Bunina Lab bulk RNA-seq pipeline (paired-end)

This pipeline takes paired-end RNA-seq FASTQ files as input and returns sorted BAMs, bigwig
tracks and a gene-level count matrix. It was built with Snakemake, and it runs on SLURM.

## What it does

Seven steps. Snakemake submits them as SLURM jobs and runs in parallel wherever the
dependency graph allows.

| | step | tool |
|---|---|---|
| 1 | adapter trimming | Trimmomatic |
| 2 | quality control | FastQC |
| 3 | alignment | STAR |
| 4 | sorting and indexing | samtools |
| 5 | bigwig tracks | deeptools `bamCoverage` |
| 6 | read counting | featureCounts (subread) |
| 7 | cleanup of intermediates | |

You edit one file, `modify_this.sh`. Everything else, including `config.yaml`, `params.sh`
and the SLURM submission script, is rewritten from it.

Results land in `4.Postalignment/`: a sorted BAM and index per sample, a bigwig for genome
browsers, and `{sample}_counts.txt`. The trimming and alignment directories are deleted once
the run finishes, because the intermediates are large and reproducible from what remains.

## Before the first run

Check the raw data before doing anything else:

```bash
bash verify_md5.sh /path/to/raw/sequencing/folder
```

It checks every FASTQ against the facility's `.md5` file and writes a pass/fail log. If
anything fails, stop and send that log to the facility rather than proceeding. The script
never modifies the sequencing folder.

## Quick start

```bash
cp -rP <this folder> /your/destination/
cd /your/destination/<this folder>
nano modify_this.sh    # input_dir, sample IDs, email, strandedness
bash modify_this.sh    # dryRun=true: prints the plan, submits nothing
```

Read the printed plan, set `dryRun=false`, and run it again.

FASTQ files must be named `{SAMPLE_ID}_R1.fastq.gz` and `{SAMPLE_ID}_R2.fastq.gz`. If your
samples were sequenced across several lanes, `merge_the_input_files.sh` merges and renames
them first.

The parameter worth checking before every run is `strand` for featureCounts: 2 for reversely
stranded, which covers TruSeq dUTP and most protocols, 1 for stranded, 0 for unstranded.
Getting it wrong produces a count matrix that looks fine and is mostly empty.

## Requirements

SLURM, Java for the Trimmomatic JAR, and one shared conda environment holding
snakemake 7.7.0, STAR 2.7.8a, samtools 1.19, deeptools 3.5.5, subread 2.0.3,
trimmomatic 0.39 and fastqc 0.11.9. Paths are in `README.txt` and
`INSTALL_CONDA_ENV.txt`.

## Limits

hg38 by default. Other genomes need `STARGENOMELOC` and `GTF` repointed in `modify_this.sh`.

Paired-end only.

`test_data/` and `human_refs/` are symlinks to files held outside the folder, the eight
example FASTQs and the STAR index and GTF. They are not in the repository, so a fresh clone
cannot run the bundled test until those paths are supplied.

## Credit

Builds on Trimmomatic, FastQC, STAR, samtools, deeptools and subread. Please cite them.
