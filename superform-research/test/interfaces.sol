// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

// Minimal interfaces for stress testing
interface ISuperRegistry {
    function getAddress(bytes32 key) external view returns (address);
}

interface ISuperPositions {
    function balanceOf(address account, uint256 id) external view returns (uint256);
    function totalSupply(uint256 id) external view returns (uint256);
}

interface ISuperform {
    function asset() external view returns (address);
    function deposit(bytes calldata data, address receiver) external returns (uint256);
    function previewDeposit(uint256 assets) external view returns (uint256);
    function mint(address to, uint256 amount, address receiver) external;
}

interface IERC20 {
    function balanceOf(address account) external view returns (uint256);
    function approve(address spender, uint256 amount) external returns (bool);
    function transfer(address to, uint256 amount) external returns (bool);
}

interface IERC4626 {
    function asset() external view returns (address);
    function deposit(uint256 assets, address receiver) external returns (uint256);
    function previewDeposit(uint256 assets) external view returns (uint256);
}
