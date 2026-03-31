# Submit Thousands of Transactions - Local Test

This demonstrates precision loss by actually submitting thousands of small transactions to a local Anvil chain.

## Quick Start

```bash
./install_and_submit.sh
```

This will:
1. Install Foundry if not present
2. Start Anvil local chain
3. Deploy the test contract
4. Submit 1,000 transactions of 1 wei each
5. Submit 10,000 transactions of 1 wei each  
6. Submit 100,000 transactions of 1 wei each (batched)
7. Show results demonstrating precision loss

## Manual Execution

If Foundry is already installed:

```bash
# Start Anvil
anvil --host 127.0.0.1 --port 8545

# In another terminal, run the script
export PRIVATE_KEY=0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
forge script script/SubmitTxs.s.sol:SubmitTxsScript --rpc-url http://127.0.0.1:8545 --broadcast -vvv
```

## What It Does

1. **Deploys Contract**: `SubmitThousandsTxs.sol` which simulates Lido's precision loss vulnerability
2. **Submits Transactions**: 
   - 1,000 individual deposits of 1 wei
   - 10,000 individual deposits of 1 wei
   - 100,000 batched deposits of 1 wei
3. **Tracks Results**: Contract tracks total deposited vs total shares received
4. **Demonstrates Loss**: Shows that individual small deposits give 0 shares, but total should give shares

## Expected Results

- **1,000 deposits of 1 wei**: 0 shares received (precision lost)
- **10,000 deposits of 1 wei**: 0 shares received (precision lost)
- **100,000 deposits of 1 wei**: 0 shares received (precision lost)
- **Total deposited**: 111,000 wei
- **Total shares received**: 0 shares
- **Expected shares**: ~91,058 shares (if deposited as single transaction)
- **Precision loss**: ~91,058 shares

## Files

- `submit_thousands_txs.sol` - Contract that simulates precision loss
- `script/SubmitTxs.s.sol` - Foundry script to submit transactions
- `install_and_submit.sh` - Automated setup and execution script


