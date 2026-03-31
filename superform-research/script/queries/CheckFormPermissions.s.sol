// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "forge-std/Script.sol";
import "forge-std/console.sol";

interface ISuperRegistry {
    function getAddress(bytes32) external view returns (address);
    function getStateRegistryId(address) external view returns (uint8);
}

interface IBaseForm {
    function getStateRegistryId() external view returns (uint8);
}

/**
 * @title CheckFormPermissions
 * @notice Check if Form contract can mint SuperPositions
 * 
 * Key question: When Form calls our vault, can Form mint?
 * If Form's registryId matches formRegistryId, Form can mint!
 */
contract CheckFormPermissions is Script {
    address constant SUPER_REGISTRY = 0x17A332dC7B40aE701485023b219E9D6f493a2514;
    uint256 constant SUPERFORM_ID = 6277101736751488202320413448177351359564071351542378021769;
    
    function run() external {
        console.log("=== Checking Form Permissions ===");
        console.log("SuperformId:", SUPERFORM_ID);
        
        // Get superform address (this is the Form contract)
        address superform = address(uint160(SUPERFORM_ID));
        console.log("Form Address:", superform);
        
        // Check Form's registryId
        uint8 formRegistryId = ISuperRegistry(SUPER_REGISTRY).getStateRegistryId(superform);
        console.log("Form's registryId (from SuperRegistry):", formRegistryId);
        
        // Check Form's getStateRegistryId() method
        try IBaseForm(superform).getStateRegistryId() returns (uint8 formStateRegistryId) {
            console.log("Form's getStateRegistryId() returns:", formStateRegistryId);
            
            if (formRegistryId == formStateRegistryId) {
                console.log("\n*** Form CAN MINT! ***");
                console.log("Form's registryId matches formRegistryId");
                console.log("If Form calls mintSingle, permission check will PASS!");
            } else {
                console.log("\n*** Form CANNOT MINT ***");
                console.log("Form's registryId does not match formRegistryId");
            }
        } catch (bytes memory reason) {
            console.log("Failed to call Form.getStateRegistryId()");
            console.logBytes(reason);
        }
        
        // Check if Form == Router (it shouldn't be)
        bytes32 routerKey = keccak256("SUPERFORM_ROUTER");
        address router = ISuperRegistry(SUPER_REGISTRY).getAddress(routerKey);
        console.log("\nRouter Address:", router);
        console.log("Is Form == Router?", superform == router);
        
        console.log("\n=== Key Insight ===");
        console.log("When Form calls our vault.withdraw():");
        console.log("- msg.sender = Form contract");
        console.log("- Form's registryId =", formRegistryId);
        console.log("- If Form's registryId matches formRegistryId, Form can mint!");
        console.log("- But we're calling mint from our vault, not Form");
        console.log("- So msg.sender = our vault, not Form");
        console.log("\nThe question: Can we make Form call mint for us?");
    }
}






