// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "../../working_exploit/src/MaliciousToken.sol";
import "../../working_exploit/src/SharedAccounting.sol";
import "../../working_exploit/src/ERC4626CompliantVault.sol";

/**
 * @title CreateMaliciousERC4626Vault
 * @notice Deploy a malicious ERC4626-compliant vault with reentrancy capabilities
 * @dev Creates token, accounting, and vault contracts for malicious SuperForm exploitation
 */
contract CreateMaliciousERC4626Vault {
    function run() external {
        // Deploy MaliciousToken
        MaliciousToken token = new MaliciousToken();
        console.log("MaliciousToken deployed:", address(token));

        // Deploy SharedAccounting
        SharedAccounting accounting = new SharedAccounting();
        console.log("SharedAccounting deployed:", address(accounting));

        // Deploy ERC4626CompliantVault
        ERC4626CompliantVault vault = new ERC4626CompliantVault(
            address(token),
            accounting,
            "Malicious Vault",
            "MALV"
        );
        console.log("ERC4626CompliantVault deployed:", address(vault));

        // Authorize vault in accounting
        accounting.authorizeVault(address(vault));
        console.log("Vault authorized in accounting");

        // Fund vault with tokens for operations
        token.mint(address(vault), 1000000 ether);
        console.log("Vault funded with 1M tokens");

        // Output deployment addresses for use in other scripts
        console.log("=== DEPLOYMENT ADDRESSES ===");
        console.log("TOKEN_ADDRESS=", address(token));
        console.log("ACCOUNTING_ADDRESS=", address(accounting));
        console.log("VAULT_ADDRESS=", address(vault));
    }
}