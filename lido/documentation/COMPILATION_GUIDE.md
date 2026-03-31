# Compilation Guide for Vulnerability Proofs

This guide explains how to compile and test the vulnerability proof contracts.

## Prerequisites

### Option 1: Foundry (Recommended)

```bash
# Install Foundry
curl -L https://foundry.paradigm.xyz | bash
foundryup

# Verify installation
forge --version
```

### Option 2: Hardhat

```bash
npm install --save-dev hardhat @nomicfoundation/hardhat-toolbox
```

### Option 3: Solidity Compiler (solc)

```bash
# Install solc
brew install solidity  # macOS
# or
sudo apt-get install solc  # Linux
```

## Compilation with Foundry

### 1. Initialize Foundry Project

```bash
cd /Users/acc/misc/lido_analysis
forge init --no-git --force .
```

### 2. Install Dependencies

```bash
# Install OpenZeppelin contracts
forge install OpenZeppelin/openzeppelin-contracts --no-commit

# Install Foundry standard library
forge install foundry-rs/forge-std --no-commit
```

### 3. Update foundry.toml

Create or update `foundry.toml`:

```toml
[profile.default]
src = "."
out = "out"
libs = ["lib"]
solc = "0.8.9"
optimizer = true
optimizer_runs = 200

[profile.default.auto_detect_solc]
```

### 4. Compile Contracts

```bash
# Compile all contracts
forge build

# Compile specific file
forge build --match-path vulnerability_proofs.sol

# Compile with verbose output
forge build -vvv
```

### 5. Run Tests

```bash
# Run all tests
forge test

# Run specific test file
forge test --match-path test/VulnerabilityProofs.t.sol

# Run with verbose output
forge test -vvv

# Run specific test function
forge test --match-test test_PrecisionLossExists -vvv
```

## Compilation with Hardhat

### 1. Initialize Hardhat Project

```bash
cd /Users/acc/misc/lido_analysis
npm init -y
npx hardhat init
```

### 2. Install Dependencies

```bash
npm install --save-dev @nomicfoundation/hardhat-toolbox
npm install @openzeppelin/contracts
```

### 3. Update hardhat.config.js

```javascript
require("@nomicfoundation/hardhat-toolbox");

module.exports = {
  solidity: {
    version: "0.8.9",
    settings: {
      optimizer: {
        enabled: true,
        runs: 200
      }
    }
  },
  paths: {
    sources: "./",
    tests: "./test",
    cache: "./cache",
    artifacts: "./artifacts"
  }
};
```

### 4. Compile

```bash
npx hardhat compile
```

### 5. Run Tests

```bash
npx hardhat test
```

## Compilation with solc (Standalone)

### 1. Compile Single File

```bash
solc --abi --bin --overwrite -o out vulnerability_proofs.sol
```

### 2. Compile with Import Resolution

```bash
solc --abi --bin \
  --include-path node_modules \
  --include-path lib \
  -o out \
  vulnerability_proofs.sol
```

## Testing Standalone Proofs

The `test/StandaloneProofs.sol` file contains contracts that can be compiled independently without requiring Lido contracts:

```bash
# Compile standalone proofs
forge build --match-path test/StandaloneProofs.sol

# These contracts demonstrate vulnerabilities without external dependencies
```

## Expected Compilation Results

### Successful Compilation

```
Compiler run successful. Artifact(s) can be found in "out" directory.
```

### Common Errors and Fixes

1. **Import Errors**
   ```
   Error: Source "vulnerability_proofs.sol" not found
   ```
   Fix: Ensure file paths are correct, check foundry.toml or hardhat.config.js

2. **Version Mismatch**
   ```
   Error: ParserError: Source file requires different compiler version
   ```
   Fix: Update solc version in config to match pragma (0.8.9)

3. **Missing Dependencies**
   ```
   Error: Source "@openzeppelin/contracts/..." not found
   ```
   Fix: Install dependencies with `forge install` or `npm install`

## Running Proof Tests

### Foundry Test Output

```bash
$ forge test -vvv

Running 15 tests for test/VulnerabilityProofs.t.sol:VulnerabilityProofsTest
[PASS] test_ReentrancyVulnerabilityExists() (gas: 1234)
[PASS] test_TimestampManipulationPossible() (gas: 5678)
[PASS] test_PrecisionLossExists() (gas: 9012)
...
Test result: ok. 15 passed; 0 failed; finished in 2.34s
```

### Interpreting Results

- **PASS**: Vulnerability exists and is demonstrated
- **FAIL**: Test logic error (not vulnerability fixed)
- **REVERT**: Expected behavior for exploit attempts

## Manual Verification

### 1. Check Compilation Artifacts

```bash
ls -la out/
# Should see .abi and .bin files for each contract
```

### 2. Verify Contract Logic

```bash
# Deploy to testnet (e.g., Sepolia)
forge script script/DeployProofs.s.sol --rpc-url $SEPOLIA_RPC_URL --broadcast
```

### 3. Interact with Contracts

```bash
# Use cast to call functions
cast call <CONTRACT_ADDRESS> "demonstratePrecisionLoss()" --rpc-url $RPC_URL
```

## Security Considerations

⚠️ **WARNING**: These are proof-of-concept contracts for security research.

- **DO NOT** deploy to mainnet
- **DO NOT** use maliciously
- **DO** test only on testnets
- **DO** report findings responsibly

## Troubleshooting

### Issue: Contracts won't compile

1. Check Solidity version matches pragma
2. Verify all imports are available
3. Ensure file paths are correct
4. Check for syntax errors

### Issue: Tests fail

1. Verify test environment setup
2. Check that mocks are properly configured
3. Ensure test data is valid
4. Review test logic

### Issue: Import errors

1. Install missing dependencies
2. Update foundry.toml or hardhat.config.js paths
3. Check import statements match installed versions

## Next Steps

1. Compile all proof contracts
2. Run test suite
3. Review test output
4. Verify vulnerabilities exist
5. Test mitigations
6. Report findings responsibly

## Support

For issues with:
- **Foundry**: https://book.getfoundry.sh/
- **Hardhat**: https://hardhat.org/docs
- **Solidity**: https://docs.soliditylang.org/

For vulnerability reporting:
- **Lido Security**: security@lido.fi


