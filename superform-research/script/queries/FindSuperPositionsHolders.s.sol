// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "forge-std/Script.sol";
import "forge-std/console.sol";

interface ISuperRegistry {
    function getAddress(bytes32) external view returns (address);
}

interface ISuperPositions {
    function totalSupply(uint256 id) external view returns (uint256);
    function balanceOf(address account, uint256 id) external view returns (uint256);
    function balanceOfBatch(address[] memory accounts, uint256[] memory ids) external view returns (uint256[] memory);
}

/**
 * @title FindSuperPositionsHolders
 * @notice Find who has SuperPositions - this is our way in!
 */
contract FindSuperPositionsHolders is Script {
    address constant SUPER_REGISTRY = 0x17A332dC7B40aE701485023b219E9D6f493a2514;
    uint256 constant SUPERFORM_ID = 6277101736751488202320413448177351359564071351542378021769;
    
    function run() external {
        console.log("=== Finding SuperPositions Holders ===");
        console.log("This is our way into the system!");
        
        bytes32 key = keccak256("SUPER_POSITIONS");
        address superPositions = ISuperRegistry(SUPER_REGISTRY).getAddress(key);
        console.log("SuperPositions contract:", superPositions);
        
        // Check total supply
        uint256 totalSupply = ISuperPositions(superPositions).totalSupply(SUPERFORM_ID);
        console.log("Total supply for superform ID:");
        console.log(totalSupply);
        
        // Check some known addresses
        address[] memory testAddresses = new address[](10);
        testAddresses[0] = 0xF7DE3c70F2db39a188A81052d2f3C8e3e217822a; // Router
        testAddresses[1] = 0x17A332dC7B40aE701485023b219E9D6f493a2514; // Registry
        testAddresses[2] = 0xa195608C2306A26f727d5199D5A382a4508308DA; // Router (old?)
        testAddresses[3] = 0xC417496D46eD390514cEABE2297ec6d65Df214a4; // Known address
        testAddresses[4] = 0xD85ec15A9F814D6173bF1a89273bFB3964aAdaEC; // Factory
        testAddresses[5] = 0xBB51273D6c746910C7C06fe718f30c936170feD0; // Implementation
        testAddresses[6] = 0x01dF6fb6a28a89d6bFa53b2b3F20644AbF417678; // SuperPositions itself
        testAddresses[7] = 0x1111111111111111111111111111111111111111;
        testAddresses[8] = 0x2222222222222222222222222222222222222222;
        testAddresses[9] = 0x3333333333333333333333333333333333333333;
        
        console.log("\n=== Checking Addresses ===");
        for (uint256 i = 0; i < testAddresses.length; i++) {
            uint256 balance = ISuperPositions(superPositions).balanceOf(testAddresses[i], SUPERFORM_ID);
            if (balance > 0) {
                console.log("FOUND HOLDER!");
                console.log("Address:", testAddresses[i]);
                console.log("Balance:", balance);
            }
        }
        
        // Try batch check
        uint256[] memory ids = new uint256[](1);
        ids[0] = SUPERFORM_ID;
        uint256[] memory balances = ISuperPositions(superPositions).balanceOfBatch(testAddresses, ids);
        
        console.log("\n=== Batch Check Results ===");
        for (uint256 i = 0; i < balances.length; i++) {
            if (balances[i] > 0) {
                console.log("Address", i, "has balance:", balances[i]);
            }
        }
        
        console.log("\n=== Next Steps ===");
        console.log("If we find holders:");
        console.log("1. Analyze their transactions");
        console.log("2. See how they got SuperPositions");
        console.log("3. Try to get tokens from them");
        console.log("4. Or use their pattern to get in");
    }
}






