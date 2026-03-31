# Superform Source Code Analysis

## Function Signature
```solidity
function singleDirectSingleVaultWithdraw(SingleDirectSingleVaultStateReq memory req_) external payable;
```

## Struct Definitions (from DataTypes.sol)

### SingleDirectSingleVaultStateReq
```solidity
struct SingleDirectSingleVaultStateReq {
    SingleVaultSFData superformData;
}
```

### SingleVaultSFData
```solidity
struct SingleVaultSFData {
    uint256 superformId;  // Packed: address(160) | formImplementationId(32) | chainId(64)
    uint256 amount;  // MUST be > 0
    uint256 outputAmount;  // MUST be > 0
    uint256 maxSlippage;  // Must be <= 10000
    LiqRequest liqRequest;
    bytes permit2data;
    bool hasDstSwap;
    bool retain4626;
    address receiverAddress;  // MUST be != address(0)
    address receiverAddressSP;
    bytes extraFormData;
}
```

### LiqRequest
```solidity
struct LiqRequest {
    bytes txData;
    address token;
    address interimToken;
    uint8 bridgeId;
    uint64 liqDstChainId;
    uint256 nativeAmount;
}
```

## Validation Requirements (from BaseRouterImplementation.sol)

1. **Superform must exist in factory** (line 859):
   ```solidity
   if (dstChainId_ == CHAIN_ID && !factory_.isSuperform(superformId_)) {
       return false;
   }
   ```

2. **Amount and outputAmount must be non-zero** (line 873):
   ```solidity
   if (amount_ == 0 || outputAmount_ == 0) return false;
   ```

3. **Receiver address must be non-zero** (line 880):
   ```solidity
   if (!multi_ && receiverAddress_ == address(0)) {
       return false;
   }
   ```

4. **For withdrawals: User must have SuperPositions to burn** (line 399):
   ```solidity
   ISuperPositions(_getAddress(keccak256("SUPER_POSITIONS"))).burnSingle(
       msg.sender, req_.superformData.superformId, req_.superformData.amount
   );
   ```

## Key Issue

The bytecode we analyzed shows a struct format `(bytes,address,address,uint8,uint64,uint256)` which doesn't match the source code struct `SingleVaultSFData`. This suggests:

1. The deployed contract might be a different version
2. There might be encoding/decoding happening
3. The bytecode might be from a different contract

## Current Status

- ✅ Struct encoding updated to match source code
- ✅ amount and outputAmount set to non-zero values
- ✅ receiverAddress set to non-zero
- ❌ Transaction still reverting - likely because:
  - Superform doesn't exist in factory
  - User doesn't have SuperPositions to burn (for withdrawals)
  - Other validation checks failing

## Next Steps

1. Find a valid superformId that exists in the factory
2. Or deposit first to get SuperPositions, then withdraw
3. Or check if the deployed contract version differs from source code






