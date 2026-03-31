# SuperForm Mint Stress Testing Framework

## Overview

This comprehensive stress testing framework tests SuperForm vaults for minting vulnerabilities including:

- **Reentrancy attacks** during minting operations
- **Access control bypasses** in the minting process
- **Slippage manipulation** attacks
- **State corruption** during ERC1155 callbacks
- **Flash loan attacks** on minting functions
- **Property-based testing** with fuzzing
- **Invariant checking** for system integrity
- **Concurrent operations** under load
- **Edge cases** and boundary conditions

## Architecture

### Core Components

1. **SuperFormMintStressTest** - Main test contract with comprehensive test suites
2. **Attack Contracts** - Specialized contracts that simulate various attack vectors:
   - `ReentrancyMintAttacker` - Tests reentrancy during minting
   - `SlippageManipulator` - Tests slippage validation bypasses
   - `CallbackManipulator` - Tests ERC1155 callback manipulation
   - `FlashLoanAttacker` - Tests flash loan attack scenarios
   - `StateCorruptionAttacker` - Tests state corruption attacks

3. **Interface Contracts** - Clean interfaces for SuperForm protocol:
   - `ISuperRegistry` - Registry contract interface
   - `ISuperPositions` - SuperPositions ERC1155 interface
   - `ISuperform` - SuperForm contract interface
   - `IVault` - ERC4626 vault interface

### Test Categories

#### 1. Reentrancy Testing (`testStressReentrancyMinting`)
- Direct reentrancy attacks
- Cross-function reentrancy
- Callback-based reentrancy
- Multi-level reentrancy chains
- State-dependent reentrancy

#### 2. Access Control Testing (`testStressAccessControl`)
- Unauthorized mint attempts from various addresses
- Permission bypass attempts
- OnlyMinter modifier validation
- Registry-based access control

#### 3. Slippage Manipulation (`testStressSlippageManipulation`)
- Slippage validation bypasses
- Price manipulation during minting
- Invalid slippage parameters
- Boundary condition testing

#### 4. Callback Manipulation (`testStressCallbackManipulation`)
- ERC1155 callback state corruption
- Callback reentrancy attacks
- Malicious callback implementations
- State manipulation during callbacks

#### 5. Flash Loan Attacks (`testStressFlashLoanAttacks`)
- Price manipulation via flash loans
- Liquidity manipulation attacks
- Sandwich attack scenarios
- Arbitrage-based attacks

#### 6. State Corruption (`testStressStateCorruption`)
- Storage collision attacks
- Delegate call corruption
- Selfdestruct-based corruption
- CREATE2 manipulation

#### 7. Property-Based Testing
- Fuzz testing with random parameters (`testFuzzMintParameters`)
- Slippage validation fuzzing (`testFuzzSlippageValidation`)
- Invariant checking (`invariantSystemIntegrity`)

#### 8. Concurrent Load Testing
- Multiple users performing operations simultaneously
- High-load minting scenarios
- Race condition testing

#### 9. Edge Case Testing
- Extreme boundary values (1 wei to max uint256)
- Invalid superform IDs
- Malformed input parameters

## Usage

### Running Individual Tests

```bash
# Run all stress tests
forge test --match-contract SuperFormMintStressTest -v

# Run specific test categories
forge test --match-test testStressReentrancyMinting -v
forge test --match-test testStressAccessControl -v
forge test --match-test testFuzzMintParameters -v

# Run with fuzzing enabled
forge test --match-contract SuperFormMintStressTest --fuzz-runs 1000 -v
```

### Running with Custom Configuration

```bash
# Use stress test profile (higher fuzz runs, more invariants)
FOUNDRY_PROFILE=stress_test forge test --match-contract SuperFormMintStressTest -v

# Run on specific network fork
forge test --fork-url $MAINNET_RPC_URL --match-contract SuperFormMintStressTest -v
```

### Automated Test Runner

```bash
# Run the automated stress test script
./run_stress_tests.sh
```

This script:
1. Creates isolated test environment
2. Copies only necessary files
3. Runs comprehensive test suite
4. Cleans up temporary files

## Configuration

### Foundry Profile Configuration

The `foundry.toml` includes a specialized `stress_test` profile:

```toml
[profile.stress_test]
src = "src:test"
out = "out_stress"
solc_version = "0.8.23"
fuzz = { runs = 1000 }
invariant = { runs = 500 }
# Excludes problematic directories
skip = ["superform_repo*", "organized*", "archive"]
```

### Test Parameters

Key constants that can be adjusted:

```solidity
uint256 constant ENTIRE_SLIPPAGE = 10000;        // 100% slippage denominator
uint256 constant MAX_TEST_ITERATIONS = 1000;     // Max fuzz iterations
uint256 constant MAX_CONCURRENT_USERS = 50;      // Concurrent user simulation
```

## Attack Vectors Tested

### 1. Reentrancy Attacks

**Direct Reentrancy:**
- Attacker contract calls mint function
- Callback reenters the same function
- Exploits state changes after external calls

**Cross-Function Reentrancy:**
- Attack spans multiple functions
- State dependencies exploited
- Complex reentrancy chains

**Callback-Based Reentrancy:**
- ERC1155 callbacks used for reentrancy
- State manipulation during transfers
- Callback validation bypasses

### 2. Access Control Bypasses

**OnlyMinter Bypass:**
- Attempts to mint without proper authorization
- Registry manipulation attacks
- Permission system exploitation

**State Registry Attacks:**
- Manipulating state registry IDs
- Cross-chain permission bypasses
- Registry state corruption

### 3. Slippage Manipulation

**Price Manipulation:**
- Flash loan price manipulation
- Sandwich attacks on minting
- Liquidity manipulation

**Validation Bypasses:**
- Invalid slippage parameters
- Boundary condition exploits
- Rounding error exploitation

### 4. State Corruption

**Storage Collisions:**
- Variable shadowing attacks
- Storage slot manipulation
- Delegate call corruption

**Selfdestruct Attacks:**
- Contract destruction during minting
- State reset exploitation
- Initialization bypasses

## Invariants Checked

The framework maintains several system invariants:

1. **Balance Integrity:** Total ETH balances don't decrease unexpectedly
2. **Unauthorized Minting:** Attackers cannot hold SuperPositions
3. **User Balance Preservation:** Active users maintain minimum balances
4. **Superform Consistency:** Superform states remain valid
5. **State Synchronization:** Critical state variables stay consistent

## Test Results Interpretation

### Expected Behaviors

- **Reentrancy Tests:** All attack attempts should revert
- **Access Control Tests:** Unauthorized operations should revert
- **Slippage Tests:** Invalid slippage should revert
- **Fuzz Tests:** All parameter combinations should be handled safely
- **Invariant Tests:** System properties should always hold

### Failure Analysis

When tests fail, analyze:

1. **Reentrancy Success:** Indicates vulnerable code path
2. **Access Bypass:** Permission system compromise
3. **Slippage Acceptance:** Validation logic flaw
4. **Invariant Violation:** System state corruption
5. **Fuzz Test Failure:** Edge case not handled

## Extending the Framework

### Adding New Attack Vectors

1. Create new attacker contract inheriting from base attack pattern
2. Implement attack logic in `executeAttack` function
3. Add test case to main stress test contract
4. Include in invariant checking if applicable

### Adding New Invariants

1. Define invariant property in `invariantSystemIntegrity`
2. Ensure invariant holds under all conditions
3. Add appropriate assertions
4. Test invariant violations with crafted scenarios

### Custom Test Scenarios

1. Extend existing test functions
2. Add new test functions following naming convention
3. Include proper setup and teardown
4. Add to automated test runner

## Security Considerations

### Test Environment Safety

- Tests run on forked mainnet (read-only operations)
- No real funds at risk
- Isolated test environment
- Clean state between tests

### Attack Simulation

- All attacks are simulated, not executed on mainnet
- Malicious contracts deploy to test environment only
- No persistent state changes
- Revert on attack success (expected behavior)

## Performance Optimization

### Fuzz Testing Optimization

- Configurable fuzz runs (default: 1000)
- Targeted parameter bounding
- Efficient invariant checking
- Parallel test execution

### Load Testing

- Configurable concurrent users
- Memory-efficient state tracking
- Gas-optimized test contracts
- Minimal external calls

## Integration with CI/CD

The framework supports integration with continuous integration:

```yaml
# Example GitHub Actions
- name: Run Stress Tests
  run: |
    FOUNDRY_PROFILE=stress_test forge test --match-contract SuperFormMintStressTest
    ./run_stress_tests.sh
```

## Troubleshooting

### Common Issues

1. **Compilation Errors:** Check Solidity version compatibility
2. **Fork Connection:** Verify RPC endpoint availability
3. **Gas Limits:** Increase gas limits for complex fuzzing
4. **Memory Issues:** Reduce concurrent users or test scope

### Debug Mode

Enable verbose logging:

```bash
forge test --match-contract SuperFormMintStressTest -vvv
```

## Future Enhancements

### Planned Features

- **Multi-chain Testing:** Cross-chain minting stress tests
- **MEV Integration:** Front-running and sandwich attack simulation
- **Gas Optimization:** Gas usage analysis and optimization
- **Formal Verification:** Integration with formal verification tools
- **Performance Benchmarking:** Comparative performance analysis

### Research Areas

- **Quantum-State Attacks:** Advanced state manipulation techniques
- **Cross-Protocol Attacks:** Multi-protocol exploit chains
- **Economic Attacks:** Incentive manipulation and economic exploits
- **Governance Attacks:** DAO and governance-related vulnerabilities

---

## Quick Start

1. **Setup Environment:**
   ```bash
   npm install
   forge install
   ```

2. **Run Basic Tests:**
   ```bash
   forge test --match-contract SuperFormMintStressTest -v
   ```

3. **Run Full Stress Suite:**
   ```bash
   ./run_stress_tests.sh
   ```

4. **Run with Fuzzing:**
   ```bash
   FOUNDRY_PROFILE=stress_test forge test --match-contract SuperFormMintStressTest --fuzz-runs 5000
   ```

The framework provides comprehensive coverage of SuperForm minting vulnerabilities with automated testing, fuzzing, and invariant checking.