#!/bin/bash

TENDERLY_RPC="https://virtual.mainnet.eu.rpc.tenderly.co/3a3d7f10-6d08-4844-a626-da94dcf54087"
LIDO="0xae7ab96520DE3A18E5e111B5EaAb095312D7fE84"
PRIVATE_KEY="0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80"

ACCOUNT=$(cast wallet address --private-key $PRIVATE_KEY 2>&1 | tail -1)
echo "Account: $ACCOUNT"
echo ""

echo "1. Getting account balance..."
BALANCE=$(cast balance $ACCOUNT --rpc-url $TENDERLY_RPC 2>&1)
echo "Balance: $BALANCE wei"
echo ""

echo "2. Getting shares before deposit..."
SHARES_BEFORE=$(cast call $LIDO "sharesOf(address)" $ACCOUNT --rpc-url $TENDERLY_RPC 2>&1 | head -1)
SHARES_BEFORE_DEC=$(cast --to-dec "$SHARES_BEFORE" 2>&1 | head -1)
echo "Shares before: $SHARES_BEFORE_DEC"
echo ""

echo "3. Calculating expected shares for 1 wei..."
EXPECTED=$(cast call $LIDO "getSharesByPooledEth(uint256)" 1 --rpc-url $TENDERLY_RPC 2>&1 | head -1)
EXPECTED_DEC=$(cast --to-dec "$EXPECTED" 2>&1 | head -1)
echo "Expected shares for 1 wei: $EXPECTED_DEC"
echo ""

if [ "$EXPECTED_DEC" = "0" ]; then
    echo "✓ Precision loss confirmed: 1 wei = 0 shares"
    echo ""
    echo "4. Sending transaction to deposit 1 wei..."
    TX_OUTPUT=$(cast send $LIDO "submit(address)" 0x0000000000000000000000000000000000000000 --value 1 --rpc-url $TENDERLY_RPC --private-key $PRIVATE_KEY 2>&1)
    echo "$TX_OUTPUT"
    
    TX_HASH=$(echo "$TX_OUTPUT" | grep -o "0x[a-fA-F0-9]\{64\}" | head -1)
    if [ ! -z "$TX_HASH" ]; then
        echo ""
        echo "Transaction hash: $TX_HASH"
        echo "Waiting for confirmation..."
        sleep 3
        
        echo ""
        echo "5. Getting shares after deposit..."
        SHARES_AFTER=$(cast call $LIDO "sharesOf(address)" $ACCOUNT --rpc-url $TENDERLY_RPC 2>&1 | head -1)
        SHARES_AFTER_DEC=$(cast --to-dec "$SHARES_AFTER" 2>&1 | head -1)
        echo "Shares after: $SHARES_AFTER_DEC"
        
        if [ "$SHARES_AFTER_DEC" = "$SHARES_BEFORE_DEC" ]; then
            echo ""
            echo "✓✓✓ PROOF CONFIRMED: Deposit of 1 wei resulted in 0 shares"
            echo "   Precision loss demonstrated via actual transaction"
        else
            echo ""
            echo "Shares increased by: $((SHARES_AFTER_DEC - SHARES_BEFORE_DEC))"
        fi
    fi
fi

echo ""
echo "6. Testing with 1000 wei deposit..."
echo "Calculating shares for 1000 wei..."
SHARES_1000=$(cast call $LIDO "getSharesByPooledEth(uint256)" 1000 --rpc-url $TENDERLY_RPC 2>&1 | head -1)
SHARES_1000_DEC=$(cast --to-dec "$SHARES_1000" 2>&1 | head -1)
echo "Shares for 1000 wei: $SHARES_1000_DEC"

if [ "$SHARES_1000_DEC" -gt "0" ]; then
    echo ""
    echo "Sending transaction to deposit 1000 wei..."
    TX_OUTPUT2=$(cast send $LIDO "submit(address)" 0x0000000000000000000000000000000000000000 --value 1000 --rpc-url $TENDERLY_RPC --private-key $PRIVATE_KEY 2>&1)
    TX_HASH2=$(echo "$TX_OUTPUT2" | grep -o "0x[a-fA-F0-9]\{64\}" | head -1)
    
    if [ ! -z "$TX_HASH2" ]; then
        echo "Transaction hash: $TX_HASH2"
        sleep 3
        
        SHARES_FINAL=$(cast call $LIDO "sharesOf(address)" $ACCOUNT --rpc-url $TENDERLY_RPC 2>&1 | head -1)
        SHARES_FINAL_DEC=$(cast --to-dec "$SHARES_FINAL" 2>&1 | head -1)
        echo "Final shares: $SHARES_FINAL_DEC"
        echo "Shares gained: $((SHARES_FINAL_DEC - SHARES_AFTER_DEC))"
    fi
fi


