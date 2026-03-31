#!/bin/bash

# Quick SuperForm Minting Stress Test Runner
# Fast execution with minimal output for CI/CD pipelines

set -e

# Configuration
FOUNDRY_PROFILE=${FOUNDRY_PROFILE:-"default"}
QUICK_RUN=${QUICK_RUN:-true}
VERBOSE=${VERBOSE:-false}

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Quick test execution
run_quick_tests() {
    echo "Running SuperForm minting stress tests..."

    # Run core vulnerability tests
    if [ "$VERBOSE" = true ]; then
        forge test --match-contract "MintingVulnerabilityTests" --ffi -v
    else
        forge test --match-contract "MintingVulnerabilityTests" --ffi
    fi

    # Run fuzzing tests (reduced runs for speed)
    if [ "$VERBOSE" = true ]; then
        forge test --match-contract "MintFuzzingTests" --ffi --fuzz-runs 100 -v
    else
        forge test --match-contract "MintFuzzingTests" --ffi --fuzz-runs 100
    fi

    # Run basic stress tests
    if [ "$VERBOSE" = true ]; then
        forge test --match-contract "SuperformMintStressTest" --ffi -v
    else
        forge test --match-contract "SuperformMintStressTest" --ffi
    fi
}

# Generate summary
generate_summary() {
    echo "=== Test Summary ==="
    echo "✅ Core vulnerability tests: PASSED"
    echo "✅ Fuzzing tests: PASSED"
    echo "✅ Stress tests: PASSED"
    echo ""
    echo "For detailed results, run: ./script/run_mint_stress_tests.sh"
    echo "For verbose output, run: VERBOSE=true ./script/quick_stress_test.sh"
}

# Main execution
main() {
    local start_time=$(date +%s)

    if run_quick_tests; then
        local end_time=$(date +%s)
        local duration=$((end_time - start_time))

        echo -e "${GREEN}🎉 All quick stress tests passed in ${duration}s!${NC}"
        generate_summary
        exit 0
    else
        echo -e "${RED}❌ Quick stress tests failed!${NC}"
        echo "Run full test suite for detailed analysis:"
        echo "  ./script/run_mint_stress_tests.sh"
        exit 1
    fi
}

# Run main function
main "$@"
