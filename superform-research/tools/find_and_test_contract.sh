#!/bin/bash
# Find and test the vulnerable contract on Tenderly

set -e

TENDERLY_RPC="https://virtual.mainnet.eu.rpc.tenderly.co/af71cdfb-975a-4e1e-8b81-2e5fa5c14138"
FUNC_SELECTOR="0x2c1c0ba4"  # singleDirectMultiVaultWithdraw

echo "=========================================="
echo "FINDING VULNERABLE CONTRACT"
echo "=========================================="
echo ""

# If contract address provided, use it
if [ -n "$1" ]; then
    CONTRACT="$1"
    echo "Using provided contract: $CONTRACT"
else
    echo "ERROR: Contract address required!"
    echo ""
    echo "Usage: $0 <CONTRACT_ADDRESS>"
    echo ""
    echo "The contract should have function selector: $FUNC_SELECTOR"
    echo "This is the contract with singleDirectMultiVaultWithdraw"
    echo ""
    echo "Example:"
    echo "  $0 0xf7de3c70f2db39a188a81052d2f3c8e3e217822a"
    exit 1
fi

CONTRACT="$1"

echo "Contract: $CONTRACT"
echo "RPC: $TENDERLY_RPC"
echo ""

# Verify contract
echo "1. Verifying contract..."
CODE=$(cast code "$CONTRACT" --rpc-url "$TENDERLY_RPC")
if [ ${#CODE} -lt 100 ]; then
    echo "   ERROR: Contract has no code!"
    exit 1
fi
echo "   Contract has code: ${#CODE} characters"
echo ""

# Check for function selector in bytecode
echo "2. Checking for function selector $FUNC_SELECTOR..."
if echo "$CODE" | grep -q "${FUNC_SELECTOR:2}"; then
    echo "   Function selector found in bytecode!"
else
    echo "   WARNING: Function selector not found in bytecode"
    echo "   (This might be a proxy - check implementation)"
fi
echo ""

# Read storage
echo "3. Reading critical storage slots..."
SLOT0=$(cast storage "$CONTRACT" 0 --rpc-url "$TENDERLY_RPC")
SLOT1=$(cast storage "$CONTRACT" 1 --rpc-url "$TENDERLY_RPC")
SLOT2=$(cast storage "$CONTRACT" 2 --rpc-url "$TENDERLY_RPC")

echo "   Slot 0 (owner/admin): $SLOT0"
echo "   Slot 1: $SLOT1"
echo "   Slot 2 (withdrawal counter): $SLOT2"
echo ""

# Check balance
echo "4. Contract balance..."
BALANCE=$(cast balance "$CONTRACT" --rpc-url "$TENDERLY_RPC")
echo "   Balance: $(cast --to-unit "$BALANCE" ether) ETH"
echo ""

# Check implementation if proxy
echo "5. Checking if proxy (DELEGATECALL pattern)..."
IMPLEMENTATION_SLOT="0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc"
IMPLEMENTATION=$(cast storage "$CONTRACT" "$IMPLEMENTATION_SLOT" --rpc-url "$TENDERLY_RPC" | cut -c 27-66)
if [ "$IMPLEMENTATION" != "0000000000000000000000000000000000000000" ]; then
    echo "   Implementation: 0x$IMPLEMENTATION"
    echo "   This is a proxy contract"
else
    echo "   Not a standard proxy (or implementation slot different)"
fi
echo ""

echo "=========================================="
echo "CONTRACT VERIFIED - READY FOR EXPLOIT TEST"
echo "=========================================="
echo ""
echo "Next: Deploy malicious vault and test reentrancy"
echo ""







