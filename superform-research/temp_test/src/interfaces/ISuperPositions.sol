// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title ISuperPositions
 * @notice Interface for SuperPositions ERC1155 token contract
 */
interface ISuperPositions {
    function mint(address to, uint256 id, uint256 amount, bytes calldata data) external;
    function balanceOf(address account, uint256 id) external view returns (uint256);
    function safeTransferFrom(address from, address to, uint256 id, uint256 amount, bytes calldata data) external;
    function burn(address from, uint256 id, uint256 amount) external;
}