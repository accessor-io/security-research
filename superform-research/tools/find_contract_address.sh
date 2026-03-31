#!/bin/bash
# Find the contract address with singleDirectMultiVaultWithdraw function

set -e

TENDERLY_RPC="https://virtual.mainnet.eu.rpc.tenderly.co/af71cdfb-975a-4e1e-8b81-2e5fa5c14138"
FUNC_SELECTOR="0x2c1c0ba4"  # singleDirectMultiVaultWithdraw

echo "=========================================="
echo "FINDING CONTRACT ADDRESS"
echo "=========================================="
echo ""
echo "Function selector: $FUNC_SELECTOR (singleDirectMultiVaultWithdraw)"
echo "Tenderly RPC: $TENDERLY_RPC"
echo ""

# Method 1: Check if there's a transaction in the fork
echo "1. Checking recent transactions in fork..."
LATEST_BLOCK=$(cast block-number --rpc-url "$TENDERLY_RPC")
echo "   Latest block: $LATEST_BLOCK"
echo ""

# Method 2: Check Tenderly URL for transaction info
echo "2. Tenderly URL analysis..."
echo "   URL: https://virtual.mainnet.eu.rpc.tenderly.co/af71cdfb-975a-4e1e-8b81-2e5fa5c14138"
echo "   This is a Tenderly fork - check Tenderly dashboard for transaction details"
echo ""

# Method 3: Try to find contract by checking known addresses
echo "3. Checking known related addresses..."
KNOWN_ADDRESSES=(
    "0xf7de3c70f2db39a188a81052d2f3c8e3e217822a"  # Permission contract
    "0xbb51273d6c746910c7c06fe718f30c936170fed0"  # Implementation
    "0x17a332dc7b40ae701485023b219e9d6f493a2514"  # Permission contract
)

for addr in "${KNOWN_ADDRESSES[@]}"; do
    echo "   Checking $addr..."
    CODE=$(cast code "$addr" --rpc-url "$TENDERLY_RPC" 2>/dev/null || echo "")
    if [ ${#CODE} -gt 100 ]; then
        if echo "$CODE" | grep -q "${FUNC_SELECTOR:2}"; then
            echo "   ✓ FOUND! Contract has function: $addr"
            echo ""
            echo "=========================================="
            echo "CONTRACT FOUND: $addr"
            echo "=========================================="
            exit 0
        else
            echo "   - Has code but not the function"
        fi
    else
        echo "   - No code or doesn't exist"
    fi
done
echo ""

# Method 4: Instructions for manual search
echo "4. Manual search methods:"
echo ""
echo "   A. Check Tenderly Dashboard:"
echo "      - Go to Tenderly dashboard"
echo "      - Look at the transaction that created this fork"
echo "      - Find the 'to' address (contract address)"
echo ""
echo "   B. Check transaction receipt:"
echo "      - If you have a transaction hash, use:"
echo "        cast receipt <TX_HASH> --rpc-url $TENDERLY_RPC"
echo ""
echo "   C. Search by function selector:"
echo "      - The contract should have bytecode containing:"
echo "        ${FUNC_SELECTOR:2} (without 0x prefix)"
echo ""
echo "   D. Check if it's a proxy:"
echo "      - The contract might be a proxy"
echo "      - Implementation: 0xbb51273d6c746910c7c06fe718f30c936170fed0"
echo "      - Look for proxy contracts that delegatecall to this"
echo ""

echo "=========================================="
echo "NEXT STEPS"
echo "=========================================="
echo ""
echo "Once you have the contract address, run:"
echo "  ./find_and_test_contract.sh <CONTRACT_ADDRESS>"
echo ""

