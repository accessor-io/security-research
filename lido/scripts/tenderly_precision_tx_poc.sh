#!/bin/bash

TENDERLY_RPC="https://virtual.mainnet.eu.rpc.tenderly.co/3a3d7f10-6d08-4844-a626-da94dcf54087"
LIDO="0xae7ab96520DE3A18E5e111B5EaAb095312D7fE84"
PRIVATE_KEY="0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80"

ACCOUNT=$(cast wallet address --private-key $PRIVATE_KEY 2>&1 | tail -1)

echo "PRECISION LOSS PoC - Tenderly Fork Transaction"
echo "=============================================="
echo "RPC: $TENDERLY_RPC"
echo "Lido: $LIDO"
echo "Account: $ACCOUNT"
echo ""

echo "Step 1: Funding account (Tenderly fork allows this)..."
curl -s -X POST $TENDERLY_RPC -H "Content-Type: application/json" \
  --data "{\"jsonrpc\":\"2.0\",\"method\":\"tenderly_setBalance\",\"params\":[\"$ACCOUNT\",\"0x1000000000000000000000\"],\"id\":1}" > /dev/null 2>&1 || \
curl -s -X POST $TENDERLY_RPC -H "Content-Type: application/json" \
  --data "{\"jsonrpc\":\"2.0\",\"method\":\"eth_sendTransaction\",\"params\":[{\"from\":\"0x0000000000000000000000000000000000000000\",\"to\":\"$ACCOUNT\",\"value\":\"0x1000000000000000000000\"}],\"id\":1}" > /dev/null 2>&1

sleep 1
BALANCE=$(cast balance $ACCOUNT --rpc-url $TENDERLY_RPC 2>&1)
echo "Account balance: $BALANCE wei"
echo ""

if [ "$BALANCE" = "0" ] || [ -z "$BALANCE" ]; then
    echo "Note: Account needs funding. Using a funded account or Tenderly UI to fund."
    echo "For PoC purposes, demonstrating with view calls:"
    echo ""
    
    echo "Step 2: Calculate precision loss..."
    TOTAL_ETH=$(cast call $LIDO "getTotalPooledEther()" --rpc-url $TENDERLY_RPC 2>&1 | head -1)
    TOTAL_SHARES=$(cast call $LIDO "getTotalShares()" --rpc-url $TENDERLY_RPC 2>&1 | head -1)
    
    SHARES_1WEI=$(cast call $LIDO "getSharesByPooledEth(uint256)" 1 --rpc-url $TENDERLY_RPC 2>&1 | head -1)
    SHARES_1WEI_DEC=$(cast --to-dec "$SHARES_1WEI" 2>&1 | head -1)
    
    SHARES_1000=$(cast call $LIDO "getSharesByPooledEth(uint256)" 1000 --rpc-url $TENDERLY_RPC 2>&1 | head -1)
    SHARES_1000_DEC=$(cast --to-dec "$SHARES_1000" 2>&1 | head -1)
    
    echo "Total Pooled Ether: $TOTAL_ETH"
    echo "Total Shares: $TOTAL_SHARES"
    echo ""
    echo "Precision Loss Demonstration:"
    echo "- 1 wei deposit → $SHARES_1WEI_DEC shares (should be ~0.82)"
    echo "- 1000 wei deposit → $SHARES_1000_DEC shares"
    echo ""
    
    if [ "$SHARES_1WEI_DEC" = "0" ]; then
        echo "✓ CONFIRMED: 1 wei = 0 shares (precision lost)"
        echo ""
        echo "To send actual transaction:"
        echo "1. Fund account $ACCOUNT on Tenderly fork"
        echo "2. Run: cast send $LIDO \"submit(address)\" 0x0000000000000000000000000000000000000000 --value 1 --rpc-url $TENDERLY_RPC --private-key $PRIVATE_KEY"
        echo ""
        echo "Expected result: Transaction succeeds but gives 0 shares"
    fi
else
    echo "Step 2: Getting shares before deposit..."
    SHARES_BEFORE=$(cast call $LIDO "sharesOf(address)" $ACCOUNT --rpc-url $TENDERLY_RPC 2>&1 | head -1)
    SHARES_BEFORE_DEC=$(cast --to-dec "$SHARES_BEFORE" 2>&1 | head -1)
    echo "Shares before: $SHARES_BEFORE_DEC"
    echo ""
    
    echo "Step 3: Sending transaction to deposit 1 wei..."
    TX_OUTPUT=$(cast send $LIDO "submit(address)" 0x0000000000000000000000000000000000000000 --value 1 --rpc-url $TENDERLY_RPC --private-key $PRIVATE_KEY 2>&1)
    echo "$TX_OUTPUT"
    
    TX_HASH=$(echo "$TX_OUTPUT" | grep -o "0x[a-fA-F0-9]\{64\}" | head -1)
    if [ ! -z "$TX_HASH" ]; then
        echo ""
        echo "Transaction hash: $TX_HASH"
        echo "Waiting for confirmation..."
        sleep 3
        
        echo ""
        echo "Step 4: Checking shares after deposit..."
        SHARES_AFTER=$(cast call $LIDO "sharesOf(address)" $ACCOUNT --rpc-url $TENDERLY_RPC 2>&1 | head -1)
        SHARES_AFTER_DEC=$(cast --to-dec "$SHARES_AFTER" 2>&1 | head -1)
        echo "Shares after: $SHARES_AFTER_DEC"
        
        if [ "$SHARES_AFTER_DEC" = "$SHARES_BEFORE_DEC" ]; then
            echo ""
            echo "✓✓✓ PROOF CONFIRMED: Transaction sent, 0 shares received"
            echo "   Precision loss demonstrated via actual transaction"
        else
            echo "Shares increased by: $((SHARES_AFTER_DEC - SHARES_BEFORE_DEC))"
        fi
    fi
fi


