// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "forge-std/Script.sol";
import "forge-std/console.sol";

interface ISuperRegistry {
    function getAddress(bytes32) external view returns (address);
}

interface ISuperPositions {
    function mintSingle(
        address srcSender_,
        address dstSender_,
        uint256 superformId_,
        uint256 amount_
    ) external;
    
    function balanceOf(address account, uint256 id) external view returns (uint256);
}

/**
 * @title DeepMintAnalysis
 * @notice Deep analysis of mint execution to see where it fails and if state is modified
 */
contract DeepMintAnalysis is Script {
    address constant SUPER_REGISTRY = 0x17A332dC7B40aE701485023b219E9D6f493a2514;
    uint256 constant SUPERFORM_ID = 6277101736751488202320413448177351359564071351542378021769;
    
    function run() external {
        console.log("=== Deep Mint Analysis ===");
        console.log("Checking if permission check (0==0) allows state modification");
        
        bytes32 key = keccak256("SUPER_POSITIONS");
        address superPositions = ISuperRegistry(SUPER_REGISTRY).getAddress(key);
        console.log("SuperPositions:", superPositions);
        
        // Verify ID 0
        uint256 formBeaconId = SUPERFORM_ID >> 224;
        console.log("Form Beacon ID (Implementation ID):");
        console.log(formBeaconId);
        
        if (formBeaconId == 0) {
            console.log("ID 0 confirmed - permission check should pass (0 == 0)");
        }
        
        address testAccount = address(0x1111111111111111111111111111111111111111);
        
        // Read state before
        uint256 balanceBefore = ISuperPositions(superPositions).balanceOf(testAccount, SUPERFORM_ID);
        console.log("Balance before mint:");
        console.log(balanceBefore);
        
        // Try mint with different approaches
        console.log("\n=== Attempt 1: Direct Mint ===");
        try ISuperPositions(superPositions).mintSingle(
            testAccount,
            testAccount,
            SUPERFORM_ID,
            1 ether
        ) {
            console.log("Mint succeeded!");
            uint256 balanceAfter = ISuperPositions(superPositions).balanceOf(testAccount, SUPERFORM_ID);
            console.log("Balance after:");
            console.log(balanceAfter);
        } catch (bytes memory reason) {
            console.log("Mint failed");
            console.log("Revert reason length:", reason.length);
            if (reason.length > 0) {
                console.logBytes(reason);
            }
            
            // Check state during failure
            uint256 balanceDuring = ISuperPositions(superPositions).balanceOf(testAccount, SUPERFORM_ID);
            console.log("Balance during failure:");
            console.log(balanceDuring);
            
            // Check storage directly
            bytes32 slot = keccak256(abi.encode(testAccount, SUPERFORM_ID));
            uint256 storageValue = uint256(vm.load(superPositions, slot));
            console.log("Storage value during failure:");
            console.log(storageValue);
        }
        
        // Try with low-level call to catch state during execution
        console.log("\n=== Attempt 2: Low-Level Call ===");
        bytes memory mintData = abi.encodeWithSelector(
            ISuperPositions.mintSingle.selector,
            testAccount,
            testAccount,
            SUPERFORM_ID,
            1 ether
        );
        
        // Use call with gas limit to see if we can catch state mid-execution
        (bool success, bytes memory returnData) = superPositions.call(mintData);
        
        console.log("Call success:", success ? 1 : 0);
        if (!success) {
            console.log("Revert data length:", returnData.length);
            if (returnData.length > 0) {
                console.logBytes(returnData);
            }
        }
        
        // Check state after call
        uint256 balanceAfterCall = ISuperPositions(superPositions).balanceOf(testAccount, SUPERFORM_ID);
        console.log("Balance after call:");
        console.log(balanceAfterCall);
        
        // Check storage
        bytes32 slot2 = keccak256(abi.encode(testAccount, SUPERFORM_ID));
        uint256 storageAfter = uint256(vm.load(superPositions, slot2));
        console.log("Storage after call:");
        console.log(storageAfter);
        
        console.log("\n=== Analysis ===");
        console.log("If permission check (0==0) passes:");
        console.log("- Mint should proceed past onlyMinter modifier");
        console.log("- State might be modified before other checks");
        console.log("- If it fails later, temporary state might exist");
        
        if (balanceAfterCall > balanceBefore || storageAfter > 0) {
            console.log("\nSTATE WAS MODIFIED!");
            console.log("Even though mint failed, state was changed");
            console.log("This is the temporary state we're looking for!");
        } else {
            console.log("\nNo state modification detected");
            console.log("Mint likely failing before state modification");
        }
    }
}






