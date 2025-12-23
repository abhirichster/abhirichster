#!/bin/bash

################################################################################
# Read Trimming and Filtering Script
################################################################################
#
# Purpose: Automated read trimming using Trimmomatic or fastp
# Author: RNA-seq Pipeline Suite
# Version: 1.0.0
#
# Description:
#   This script performs adapter trimming and quality filtering on RNA-seq
#   FASTQ files. Supports both paired-end and single-end reads.
#
# Usage:
#   bash trim_reads.sh --config config/trimming_config.yaml
#   bash trim_reads.sh -c config/trimming_config.yaml
#   bash trim_reads.sh --help
#
# Requirements:
#   - yq (YAML parser for bash)
#   - Trimmomatic or fastp
#   - Optionally: FastQC
#
################################################################################

set -euo pipefail

VERSION="1.0.0"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

################################################################################
# Functions
################################################################################

log_message() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1"
}

error_exit() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] ERROR: $1" >&2
    exit 1
}

show_help() {
    cat << EOF
Read Trimming and Filtering Script v${VERSION}

Usage: $(basename "$0") [OPTIONS]

Options:
    -c, --config FILE    Path to YAML configuration file [required]
    -h, --help           Show this help message
    -v, --version        Show version information

Example:
    $(basename "$0") --config config/trimming_config.yaml

EOF
}

check_command() {
    if ! command -v "$1" &> /dev/null; then
        error_exit "$1 not found. Please install $1 and ensure it's in your PATH."
    fi
}

parse_yaml() {
    local config_file="$1"
    local key="$2"
    local default="${3:-}"
    
    if command -v yq &> /dev/null; then
        value=$(yq eval ".${key}" "$config_file" 2>/dev/null || echo "null")
        if [ "$value" = "null" ] || [ -z "$value" ]; then
            echo "$default"
        else
            echo "$value"
        fi
    else
        grep "^${key}:" "$config_file" | cut -d':' -f2- | sed 's/^[[:space:]]*//;s/[[:space:]]*$//' | sed 's/"//g' || echo "$default"
    fi
}

################################################################################
# Parse Arguments
################################################################################

CONFIG_FILE=""

while [[ $# -gt 0 ]]; do
    case $1 in
        -c|--config)
            CONFIG_FILE="$2"
            shift 2
            ;;
        -h|--help)
            show_help
            exit 0
            ;;
        -v|--version)
            echo "Read Trimming Script v${VERSION}"
            exit 0
            ;;
        *)
            error_exit "Unknown option: $1"
            ;;
    esac
done

if [ -z "$CONFIG_FILE" ]; then
    show_help
    error_exit "Configuration file must be specified with --config option"
fi

if [ ! -f "$CONFIG_FILE" ]; then
    error_exit "Configuration file not found: $CONFIG_FILE"
fi

################################################################################
# Load Configuration
################################################################################

log_message "Loading configuration from: $CONFIG_FILE"

INPUT_DIR=$(parse_yaml "$CONFIG_FILE" "input_dir" "data/raw_fastq")
OUTPUT_DIR=$(parse_yaml "$CONFIG_FILE" "output_dir" "results/trimmed")
READ_TYPE=$(parse_yaml "$CONFIG_FILE" "read_type" "PE")
TOOL=$(parse_yaml "$CONFIG_FILE" "tool" "fastp")
THREADS=$(parse_yaml "$CONFIG_FILE" "${TOOL}.threads" "4")
VERBOSE=$(parse_yaml "$CONFIG_FILE" "verbose" "true")

log_message "Configuration loaded successfully"
log_message "Tool: $TOOL"
log_message "Read type: $READ_TYPE"
log_message "Threads: $THREADS"

################################################################################
# Check Dependencies
################################################################################

log_message "Checking system dependencies..."

if [ "$TOOL" = "trimmomatic" ]; then
    check_command "trimmomatic"
elif [ "$TOOL" = "fastp" ]; then
    check_command "fastp"
else
    error_exit "Unknown tool: $TOOL (supported: trimmomatic, fastp)"
fi

log_message "System dependencies verified"

################################################################################
# Create Output Directory
################################################################################

mkdir -p "$OUTPUT_DIR"
LOG_DIR="${OUTPUT_DIR}/logs"
mkdir -p "$LOG_DIR"

################################################################################
# Find FASTQ Files
################################################################################

log_message "Searching for FASTQ files in: $INPUT_DIR"

if [ ! -d "$INPUT_DIR" ]; then
    error_exit "Input directory not found: $INPUT_DIR"
fi

if [ "$READ_TYPE" = "PE" ]; then
    R1_PATTERN=$(parse_yaml "$CONFIG_FILE" "file_pattern_r1" "_R1.fastq.gz")
    R2_PATTERN=$(parse_yaml "$CONFIG_FILE" "file_pattern_r2" "_R2.fastq.gz")
    
    SAMPLES=$(find "$INPUT_DIR" -name "*${R1_PATTERN}" -type f | sed "s|${INPUT_DIR}/||" | sed "s|${R1_PATTERN}||" | sort -u)
    NUM_SAMPLES=$(echo "$SAMPLES" | wc -l)
    
    if [ -z "$SAMPLES" ]; then
        error_exit "No paired-end FASTQ files found"
    fi
    
    log_message "Found $NUM_SAMPLES paired-end samples"
else
    SE_PATTERN=$(parse_yaml "$CONFIG_FILE" "file_pattern_se" ".fastq.gz")
    SAMPLES=$(find "$INPUT_DIR" -name "*${SE_PATTERN}" -type f | sed "s|${INPUT_DIR}/||" | sed "s|${SE_PATTERN}||" | sort -u)
    NUM_SAMPLES=$(echo "$SAMPLES" | wc -l)
    
    if [ -z "$SAMPLES" ]; then
        error_exit "No single-end FASTQ files found"
    fi
    
    log_message "Found $NUM_SAMPLES single-end samples"
fi

################################################################################
# Process Samples
################################################################################

log_message "Starting read trimming..."

PROCESSED=0
FAILED=0

if [ "$TOOL" = "fastp" ]; then
    # fastp parameters
    QUAL=$(parse_yaml "$CONFIG_FILE" "fastp.qualified_quality_phred" "20")
    LENGTH=$(parse_yaml "$CONFIG_FILE" "fastp.length_required" "36")
    
    for SAMPLE in $SAMPLES; do
        log_message "Processing sample: $SAMPLE"
        
        if [ "$READ_TYPE" = "PE" ]; then
            R1_IN="${INPUT_DIR}/${SAMPLE}${R1_PATTERN}"
            R2_IN="${INPUT_DIR}/${SAMPLE}${R2_PATTERN}"
            R1_OUT="${OUTPUT_DIR}/${SAMPLE}_R1_trimmed.fastq.gz"
            R2_OUT="${OUTPUT_DIR}/${SAMPLE}_R2_trimmed.fastq.gz"
            HTML="${OUTPUT_DIR}/${SAMPLE}_fastp.html"
            JSON="${OUTPUT_DIR}/${SAMPLE}_fastp.json"
            
            fastp \
                -i "$R1_IN" \
                -I "$R2_IN" \
                -o "$R1_OUT" \
                -O "$R2_OUT" \
                --qualified_quality_phred "$QUAL" \
                --length_required "$LENGTH" \
                --thread "$THREADS" \
                --html "$HTML" \
                --json "$JSON" \
                > "${LOG_DIR}/${SAMPLE}_fastp.log" 2>&1
        else
            SE_IN="${INPUT_DIR}/${SAMPLE}${SE_PATTERN}"
            SE_OUT="${OUTPUT_DIR}/${SAMPLE}_trimmed.fastq.gz"
            HTML="${OUTPUT_DIR}/${SAMPLE}_fastp.html"
            JSON="${OUTPUT_DIR}/${SAMPLE}_fastp.json"
            
            fastp \
                -i "$SE_IN" \
                -o "$SE_OUT" \
                --qualified_quality_phred "$QUAL" \
                --length_required "$LENGTH" \
                --thread "$THREADS" \
                --html "$HTML" \
                --json "$JSON" \
                > "${LOG_DIR}/${SAMPLE}_fastp.log" 2>&1
        fi
        
        if [ $? -eq 0 ]; then
            ((PROCESSED++))
            log_message "Successfully processed: $SAMPLE"
        else
            ((FAILED++))
            log_message "Failed to process: $SAMPLE"
        fi
    done
    
elif [ "$TOOL" = "trimmomatic" ]; then
    # Trimmomatic parameters
    LEADING=$(parse_yaml "$CONFIG_FILE" "trimmomatic.leading" "3")
    TRAILING=$(parse_yaml "$CONFIG_FILE" "trimmomatic.trailing" "3")
    WINDOW_SIZE=$(parse_yaml "$CONFIG_FILE" "trimmomatic.window_size" "4")
    WINDOW_QUAL=$(parse_yaml "$CONFIG_FILE" "trimmomatic.window_quality" "20")
    MINLEN=$(parse_yaml "$CONFIG_FILE" "trimmomatic.minlen" "36")
    
    for SAMPLE in $SAMPLES; do
        log_message "Processing sample: $SAMPLE"
        
        if [ "$READ_TYPE" = "PE" ]; then
            R1_IN="${INPUT_DIR}/${SAMPLE}${R1_PATTERN}"
            R2_IN="${INPUT_DIR}/${SAMPLE}${R2_PATTERN}"
            R1_OUT="${OUTPUT_DIR}/${SAMPLE}_R1_trimmed.fastq.gz"
            R1_UNPAIRED="${OUTPUT_DIR}/${SAMPLE}_R1_unpaired.fastq.gz"
            R2_OUT="${OUTPUT_DIR}/${SAMPLE}_R2_trimmed.fastq.gz"
            R2_UNPAIRED="${OUTPUT_DIR}/${SAMPLE}_R2_unpaired.fastq.gz"
            
            trimmomatic PE \
                -threads "$THREADS" \
                "$R1_IN" "$R2_IN" \
                "$R1_OUT" "$R1_UNPAIRED" \
                "$R2_OUT" "$R2_UNPAIRED" \
                LEADING:"$LEADING" \
                TRAILING:"$TRAILING" \
                SLIDINGWINDOW:"${WINDOW_SIZE}:${WINDOW_QUAL}" \
                MINLEN:"$MINLEN" \
                > "${LOG_DIR}/${SAMPLE}_trimmomatic.log" 2>&1
        else
            SE_IN="${INPUT_DIR}/${SAMPLE}${SE_PATTERN}"
            SE_OUT="${OUTPUT_DIR}/${SAMPLE}_trimmed.fastq.gz"
            
            trimmomatic SE \
                -threads "$THREADS" \
                "$SE_IN" \
                "$SE_OUT" \
                LEADING:"$LEADING" \
                TRAILING:"$TRAILING" \
                SLIDINGWINDOW:"${WINDOW_SIZE}:${WINDOW_QUAL}" \
                MINLEN:"$MINLEN" \
                > "${LOG_DIR}/${SAMPLE}_trimmomatic.log" 2>&1
        fi
        
        if [ $? -eq 0 ]; then
            ((PROCESSED++))
            log_message "Successfully processed: $SAMPLE"
        else
            ((FAILED++))
            log_message "Failed to process: $SAMPLE"
        fi
    done
fi

################################################################################
# Generate Summary
################################################################################

SUMMARY_FILE="${OUTPUT_DIR}/trimming_summary.txt"

cat > "$SUMMARY_FILE" << EOF
=================================================================
              Read Trimming Summary
=================================================================

Analysis Date: $(date)
Configuration: $CONFIG_FILE

Input Directory: $INPUT_DIR
Output Directory: $OUTPUT_DIR

Tool: $TOOL
Read Type: $READ_TYPE
Threads: $THREADS

--- Results ---
Total Samples: $NUM_SAMPLES
Successfully Processed: $PROCESSED
Failed: $FAILED

--- Output Files ---
Trimmed FASTQ files: $OUTPUT_DIR
Log files: $LOG_DIR

=================================================================
EOF

log_message "Trimming completed!"
log_message "Summary: $SUMMARY_FILE"
log_message "Processed: $PROCESSED/$NUM_SAMPLES samples"

if [ $FAILED -gt 0 ]; then
    error_exit "$FAILED samples failed processing"
fi

exit 0
