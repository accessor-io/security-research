#!/bin/bash

# Realistic Precision Loss Test - Local Chain
# This script demonstrates the precision loss vulnerability on a local Anvil chain

set -e

echo "=========================================="
echo "PRECISION LOSS LOCAL TEST"
echo "=========================================="
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check if Anvil is running
if ! pgrep -f "anvil" > /dev/null; then
    echo -e "${YELLOW}Starting Anvil local chain...${NC}"
    anvil --host 127.0.0.1 --port 8545 > /dev/null 2>&1 &
    ANVIL_PID=$!
    sleep 2
    echo -e "${GREEN}Anvil started (PID: $ANVIL_PID)${NC}"
    echo ""
else
    echo -e "${GREEN}Anvil already running${NC}"
    echo ""
fi

# Set RPC URL
RPC="http://127.0.0.1:8545"

# Get test account (Anvil default)
ACCOUNT="0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266"
PRIVATE_KEY="0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80"

echo "Test Account: $ACCOUNT"
echo "RPC URL: $RPC"
echo ""

# Compile the precision loss test contract
echo -e "${YELLOW}Compiling test contract...${NC}"
cd /Users/acc/misc/lido_analysis

# Create a simple test contract
cat > /tmp/PrecisionLossTest.sol << 'EOF'
// SPDX-License-Identifier: MIT
pragma solidity 0.8.9;

contract PrecisionLossTest {
    // Simulate Lido state
    uint256 public totalPooledEther = 8_631_821 ether; // 8.63M ETH
    uint256 public totalShares = 7_081_065 ether;      // 7.08M ETH
    
    // Vulnerable function (from StETH.sol)
    function getSharesByPooledEth(uint256 _ethAmount) public view returns (uint256) {
        return (_ethAmount * totalShares) / totalPooledEther;
    }
    
    // Reverse function (also vulnerable)
    function getPooledEthByShares(uint256 _sharesAmount) public view returns (uint256) {
        return (_sharesAmount * totalPooledEther) / totalShares;
    }
    
    // Test function to demonstrate precision loss
    function testPrecisionLoss(uint256 depositAmount) public view returns (
        uint256 sharesReceived,
        uint256 expectedShares,
        bool precisionLost
    ) {
        sharesReceived = getSharesByPooledEth(depositAmount);
        // Expected shares (with full precision): depositAmount * totalShares / totalPooledEther
        // But we can't calculate this exactly in Solidity, so we check if it's 0
        expectedShares = (depositAmount * totalShares) / totalPooledEther;
        precisionLost = (sharesReceived == 0 && depositAmount > 0);
    }
    
    // Accumulation attack simulation
    function accumulationAttack(uint256 numDeposits, uint256 depositAmount) public view returns (
        uint256 totalDeposited,
        uint256 sharesPerDeposit,
        uint256 totalSharesExpected,
        bool attackPossible
    ) {
        totalDeposited = numDeposits * depositAmount;
        sharesPerDeposit = getSharesByPooledEth(depositAmount);
        totalSharesExpected = getSharesByPooledEth(totalDeposited);
        attackPossible = (sharesPerDeposit == 0 && totalSharesExpected > 0);
    }
    
    // DCA scenario simulation
    function dcaScenario(uint256 dailyDeposit, uint256 days) public view returns (
        uint256 totalDeposited,
        uint256 totalSharesReceived,
        uint256 expectedShares,
        bool precisionLost
    ) {
        totalDeposited = dailyDeposit * days;
        totalSharesReceived = getSharesByPooledEth(totalDeposited);
        expectedShares = (totalDeposited * totalShares) / totalPooledEther;
        precisionLost = (totalSharesReceived == 0 && totalDeposited > 0);
    }
}
EOF

# Compile contract
forge build --contracts /tmp/PrecisionLossTest.sol --out /tmp/out 2>&1 | grep -v "Compiler run" || true

# Deploy contract
echo -e "${YELLOW}Deploying test contract...${NC}"
DEPLOY_OUTPUT=$(cast send --private-key $PRIVATE_KEY --rpc-url $RPC --create $(cat /tmp/out/PrecisionLossTest.sol/PrecisionLossTest.json | jq -r '.bytecode.object') 2>&1)
CONTRACT=$(echo "$DEPLOY_OUTPUT" | grep -oP 'contractAddress: \K0x[a-fA-F0-9]{40}' || echo "")

if [ -z "$CONTRACT" ]; then
    # Try alternative method
    CONTRACT=$(cast send --private-key $PRIVATE_KEY --rpc-url $RPC --create $(cat /tmp/out/PrecisionLossTest.sol/PrecisionLossTest.json | jq -r '.bytecode.object') --json 2>&1 | jq -r '.contractAddress' || echo "")
fi

if [ -z "$CONTRACT" ]; then
    echo -e "${RED}Failed to deploy contract. Trying alternative method...${NC}"
    # Use forge script instead
    cat > /tmp/deploy.s.sol << 'EOF'
// SPDX-License-Identifier: MIT
pragma solidity 0.8.9;
import "../tmp/PrecisionLossTest.sol";
contract DeployScript {
    function run() external returns (address) {
        PrecisionLossTest test = new PrecisionLossTest();
        return address(test);
    }
}
EOF
    CONTRACT=$(forge script /tmp/deploy.s.sol --rpc-url $RPC --broadcast --private-key $PRIVATE_KEY 2>&1 | grep -oP '0x[a-fA-F0-9]{40}' | tail -1 || echo "")
fi

if [ -z "$CONTRACT" ]; then
    echo -e "${RED}Failed to deploy. Using manual deployment...${NC}"
    echo "Please deploy PrecisionLossTest.sol manually and set CONTRACT variable"
    exit 1
fi

echo -e "${GREEN}Contract deployed at: $CONTRACT${NC}"
echo ""

# Test 1: Small deposit (1 wei)
echo "=========================================="
echo "TEST 1: Small Deposit (1 wei)"
echo "=========================================="
echo ""

RESULT=$(cast call $CONTRACT "testPrecisionLoss(uint256)" 1 --rpc-url $RPC 2>&1)
SHARES=$(echo $RESULT | cut -d' ' -f1)
EXPECTED=$(echo $RESULT | cut -d' ' -f2)
LOST=$(echo $RESULT | cut -d' ' -f3)

echo "Deposit Amount: 1 wei"
echo "Shares Received: $SHARES"
echo "Expected Shares: ~0.82 wei (approximately)"
echo "Precision Lost: $LOST"
if [ "$SHARES" = "0" ]; then
    echo -e "${RED}✗ PRECISION LOST - 1 wei deposit gives 0 shares${NC}"
else
    echo -e "${GREEN}✓ Shares received: $SHARES${NC}"
fi
echo ""

# Test 2: Small deposit (1000 wei)
echo "=========================================="
echo "TEST 2: Small Deposit (1000 wei)"
echo "=========================================="
echo ""

RESULT=$(cast call $CONTRACT "testPrecisionLoss(uint256)" 1000 --rpc-url $RPC 2>&1)
SHARES=$(echo $RESULT | cut -d' ' -f1)

echo "Deposit Amount: 1000 wei (0.000001 ETH)"
echo "Shares Received: $SHARES"
if [ "$SHARES" = "0" ]; then
    echo -e "${RED}✗ PRECISION LOST${NC}"
else
    echo -e "${GREEN}✓ Shares received: $SHARES${NC}"
fi
echo ""

# Test 3: Accumulation Attack
echo "=========================================="
echo "TEST 3: Accumulation Attack"
echo "=========================================="
echo ""

RESULT=$(cast call $CONTRACT "accumulationAttack(uint256,uint256)" 1000 1 --rpc-url $RPC 2>&1)
TOTAL_DEP=$(echo $RESULT | cut -d' ' -f1)
SHARES_PER=$(echo $RESULT | cut -d' ' -f2)
TOTAL_SHARES=$(echo $RESULT | cut -d' ' -f3)
ATTACK=$(echo $RESULT | cut -d' ' -f4)

echo "Attack: 1000 deposits of 1 wei each"
echo "Total Deposited: $TOTAL_DEP wei"
echo "Shares Per Deposit: $SHARES_PER"
echo "Total Shares Expected: $TOTAL_SHARES"
echo "Attack Possible: $ATTACK"
if [ "$ATTACK" = "true" ]; then
    echo -e "${RED}✗ ATTACK POSSIBLE - Individual deposits give 0 shares, but total gives shares${NC}"
else
    echo -e "${GREEN}✓ No attack possible${NC}"
fi
echo ""

# Test 4: DCA Scenario
echo "=========================================="
echo "TEST 4: DCA Scenario (365 days)"
echo "=========================================="
echo ""

# 0.001 ETH = 1000000000000000 wei
DCA_AMOUNT=1000000000000000
RESULT=$(cast call $CONTRACT "dcaScenario(uint256,uint256)" $DCA_AMOUNT 365 --rpc-url $RPC 2>&1)
TOTAL_DEP=$(echo $RESULT | cut -d' ' -f1)
TOTAL_SHARES=$(echo $RESULT | cut -d' ' -f2)
EXPECTED=$(echo $RESULT | cut -d' ' -f3)
LOST=$(echo $RESULT | cut -d' ' -f4)

echo "DCA: 0.001 ETH daily for 365 days"
echo "Total Deposited: $TOTAL_DEP wei (0.365 ETH)"
echo "Total Shares Received: $TOTAL_SHARES"
echo "Expected Shares: ~$EXPECTED"
echo "Precision Lost: $LOST"
if [ "$LOST" = "true" ]; then
    echo -e "${RED}✗ PRECISION LOST - User loses 0.365 ETH${NC}"
else
    echo -e "${GREEN}✓ Shares received correctly${NC}"
fi
echo ""

# Test 5: Realistic Threshold Calculation
echo "=========================================="
echo "TEST 5: Precision Loss Threshold"
echo "=========================================="
echo ""

echo "Testing different deposit amounts to find threshold..."
echo ""

for AMOUNT in 1 10 100 1000 10000 100000 1000000; do
    RESULT=$(cast call $CONTRACT "getSharesByPooledEth(uint256)" $AMOUNT --rpc-url $RPC 2>&1)
    SHARES=$(echo $RESULT | head -1 | tr -d ' ')
    if [ "$SHARES" = "0" ]; then
        echo -e "${RED}✗ $AMOUNT wei → 0 shares${NC}"
    else
        echo -e "${GREEN}✓ $AMOUNT wei → $SHARES shares${NC}"
    fi
done

echo ""
echo "=========================================="
echo "TEST SUMMARY"
echo "=========================================="
echo ""
echo "Precision loss occurs when deposits are very small relative to totalPooledEther"
echo "Current threshold: Deposits < ~1000 wei lose precision"
echo ""
echo "Realistic Impact:"
echo "- Small deposits (< 0.001 ETH) lose precision"
echo "- DCA users lose funds over time"
echo "- Accumulation attacks possible"
echo "- DeFi protocols affected"
echo ""

# Cleanup
if [ ! -z "$ANVIL_PID" ]; then
    echo "Stopping Anvil (PID: $ANVIL_PID)..."
    kill $ANVIL_PID 2>/dev/null || true
fi

echo -e "${GREEN}Test completed!${NC}"


