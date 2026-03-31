#!/bin/bash

# Standalone script to install ALL dependencies for the exploit
# Run this if you want to install dependencies separately

set -e

cd "$(dirname "$0")/exploit_current"

echo "Installing all dependencies for Superform Exploit..."

# Create foundry.toml if it doesn't exist
if [ ! -f "foundry.toml" ]; then
    echo "Creating foundry.toml..."
    cat > foundry.toml << 'EOF'
[profile.default]
src = "src"
out = "out"
libs = ["lib"]
solc_version = "0.8.23"
optimizer = true
optimizer_runs = 200
via_ir = false
EOF
fi

# Install forge-std
echo "Installing forge-std..."
forge install foundry-rs/forge-std --no-commit --no-git || \
forge install https://github.com/foundry-rs/forge-std --no-commit --no-git || \
echo "Warning: Could not install forge-std"

# Install OpenZeppelin if needed
if grep -qr "openzeppelin\|@openzeppelin" src/ 2>/dev/null; then
    echo "Installing OpenZeppelin contracts..."
    forge install OpenZeppelin/openzeppelin-contracts --no-commit --no-git || \
    echo "Warning: Could not install OpenZeppelin"
fi

echo ""
echo "Dependencies installed!"
echo "Run: forge build"
