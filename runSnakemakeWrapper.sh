#!/bin/bash

# Create log directories for each rule before running the pipeline.
for dir in \
adapter_trim \
fastqc \
ALIGN \
samtools \
bigwig \
COUNTS \
cleanup
do
  mkdir -p "snakemake_logs/$dir"
done

# STRING. Full path to snakemake binary — sourced from params.sh.
# export PATH="${snakemakeLoc%/bin/*}/bin:$PATH"
# NOTE: The above PATH export is commented out because all tools are called
# via full paths in Snakefile_PE.sh. Uncomment only if you add a tool that
# lacks a full path in config.yaml.

# Check if dryRun is set to true
if [ "$dryRun" = true ] ; then
        # If dryRun is true, simulate the workflow without executing any jobs
        ${snakemakeLoc} --cluster sbatch --jobs $nCores -s $snakefile --configfile $configFile --dryrun --cores 1
else
        # If dryRun is false, execute the workflow on the cluster
        ${snakemakeLoc} \
    --cluster 'sbatch --cpus-per-task={cluster.nCPUs} --mem={cluster.memory} --gres={cluster.gres} --time={cluster.maxTime} --job-name={cluster.name} --output={cluster.output} -e {cluster.error}' \
    --jobs 96 \
    -s $snakefile --restart-times 3 \
    --cluster-config $clusterConfig \
    --configfile $configFile \
    --latency-wait 60 \
    --rerun-incomplete \
    --keep-going
fi
