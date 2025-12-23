#!/usr/bin/env Rscript

################################################################################
# FastQC and MultiQC Quality Control Script
################################################################################
#
# Purpose: Automated quality control for RNA-seq FASTQ files
# Author: RNA-seq Pipeline Suite
# Version: 1.0.0
#
# Description:
#   This script runs FastQC on FASTQ files and aggregates results with MultiQC.
#   It provides comprehensive quality metrics for raw sequencing data.
#
# Usage:
#   Rscript qc_fastqc.R --config config/qc_config.yaml
#   Rscript qc_fastqc.R -c config/qc_config.yaml
#   Rscript qc_fastqc.R --help
#
# Requirements:
#   - FastQC (command-line tool)
#   - MultiQC (command-line tool)
#   - R >= 4.0
#   - yaml package
#   - optparse package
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
  description = "\nFastQC and MultiQC Quality Control Pipeline",
  epilogue = "Example: Rscript qc_fastqc.R --config config/qc_config.yaml"
)

opt <- parse_args(opt_parser)

if (opt$version) {
  cat("FastQC Quality Control Script v1.0.0\n")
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

if (!requireNamespace("yaml", quietly = TRUE)) {
  install.packages("yaml", repos = "https://cloud.r-project.org")
}

library(yaml)

################################################################################
# Check System Dependencies
################################################################################

check_command <- function(cmd) {
  status <- system2("which", cmd, stdout = FALSE, stderr = FALSE)
  return(status == 0)
}

log_message("Checking system dependencies...")

if (!check_command("fastqc")) {
  stop("FastQC not found. Please install FastQC and ensure it's in your PATH.", call. = FALSE)
}

if (!check_command("multiqc")) {
  stop("MultiQC not found. Please install MultiQC (pip install multiqc) and ensure it's in your PATH.", call. = FALSE)
}

log_message("System dependencies verified")

################################################################################
# Load Configuration
################################################################################

log_message(sprintf("Reading configuration from: %s", opt$config))

if (!file.exists(opt$config)) {
  stop(sprintf("Configuration file not found: %s", opt$config), call. = FALSE)
}

config <- yaml.load_file(opt$config)
verbose <- ifelse(opt$quiet, FALSE, ifelse(is.null(config$verbose), TRUE, config$verbose))

config$threads <- ifelse(is.null(config$threads), 4, config$threads)
config$save_logs <- ifelse(is.null(config$save_logs), TRUE, config$save_logs)

log_message("Configuration loaded successfully", verbose)

################################################################################
# Create Output Directories
################################################################################

for (dir in c(config$output_dir, config$fastqc_dir, config$multiqc_dir)) {
  if (!dir.exists(dir)) {
    log_message(sprintf("Creating directory: %s", dir), verbose)
    dir.create(dir, recursive = TRUE)
  }
}

################################################################################
# Find FASTQ Files
################################################################################

log_message(sprintf("Searching for FASTQ files in: %s", config$input_dir), verbose)

if (!dir.exists(config$input_dir)) {
  stop(sprintf("Input directory not found: %s", config$input_dir), call. = FALSE)
}

fastq_files <- list.files(config$input_dir, pattern = gsub("\\*", ".*", config$file_pattern),
                          full.names = TRUE)

if (length(fastq_files) == 0) {
  stop(sprintf("No FASTQ files found matching pattern: %s", config$file_pattern), call. = FALSE)
}

log_message(sprintf("Found %d FASTQ files", length(fastq_files)), verbose)

################################################################################
# Run FastQC
################################################################################

log_message("Running FastQC...", verbose)

fastqc_cmd <- sprintf("fastqc %s -o %s -t %d",
                      paste(fastq_files, collapse = " "),
                      config$fastqc_dir,
                      config$threads)

if (config$save_logs) {
  log_file <- file.path(config$output_dir, "fastqc_log.txt")
  fastqc_cmd <- sprintf("%s > %s 2>&1", fastqc_cmd, log_file)
}

log_message(sprintf("Command: %s", fastqc_cmd), verbose)

status <- system(fastqc_cmd)

if (status != 0) {
  stop("FastQC failed. Check log file for details.", call. = FALSE)
}

log_message("FastQC completed successfully", verbose)

################################################################################
# Run MultiQC
################################################################################

log_message("Running MultiQC...", verbose)

multiqc_cmd <- sprintf("multiqc %s -o %s --title '%s' --force",
                       config$fastqc_dir,
                       config$multiqc_dir,
                       ifelse(is.null(config$report_title), "RNA-seq QC Report", config$report_title))

additional_dirs <- unlist(config$additional_dirs)
if (length(additional_dirs) > 0) {
  multiqc_cmd <- sprintf("%s %s", multiqc_cmd, paste(additional_dirs, collapse = " "))
}

if (config$save_logs) {
  log_file <- file.path(config$output_dir, "multiqc_log.txt")
  multiqc_cmd <- sprintf("%s > %s 2>&1", multiqc_cmd, log_file)
}

log_message(sprintf("Command: %s", multiqc_cmd), verbose)

status <- system(multiqc_cmd)

if (status != 0) {
  stop("MultiQC failed. Check log file for details.", call. = FALSE)
}

log_message("MultiQC completed successfully", verbose)

################################################################################
# Generate Summary
################################################################################

summary_file <- file.path(config$output_dir, "qc_summary.txt")
cat("=================================================================\n", file = summary_file)
cat("              Quality Control Summary\n", file = summary_file, append = TRUE)
cat("=================================================================\n\n", file = summary_file, append = TRUE)
cat(sprintf("Analysis Date: %s\n", Sys.time()), file = summary_file, append = TRUE)
cat(sprintf("Input Directory: %s\n", config$input_dir), file = summary_file, append = TRUE)
cat(sprintf("FASTQ Files Analyzed: %d\n\n", length(fastq_files)), file = summary_file, append = TRUE)
cat("Output Files:\n", file = summary_file, append = TRUE)
cat(sprintf("  FastQC Results: %s\n", config$fastqc_dir), file = summary_file, append = TRUE)
cat(sprintf("  MultiQC Report: %s/multiqc_report.html\n", config$multiqc_dir), file = summary_file, append = TRUE)
cat("=================================================================\n", file = summary_file, append = TRUE)

log_message("Quality control completed successfully!", verbose)
log_message(sprintf("MultiQC report: %s/multiqc_report.html", config$multiqc_dir), verbose)
