#!/bin/bash

################################################################################
# Read Alignment Script
################################################################################
#
# Purpose: Automated read alignment using STAR or HISAT2
# Author: RNA-seq Pipeline Suite
# Version: 1.0.0
#
# Description:
#   This script aligns RNA-seq reads to a reference genome using STAR or HISAT2.
#   Handles genome indexing, alignment, and post-processing (sorting, indexing).
#
# Usage:
#   bash align_reads.sh --config config/alignment_config.yaml
#   bash align_reads.sh -c config/alignment_config.yaml
#   bash align_reads.sh --help
#
# Requirements:
#   - STAR or HISAT2
#   - samtools
#   - yq (optional, for better YAML parsing)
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
Read Alignment Script v${VERSION}

Usage: $(basename "$0") [OPTIONS]

Options:
    -c, --config FILE    Path to YAML configuration file [required]
    -h, --help           Show this help message
    -v, --version        Show version information

Example:
    $(basename "$0") --config config/alignment_config.yaml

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
            echo "Read Alignment Script v${VERSION}"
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

INPUT_DIR=$(parse_yaml "$CONFIG_FILE" "input_dir" "results/trimmed")
OUTPUT_DIR=$(parse_yaml "$CONFIG_FILE" "output_dir" "results/aligned")
READ_TYPE=$(parse_yaml "$CONFIG_FILE" "read_type" "PE")
ALIGNER=$(parse_yaml "$CONFIG_FILE" "aligner" "star")
GENOME_FASTA=$(parse_yaml "$CONFIG_FILE" "genome_fasta" "")
ANNOTATION_GTF=$(parse_yaml "$CONFIG_FILE" "annotation_gtf" "")
GENOME_INDEX=$(parse_yaml "$CONFIG_FILE" "genome_index_dir" "reference/genome_index")
AUTO_INDEX=$(parse_yaml "$CONFIG_FILE" "auto_create_index" "true")
THREADS=$(parse_yaml "$CONFIG_FILE" "${ALIGNER}.threads" "8")

log_message "Configuration loaded successfully"
log_message "Aligner: $ALIGNER"
log_message "Read type: $READ_TYPE"
log_message "Threads: $THREADS"

################################################################################
# Check Dependencies
################################################################################

log_message "Checking system dependencies..."

check_command "samtools"

if [ "$ALIGNER" = "star" ]; then
    check_command "STAR"
elif [ "$ALIGNER" = "hisat2" ]; then
    check_command "hisat2"
    check_command "hisat2-build"
else
    error_exit "Unknown aligner: $ALIGNER (supported: star, hisat2)"
fi

log_message "System dependencies verified"

################################################################################
# Create Output Directory
################################################################################

mkdir -p "$OUTPUT_DIR"
LOG_DIR="${OUTPUT_DIR}/logs"
mkdir -p "$LOG_DIR"

################################################################################
# Check/Build Genome Index
################################################################################

INDEX_EXISTS=false

if [ "$ALIGNER" = "star" ]; then
    if [ -d "$GENOME_INDEX" ] && [ -f "${GENOME_INDEX}/SA" ]; then
        INDEX_EXISTS=true
        log_message "STAR genome index found: $GENOME_INDEX"
    fi
elif [ "$ALIGNER" = "hisat2" ]; then
    if [ -f "${GENOME_INDEX}.1.ht2" ]; then
        INDEX_EXISTS=true
        log_message "HISAT2 genome index found: $GENOME_INDEX"
    fi
fi

if [ "$INDEX_EXISTS" = false ]; then
    if [ "$AUTO_INDEX" = "true" ]; then
        log_message "Genome index not found, building index..."
        
        if [ -z "$GENOME_FASTA" ] || [ ! -f "$GENOME_FASTA" ]; then
            error_exit "Genome FASTA file required for indexing: $GENOME_FASTA"
        fi
        
        mkdir -p "$(dirname "$GENOME_INDEX")"
        
        if [ "$ALIGNER" = "star" ]; then
            SJDB_OVERHANG=$(parse_yaml "$CONFIG_FILE" "star.index.sjdbOverhang" "100")
            
            STAR_CMD="STAR --runMode genomeGenerate \
                --genomeDir $GENOME_INDEX \
                --genomeFastaFiles $GENOME_FASTA \
                --runThreadN $THREADS"
            
            if [ -n "$ANNOTATION_GTF" ] && [ -f "$ANNOTATION_GTF" ]; then
                STAR_CMD="$STAR_CMD --sjdbGTFfile $ANNOTATION_GTF --sjdbOverhang $SJDB_OVERHANG"
            fi
            
            log_message "Building STAR index..."
            eval "$STAR_CMD" > "${LOG_DIR}/star_index.log" 2>&1
            
        elif [ "$ALIGNER" = "hisat2" ]; then
            log_message "Building HISAT2 index..."
            hisat2-build -p "$THREADS" "$GENOME_FASTA" "$GENOME_INDEX" \
                > "${LOG_DIR}/hisat2_build.log" 2>&1
        fi
        
        log_message "Genome index built successfully"
    else
        error_exit "Genome index not found and auto_create_index is disabled"
    fi
fi

################################################################################
# Find FASTQ Files
################################################################################

log_message "Searching for FASTQ files in: $INPUT_DIR"

if [ ! -d "$INPUT_DIR" ]; then
    error_exit "Input directory not found: $INPUT_DIR"
fi

if [ "$READ_TYPE" = "PE" ]; then
    R1_PATTERN=$(parse_yaml "$CONFIG_FILE" "file_pattern_r1" "_R1_trimmed.fastq.gz")
    R2_PATTERN=$(parse_yaml "$CONFIG_FILE" "file_pattern_r2" "_R2_trimmed.fastq.gz")
    
    SAMPLES=$(find "$INPUT_DIR" -name "*${R1_PATTERN}" -type f | sed "s|${INPUT_DIR}/||" | sed "s|${R1_PATTERN}||" | sort -u)
else
    SE_PATTERN=$(parse_yaml "$CONFIG_FILE" "file_pattern_se" "_trimmed.fastq.gz")
    SAMPLES=$(find "$INPUT_DIR" -name "*${SE_PATTERN}" -type f | sed "s|${INPUT_DIR}/||" | sed "s|${SE_PATTERN}||" | sort -u)
fi

NUM_SAMPLES=$(echo "$SAMPLES" | wc -l)

if [ -z "$SAMPLES" ]; then
    error_exit "No FASTQ files found"
fi

log_message "Found $NUM_SAMPLES samples"

################################################################################
# Align Reads
################################################################################

log_message "Starting read alignment..."

PROCESSED=0
FAILED=0

for SAMPLE in $SAMPLES; do
    log_message "Aligning sample: $SAMPLE"
    
    if [ "$ALIGNER" = "star" ]; then
        if [ "$READ_TYPE" = "PE" ]; then
            R1="${INPUT_DIR}/${SAMPLE}${R1_PATTERN}"
            R2="${INPUT_DIR}/${SAMPLE}${R2_PATTERN}"
            READS="$R1 $R2"
        else
            SE="${INPUT_DIR}/${SAMPLE}${SE_PATTERN}"
            READS="$SE"
        fi
        
        STAR --genomeDir "$GENOME_INDEX" \
            --readFilesIn $READS \
            --readFilesCommand zcat \
            --outFileNamePrefix "${OUTPUT_DIR}/${SAMPLE}_" \
            --outSAMtype BAM SortedByCoordinate \
            --runThreadN "$THREADS" \
            --quantMode GeneCounts \
            > "${LOG_DIR}/${SAMPLE}_star.log" 2>&1
        
        BAM_FILE="${OUTPUT_DIR}/${SAMPLE}_Aligned.sortedByCoord.out.bam"
        
    elif [ "$ALIGNER" = "hisat2" ]; then
        if [ "$READ_TYPE" = "PE" ]; then
            R1="${INPUT_DIR}/${SAMPLE}${R1_PATTERN}"
            R2="${INPUT_DIR}/${SAMPLE}${R2_PATTERN}"
            READS="-1 $R1 -2 $R2"
        else
            SE="${INPUT_DIR}/${SAMPLE}${SE_PATTERN}"
            READS="-U $SE"
        fi
        
        BAM_FILE="${OUTPUT_DIR}/${SAMPLE}_aligned.bam"
        
        hisat2 -x "$GENOME_INDEX" \
            $READS \
            -p "$THREADS" \
            --summary-file "${OUTPUT_DIR}/${SAMPLE}_summary.txt" \
            2> "${LOG_DIR}/${SAMPLE}_hisat2.log" \
            | samtools view -bS - \
            | samtools sort -@ 4 -o "$BAM_FILE" -
    fi
    
    if [ $? -eq 0 ] && [ -f "$BAM_FILE" ]; then
        log_message "Indexing BAM file: $SAMPLE"
        samtools index "$BAM_FILE"
        
        log_message "Calculating alignment statistics: $SAMPLE"
        samtools flagstat "$BAM_FILE" > "${OUTPUT_DIR}/${SAMPLE}_flagstat.txt"
        
        ((PROCESSED++))
        log_message "Successfully aligned: $SAMPLE"
    else
        ((FAILED++))
        log_message "Failed to align: $SAMPLE"
    fi
done

################################################################################
# Generate Summary
################################################################################

SUMMARY_FILE="${OUTPUT_DIR}/alignment_summary.txt"

cat > "$SUMMARY_FILE" << EOF
=================================================================
              Read Alignment Summary
=================================================================

Analysis Date: $(date)
Configuration: $CONFIG_FILE

Input Directory: $INPUT_DIR
Output Directory: $OUTPUT_DIR

Aligner: $ALIGNER
Read Type: $READ_TYPE
Threads: $THREADS
Genome Index: $GENOME_INDEX

--- Results ---
Total Samples: $NUM_SAMPLES
Successfully Aligned: $PROCESSED
Failed: $FAILED

--- Output Files ---
BAM files: $OUTPUT_DIR
Statistics: $OUTPUT_DIR/*_flagstat.txt
Log files: $LOG_DIR

=================================================================
EOF

log_message "Alignment completed!"
log_message "Summary: $SUMMARY_FILE"
log_message "Aligned: $PROCESSED/$NUM_SAMPLES samples"

if [ $FAILED -gt 0 ]; then
    error_exit "$FAILED samples failed alignment"
fi

exit 0
