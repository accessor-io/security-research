// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title ISuperform
 * @notice Interface for SuperForm contracts
 * @dev SuperForm wraps underlying vault implementations
 */
interface ISuperform {
    /**
     * @notice Get the state registry ID for this superform
     * @return The registry ID
     */
    function getStateRegistryId() external view returns (uint8);

    /**
     * @notice Preview deposit amount for given assets
     * @param assets The amount of assets to deposit
     * @return The expected shares
     */
    function previewDepositTo(uint256 assets) external view returns (uint256);

    /**
     * @notice Direct deposit into the vault
     * @param singleVaultData The deposit data
     */
    function directDepositIntoVault(bytes calldata singleVaultData) external payable;

    /**
     * @notice Get the underlying vault address
     * @return The vault address
     */
    function vault() external view returns (address);

    /**
     * @notice Get the vault asset
     * @return The asset address
     */
    function asset() external view returns (address);

    /**
     * @notice Check if the form is paused
     * @return True if paused
     */
    function paused() external view returns (bool);
}

/**
 * @title IBaseForm
 * @notice Base interface for form implementations
 */
interface IBaseForm {
    /**
     * @notice Get the state registry ID
     * @return The registry ID
     */
    function getStateRegistryId() external view returns (uint8);

    /**
     * @notice Preview deposit amount
     * @param assets The amount of assets
     * @return The expected shares
     */
    function previewDepositTo(uint256 assets) external view returns (uint256);
}
