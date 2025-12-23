#!/bin/bash

################################################################################
# Read Quantification Script
################################################################################
#
# Purpose: Quantify gene/transcript expression using featureCounts or Salmon
# Author: RNA-seq Pipeline Suite
# Version: 1.0.0
#
# Description:
#   This script quantifies gene expression from aligned reads (featureCounts)
#   or directly from FASTQ files (Salmon). Generates count matrices for
#   downstream differential expression analysis.
#
# Usage:
#   bash quantify_counts.sh --config config/quantification_config.yaml
#   bash quantify_counts.sh -c config/quantification_config.yaml
#   bash quantify_counts.sh --help
#
# Requirements:
#   - featureCounts (subread package) or Salmon
#   - R (for matrix formatting)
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
Read Quantification Script v${VERSION}

Usage: $(basename "$0") [OPTIONS]

Options:
    -c, --config FILE    Path to YAML configuration file [required]
    -h, --help           Show this help message
    -v, --version        Show version information

Example:
    $(basename "$0") --config config/quantification_config.yaml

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
            echo "Read Quantification Script v${VERSION}"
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

TOOL=$(parse_yaml "$CONFIG_FILE" "tool" "featurecounts")
OUTPUT_DIR=$(parse_yaml "$CONFIG_FILE" "output_dir" "results/quantification")
ANNOTATION=$(parse_yaml "$CONFIG_FILE" "annotation_file" "")
THREADS=$(parse_yaml "$CONFIG_FILE" "${TOOL}.threads" "4")
READ_TYPE=$(parse_yaml "$CONFIG_FILE" "read_type" "PE")

log_message "Configuration loaded successfully"
log_message "Tool: $TOOL"
log_message "Threads: $THREADS"

################################################################################
# Check Dependencies
################################################################################

log_message "Checking system dependencies..."

if [ "$TOOL" = "featurecounts" ]; then
    check_command "featureCounts"
    BAM_DIR=$(parse_yaml "$CONFIG_FILE" "bam_dir" "results/aligned")
    BAM_PATTERN=$(parse_yaml "$CONFIG_FILE" "bam_pattern" "*.bam")
elif [ "$TOOL" = "salmon" ]; then
    check_command "salmon"
    FASTQ_DIR=$(parse_yaml "$CONFIG_FILE" "fastq_dir" "results/trimmed")
    TRANSCRIPTOME=$(parse_yaml "$CONFIG_FILE" "transcriptome_fasta" "")
    SALMON_INDEX=$(parse_yaml "$CONFIG_FILE" "salmon_index_dir" "reference/salmon_index")
else
    error_exit "Unknown tool: $TOOL (supported: featurecounts, salmon)"
fi

log_message "System dependencies verified"

################################################################################
# Create Output Directory
################################################################################

mkdir -p "$OUTPUT_DIR"
LOG_DIR="${OUTPUT_DIR}/logs"
mkdir -p "$LOG_DIR"

################################################################################
# Run Quantification
################################################################################

if [ "$TOOL" = "featurecounts" ]; then
    log_message "Running featureCounts..."
    
    if [ -z "$ANNOTATION" ] || [ ! -f "$ANNOTATION" ]; then
        error_exit "Annotation file required for featureCounts: $ANNOTATION"
    fi
    
    if [ ! -d "$BAM_DIR" ]; then
        error_exit "BAM directory not found: $BAM_DIR"
    fi
    
    BAM_FILES=$(find "$BAM_DIR" -name "$BAM_PATTERN" -type f | sort)
    
    if [ -z "$BAM_FILES" ]; then
        error_exit "No BAM files found in: $BAM_DIR"
    fi
    
    NUM_SAMPLES=$(echo "$BAM_FILES" | wc -l)
    log_message "Found $NUM_SAMPLES BAM files"
    
    FEATURE_TYPE=$(parse_yaml "$CONFIG_FILE" "featurecounts.feature_type" "exon")
    ATTR_TYPE=$(parse_yaml "$CONFIG_FILE" "featurecounts.attribute_type" "gene_id")
    STRANDEDNESS=$(parse_yaml "$CONFIG_FILE" "featurecounts.strandedness" "0")
    
    FC_OPTS="-T $THREADS -t $FEATURE_TYPE -g $ATTR_TYPE -s $STRANDEDNESS"
    
    if [ "$READ_TYPE" = "PE" ]; then
        FC_OPTS="$FC_OPTS -p"
    fi
    
    COUNTS_FILE="${OUTPUT_DIR}/gene_counts.txt"
    
    featureCounts $FC_OPTS \
        -a "$ANNOTATION" \
        -o "$COUNTS_FILE" \
        $BAM_FILES \
        > "${LOG_DIR}/featurecounts.log" 2>&1
    
    if [ $? -eq 0 ]; then
        log_message "featureCounts completed successfully"
        
        log_message "Formatting count matrix..."
        cut -f1,7- "$COUNTS_FILE" | grep -v "^#" > "${OUTPUT_DIR}/gene_counts_matrix.txt"
        
        log_message "Generating summary..."
        cat "${COUNTS_FILE}.summary" > "${OUTPUT_DIR}/featurecounts_summary.txt"
    else
        error_exit "featureCounts failed"
    fi
    
elif [ "$TOOL" = "salmon" ]; then
    log_message "Running Salmon..."
    
    AUTO_INDEX=$(parse_yaml "$CONFIG_FILE" "auto_create_index" "true")
    
    if [ ! -d "$SALMON_INDEX" ]; then
        if [ "$AUTO_INDEX" = "true" ]; then
            if [ -z "$TRANSCRIPTOME" ] || [ ! -f "$TRANSCRIPTOME" ]; then
                error_exit "Transcriptome FASTA required for Salmon indexing: $TRANSCRIPTOME"
            fi
            
            log_message "Building Salmon index..."
            mkdir -p "$(dirname "$SALMON_INDEX")"
            
            salmon index -t "$TRANSCRIPTOME" -i "$SALMON_INDEX" -p "$THREADS" \
                > "${LOG_DIR}/salmon_index.log" 2>&1
            
            log_message "Salmon index built successfully"
        else
            error_exit "Salmon index not found and auto_create_index is disabled"
        fi
    fi
    
    if [ ! -d "$FASTQ_DIR" ]; then
        error_exit "FASTQ directory not found: $FASTQ_DIR"
    fi
    
    if [ "$READ_TYPE" = "PE" ]; then
        R1_PATTERN=$(parse_yaml "$CONFIG_FILE" "fastq_pattern_r1" "_R1_trimmed.fastq.gz")
        R2_PATTERN=$(parse_yaml "$CONFIG_FILE" "fastq_pattern_r2" "_R2_trimmed.fastq.gz")
        SAMPLES=$(find "$FASTQ_DIR" -name "*${R1_PATTERN}" -type f | sed "s|${FASTQ_DIR}/||" | sed "s|${R1_PATTERN}||" | sort -u)
    else
        SE_PATTERN=$(parse_yaml "$CONFIG_FILE" "fastq_pattern_se" "_trimmed.fastq.gz")
        SAMPLES=$(find "$FASTQ_DIR" -name "*${SE_PATTERN}" -type f | sed "s|${FASTQ_DIR}/||" | sed "s|${SE_PATTERN}||" | sort -u)
    fi
    
    NUM_SAMPLES=$(echo "$SAMPLES" | wc -l)
    log_message "Found $NUM_SAMPLES samples"
    
    LIB_TYPE=$(parse_yaml "$CONFIG_FILE" "salmon.quant.library_type" "A")
    
    PROCESSED=0
    
    for SAMPLE in $SAMPLES; do
        log_message "Quantifying sample: $SAMPLE"
        
        QUANT_DIR="${OUTPUT_DIR}/${SAMPLE}"
        
        if [ "$READ_TYPE" = "PE" ]; then
            R1="${FASTQ_DIR}/${SAMPLE}${R1_PATTERN}"
            R2="${FASTQ_DIR}/${SAMPLE}${R2_PATTERN}"
            
            salmon quant -i "$SALMON_INDEX" \
                -l "$LIB_TYPE" \
                -1 "$R1" -2 "$R2" \
                -o "$QUANT_DIR" \
                -p "$THREADS" \
                --validateMappings \
                > "${LOG_DIR}/${SAMPLE}_salmon.log" 2>&1
        else
            SE="${FASTQ_DIR}/${SAMPLE}${SE_PATTERN}"
            
            salmon quant -i "$SALMON_INDEX" \
                -l "$LIB_TYPE" \
                -r "$SE" \
                -o "$QUANT_DIR" \
                -p "$THREADS" \
                --validateMappings \
                > "${LOG_DIR}/${SAMPLE}_salmon.log" 2>&1
        fi
        
        if [ $? -eq 0 ]; then
            ((PROCESSED++))
            log_message "Successfully quantified: $SAMPLE"
        fi
    done
    
    log_message "Combining Salmon quantifications..."
    
    salmon quantmerge \
        --quants ${OUTPUT_DIR}/*/quant.sf \
        --column numreads \
        --output "${OUTPUT_DIR}/gene_counts_matrix.txt" \
        > "${LOG_DIR}/salmon_merge.log" 2>&1 || log_message "Note: Manual merge may be needed"
fi

################################################################################
# Generate Summary
################################################################################

SUMMARY_FILE="${OUTPUT_DIR}/quantification_summary.txt"

cat > "$SUMMARY_FILE" << EOF
=================================================================
              Quantification Summary
=================================================================

Analysis Date: $(date)
Configuration: $CONFIG_FILE

Tool: $TOOL
Read Type: $READ_TYPE
Threads: $THREADS

Output Directory: $OUTPUT_DIR

--- Results ---
Samples Processed: $NUM_SAMPLES
Count Matrix: ${OUTPUT_DIR}/gene_counts_matrix.txt

--- Output Files ---
Results: $OUTPUT_DIR
Logs: $LOG_DIR

=================================================================
EOF

log_message "Quantification completed!"
log_message "Summary: $SUMMARY_FILE"
log_message "Count matrix: ${OUTPUT_DIR}/gene_counts_matrix.txt"

exit 0
