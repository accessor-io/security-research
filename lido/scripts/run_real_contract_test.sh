#!/bin/bash

set -e

echo "=========================================="
echo "Real Contract Precision Loss Test"
echo "=========================================="
echo ""

# Check if Foundry is installed
if ! command -v forge &> /dev/null; then
    echo "Foundry not found. Installing..."
    curl -L https://foundry.paradigm.xyz | bash
    source $HOME/.foundry/bin/foundryup
fi

# Navigate to test directory
cd "$(dirname "$0")"

echo "Setting up Foundry config for mainnet fork..."
echo ""

# Create or update foundry.toml for mainnet fork
cat > foundry.toml << EOF
[profile.default]
src = "test"
out = "out"
libs = ["lib", "core"]
rpc_endpoints = {
    mainnet = "https://eth.llamarpc.com"
}
EOF

echo "Running real contract tests on mainnet fork..."
echo ""

# Run tests with mainnet fork
forge test --fork-url https://eth.llamarpc.com --match-test testRealProtocolState -vvv
echo ""

forge test --fork-url https://eth.llamarpc.com --match-test testDirectLidoDeposits -vvv
echo ""

forge test --fork-url https://eth.llamarpc.com --match-test testAaveIntegration -vvv
echo ""

forge test --fork-url https://eth.llamarpc.com --match-test testCurveIntegration -vvv
echo ""

forge test --fork-url https://eth.llamarpc.com --match-test testWithdrawalPrecisionLoss -vvv
echo ""

echo "=========================================="
echo "All tests completed"
echo "=========================================="


