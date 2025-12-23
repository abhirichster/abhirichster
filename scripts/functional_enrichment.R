#!/usr/bin/env Rscript

################################################################################
# Functional Enrichment Analysis Script
################################################################################
#
# Purpose: Gene Ontology and KEGG pathway enrichment analysis
# Author: RNA-seq Pipeline Suite
# Version: 1.0.0
#
# Description:
#   This script performs functional enrichment analysis on differentially
#   expressed genes using clusterProfiler. Supports GO, KEGG, and GSEA.
#
# Usage:
#   Rscript functional_enrichment.R --config config/enrichment_config.yaml
#   Rscript functional_enrichment.R -c config/enrichment_config.yaml
#   Rscript functional_enrichment.R --help
#
# Requirements:
#   - R >= 4.0
#   - BiocManager
#   - clusterProfiler
#   - enrichplot
#   - organism annotation database (e.g., org.Hs.eg.db)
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
  description = "\nFunctional Enrichment Analysis Pipeline",
  epilogue = "Example: Rscript functional_enrichment.R --config config/enrichment_config.yaml"
)

opt <- parse_args(opt_parser)

if (opt$version) {
  cat("Functional Enrichment Analysis Script v1.0.0\n")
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

required_packages <- c("yaml", "clusterProfiler", "enrichplot", "ggplot2")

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
  library(clusterProfiler)
  library(enrichplot)
  library(ggplot2)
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
config$organism_db <- set_default(config$organism_db, "org.Hs.eg.db")
config$kegg_organism <- set_default(config$kegg_organism, "hsa")
config$gene_id_type <- set_default(config$gene_id_type, "ENSEMBL")
config$convert_to_entrez <- set_default(config$convert_to_entrez, TRUE)
config$separate_up_down <- set_default(config$separate_up_down, TRUE)

log_message("Configuration loaded successfully", verbose)

################################################################################
# Load Organism Database
################################################################################

log_message(sprintf("Loading organism database: %s", config$organism_db), verbose)

if (!requireNamespace(config$organism_db, quietly = TRUE)) {
  log_message(sprintf("Installing %s...", config$organism_db))
  BiocManager::install(config$organism_db, ask = FALSE)
}

library(config$organism_db, character.only = TRUE)

orgdb <- get(config$organism_db)

################################################################################
# Create Output Directory
################################################################################

if (!dir.exists(config$output_dir)) {
  dir.create(config$output_dir, recursive = TRUE)
}

log_file <- file.path(config$output_dir, paste0(config$output_prefix, "_log.txt"))
log_con <- file(log_file, open = "wt")

write_log <- function(msg) {
  log_message(msg, verbose)
  cat(sprintf("[%s] %s\n", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), msg), file = log_con)
}

write_log("=== Functional Enrichment Analysis Started ===")

################################################################################
# Load DESeq2 Results
################################################################################

write_log(sprintf("Loading DESeq2 results from: %s", config$deseq_results_file))

if (!file.exists(config$deseq_results_file)) {
  close(log_con)
  stop(sprintf("DESeq2 results file not found: %s", config$deseq_results_file), call. = FALSE)
}

results_ext <- tolower(tools::file_ext(config$deseq_results_file))

if (results_ext == "csv") {
  deseq_res <- read.csv(config$deseq_results_file, stringsAsFactors = FALSE)
} else {
  deseq_res <- read.table(config$deseq_results_file, header = TRUE, sep = "\t", stringsAsFactors = FALSE)
}

write_log(sprintf("Loaded %d genes from DESeq2 results", nrow(deseq_res)))

################################################################################
# Filter Significant Genes
################################################################################

write_log(sprintf("Filtering genes (padj < %.3f, |log2FC| >= %.2f)",
                  config$padj_cutoff, config$log2fc_cutoff))

sig_genes <- deseq_res[!is.na(deseq_res[[config$padj_column]]) &
                       deseq_res[[config$padj_column]] < config$padj_cutoff &
                       abs(deseq_res[[config$log2fc_column]]) >= config$log2fc_cutoff, ]

write_log(sprintf("Found %d significant genes", nrow(sig_genes)))

if (nrow(sig_genes) == 0) {
  close(log_con)
  stop("No significant genes found. Cannot perform enrichment analysis.", call. = FALSE)
}

if (config$separate_up_down) {
  up_genes <- sig_genes[sig_genes[[config$log2fc_column]] > 0, ]
  down_genes <- sig_genes[sig_genes[[config$log2fc_column]] < 0, ]
  write_log(sprintf("Upregulated: %d, Downregulated: %d", nrow(up_genes), nrow(down_genes)))
}

################################################################################
# Convert Gene IDs
################################################################################

gene_list <- sig_genes[[config$gene_id_column]]

if (config$convert_to_entrez) {
  write_log(sprintf("Converting %s to ENTREZID...", config$gene_id_type))
  
  gene_mapping <- tryCatch({
    clusterProfiler::bitr(gene_list, fromType = config$gene_id_type,
                          toType = "ENTREZID", OrgDb = orgdb)
  }, error = function(e) {
    write_log(sprintf("Warning: Gene ID conversion failed: %s", e$message))
    NULL
  })
  
  if (!is.null(gene_mapping) && nrow(gene_mapping) > 0) {
    gene_list <- gene_mapping$ENTREZID
    write_log(sprintf("Converted %d genes to ENTREZID", length(gene_list)))
  } else {
    write_log("Using original gene IDs")
  }
}

################################################################################
# GO Enrichment Analysis
################################################################################

go_enabled <- set_default(config$go_enrichment$enabled, TRUE)

if (go_enabled) {
  write_log("Running GO enrichment analysis...")
  
  go_results <- tryCatch({
    enrichGO(
      gene = gene_list,
      OrgDb = orgdb,
      keyType = ifelse(config$convert_to_entrez, "ENTREZID", config$gene_id_type),
      ont = set_default(config$go_enrichment$ontology, "BP"),
      pAdjustMethod = set_default(config$go_enrichment$pAdjustMethod, "BH"),
      pvalueCutoff = set_default(config$go_enrichment$pvalue_cutoff, 0.05),
      qvalueCutoff = set_default(config$go_enrichment$qvalue_cutoff, 0.2),
      readable = set_default(config$go_enrichment$readable, TRUE)
    )
  }, error = function(e) {
    write_log(sprintf("GO enrichment failed: %s", e$message))
    NULL
  })
  
  if (!is.null(go_results) && nrow(as.data.frame(go_results)) > 0) {
    write_log(sprintf("Found %d enriched GO terms", nrow(as.data.frame(go_results))))
    
    go_file <- file.path(config$output_dir, paste0(config$output_prefix, "_GO_results.csv"))
    write.csv(as.data.frame(go_results), file = go_file, row.names = FALSE)
    write_log(sprintf("GO results saved: %s", go_file))
    
    saveRDS(go_results, file.path(config$output_dir, paste0(config$output_prefix, "_GO_results.rds")))
  } else {
    write_log("No significant GO terms found")
  }
}

################################################################################
# KEGG Pathway Enrichment
################################################################################

kegg_enabled <- set_default(config$kegg_enrichment$enabled, TRUE)

if (kegg_enabled && config$convert_to_entrez) {
  write_log("Running KEGG pathway enrichment...")
  
  kegg_results <- tryCatch({
    enrichKEGG(
      gene = gene_list,
      organism = config$kegg_organism,
      pAdjustMethod = set_default(config$kegg_enrichment$pAdjustMethod, "BH"),
      pvalueCutoff = set_default(config$kegg_enrichment$pvalue_cutoff, 0.05),
      qvalueCutoff = set_default(config$kegg_enrichment$qvalue_cutoff, 0.2)
    )
  }, error = function(e) {
    write_log(sprintf("KEGG enrichment failed: %s", e$message))
    NULL
  })
  
  if (!is.null(kegg_results) && nrow(as.data.frame(kegg_results)) > 0) {
    write_log(sprintf("Found %d enriched KEGG pathways", nrow(as.data.frame(kegg_results))))
    
    kegg_file <- file.path(config$output_dir, paste0(config$output_prefix, "_KEGG_results.csv"))
    write.csv(as.data.frame(kegg_results), file = kegg_file, row.names = FALSE)
    write_log(sprintf("KEGG results saved: %s", kegg_file))
    
    saveRDS(kegg_results, file.path(config$output_dir, paste0(config$output_prefix, "_KEGG_results.rds")))
  } else {
    write_log("No significant KEGG pathways found")
  }
}

################################################################################
# Generate Visualizations
################################################################################

viz_enabled <- set_default(config$visualization$create_plots, TRUE)

if (viz_enabled && exists("go_results") && !is.null(go_results) && nrow(as.data.frame(go_results)) > 0) {
  write_log("Generating enrichment plots...")
  
  plot_format <- set_default(config$visualization$plot_format, "pdf")
  plot_width <- set_default(config$visualization$plot_width, 10)
  plot_height <- set_default(config$visualization$plot_height, 8)
  
  dotplot_file <- file.path(config$output_dir, paste0(config$output_prefix, "_GO_dotplot.", plot_format))
  
  tryCatch({
    p <- dotplot(go_results, showCategory = set_default(config$visualization$show_top_n, 20))
    ggsave(dotplot_file, plot = p, width = plot_width, height = plot_height)
    write_log(sprintf("GO dotplot saved: %s", dotplot_file))
  }, error = function(e) {
    write_log(sprintf("Failed to create dotplot: %s", e$message))
  })
}

################################################################################
# Generate Summary
################################################################################

summary_file <- file.path(config$output_dir, paste0(config$output_prefix, "_summary.txt"))
summary_con <- file(summary_file, open = "wt")

cat("=================================================================\n", file = summary_con)
cat("       Functional Enrichment Analysis Summary\n", file = summary_con)
cat("=================================================================\n\n", file = summary_con)
cat(sprintf("Analysis Date: %s\n", Sys.time()), file = summary_con)
cat(sprintf("Input: %s\n\n", config$deseq_results_file), file = summary_con)
cat(sprintf("Significant genes: %d\n", nrow(sig_genes)), file = summary_con)
cat(sprintf("Organism: %s\n", config$organism_db), file = summary_con)

if (exists("go_results") && !is.null(go_results)) {
  cat(sprintf("Enriched GO terms: %d\n", nrow(as.data.frame(go_results))), file = summary_con)
}

if (exists("kegg_results") && !is.null(kegg_results)) {
  cat(sprintf("Enriched KEGG pathways: %d\n", nrow(as.data.frame(kegg_results))), file = summary_con)
}

cat("\n=================================================================\n", file = summary_con)
close(summary_con)

write_log("=== Enrichment Analysis Completed ===")
close(log_con)

cat("\nEnrichment analysis completed successfully!\n")
cat(sprintf("Results: %s\n", config$output_dir))
