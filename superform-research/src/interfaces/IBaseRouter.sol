// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IBaseRouter {
    function singleDirectSingleVaultDeposit(SingleDirectSingleVaultStateReq memory req) external payable;
    function singleDirectMultiVaultDeposit(SingleDirectMultiVaultStateReq memory req) external payable;
}

struct SingleDirectSingleVaultStateReq {
    SingleVaultSFData superformData;
}

struct SingleDirectMultiVaultStateReq {
    SingleVaultSFData[] superformData;
}

struct SingleVaultSFData {
    uint256 superformId;
    uint256 amount;
    uint256 outputAmount;
    uint256 maxSlippage;
    LiqRequest liqRequest;
    bytes permit2data;
    bool hasDstSwap;
    bool retain4626;
    address receiverAddress;
    address receiverAddressSP;
    bytes extraFormData;
}

struct LiqRequest {
    bytes txData;
    address token;
    address interimToken;
    uint8 bridgeId;
    uint64 liqDstChainId;
    uint256 nativeAmount;
}
