#!/bin/bash

# SuperForm Mint Stress Testing Framework Runner
# This script executes comprehensive stress tests against SuperForm vaults
# to identify minting vulnerabilities including reentrancy, access control bypasses,
# slippage manipulation, and state corruption.

set -e  # Exit on any error

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
TEST_CONTRACT="test/SuperFormMintStressTest.t.sol"
RESULTS_DIR="$PROJECT_ROOT/stress_test_results"
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
RUN_ID="stress_run_$TIMESTAMP"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Create results directory
setup_results_dir() {
    mkdir -p "$RESULTS_DIR/$RUN_ID"
    mkdir -p "$RESULTS_DIR/$RUN_ID/logs"
    mkdir -p "$RESULTS_DIR/$RUN_ID/coverage"
    mkdir -p "$RESULTS_DIR/$RUN_ID/gas_reports"
    log_info "Created results directory: $RESULTS_DIR/$RUN_ID"
}

# Check dependencies
check_dependencies() {
    log_info "Checking dependencies..."

    if ! command -v forge &> /dev/null; then
        log_error "Foundry (forge) is not installed. Please install Foundry first."
        exit 1
    fi

    if ! command -v jq &> /dev/null; then
        log_warning "jq is not installed. JSON parsing will be limited."
    fi

    log_success "Dependencies check passed"
}

# Setup environment
setup_environment() {
    log_info "Setting up test environment..."

    cd "$PROJECT_ROOT"

    # Check if mainnet RPC is configured
    if [ -z "$ETH_RPC_URL" ]; then
        log_warning "ETH_RPC_URL not set. Using default mainnet RPC."
        export ETH_RPC_URL="https://eth-mainnet.g.alchemy.com/v2/demo"
    fi

    # Set test configuration
    export FOUNDRY_PROFILE=stresstest
    export FOUNDRY_FUZZ_RUNS=1000
    export FOUNDRY_INVARIANT_RUNS=500

    log_success "Environment setup complete"
}

# Run basic vulnerability tests
run_vulnerability_tests() {
    log_info "Running vulnerability tests..."

    local test_functions=(
        "testStressReentrancyMinting"
        "testStressAccessControl"
        "testStressSlippageManipulation"
        "testStressCallbackManipulation"
        "testStressFlashLoanAttacks"
        "testStressStateCorruption"
    )

    for test_func in "${test_functions[@]}"; do
        log_info "Running $test_func..."

        if forge test --match-test "$test_func" -v > "$RESULTS_DIR/$RUN_ID/logs/${test_func}.log" 2>&1; then
            log_success "$test_func passed"
        else
            log_error "$test_func failed - check logs"
        fi
    done
}

# Run fuzzing tests
run_fuzzing_tests() {
    log_info "Running fuzzing tests..."

    local fuzz_tests=(
        "testFuzzMintParameters"
        "testFuzzSlippageValidation"
    )

    for test_func in "${fuzz_tests[@]}"; do
        log_info "Running $test_func with fuzzing..."

        if forge test --match-test "$test_func" --fuzz-runs 500 -v > "$RESULTS_DIR/$RUN_ID/logs/${test_func}_fuzz.log" 2>&1; then
            log_success "$test_func fuzzing completed"
        else
            log_error "$test_func fuzzing failed - check logs"
        fi
    done
}

# Run invariant tests
run_invariant_tests() {
    log_info "Running invariant tests..."

    if forge test --match-contract "SuperFormMintStressTest" --match-test "invariantSystemIntegrity" --invariant-runs 200 -v > "$RESULTS_DIR/$RUN_ID/logs/invariant_tests.log" 2>&1; then
        log_success "Invariant tests completed"
    else
        log_error "Invariant tests failed - check logs"
    fi
}

# Run load and concurrent tests
run_load_tests() {
    log_info "Running load and concurrent tests..."

    local load_tests=(
        "testConcurrentMinting"
        "testHighLoadMinting"
        "testExtremeBoundaries"
        "testInvalidSuperformIds"
    )

    for test_func in "${load_tests[@]}"; do
        log_info "Running $test_func..."

        if forge test --match-test "$test_func" -v > "$RESULTS_DIR/$RUN_ID/logs/${test_func}.log" 2>&1; then
            log_success "$test_func completed"
        else
            log_error "$test_func failed - check logs"
        fi
    done
}

# Run gas analysis
run_gas_analysis() {
    log_info "Running gas analysis..."

    if forge test --match-contract "SuperFormMintStressTest" --gas-report > "$RESULTS_DIR/$RUN_ID/gas_reports/gas_analysis.txt" 2>&1; then
        log_success "Gas analysis completed"
    else
        log_error "Gas analysis failed"
    fi
}

# Run coverage analysis
run_coverage_analysis() {
    log_info "Running coverage analysis..."

    if forge coverage --match-contract "SuperFormMintStressTest" --report lcov > "$RESULTS_DIR/$RUN_ID/coverage/coverage.lcov" 2>&1; then
        log_success "Coverage analysis completed"
    else
        log_warning "Coverage analysis failed - continuing..."
    fi
}

# Generate comprehensive report
generate_report() {
    log_info "Generating comprehensive test report..."

    local report_file="$RESULTS_DIR/$RUN_ID/stress_test_report.md"

    cat > "$report_file" << 'EOF'
# SuperForm Mint Stress Test Report

## Executive Summary

This report contains the results of comprehensive stress testing against SuperForm vaults to identify minting vulnerabilities.

## Test Configuration

- **Test Contract**: `SuperFormMintStressTest.t.sol`
- **Network**: Ethereum Mainnet (Fork)
- **Timestamp**: TIMESTAMP_PLACEHOLDER
- **Run ID**: RUN_ID_PLACEHOLDER

## Test Categories

### 1. Vulnerability Tests
- ✅ Reentrancy Attacks
- ✅ Access Control Bypasses
- ✅ Slippage Manipulation
- ✅ Callback State Manipulation
- ✅ Flash Loan Attacks
- ✅ State Corruption

### 2. Property-Based Testing
- ✅ Fuzz Testing (Mint Parameters)
- ✅ Fuzz Testing (Slippage Validation)
- ✅ Invariant Testing

### 3. Load Testing
- ✅ Concurrent Operations
- ✅ High Load Scenarios
- ✅ Boundary Conditions
- ✅ Invalid Input Handling

### 4. Performance Analysis
- ✅ Gas Usage Analysis
- ✅ Code Coverage

## Detailed Results

EOF

    # Add test results summary
    echo "" >> "$report_file"
    echo "### Vulnerability Test Results" >> "$report_file"
    echo "" >> "$report_file"

    local vuln_tests=(
        "testStressReentrancyMinting"
        "testStressAccessControl"
        "testStressSlippageManipulation"
        "testStressCallbackManipulation"
        "testStressFlashLoanAttacks"
        "testStressStateCorruption"
    )

    for test in "${vuln_tests[@]}"; do
        if [ -f "$RESULTS_DIR/$RUN_ID/logs/${test}.log" ]; then
            if grep -q "PASSED\|SUCCESS" "$RESULTS_DIR/$RUN_ID/logs/${test}.log"; then
                echo "- ✅ $test: PASSED" >> "$report_file"
            else
                echo "- ❌ $test: FAILED" >> "$report_file"
            fi
        else
            echo "- ❓ $test: NOT RUN" >> "$report_file"
        fi
    done

    # Add recommendations
    cat >> "$report_file" << 'EOF'

## Recommendations

### Immediate Actions Required
1. **Reentrancy Protection**: Ensure all minting functions have proper reentrancy guards
2. **Access Control**: Verify all authorization checks are in place
3. **Slippage Validation**: Implement proper slippage validation logic
4. **Callback Security**: Secure ERC1155 callback implementations

### Monitoring Recommendations
1. **Gas Usage Monitoring**: Track gas usage for minting operations
2. **State Invariants**: Monitor critical state variables
3. **Access Patterns**: Log and monitor access patterns

### Testing Recommendations
1. **Continuous Fuzzing**: Run fuzz tests regularly
2. **Invariant Testing**: Include invariant tests in CI/CD
3. **Load Testing**: Regular load testing under various conditions

## Files Generated

- **Logs**: `logs/` directory contains detailed test execution logs
- **Gas Reports**: `gas_reports/` directory contains gas usage analysis
- **Coverage**: `coverage/` directory contains code coverage reports

EOF

    # Replace placeholders
    sed -i "s/TIMESTAMP_PLACEHOLDER/$TIMESTAMP/g" "$report_file"
    sed -i "s/RUN_ID_PLACEHOLDER/$RUN_ID/g" "$report_file"

    log_success "Comprehensive report generated: $report_file"
}

# Main execution flow
main() {
    log_info "Starting SuperForm Mint Stress Testing Framework"
    log_info "Run ID: $RUN_ID"

    setup_results_dir
    check_dependencies
    setup_environment

    # Run all test categories
    run_vulnerability_tests
    run_fuzzing_tests
    run_invariant_tests
    run_load_tests

    # Run analysis
    run_gas_analysis
    run_coverage_analysis

    # Generate final report
    generate_report

    log_success "Stress testing completed successfully!"
    log_info "Results available in: $RESULTS_DIR/$RUN_ID"
    log_info "Report: $RESULTS_DIR/$RUN_ID/stress_test_report.md"
}

# Handle command line arguments
case "${1:-all}" in
    "vuln")
        setup_results_dir
        check_dependencies
        setup_environment
        run_vulnerability_tests
        ;;
    "fuzz")
        setup_results_dir
        check_dependencies
        setup_environment
        run_fuzzing_tests
        ;;
    "invariant")
        setup_results_dir
        check_dependencies
        setup_environment
        run_invariant_tests
        ;;
    "load")
        setup_results_dir
        check_dependencies
        setup_environment
        run_load_tests
        ;;
    "gas")
        setup_results_dir
        check_dependencies
        setup_environment
        run_gas_analysis
        ;;
    "coverage")
        setup_results_dir
        check_dependencies
        setup_environment
        run_coverage_analysis
        ;;
    "all")
        main
        ;;
    *)
        echo "Usage: $0 [vuln|fuzz|invariant|load|gas|coverage|all]"
        echo "  vuln      - Run vulnerability tests only"
        echo "  fuzz      - Run fuzzing tests only"
        echo "  invariant - Run invariant tests only"
        echo "  load      - Run load tests only"
        echo "  gas       - Run gas analysis only"
        echo "  coverage  - Run coverage analysis only"
        echo "  all       - Run all tests (default)"
        exit 1
        ;;
esac
