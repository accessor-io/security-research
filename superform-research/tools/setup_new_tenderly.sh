#!/bin/bash

# Setup script for new Tenderly fork
# Usage: ./setup_new_tenderly.sh <NEW_TENDERLY_RPC_URL>

if [ -z "$1" ]; then
    echo "Usage: ./setup_new_tenderly.sh <NEW_TENDERLY_RPC_URL>"
    echo "Example: ./setup_new_tenderly.sh https://virtual.mainnet.eu.rpc.tenderly.co/xxxxx-xxxxx-xxxxx"
    exit 1
fi

NEW_RPC_URL="$1"
AUTHORIZED=0xC417496D46eD390514cEABE2297ec6d65Df214a4

echo "Setting up new Tenderly fork..."
echo "RPC URL: $NEW_RPC_URL"
echo ""

# Step 1: Fund the authorized account
echo "Step 1: Funding authorized account with 1 ETH..."
cast send --rpc-url "$NEW_RPC_URL" --unlocked --value 1ether "$AUTHORIZED" 2>&1 || echo "Note: You may need to fund manually from Tenderly dashboard"

echo ""
echo "Step 2: Deploying malicious vault..."
forge script script/DeployVaultFixed.s.sol:DeployVaultFixed \
    --rpc-url "$NEW_RPC_URL" \
    --broadcast \
    --sender "$AUTHORIZED" \
    --unlocked \
    --skip-simulation

echo ""
echo "Step 3: Getting deployed vault address..."
VAULT_ADDRESS=$(forge script script/DeployVaultFixed.s.sol:DeployVaultFixed \
    --rpc-url "$NEW_RPC_URL" \
    --json 2>/dev/null | jq -r '.returns.deployedVault.value // empty')

if [ -z "$VAULT_ADDRESS" ]; then
    echo "Could not get vault address from script. Check broadcast folder."
    VAULT_ADDRESS=$(jq -r '.transactions[0].contractAddress' broadcast/DeployVaultFixed.s.sol/*/run-latest.json 2>/dev/null | head -1)
fi

if [ -n "$VAULT_ADDRESS" ] && [ "$VAULT_ADDRESS" != "null" ]; then
    echo "Malicious vault deployed at: $VAULT_ADDRESS"
    echo ""
    echo "Update your scripts with:"
    echo "  - RPC URL: $NEW_RPC_URL"
    echo "  - MALICIOUS_VAULT: $VAULT_ADDRESS"
else
    echo "Could not determine vault address. Check the deployment transaction."
fi

echo ""
echo "Setup complete!"
echo ""
echo "Next steps:"
echo "1. Update scripts with new RPC URL: $NEW_RPC_URL"
echo "2. Update MALICIOUS_VAULT constant with: $VAULT_ADDRESS"
echo "3. Run deposit script to get SuperPositions"
echo "4. Run exploit script"






