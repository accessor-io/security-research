#!/bin/bash
# Metasploit Investigation Runner
# Runs Metasploit console with investigation script

echo "Starting Metasploit Investigation for 151.101.41.91"
echo "=================================================="
echo ""

# Check if msfconsole is available
if ! command -v msfconsole &> /dev/null; then
    echo "ERROR: Metasploit Framework (msfconsole) not found"
    echo ""
    echo "Installation options:"
    echo "  macOS: brew install metasploit"
    echo "  Linux: apt-get install metasploit-framework"
    echo "  Or download from: https://www.metasploit.com/download"
    exit 1
fi

# Check if resource script exists
if [ ! -f "metasploit_investigation.rc" ]; then
    echo "ERROR: metasploit_investigation.rc not found"
    exit 1
fi

# Run Metasploit with resource script
echo "Running Metasploit console..."
echo ""

msfconsole -r metasploit_investigation.rc

echo ""
echo "Investigation complete. Check Metasploit workspace for results."


