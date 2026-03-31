#!/bin/bash

set -e

echo "=========================================="
echo "Deploy Reentrancy Test Contracts"
echo "=========================================="
echo ""

# Check if Anvil is running
if ! pgrep -x "anvil" > /dev/null; then
    echo "Starting Anvil..."
    anvil > /tmp/anvil.log 2>&1 &
    ANVIL_PID=$!
    echo "Anvil started with PID $ANVIL_PID"
    sleep 3
fi

export RPC_URL="http://127.0.0.1:8545"
export PRIVATE_KEY="0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80"
export ADDRESS="0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266"

echo "Deploying MockLido contract..."
MOCK_LIDO_OUTPUT=$(forge create contracts/MockLido.sol:MockLido \
    --rpc-url $RPC_URL \
    --private-key $PRIVATE_KEY \
    --broadcast 2>&1)

echo "$MOCK_LIDO_OUTPUT"

# Extract address from output - look for "Deployed to:" line
MOCK_LIDO=$(echo "$MOCK_LIDO_OUTPUT" | grep "Deployed to:" | awk '{print $3}' | head -1)

if [ -z "$MOCK_LIDO" ]; then
    echo "Failed to extract MockLido address"
    exit 1
fi

echo ""
echo "MockLido deployed at: $MOCK_LIDO"
echo ""

echo "Deploying MaliciousPostTokenRebaseReceiver contract..."
MALICIOUS_OUTPUT=$(forge create contracts/MaliciousPostTokenRebaseReceiver.sol:MaliciousPostTokenRebaseReceiver \
    --constructor-args $MOCK_LIDO \
    --rpc-url $RPC_URL \
    --private-key $PRIVATE_KEY \
    --broadcast 2>&1)

echo "$MALICIOUS_OUTPUT"

MALICIOUS=$(echo "$MALICIOUS_OUTPUT" | grep "Deployed to:" | awk '{print $3}' | head -1)

if [ -z "$MALICIOUS" ]; then
    echo "Failed to extract Malicious address"
    exit 1
fi

echo ""
echo "MaliciousPostTokenRebaseReceiver deployed at: $MALICIOUS"
echo ""

echo "Setting PostTokenRebaseReceiver on MockLido..."
cast send $MOCK_LIDO \
    "setPostTokenRebaseReceiver(address)" \
    $MALICIOUS \
    --rpc-url $RPC_URL \
    --private-key $PRIVATE_KEY \
    > /dev/null 2>&1

echo "PostTokenRebaseReceiver set"
echo ""

# Save addresses
cat > /tmp/reentrancy_addresses.env << EOF
MOCK_LIDO=$MOCK_LIDO
MALICIOUS=$MALICIOUS
RPC_URL=$RPC_URL
EOF

echo "=========================================="
echo "Contract Addresses:"
echo "=========================================="
echo "MockLido: $MOCK_LIDO"
echo "MaliciousPostTokenRebaseReceiver: $MALICIOUS"
echo "RPC URL: $RPC_URL"
echo ""
echo "Addresses saved to: /tmp/reentrancy_addresses.env"
echo ""

