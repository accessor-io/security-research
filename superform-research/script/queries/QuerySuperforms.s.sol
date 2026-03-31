// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";

/**
 * @title QuerySuperforms
 * @notice Queries the SuperformFactory to find existing superforms
 */
contract QuerySuperforms is Script {
    address constant TARGET = 0xF7DE3c70F2db39a188A81052d2f3C8e3e217822a;
    address constant SUPER_REGISTRY = 0x17A332dC7B40aE701485023b219E9D6f493a2514;
    bytes32 constant SUPERFORM_FACTORY_ID = 0xbcc180fb907e9ae431665de4bc74305c00b7b27442aadd477980ecc4bb14c011; // keccak256("SUPERFORM_FACTORY")
    
    function run() external view {
        console.log("Querying SuperformFactory for existing superforms...");
        console.log("SuperRegistry:", SUPER_REGISTRY);
        
        // Step 1: Get SuperformFactory from SuperRegistry
        (bool success1, bytes memory data1) = SUPER_REGISTRY.staticcall(
            abi.encodeWithSignature("getAddress(bytes32)", SUPERFORM_FACTORY_ID)
        );
        
        if (!success1 || data1.length < 32) {
            console.log("ERROR: Failed to get SuperformFactory address!");
            return;
        }
        
        address superformFactoryAddr = abi.decode(data1, (address));
        console.log("SuperformFactory:", superformFactoryAddr);
        
        if (superformFactoryAddr == address(0)) {
            console.log("ERROR: SuperformFactory not found!");
            return;
        }
        
        // Step 2: Query SuperformFactory - get count
        (bool success2, bytes memory data2) = superformFactoryAddr.staticcall(
            abi.encodeWithSignature("getSuperformCount()")
        );
        
        if (!success2 || data2.length < 32) {
            console.log("ERROR: Failed to get superform count!");
            return;
        }
        
        uint256 count = abi.decode(data2, (uint256));
        console.log("Total superforms found:", count);
        
        if (count == 0) {
            console.log("No superforms found. We may need to create one.");
            return;
        }
        
        // Get first 20 superforms
        uint256 maxToShow = count < 20 ? count : 20;
        console.log("Showing first", maxToShow, "superforms:");
        
        for (uint256 i = 0; i < maxToShow; i++) {
            // Get superformId at index i
            (bool success3, bytes memory data3) = superformFactoryAddr.staticcall(
                abi.encodeWithSignature("superforms(uint256)", i)
            );
            
            if (!success3 || data3.length < 32) {
                console.log("Failed to get superform at index", i);
                continue;
            }
            
            uint256 superformId = abi.decode(data3, (uint256));
            
            // Decode superformId manually: address(160) | formId(32) | chainId(64)
            address superform = address(uint160(superformId));
            uint32 formId = uint32(superformId >> 160);
            uint64 chainId = uint64(superformId >> 192);
            
            // Check if valid
            (bool success4, bytes memory data4) = superformFactoryAddr.staticcall(
                abi.encodeWithSignature("isSuperform(uint256)", superformId)
            );
            bool exists = false;
            if (success4 && data4.length >= 32) {
                exists = abi.decode(data4, (bool));
            }
            
            console.log("");
            console.log("=== Superform", i + 1, "===");
            console.log("SuperformId:", superformId);
            console.log("Superform Address:", superform);
            console.log("Form Implementation ID:", formId);
            console.log("Chain ID:", chainId);
            console.log("Is Valid:", exists);
        }
        
        console.log("");
        console.log("Query complete!");
        console.log("Use one of these superformIds for deposit/withdraw operations.");
    }
}






