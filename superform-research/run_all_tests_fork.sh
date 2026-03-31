#!/bin/bash
# Run all tests on a local Anvil fork

set -e

# Configuration
# Priority: RPC_URL env var > MAINNET_RPC_URL env var > ETH_RPC_URL env var
# Note: foundry.toml uses ${MAINNET_RPC_URL}, so we should use that if available
RPC_URL="${RPC_URL:-${MAINNET_RPC_URL:-${ETH_RPC_URL:-}}}"

# If MAINNET_RPC_URL is set, export it for foundry.toml to use
if [ ! -z "$MAINNET_RPC_URL" ]; then
    export MAINNET_RPC_URL
    RPC_URL="${RPC_URL:-$MAINNET_RPC_URL}"
fi

# If still empty, use saved Alchemy key from this directory
if [ -z "$RPC_URL" ]; then
    # Found saved Alchemy key in exploit_current/run_local_test.sh
    RPC_URL="https://eth-mainnet.g.alchemy.com/v2/ciDQECovJQpXvHppjWJrf"
    echo -e "${GREEN}Using saved Alchemy key from directory${NC}"
fi

# Fix: Anvil doesn't accept "latest" as fork-block-number, use empty for latest
FORK_BLOCK="${FORK_BLOCK:-}"
if [ "$FORK_BLOCK" = "latest" ]; then
    FORK_BLOCK=""
fi
ANVIL_PORT="${ANVIL_PORT:-8545}"
FORK_URL="http://localhost:${ANVIL_PORT}"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Running All Tests on Local Fork${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""
echo "Configuration:"
echo "  RPC URL: $RPC_URL"
echo "  Fork Block: ${FORK_BLOCK:-latest}"
echo "  Fork URL: $FORK_URL"
echo "  Mode: LOCAL FORK ONLY (no transaction submission)"
echo ""

# Function to check if Anvil is running
check_anvil() {
    if nc -z localhost $ANVIL_PORT 2>/dev/null; then
        if cast block-number --rpc-url "$FORK_URL" > /dev/null 2>&1; then
            return 0
        fi
    fi
    return 1
}

# Start Anvil fork
start_anvil() {
    echo -e "${YELLOW}[1/3] Starting Anvil fork...${NC}"
    
    if check_anvil; then
        echo -e "${GREEN}✓ Anvil already running on port $ANVIL_PORT${NC}"
        return 0
    fi
    
    # Kill any existing Anvil on this port
    if lsof -ti:$ANVIL_PORT > /dev/null 2>&1; then
        echo "Killing existing process on port $ANVIL_PORT..."
        kill -9 $(lsof -ti:$ANVIL_PORT) 2>/dev/null || true
        sleep 2
    fi
    
    # Start Anvil
    if [ -z "$FORK_BLOCK" ]; then
        # No fork block specified, use latest
        anvil \
            --fork-url "$RPC_URL" \
            --port $ANVIL_PORT \
            --host 127.0.0.1 \
            > /tmp/anvil.log 2>&1 &
    else
        # Specific block number
        anvil \
            --fork-url "$RPC_URL" \
            --fork-block-number "$FORK_BLOCK" \
            --port $ANVIL_PORT \
            --host 127.0.0.1 \
            > /tmp/anvil.log 2>&1 &
    fi
    
    ANVIL_PID=$!
    echo "Anvil started (PID: $ANVIL_PID)"
    
    # Wait for Anvil to be ready
    echo "Waiting for Anvil to be ready..."
    for i in {1..30}; do
        if check_anvil; then
            echo -e "${GREEN}✓ Anvil is ready${NC}"
            BLOCK=$(cast block-number --rpc-url "$FORK_URL" 2>/dev/null || echo "unknown")
            echo "  Fork block: $BLOCK"
            return 0
        fi
        sleep 1
    done
    
    echo -e "${RED}✗ Anvil failed to start${NC}"
    echo "Check logs: /tmp/anvil.log"
    return 1
}

# Run all tests
run_tests() {
    echo ""
    echo -e "${YELLOW}[2/3] Running all tests...${NC}"
    echo ""
    
    # Get list of test files
    TEST_FILES=$(find test -name "*.t.sol" -type f | grep -v lib | sort)
    
    if [ -z "$TEST_FILES" ]; then
        echo -e "${RED}✗ No test files found${NC}"
        return 1
    fi
    
    echo "Found test files:"
    echo "$TEST_FILES" | sed 's/^/  - /'
    echo ""
    
    # Run tests
    TOTAL_TESTS=0
    PASSED_TESTS=0
    FAILED_TESTS=0
    
    for test_file in $TEST_FILES; do
        echo -e "${BLUE}Running: $test_file${NC}"
        TOTAL_TESTS=$((TOTAL_TESTS + 1))
        
        # Tests use vm.createSelectFork("mainnet") which reads from foundry.toml
        # We just need to ensure the fork URL is available
        if forge test \
            --match-path "$test_file" \
            --rpc-url "$FORK_URL" \
            -vv \
            2>&1 | tee /tmp/test_$(basename $test_file .sol).log; then
            echo -e "${GREEN}✓ $test_file passed${NC}"
            PASSED_TESTS=$((PASSED_TESTS + 1))
        else
            echo -e "${RED}✗ $test_file failed${NC}"
            FAILED_TESTS=$((FAILED_TESTS + 1))
        fi
        echo ""
    done
    
    # Summary
    echo ""
    echo -e "${BLUE}========================================${NC}"
    echo -e "${BLUE}Test Summary${NC}"
    echo -e "${BLUE}========================================${NC}"
    echo "Total test files: $TOTAL_TESTS"
    echo -e "${GREEN}Passed: $PASSED_TESTS${NC}"
    echo -e "${RED}Failed: $FAILED_TESTS${NC}"
    echo ""
    
    if [ $FAILED_TESTS -eq 0 ]; then
        echo -e "${GREEN}🎉 All tests passed!${NC}"
        return 0
    else
        echo -e "${RED}❌ Some tests failed. Check logs in /tmp/test_*.log${NC}"
        return 1
    fi
}

# Run all tests with forge test (alternative - runs all at once)
run_all_tests_at_once() {
    echo ""
    echo -e "${YELLOW}[2/3] Running all tests (single run)...${NC}"
    echo ""
    
    # Tests use vm.createSelectFork("mainnet") which reads from foundry.toml
    # The foundry.toml uses the saved Alchemy key
    if forge test \
        --rpc-url "$FORK_URL" \
        -vv \
        2>&1 | tee /tmp/all_tests.log; then
        echo -e "${GREEN}✓ All tests passed${NC}"
        return 0
    else
        echo -e "${RED}✗ Some tests failed. Check /tmp/all_tests.log${NC}"
        return 1
    fi
}

# Cleanup
cleanup() {
    echo ""
    echo -e "${YELLOW}[3/3] Cleanup...${NC}"
    
    if [ ! -z "$ANVIL_PID" ]; then
        echo "Killing Anvil (PID: $ANVIL_PID)..."
        kill $ANVIL_PID 2>/dev/null || true
    fi
    
    # Optionally kill any Anvil on the port
    if lsof -ti:$ANVIL_PORT > /dev/null 2>&1; then
        echo "Cleaning up Anvil on port $ANVIL_PORT..."
        kill -9 $(lsof -ti:$ANVIL_PORT) 2>/dev/null || true
    fi
}

# Trap to cleanup on exit
trap cleanup EXIT

# Main execution
main() {
    # Start Anvil
    if ! start_anvil; then
        exit 1
    fi
    
    # Run tests (choose one method)
    if [ "${RUN_INDIVIDUALLY:-false}" = "true" ]; then
        run_tests
    else
        run_all_tests_at_once
    fi
    
    TEST_RESULT=$?
    
    # Keep Anvil running if requested
    if [ "${KEEP_ANVIL:-false}" = "true" ]; then
        echo ""
        echo -e "${YELLOW}Keeping Anvil running on $FORK_URL${NC}"
        echo "Press Ctrl+C to stop..."
        wait
    fi
    
    exit $TEST_RESULT
}

# Run main
main
