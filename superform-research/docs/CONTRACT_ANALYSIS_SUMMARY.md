# Superform Contract Analysis Summary

## Key Findings from Source Code Review

### 1. Function Signature
```solidity
function singleDirectSingleVaultDeposit(SingleDirectSingleVaultStateReq memory req_) external payable;
```

### 2. Struct Definitions (from DataTypes.sol)

**SingleDirectSingleVaultStateReq:**
```solidity
struct SingleDirectSingleVaultStateReq {
    SingleVaultSFData superformData;
}
```

**SingleVaultSFData:**
```solidity
struct SingleVaultSFData {
    uint256 superformId;  // Packed: address(160) | formImplementationId(32) | chainId(64)
    uint256 amount;  // MUST be > 0
    uint256 outputAmount;  // MUST be > 0, should be expected shares from previewDepositTo()
    uint256 maxSlippage;  // Must be <= 10000
    LiqRequest liqRequest;
    bytes permit2data;
    bool hasDstSwap;
    bool retain4626;
    address receiverAddress;  // MUST be non-zero
    address receiverAddressSP;  // MUST be non-zero for deposits
    bytes extraFormData;
}
```

**LiqRequest:**
```solidity
struct LiqRequest {
    bytes txData;  // Empty for same-chain direct deposit (no swap)
    address token;  // MUST match vault.asset for same-chain with empty txData
    address interimToken;
    uint8 bridgeId;
    uint64 liqDstChainId;
    uint256 nativeAmount;
}
```

### 3. Critical Validation Rules

**From `_validateSuperformData` (BaseRouterImplementation.sol:842-902):**
1. Superform must exist in factory (line 859)
2. `amount > 0` and `outputAmount > 0` (line 873)
3. `receiverAddress != address(0)` (line 880)
4. `receiverAddressSP != address(0)` for deposits (line 892)
5. Form implementation must not be paused (line 886)
6. `maxSlippage <= 10000` (line 870)

**From `_processDirectDeposit` (ERC4626FormImplementation.sol:163-165):**
- If `txData.length == 0` and `token != NATIVE`:
  - `token MUST == vault.asset` (reverts with `DIFFERENT_TOKENS` otherwise)

**From test code (ProtocolActions.sol:2453):**
- `outputAmount` should be calculated as: `IBaseForm(superform).previewDepositTo(amount)`
- This is the expected shares, NOT the asset amount

### 4. Deposit Flow

1. Router validates superform data
2. Router calls `_singleVaultTokenForward`:
   - Transfers tokens from user → router
   - Approves router → superform
3. Router calls superform's `_directDepositIntoVault`
4. Superform checks token matches vault asset (if no swap)
5. Superform transfers tokens from router → superform
6. Superform deposits to vault
7. Superform mints SuperPositions to user

### 5. Current Status

**Setup Complete:**
- ✅ New Tenderly fork configured
- ✅ Malicious vault deployed: `0x3491966dfa58C710ceB4E1ED1e89d28337F545c7`
- ✅ Valid superform identified: `0xeF101508bf4DC6CF0f0a0C135f39a41faB4E4389`
- ✅ SuperformId: `6277101736751488202320413448177351359564071351542378021769`
- ✅ Form implementation not paused

**Deposit Issues:**
- ❌ Deposit reverting with empty data (`0x`)
- Token set to WETH (matches vault asset) ✓
- outputAmount calculation needs verification
- All validation checks appear to pass

**Possible Causes:**
1. `outputAmount` validation failing (slippage check in superform)
2. Allowance issue (router → superform)
3. Vault deposit failing
4. Other low-level revert not visible

### 6. Next Steps

1. Get exact revert location from Tenderly trace
2. Verify `outputAmount` calculation (use `previewDepositTo`)
3. Check if vault accepts deposits (vault state)
4. Verify all allowances are correct

### 7. Scripts Created

- `DepositWETHAndExploit.s.sol` - WETH deposit with exploit
- `DepositWETHCorrect.s.sol` - WETH deposit with correct outputAmount
- `DepositUSDCWithCorrectParams.s.sol` - USDC deposit attempt
- `DepositAndExploitComplete.s.sol` - Complete flow

All scripts use correct struct format matching source code.






