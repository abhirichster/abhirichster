#!/usr/bin/env Rscript

################################################################################
# DESeq2 Differential Expression Analysis Script
################################################################################
#
# Purpose: Automated differential expression analysis using DESeq2
# Author: RNA-seq Pipeline Suite
# Version: 1.0.0
#
# Description:
#   This script performs differential expression analysis on RNA-seq count data
#   using the DESeq2 package. It reads configuration from a YAML file, imports
#   count matrix and sample metadata, runs the DESeq2 pipeline, and outputs
#   results tables and R objects for downstream analysis.
#
# Usage:
#   Rscript differential_expression.R --config config/deseq2_config.yaml
#   Rscript differential_expression.R -c config/deseq2_config.yaml
#   Rscript differential_expression.R --help
#
# Requirements:
#   - R >= 4.0
#   - BiocManager
#   - DESeq2
#   - yaml
#   - optparse
#
################################################################################

suppressPackageStartupMessages({
  library(optparse)
})

# Command-line argument parsing
option_list <- list(
  make_option(c("-c", "--config"), type = "character", default = NULL,
              help = "Path to YAML configuration file [required]", metavar = "FILE"),
  make_option(c("-v", "--version"), action = "store_true", default = FALSE,
              help = "Print version information and exit"),
  make_option(c("-q", "--quiet"), action = "store_true", default = FALSE,
              help = "Suppress progress messages")
)

opt_parser <- OptionParser(
  usage = "Usage: %prog [options]",
  option_list = option_list,
  description = "\nDESeq2 Differential Expression Analysis Pipeline",
  epilogue = "Example: Rscript differential_expression.R --config config/deseq2_config.yaml"
)

opt <- parse_args(opt_parser)

if (opt$version) {
  cat("DESeq2 Differential Expression Analysis Script v1.0.0\n")
  quit(status = 0)
}

if (is.null(opt$config)) {
  print_help(opt_parser)
  stop("Configuration file must be specified with --config option", call. = FALSE)
}

################################################################################
# Load Required Libraries
################################################################################

log_message <- function(msg, verbose = TRUE) {
  if (verbose) {
    cat(sprintf("[%s] %s\n", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), msg))
  }
}

log_message("Loading required packages...")

required_packages <- c("yaml", "DESeq2")
missing_packages <- required_packages[!sapply(required_packages, requireNamespace, quietly = TRUE)]

if (length(missing_packages) > 0) {
  log_message(sprintf("Installing missing packages: %s", paste(missing_packages, collapse = ", ")))
  if (!requireNamespace("BiocManager", quietly = TRUE)) {
    install.packages("BiocManager", repos = "https://cloud.r-project.org")
  }
  BiocManager::install(missing_packages, ask = FALSE)
}

suppressPackageStartupMessages({
  library(yaml)
  library(DESeq2)
})

################################################################################
# Load and Validate Configuration
################################################################################

log_message(sprintf("Reading configuration from: %s", opt$config))

if (!file.exists(opt$config)) {
  stop(sprintf("Configuration file not found: %s", opt$config), call. = FALSE)
}

config <- yaml.load_file(opt$config)

verbose <- ifelse(opt$quiet, FALSE, ifelse(is.null(config$verbose), TRUE, config$verbose))

required_fields <- c("input_counts_file", "input_metadata_file", "design_formula",
                     "output_dir", "output_prefix")

missing_fields <- required_fields[!required_fields %in% names(config)]
if (length(missing_fields) > 0) {
  stop(sprintf("Missing required configuration fields: %s",
               paste(missing_fields, collapse = ", ")), call. = FALSE)
}

log_message("Configuration loaded successfully", verbose)

################################################################################
# Set Default Parameters
################################################################################

set_default <- function(value, default) {
  if (is.null(value)) default else value
}

config$min_count_filter <- set_default(config$min_count_filter, 10)
config$padj_cutoff <- set_default(config$padj_cutoff, 0.05)
config$log2fc_cutoff <- set_default(config$log2fc_cutoff, 1)
config$fdr_method <- set_default(config$fdr_method, "BH")
config$independent_filtering <- set_default(config$independent_filtering, TRUE)
config$cooks_cutoff <- set_default(config$cooks_cutoff, TRUE)
config$shrinkage_type <- set_default(config$shrinkage_type, "apeglm")
config$alpha <- set_default(config$alpha, 0.05)
config$n_cores <- set_default(config$n_cores, 1)
config$save_intermediate <- set_default(config$save_intermediate, TRUE)

################################################################################
# Create Output Directory
################################################################################

if (!dir.exists(config$output_dir)) {
  log_message(sprintf("Creating output directory: %s", config$output_dir), verbose)
  dir.create(config$output_dir, recursive = TRUE)
}

log_file <- file.path(config$output_dir, paste0(config$output_prefix, "_log.txt"))
log_con <- file(log_file, open = "wt")

write_log <- function(msg) {
  log_message(msg, verbose)
  cat(sprintf("[%s] %s\n", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), msg), file = log_con)
}

write_log("=== DESeq2 Differential Expression Analysis Started ===")
write_log(sprintf("Configuration file: %s", opt$config))
write_log(sprintf("Output directory: %s", config$output_dir))

################################################################################
# Load Count Matrix
################################################################################

write_log(sprintf("Loading count matrix from: %s", config$input_counts_file))

if (!file.exists(config$input_counts_file)) {
  close(log_con)
  stop(sprintf("Count matrix file not found: %s", config$input_counts_file), call. = FALSE)
}

count_file_ext <- tolower(tools::file_ext(config$input_counts_file))

if (count_file_ext %in% c("csv")) {
  count_data <- read.csv(config$input_counts_file, row.names = 1, check.names = FALSE)
} else if (count_file_ext %in% c("tsv", "txt", "tab")) {
  count_data <- read.table(config$input_counts_file, header = TRUE, row.names = 1,
                           sep = "\t", check.names = FALSE)
} else {
  close(log_con)
  stop(sprintf("Unsupported count file format: %s (use .csv or .tsv)", count_file_ext),
       call. = FALSE)
}

count_data <- as.matrix(count_data)
count_data <- round(count_data)

write_log(sprintf("Loaded count matrix: %d genes x %d samples", nrow(count_data), ncol(count_data)))

################################################################################
# Load Sample Metadata
################################################################################

write_log(sprintf("Loading sample metadata from: %s", config$input_metadata_file))

if (!file.exists(config$input_metadata_file)) {
  close(log_con)
  stop(sprintf("Metadata file not found: %s", config$input_metadata_file), call. = FALSE)
}

metadata_file_ext <- tolower(tools::file_ext(config$input_metadata_file))

if (metadata_file_ext %in% c("csv")) {
  col_data <- read.csv(config$input_metadata_file, row.names = 1, check.names = FALSE)
} else if (metadata_file_ext %in% c("tsv", "txt", "tab")) {
  col_data <- read.table(config$input_metadata_file, header = TRUE, row.names = 1,
                         sep = "\t", check.names = FALSE)
} else {
  close(log_con)
  stop(sprintf("Unsupported metadata file format: %s (use .csv or .tsv)", metadata_file_ext),
       call. = FALSE)
}

write_log(sprintf("Loaded sample metadata: %d samples x %d variables", nrow(col_data), ncol(col_data)))

################################################################################
# Validate Sample Matching
################################################################################

write_log("Validating sample names between count matrix and metadata...")

count_samples <- colnames(count_data)
metadata_samples <- rownames(col_data)

if (!all(count_samples %in% metadata_samples)) {
  missing <- count_samples[!count_samples %in% metadata_samples]
  close(log_con)
  stop(sprintf("Samples in count matrix missing from metadata: %s",
               paste(missing, collapse = ", ")), call. = FALSE)
}

col_data <- col_data[count_samples, , drop = FALSE]
write_log("Sample validation successful")

################################################################################
# Create DESeqDataSet Object
################################################################################

write_log(sprintf("Creating DESeqDataSet with design formula: %s", config$design_formula))

design_formula <- as.formula(config$design_formula)

tryCatch({
  dds <- DESeqDataSetFromMatrix(
    countData = count_data,
    colData = col_data,
    design = design_formula
  )
}, error = function(e) {
  close(log_con)
  stop(sprintf("Error creating DESeqDataSet: %s", e$message), call. = FALSE)
})

write_log(sprintf("DESeqDataSet created successfully: %d genes x %d samples",
                  nrow(dds), ncol(dds)))

################################################################################
# Filter Low Count Genes
################################################################################

write_log(sprintf("Filtering genes with total counts < %d", config$min_count_filter))

genes_before <- nrow(dds)
keep <- rowSums(counts(dds)) >= config$min_count_filter
dds <- dds[keep, ]
genes_after <- nrow(dds)
genes_removed <- genes_before - genes_after

write_log(sprintf("Filtering complete: %d genes retained, %d genes removed (%.1f%% retained)",
                  genes_after, genes_removed, (genes_after / genes_before) * 100))

################################################################################
# Run DESeq2 Analysis
################################################################################

write_log("Running DESeq2 normalization and statistical testing...")

if (config$n_cores > 1) {
  library(BiocParallel)
  if (config$n_cores == -1) {
    n_cores <- parallel::detectCores()
  } else {
    n_cores <- config$n_cores
  }
  register(MulticoreParam(n_cores))
  write_log(sprintf("Parallel processing enabled with %d cores", n_cores))
}

tryCatch({
  dds <- DESeq(dds)
}, error = function(e) {
  close(log_con)
  stop(sprintf("Error during DESeq2 analysis: %s", e$message), call. = FALSE)
})

write_log("DESeq2 analysis completed successfully")

################################################################################
# Extract Results
################################################################################

write_log("Extracting results...")

contrast_vec <- unlist(config$contrast)

tryCatch({
  res <- results(
    dds,
    contrast = contrast_vec,
    alpha = config$alpha,
    pAdjustMethod = config$fdr_method,
    cooksCutoff = config$cooks_cutoff,
    independentFiltering = config$independent_filtering
  )
}, error = function(e) {
  close(log_con)
  stop(sprintf("Error extracting results: %s", e$message), call. = FALSE)
})

write_log(sprintf("Results extracted for contrast: %s vs %s",
                  contrast_vec[2], contrast_vec[3]))

################################################################################
# Log2 Fold Change Shrinkage
################################################################################

if (config$shrinkage_type != "none") {
  write_log(sprintf("Applying log2 fold change shrinkage using %s method...", config$shrinkage_type))
  
  tryCatch({
    if (config$shrinkage_type == "apeglm") {
      if (!requireNamespace("apeglm", quietly = TRUE)) {
        write_log("apeglm package not installed, installing now...")
        BiocManager::install("apeglm", ask = FALSE)
        library(apeglm)
      }
    }
    
    coef_name <- resultsNames(dds)[length(resultsNames(dds))]
    res_shrink <- lfcShrink(dds, coef = coef_name, type = config$shrinkage_type, res = res)
    res <- res_shrink
    write_log("Log2 fold change shrinkage applied successfully")
  }, error = function(e) {
    write_log(sprintf("Warning: Shrinkage failed (%s), using unshrunken values", e$message))
  })
}

################################################################################
# Generate Summary Statistics
################################################################################

write_log("Generating summary statistics...")

res_df <- as.data.frame(res)
res_df$gene_id <- rownames(res_df)

total_genes <- nrow(res_df)
na_padj <- sum(is.na(res_df$padj))
genes_with_padj <- total_genes - na_padj

sig_genes <- sum(res_df$padj < config$padj_cutoff, na.rm = TRUE)
sig_up <- sum(res_df$padj < config$padj_cutoff & res_df$log2FoldChange > config$log2fc_cutoff, na.rm = TRUE)
sig_down <- sum(res_df$padj < config$padj_cutoff & res_df$log2FoldChange < -config$log2fc_cutoff, na.rm = TRUE)

summary_stats <- list(
  total_genes_tested = total_genes,
  genes_with_padj = genes_with_padj,
  genes_na_padj = na_padj,
  significant_genes_padj = sig_genes,
  significant_upregulated = sig_up,
  significant_downregulated = sig_down,
  padj_cutoff = config$padj_cutoff,
  log2fc_cutoff = config$log2fc_cutoff
)

write_log(sprintf("Total genes tested: %d", total_genes))
write_log(sprintf("Genes with valid adjusted p-value: %d", genes_with_padj))
write_log(sprintf("Significant genes (padj < %.3f): %d (%.1f%%)",
                  config$padj_cutoff, sig_genes, (sig_genes / genes_with_padj) * 100))
write_log(sprintf("Upregulated genes (log2FC > %.2f): %d", config$log2fc_cutoff, sig_up))
write_log(sprintf("Downregulated genes (log2FC < -%.2f): %d", config$log2fc_cutoff, sig_down))

################################################################################
# Save Results
################################################################################

write_log("Saving results to files...")

results_file <- file.path(config$output_dir, paste0(config$output_prefix, "_results.csv"))
write.csv(res_df, file = results_file, row.names = FALSE, quote = FALSE)
write_log(sprintf("Full results table saved: %s", results_file))

sig_results <- res_df[!is.na(res_df$padj) & res_df$padj < config$padj_cutoff &
                      abs(res_df$log2FoldChange) >= config$log2fc_cutoff, ]
sig_results <- sig_results[order(sig_results$padj), ]

sig_results_file <- file.path(config$output_dir, paste0(config$output_prefix, "_significant_genes.csv"))
write.csv(sig_results, file = sig_results_file, row.names = FALSE, quote = FALSE)
write_log(sprintf("Significant genes table saved: %s (%d genes)", sig_results_file, nrow(sig_results)))

dds_file <- file.path(config$output_dir, paste0(config$output_prefix, "_deseq_object.rds"))
saveRDS(dds, file = dds_file)
write_log(sprintf("DESeqDataSet object saved: %s", dds_file))

summary_file <- file.path(config$output_dir, paste0(config$output_prefix, "_summary.txt"))
summary_con <- file(summary_file, open = "wt")

cat("=================================================================\n", file = summary_con)
cat("       DESeq2 Differential Expression Analysis Summary\n", file = summary_con)
cat("=================================================================\n\n", file = summary_con)
cat(sprintf("Analysis Date: %s\n", Sys.time()), file = summary_con)
cat(sprintf("Configuration File: %s\n\n", opt$config), file = summary_con)

cat("--- Input Data ---\n", file = summary_con)
cat(sprintf("Count Matrix: %s\n", config$input_counts_file), file = summary_con)
cat(sprintf("Sample Metadata: %s\n", config$input_metadata_file), file = summary_con)
cat(sprintf("Design Formula: %s\n", config$design_formula), file = summary_con)
cat(sprintf("Contrast: %s vs %s\n\n", contrast_vec[2], contrast_vec[3]), file = summary_con)

cat("--- Filtering Parameters ---\n", file = summary_con)
cat(sprintf("Minimum count filter: %d\n", config$min_count_filter), file = summary_con)
cat(sprintf("Genes before filtering: %d\n", genes_before), file = summary_con)
cat(sprintf("Genes after filtering: %d (%.1f%% retained)\n\n",
            genes_after, (genes_after / genes_before) * 100), file = summary_con)

cat("--- Statistical Parameters ---\n", file = summary_con)
cat(sprintf("Adjusted p-value cutoff: %.3f\n", config$padj_cutoff), file = summary_con)
cat(sprintf("Log2 fold change cutoff: %.2f\n", config$log2fc_cutoff), file = summary_con)
cat(sprintf("FDR adjustment method: %s\n", config$fdr_method), file = summary_con)
cat(sprintf("LFC shrinkage method: %s\n\n", config$shrinkage_type), file = summary_con)

cat("--- Results Summary ---\n", file = summary_con)
cat(sprintf("Total genes tested: %d\n", total_genes), file = summary_con)
cat(sprintf("Genes with valid p-value: %d\n", genes_with_padj), file = summary_con)
cat(sprintf("Significant genes (padj < %.3f): %d (%.1f%%)\n",
            config$padj_cutoff, sig_genes, (sig_genes / genes_with_padj) * 100), file = summary_con)
cat(sprintf("  - Upregulated (log2FC > %.2f): %d\n", config$log2fc_cutoff, sig_up), file = summary_con)
cat(sprintf("  - Downregulated (log2FC < -%.2f): %d\n\n", config$log2fc_cutoff, sig_down), file = summary_con)

cat("--- Output Files ---\n", file = summary_con)
cat(sprintf("Full results: %s\n", results_file), file = summary_con)
cat(sprintf("Significant genes: %s\n", sig_results_file), file = summary_con)
cat(sprintf("DESeqDataSet object: %s\n", dds_file), file = summary_con)
cat(sprintf("Log file: %s\n\n", log_file), file = summary_con)

cat("=================================================================\n", file = summary_con)
cat("DESeq2 version: ", as.character(packageVersion("DESeq2")), "\n", file = summary_con, sep = "")
cat("R version: ", R.version.string, "\n", file = summary_con, sep = "")
cat("=================================================================\n", file = summary_con)

close(summary_con)
write_log(sprintf("Analysis summary saved: %s", summary_file))

################################################################################
# Session Info
################################################################################

if (config$save_intermediate) {
  session_file <- file.path(config$output_dir, paste0(config$output_prefix, "_sessionInfo.txt"))
  writeLines(capture.output(sessionInfo()), session_file)
  write_log(sprintf("Session info saved: %s", session_file))
}

################################################################################
# Cleanup and Exit
################################################################################

write_log("=== DESeq2 Analysis Completed Successfully ===")
close(log_con)

cat("\n")
cat("=================================================================\n")
cat("       DESeq2 Analysis Completed Successfully!\n")
cat("=================================================================\n")
cat(sprintf("Results directory: %s\n", config$output_dir))
cat(sprintf("Significant DEGs: %d (%d up, %d down)\n", sig_genes, sig_up, sig_down))
cat(sprintf("Summary report: %s\n", summary_file))
cat("=================================================================\n")

quit(status = 0, save = "no")
