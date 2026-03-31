# SuperForm Mint Stress Testing Framework

A comprehensive stress testing framework designed to identify minting vulnerabilities in SuperForm vaults through systematic testing, fuzzing, and property-based verification.

## Overview

The SuperForm Mint Stress Testing Framework provides multiple layers of testing to uncover potential vulnerabilities in the SuperForm protocol's minting and deposit functionality:

- **Systematic Vulnerability Testing**: Tests for known vulnerability patterns
- **Property-Based Fuzzing**: Randomized testing to find edge cases
- **Invariant Checking**: Ensures protocol invariants remain intact
- **Reentrancy Detection**: Comprehensive reentrancy vulnerability testing
- **Access Control Verification**: Ensures proper authorization checks

## Quick Start

### Prerequisites

- [Foundry](https://book.getfoundry.sh/getting-started/installation) installed
- Access to Ethereum mainnet RPC (Alchemy, Infura, etc.)

### Installation

1. Clone the repository and navigate to the project directory
2. Install dependencies:
   ```bash
   npm install
   forge install
   ```

3. Configure your RPC endpoint in `stress_test_config.json`:
   ```json
   {
     "network": {
       "mainnet": {
         "rpc_url": "https://eth-mainnet.g.alchemy.com/v2/YOUR_API_KEY"
       }
     }
   }
   ```

4. Run the stress tests:
   ```bash
   ./run_stress_tests.sh
   ```

## Test Categories

### 1. Basic Minting Tests
- Tests fundamental deposit and mint functionality
- Verifies output amounts and slippage bounds
- Checks balance consistency across multiple vaults

### 2. Reentrancy Vulnerability Tests
- Direct reentrancy through deposit callbacks
- Cross-function reentrancy attacks
- ERC1155 callback reentrancy
- Multi-level reentrancy chains

### 3. Access Control Tests
- Unauthorized minting attempts
- Router impersonation attacks
- State registry manipulation
- Permission bypass attempts

### 4. Slippage Protection Tests
- Slippage bound verification
- Price manipulation during preview
- Flash loan based attacks
- Rounding error exploitation

### 5. State Corruption Tests
- Storage slot manipulation
- Delegatecall proxy attacks
- Temporary state exploitation
- Invariant violation detection

### 6. Edge Case Tests
- Zero amount deposits
- Maximum uint256 values
- Extremely small amounts (1 wei)
- Overflow conditions

### 7. Concurrent Minting Tests
- Multi-user simultaneous deposits
- Race condition detection
- State consistency under load

### 8. Flash Loan Attack Vectors
- Large deposit followed by manipulation
- Price impact exploitation
- Sandwich attack patterns

### 9. Cross-Chain Minting Tests
- Chain-specific validation
- Bridge manipulation
- Message passing vulnerabilities

### 10. Gas Limit Attacks
- Out-of-gas exploitation
- Block gas limit attacks
- Gas griefing attacks

## Fuzzing Tests

The framework includes comprehensive fuzzing capabilities:

```solidity
// Example fuzz test
function testFuzz_BasicMinting(
    uint256 amount,
    uint256 slippage,
    uint256 actorIndex
) public {
    // Bounded random inputs
    amount = bound(amount, 1e6, 1000e18);
    slippage = bound(slippage, 0, MAX_SLIPPAGE);
    actorIndex = bound(actorIndex, 0, fuzzActors.length - 1);

    // Test execution with random inputs
    // ...
}
```

Run fuzzing tests:
```bash
forge test --match-contract SuperFormMintFuzzTest
```

## Configuration

The framework uses a JSON configuration file (`stress_test_config.json`):

```json
{
  "test_parameters": {
    "amounts": {
      "min": "1",
      "max": "1000000000000000000000",
      "steps": [1, 10, 100, 1000, 10000, 100000, 1000000]
    },
    "slippage": {
      "test_values": [0, 100, 500, 1000, 5000, 10000]
    }
  },
  "attack_vectors": {
    "reentrancy": {
      "enabled": true,
      "max_depth": 5
    }
  },
  "fuzzing": {
    "enabled": true,
    "runs": 1000
  }
}
```

## Running Tests

### Basic Execution
```bash
./run_stress_tests.sh
```

### With Options
```bash
# Verbose output
./run_stress_tests.sh --verbose

# With coverage analysis
./run_stress_tests.sh --coverage

# Using specific Foundry profile
./run_stress_tests.sh --profile ci
```

### Individual Test Components
```bash
# Run only fuzzing tests
forge test --match-contract SuperFormMintFuzzTest

# Run only systematic tests
forge test --match-contract SuperFormMintStressTest

# Run specific test function
forge test --match-test testFuzz_BasicMinting
```

## Test Results and Reporting

### Console Output
The framework provides real-time feedback:
```
=== SUPERFORM MINT STRESS TEST SUITE ===
--- TEST 1: Basic Minting Functionality ---
--- TEST 2: Reentrancy Vulnerabilities ---
✓ Reentrancy protection working
--- TEST 3: Access Control Bypasses ---
✗ Access control bypass detected
```

### Report Generation
Tests generate detailed reports including:
- Test execution summary
- Vulnerability findings
- Performance metrics
- Recommendations

### Continuous Integration
Integrate with CI/CD pipelines:
```yaml
- name: Run Stress Tests
  run: |
    ./run_stress_tests.sh --profile ci
    if [ $? -ne 0 ]; then
      echo "Vulnerabilities detected!"
      exit 1
    fi
```

## Architecture

### Core Components

1. **SuperFormMintStressTest.sol**: Main systematic testing contract
2. **SuperFormMintFuzzTest.sol**: Property-based fuzzing tests
3. **run_stress_tests.sh**: Test execution script
4. **stress_test_config.json**: Configuration management

### Test Actors
- **MaliciousMinter**: Tests unauthorized minting
- **ReentrancyAttacker**: Tests reentrancy vulnerabilities
- **SlippageManipulator**: Tests slippage bypasses
- **StateCorruptor**: Tests state manipulation

### Invariants Checked
- Balance consistency
- Supply invariants
- Access control enforcement
- Slippage bounds
- Reentrancy protection

## Extending the Framework

### Adding New Tests
```solidity
function test_NewVulnerability() public {
    // Setup
    address target = testSuperforms[0];

    // Execute test
    vm.startPrank(attacker);
    // ... test logic ...
    vm.stopPrank();

    // Assertions
    assertEq(result, expected, "New vulnerability test failed");
}
```

### Adding New Attack Vectors
1. Create new attacker contract
2. Add configuration options
3. Implement test logic
4. Update reporting

### Custom Invariants
```solidity
function invariant_CustomCheck() public view {
    // Custom invariant logic
    assertLe(currentState, maxAllowed, "Custom invariant violated");
}
```

## Security Considerations

### Test Environment
- Tests run on mainnet fork for realism
- Use dedicated RPC endpoints
- Monitor gas usage and costs

### False Positives
- Some tests may flag false positives
- Manual review required for complex scenarios
- Consider protocol-specific behavior

### Performance Impact
- Fuzzing tests can be resource-intensive
- Configure appropriate run limits
- Use parallel execution when possible

## Troubleshooting

### Common Issues

1. **RPC Connection Failures**
   ```bash
   # Check RPC endpoint
   curl -X POST -H "Content-Type: application/json" \
        --data '{"jsonrpc":"2.0","method":"eth_blockNumber","params":[],"id":1}' \
        YOUR_RPC_URL
   ```

2. **Gas Estimation Errors**
   - Increase gas limits in configuration
   - Check for out-of-gas conditions

3. **Test Timeouts**
   - Reduce fuzzing runs
   - Increase timeout settings
   - Run tests in parallel

### Debug Mode
```bash
# Enable debug logging
FOUNDRY_PROFILE=debug ./run_stress_tests.sh --verbose

# Run with traces
forge test --match-contract SuperFormMintStressTest --debug
```

## Contributing

### Code Standards
- Follow Solidity style guide
- Add comprehensive documentation
- Include test cases for new features
- Update configuration schema

### Adding New Vulnerabilities
1. Research the vulnerability
2. Create test case
3. Update documentation
4. Add to CI pipeline

## License

This framework is part of the SuperForm vulnerability research project. See project LICENSE for details.

## Disclaimer

This testing framework is for security research purposes only. Use responsibly and in accordance with applicable laws and platform terms of service. The framework may cause unintended consequences on live networks - always test on forks first.