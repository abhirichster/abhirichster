# RNA-seq Analysis Pipeline Scripts

This directory contains a suite of modular, chainable scripts for automated RNA-seq analysis. Each script is independent but designed to work together in a complete workflow, with configuration managed through YAML files.

## Table of Contents

1. [Overview](#overview)
2. [Prerequisites](#prerequisites)
3. [Quick Start](#quick-start)
4. [Scripts Documentation](#scripts-documentation)
5. [Configuration Files](#configuration-files)
6. [Complete Workflow Example](#complete-workflow-example)
7. [Troubleshooting](#troubleshooting)
8. [Best Practices](#best-practices)

---

## Overview

### Pipeline Architecture

```
Raw FASTQ Files
    ↓
1. Quality Control (qc_fastqc.R)
    ↓
2. Read Trimming (trim_reads.sh)
    ↓
3. Alignment (align_reads.sh)
    ↓
4. Quantification (quantify_counts.sh)
    ↓
5. Differential Expression (differential_expression.R) ★ PRIORITY
    ↓
6. Functional Enrichment (functional_enrichment.R)
    ↓
7. Visualization (visualize_results.R)
```

### Design Philosophy

- **Modular**: Each script performs a single, well-defined task
- **Independent**: Scripts can be run individually or as part of a pipeline
- **Configurable**: All parameters controlled via YAML configuration files
- **Chainable**: Output from one script serves as input for the next
- **Production-ready**: Comprehensive error handling, logging, and validation

---

## Prerequisites

### System Requirements

- **Operating System**: Linux or macOS
- **RAM**: Minimum 8 GB (16 GB+ recommended for large datasets)
- **Storage**: Varies by dataset size (plan for ~3-5x raw data size)

### Required Software

#### Command-line Tools
```bash
# Quality Control
fastqc (>= 0.11.9)
multiqc (>= 1.9)

# Read Trimming
trimmomatic (>= 0.39) OR fastp (>= 0.20.0)

# Alignment
STAR (>= 2.7.0) OR hisat2 (>= 2.2.0)
samtools (>= 1.10)

# Quantification
subread (featureCounts >= 2.0.0) OR salmon (>= 1.4.0)

# YAML parsing (optional but recommended)
yq (>= 4.0)
```

#### R Packages
```r
# Install from CRAN
install.packages(c("yaml", "optparse", "ggplot2"))

# Install from Bioconductor
if (!requireNamespace("BiocManager", quietly = TRUE))
    install.packages("BiocManager")

BiocManager::install(c(
    "DESeq2",
    "clusterProfiler",
    "enrichplot",
    "pheatmap",
    "org.Hs.eg.db"  # Human annotation; install org.Mm.eg.db for mouse, etc.
))
```

### Installation Commands

**Ubuntu/Debian:**
```bash
# System tools
sudo apt-get update
sudo apt-get install -y fastqc samtools

# Install conda for bioinformatics tools
wget https://repo.anaconda.com/miniconda/Miniconda3-latest-Linux-x86_64.sh
bash Miniconda3-latest-Linux-x86_64.sh

# Install tools via conda
conda install -c bioconda multiqc fastp star hisat2 salmon subread

# Install yq for YAML parsing
conda install -c conda-forge yq
```

**macOS:**
```bash
# Using Homebrew
brew install fastqc samtools

# Using conda (recommended for bioinformatics tools)
conda install -c bioconda multiqc fastp star hisat2 salmon subread yq
```

---

## Quick Start

### 1. Setup Directory Structure

```bash
# Navigate to your project directory
cd /path/to/your/project

# Create required directories
mkdir -p data/{raw_fastq,reference}
mkdir -p results/{qc,trimmed,aligned,quantification,deseq2,enrichment,figures}
```

### 2. Prepare Reference Files

Download and prepare reference genome and annotation:

```bash
# Example for human genome (GRCh38)
cd data/reference

# Download genome FASTA
wget http://ftp.ensembl.org/pub/release-108/fasta/homo_sapiens/dna/Homo_sapiens.GRCh38.dna.primary_assembly.fa.gz
gunzip Homo_sapiens.GRCh38.dna.primary_assembly.fa.gz

# Download annotation GTF
wget http://ftp.ensembl.org/pub/release-108/gtf/homo_sapiens/Homo_sapiens.GRCh38.108.gtf.gz
gunzip Homo_sapiens.GRCh38.108.gtf.gz

cd ../..
```

### 3. Configure and Run

**Edit configuration files** in `scripts/config/` to match your data paths and analysis parameters.

**Run individual scripts:**
```bash
# Run quality control
Rscript scripts/qc_fastqc.R --config scripts/config/qc_config.yaml

# Run differential expression (PRIORITY SCRIPT)
Rscript scripts/differential_expression.R --config scripts/config/deseq2_config.yaml
```

---

## Scripts Documentation

### 1. qc_fastqc.R - Quality Control

**Purpose**: Run FastQC on raw FASTQ files and aggregate results with MultiQC.

**Usage**:
```bash
Rscript scripts/qc_fastqc.R --config scripts/config/qc_config.yaml
Rscript scripts/qc_fastqc.R --help
```

**Input**:
- Raw FASTQ files (`.fastq.gz` or `.fq.gz`)

**Output**:
- FastQC reports for each sample
- MultiQC aggregated HTML report
- QC summary text file

**Key Configuration Parameters**:
```yaml
input_dir: "data/raw_fastq"
output_dir: "results/qc"
file_pattern: "*.fastq.gz"
threads: 8
```

**Example**:
```bash
Rscript scripts/qc_fastqc.R -c scripts/config/qc_config.yaml
```

---

### 2. trim_reads.sh - Read Trimming

**Purpose**: Remove adapters and low-quality bases using Trimmomatic or fastp.

**Usage**:
```bash
bash scripts/trim_reads.sh --config scripts/config/trimming_config.yaml
bash scripts/trim_reads.sh --help
```

**Input**:
- Raw or QC'd FASTQ files

**Output**:
- Trimmed FASTQ files
- Trimming statistics and logs
- Optional: FastQC reports on trimmed reads

**Key Configuration Parameters**:
```yaml
input_dir: "data/raw_fastq"
output_dir: "results/trimmed"
read_type: "PE"  # PE or SE
tool: "fastp"    # fastp or trimmomatic
threads: 8
```

**Example**:
```bash
bash scripts/trim_reads.sh -c scripts/config/trimming_config.yaml
```

---

### 3. align_reads.sh - Read Alignment

**Purpose**: Align reads to reference genome using STAR or HISAT2.

**Usage**:
```bash
bash scripts/align_reads.sh --config scripts/config/alignment_config.yaml
bash scripts/align_reads.sh --help
```

**Input**:
- Trimmed FASTQ files
- Reference genome FASTA
- Gene annotation GTF

**Output**:
- Sorted and indexed BAM files
- Alignment statistics (flagstat)
- Alignment logs

**Key Configuration Parameters**:
```yaml
input_dir: "results/trimmed"
output_dir: "results/aligned"
aligner: "star"  # star or hisat2
genome_fasta: "data/reference/genome.fa"
annotation_gtf: "data/reference/annotations.gtf"
auto_create_index: true
threads: 16
```

**Example**:
```bash
bash scripts/align_reads.sh -c scripts/config/alignment_config.yaml
```

---

### 4. quantify_counts.sh - Gene Quantification

**Purpose**: Count reads per gene using featureCounts or Salmon.

**Usage**:
```bash
bash scripts/quantify_counts.sh --config scripts/config/quantification_config.yaml
bash scripts/quantify_counts.sh --help
```

**Input**:
- BAM files (for featureCounts) or FASTQ files (for Salmon)
- Gene annotation GTF/GFF

**Output**:
- Gene count matrix (genes × samples)
- Quantification statistics
- Summary report

**Key Configuration Parameters**:
```yaml
tool: "featurecounts"  # featurecounts or salmon
bam_dir: "results/aligned"
annotation_file: "data/reference/annotations.gtf"
output_dir: "results/quantification"
threads: 8
```

**Example**:
```bash
bash scripts/quantify_counts.sh -c scripts/config/quantification_config.yaml
```

---

### 5. differential_expression.R - DESeq2 Analysis ★ PRIORITY

**Purpose**: Perform differential expression analysis using DESeq2.

**Usage**:
```bash
Rscript scripts/differential_expression.R --config scripts/config/deseq2_config.yaml
Rscript scripts/differential_expression.R --help
```

**Input**:
- Count matrix (CSV or TSV): genes in rows, samples in columns
- Sample metadata (CSV or TSV): samples in rows, variables in columns

**Output**:
- `{prefix}_results.csv`: Full DESeq2 results table
- `{prefix}_significant_genes.csv`: Filtered significant genes
- `{prefix}_deseq_object.rds`: DESeqDataSet R object
- `{prefix}_summary.txt`: Analysis summary report
- `{prefix}_log.txt`: Detailed processing log
- `{prefix}_sessionInfo.txt`: R session information

**Key Configuration Parameters**:
```yaml
input_counts_file: "data/counts_matrix.csv"
input_metadata_file: "data/sample_metadata.csv"
design_formula: "~ condition"
min_count_filter: 10
padj_cutoff: 0.05
log2fc_cutoff: 1
contrast: [condition, treated, control]
output_dir: "results/deseq2"
output_prefix: "DE_analysis"
shrinkage_type: "apeglm"
n_cores: 4
```

**Example**:
```bash
Rscript scripts/differential_expression.R -c scripts/config/deseq2_config.yaml
```

**Expected Output Structure**:
```
results/deseq2/
├── DE_analysis_results.csv              # All genes with statistics
├── DE_analysis_significant_genes.csv    # Filtered DEGs
├── DE_analysis_deseq_object.rds         # DESeqDataSet for downstream use
├── DE_analysis_summary.txt              # Human-readable summary
├── DE_analysis_log.txt                  # Processing log
└── DE_analysis_sessionInfo.txt          # R session details
```

**Input File Format Examples**:

*Count Matrix (counts_matrix.csv)*:
```csv
gene_id,Sample1,Sample2,Sample3,Sample4,Sample5,Sample6
ENSG00000000003,1200,1500,1300,2000,1900,2100
ENSG00000000005,50,60,55,80,75,85
ENSG00000000419,500,520,510,750,730,780
```

*Sample Metadata (sample_metadata.csv)*:
```csv
sample_id,condition,batch
Sample1,control,1
Sample2,control,1
Sample3,control,2
Sample4,treated,1
Sample5,treated,1
Sample6,treated,2
```

**Common Use Cases**:

1. **Simple Two-Group Comparison**:
```yaml
design_formula: "~ condition"
contrast: [condition, treated, control]
```

2. **Batch Effect Correction**:
```yaml
design_formula: "~ batch + condition"
contrast: [condition, treated, control]
```

3. **Multiple Conditions**:
```yaml
design_formula: "~ condition"
contrast: [condition, treatment_A, control]
# Run again with different contrast for treatment_B
```

---

### 6. functional_enrichment.R - GO/KEGG Enrichment

**Purpose**: Perform functional enrichment analysis on DEGs.

**Usage**:
```bash
Rscript scripts/functional_enrichment.R --config scripts/config/enrichment_config.yaml
Rscript scripts/functional_enrichment.R --help
```

**Input**:
- DESeq2 results CSV file

**Output**:
- GO enrichment results (CSV and RDS)
- KEGG pathway enrichment results (CSV and RDS)
- Enrichment plots (dotplot, barplot)
- Summary report

**Key Configuration Parameters**:
```yaml
deseq_results_file: "results/deseq2/DE_analysis_results.csv"
output_dir: "results/enrichment"
organism_db: "org.Hs.eg.db"
kegg_organism: "hsa"
gene_id_type: "ENSEMBL"
padj_cutoff: 0.05
log2fc_cutoff: 1
```

**Example**:
```bash
Rscript scripts/functional_enrichment.R -c scripts/config/enrichment_config.yaml
```

---

### 7. visualize_results.R - Result Visualization

**Purpose**: Generate publication-ready plots for RNA-seq results.

**Usage**:
```bash
Rscript scripts/visualize_results.R --config scripts/config/visualization_config.yaml
Rscript scripts/visualize_results.R --help
```

**Input**:
- DESeq2 results CSV
- DESeqDataSet RDS object

**Output**:
- PCA plot
- Volcano plot
- MA plot
- Heatmap of top DEGs
- Dispersion plot
- P-value histogram

**Key Configuration Parameters**:
```yaml
deseq_results_file: "results/deseq2/DE_analysis_results.csv"
deseq_object_file: "results/deseq2/DE_analysis_deseq_object.rds"
output_dir: "results/figures"
plot_formats: ["pdf", "png"]
padj_cutoff: 0.05
log2fc_cutoff: 1
```

**Example**:
```bash
Rscript scripts/visualize_results.R -c scripts/config/visualization_config.yaml
```

---

## Configuration Files

All configuration files are located in `scripts/config/` and use YAML format.

### Editing Configuration Files

1. **Copy template configurations**:
```bash
cp scripts/config/deseq2_config.yaml scripts/config/deseq2_config_myproject.yaml
```

2. **Edit with your favorite editor**:
```bash
nano scripts/config/deseq2_config_myproject.yaml
```

3. **Key points**:
   - Use absolute or relative paths consistently
   - Ensure file paths match your directory structure
   - Adjust thresholds based on your experimental design
   - Set thread counts based on available CPU cores

### Configuration File Reference

| Config File | Purpose | Key Parameters |
|-------------|---------|----------------|
| `qc_config.yaml` | FastQC settings | input_dir, threads, file_pattern |
| `trimming_config.yaml` | Trimming parameters | tool, read_type, quality thresholds |
| `alignment_config.yaml` | Aligner settings | aligner, genome_fasta, annotation_gtf |
| `quantification_config.yaml` | Quantification method | tool, feature_type, strandedness |
| `deseq2_config.yaml` | DESeq2 analysis | design_formula, contrast, cutoffs |
| `enrichment_config.yaml` | Enrichment analysis | organism_db, ontology, cutoffs |
| `visualization_config.yaml` | Plot generation | plot types, dimensions, colors |

---

## Complete Workflow Example

### Scenario: Compare Treated vs Control Samples

**Dataset**:
- 6 samples: 3 control, 3 treated
- Paired-end Illumina sequencing
- Human (Homo sapiens)

### Step-by-Step Execution

#### 1. Prepare Data

```bash
# Place raw FASTQ files in data/raw_fastq/
# Files should be named: Sample1_R1.fastq.gz, Sample1_R2.fastq.gz, etc.

# Create sample metadata file
cat > data/sample_metadata.csv << 'EOF'
sample_id,condition,batch
Control1,control,1
Control2,control,1
Control3,control,1
Treated1,treated,1
Treated2,treated,1
Treated3,treated,1
EOF
```

#### 2. Quality Control

```bash
# Edit config (if needed)
nano scripts/config/qc_config.yaml

# Run QC
Rscript scripts/qc_fastqc.R -c scripts/config/qc_config.yaml

# Review MultiQC report
firefox results/qc/multiqc/multiqc_report.html
```

#### 3. Trim Reads

```bash
# Edit config
nano scripts/config/trimming_config.yaml

# Run trimming
bash scripts/trim_reads.sh -c scripts/config/trimming_config.yaml
```

#### 4. Align Reads

```bash
# Edit config (set paths to reference genome and GTF)
nano scripts/config/alignment_config.yaml

# Run alignment
bash scripts/align_reads.sh -c scripts/config/alignment_config.yaml

# This will automatically build genome index if needed
```

#### 5. Quantify Expression

```bash
# Edit config
nano scripts/config/quantification_config.yaml

# Run quantification
bash scripts/quantify_counts.sh -c scripts/config/quantification_config.yaml

# Output: results/quantification/gene_counts_matrix.txt
```

#### 6. Differential Expression Analysis (PRIORITY)

```bash
# Edit DESeq2 config
nano scripts/config/deseq2_config.yaml

# Update paths:
# input_counts_file: "results/quantification/gene_counts_matrix.txt"
# input_metadata_file: "data/sample_metadata.csv"
# design_formula: "~ condition"
# contrast: [condition, treated, control]

# Run DESeq2
Rscript scripts/differential_expression.R -c scripts/config/deseq2_config.yaml

# Review summary
cat results/deseq2/DE_analysis_summary.txt

# Check significant genes
head results/deseq2/DE_analysis_significant_genes.csv
```

#### 7. Functional Enrichment

```bash
# Edit config
nano scripts/config/enrichment_config.yaml

# Update input path to DESeq2 results
# Run enrichment
Rscript scripts/functional_enrichment.R -c scripts/config/enrichment_config.yaml
```

#### 8. Visualize Results

```bash
# Edit config
nano scripts/config/visualization_config.yaml

# Run visualization
Rscript scripts/visualize_results.R -c scripts/config/visualization_config.yaml

# View plots
ls results/figures/
```

### Automated Full Pipeline

Create a master script to run all steps:

```bash
#!/bin/bash
# run_complete_pipeline.sh

set -e  # Exit on error

echo "Starting RNA-seq analysis pipeline..."

# 1. Quality Control
echo "[Step 1/7] Running quality control..."
Rscript scripts/qc_fastqc.R -c scripts/config/qc_config.yaml

# 2. Trimming
echo "[Step 2/7] Trimming reads..."
bash scripts/trim_reads.sh -c scripts/config/trimming_config.yaml

# 3. Alignment
echo "[Step 3/7] Aligning reads..."
bash scripts/align_reads.sh -c scripts/config/alignment_config.yaml

# 4. Quantification
echo "[Step 4/7] Quantifying expression..."
bash scripts/quantify_counts.sh -c scripts/config/quantification_config.yaml

# 5. Differential Expression
echo "[Step 5/7] Running DESeq2 analysis..."
Rscript scripts/differential_expression.R -c scripts/config/deseq2_config.yaml

# 6. Functional Enrichment
echo "[Step 6/7] Performing enrichment analysis..."
Rscript scripts/functional_enrichment.R -c scripts/config/enrichment_config.yaml

# 7. Visualization
echo "[Step 7/7] Generating visualizations..."
Rscript scripts/visualize_results.R -c scripts/config/visualization_config.yaml

echo "Pipeline completed successfully!"
echo "Results are in the results/ directory"
```

Run the complete pipeline:
```bash
chmod +x run_complete_pipeline.sh
./run_complete_pipeline.sh
```

---

## Troubleshooting

### Common Issues and Solutions

#### 1. Script Not Found or Permission Denied

**Problem**: `bash: scripts/trim_reads.sh: Permission denied`

**Solution**:
```bash
chmod +x scripts/*.sh scripts/*.R
```

#### 2. Package Installation Failures (R)

**Problem**: BiocManager::install() fails

**Solution**:
```bash
# Update R to latest version
# Ubuntu:
sudo apt-get update
sudo apt-get install -y r-base r-base-dev

# Then in R:
install.packages("BiocManager")
BiocManager::install(version = "3.16")  # Use appropriate version
```

#### 3. YAML Parsing Issues

**Problem**: Configuration not read correctly

**Solution**:
```bash
# Install yq for better YAML parsing
conda install -c conda-forge yq

# Or use pip
pip install yq
```

#### 4. Memory Errors During Alignment

**Problem**: STAR or HISAT2 crashes with memory error

**Solution**:
```yaml
# In alignment_config.yaml, reduce memory usage:
star:
  align:
    limitBAMsortRAM: 10000000000  # Reduce to 10GB
```

Or use HISAT2 instead of STAR (lower memory footprint):
```yaml
aligner: "hisat2"
```

#### 5. DESeq2: Sample Name Mismatch

**Problem**: `Error: Samples in count matrix missing from metadata`

**Solution**:
- Ensure column names in count matrix exactly match row names in metadata
- Check for extra spaces or different capitalization
- Verify sample IDs are consistent across files

```bash
# Check sample names in count matrix
head -1 data/counts_matrix.csv

# Check sample names in metadata
cut -d',' -f1 data/sample_metadata.csv
```

#### 6. No Significant Genes Found

**Problem**: DESeq2 finds 0 significant genes

**Solutions**:
- Relax thresholds in config:
```yaml
padj_cutoff: 0.1      # Increase from 0.05
log2fc_cutoff: 0.5    # Decrease from 1
```
- Check PCA plot for sample clustering issues
- Review experimental design and biological replicates
- Verify correct contrast specification

#### 7. Enrichment Analysis Fails

**Problem**: No enriched terms found

**Solutions**:
- Ensure correct organism database is installed:
```r
# For mouse
BiocManager::install("org.Mm.eg.db")
```
- Check gene ID type matches your data
- Increase p-value cutoffs
- Ensure significant genes exist

#### 8. Plot Generation Errors

**Problem**: Visualization script fails to create plots

**Solutions**:
```r
# Install missing graphics packages
install.packages(c("ggplot2", "pheatmap", "RColorBrewer"))
BiocManager::install("EnhancedVolcano")
```

### Getting Help

1. **Check log files**: All scripts generate detailed logs
```bash
tail -n 50 results/deseq2/DE_analysis_log.txt
```

2. **Run with verbose mode**: Already enabled by default in configs

3. **Test with subset of data**: Use 2-3 samples for troubleshooting

4. **Validate input files**:
```bash
# Check file formats
file data/counts_matrix.csv
head data/counts_matrix.csv
```

---

## Best Practices

### 1. Data Organization

```
project/
├── data/
│   ├── raw_fastq/           # Original FASTQ files (never modify)
│   ├── reference/           # Genome and annotations
│   └── metadata/            # Sample information
├── results/                 # All analysis outputs
│   ├── qc/
│   ├── trimmed/
│   ├── aligned/
│   ├── quantification/
│   ├── deseq2/
│   ├── enrichment/
│   └── figures/
├── scripts/                 # Analysis scripts (from this repo)
└── docs/                    # Documentation and notes
```

### 2. Version Control

Track your configuration files and results:
```bash
git init
git add scripts/config/*.yaml
git add data/sample_metadata.csv
git commit -m "Initial analysis configuration"
```

### 3. Reproducibility

Document all software versions:
```bash
# Create environment file
conda list --export > environment.txt

# Or create conda environment file
conda env export > environment.yml
```

### 4. Quality Control Checkpoints

- **After QC**: Review MultiQC report before proceeding
- **After Trimming**: Check % reads retained (should be >80%)
- **After Alignment**: Check mapping rate (should be >70%)
- **After DESeq2**: Review PCA plot for outliers

### 5. Resource Management

**For large datasets**:
- Use cluster/HPC resources
- Adjust thread counts based on available cores
- Monitor memory usage with `htop` or `top`

**Optimal thread allocation**:
- QC: 4-8 threads
- Trimming: 8 threads
- Alignment: 16-32 threads (STAR is memory-intensive)
- Quantification: 8-16 threads
- DESeq2/R scripts: 4-8 cores

### 6. Backup Strategy

```bash
# Backup raw data and critical results
tar -czf backup_$(date +%Y%m%d).tar.gz \
    data/raw_fastq/ \
    data/sample_metadata.csv \
    results/deseq2/ \
    scripts/config/
```

### 7. Statistical Considerations

- **Replicates**: Minimum 3 biological replicates per condition
- **Batch effects**: Include batch in design formula if applicable
- **Multiple testing**: Use FDR (padj), not raw p-values
- **Effect size**: Consider both statistical (padj) and biological (log2FC) significance

---

## Advanced Usage

### Running Scripts in Parallel

For multiple comparisons:
```bash
# Create different config files for each comparison
cp scripts/config/deseq2_config.yaml scripts/config/deseq2_AvsB.yaml
cp scripts/config/deseq2_config.yaml scripts/config/deseq2_AvsC.yaml

# Edit contrasts in each file, then run in parallel
Rscript scripts/differential_expression.R -c scripts/config/deseq2_AvsB.yaml &
Rscript scripts/differential_expression.R -c scripts/config/deseq2_AvsC.yaml &
wait
```

### Custom Analysis

Extend scripts with your own modifications:
```bash
# Make a copy before modifying
cp scripts/differential_expression.R scripts/differential_expression_custom.R
# Edit as needed
```

### Integration with Workflow Managers

These scripts can be integrated into Snakemake or Nextflow:

**Snakemake example**:
```python
rule deseq2_analysis:
    input:
        counts="results/quantification/gene_counts_matrix.csv",
        metadata="data/sample_metadata.csv",
        config="scripts/config/deseq2_config.yaml"
    output:
        results="results/deseq2/DE_analysis_results.csv"
    shell:
        "Rscript scripts/differential_expression.R -c {input.config}"
```

---

## Support and Citation

### Getting Support

- Review log files in output directories
- Check configuration file syntax
- Consult tool-specific documentation
- Verify input file formats

### Citation

If you use these scripts in your research, please cite the appropriate tools:

- **FastQC**: Andrews S. (2010). FastQC: a quality control tool for high throughput sequence data.
- **DESeq2**: Love MI, Huber W, Anders S (2014). "Moderated estimation of fold change and dispersion for RNA-seq data with DESeq2." Genome Biology.
- **clusterProfiler**: Yu G, Wang LG, Han Y, He QY (2012). "clusterProfiler: an R package for comparing biological themes among gene clusters."
- **STAR**: Dobin A, et al. (2013). "STAR: ultrafast universal RNA-seq aligner." Bioinformatics.
- **Salmon**: Patro R, et al. (2017). "Salmon provides fast and bias-aware quantification of transcript expression." Nature Methods.

---

## Version History

- **v1.0.0** (2024-01-01): Initial release
  - Complete modular pipeline
  - YAML-based configuration
  - Comprehensive error handling and logging
  - Full documentation

---

## License

These scripts are provided as-is for research use. Modify and distribute as needed.

---

**Questions or suggestions?** Open an issue in the repository or contact the maintainers.

**Last Updated**: 2024-12-23
