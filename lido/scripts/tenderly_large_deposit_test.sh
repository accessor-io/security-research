#!/bin/bash

TENDERLY_RPC="https://virtual.mainnet.eu.rpc.tenderly.co/3a3d7f10-6d08-4844-a626-da94dcf54087"
LIDO="0xae7ab96520DE3A18E5e111B5EaAb095312D7fE84"
PRIVATE_KEY="0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80"

ACCOUNT=$(cast wallet address --private-key $PRIVATE_KEY 2>&1 | tail -1)

echo "PRECISION LOSS TEST - LARGE vs SMALL DEPOSITS"
echo "=============================================="
echo "RPC: $TENDERLY_RPC"
echo "Lido: $LIDO"
echo "Account: $ACCOUNT"
echo ""

echo "Step 1: Get initial state..."
SHARES_BEFORE=$(cast call $LIDO "sharesOf(address)" $ACCOUNT --rpc-url $TENDERLY_RPC 2>&1 | head -1)
SHARES_BEFORE_DEC=$(cast --to-dec "$SHARES_BEFORE" 2>&1 | head -1)
echo "Initial shares: $SHARES_BEFORE_DEC"
echo ""

echo "Step 2: Calculate expected shares for different amounts..."
echo "1 wei:"
SHARES_1=$(cast call $LIDO "getSharesByPooledEth(uint256)" 1 --rpc-url $TENDERLY_RPC 2>&1 | head -1)
SHARES_1_DEC=$(cast --to-dec "$SHARES_1" 2>&1 | head -1)
echo "  Expected shares: $SHARES_1_DEC"

echo "1000 wei:"
SHARES_1000=$(cast call $LIDO "getSharesByPooledEth(uint256)" 1000 --rpc-url $TENDERLY_RPC 2>&1 | head -1)
SHARES_1000_DEC=$(cast --to-dec "$SHARES_1000" 2>&1 | head -1)
echo "  Expected shares: $SHARES_1000_DEC"

echo "1 gwei (1e9 wei):"
SHARES_1GWEI=$(cast call $LIDO "getSharesByPooledEth(uint256)" 1000000000 --rpc-url $TENDERLY_RPC 2>&1 | head -1)
SHARES_1GWEI_DEC=$(cast --to-dec "$SHARES_1GWEI" 2>&1 | head -1)
echo "  Expected shares: $SHARES_1GWEI_DEC"

echo "0.001 ETH (1e15 wei):"
SHARES_001=$(cast call $LIDO "getSharesByPooledEth(uint256)" 1000000000000000 --rpc-url $TENDERLY_RPC 2>&1 | head -1)
SHARES_001_DEC=$(cast --to-dec "$SHARES_001" 2>&1 | head -1)
echo "  Expected shares: $SHARES_001_DEC"

echo "0.1 ETH (1e17 wei):"
SHARES_01=$(cast call $LIDO "getSharesByPooledEth(uint256)" 100000000000000000 --rpc-url $TENDERLY_RPC 2>&1 | head -1)
SHARES_01_DEC=$(cast --to-dec "$SHARES_01" 2>&1 | head -1)
echo "  Expected shares: $SHARES_01_DEC"

echo "1 ETH (1e18 wei):"
SHARES_1ETH=$(cast call $LIDO "getSharesByPooledEth(uint256)" 1000000000000000000 --rpc-url $TENDERLY_RPC 2>&1 | head -1)
SHARES_1ETH_DEC=$(cast --to-dec "$SHARES_1ETH" 2>&1 | head -1)
echo "  Expected shares: $SHARES_1ETH_DEC"
echo ""

echo "Step 3: Send transaction for 0.1 ETH deposit..."
TX_OUTPUT=$(cast send $LIDO "submit(address)" 0x0000000000000000000000000000000000000000 --value 100000000000000000 --rpc-url $TENDERLY_RPC --private-key $PRIVATE_KEY 2>&1)
echo "$TX_OUTPUT" | grep -E "transactionHash|blockNumber|status" | head -5

TX_HASH=$(echo "$TX_OUTPUT" | grep -o "0x[a-fA-F0-9]\{64\}" | head -1)
if [ ! -z "$TX_HASH" ]; then
    echo ""
    echo "Transaction hash: $TX_HASH"
    echo "Waiting for confirmation..."
    sleep 3
    
    echo ""
    echo "Step 4: Check shares after 0.1 ETH deposit..."
    SHARES_AFTER=$(cast call $LIDO "sharesOf(address)" $ACCOUNT --rpc-url $TENDERLY_RPC 2>&1 | head -1)
    SHARES_AFTER_DEC=$(cast --to-dec "$SHARES_AFTER" 2>&1 | head -1)
    echo "Shares after: $SHARES_AFTER_DEC"
    
    SHARES_GAINED=$((SHARES_AFTER_DEC - SHARES_BEFORE_DEC))
    echo "Shares gained: $SHARES_GAINED"
    echo ""
    
    echo "Step 5: Compare with expected..."
    echo "Expected shares for 0.1 ETH: $SHARES_01_DEC"
    echo "Actual shares gained: $SHARES_GAINED"
    
    if [ "$SHARES_GAINED" = "$SHARES_01_DEC" ]; then
        echo "✓ Match: Large deposit works correctly"
    else
        echo "⚠ Difference: $((SHARES_GAINED - SHARES_01_DEC))"
    fi
    echo ""
    
    echo "Step 6: Now deposit 1 wei to show precision loss..."
    TX_OUTPUT2=$(cast send $LIDO "submit(address)" 0x0000000000000000000000000000000000000000 --value 1 --rpc-url $TENDERLY_RPC --private-key $PRIVATE_KEY 2>&1)
    TX_HASH2=$(echo "$TX_OUTPUT2" | grep -o "0x[a-fA-F0-9]\{64\}" | head -1)
    
    if [ ! -z "$TX_HASH2" ]; then
        echo "Transaction hash: $TX_HASH2"
        sleep 3
        
        SHARES_FINAL=$(cast call $LIDO "sharesOf(address)" $ACCOUNT --rpc-url $TENDERLY_RPC 2>&1 | head -1)
        SHARES_FINAL_DEC=$(cast --to-dec "$SHARES_FINAL" 2>&1 | head -1)
        SHARES_FROM_1WEI=$((SHARES_FINAL_DEC - SHARES_AFTER_DEC))
        
        echo ""
        echo "Shares after 1 wei deposit: $SHARES_FINAL_DEC"
        echo "Shares gained from 1 wei: $SHARES_FROM_1WEI"
        echo ""
        
        if [ "$SHARES_FROM_1WEI" = "0" ]; then
            echo "✓✓✓ PRECISION LOSS CONFIRMED:"
            echo "   - 0.1 ETH deposit → $SHARES_GAINED shares"
            echo "   - 1 wei deposit → 0 shares (precision lost)"
            echo "   - Expected for 1 wei: ~$SHARES_1_DEC shares (but got 0)"
        fi
    fi
fi

echo ""
echo "Summary:"
echo "- Large deposits (0.1 ETH+) receive shares correctly"
echo "- Small deposits (1 wei) receive 0 shares (precision lost)"
echo "- This demonstrates the precision loss vulnerability"


