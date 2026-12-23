#!/bin/bash
#SBATCH --job-name=bulk_rnaseq
#SBATCH --mail-user=yusufenes.kazci@mdc-berlin.de
#SBATCH --output=slurm_output_%j.txt
#SBATCH --error=slurm_error_%j.txt

########################
# PATHS AND PARAMETERS #
########################

# Absolute path to the pipeline folder.
# This is set automatically by modify_this.sh — do not edit manually.
pipeline_dir=""

if [ -z "$pipeline_dir" ]; then
 echo "ERROR: pipeline_dir unset — run 'bash modify_this.sh' first." >&2
 exit 1
fi

# All parameters and paths are defined in params.sh:
. "${pipeline_dir}/params.sh"

########################
# RUN AUTOMATED SCRIPT #
########################

# Run the wrapper script that submits Snakemake jobs to the cluster:
. "${pipeline_dir}/runSnakemakeWrapper.sh"
