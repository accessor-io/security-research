// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "forge-std/Script.sol";
import "forge-std/console.sol";

/**
 * @title TestWithdrawal
 * @notice Test script to trigger withdrawal from malicious vault and see reentrancy
 */
contract TestWithdrawal is Script {
    // Use existing deployed contracts
    address constant MALICIOUS_VAULT = 0x34A1D3fff3958843C43aD80F30b94c510645C316;
    address constant MALICIOUS_TOKEN = 0x713c18Ce54248ff3E814C4084f5b562d1f2a6817;

    function run() external {
        uint256 privateKey = 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80;
        address attacker = vm.addr(privateKey);

        console.log("=== TESTING MALICIOUS VAULT WITHDRAWAL ===");
        console.log("Vault:", MALICIOUS_VAULT);
        console.log("Attacker:", attacker);

        vm.startBroadcast(privateKey);

        // Check initial balances
        uint256 vaultShares = getVaultBalance(attacker);
        uint256 stEthBalance = getStEthBalance(attacker);

        console.log("Initial vault shares:", vaultShares);
        console.log("Initial stETH balance:", stEthBalance);

        if (vaultShares > 0) {
            console.log("Withdrawing from malicious vault...");
            // This should trigger the reentrancy hook
            withdrawFromVault(attacker, vaultShares / 2); // Withdraw half to test
        } else {
            console.log("No vault shares to withdraw");
        }

        vm.stopBroadcast();

        // Check final balances
        uint256 finalVaultShares = getVaultBalance(attacker);
        uint256 finalStEthBalance = getStEthBalance(attacker);

        console.log("Final vault shares:", finalVaultShares);
        console.log("Final stETH balance:", finalStEthBalance);
        console.log("stETH gained:", finalStEthBalance - stEthBalance);
    }

    function getVaultBalance(address user) internal view returns (uint256) {
        // This would need to be implemented based on the vault's balanceOf function
        // For now, return a placeholder
        return 0;
    }

    function getStEthBalance(address user) internal view returns (uint256) {
        return IERC20(0xae7ab96520DE3A18E5e111B5EaAb095312D7fE84).balanceOf(user);
    }

    function withdrawFromVault(address user, uint256 shares) internal {
        // Call the vault's withdraw or redeem function
        // This needs to be implemented based on the actual vault interface
    }
}

// Interfaces
interface IERC20 {
    function balanceOf(address account) external view returns (uint256);
}