#!/bin/bash
# Quick test to see if we can run Metasploit commands

if command -v msfconsole &> /dev/null; then
    echo "Metasploit is installed!"
    echo "Running quick test..."
    msfconsole -q -x "version; exit" 2>&1 | head -5
else
    echo "Metasploit Framework not installed"
    echo ""
    echo "To install on macOS:"
    echo "  brew install metasploit"
    echo ""
    echo "Or download from: https://www.metasploit.com/download"
fi
