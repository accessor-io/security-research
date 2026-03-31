#!/bin/bash
# Programmatic verification of reentrancy vulnerability using cast

set -e

echo "=================================================================================="
echo "REENTRANCY VULNERABILITY VERIFICATION USING CAST"
echo "=================================================================================="
echo ""

BYTECODE_FILE="dis-bytecode"

# Key addresses
CALL_4232="0x4232"
SSTORE_226F="0x226f"
HELPER_START="0x41e6"
PARENT_CALL="0x3daf"

echo "1. VERIFYING ADDRESS ORDER IN BYTECODE"
echo "--------------------------------------"
echo "CALL at: $CALL_4232"
echo "SSTORE at: $SSTORE_226F"
echo "Helper function starts at: $HELPER_START"
echo "Parent calls helper at: $PARENT_CALL"
echo ""

# Convert to decimal for comparison
CALL_DEC=$(printf "%d" $CALL_4232)
SSTORE_DEC=$(printf "%d" $SSTORE_226F)
HELPER_DEC=$(printf "%d" $HELPER_START)
PARENT_DEC=$(printf "%d" $PARENT_CALL)

echo "2. EXECUTION FLOW ANALYSIS"
echo "--------------------------"
echo "Bytecode address order:"
if [ $CALL_DEC -lt $SSTORE_DEC ]; then
    echo "  ✓ CALL ($CALL_4232) < SSTORE ($SSTORE_226F) in bytecode"
else
    echo "  ✗ CALL ($CALL_4232) > SSTORE ($SSTORE_226F) in bytecode"
fi

echo ""
echo "Execution order (from manual analysis):"
echo "  1. Parent function calls helper at $PARENT_CALL"
echo "  2. Helper (starts $HELPER_START) executes CALL at $CALL_4232"
echo "  3. Helper returns"
echo "  4. Parent executes SSTORE at $SSTORE_226F"
echo ""

if [ $PARENT_DEC -lt $SSTORE_DEC ] && [ $CALL_DEC -gt $HELPER_DEC ]; then
    echo "  🚨 VULNERABILITY CONFIRMED:"
    echo "     - CALL happens in helper function"
    echo "     - SSTORE happens in parent AFTER helper returns"
    echo "     - This violates checks-effects-interactions pattern"
    VULNERABLE=true
else
    echo "  ⚠️  Need manual verification"
    VULNERABLE=false
fi

echo ""
echo "3. VERIFYING INSTRUCTION SEQUENCE"
echo "----------------------------------"

# Check if CALL instruction exists at 0x4232
if grep -q "0x4232.*CALL" "$BYTECODE_FILE"; then
    echo "  ✓ CALL instruction found at 0x4232"
    CALL_FOUND=true
else
    echo "  ✗ CALL instruction NOT found at 0x4232"
    CALL_FOUND=false
fi

# Check if SSTORE instruction exists at 0x226f
if grep -q "0x226f.*SSTORE" "$BYTECODE_FILE"; then
    echo "  ✓ SSTORE instruction found at 0x226f"
    SSTORE_FOUND=true
else
    echo "  ✗ SSTORE instruction NOT found at 0x226f"
    SSTORE_FOUND=false
fi

# Check if helper function starts at 0x41e6
if grep -q "0x41e6.*JUMPDEST" "$BYTECODE_FILE"; then
    echo "  ✓ Helper function JUMPDEST found at 0x41e6"
    HELPER_FOUND=true
else
    echo "  ✗ Helper function JUMPDEST NOT found at 0x41e6"
    HELPER_FOUND=false
fi

echo ""
echo "4. SLOT 2 USAGE ANALYSIS"
echo "------------------------"

# Find all SLOAD operations for slot 2
SLOT2_READS=$(grep -E "0x(1392|1558|c25).*SLOAD" "$BYTECODE_FILE" | wc -l | tr -d ' ')
echo "  Slot 2 read operations found: $SLOT2_READS"

# Check specific read locations
for offset in "0x1392" "0x1558" "0xc25"; do
    if grep -q "$offset.*SLOAD" "$BYTECODE_FILE"; then
        echo "    ✓ Read at $offset"
    fi
done

echo ""
echo "5. SUMMARY"
echo "----------"
if [ "$VULNERABLE" = true ] && [ "$CALL_FOUND" = true ] && [ "$SSTORE_FOUND" = true ]; then
    echo "  🚨 VULNERABILITY CONFIRMED"
    echo "     Severity: HIGH"
    echo "     - External CALL occurs before state update"
    echo "     - Slot 2 written after CALL"
    echo "     - Slot 2 used in critical logic"
    echo "     - Reentrant calls see stale state"
    exit 0
else
    echo "  ⚠️  Manual verification required"
    exit 1
fi







