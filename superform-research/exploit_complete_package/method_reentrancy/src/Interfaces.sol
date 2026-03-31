// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

// Shared interfaces and structs for the exploit

interface ISuperPositions {
    function mintSingle(address receiverAddressSP_, uint256 id_, uint256 amount_) external;
    function balanceOf(address account, uint256 id) external view returns (uint256);
    function burnBatch(address from, uint256[] memory ids, uint256[] memory amounts) external;
    function setApprovalForAll(address operator, bool approved) external;
}

interface ISuperRegistry {
    function getAddress(bytes32) external view returns (address);
}

interface ISuperformFactory {
    function createSuperform(uint32 formImplementationId_, address vault_) external returns (uint256 superformId_, address superform_);
    function getSuperformCount() external view returns (uint256);
    function superforms(uint256 index) external view returns (uint256);
    function getSuperform(uint256 superformId) external view returns (address, uint32, uint64);
}

interface IRouter {
    function singleDirectMultiVaultDeposit(SingleDirectMultiVaultStateReq memory) external payable;
    function singleDirectMultiVaultWithdraw(SingleDirectMultiVaultStateReq memory) external payable;
}

interface IERC20 {
    function transfer(address to, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function approve(address spender, uint256 amount) external returns (bool);
    function balanceOf(address account) external view returns (uint256);
}

interface IBaseForm {
    function previewDepositTo(uint256 amount) external view returns (uint256);
    function previewRedeemFrom(uint256 shares) external view returns (uint256);
    function asset() external view returns (address);
    function getVaultAddress() external view returns (address);
}

interface IERC4626 {
    function previewRedeem(uint256 shares) external view returns (uint256 assets);
    function convertToAssets(uint256 shares) external view returns (uint256 assets);
    function vault() external view returns (address);
    function balanceOf(address account) external view returns (uint256);
    function redeem(uint256 shares, address receiver, address owner) external returns (uint256 assets);
    function totalAssets() external view returns (uint256);
}

interface ILidoWithdrawalQueue {
    function requestWithdrawals(uint256[] memory amounts, address owner) external returns (uint256[] memory requestIds);
    function claimWithdrawals(uint256[] memory requestIds, uint256[] memory hints) external;
    function getClaimableEther(uint256 requestId, uint256 hint) external view returns (uint256);
}

interface ILendingPool {
    function flashLoan(address receiver, address[] calldata assets, uint256[] calldata amounts, uint256[] calldata modes, address onBehalfOf, bytes calldata params, uint16 referralCode) external;
}

interface IWETH {
    function deposit() external payable;
    function withdraw(uint256 amount) external;
    function transfer(address to, uint256 amount) external returns (bool);
    function approve(address spender, uint256 amount) external returns (bool);
    function balanceOf(address account) external view returns (uint256);
}

interface IERC20Minimal {
    function transfer(address to, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function approve(address spender, uint256 amount) external returns (bool);
    function balanceOf(address account) external view returns (uint256);
}

// Structs
struct LiqRequest {
    bytes txData;
    address token;
    address interimToken;
    uint8 bridgeId;
    uint64 liqDstChainId;
    uint256 nativeAmount;
}

struct MultiVaultSFData {
    uint256[] superformIds;
    uint256[] amounts;
    uint256[] outputAmounts;
    uint256[] maxSlippages;
    LiqRequest[] liqRequests;
    bytes permit2data;
    bool[] hasDstSwaps;
    bool[] retain4626s;
    address receiverAddress;
    address receiverAddressSP;
    bytes extraFormData;
}

struct SingleDirectMultiVaultStateReq {
    MultiVaultSFData superformData;
}






