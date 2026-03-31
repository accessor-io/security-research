#!/bin/bash

# SuperForm POC Generator Demonstration
# This script demonstrates how to use pocgen.py to generate various exploits

echo "=== SuperForm Minting Vulnerability POC Generator Demo ==="
echo ""

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Check if pocgen.py exists
if [ ! -f "pocgen.py" ]; then
    echo -e "${RED}Error: pocgen.py not found in current directory${NC}"
    exit 1
fi

echo -e "${BLUE}1. Generating ERC1155 Callback Reentrancy Exploit${NC}"
python3 pocgen.py reentrancy_callback \
    --target-vault "0xC02aaA39b223FE8D0A0e5C4F27eAD9083C756Cc2" \
    --attack-amount 1000000000000000000 \
    --output demo_reentrancy_exploit.sol

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✓ Generated: demo_reentrancy_exploit.sol${NC}"
else
    echo -e "${RED}✗ Failed to generate reentrancy exploit${NC}"
fi

echo ""
echo -e "${BLUE}2. Generating Access Control Bypass Test${NC}"
python3 pocgen.py access_control_bypass \
    --test \
    --output demo_access_control_test.sol

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✓ Generated: demo_access_control_test.sol${NC}"
else
    echo -e "${RED}✗ Failed to generate access control test${NC}"
fi

echo ""
echo -e "${BLUE}3. Generating Slippage Manipulation Exploit${NC}"
python3 pocgen.py slippage_manipulation \
    --target-vault "0xA0b86a33E6441e88C5F2712C3E9B867fB8B8c2b0" \
    --attack-amount 10000000000000000000 \
    --output demo_slippage_exploit.sol

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✓ Generated: demo_slippage_exploit.sol${NC}"
else
    echo -e "${RED}✗ Failed to generate slippage exploit${NC}"
fi

echo ""
echo -e "${BLUE}4. Generating Complete Test Suite${NC}"
python3 pocgen.py --generate-suite --output demo_test_suite.sol

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✓ Generated: demo_test_suite.sol${NC}"
else
    echo -e "${RED}✗ Failed to generate test suite${NC}"
fi

echo ""
echo -e "${BLUE}5. Generating State Corruption Test${NC}"
python3 pocgen.py state_corruption \
    --test \
    --target-vault "0x7f39C581F595B53c5cb19bD0b3f8dA6c935E2Ca0" \
    --output demo_state_corruption_test.sol

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✓ Generated: demo_state_corruption_test.sol${NC}"
else
    echo -e "${RED}✗ Failed to generate state corruption test${NC}"
fi

echo ""
echo -e "${YELLOW}=== Demo Complete ===${NC}"
echo ""
echo "Generated files:"
ls -la demo_*.sol 2>/dev/null || echo "No demo files found"

echo ""
echo -e "${BLUE}Next steps:${NC}"
echo "1. Review generated Solidity contracts"
echo "2. Test with Foundry: forge test --match-contract <ContractName>"
echo "3. Deploy exploits: forge script <exploit.sol> --rpc-url <url>"
echo "4. Check POC_GENERATOR_README.md for detailed usage"

echo ""
echo -e "${GREEN}POC Generator Demo completed successfully!${NC}"
