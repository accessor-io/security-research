#!/bin/bash

# SuperForm Mint Stress Test Runner
# Runs the comprehensive stress testing framework for minting vulnerabilities

echo "=== SuperForm Mint Stress Test Framework ==="
echo "Testing minting vulnerabilities in SuperForm vaults"
echo ""

# Create temporary directory with minimal dependencies
TEMP_DIR="/tmp/superform_stress_test_$$"
mkdir -p "$TEMP_DIR"

echo "Setting up test environment..."

# Copy only necessary files
cp test/SuperformMintStressTest.t.sol "$TEMP_DIR/"
cp -r src "$TEMP_DIR/"
echo '[profile.default]
src = "src:test"
out = "out"
libs = ["lib"]
remappings = ["forge-std/=lib/forge-std/src/"]
solc_version = "0.8.20"
optimizer = false
via_ir = false
ffi = true' > "$TEMP_DIR/foundry.toml"

# Create minimal lib directory with forge-std
mkdir -p "$TEMP_DIR/lib"
if [ -d "lib/forge-std" ]; then
    cp -r lib/forge-std "$TEMP_DIR/lib/"
fi

cd "$TEMP_DIR"

echo "Running stress tests..."

# Run the tests with specific configuration
FOUNDRY_PROFILE=stress_test forge test --match-contract SuperformMintStressTest -v --ffi

# Cleanup
cd - > /dev/null
rm -rf "$TEMP_DIR"

echo ""
echo "Stress test completed."
