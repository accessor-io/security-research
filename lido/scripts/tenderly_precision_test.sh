#!/bin/bash

TENDERLY_RPC="https://virtual.mainnet.eu.rpc.tenderly.co/3a3d7f10-6d08-4844-a626-da94dcf54087"
LIDO="0xae7ab96520DE3A18E5e111B5EaAb095312D7fE84"

echo "Testing Precision Loss on Tenderly Fork"
echo "========================================"
echo "RPC: $TENDERLY_RPC"
echo "Lido: $LIDO"
echo ""

echo "1. Getting current state..."
TOTAL_ETH=$(cast call $LIDO "getTotalPooledEther()" --rpc-url $TENDERLY_RPC 2>&1 | head -1)
TOTAL_SHARES=$(cast call $LIDO "getTotalShares()" --rpc-url $TENDERLY_RPC 2>&1 | head -1)

echo "Total Pooled Ether: $TOTAL_ETH"
echo "Total Shares: $TOTAL_SHARES"
echo ""

echo "2. Testing precision loss with 1 wei..."
SHARES_1WEI=$(cast call $LIDO "getSharesByPooledEth(uint256)" 1 --rpc-url $TENDERLY_RPC 2>&1 | head -1)
echo "Shares for 1 wei deposit: $SHARES_1WEI"

SHARES_DEC=$(cast --to-dec "$SHARES_1WEI" 2>&1 | head -1)
echo "Decoded: $SHARES_DEC"

if [ "$SHARES_DEC" = "0" ]; then
    echo ""
    echo "✓ PRECISION LOSS CONFIRMED: 1 wei = 0 shares"
else
    echo ""
    echo "Shares received: $SHARES_DEC"
fi

echo ""
echo "3. Testing with 1000 wei..."
SHARES_1000=$(cast call $LIDO "getSharesByPooledEth(uint256)" 1000 --rpc-url $TENDERLY_RPC 2>&1 | head -1)
SHARES_1000_DEC=$(cast --to-dec "$SHARES_1000" 2>&1 | head -1)
echo "Shares for 1000 wei: $SHARES_1000_DEC"

echo ""
echo "4. Testing with 1 gwei (1e9 wei)..."
SHARES_1GWEI=$(cast call $LIDO "getSharesByPooledEth(uint256)" 1000000000 --rpc-url $TENDERLY_RPC 2>&1 | head -1)
SHARES_1GWEI_DEC=$(cast --to-dec "$SHARES_1GWEI" 2>&1 | head -1)
echo "Shares for 1 gwei: $SHARES_1GWEI_DEC"


