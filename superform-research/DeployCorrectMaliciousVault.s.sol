// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "forge-std/Script.sol";
import "forge-std/console.sol";
import "exploit_final/script/ReentrancyExploit.s.sol"; // Import to get access to MaliciousVault

contract DeployCorrectMaliciousVault is Script {
    function run() external {
        uint256 privateKey = 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80;
        address attacker = vm.addr(privateKey);

        // Use the malicious token that was already deployed
        address maliciousToken = 0xEdE412ec5A1BCd121b93585dFa8Bd604D5aE0325;

        console.log("=== Deploying Correct MaliciousVault ===");
        console.log("Deployer:", attacker);
        console.log("Token Address:", maliciousToken);

        vm.startBroadcast(privateKey);

        // Deploy the vault with proper ERC4626 implementation
        MaliciousVault vault = new MaliciousVault(maliciousToken);

        console.log("MaliciousVault deployed at:", address(vault));
        console.log("Vault Asset (Token):", address(vault.asset()));

        vm.stopBroadcast();
    }
}