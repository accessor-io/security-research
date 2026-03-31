#!/bin/bash
# Metasploit Framework Installation Script
# Run this script manually - it requires sudo password

echo "=========================================="
echo "Metasploit Framework Installation"
echo "=========================================="
echo ""

# Check if already installed
if command -v msfconsole &> /dev/null; then
    echo "Metasploit Framework is already installed!"
    msfconsole --version
    exit 0
fi

# Check for Homebrew
if ! command -v brew &> /dev/null; then
    echo "ERROR: Homebrew not found"
    echo "Install Homebrew first:"
    echo "  /bin/bash -c \"\$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)\""
    exit 1
fi

echo "Installing Metasploit Framework..."
echo "Note: This requires sudo password for package installation"
echo ""

# Install via Homebrew
brew install metasploit

# Verify installation
if command -v msfconsole &> /dev/null; then
    echo ""
    echo "=========================================="
    echo "Installation Successful!"
    echo "=========================================="
    echo ""
    msfconsole --version
    echo ""
    echo "You can now run:"
    echo "  ./run_metasploit_investigation.sh"
    echo "  or"
    echo "  msfconsole -r metasploit_investigation.rc"
else
    echo ""
    echo "Installation may have failed. Please check the output above."
    echo ""
    echo "Alternative installation method:"
    echo "  curl https://raw.githubusercontent.com/rapid7/metasploit-omnibus/master/config/templates/metasploit-framework-wrappers/msfupdate.erb | sudo sh"
fi


