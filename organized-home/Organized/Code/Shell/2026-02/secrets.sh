#!/bin/bash

# Usage: ./hunt.sh https://example.com
TARGET=$1
OUTPUT_DIR="recon_$(date +%F)"
mkdir -p "$OUTPUT_DIR"

echo "[+] Starting Katana on $TARGET..."

# 1. Run Katana with JSLuice and Headless mode
# 2. Extract results and filter for 32-byte/256-bit patterns
# 3. Save unique findings to a file
katana -u "$TARGET" -jc -jsl -hl -d 3 -silent | \
grep -EE '([a-f0-9]{64}|[A-Za-z0-9+/]{43}=)' > "$OUTPUT_DIR/entropy_secrets.txt"

# Search for common keyword patterns and save to a separate file
katana -u "$TARGET" -jc -jsl -silent -mr "(?i)(apikey|secret|access_token|aws_secret|firebase_config)" \
>> "$OUTPUT_DIR/keyword_matches.txt"

echo "[+] Scan complete."
echo "[*] Entropy secrets saved to: $OUTPUT_DIR/entropy_secrets.txt"
echo "[*] Keyword matches saved to: $OUTPUT_DIR/keyword_matches.txt"
