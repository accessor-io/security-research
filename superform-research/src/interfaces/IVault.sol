// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title IVault
 * @notice Interface for ERC4626 vault contracts
 * @dev Standard ERC4626 vault interface
 */
interface IVault {
    /**
     * @notice Get the underlying asset
     * @return The asset address
     */
    function asset() external view returns (address);

    /**
     * @notice Get total assets in the vault
     * @return The total assets
     */
    function totalAssets() external view returns (uint256);

    /**
     * @notice Deposit assets and receive shares
     * @param assets The amount of assets to deposit
     * @param receiver The address to receive shares
     * @return shares The amount of shares minted
     */
    function deposit(uint256 assets, address receiver) external returns (uint256 shares);

    /**
     * @notice Preview deposit to see expected shares
     * @param assets The amount of assets to deposit
     * @return The expected shares
     */
    function previewDeposit(uint256 assets) external view returns (uint256);

    /**
     * @notice Get total supply of shares
     * @return The total supply
     */
    function totalSupply() external view returns (uint256);

    /**
     * @notice Get balance of shares for an account
     * @param account The account address
     * @return The balance
     */
    function balanceOf(address account) external view returns (uint256);
}
