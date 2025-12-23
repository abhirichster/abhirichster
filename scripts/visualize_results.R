#!/usr/bin/env Rscript

################################################################################
# RNA-seq Results Visualization Script
################################################################################
#
# Purpose: Generate publication-ready plots for RNA-seq analysis
# Author: RNA-seq Pipeline Suite
# Version: 1.0.0
#
# Description:
#   This script creates comprehensive visualizations including PCA plots,
#   volcano plots, MA plots, heatmaps, and more from DESeq2 results.
#
# Usage:
#   Rscript visualize_results.R --config config/visualization_config.yaml
#   Rscript visualize_results.R -c config/visualization_config.yaml
#   Rscript visualize_results.R --help
#
# Requirements:
#   - R >= 4.0
#   - DESeq2
#   - ggplot2
#   - pheatmap
#   - EnhancedVolcano
#   - yaml
#
################################################################################

suppressPackageStartupMessages({
  library(optparse)
})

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
  description = "\nRNA-seq Results Visualization Pipeline",
  epilogue = "Example: Rscript visualize_results.R --config config/visualization_config.yaml"
)

opt <- parse_args(opt_parser)

if (opt$version) {
  cat("RNA-seq Visualization Script v1.0.0\n")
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

required_packages <- c("yaml", "DESeq2", "ggplot2", "pheatmap")

for (pkg in required_packages) {
  if (!requireNamespace(pkg, quietly = TRUE)) {
    log_message(sprintf("Installing %s...", pkg))
    if (!requireNamespace("BiocManager", quietly = TRUE)) {
      install.packages("BiocManager", repos = "https://cloud.r-project.org")
    }
    BiocManager::install(pkg, ask = FALSE)
  }
}

suppressPackageStartupMessages({
  library(yaml)
  library(DESeq2)
  library(ggplot2)
  library(pheatmap)
})

################################################################################
# Load Configuration
################################################################################

log_message(sprintf("Reading configuration from: %s", opt$config))

if (!file.exists(opt$config)) {
  stop(sprintf("Configuration file not found: %s", opt$config), call. = FALSE)
}

config <- yaml.load_file(opt$config)
verbose <- ifelse(opt$quiet, FALSE, ifelse(is.null(config$verbose), TRUE, config$verbose))

set_default <- function(value, default) {
  if (is.null(value)) default else value
}

config$padj_cutoff <- set_default(config$padj_cutoff, 0.05)
config$log2fc_cutoff <- set_default(config$log2fc_cutoff, 1)
config$plot_formats <- set_default(config$plot_formats, list("pdf"))
config$default_width <- set_default(config$default_width, 8)
config$default_height <- set_default(config$default_height, 6)
config$dpi <- set_default(config$dpi, 300)

log_message("Configuration loaded successfully", verbose)

################################################################################
# Create Output Directory
################################################################################

if (!dir.exists(config$output_dir)) {
  dir.create(config$output_dir, recursive = TRUE)
}

################################################################################
# Load Data
################################################################################

log_message("Loading DESeq2 results...", verbose)

if (!file.exists(config$deseq_results_file)) {
  stop(sprintf("DESeq2 results file not found: %s", config$deseq_results_file), call. = FALSE)
}

results_ext <- tolower(tools::file_ext(config$deseq_results_file))

if (results_ext == "csv") {
  res_df <- read.csv(config$deseq_results_file, stringsAsFactors = FALSE)
} else {
  res_df <- read.table(config$deseq_results_file, header = TRUE, sep = "\t", stringsAsFactors = FALSE)
}

log_message(sprintf("Loaded results for %d genes", nrow(res_df)), verbose)

log_message("Loading DESeqDataSet object...", verbose)

if (!file.exists(config$deseq_object_file)) {
  stop(sprintf("DESeqDataSet object not found: %s", config$deseq_object_file), call. = FALSE)
}

dds <- readRDS(config$deseq_object_file)
log_message("DESeqDataSet object loaded successfully", verbose)

################################################################################
# Helper Functions
################################################################################

save_plot <- function(plot_obj, filename, width = NULL, height = NULL) {
  if (is.null(width)) width <- config$default_width
  if (is.null(height)) height <- config$default_height
  
  for (fmt in config$plot_formats) {
    out_file <- file.path(config$output_dir, paste0(filename, ".", fmt))
    
    if (fmt == "pdf") {
      pdf(out_file, width = width, height = height)
      print(plot_obj)
      dev.off()
    } else if (fmt == "png") {
      png(out_file, width = width, height = height, units = "in", res = config$dpi)
      print(plot_obj)
      dev.off()
    } else if (fmt == "svg") {
      svg(out_file, width = width, height = height)
      print(plot_obj)
      dev.off()
    }
    
    log_message(sprintf("Saved: %s", out_file), verbose)
  }
}

################################################################################
# PCA Plot
################################################################################

pca_enabled <- set_default(config$pca$enabled, TRUE)

if (pca_enabled) {
  log_message("Generating PCA plot...", verbose)
  
  tryCatch({
    transformation <- set_default(config$pca$transformation, "vst")
    
    if (transformation == "vst") {
      vsd <- vst(dds, blind = FALSE)
    } else {
      vsd <- rlog(dds, blind = FALSE)
    }
    
    color_by <- set_default(config$pca$color_by, "condition")
    
    pca_data <- plotPCA(vsd, intgroup = color_by, returnData = TRUE)
    percent_var <- round(100 * attr(pca_data, "percentVar"))
    
    p <- ggplot(pca_data, aes(x = PC1, y = PC2, color = .data[[color_by]])) +
      geom_point(size = set_default(config$pca$point_size, 4)) +
      xlab(paste0("PC1: ", percent_var[1], "% variance")) +
      ylab(paste0("PC2: ", percent_var[2], "% variance")) +
      theme_classic(base_size = set_default(config$base_font_size, 12)) +
      ggtitle("PCA Plot")
    
    if (set_default(config$pca$show_labels, TRUE)) {
      p <- p + geom_text(aes(label = name), vjust = -1, size = 3)
    }
    
    save_plot(p, paste0(config$output_prefix, "_PCA"),
              width = set_default(config$pca$width, 8),
              height = set_default(config$pca$height, 6))
  }, error = function(e) {
    log_message(sprintf("PCA plot failed: %s", e$message), verbose)
  })
}

################################################################################
# Volcano Plot
################################################################################

volcano_enabled <- set_default(config$volcano$enabled, TRUE)

if (volcano_enabled) {
  log_message("Generating volcano plot...", verbose)
  
  tryCatch({
    res_df$sig <- "Not Significant"
    res_df$sig[!is.na(res_df$padj) & res_df$padj < config$padj_cutoff &
               res_df$log2FoldChange > config$log2fc_cutoff] <- "Upregulated"
    res_df$sig[!is.na(res_df$padj) & res_df$padj < config$padj_cutoff &
               res_df$log2FoldChange < -config$log2fc_cutoff] <- "Downregulated"
    
    colors <- c("Upregulated" = "#E41A1C", "Downregulated" = "#377EB8", "Not Significant" = "#999999")
    
    p <- ggplot(res_df, aes(x = log2FoldChange, y = -log10(pvalue), color = sig)) +
      geom_point(alpha = set_default(config$volcano$alpha, 0.6),
                 size = set_default(config$volcano$point_size, 2)) +
      scale_color_manual(values = colors) +
      theme_classic(base_size = set_default(config$base_font_size, 12)) +
      labs(x = "Log2 Fold Change", y = "-Log10 P-value",
           title = set_default(config$volcano$title, "Volcano Plot"),
           color = "Significance") +
      geom_vline(xintercept = c(-config$log2fc_cutoff, config$log2fc_cutoff),
                 linetype = "dashed", color = "black") +
      geom_hline(yintercept = -log10(config$padj_cutoff),
                 linetype = "dashed", color = "black")
    
    save_plot(p, paste0(config$output_prefix, "_volcano"),
              width = set_default(config$volcano$width, 10),
              height = set_default(config$volcano$height, 8))
  }, error = function(e) {
    log_message(sprintf("Volcano plot failed: %s", e$message), verbose)
  })
}

################################################################################
# MA Plot
################################################################################

ma_enabled <- set_default(config$ma_plot$enabled, TRUE)

if (ma_enabled) {
  log_message("Generating MA plot...", verbose)
  
  tryCatch({
    res_df$significant <- !is.na(res_df$padj) & res_df$padj < config$padj_cutoff
    
    p <- ggplot(res_df, aes(x = log10(baseMean), y = log2FoldChange, color = significant)) +
      geom_point(alpha = set_default(config$ma_plot$alpha, 0.5),
                 size = set_default(config$ma_plot$point_size, 1)) +
      scale_color_manual(values = c("FALSE" = "#999999", "TRUE" = "#E41A1C")) +
      theme_classic(base_size = set_default(config$base_font_size, 12)) +
      labs(x = "Log10 Mean Expression", y = "Log2 Fold Change",
           title = set_default(config$ma_plot$title, "MA Plot"),
           color = "Significant") +
      geom_hline(yintercept = 0, linetype = "dashed", color = "black")
    
    save_plot(p, paste0(config$output_prefix, "_MA"),
              width = set_default(config$ma_plot$width, 8),
              height = set_default(config$ma_plot$height, 6))
  }, error = function(e) {
    log_message(sprintf("MA plot failed: %s", e$message), verbose)
  })
}

################################################################################
# Heatmap of Top DEGs
################################################################################

heatmap_enabled <- set_default(config$deg_heatmap$enabled, TRUE)

if (heatmap_enabled) {
  log_message("Generating heatmap of top DEGs...", verbose)
  
  tryCatch({
    vsd <- vst(dds, blind = FALSE)
    
    top_n <- set_default(config$deg_heatmap$top_n, 50)
    res_ordered <- res_df[order(res_df$padj), ]
    top_genes <- head(res_ordered$gene_id, top_n)
    
    mat <- assay(vsd)[top_genes, ]
    
    if (set_default(config$deg_heatmap$scale, "row") == "row") {
      mat <- t(scale(t(mat)))
    }
    
    for (fmt in config$plot_formats) {
      out_file <- file.path(config$output_dir,
                            paste0(config$output_prefix, "_heatmap.", fmt))
      
      if (fmt == "pdf") {
        pdf(out_file, width = set_default(config$deg_heatmap$width, 10),
            height = set_default(config$deg_heatmap$height, 12))
      } else if (fmt == "png") {
        png(out_file, width = set_default(config$deg_heatmap$width, 10),
            height = set_default(config$deg_heatmap$height, 12),
            units = "in", res = config$dpi)
      }
      
      pheatmap(mat,
               cluster_rows = set_default(config$deg_heatmap$cluster_rows, TRUE),
               cluster_cols = set_default(config$deg_heatmap$cluster_cols, TRUE),
               show_rownames = set_default(config$deg_heatmap$show_gene_names, TRUE),
               show_colnames = TRUE,
               annotation_col = as.data.frame(colData(dds)[, set_default(config$deg_heatmap$annotation_columns, "condition"), drop = FALSE]),
               main = "Top Differentially Expressed Genes")
      
      dev.off()
      log_message(sprintf("Saved: %s", out_file), verbose)
    }
  }, error = function(e) {
    log_message(sprintf("Heatmap generation failed: %s", e$message), verbose)
  })
}

################################################################################
# Dispersion Plot
################################################################################

disp_enabled <- set_default(config$dispersion_plot$enabled, TRUE)

if (disp_enabled) {
  log_message("Generating dispersion plot...", verbose)
  
  tryCatch({
    for (fmt in config$plot_formats) {
      out_file <- file.path(config$output_dir,
                            paste0(config$output_prefix, "_dispersion.", fmt))
      
      if (fmt == "pdf") {
        pdf(out_file, width = set_default(config$dispersion_plot$width, 8),
            height = set_default(config$dispersion_plot$height, 6))
      } else if (fmt == "png") {
        png(out_file, width = set_default(config$dispersion_plot$width, 8),
            height = set_default(config$dispersion_plot$height, 6),
            units = "in", res = config$dpi)
      }
      
      plotDispEsts(dds, main = "Dispersion Estimates")
      dev.off()
      
      log_message(sprintf("Saved: %s", out_file), verbose)
    }
  }, error = function(e) {
    log_message(sprintf("Dispersion plot failed: %s", e$message), verbose)
  })
}

################################################################################
# P-value Histogram
################################################################################

pval_enabled <- set_default(config$pvalue_histogram$enabled, TRUE)

if (pval_enabled) {
  log_message("Generating p-value histogram...", verbose)
  
  tryCatch({
    p <- ggplot(res_df, aes(x = pvalue)) +
      geom_histogram(bins = set_default(config$pvalue_histogram$bins, 50),
                     fill = "steelblue", color = "black", alpha = 0.7) +
      theme_classic(base_size = set_default(config$base_font_size, 12)) +
      labs(x = "P-value", y = "Frequency", title = "P-value Distribution")
    
    save_plot(p, paste0(config$output_prefix, "_pvalue_histogram"),
              width = set_default(config$pvalue_histogram$width, 8),
              height = set_default(config$pvalue_histogram$height, 6))
  }, error = function(e) {
    log_message(sprintf("P-value histogram failed: %s", e$message), verbose)
  })
}

################################################################################
# Generate Summary
################################################################################

summary_file <- file.path(config$output_dir, paste0(config$output_prefix, "_visualization_summary.txt"))

cat("=================================================================\n", file = summary_file)
cat("       RNA-seq Visualization Summary\n", file = summary_file, append = TRUE)
cat("=================================================================\n\n", file = summary_file, append = TRUE)
cat(sprintf("Analysis Date: %s\n", Sys.time()), file = summary_file, append = TRUE)
cat(sprintf("Output Directory: %s\n\n", config$output_dir), file = summary_file, append = TRUE)
cat("Generated Plots:\n", file = summary_file, append = TRUE)
if (pca_enabled) cat("  - PCA plot\n", file = summary_file, append = TRUE)
if (volcano_enabled) cat("  - Volcano plot\n", file = summary_file, append = TRUE)
if (ma_enabled) cat("  - MA plot\n", file = summary_file, append = TRUE)
if (heatmap_enabled) cat("  - Heatmap of top DEGs\n", file = summary_file, append = TRUE)
if (disp_enabled) cat("  - Dispersion plot\n", file = summary_file, append = TRUE)
if (pval_enabled) cat("  - P-value histogram\n", file = summary_file, append = TRUE)
cat("\n=================================================================\n", file = summary_file, append = TRUE)

log_message("Visualization completed successfully!", verbose)
log_message(sprintf("Plots saved to: %s", config$output_dir), verbose)
