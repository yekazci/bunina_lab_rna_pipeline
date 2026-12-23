#!/bin/bash

##############################################################
# USER-DEFINED PARAMETERS                                    #
# CHANGE THESE PARAMETERS ONLY, NOT EXCEEDING ONE LINE EACH #
##############################################################

# IMPORTANT: Make sure you changed your directory into the pipeline directory !!!

# STRING. Absolute path to the pipeline folder (this folder).
main_dir="${PWD}"  # set to current dir.

# BOOLEAN. Set to true for a dry run first — highly recommended before real run.
dryRun=false

# STRING. Absolute path to the folder containing input FASTQ files.
# Default points to the test_data folder with example symlinks.
input_dir="${main_dir}/test_data"

# LIST. Sample IDs matching FASTQ file prefixes.
# For files R67_R1.fastq.gz, R67_R2.fastq.gz etc., write: samples=(R67 R68)
samples=(R67 R68 R91 R92)

# STRING. Your email address for SLURM job notifications.
email="yusufenes.kazci@mdc-berlin.de"

################################### OPTIONAL ##########################
# Change below only if you have a reason. Defaults are safe for hg38 #
#######################################################################

# STRING. Absolute path to the output directory.
outdir="${main_dir}/test_snakemake_out"

# INTEGER. Maximum number of concurrent jobs submitted to the cluster.
nCores=8

# STRING. Full path to the conda environment containing pipeline tools.
# Update only if you recreate or move the conda environment.
conda_rna_env="/fast/AG_Bunina/software_2/conda_envs/rnaseq_env"

# STRING. Path to STAR genome index directory.
STARGENOMELOC="${main_dir}/human_refs/STAR_index_bp150"

# STRING. Path to GTF annotation file for featureCounts.
GTF="${main_dir}/human_refs/Homo_sapiens.GRCh38.107.chr.gtf"

# INTEGER. Strand-specificity for featureCounts.
# 2 = reversely stranded (TruSeq dUTP), 1 = stranded, 0 = unstranded.
strand=2

############# DO NOT CHANGE BELOW ########################

# Derive tool paths from conda env — user only needs to update conda_rna_env above.
starLoc="${conda_rna_env}/bin/STAR"
samtoolsLoc="${conda_rna_env}/bin/samtools"
bamCoverageLoc="${conda_rna_env}/bin/bamCoverage"
featureCountsLoc="${conda_rna_env}/bin/featureCounts"
trimmomaticLoc="${conda_rna_env}/share/trimmomatic/trimmomatic.jar"
trim_adapt="${conda_rna_env}/share/trimmomatic/adapters/TruSeq3-PE.fa"
fastqc_loc="${conda_rna_env}/bin/fastqc"
snakemakeLoc="${conda_rna_env}/bin/snakemake"

mkdir -p "${outdir}"

# --- Update params.sh ---
second_file="${main_dir}/params.sh"

if grep -q '^dryRun=' "$second_file"; then
  sed -i "s/^dryRun=.*/dryRun=$dryRun/" "$second_file"
else
  echo "dryRun=$dryRun" >> "$second_file"
fi

if grep -q '^nCores=' "$second_file"; then
  sed -i "s|^nCores=.*|nCores=$nCores|" "$second_file"
else
  echo "nCores=$nCores" >> "$second_file"
fi

if grep -q '^snakemakeLoc=' "$second_file"; then
  sed -i "s|^snakemakeLoc=.*|snakemakeLoc=\"$snakemakeLoc\"|" "$second_file"
else
  echo "snakemakeLoc=\"$snakemakeLoc\"" >> "$second_file"
fi

# --- Update runSnakefile.sh ---
third_file="${main_dir}/runSnakefile.sh"

if grep -q '^#SBATCH --mail-user=' "$third_file"; then
  sed -i "s|^#SBATCH --mail-user=.*|#SBATCH --mail-user=$email|" "$third_file"
else
  echo "#SBATCH --mail-user=$email" >> "$third_file"
fi

sed -i "s|^pipeline_dir=.*|pipeline_dir=\"$main_dir\"|" "$third_file"

# --- Update config.yaml ---
config_file="${main_dir}/config.yaml"
temp_file=$(mktemp)

in_samples_block=0

while IFS= read -r line; do

    if [[ $line =~ ^[[:space:]]*input_dir: ]]; then
        echo "  input_dir: \"$input_dir\"" >> "$temp_file"
        continue
    fi

    if [[ $line =~ ^[[:space:]]*outdir: ]]; then
        echo "  outdir: \"$outdir\"" >> "$temp_file"
        continue
    fi

    if [[ $line =~ ^[[:space:]]*trimmomaticLoc[[:space:]]*:[[:space:]]* ]]; then
        echo "  trimmomaticLoc: \"$trimmomaticLoc\"" >> "$temp_file"
        continue
    fi

    if [[ $line =~ ^[[:space:]]*trim_adapt[[:space:]]*:[[:space:]]* ]]; then
        echo "  trim_adapt: \"$trim_adapt\"" >> "$temp_file"
        continue
    fi

    if [[ $line =~ ^fastqc_loc[[:space:]]*:[[:space:]]* ]]; then
        echo "fastqc_loc: \"$fastqc_loc\"" >> "$temp_file"
        continue
    fi

    if [[ $line =~ ^[[:space:]]*starLoc[[:space:]]*:[[:space:]]* ]]; then
        echo "  starLoc: \"$starLoc\"" >> "$temp_file"
        continue
    fi

    if [[ $line =~ ^[[:space:]]*STARGENOMELOC[[:space:]]*:[[:space:]]* ]]; then
        echo "  STARGENOMELOC: \"$STARGENOMELOC\"" >> "$temp_file"
        continue
    fi

    if [[ $line =~ ^[[:space:]]*GTF[[:space:]]*:[[:space:]]* ]]; then
        echo "  GTF: \"$GTF\"" >> "$temp_file"
        continue
    fi

    if [[ $line =~ ^[[:space:]]*strand[[:space:]]*:[[:space:]]* ]]; then
        echo "  strand: $strand" >> "$temp_file"
        continue
    fi

    if [[ $line =~ ^[[:space:]]*featureCountsLoc[[:space:]]*:[[:space:]]* ]]; then
        echo "  featureCountsLoc: \"$featureCountsLoc\"" >> "$temp_file"
        continue
    fi

    if [[ $line =~ ^[[:space:]]*samtoolsLoc[[:space:]]*:[[:space:]]* ]]; then
        echo "  samtoolsLoc: \"$samtoolsLoc\"" >> "$temp_file"
        continue
    fi

    if [[ $line =~ ^[[:space:]]*bamCoverageLoc[[:space:]]*:[[:space:]]* ]]; then
        echo "  bamCoverageLoc: \"$bamCoverageLoc\"" >> "$temp_file"
        continue
    fi

    if [[ $line =~ ^[[:space:]]*samples: ]]; then
        echo -n "samples: [" >> "$temp_file"
        for ((i=0; i<${#samples[@]}; i++)); do
            if (( i > 0 )); then echo -n ", " >> "$temp_file"; fi
            echo -n "${samples[i]}" >> "$temp_file"
        done
        echo "]" >> "$temp_file"
        echo "" >> "$temp_file"
        in_samples_block=1
        continue
    fi

    if [[ $in_samples_block -eq 1 ]]; then
        if [[ $line =~ ^[[:space:]]*[-#] ]]; then
            continue
        elif [[ $line =~ ^[[:space:]]*$ ]]; then
            continue
        elif [[ $line =~ ^[[:alnum:]_]+: ]]; then
            in_samples_block=0
            echo "$line" >> "$temp_file"
        else
            continue
        fi
    else
        echo "$line" >> "$temp_file"
    fi

done < "$config_file"

mv "$temp_file" "$config_file"

################################################################

sbatch runSnakefile.sh
