// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "forge-std/Script.sol";
import "forge-std/console.sol";

interface ISuperRegistry {
    function getAddress(bytes32) external view returns (address);
}

interface IERC721 {
    function totalSupply() external view returns (uint256);
    function ownerOf(uint256 tokenId) external view returns (address);
    function balanceOf(address owner) external view returns (uint256);
    function tokenOfOwnerByIndex(address owner, uint256 index) external view returns (uint256);
}

contract FindSuperPositions is Script {
    address constant SUPER_REGISTRY = 0x17a332dc7b40ae701485023b219e9d6f493a2514;
    
    function run() external view {
        console.log("=== Finding SuperPositions Contract ===");
        
        // Get SuperPositions contract address
        bytes32 key = keccak256("SUPER_POSITIONS");
        address superPositions = ISuperRegistry(SUPER_REGISTRY).getAddress(key);
        
        console.log("SuperPositions Contract Address:", superPositions);
        console.log("Registry Key (keccak256('SUPER_POSITIONS')):");
        console.logBytes32(key);
        
        // Try to query if it's ERC721
        console.log("\n=== Querying SuperPositions Contract ===");
        
        // Try totalSupply
        try IERC721(superPositions).totalSupply() returns (uint256 supply) {
            console.log("Total Supply:", supply);
            
            // Query first 5 token owners
            console.log("\n=== First 5 Token Owners ===");
            for (uint256 i = 1; i <= supply && i <= 5; i++) {
                try IERC721(superPositions).ownerOf(i) returns (address owner) {
                    uint256 balance = IERC721(superPositions).balanceOf(owner);
                    console.log("Token ID:", i);
                    console.log("  Owner:", owner);
                    console.log("  Owner Balance:", balance);
                } catch {
                    console.log("Token ID:", i, "- Could not get owner");
                }
            }
        } catch {
            console.log("Contract does not have totalSupply() or is not standard ERC721");
        }
        
        // Check if contract has code
        uint256 codeSize;
        assembly {
            codeSize := extcodesize(superPositions)
        }
        console.log("\nContract Code Size:", codeSize);
        
        if (codeSize == 0) {
            console.log("WARNING: Contract has no code!");
        }
    }
}






