#!/bin/bash

# Quick setup for new Tenderly fork
# Usage: source tenderly_config.sh (after updating RPC URL), then run this script

if [ -z "$TENDERLY_RPC_URL" ]; then
    echo "ERROR: TENDERLY_RPC_URL not set!"
    echo "Please update tenderly_config.sh with your new Tenderly RPC URL first."
    exit 1
fi

echo "=== Tenderly Fork Quick Setup ==="
echo "RPC URL: $TENDERLY_RPC_URL"
echo ""

# Step 1: Fund account (if needed)
echo "Step 1: Checking account balance..."
BALANCE=$(cast balance --rpc-url "$TENDERLY_RPC_URL" "$AUTHORIZED" 2>/dev/null | head -1)
echo "Account balance: $BALANCE"
if [ "$(cast --to-unit "$BALANCE" ether 2>/dev/null | head -1)" = "0" ]; then
    echo "Account needs funding. Fund from Tenderly dashboard or use:"
    echo "  cast send --rpc-url $TENDERLY_RPC_URL --unlocked --value 1ether $AUTHORIZED"
fi

echo ""
echo "Step 2: Deploying malicious vault..."
forge script script/DeployVaultFixed.s.sol:DeployVaultFixed \
    --rpc-url "$TENDERLY_RPC_URL" \
    --broadcast \
    --sender "$AUTHORIZED" \
    --unlocked \
    --skip-simulation

echo ""
echo "Step 3: Extracting vault address..."
LATEST_RUN=$(ls -t broadcast/DeployVaultFixed.s.sol/*/run-*.json 2>/dev/null | head -1)
if [ -n "$LATEST_RUN" ]; then
    VAULT_ADDR=$(jq -r '.transactions[0].contractAddress // empty' "$LATEST_RUN" 2>/dev/null)
    if [ -n "$VAULT_ADDR" ] && [ "$VAULT_ADDR" != "null" ]; then
        echo "Malicious vault deployed at: $VAULT_ADDR"
        echo ""
        echo "Update tenderly_config.sh with:"
        echo "  export MALICIOUS_VAULT=\"$VAULT_ADDR\""
    else
        echo "Could not extract vault address. Check: $LATEST_RUN"
    fi
else
    echo "No deployment file found. Check broadcast folder."
fi

echo ""
echo "Setup complete!"
echo ""
echo "Next: Update MALICIOUS_VAULT in tenderly_config.sh, then run deposit/exploit scripts"






