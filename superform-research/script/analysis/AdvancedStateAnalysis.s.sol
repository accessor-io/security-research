// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "forge-std/Script.sol";
import "forge-std/console.sol";

interface ISuperPositions {
    function balanceOf(address account, uint256 id) external view returns (uint256);
    function totalSupply(uint256 id) external view returns (uint256);
}

/**
 * @title AdvancedStateAnalysis
 * @notice Deep analysis of SuperPositions state at various points
 */
contract AdvancedStateAnalysis is Script {
    address constant SUPER_POSITIONS = 0x01dF6fb6a28a89d6bFa53b2b3F20644AbF417678;
    uint256 constant SUPERFORM_ID = 6277101736751488202320413448177351359564071351542378021769;
    
    function run() external {
        console.log("=== Advanced State Analysis ===");
        
        // Test multiple accounts
        address[] memory testAccounts = new address[](5);
        testAccounts[0] = address(0x1111111111111111111111111111111111111111);
        testAccounts[1] = 0xF7DE3c70F2db39a188A81052d2f3C8e3e217822a; // Router
        testAccounts[2] = 0x17A332dC7B40aE701485023b219E9D6f493a2514; // Registry
        testAccounts[3] = 0xC417496D46eD390514cEABE2297ec6d65Df214a4; // Known address
        testAccounts[4] = address(0x1234567890123456789012345678901234567890);
        
        console.log("\n=== Account Balance Analysis ===");
        for (uint256 i = 0; i < testAccounts.length; i++) {
            uint256 balance = ISuperPositions(SUPER_POSITIONS).balanceOf(testAccounts[i], SUPERFORM_ID);
            console.log("Account", i, ":", testAccounts[i]);
            console.log("  Balance:", balance);
        }
        
        // Total supply
        uint256 totalSupply = ISuperPositions(SUPER_POSITIONS).totalSupply(SUPERFORM_ID);
        console.log("\nTotal Supply:", totalSupply);
        
        // Storage slot analysis
        console.log("\n=== Storage Slot Analysis ===");
        for (uint256 i = 0; i < testAccounts.length; i++) {
            bytes32 slot = keccak256(abi.encode(testAccounts[i], SUPERFORM_ID));
            uint256 value = uint256(vm.load(SUPER_POSITIONS, slot));
            console.log("Account", i, "slot value:", value);
        }
        
        // Check if contract implements ERC1155Receiver
        console.log("\n=== Interface Support Check ===");
        bytes4 erc1155Receiver = 0x4e2312e0; // onERC1155Received
        (bool success, bytes memory data) = SUPER_POSITIONS.staticcall(
            abi.encodeWithSignature("supportsInterface(bytes4)", erc1155Receiver)
        );
        if (success && data.length > 0) {
            bool hasSupport = abi.decode(data, (bool));
            console.log("Supports ERC1155Receiver:", hasSupport ? 1 : 0);
        }
    }
}






