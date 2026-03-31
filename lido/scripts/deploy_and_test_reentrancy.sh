#!/bin/bash

set -e

echo "=========================================="
echo "Deploy Reentrancy Test Contracts"
echo "=========================================="
echo ""

# Check if Foundry is installed
if ! command -v forge &> /dev/null; then
    echo "Foundry not found. Installing..."
    curl -L https://foundry.paradigm.xyz | bash
    source $HOME/.foundry/bin/foundryup
fi

# Check if Anvil is running
if pgrep -x "anvil" > /dev/null; then
    echo "Anvil is already running. Stopping it..."
    killall anvil || true
    sleep 2
fi

# Start Anvil
echo "Starting Anvil..."
anvil > /tmp/anvil.log 2>&1 &
ANVIL_PID=$!
echo "Anvil started with PID $ANVIL_PID"
sleep 3

# Set RPC URL
export RPC_URL="http://127.0.0.1:8545"
export PRIVATE_KEY="0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80"
export ADDRESS="0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266"

echo ""
echo "Deploying MockLido contract..."
MOCK_LIDO_OUTPUT=$(forge create contracts/MockLido.sol:MockLido \
    --rpc-url $RPC_URL \
    --private-key $PRIVATE_KEY 2>&1)
MOCK_LIDO=$(echo "$MOCK_LIDO_OUTPUT" | grep "Deployed to:" | awk '{print $3}')

echo "MockLido deployed at: $MOCK_LIDO"
echo ""

echo "Deploying MaliciousPostTokenRebaseReceiver contract..."
MALICIOUS_OUTPUT=$(forge create contracts/MaliciousPostTokenRebaseReceiver.sol:MaliciousPostTokenRebaseReceiver \
    --constructor-args $MOCK_LIDO \
    --rpc-url $RPC_URL \
    --private-key $PRIVATE_KEY 2>&1)
MALICIOUS=$(echo "$MALICIOUS_OUTPUT" | grep "Deployed to:" | awk '{print $3}')

echo "MaliciousPostTokenRebaseReceiver deployed at: $MALICIOUS"
echo ""

echo "Setting PostTokenRebaseReceiver on MockLido..."
cast send $MOCK_LIDO \
    "setPostTokenRebaseReceiver(address)" \
    $MALICIOUS \
    --rpc-url $RPC_URL \
    --private-key $PRIVATE_KEY \
    > /dev/null

echo "PostTokenRebaseReceiver set to: $MALICIOUS"
echo ""

# Save addresses
echo "MOCK_LIDO=$MOCK_LIDO" > /tmp/reentrancy_addresses.env
echo "MALICIOUS=$MALICIOUS" >> /tmp/reentrancy_addresses.env
echo "RPC_URL=$RPC_URL" >> /tmp/reentrancy_addresses.env

echo "=========================================="
echo "Contract Addresses:"
echo "=========================================="
echo "MockLido: $MOCK_LIDO"
echo "MaliciousPostTokenRebaseReceiver: $MALICIOUS"
echo "RPC URL: $RPC_URL"
echo ""
echo "Addresses saved to: /tmp/reentrancy_addresses.env"
echo ""

echo "Ready for raw calls. Run test_raw_reentrancy_calls.sh next."
echo ""

