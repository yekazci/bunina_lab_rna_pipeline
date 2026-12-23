#######################################
# General stuff to make things easier #
#######################################
# Make the output nicer and easier to follow
ruleDisplayMessage = "\n\n########################\n# START EXECUTING RULE #\n########################\n"

###########################################
# Onstart, onsuccess and onerror handlers #
###########################################
# Sometimes, it is necessary to specify code that shall be executed when the workflow execution is finished (e.g. cleanup, or notification of the user).
# The onsuccess handler is executed if the workflow finished without error.
onsuccess:
    print("\n\n###############################\n# Workflow finished, no error #\n###############################\n\n")
# Else, the onerror handler is executed.
onerror:
    print("\n\n#####################\n# An error occurred #\n#####################\n\n")
# onstart handler will be executed before the workflow starts. Note that dry-runs do not trigger any of the handlers
onstart:
    print("Reading samples and metadata....\n")
    print ("Running workflow for the following samples:\n " + ' \n '.join(map(str, allSamplesUnique)))



#############################
# DIRECTORIES AND VARIABLES #
#############################

# Get all unique sample names:
allSamplesUnique = config["samples"]

ROOT_dir          = config["par_general"]["outdir"]
INPUT_DIR         = config["par_general"]["input_dir"]
TRIM_dir          = ROOT_dir + "/1.Trimming"
FASTQC_dir        = ROOT_dir + "/2.FastQC"
ALIGN_dir         = ROOT_dir + "/3.ALIGN"
POSTALIGN_dir     = ROOT_dir + "/4.Postalignment"
LOG_BENCHMARK_dir = ROOT_dir + "/Logs_and_Benchmarks"


#########
# RULES #
#########


rule all:
  input:
    expand("{dir}/{sample}" + "_2.trimmed_fastqc.zip", dir = FASTQC_dir, sample = allSamplesUnique),
    expand("{dir}/{sample}" + ".sorted.bw", dir = POSTALIGN_dir, sample = allSamplesUnique),
    expand("{dir}/{sample}" + "_counts.txt", dir = POSTALIGN_dir, sample = allSamplesUnique),
    ".cleanup_done"

rule adapter_trim:
  input:
    seqfile  = INPUT_DIR + "/{sample}_R1.fastq.gz",
    seqfile2 = INPUT_DIR + "/{sample}_R2.fastq.gz"
  output:
    trimmed  = TRIM_dir + "/{sample}_1.trimmed.fq",
    trimmed2 = TRIM_dir + "/{sample}_2.trimmed.fq"
  params:
    trimmLoc  = config["adapters"]["trimmomaticLoc"],
    adapt     = config["adapters"]["trim_adapt"],
    illumina  = config["par_trimming"]["ILLUMINACLIP_par"],
    leading   = config["par_trimming"]["LEADING"],
    trailing  = config["par_trimming"]["TRAILING"],
    sliding   = config["par_trimming"]["SLIDINGWINDOW"],
    minlen    = config["par_trimming"]["MINLEN"],
    phred     = config["par_trimming"]["phred"]
  log:
    LOG_BENCHMARK_dir + "/trimming.{sample}.log"
  message:
    "{ruleDisplayMessage}Trimming of adapters with TRIMMOMATIC in the PE mode for files {input.seqfile:q} and {input.seqfile2:q} using adapters file {params.adapt:q}. This may take a while..."
  threads: 4
  shell:
    """java -jar {params.trimmLoc} PE -threads {threads} -{params.phred} -trimlog {log} {input.seqfile} {input.seqfile2} {output.trimmed} {TRIM_dir}/{wildcards.sample}_R1_unpaired.fq {output.trimmed2} {TRIM_dir}/{wildcards.sample}_R2_unpaired.fq ILLUMINACLIP:{params.adapt:q}:{params.illumina} LEADING:{params.leading} TRAILING:{params.trailing} SLIDINGWINDOW:{params.sliding} MINLEN:{params.minlen}"""

rule fastqc:
  input:
    r1 = rules.adapter_trim.output.trimmed,
    r2 = rules.adapter_trim.output.trimmed2
  output:
    r1 = FASTQC_dir + "/{sample}_1.trimmed_fastqc.zip",
    r2 = FASTQC_dir + "/{sample}_2.trimmed_fastqc.zip"
  params:
    fastqc = config["fastqc_loc"]
  log:
    LOG_BENCHMARK_dir + "/fastqc.{sample}.log"
  message:
    "{ruleDisplayMessage}Perform FASTQC on the samples {input:q} ..."
  threads: 4
  shell:
    "{params.fastqc} -o {FASTQC_dir:q} {input.r1} -t {threads} && {params.fastqc} -o {FASTQC_dir:q} {input.r2} -t {threads}"

rule ALIGN:
  input:
    r1 = rules.adapter_trim.output.trimmed,
    r2 = rules.adapter_trim.output.trimmed2
  output:
    bam = ALIGN_dir + "/{sample}_Aligned.out.bam"
  params:
    starLoc    = config["par_align"]["starLoc"],
    GENOMELOC  = config["par_align"]["STARGENOMELOC"],
    outFile    = config["par_align"]["OUTPUT_file"]
  log:
    LOG_BENCHMARK_dir + "/alignment.{sample}.log"
  message:
    "{ruleDisplayMessage}Do alignment for files {input:q} with STAR. This may take a while..."
  threads: 8
  shell:
    """{params.starLoc} --runThreadN {threads} --genomeDir {params.GENOMELOC} --readFilesIn {input.r1} {input.r2} --outFileNamePrefix {ALIGN_dir}/{wildcards.sample}_ --outSAMtype {params.outFile} 2>{log:q}"""

rule samtools:
  input:
    rules.ALIGN.output.bam
  output:
    sortedBam = POSTALIGN_dir + "/{sample}.sorted.bam",
    index     = POSTALIGN_dir + "/{sample}.sorted.bam.bai"
  params:
    samtoolsLoc = config["par_postalign"]["samtoolsLoc"]
  message:
    "{ruleDisplayMessage}Sort and index bam file {input:q} ..."
  threads: 8
  shell:
    "{params.samtoolsLoc} sort {input} -o {output.sortedBam} --threads {threads} && {params.samtoolsLoc} index {output.sortedBam}"

rule bigwig:
  input:
    rules.samtools.output.sortedBam
  output:
    bw = POSTALIGN_dir + "/{sample}.sorted.bw"
  params:
    bamCoverageLoc = config["par_postalign"]["bamCoverageLoc"]
  message:
    "{ruleDisplayMessage}Convert bam file {input:q} to bigwig..."
  threads: 4
  shell:
    "{params.bamCoverageLoc} -b {input} -o {output.bw} --binSize 50 --effectiveGenomeSize 2913022398 --normalizeUsing CPM --numberOfProcessors {threads} --minMappingQuality 10"

rule COUNTS:
  input:
    bam = rules.ALIGN.output.bam
  output:
    counts = POSTALIGN_dir + "/{sample}_counts.txt"
  params:
    featureCountsLoc = config["par_align"]["featureCountsLoc"],
    annotation       = config["par_align"]["GTF"],
    strand           = config["par_align"]["strand"]
  log:
    LOG_BENCHMARK_dir + "/counts.{sample}.log"
  message:
    "{ruleDisplayMessage} Count reads from {input.bam} with featureCounts."
  threads: 8
  shell:
    """
    {params.featureCountsLoc} -T {threads} -s {params.strand} -p --countReadPairs -t exon -g gene_id -a {params.annotation} -o {output.counts} {input.bam}
    """

rule cleanup:
  input:
    counts = expand(POSTALIGN_dir + "/{sample}_counts.txt", sample=allSamplesUnique)
  output:
    touch(".cleanup_done")
  message: "Removing intermediate directories"
  shell:
    """ if [ -d "{TRIM_dir}" ] && [ -d "{ALIGN_dir}" ]; then
          rm -rf "{TRIM_dir}" "{ALIGN_dir}"
        fi
        touch {output}
    """
