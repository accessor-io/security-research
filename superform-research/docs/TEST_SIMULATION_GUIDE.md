# Coin Mixer Test Simulation Guide

This guide explains how to test and simulate the Coin Mixer without actually broadcasting transactions.

## Quick Start

### Option 1: Test with Auto-Funding (Recommended)

This version automatically funds the test wallet from a whale on the fork:

```bash
cd /Users/acc/misc/bcbot
./test_coin_mixer_with_funding.sh https://eth-mainnet.g.alchemy.com/v2/YOUR_API_KEY
```

### Option 2: Test with Existing Balance

If your wallet already has stETH:

```bash
cd /Users/acc/misc/bcbot
./test_coin_mixer.sh https://eth-mainnet.g.alchemy.com/v2/YOUR_API_KEY
```

### Option 3: Manual Forge Command

```bash
cd /Users/acc/misc/bcbot

# With auto-funding
forge script script/CoinMixerTestWithFunding.s.sol:CoinMixerTestWithFunding \
  --fork-url https://eth-mainnet.g.alchemy.com/v2/YOUR_API_KEY \
  --fork-block-number latest \
  -vvv

# Without funding (requires stETH in wallet)
forge script script/CoinMixerTest.s.sol:CoinMixerTest \
  --fork-url https://eth-mainnet.g.alchemy.com/v2/YOUR_API_KEY \
  --fork-block-number latest \
  -vvv
```

## What the Test Does

The test simulation:

1. **Generates 10 wallets** (reduced from 50 for faster testing)
2. **Saves private keys** to `mixer_wallet_keys.txt`
3. **Funds test wallet** (if using auto-funding version):
   - Transfers 50 stETH from a whale to test wallet
   - Funds with 20 ETH for gas
4. **Swaps stETH for ETH** (10% of balance)
5. **Distributes tokens** across wallets
6. **Performs 3 mixing rounds** (reduced from 7)
7. **Swaps on DEXes** (limited to 3 swaps)
8. **Generates operation map** in `mixer_operation_map.txt`

## Test Parameters

The test uses reduced parameters for speed:

- **Wallets**: 10 (vs 50 in production)
- **Mixing Rounds**: 3 (vs 7 in production)
- **Swaps**: 3 maximum (vs all wallets in production)
- **No broadcast**: All operations are simulated only

## Output Files

After running the test, you'll get:

1. **mixer_wallet_keys.txt**
   - All generated wallet addresses
   - Private keys for each wallet
   - Main wallet information

2. **mixer_operation_map.txt**
   - Complete operation log
   - All transfers and swaps
   - Wallet balance summaries
   - Transaction hashes

## Troubleshooting

### "No stETH in main wallet"

If using the basic test script without funding:
- Use `CoinMixerTestWithFunding` instead
- Or manually fund the wallet on the fork before running

### "Whale balances too low"

The auto-funding script looks for whales with >100 stETH. If none found:
- Try a different fork block number
- Or manually fund the test wallet

### Swap Failures

Swaps may fail if:
- Insufficient liquidity on DEX
- Token address incorrect
- Insufficient balance

Check the console output for specific error messages.

## Environment Variables

You can set a custom private key:

```bash
export PRIVATE_KEY=0x...
./test_coin_mixer_with_funding.sh $RPC_URL
```

If not set, uses default test key: `0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80`

## Fork vs Real Network

**Fork Mode (Recommended for Testing)**:
- Uses `--fork-url` flag
- Creates isolated environment
- No real transactions
- Safe to test

**Real Network**:
- Remove `--fork-url` flag
- Add `--broadcast` flag
- Sends real transactions
- Costs gas

## Example Output

```
=== Coin Mixer TEST SIMULATION WITH FUNDING ===
Main Wallet: 0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266
Fork Block: 18500000
Chain ID: 1

=== Funding Test Wallet ===
Initial stETH Balance: 0
Whale 1 stETH Balance: 50000000000000000000000
Transferring 50000000000000000000000 stETH from whale to test wallet
New stETH Balance: 50000000000000000000000

=== Generating Wallets ===
Generated Wallet: 0x...
...

=== TEST SUMMARY ===
Total Wallets Generated: 10
Total Operations Recorded: 45
Total stETH in wallets: 45000000000000000000000
Total ETH in wallets: 4000000000000000000
Total swaps performed: 3
```

## Next Steps

After successful simulation:

1. Review `mixer_operation_map.txt` to verify operations
2. Check `mixer_wallet_keys.txt` for all private keys
3. Adjust parameters in the script if needed
4. Run on real network (with `--broadcast`) when ready

## Safety Notes

- Test simulations are safe - no real transactions
- Private keys in output files are sensitive - store securely
- Fork mode isolates all state changes
- Always test before running on mainnet





