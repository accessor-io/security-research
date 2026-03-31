// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "forge-std/Script.sol";
import "forge-std/console.sol";

interface ISuperformFactory {
    function getSuperform(uint256 superformId) external view returns (address, uint32, uint64);
}

interface IBaseForm {
    function getStateRegistryId() external view returns (uint8);
}

/**
 * @title CheckKnownSuperformRegistryId
 * @notice Check our known superform's formRegistryId
 * 
 * This is what matters for the permission check!
 */
contract CheckKnownSuperformRegistryId is Script {
    address constant FACTORY = 0xD85ec15A9F814D6173bF1a89273bFB3964aAdaEC;
    uint256 constant KNOWN_SUPERFORM_ID = 6277101736751488202320413448177351359564071351542378021769;
    
    function run() external {
        console.log("=== Checking Known Superform ===");
        console.log("SuperformId:", KNOWN_SUPERFORM_ID);
        
        ISuperformFactory factory = ISuperformFactory(FACTORY);
        
        // Get superform details
        (address superform, uint32 formImplId, uint64 chainId) = factory.getSuperform(KNOWN_SUPERFORM_ID);
        
        console.log("Superform Address:", superform);
        console.log("Form Implementation ID:", formImplId);
        console.log("Chain ID:", chainId);
        
        // Extract formBeaconId from superformId
        uint256 formBeaconId = KNOWN_SUPERFORM_ID >> 224;
        console.log("Form Beacon ID (from superformId >> 224):", formBeaconId);
        
        // Check formRegistryId (THIS IS WHAT MATTERS!)
        console.log("\n=== Checking formRegistryId ===");
        console.log("This is what the permission check uses!");
        
        try IBaseForm(superform).getStateRegistryId() returns (uint8 formRegistryId) {
            console.log("Form Registry ID (from superform.getStateRegistryId()):");
            console.log(formRegistryId);
            
            if (formRegistryId == 0) {
                console.log("\n*** VULNERABLE! ***");
                console.log("formRegistryId = 0");
                console.log("Our registryId = 0 (not registered)");
                console.log("0 != 0 is FALSE - permission check should PASS!");
                console.log("This superform should allow minting!");
            } else {
                console.log("\n*** NOT VULNERABLE ***");
                console.log("formRegistryId =", formRegistryId);
                console.log("Our registryId = 0 (not registered)");
                console.log("0 !=", formRegistryId, "is TRUE - permission check will FAIL");
                console.log("We would need to get registered with registryId =", formRegistryId);
            }
        } catch (bytes memory reason) {
            console.log("Failed to get formRegistryId");
            console.logBytes(reason);
        }
        
        console.log("\n=== Summary ===");
        console.log("Form Beacon ID (implementation ID):", formBeaconId);
        console.log("This is in the superformId, but NOT what the check uses");
        console.log("Form Registry ID is what matters for the permission check!");
    }
}






