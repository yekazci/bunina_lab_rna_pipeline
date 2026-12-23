# Resolve the directory where this script lives — all internal paths are relative to it.
# This makes the pipeline portable: after cp -pR, no paths need updating here.
pipeline_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

### DO NOT CHANGE BELOW UNLESS YOU HAVE A REASON ###

# STRING. Path to the main pipeline configuration YAML file.
configFile="${pipeline_dir}/config.yaml"

# STRING. Path to the Snakefile containing the workflow logic for paired-end RNA-seq analysis.
snakefile="${pipeline_dir}/Snakefile_PE.sh"

# STRING. Path to the YAML file specifying cluster resource usage per Snakemake rule.
clusterConfig="${pipeline_dir}/cluster_resource.yaml"

# INTEGER. Maximum number of concurrent jobs submitted to the cluster.
nCores=8

# BOOLEAN. If true, Snakemake simulates the workflow without executing any jobs.
dryRun=true

# STRING. Full path to the snakemake binary from the shared conda environment.
# Update this only if the conda environment is moved or recreated.
snakemakeLoc="/fast/AG_Bunina/software_2/conda_envs/rnaseq_env/bin/snakemake"
