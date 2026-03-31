# Proof Demonstration Guide

## Quick Proof Demo (No Installation Required)

Run the demonstration script:

```bash
cd /Users/acc/misc/lido_analysis
./demo_proofs.sh
```

This shows all 6 vulnerabilities with code examples and explanations.

## Full Local Chain Demo

### Option 1: Automated Script

```bash
cd /Users/acc/misc/lido_analysis
./run_local_chain.sh
```

This will:
1. Install Foundry (if needed)
2. Start Anvil local chain
3. Deploy proof contracts
4. Run tests
5. Show results

### Option 2: Manual Steps

#### 1. Install Foundry

```bash
curl -L https://foundry.paradigm.xyz | bash
source ~/.zshenv
foundryup
```

#### 2. Start Local Chain

```bash
# Terminal 1: Start Anvil
anvil --port 8545

# You'll see:
# Listening on 0.0.0.0:8545
# Accounts:
# Account[0]: 0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266
# Private Key: 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
```

#### 3. Install Dependencies

```bash
# Terminal 2: Install dependencies
cd /Users/acc/misc/lido_analysis
forge install OpenZeppelin/openzeppelin-contracts --no-commit
forge install foundry-rs/forge-std --no-commit
```

#### 4. Compile Contracts

```bash
forge build
```

Expected output:
```
Compiler run successful. Artifact(s) can be found in "out" directory.
```

#### 5. Deploy Proof Contracts

```bash
export PRIVATE_KEY=0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
forge script script/DeployProofs.s.sol --rpc-url http://localhost:8545 --broadcast
```

#### 6. Run Tests

```bash
forge test --rpc-url http://localhost:8545 -vvv
```

Expected output:
```
Running 15 tests for test/VulnerabilityProofs.t.sol:VulnerabilityProofsTest
[PASS] test_ReentrancyVulnerabilityExists()
[PASS] test_TimestampManipulationPossible()
[PASS] test_PrecisionLossExists()
...
Test result: ok. 15 passed; 0 failed
```

## Interactive Proof Demonstration

### Proof #1: Precision Loss

```bash
# Deploy PrecisionLossProof
cast send --private-key $PRIVATE_KEY \
  --rpc-url http://localhost:8545 \
  --create $(cat out/PrecisionLossProof.bin) \
  --constructor-args

# Call demonstratePrecisionLoss
cast call <CONTRACT_ADDRESS> \
  "demonstratePrecisionLoss()" \
  --rpc-url http://localhost:8545

# Expected: Shows precision loss (shares = 0 for small deposits)
```

### Proof #2: Timestamp Manipulation

```bash
# Deploy TimestampValidationProof
cast send --private-key $PRIVATE_KEY \
  --rpc-url http://localhost:8545 \
  --create $(cat out/TimestampValidationProof.bin)

# Test weak validation
cast call <CONTRACT_ADDRESS> \
  "weakValidation(uint256)" \
  1000 \
  --rpc-url http://localhost:8545

# Test replay attack
cast call <CONTRACT_ADDRESS> \
  "canReplayOldReport(uint256,uint256)" \
  1000 \
  2000 \
  --rpc-url http://localhost:8545

# Expected: Returns true (replay possible)
```

### Proof #3: Withdrawal Finalization

```bash
# Deploy WithdrawalFinalizationProof
cast send --private-key $PRIVATE_KEY \
  --rpc-url http://localhost:8545 \
  --create $(cat out/WithdrawalFinalizationProof.bin)

# Test manipulation
cast call <CONTRACT_ADDRESS> \
  "demonstrateManipulation()" \
  --rpc-url http://localhost:8545

# Expected: Shows attack is possible
```

## Proof Results Interpretation

### Test Results

When tests PASS, it means:
- ✅ Vulnerability exists (as demonstrated)
- ✅ Proof contract works correctly
- ✅ Attack scenario is valid

### Contract Interactions

When calling proof functions:
- **Returns true/1**: Vulnerability confirmed
- **Returns false/0**: Check failed (unexpected)
- **Reverts**: Expected behavior for invalid inputs

## Expected Proof Outputs

### Precision Loss Proof

```
smallDeposit: 1 wei
calculatedShares: 0 wei
expectedShares: 0.95 wei (but truncated)
precisionLost: true
```

### Timestamp Manipulation Proof

```
oldTimestamp: 1000
currentTimestamp: 2000
weakValidation: true (passes)
isReplay: true (old report)
canReplay: true (vulnerability confirmed)
```

### Withdrawal Finalization Proof

```
requiredETH: 1000 ETH
providedETH: 900 ETH
upperBoundOK: true (passes)
lowerBoundOK: false (would fail)
attackPossible: true (vulnerability confirmed)
```

## Troubleshooting

### Anvil won't start

```bash
# Check if port is in use
lsof -i :8545

# Use different port
anvil --port 8546
```

### Contracts won't compile

```bash
# Clean and rebuild
forge clean
forge build
```

### Tests fail

```bash
# Run with more verbosity
forge test -vvvv

# Check Anvil is running
curl http://localhost:8545
```

## Next Steps

1. ✅ Run demo script: `./demo_proofs.sh`
2. ✅ Start local chain: `./run_local_chain.sh`
3. ✅ Review test results
4. ✅ Interact with deployed contracts
5. ✅ Verify vulnerabilities
6. 📧 Report findings responsibly


