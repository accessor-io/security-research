// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title ISuperRegistry
 * @notice Interface for SuperForm Registry contract
 * @dev Central registry for SuperForm protocol contracts and configuration
 */
interface ISuperRegistry {
    /**
     * @notice Get address for a given key
     * @param key The keccak256 hash of the contract name
     * @return The address of the contract
     */
    function getAddress(bytes32 key) external view returns (address);

    /**
     * @notice Get state registry ID for a given address
     * @param registry The registry address
     * @return The registry ID
     */
    function getStateRegistryId(address registry) external view returns (uint8);
}