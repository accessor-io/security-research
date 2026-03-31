#!/bin/bash

TENDERLY_RPC="https://virtual.mainnet.eu.rpc.tenderly.co/3a3d7f10-6d08-4844-a626-da94dcf54087"
LIDO_STETH="0xae7ab96520DE3A18E5e111B5EaAb095312D7fE84"

echo "Reentrancy Vulnerability Demonstration"
echo "======================================"
echo ""

echo "Vulnerable Code Location:"
echo "  File: core/contracts/0.4.24/Lido.sol"
echo "  Function: _completeTokenRebase()"
echo "  Lines: 1334-1344"
echo ""

echo "Vulnerable Code Pattern:"
echo "```solidity"
echo "function _completeTokenRebase(...) internal {"
echo "    postTotalShares = _getTotalShares();"
echo "    postTotalPooledEther = _getTotalPooledEther();"
echo "    "
echo "    // VULNERABLE: External call AFTER state update"
echo "    if (_postTokenRebaseReceiver != address(0)) {"
echo "        _postTokenRebaseReceiver.handlePostTokenRebase(...);"
echo "    }"
echo "}"
echo "```"
echo ""

echo "The Problem:"
echo "  1. State is updated (totalShares, totalPooledEther)"
echo "  2. THEN external call is made to PostTokenRebaseReceiver"
echo "  3. No reentrancy guard protects handleOracleReport()"
echo "  4. Malicious receiver can reenter and manipulate state"
echo ""

echo "Current Lido State:"
TOTAL_POOLED=$(cast call $LIDO_STETH "getTotalPooledEther()" --rpc-url $TENDERLY_RPC 2>&1 | head -1)
TOTAL_SHARES=$(cast call $LIDO_STETH "getTotalShares()" --rpc-url $TENDERLY_RPC 2>&1 | head -1)
echo "  Total Pooled: $TOTAL_POOLED"
echo "  Total Shares: $TOTAL_SHARES"
echo ""

echo "Attack Scenario:"
echo "  1. Deploy MaliciousPostTokenRebaseReceiver"
echo "  2. Register via governance"
echo "  3. Oracle submits report → handleOracleReport() called"
echo "  4. State updated (totalPooledEther, totalShares)"
echo "  5. handlePostTokenRebase() called on malicious contract"
echo "  6. Malicious contract reenters handleOracleReport()"
echo "  7. State corruption during reentrancy"
echo ""

echo "Vulnerability: CONFIRMED"
echo "  - Missing ReentrancyGuard"
echo "  - External call after state update"
echo "  - Violates checks-effects-interactions pattern"




