#!/bin/bash
# Check Tenderly transaction to find contract address

set -e

TENDERLY_RPC="https://virtual.mainnet.eu.rpc.tenderly.co/af71cdfb-975a-4e1e-8b81-2e5fa5c14138"

echo "=========================================="
echo "FINDING CONTRACT FROM TENDERLY TRANSACTION"
echo "=========================================="
echo ""

# If transaction hash provided
if [ -n "$1" ]; then
    TX_HASH="$1"
    echo "Transaction hash: $TX_HASH"
    echo ""
    
    echo "Getting transaction receipt..."
    cast receipt "$TX_HASH" --rpc-url "$TENDERLY_RPC" --json > /tmp/tx_receipt.json 2>&1 || {
        echo "ERROR: Could not get transaction receipt"
        echo "Make sure transaction exists in the fork"
        exit 1
    }
    
    # Extract contract address (to field)
    CONTRACT=$(cat /tmp/tx_receipt.json | grep -o '"to":"[^"]*"' | cut -d'"' -f4)
    
    if [ -n "$CONTRACT" ] && [ "$CONTRACT" != "null" ]; then
        echo "Contract address: $CONTRACT"
        echo ""
        echo "Verifying contract..."
        CODE=$(cast code "$CONTRACT" --rpc-url "$TENDERLY_RPC" 2>/dev/null || echo "")
        if [ ${#CODE} -gt 100 ]; then
            echo "✓ Contract has code: ${#CODE} characters"
            
            # Check for function selector
            FUNC_SELECTOR="0x2c1c0ba4"
            if echo "$CODE" | grep -q "${FUNC_SELECTOR:2}"; then
                echo "✓ Contract has function selector $FUNC_SELECTOR"
                echo ""
                echo "=========================================="
                echo "CONTRACT FOUND: $CONTRACT"
                echo "=========================================="
                echo ""
                echo "Run test with:"
                echo "  ./find_and_test_contract.sh $CONTRACT"
                exit 0
            else
                echo "⚠ Contract doesn't have the function selector"
            fi
        else
            echo "⚠ Contract has no code"
        fi
    else
        echo "ERROR: Could not extract contract address from transaction"
    fi
else
    echo "Usage: $0 <TRANSACTION_HASH>"
    echo ""
    echo "This script extracts the contract address from a Tenderly transaction"
    echo ""
    echo "To find the transaction hash:"
    echo "1. Go to Tenderly dashboard"
    echo "2. Look at the transaction that created this fork"
    echo "3. Copy the transaction hash"
    echo "4. Run: $0 <TX_HASH>"
    echo ""
    echo "Or check recent transactions:"
    echo "  cast block latest --rpc-url $TENDERLY_RPC"
fi







