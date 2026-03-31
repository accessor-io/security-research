#!/bin/bash

# Script to run local chain and demonstrate proofs

set -e

echo "=========================================="
echo "LIDO VULNERABILITY PROOFS - LOCAL CHAIN"
echo "=========================================="
echo ""

# Check for Foundry
if ! command -v forge &> /dev/null && [ ! -f ~/.foundry/bin/forge ]; then
    echo "ERROR: Foundry not found. Installing..."
    curl -L https://foundry.paradigm.xyz | bash
    source ~/.zshenv 2>/dev/null || true
    foundryup
fi

# Add foundry to PATH if needed
if [ -f ~/.foundry/bin/forge ]; then
    export PATH="$HOME/.foundry/bin:$PATH"
fi

echo "Starting Anvil local chain..."
echo ""

# Start Anvil in background
anvil --port 8545 --host 0.0.0.0 > anvil.log 2>&1 &
ANVIL_PID=$!

# Wait for Anvil to start
sleep 3

echo "Anvil started (PID: $ANVIL_PID)"
echo "RPC URL: http://localhost:8545"
echo ""

# Get first account private key
PRIVATE_KEY=$(anvil --help 2>&1 | grep -A 5 "Accounts" | tail -1 | awk '{print $1}' || echo "0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80")

echo "Using account: $(cast wallet address $PRIVATE_KEY 2>/dev/null || echo '0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266')"
echo ""

# Install dependencies if needed
if [ ! -d "lib" ]; then
    echo "Installing dependencies..."
    forge install OpenZeppelin/openzeppelin-contracts --no-commit 2>&1 | grep -v "Installing" || true
    forge install foundry-rs/forge-std --no-commit 2>&1 | grep -v "Installing" || true
fi

# Compile contracts
echo "Compiling contracts..."
forge build 2>&1 | tail -5

echo ""
echo "=========================================="
echo "DEPLOYING PROOF CONTRACTS"
echo "=========================================="
echo ""

# Deploy proofs
export PRIVATE_KEY=$PRIVATE_KEY
forge script script/DeployProofs.s.sol \
    --rpc-url http://localhost:8545 \
    --broadcast \
    --skip-simulation \
    2>&1 | tee deployment.log

echo ""
echo "=========================================="
echo "RUNNING PROOF TESTS"
echo "=========================================="
echo ""

# Run tests
forge test --rpc-url http://localhost:8545 -vvv 2>&1 | tee test_results.log

echo ""
echo "=========================================="
echo "PROOF DEMONSTRATION COMPLETE"
echo "=========================================="
echo ""
echo "Anvil is running in background (PID: $ANVIL_PID)"
echo "To stop: kill $ANVIL_PID"
echo ""
echo "View logs:"
echo "  - Anvil: tail -f anvil.log"
echo "  - Deployment: cat deployment.log"
echo "  - Tests: cat test_results.log"
echo ""
echo "Interact with contracts using cast:"
echo "  cast call <CONTRACT_ADDRESS> '<function>()' --rpc-url http://localhost:8545"
echo ""

# Keep script running
echo "Press Ctrl+C to stop Anvil and exit"
trap "kill $ANVIL_PID 2>/dev/null; exit" INT TERM
wait $ANVIL_PID


