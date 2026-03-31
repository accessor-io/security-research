# Coin Mixer Script

An advanced ERC20 coin mixer that scatters tokens across newly generated wallets, performs complex mixing patterns, and swaps across multiple decentralized exchanges.

## Overview

This script implements a coin mixing system that:

1. **Generates multiple wallets** - Creates 50 new wallets with unique private keys
2. **Saves private keys** - Stores all private keys in `mixer_wallet_keys.txt` for tracking
3. **Swaps stETH for ETH** - Main wallet swaps a portion of stETH for ETH (for gas)
4. **Distributes tokens** - Evenly distributes stETH and ETH across all generated wallets
5. **Complex mixing** - Performs multiple rounds of mixing with various patterns:
   - Circular transfers
   - Random cross-wallet transfers
   - Split and merge patterns
   - Chain transfers (A->B->C->D)
6. **Multi-protocol swaps** - Swaps stETH on different DEXes (Uniswap V2, Sushiswap) for decentralized tokens
7. **Operation tracking** - Generates a map of all operations in `mixer_operation_map.txt`

## Features

### Wallet Generation
- Generates 50 wallets by default
- Each wallet has a unique private key
- All keys saved to `mixer_wallet_keys.txt`

### Mixing Patterns
The mixer uses several obfuscation patterns:

1. **Circular Transfers**: Tokens flow in a circular pattern (A->B->C->A)
2. **Random Cross-Wallet**: Random selection of source and destination wallets
3. **Split and Merge**: Split tokens to multiple wallets, then merge back
4. **Chain Transfers**: Sequential transfers through multiple wallets

### Supported DEXes
- Uniswap V2
- Sushiswap

### Supported Tokens
The mixer swaps stETH for decentralized tokens with no black/whitelists:
- UNI (Uniswap)
- LINK (Chainlink)
- WBTC (Wrapped Bitcoin)
- SNX (Synthetix)
- YFI (Yearn Finance)
- MATIC (Polygon)
- SUSHI (Sushiswap)
- MKR (Maker)

## Usage

### Prerequisites
1. Foundry installed
2. Private key set in environment variable
3. Main wallet has stETH balance

### Setup
```bash
export PRIVATE_KEY=your_private_key_here
```

### Run the Script
```bash
cd /Users/acc/misc/bcbot
forge script script/CoinMixer.s.sol:CoinMixer --rpc-url $RPC_URL --broadcast -vvv
```

### For Mainnet
```bash
forge script script/CoinMixer.s.sol:CoinMixer \
  --rpc-url https://eth-mainnet.g.alchemy.com/v2/YOUR_API_KEY \
  --broadcast \
  --verify \
  -vvv
```

### For Testing (Fork)
```bash
forge script script/CoinMixer.s.sol:CoinMixer \
  --rpc-url https://eth-mainnet.g.alchemy.com/v2/YOUR_API_KEY \
  --fork-block-number latest \
  -vvv
```

## Output Files

### mixer_wallet_keys.txt
Contains:
- Main wallet address and private key
- All generated wallet addresses and private keys
- Format: Address and Private Key pairs

### mixer_operation_map.txt
Contains:
- Complete operation log with timestamps
- Transfer history (from/to addresses)
- Token amounts and types
- DEX/Bridge used for swaps
- Transaction hashes
- Final wallet balances summary

## Configuration

### Adjustable Parameters

In the `run()` function, you can modify:

```solidity
uint256 numWallets = 50; // Number of wallets to generate
uint256 swapPercentage = 10; // Percentage of stETH to swap for ETH (for gas)
```

### Mixing Rounds

```solidity
uint256 numRounds = 7; // Number of mixing rounds
```

### Swap Threshold

```solidity
if (wallets[i].stETHBalance > 0.01 ether) { // Minimum threshold for swaps
```

## Security Considerations

1. **Private Keys**: The `mixer_wallet_keys.txt` file contains sensitive information. Store securely.
2. **Gas Costs**: Ensure sufficient ETH for gas across all operations
3. **Slippage**: Swaps use 0 slippage tolerance - adjust if needed
4. **Network**: Test on a fork or testnet before mainnet

## Operation Flow

1. **Initialization**
   - Main wallet receives stETH
   - Script generates 50 wallets

2. **Gas Preparation**
   - Swaps 10% of stETH for ETH
   - Keeps ETH for gas operations

3. **Distribution**
   - Distributes remaining stETH evenly (90% / 50 wallets)
   - Distributes ETH for gas (80% of swapped ETH / 50 wallets)

4. **Mixing Rounds** (7 rounds)
   - Round 1-7: Various mixing patterns applied
   - Each round uses different algorithms

5. **Token Swaps**
   - Wallets with sufficient stETH swap on different DEXes
   - Swaps distributed across Uniswap V2 and Sushiswap

6. **Final Mixing**
   - Swapped tokens mixed across wallets
   - Additional obfuscation layer

7. **Documentation**
   - All operations logged
   - Wallet balances tracked
   - Operation map generated

## Customization

### Add More DEXes
Add router addresses to the `swapStETHOnMultipleProtocols()` function.

### Add More Tokens
Extend the `decentralizedTokens` array with additional token addresses.

### Modify Mixing Patterns
Edit the `performMixingOperations()` function to add custom patterns.

### Add Bridge Support
Uncomment and implement `performBridgeOperations()` for cross-chain mixing.

## Troubleshooting

### Insufficient Gas
- Increase the `swapPercentage` to get more ETH for gas
- Reduce `numWallets` if gas costs are too high

### Swap Failures
- Check token liquidity on target DEX
- Verify token addresses are correct
- Ensure sufficient balance for swaps

### Compilation Errors
- Ensure Solidity version matches (0.8.20)
- Check all interface definitions are present

## Notes

- The mixer is designed for maximum obfuscation
- Operation map allows you to track all movements
- Private keys are essential for accessing mixed funds
- All operations are on-chain and publicly visible
- The mixing patterns are designed to be difficult to trace

## Disclaimer

This tool is for educational and research purposes. Ensure compliance with local regulations regarding cryptocurrency mixing services.





