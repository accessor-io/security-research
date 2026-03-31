#!/bin/bash

# Script to systematically analyze JavaScript files for 32-byte hex strings
# Usage: ./analyze_hex_strings.sh <url_list_file>

URL_FILE="$1"
OUTPUT_DIR="hex_analysis_results"
mkdir -p "$OUTPUT_DIR"

echo "Starting systematic analysis of $(wc -l < "$URL_FILE") JavaScript URLs..."
echo "Results will be saved to $OUTPUT_DIR/"

count=0
while IFS= read -r url; do
    count=$((count + 1))
    echo "[$count] Analyzing: $url"
    
    # Extract filename from URL for output file
    filename=$(basename "$url" | sed 's/\?.*//' | sed 's/\.[^.]*$//')
    output_file="$OUTPUT_DIR/${count}_${filename}_hex_strings.txt"
    
    # Download and extract 64-character hex strings (32 bytes)
    {
        echo "URL: $url"
        echo "Timestamp: $(date)"
        echo "Hex strings found:"
        curl -s --max-time 30 "$url" | grep -o '\b[a-fA-F0-9]\{64\}\b' | sort | uniq
        echo "---"
    } > "$output_file"
    
    # Show progress
    hex_count=$(grep -c '^[a-fA-F0-9]\{64\}$' "$output_file" 2>/dev/null || echo "0")
    echo "  -> Found $hex_count hex strings"
    
    # Small delay to be respectful
    sleep 1
    
done < "$URL_FILE"

echo "Analysis complete. Results in $OUTPUT_DIR/"
