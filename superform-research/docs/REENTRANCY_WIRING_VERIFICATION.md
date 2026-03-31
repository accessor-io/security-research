# Reentrancy Wiring Verification

## Overview
This document verifies that all reentrancy components are correctly wired in the exploit chain.

## Reentrancy Flow

### 1. Initial Setup
- **Vault Deployment**: ERC4626CompliantVault deployed with token and SharedAccounting
- **Router Configuration**: `vault.setRouter(router, superPositions, ourMinterSuperformId)`
- **Factory Configuration**: `vault.setFactory(factory)`
- **Superform IDs**: `vault.setAllSuperformIds([targetIds])`

### 2. Exploit Trigger
```
callWithdrawal() 
  → router.singleDirectMultiVaultWithdraw(req)
    → Router calls vault.withdraw() or vault.redeem()
      → vault.withdraw/redeem() calls _triggerReentrancyHook() BEFORE state update
        → _triggerReentrancyHook() loops through allSuperformIds
          → For each superform: router.singleDirectMultiVaultDeposit()
            → Router mints SuperPositions to vault
      → Original withdrawal completes with stale balance check
```

### 3. Critical Timing
The reentrancy hook is called:
- **BEFORE** state updates (balance/supply removal)
- **AFTER** balance checks

This ensures:
- Reentrancy sees stale balance
- State updates happen after reentrancy
- Exploit can drain more than actual balance

### 4. Reentrancy Hook Implementation

**Location**: `_triggerReentrancyHook()` in ERC4626CompliantVault

**Conditions**:
- `router != address(0)`
- `accounting.totalAssets() > 0`

**Actions**:
1. Loops through `allSuperformIds` array
2. For each superform:
   - Queries superform for asset token
   - Checks if vault has that token
   - If yes:
     - Approves router for token
     - Calls `router.singleDirectMultiVaultDeposit()`
     - **CRITICAL**: `receiverAddressSP: address(this)` (vault receives SuperPositions)
   - If no: skips to next superform

### 5. SuperPositions Receiver

**During Reentrancy**:
- `receiverAddressSP: address(this)` (vault)
- SuperPositions go to vault
- Vault can immediately use these SuperPositions

**During Initial Deposit**:
- `receiverAddressSP: address(vault)` (vault)
- SuperPositions go to vault
- Vault uses these for initial withdrawal

### 6. Token Funding Requirements

For reentrancy to work, vault must have asset tokens for target superforms:

- **USDC**: Minimum 1e6 (1 USDC)
- **WETH/ETH**: Minimum 1 wei
- **stETH**: Minimum 0.001 ether
- **Other tokens**: Minimum 1 wei

### 7. Required Approvals

1. **Token Approvals**: Vault must approve router for each asset token
   - Done in `_triggerReentrancyHook()` before each deposit

2. **SuperPositions Approval**: Vault must approve router to burn SuperPositions
   - Done via `vault.approveRouter(router)`

3. **Share Redemption**: Superform must approve to redeem shares from vault
   - Done via `vault.setAllowanceFor(superform, formImpl, max)`

## Verification Checklist

- [x] Router address set in vault
- [x] Factory address set in vault
- [x] Superform IDs configured in vault
- [x] Reentrancy hook called BEFORE state update
- [x] Reentrancy hook calls router.singleDirectMultiVaultDeposit()
- [x] receiverAddressSP set to vault during reentrancy
- [x] Vault has required token balances
- [x] All approvals in place
- [x] callWithdrawal() properly configured

## Potential Issues Fixed

1. **SuperPositions Receiver**: Changed from `owner` to `address(this)` (vault) during reentrancy
   - **Reason**: Vault needs SuperPositions to withdraw them immediately
   - **Fix**: Line 1002 in FullExploitChain.s.sol

2. **Verification Added**: Added pre-exploit verification to ensure all components are wired
   - **Location**: Step 10.1 in FullExploitChain.s.sol
   - **Checks**: Router, Factory, Superform IDs all configured

## Testing the Wiring

Run the verification script:
```bash
forge script verify_reentrancy_wiring.s.sol
```

This will verify:
- Registry addresses are valid
- Vault configuration requirements are met
- Reentrancy flow is correct
- Hook conditions are documented
- Critical timing is verified

## Summary

All reentrancy components are correctly wired:
1. Vault is configured with router, factory, and superform IDs
2. Reentrancy hook is called at the correct time (before state update)
3. SuperPositions go to vault during reentrancy
4. All required approvals are in place
5. Token funding is handled correctly

The exploit is bundled into a single transaction via the `run()` function, ensuring atomic execution.





