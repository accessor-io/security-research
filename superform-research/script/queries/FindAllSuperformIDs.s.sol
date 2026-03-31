// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "forge-std/Script.sol";
import "forge-std/console.sol";

interface ISuperformFactory {
    function getAllSuperforms() external view returns (uint256[] memory);
    function isSuperform(uint256 superformId) external view returns (bool);
    function getSuperform(uint256 superformId) external view returns (address, uint256, uint64);
}

interface ISuperRegistry {
    function getAddress(bytes32) external view returns (address);
}

interface ISuperPositions {
    function totalSupply(uint256 id) external view returns (uint256);
    function balanceOf(address account, uint256 id) external view returns (uint256);
}

/**
 * @title FindAllSuperformIDs
 * @notice Find all superform IDs and check their implementation IDs
 * 
 * Strategy:
 * 1. Get all superforms from factory
 * 2. Check implementation ID for each
 * 3. Find ones with ID 0 (vulnerable)
 * 4. Find ones with non-zero ID (might work if we're registered)
 * 5. Check which ones have holders
 */
contract FindAllSuperformIDs is Script {
    address constant SUPER_REGISTRY = 0x17A332dC7B40aE701485023b219E9D6f493a2514;
    address constant FACTORY = 0xD85ec15A9F814D6173bF1a89273bFB3964aAdaEC;
    
    function run() external {
        console.log("=== Finding All Superform IDs ===");
        console.log("Looking for superforms with different implementation IDs");
        
        ISuperformFactory factory = ISuperformFactory(FACTORY);
        
        // Get all superforms
        console.log("Querying factory for all superforms...");
        uint256[] memory allSuperforms = factory.getAllSuperforms();
        console.log("Total superforms found:");
        console.log(allSuperforms.length);
        
        // Analyze each superform
        console.log("\n=== Analyzing Superforms ===");
        
        uint256 id0Count = 0;
        uint256 nonZeroCount = 0;
        uint256 withHolders = 0;
        
        for (uint256 i = 0; i < allSuperforms.length; i++) {
            uint256 superformId = allSuperforms[i];
            
            // Extract implementation ID (formBeaconId)
            uint256 formBeaconId = superformId >> 224;
            
            // Get superform details
            (address superform, uint256 formImplId, uint64 chainId) = factory.getSuperform(superformId);
            
            console.log("\nSuperform", i, ":");
            console.log("  ID:", superformId);
            console.log("  Form Beacon ID (Implementation ID):", formBeaconId);
            console.log("  Form Implementation ID:", formImplId);
            console.log("  Chain ID:", chainId);
            console.log("  Superform Address:", superform);
            
            // Check if ID 0
            if (formBeaconId == 0) {
                id0Count++;
                console.log("  *** ID 0 - VULNERABLE TO PERMISSION BYPASS ***");
                
                // Check if it has holders
                bytes32 key = keccak256("SUPER_POSITIONS");
                address superPositions = ISuperRegistry(SUPER_REGISTRY).getAddress(key);
                uint256 supply = ISuperPositions(superPositions).totalSupply(superformId);
                if (supply > 0) {
                    withHolders++;
                    console.log("  *** HAS HOLDERS - SUPPLY:", supply, "***");
                }
            } else {
                nonZeroCount++;
                console.log("  Non-zero ID:", formBeaconId);
                
                // Check if it has holders
                bytes32 key = keccak256("SUPER_POSITIONS");
                address superPositions = ISuperRegistry(SUPER_REGISTRY).getAddress(key);
                uint256 supply = ISuperPositions(superPositions).totalSupply(superformId);
                if (supply > 0) {
                    withHolders++;
                    console.log("  *** HAS HOLDERS - SUPPLY:", supply, "***");
                }
            }
        }
        
        console.log("\n=== Summary ===");
        console.log("Total superforms:", allSuperforms.length);
        console.log("ID 0 superforms:", id0Count);
        console.log("Non-zero ID superforms:", nonZeroCount);
        console.log("Superforms with holders:", withHolders);
        
        console.log("\n=== Strategy ===");
        if (id0Count > 0) {
            console.log("Found ID 0 superforms - these should allow minting");
            console.log("But mint is currently blocked - need to investigate why");
        }
        if (withHolders > 0) {
            console.log("Found superforms with holders - these have existing SuperPositions");
            console.log("We can analyze these holders or try to get tokens");
        }
        if (nonZeroCount > 0) {
            console.log("Found non-zero ID superforms");
            console.log("If we can get registered, we might be able to mint for these");
        }
    }
}






