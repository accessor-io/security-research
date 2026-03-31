// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "forge-std/Script.sol";
import "forge-std/console.sol";

/**
 * @title CheckImplementationId0
 * @notice Check if a superform uses implementation ID 0 (vulnerable to unauthorized minting)
 */
contract CheckImplementationId0 is Script {
    // Known superform from our analysis
    uint256 constant KNOWN_SUPERFORM_ID = 6277101736751488202320413448177351359564071351542378021769;
    
    function run() external view {
        console.log("=== Checking Implementation ID 0 Vulnerability ===");
        console.log("\nKnown Superform ID:", KNOWN_SUPERFORM_ID);
        
        // Extract formBeaconId (implementation ID) from superformId
        // formBeaconId is in bits 224-255 (top 32 bits)
        uint256 formBeaconId = KNOWN_SUPERFORM_ID >> 224;
        
        console.log("\nForm Beacon ID (Implementation ID):", formBeaconId);
        console.log("Form Beacon ID (Hex):");
        console.logBytes32(bytes32(formBeaconId << 224));
        
        if (formBeaconId == 0) {
            console.log("\n=== VULNERABILITY FOUND ===");
            console.log("This superform uses implementation ID 0!");
            console.log("Anyone can mint SuperPositions for this superform!");
            console.log("\nYou can use MintSuperPositionsExploit.s.sol to mint directly");
        } else {
            console.log("\n=== NOT VULNERABLE ===");
            console.log("This superform uses implementation ID:", formBeaconId);
            console.log("Only authorized minters can mint for this superform");
        }
        
        // Also show the breakdown
        console.log("\n=== SuperformId Breakdown ===");
        console.log("Full SuperformId:", KNOWN_SUPERFORM_ID);
        console.log("Form Beacon ID (bits 224-255):", formBeaconId);
        
        // Extract other parts
        uint256 formImplementationId = (KNOWN_SUPERFORM_ID >> 192) & 0xFFFFFFFF;
        uint256 chainId = (KNOWN_SUPERFORM_ID >> 128) & 0xFFFFFFFFFFFFFFFF;
        uint256 addressPart = KNOWN_SUPERFORM_ID & type(uint128).max;
        
        console.log("Form Implementation ID (bits 192-223):", formImplementationId);
        console.log("Chain ID (bits 128-191):", chainId);
        console.log("Address Part (bits 0-127):");
        console.logBytes16(bytes16(uint128(addressPart)));
    }
}






