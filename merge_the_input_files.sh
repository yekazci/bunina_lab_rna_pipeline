# One can use the following code to merge the fastq files from different sequencing lanes.
# It also simplifies their naming format for easy addressing in the snakemake file.
#
# Example raw files from sequencer:
# A5042_R_01_S22_L006_R1_001.fastq.gz
# A5042_R_01_S22_L006_R2_001.fastq.gz
# A5042_R_01_S22_L007_R1_001.fastq.gz
# A5042_R_01_S22_L007_R2_001.fastq.gz
#
# After merging, R_01 files from all lanes become:
# R01_R1.fastq.gz
# R01_R2.fastq.gz
#
# IMPORTANT: Adjust the file prefix (A5042) and sample ID format (R_$i)
# to match your actual file naming before running this script.
#
# USAGE: Run this script from the directory containing your raw FASTQ files.
# The merged files will be created in a new merged_fastq/ subfolder there.
# Then set input_dir in modify_this.sh to point to that merged_fastq/ folder.

# Create output directory if it doesn't exist
mkdir -p merged_fastq

# Loop from 01 to 96
for i in $(seq -w 1 96); do
    sample_id="R_$i"
    merged_prefix="R${i}"
    echo "Merging files for sample: $sample_id"
    cat $(ls A5042_${sample_id}*_R1_001.fastq.gz | sort) > merged_fastq/${merged_prefix}_R1.fastq.gz
    cat $(ls A5042_${sample_id}*_R2_001.fastq.gz | sort) > merged_fastq/${merged_prefix}_R2.fastq.gz
done
