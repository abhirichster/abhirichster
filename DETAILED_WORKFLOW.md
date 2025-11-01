# Detailed RNA-seq Analysis Workflow

This document provides in-depth technical details for each step of the RNA-seq analysis pipeline.

## Table of Contents

1. [Pre-Analysis Considerations](#pre-analysis-considerations)
2. [Detailed Step-by-Step Protocol](#detailed-step-by-step-protocol)
3. [Best Practices](#best-practices)
4. [Troubleshooting Common Issues](#troubleshooting-common-issues)
5. [Computational Requirements](#computational-requirements)

---

## Pre-Analysis Considerations

### Study Design

**Power Analysis**:
- Use tools like RNASeqPower, Scotty, or PROPER
- Consider effect size, desired FDR, and available budget
- Biological replicates > technical replicates

**Confounding Factors**:
- Batch effects (minimize by proper experimental design)
- Sex, age, tissue type differences
- Time of sample collection
- RNA quality variations

**Controls**:
- Negative controls
- Positive controls
- Technical replicates (to assess reproducibility)
- Spike-in controls (ERCC for normalization)

### Sample Requirements

**RNA Quality**:
- RIN (RNA Integrity Number) > 7 for high-quality analysis
- DV200 > 50% for FFPE samples
- Quantity: 100ng - 1μg depending on library prep

**Library Types**:
1. **Poly-A selection**: Enriches mRNA, removes rRNA (~2% of reads)
2. **rRNA depletion**: Retains non-polyadenylated RNAs, useful for bacteria
3. **Total RNA**: Includes all RNA types
4. **Small RNA**: For miRNA analysis

**Stranded vs. Non-stranded**:
- Stranded libraries preserve transcript orientation
- Useful for overlapping genes, antisense transcripts
- Slightly more expensive but highly recommended

---

## Detailed Step-by-Step Protocol

### Step 1: Quality Control (Detailed)

#### FastQC Interpretation

**Per Base Sequence Quality**:
- Green zone: Quality > 28 (excellent)
- Orange zone: Quality 20-28 (acceptable)
- Red zone: Quality < 20 (poor, needs trimming)
- Typical pattern: quality drops toward 3' end

**Warning Signs**:
- Sudden quality drop: instrument issue
- Persistent low quality: library prep problem
- High adapter content: insufficient adapter removal
- Unusual GC content: contamination or bias

**Per Sequence Quality Scores**:
- Peak should be at high Phred scores (>30)
- Bimodal distribution may indicate mixed quality populations

#### MultiQC Integration

Creates unified reports across all samples:
- Comparative visualization
- Identifies outlier samples
- Tracks metrics across processing steps

**Command Options**:
```bash
multiqc . \
  --title "My RNA-seq Project" \
  --comment "Analysis of treated vs control samples" \
  --filename my_report.html \
  --config multiqc_config.yaml
```

---

### Step 2: Read Preprocessing (Detailed)

#### Trimmomatic Parameters Explained

```bash
trimmomatic PE \
  input_R1.fastq.gz input_R2.fastq.gz \
  output_R1_paired.fastq.gz output_R1_unpaired.fastq.gz \
  output_R2_paired.fastq.gz output_R2_unpaired.fastq.gz \
  ILLUMINACLIP:adapters.fa:2:30:10:8:true \
  LEADING:3 \
  TRAILING:3 \
  SLIDINGWINDOW:4:20 \
  MINLEN:36
```

**Parameter Details**:
- `ILLUMINACLIP:adapters.fa:2:30:10:8:true`
  - adapters.fa: adapter sequences file
  - 2: max mismatches in seed
  - 30: palindrome clip threshold
  - 10: simple clip threshold
  - 8: minimum adapter length
  - true: keep both reads if one has adapter

- `LEADING:3` - Remove leading bases with quality < 3
- `TRAILING:3` - Remove trailing bases with quality < 3
- `SLIDINGWINDOW:4:20` - Scan 4 bases, cut when average quality < 20
- `MINLEN:36` - Drop reads shorter than 36 bases

#### Alternative: fastp (Faster, All-in-One)

```bash
fastp \
  -i input_R1.fastq.gz \
  -I input_R2.fastq.gz \
  -o output_R1.fastq.gz \
  -O output_R2.fastq.gz \
  --detect_adapter_for_pe \
  --qualified_quality_phred 20 \
  --length_required 36 \
  --thread 8 \
  --html report.html \
  --json report.json
```

**Advantages of fastp**:
- Auto-detects adapters
- Built-in QC reporting
- Faster than Trimmomatic
- Handles UMI extraction

---

### Step 3: Read Alignment (Detailed)

#### STAR (Spliced Transcripts Alignment to a Reference)

**Index Generation**:
```bash
STAR --runMode genomeGenerate \
  --genomeDir star_index/ \
  --genomeFastaFiles genome.fa \
  --sjdbGTFfile genes.gtf \
  --sjdbOverhang 99 \
  --runThreadN 16 \
  --genomeSAindexNbases 14
```

**Parameters**:
- `--sjdbOverhang`: ReadLength - 1 (use 100 for variable lengths)
- `--genomeSAindexNbases`: min(14, log2(GenomeSize)/2 - 1)

**Alignment**:
```bash
STAR --genomeDir star_index/ \
  --readFilesIn R1.fastq.gz R2.fastq.gz \
  --readFilesCommand zcat \
  --outFileNamePrefix sample_ \
  --outSAMtype BAM SortedByCoordinate \
  --outSAMunmapped Within \
  --outSAMattributes Standard \
  --quantMode GeneCounts \
  --runThreadN 16 \
  --outFilterMultimapNmax 20 \
  --outFilterMismatchNmax 999 \
  --outFilterMismatchNoverReadLmax 0.04 \
  --alignIntronMin 20 \
  --alignIntronMax 1000000 \
  --alignMatesGapMax 1000000
```

**Key Parameters**:
- `--outFilterMultimapNmax 20`: Allow up to 20 alignments per read
- `--outFilterMismatchNoverReadLmax 0.04`: Max 4% mismatches
- `--alignIntronMin/Max`: Minimum/maximum intron size
- `--quantMode GeneCounts`: Generate counts during alignment

#### HISAT2 (Memory Efficient Alternative)

**Index Building**:
```bash
hisat2-build genome.fa genome_index
```

**Alignment**:
```bash
hisat2 -p 16 \
  --dta \
  -x genome_index \
  -1 R1.fastq.gz \
  -2 R2.fastq.gz \
  -S output.sam

# Convert to sorted BAM
samtools view -@ 8 -bS output.sam | \
  samtools sort -@ 8 -o output_sorted.bam
samtools index output_sorted.bam
```

**Advantages**:
- Lower memory usage (~8GB vs 30GB for STAR)
- Fast
- Good for large genomes
- `--dta`: optimized for downstream assembly

#### Salmon (Pseudo-alignment, Ultra-fast)

**Index Building**:
```bash
# From transcriptome FASTA
salmon index \
  -t transcripts.fa \
  -i salmon_index \
  --decoys decoys.txt \
  --gencode \
  -p 16
```

**Quantification**:
```bash
salmon quant \
  -i salmon_index \
  -l A \
  -1 R1.fastq.gz \
  -2 R2.fastq.gz \
  -o quant_output \
  --validateMappings \
  --gcBias \
  --seqBias \
  -p 16
```

**Parameters**:
- `-l A`: Automatic library type detection
- `--validateMappings`: More accurate but slower
- `--gcBias`: Correct for GC content bias
- `--seqBias`: Correct for sequence-specific bias

**Advantages**:
- Very fast (minutes vs hours)
- No BAM files needed
- Built-in bias correction
- Generates bootstrap samples for uncertainty

---

### Step 4: Alignment Quality Assessment

#### RSeQC Analysis Suite

**Gene Body Coverage**:
```bash
geneBody_coverage.py \
  -i sample.bam \
  -r reference.bed \
  -o output_prefix
```
- Checks for 3' or 5' bias
- Uniform coverage indicates good library quality

**Read Distribution**:
```bash
read_distribution.py \
  -i sample.bam \
  -r reference.bed
```
- Shows % reads in CDS/UTR/introns/intergenic
- Expect 60-80% in CDS/exons for mRNA-seq

**Infer Experiment (Strand Specificity)**:
```bash
infer_experiment.py \
  -i sample.bam \
  -r reference.bed
```
- Determines library strandedness
- Important for quantification step

**Junction Saturation**:
```bash
junction_saturation.py \
  -i sample.bam \
  -r reference.bed \
  -o output_prefix
```
- Shows if sequencing depth is sufficient

#### SAMtools Statistics

```bash
# Basic stats
samtools flagstat sample.bam

# Detailed stats
samtools stats sample.bam > sample.stats.txt

# Index stats
samtools idxstats sample.bam > sample.idxstats.txt
```

**Key Metrics**:
- Mapped reads: >70% good, >80% excellent
- Properly paired: >95% for PE data
- Duplicates: <20% good, <30% acceptable

---

### Step 5: Read Counting (Detailed)

#### featureCounts

```bash
featureCounts \
  -T 8 \
  -p \
  -B \
  -C \
  -t exon \
  -g gene_id \
  -a annotations.gtf \
  -o counts.txt \
  sample1.bam sample2.bam sample3.bam
```

**Parameters**:
- `-T 8`: Use 8 threads
- `-p`: Paired-end mode
- `-B`: Only count properly paired reads
- `-C`: Don't count chimeric fragments
- `-t exon`: Feature type (from GTF column 3)
- `-g gene_id`: Attribute for grouping (from GTF column 9)

**For Stranded Libraries**:
```bash
# Forward stranded (e.g., Ligation)
featureCounts -s 1 ...

# Reverse stranded (e.g., dUTP)
featureCounts -s 2 ...
```

**Handling Multi-mapping Reads**:
```bash
# Count multi-mappers (fractional assignment)
featureCounts -M --fraction ...
```

#### Output Format

Count matrix (tab-delimited):
```
Geneid    Chr    Start    End    Strand    Length    sample1    sample2    sample3
GENE1     chr1   1000     2000   +         1001      150        180        145
GENE2     chr1   3000     5000   -         2001      50         48         52
```

---

### Step 6: Differential Expression with DESeq2 (Detailed)

#### Complete R Workflow

```R
library(DESeq2)
library(ggplot2)
library(pheatmap)
library(RColorBrewer)

# 1. Load data
countData <- read.table("counts.txt", header=TRUE, row.names=1)
# Remove first 5 columns (Chr, Start, End, Strand, Length)
countData <- countData[, 6:ncol(countData)]

# Create sample metadata
colData <- data.frame(
  condition = factor(c(rep("control", 3), rep("treated", 3))),
  row.names = colnames(countData)
)

# 2. Create DESeq2 object
dds <- DESeqDataSetFromMatrix(
  countData = countData,
  colData = colData,
  design = ~ condition
)

# 3. Pre-filtering (keep genes with >= 10 reads total)
keep <- rowSums(counts(dds)) >= 10
dds <- dds[keep,]

# 4. Set reference level
dds$condition <- relevel(dds$condition, ref = "control")

# 5. Run DESeq2 analysis
dds <- DESeq(dds)

# 6. Extract results
res <- results(dds, contrast=c("condition","treated","control"))

# Order by adjusted p-value
resOrdered <- res[order(res$padj),]

# Summary
summary(res)

# 7. Filter significant genes
sig_genes <- res[which(res$padj < 0.05 & abs(res$log2FoldChange) > 1), ]
sig_genes_ordered <- sig_genes[order(sig_genes$padj),]

# 8. Export results
write.csv(as.data.frame(resOrdered), file="DESeq2_results_all.csv")
write.csv(as.data.frame(sig_genes_ordered), file="DESeq2_results_significant.csv")

# 9. Visualization
# MA plot
plotMA(res, ylim=c(-5,5))

# Volcano plot
with(res, plot(log2FoldChange, -log10(pvalue),
     pch=20, main="Volcano plot", xlim=c(-3,3)))
with(subset(res, padj<0.05 ),
     points(log2FoldChange, -log10(pvalue), pch=20, col="red"))
with(subset(res, padj<0.05 & abs(log2FoldChange)>1),
     points(log2FoldChange, -log10(pvalue), pch=20, col="blue"))

# PCA plot
vsd <- vst(dds, blind=FALSE)
plotPCA(vsd, intgroup="condition")

# Sample distances
sampleDists <- dist(t(assay(vsd)))
sampleDistMatrix <- as.matrix(sampleDists)
colors <- colorRampPalette(rev(brewer.pal(9, "Blues")))(255)
pheatmap(sampleDistMatrix,
         clustering_distance_rows=sampleDists,
         clustering_distance_cols=sampleDists,
         col=colors)

# Heatmap of top 50 genes
top50 <- head(order(res$padj), 50)
pheatmap(assay(vsd)[top50,],
         cluster_rows=TRUE,
         show_rownames=TRUE,
         cluster_cols=TRUE,
         annotation_col=as.data.frame(colData(dds)[,"condition"]))
```

#### Understanding DESeq2 Output

**Result Columns**:
- `baseMean`: Average normalized count across all samples
- `log2FoldChange`: log2(treated/control)
- `lfcSE`: Standard error of log2FC
- `stat`: Wald test statistic
- `pvalue`: P-value from Wald test
- `padj`: Benjamini-Hochberg adjusted p-value (FDR)

**Interpretation**:
- `log2FC > 0`: Upregulated in treated
- `log2FC < 0`: Downregulated in treated
- `padj < 0.05`: Significant (common threshold)
- `|log2FC| > 1`: At least 2-fold change

#### LFC Shrinkage (Recommended)

```R
# Apply shrinkage for better effect size estimates
resLFC <- lfcShrink(dds,
                    coef="condition_treated_vs_control",
                    type="apeglm")
```

Benefits:
- Reduces noise in low-count genes
- Better for downstream ranking
- More accurate fold changes

---

### Step 7: Functional Enrichment Analysis (Detailed)

#### clusterProfiler Workflow

```R
library(clusterProfiler)
library(org.Hs.eg.db)  # For human, use org.Mm.eg.db for mouse
library(enrichplot)
library(ggplot2)

# 1. Prepare gene lists
# Get significant upregulated genes
up_genes <- rownames(sig_genes[sig_genes$log2FoldChange > 1,])
# Get significant downregulated genes
down_genes <- rownames(sig_genes[sig_genes$log2FoldChange < -1,])
# All significant genes
all_sig_genes <- rownames(sig_genes)

# 2. Convert gene IDs (if using ENSEMBL)
gene_ids <- bitr(all_sig_genes,
                 fromType = "ENSEMBL",
                 toType = "ENTREZID",
                 OrgDb = org.Hs.eg.db)

# 3. GO Enrichment Analysis
ego_BP <- enrichGO(gene = gene_ids$ENTREZID,
                   OrgDb = org.Hs.eg.db,
                   ont = "BP",  # Biological Process
                   pAdjustMethod = "BH",
                   pvalueCutoff = 0.05,
                   qvalueCutoff = 0.2,
                   readable = TRUE)

ego_CC <- enrichGO(gene = gene_ids$ENTREZID,
                   OrgDb = org.Hs.eg.db,
                   ont = "CC",  # Cellular Component
                   pAdjustMethod = "BH",
                   pvalueCutoff = 0.05,
                   readable = TRUE)

ego_MF <- enrichGO(gene = gene_ids$ENTREZID,
                   OrgDb = org.Hs.eg.db,
                   ont = "MF",  # Molecular Function
                   pAdjustMethod = "BH",
                   pvalueCutoff = 0.05,
                   readable = TRUE)

# 4. KEGG Pathway Analysis
kegg <- enrichKEGG(gene = gene_ids$ENTREZID,
                   organism = 'hsa',  # hsa = Homo sapiens
                   pvalueCutoff = 0.05)

# 5. Visualizations
# Dot plot
dotplot(ego_BP, showCategory=20) +
  ggtitle("GO Biological Process Enrichment")

dotplot(kegg, showCategory=20) +
  ggtitle("KEGG Pathway Enrichment")

# Bar plot
barplot(ego_BP, showCategory=15)

# Enrichment map (shows relationships between terms)
ego_BP_simplified <- simplify(ego_BP)
emapplot(pairwise_termsim(ego_BP_simplified))

# Gene-Concept Network
cnetplot(ego_BP,
         categorySize="pvalue",
         foldChange=gene_list,
         showCategory = 5)

# Heatmap
heatplot(ego_BP, showCategory=10)

# 6. Export results
write.csv(as.data.frame(ego_BP), "GO_BP_enrichment.csv")
write.csv(as.data.frame(kegg), "KEGG_enrichment.csv")
```

#### Gene Set Enrichment Analysis (GSEA)

```R
# 1. Prepare ranked gene list (ALL genes, not just significant)
# Order by log2FC or stat
gene_list <- res$stat
names(gene_list) <- rownames(res)
gene_list <- na.omit(gene_list)
gene_list <- sort(gene_list, decreasing = TRUE)

# 2. GSEA with GO
gsea_go <- gseGO(geneList = gene_list,
                 OrgDb = org.Hs.eg.db,
                 ont = "BP",
                 keyType = "ENSEMBL",
                 pvalueCutoff = 0.05,
                 pAdjustMethod = "BH")

# 3. GSEA with KEGG
gsea_kegg <- gseKEGG(geneList = gene_list,
                     organism = 'hsa',
                     pvalueCutoff = 0.05)

# 4. Visualize GSEA results
gseaplot2(gsea_go, geneSetID = 1:3)

# Ridge plot
ridgeplot(gsea_go)
```

**GSEA Advantages**:
- Uses all genes (more powerful)
- Detects coordinated changes in pathways
- No arbitrary cutoff needed

---

## Best Practices

### 1. Reproducibility

**Document Everything**:
```bash
# Save software versions
conda list > software_versions.txt
# Or
pip freeze > requirements.txt
R> sessionInfo()  # In R
```

**Use Workflow Managers**:
- **Snakemake** (Python-based)
- **Nextflow** (DSL-based)
- **CWL** (Common Workflow Language)

**Example Snakemake Workflow**:
```python
SAMPLES = ["sample1", "sample2", "sample3"]

rule all:
    input:
        expand("results/counts/{sample}_counts.txt", sample=SAMPLES)

rule fastqc:
    input:
        "data/{sample}_R1.fastq.gz"
    output:
        "results/fastqc/{sample}_R1_fastqc.html"
    shell:
        "fastqc {input} -o results/fastqc/"

rule trim:
    input:
        r1="data/{sample}_R1.fastq.gz",
        r2="data/{sample}_R2.fastq.gz"
    output:
        r1="results/trimmed/{sample}_R1_trimmed.fastq.gz",
        r2="results/trimmed/{sample}_R2_trimmed.fastq.gz"
    shell:
        "trimmomatic PE {input.r1} {input.r2} {output.r1} "
        "unpaired1.fq {output.r2} unpaired2.fq "
        "ILLUMINACLIP:adapters.fa:2:30:10 SLIDINGWINDOW:4:20 MINLEN:36"

rule align:
    input:
        r1="results/trimmed/{sample}_R1_trimmed.fastq.gz",
        r2="results/trimmed/{sample}_R2_trimmed.fastq.gz"
    output:
        "results/bam/{sample}_Aligned.sortedByCoord.out.bam"
    threads: 8
    shell:
        "STAR --genomeDir star_index --readFilesIn {input.r1} {input.r2} "
        "--readFilesCommand zcat --outFileNamePrefix results/bam/{wildcards.sample}_ "
        "--outSAMtype BAM SortedByCoordinate --runThreadN {threads}"
```

### 2. Quality Standards

**Minimum Requirements**:
- Mapping rate > 70%
- Duplication rate < 30%
- Genes detected > 15,000 (for human)
- Biological replicates correlate (R² > 0.9)

**Red Flags**:
- Low mapping rate: Contamination, wrong reference
- High duplication: Low complexity library
- Poor replicate correlation: Technical issues
- Strong batch effects: Confounding factors

### 3. Statistical Rigor

**Multiple Testing Correction**:
- Always use adjusted p-values (FDR/q-value)
- Report both p-value and padj
- Be cautious with small sample sizes

**Effect Size**:
- Report fold changes, not just p-values
- Small fold changes with low p-values may not be biologically meaningful
- Consider biological significance thresholds (e.g., |log2FC| > 1)

**Validation**:
- qRT-PCR for key findings
- Independent cohort validation
- Check in published datasets

---

## Troubleshooting Common Issues

### Low Mapping Rate

**Causes and Solutions**:
1. **Wrong reference genome**: Verify organism and genome version
2. **Contamination**: Run FastQ Screen to detect
3. **Adapter content**: More aggressive trimming
4. **Poor quality**: Stricter quality filtering
5. **rRNA contamination**: Check with RSeQC, consider rRNA depletion

### High Duplication Rate

**Causes**:
- Low input RNA amount
- Over-amplification during library prep
- Low complexity sample (e.g., single-cell)

**Solutions**:
- Mark duplicates with Picard (but don't remove for RNA-seq)
- For quantification, duplicates are kept (can be biological)
- UMI-based deduplication if UMIs were used

### Batch Effects

**Detection**:
```R
# PCA should cluster by condition, not batch
plotPCA(vsd, intgroup=c("condition", "batch"))
```

**Correction**:
```R
# Include batch in design
design(dds) <- ~ batch + condition
dds <- DESeq(dds)

# Or use ComBat-seq
library(sva)
adjusted_counts <- ComBat_seq(counts(dds), batch=dds$batch, group=dds$condition)
```

### No Significant DEGs

**Possible Reasons**:
1. **Insufficient power**: Too few replicates
2. **High biological variability**: Need more samples
3. **Wrong comparison**: Check experimental design
4. **Over-normalization**: Check normalization method
5. **Batch effects**: Obscuring true signal
6. **Subtle changes**: Try gene set analysis instead

### Sample Swaps

**Detection**:
- Check sex-specific genes (XIST, Y chromosome genes)
- Verify known markers match expectations
- Sample correlation analysis

---

## Computational Requirements

### Hardware Recommendations

**Minimum (Small-scale, <10 samples)**:
- CPU: 8 cores
- RAM: 32GB
- Storage: 500GB SSD

**Recommended (Medium-scale, 10-50 samples)**:
- CPU: 16-32 cores
- RAM: 64-128GB
- Storage: 2TB NVMe SSD

**Large-scale (>50 samples)**:
- CPU: 32+ cores
- RAM: 128-256GB
- Storage: 5TB+ NVMe SSD or HPC cluster

### Storage Requirements

**Per Sample (Paired-end, 30M reads)**:
- Raw FASTQ (gzipped): 3-6GB
- Trimmed FASTQ: 2-5GB
- BAM file: 3-8GB
- **Total per sample**: ~15GB
- **50 samples**: ~750GB

**Keep**:
- Raw FASTQ (archive)
- Final BAM files
- Count matrices
- Results tables

**Can Delete** (reproducible):
- Trimmed FASTQ
- Intermediate SAM files
- Unsorted BAM files

### Processing Time Estimates

**Per Sample (30M PE reads, 16 cores)**:
- FastQC: 10-15 min
- Trimming: 15-30 min
- STAR alignment: 20-40 min
- HISAT2 alignment: 15-30 min
- Salmon quantification: 5-10 min
- featureCounts: 5-10 min
- **Total: 1-2 hours per sample**

**Downstream Analysis**:
- DESeq2: Minutes to hours (depends on # samples)
- GO enrichment: Minutes
- GSEA: 10-30 min

### Software Installation

**Using Conda (Recommended)**:
```bash
# Create environment
conda create -n rnaseq python=3.9

# Install tools
conda activate rnaseq
conda install -c bioconda fastqc multiqc trimmomatic \
  star hisat2 salmon samtools subread rseqc

# Install R and packages
conda install -c conda-forge r-base
```

**R Packages**:
```R
if (!requireNamespace("BiocManager", quietly = TRUE))
    install.packages("BiocManager")

BiocManager::install(c("DESeq2", "edgeR", "limma",
                       "clusterProfiler", "org.Hs.eg.db",
                       "EnhancedVolcano", "pheatmap",
                       "RColorBrewer", "ggplot2"))
```

---

## Summary Checklist

**Before Starting**:
- [ ] Study design is appropriate (replicates, power)
- [ ] Reference genome and annotations downloaded
- [ ] Software installed and tested
- [ ] Sufficient computational resources
- [ ] Data backup plan in place

**During Analysis**:
- [ ] QC raw reads (FastQC)
- [ ] Trim adapters and low-quality bases
- [ ] QC trimmed reads
- [ ] Align to reference or quantify with Salmon
- [ ] QC alignments (RSeQC, mapping rate)
- [ ] Generate count matrix
- [ ] Check sample correlations and PCA
- [ ] Test for differential expression
- [ ] Visualize results (MA, volcano, heatmap)
- [ ] Perform functional enrichment

**After Analysis**:
- [ ] Validate key findings (qPCR, literature)
- [ ] Document all parameters and versions
- [ ] Archive raw data and key results
- [ ] Prepare publication-quality figures
- [ ] Write clear methods section

---

**Document Version**: 1.0
**Last Updated**: 2025-11-01
