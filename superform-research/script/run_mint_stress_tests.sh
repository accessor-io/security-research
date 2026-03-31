#!/bin/bash

# SuperForm Minting Vulnerability Stress Testing Suite
# Automated test runner for comprehensive minting vulnerability detection

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
FOUNDRY_PROFILE=${FOUNDRY_PROFILE:-"default"}
TEST_TIMEOUT=${TEST_TIMEOUT:-300} # 5 minutes timeout per test
PARALLEL_JOBS=${PARALLEL_JOBS:-4}
REPORT_DIR=${REPORT_DIR:-"test_results"}
LOG_FILE="${REPORT_DIR}/stress_test_$(date +%Y%m%d_%H%M%S).log"

# Test files to run
STRESS_TESTS=(
    "test/SuperformMintStressTest.t.sol"
    "test/MintingVulnerabilityTests.t.sol"
    "test/MintFuzzingTests.t.sol"
)

# Create report directory
mkdir -p "$REPORT_DIR"

# Logging function
log() {
    echo -e "$(date '+%Y-%m-%d %H:%M:%S') - $*" | tee -a "$LOG_FILE"
}

# Test execution function
run_test() {
    local test_file=$1
    local test_name=$(basename "$test_file" .sol)

    log "${BLUE}Running $test_name...${NC}"

    # Run the test with timeout and capture output
    if timeout "$TEST_TIMEOUT" forge test \
        --match-path "$test_file" \
        --ffi \
        -v \
        --gas-report \
        --json; then

        log "${GREEN}✓ $test_name passed${NC}"
        return 0
    else
        local exit_code=$?
        if [ $exit_code -eq 124 ]; then
            log "${YELLOW}⚠ $test_name timed out after ${TEST_TIMEOUT}s${NC}"
        else
            log "${RED}✗ $test_name failed${NC}"
        fi
        return $exit_code
    fi
}

# Fuzzing test execution
run_fuzz_tests() {
    log "${BLUE}Running fuzzing tests...${NC}"

    # Run fuzz tests with specific configuration
    if timeout 600 forge test \
        --match-contract "MintFuzzingTests" \
        --ffi \
        --fuzz-runs 1000 \
        --fuzz-max-global-rejections 10000 \
        -v \
        --gas-report; then

        log "${GREEN}✓ Fuzzing tests passed${NC}"
        return 0
    else
        log "${RED}✗ Fuzzing tests failed${NC}"
        return 1
    fi
}

# Property-based test execution
run_property_tests() {
    log "${BLUE}Running property-based tests...${NC}"

    # Run property tests with invariant checking
    if timeout 1200 forge test \
        --match-contract ".*Properties.*" \
        --ffi \
        --fuzz-runs 500 \
        --invariant-max-iterations 100 \
        -v \
        --gas-report; then

        log "${GREEN}✓ Property tests passed${NC}"
        return 0
    else
        log "${RED}✗ Property tests failed${NC}"
        return 1
    fi
}

# Gas analysis
run_gas_analysis() {
    log "${BLUE}Running gas usage analysis...${NC}"

    local gas_report="${REPORT_DIR}/gas_analysis_$(date +%Y%m%d_%H%M%S).txt"

    if forge test \
        --match-path "test/*StressTest*.sol" \
        --gas-report \
        --ffi > "$gas_report" 2>&1; then

        log "${GREEN}✓ Gas analysis completed: $gas_report${NC}"
        return 0
    else
        log "${RED}✗ Gas analysis failed${NC}"
        return 1
    fi
}

# Coverage analysis
run_coverage_analysis() {
    log "${BLUE}Running coverage analysis...${NC}"

    local coverage_report="${REPORT_DIR}/coverage_$(date +%Y%m%d_%H%M%S}.json"

    if forge coverage \
        --match-path "test/*Mint*.sol" \
        --report lcov \
        --ffi > "$coverage_report" 2>&1; then

        log "${GREEN}✓ Coverage analysis completed: $coverage_report${NC}"
        return 0
    else
        log "${RED}✗ Coverage analysis failed${NC}"
        return 1
    fi
}

# Vulnerability scan
run_vulnerability_scan() {
    log "${BLUE}Running vulnerability scan...${NC}"

    local vuln_report="${REPORT_DIR}/vulnerability_scan_$(date +%Y%m%d_%H%M%S).txt"

    # Run tests specifically designed to trigger vulnerabilities
    if forge test \
        --match-contract ".*Vulnerability.*" \
        --ffi \
        -v \
        --gas-report > "$vuln_report" 2>&1; then

        log "${GREEN}✓ Vulnerability scan completed: $vuln_report${NC}"
        return 0
    else
        log "${RED}✗ Vulnerability scan found issues: $vuln_report${NC}"
        return 1
    fi
}

# Main execution
main() {
    log "${BLUE}=== SuperForm Minting Stress Test Suite ===${NC}"
    log "Foundry Profile: $FOUNDRY_PROFILE"
    log "Timeout per test: ${TEST_TIMEOUT}s"
    log "Parallel jobs: $PARALLEL_JOBS"
    log "Report directory: $REPORT_DIR"
    log ""

    local total_tests=0
    local passed_tests=0
    local failed_tests=0

    # Run individual test files
    for test_file in "${STRESS_TESTS[@]}"; do
        if [ -f "$test_file" ]; then
            ((total_tests++))
            if run_test "$test_file"; then
                ((passed_tests++))
            else
                ((failed_tests++))
            fi
        else
            log "${YELLOW}⚠ Test file not found: $test_file${NC}"
        fi
    done

    # Run specialized test suites
    log ""
    log "${BLUE}=== Specialized Test Suites ===${NC}"

    # Fuzzing tests
    ((total_tests++))
    if run_fuzz_tests; then
        ((passed_tests++))
    else
        ((failed_tests++))
    fi

    # Property tests
    ((total_tests++))
    if run_property_tests; then
        ((passed_tests++))
    else
        ((failed_tests++))
    fi

    # Gas analysis
    ((total_tests++))
    if run_gas_analysis; then
        ((passed_tests++))
    else
        ((failed_tests++))
    fi

    # Coverage analysis (optional)
    if command -v lcov >/dev/null 2>&1; then
        ((total_tests++))
        if run_coverage_analysis; then
            ((passed_tests++))
        else
            ((failed_tests++))
        fi
    else
        log "${YELLOW}⚠ lcov not found, skipping coverage analysis${NC}"
    fi

    # Vulnerability scan
    ((total_tests++))
    if run_vulnerability_scan; then
        ((passed_tests++))
    else
        ((failed_tests++))
    fi

    # Summary
    log ""
    log "${BLUE}=== Test Summary ===${NC}"
    log "Total tests: $total_tests"
    log "Passed: $passed_tests"
    log "Failed: $failed_tests"

    if [ $failed_tests -eq 0 ]; then
        log "${GREEN}🎉 All stress tests passed!${NC}"
        exit 0
    else
        log "${RED}❌ $failed_tests test(s) failed. Check logs for details.${NC}"
        exit 1
    fi
}

# Cleanup function
cleanup() {
    log "${BLUE}Cleaning up temporary files...${NC}"
    # Add cleanup logic if needed
}

# Set trap for cleanup
trap cleanup EXIT

# Run main function
main "$@"
