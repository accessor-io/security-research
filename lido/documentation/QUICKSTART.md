# Quick Start Guide - Vulnerability Proofs

## Quick Compilation and Testing

### Option 1: Using Make (Easiest)

```bash
# Install dependencies and compile
make install
make compile

# Run all tests
make test

# Run specific vulnerability tests
make test-precision
make test-timestamp
make test-reentrancy

# Clean build artifacts
make clean
```

### Option 2: Using Foundry Directly

```bash
# Install Foundry (if not installed)
curl -L https://foundry.paradigm.xyz | bash
foundryup

# Install dependencies
forge install OpenZeppelin/openzeppelin-contracts --no-commit
forge install foundry-rs/forge-std --no-commit

# Compile
forge build

# Test
forge test -vvv

# Test specific vulnerability
forge test --match-test test_PrecisionLossExists -vvv
```

### Option 3: Standalone Compilation

The `test/StandaloneProofs.sol` file contains contracts that compile independently:

```bash
# Compile standalone proofs (no dependencies needed)
solc --abi --bin -o out test/StandaloneProofs.sol
```

## Test Files Structure

```
lido_analysis/
├── test/
│   ├── VulnerabilityProofs.t.sol    # Full Foundry test suite
│   └── StandaloneProofs.sol         # Standalone proof contracts
├── script/
│   └── DeployProofs.s.sol           # Deployment script
├── vulnerability_proofs.sol          # Original proof contracts
├── foundry.toml                      # Foundry configuration
├── Makefile                          # Build automation
└── COMPILATION_GUIDE.md              # Detailed guide
```

## Running Tests

### All Tests
```bash
forge test -vvv
```

### Specific Vulnerability Tests

1. **Reentrancy**
   ```bash
   forge test --match-test test_Reentrancy -vvv
   ```

2. **Timestamp Manipulation**
   ```bash
   forge test --match-test test_Timestamp -vvv
   ```

3. **Precision Loss**
   ```bash
   forge test --match-test test_PrecisionLoss -vvv
   ```

4. **Access Control**
   ```bash
   forge test --match-test test_AccessControl -vvv
   ```

5. **Withdrawal Finalization**
   ```bash
   forge test --match-test test_WithdrawalFinalization -vvv
   ```

6. **Unchecked External Call**
   ```bash
   forge test --match-test test_UncheckedExternalCall -vvv
   ```

## Expected Test Results

All tests should **PASS** - this confirms vulnerabilities exist:

```
Running 15 tests for test/VulnerabilityProofs.t.sol:VulnerabilityProofsTest
[PASS] test_ReentrancyVulnerabilityExists()
[PASS] test_TimestampManipulationPossible()
[PASS] test_PrecisionLossExists()
[PASS] test_AccessControlWeakness()
[PASS] test_WithdrawalFinalizationManipulation()
[PASS] test_UncheckedExternalCall()
[PASS] test_TimestampValidationMitigation()
[PASS] test_PrecisionMitigation()
[PASS] test_BoundsCheckingMitigation()
...
Test result: ok. 15 passed; 0 failed
```

## Standalone Proof Contracts

The `test/StandaloneProofs.sol` file contains simplified proof contracts that:
- Don't require Lido contracts to compile
- Demonstrate vulnerabilities independently
- Can be deployed and tested separately

### Compile Standalone Proofs

```bash
forge build --match-path test/StandaloneProofs.sol
```

### Deploy Standalone Proofs

```bash
# Set environment variables
export PRIVATE_KEY=your_private_key
export SEPOLIA_RPC_URL=https://sepolia.infura.io/v3/your_key

# Deploy
forge script script/DeployProofs.s.sol --rpc-url $SEPOLIA_RPC_URL --broadcast
```

## Verification Checklist

- [ ] Foundry installed and working
- [ ] Dependencies installed
- [ ] Contracts compile successfully
- [ ] Tests run and pass
- [ ] Standalone proofs compile
- [ ] Deployment script works (testnet)

## Troubleshooting

### "forge: command not found"
```bash
curl -L https://foundry.paradigm.xyz | bash
foundryup
```

### Import errors
```bash
forge install OpenZeppelin/openzeppelin-contracts --no-commit
forge install foundry-rs/forge-std --no-commit
```

### Compilation errors
- Check Solidity version matches (0.8.9)
- Verify file paths are correct
- Ensure all imports are available

## Next Steps

1. ✅ Compile contracts
2. ✅ Run tests
3. ✅ Review test output
4. ✅ Verify vulnerabilities
5. ✅ Test mitigations
6. 📧 Report findings responsibly

## Support

- **Foundry Docs**: https://book.getfoundry.sh/
- **Compilation Guide**: See COMPILATION_GUIDE.md
- **Test Cases**: See exploit_test_cases.md


