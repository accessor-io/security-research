// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "forge-std/Script.sol";
import "forge-std/console.sol";

interface ISuperRegistry {
    function getAddress(bytes32) external view returns (address);
    function getStateRegistryId(address) external view returns (uint8);
}

interface ISuperPositions {
    function mintSingle(
        address srcSender_,
        address dstSender_,
        uint256 superformId_,
        uint256 amount_
    ) external;
}

/**
 * @title InspectSuperPositions
 * @notice Inspect SuperPositions contract and access control
 */
contract InspectSuperPositions is Script {
    address constant SUPER_REGISTRY = 0x17A332dC7B40aE701485023b219E9D6f493a2514;
    uint256 constant SUPERFORM_ID = 6277101736751488202320413448177351359564071351542378021769;
    
    function run() external view {
        console.log("=== Inspecting SuperPositions Access Control ===");
        
        // Get SuperPositions contract
        bytes32 key = keccak256("SUPER_POSITIONS");
        address superPositions = ISuperRegistry(SUPER_REGISTRY).getAddress(key);
        console.log("SuperPositions Contract:", superPositions);
        
        // Get router address
        bytes32 routerKey = keccak256("SUPERFORM_ROUTER");
        address router = ISuperRegistry(SUPER_REGISTRY).getAddress(routerKey);
        console.log("Router Address:", router);
        
        // Check our registry ID
        uint8 ourRegistryId = ISuperRegistry(SUPER_REGISTRY).getStateRegistryId(msg.sender);
        console.log("Our Registry ID:", uint256(ourRegistryId));
        
        // Extract formBeaconId
        uint256 formBeaconId = SUPERFORM_ID >> 224;
        console.log("Form Beacon ID (Implementation ID):", formBeaconId);
        
        // Check if we should have access
        console.log("\n=== Access Control Check ===");
        console.log("Are we the router?", msg.sender == router);
        console.log("Form Beacon ID:", formBeaconId);
        console.log("Our Registry ID:", uint256(ourRegistryId));
        console.log("Match?", formBeaconId == uint256(ourRegistryId));
        
        if (formBeaconId == 0 && ourRegistryId == 0) {
            console.log("\nVULNERABILITY: Form Beacon ID is 0 and our Registry ID is 0");
            console.log("According to the vulnerability, we should have access!");
        } else {
            console.log("\nAccess check:");
            if (msg.sender == router) {
                console.log("We ARE the router - should have access");
            } else if (formBeaconId == uint256(ourRegistryId)) {
                console.log("Registry IDs match - should have access");
            } else {
                console.log("Registry IDs don't match - NO access");
            }
        }
        
        // Check contract code
        uint256 codeSize;
        assembly {
            codeSize := extcodesize(superPositions)
        }
        console.log("\nSuperPositions Code Size:", codeSize);
        
        if (codeSize == 0) {
            console.log("WARNING: Contract has no code!");
        }
    }
}






