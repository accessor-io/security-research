#!/bin/bash
# Manual File Recovery Script for macOS

echo "=== File Recovery Tool ==="
echo ""

# Check for Time Machine backups
echo "[1] Checking Time Machine backups..."
if [ -d "/Volumes/Backups.backupdb" ]; then
    echo "Time Machine backups found!"
    ls -la /Volumes/Backups.backupdb/*/latest/Users/*/ 2>/dev/null | head -10
else
    echo "No Time Machine backups mounted"
fi

echo ""
echo "[2] Checking Trash..."
if [ -d ~/.Trash ]; then
    echo "Files in Trash:"
    ls -lah ~/.Trash | head -20
fi

echo ""
echo "[3] Searching for recent files..."
find /Users/acc -type f -mtime -7 2>/dev/null | head -30

echo ""
echo "[4] Checking for hidden files..."
find /Users/acc -type f -name ".*" 2>/dev/null | head -20

echo ""
echo "[5] Checking disk space and recovery possibilities..."
df -h /

echo ""
echo "[6] Checking for .DS_Store files (can indicate directories)..."
find /Users/acc -name ".DS_Store" 2>/dev/null | head -20

echo ""
echo "=== Recovery Options ==="
echo ""
echo "To recover deleted files, try:"
echo "1. Check Time Machine: tmutil listbackups"
echo "2. Use PhotoRec/testdisk: brew install testdisk"
echo "3. Check for version control (git): find /Users/acc -name '.git' -type d"
echo "4. Check cloud-agent directory: ls -la /Users/acc/cloud-agent/"
echo ""
echo "For deeper recovery, install testdisk:"
echo "  brew install testdisk"
echo "  sudo photorec"

