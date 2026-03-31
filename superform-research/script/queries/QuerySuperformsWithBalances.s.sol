// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";

/**
 * @title QuerySuperformsWithBalances
 * @notice Queries all superformIds and checks which ones we have SuperPositions for
 */
contract QuerySuperformsWithBalances is Script {
    address constant SUPERFORM_FACTORY = 0xD85ec15A9F814D6173bF1a89273bFB3964aAdaEC;
    address constant SUPER_POSITIONS = 0x01dF6fb6a28a89d6bFa53b2b3F20644AbF417678;
    address constant AUTHORIZED = 0xC417496D46eD390514cEABE2297ec6d65Df214a4;
    
    function run() external view {
        console.log("=== Querying All SuperformIds with Balances ===");
        console.log("SuperformFactory:", SUPERFORM_FACTORY);
        console.log("SuperPositions:", SUPER_POSITIONS);
        console.log("Our Address:", AUTHORIZED);
        console.log("");
        
        // Get total count
        (bool success1, bytes memory data1) = SUPERFORM_FACTORY.staticcall(
            abi.encodeWithSignature("getSuperformCount()")
        );
        
        if (!success1 || data1.length < 32) {
            console.log("ERROR: Failed to get superform count!");
            return;
        }
        
        uint256 count = abi.decode(data1, (uint256));
        console.log("Total superforms:", count);
        console.log("");
        
        uint256 foundWithBalance = 0;
        uint256 maxToCheck = count < 100 ? count : 100; // Check first 100
        
        console.log("Checking first", maxToCheck, "superforms for SuperPositions balance...");
        console.log("");
        
        for (uint256 i = 0; i < maxToCheck; i++) {
            // Get superformId at index i
            (bool success2, bytes memory data2) = SUPERFORM_FACTORY.staticcall(
                abi.encodeWithSignature("superforms(uint256)", i)
            );
            
            if (!success2 || data2.length < 32) {
                continue;
            }
            
            uint256 superformId = abi.decode(data2, (uint256));
            
            // Check our SuperPositions balance for this superformId
            (bool success3, bytes memory data3) = SUPER_POSITIONS.staticcall(
                abi.encodeWithSignature("balanceOf(address,uint256)", AUTHORIZED, superformId)
            );
            
            uint256 balance = 0;
            if (success3 && data3.length >= 32) {
                balance = abi.decode(data3, (uint256));
            }
            
            if (balance > 0) {
                foundWithBalance++;
                
                // Decode superformId
                address superform = address(uint160(superformId));
                uint32 formId = uint32(superformId >> 160);
                uint64 chainId = uint64(superformId >> 192);
                
                console.log("=== Superform with Balance", foundWithBalance, "===");
                console.log("Index:", i);
                console.log("SuperformId:", superformId);
                console.log("Superform Address:", superform);
                console.log("Form ID:", formId);
                console.log("Chain ID:", chainId);
                console.log("Our Balance:", balance);
                console.log("");
            }
        }
        
        console.log("=== Summary ===");
        console.log("Total superforms checked:", maxToCheck);
        console.log("Superforms with balance > 0:", foundWithBalance);
        console.log("");
        console.log("These are the vaults we can withdraw from during reentrancy!");
    }
}






