#!/bin/bash

set -e

echo "=========================================="
echo "Large Amount Precision Loss Test"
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

echo "Running Foundry tests..."
echo ""

# Run the test
forge test --match-test testManyLargeDeposits -vvv
echo ""

forge test --match-test testVariousLargeDepositSizes -vvv
echo ""

forge test --match-test testProtocolAggregation -vvv
echo ""

forge test --match-test testWithdrawalPrecisionLoss -vvv
echo ""

forge test --match-test testCompoundPrecisionLoss -vvv
echo ""

echo "=========================================="
echo "All tests completed"
echo "=========================================="


