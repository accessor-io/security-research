// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "forge-std/Script.sol";
import "forge-std/console.sol";
import {RobustQuantumStateVault} from "./RobustQuantumStateSystem.s.sol";

interface IRouterInterface {
    function singleDirectMultiVaultWithdraw(bytes memory data) external payable;
}

/**
 * @title ExecuteWithRouter
 * @notice Execute the robust system by calling actual router
 */
contract ExecuteWithRouter is Script {
    address constant ROUTER = 0xF7DE3c70F2db39a188A81052d2f3C8e3e217822a;
    uint256 constant SUPERFORM_ID = 6277101736751488202320413448177351359564071351542378021769;
    
    struct LiqRequest {
        bytes txData;
        address token;
        address interimToken;
        uint8 bridgeId;
        uint64 liqDstChainId;
        uint256 nativeAmount;
    }
    
    struct MultiVaultSFData {
        uint256[] superformIds;
        uint256[] amounts;
        uint256[] outputAmounts;
        uint256[] maxSlippages;
        LiqRequest[] liqRequests;
        bytes permit2data;
        bool[] hasDstSwaps;
        bool[] retain4626s;
        address receiverAddress;
        address receiverAddressSP;
        bytes extraFormData;
    }
    
    struct SingleDirectMultiVaultStateReq {
        MultiVaultSFData superformData;
    }
    
    function run() external {
        console.log("=== Executing Robust System with Router ===");
        
        vm.startBroadcast();
        
        // Deploy vault
        RobustQuantumStateVault vault = new RobustQuantumStateVault();
        console.log("Vault deployed:");
        console.log(address(vault));
        
        // Prepare withdrawal data with our vault
        SingleDirectMultiVaultStateReq memory withdrawReq;
        
        withdrawReq.superformData.superformIds = new uint256[](1);
        withdrawReq.superformData.superformIds[0] = SUPERFORM_ID;
        
        withdrawReq.superformData.amounts = new uint256[](1);
        withdrawReq.superformData.amounts[0] = 1 ether;
        
        withdrawReq.superformData.outputAmounts = new uint256[](1);
        withdrawReq.superformData.outputAmounts[0] = 1 ether;
        
        withdrawReq.superformData.maxSlippages = new uint256[](1);
        withdrawReq.superformData.maxSlippages[0] = 10000;
        
        withdrawReq.superformData.liqRequests = new LiqRequest[](1);
        withdrawReq.superformData.liqRequests[0] = LiqRequest({
            txData: new bytes(0),
            token: address(0),
            interimToken: address(0),
            bridgeId: 0,
            liqDstChainId: 0,
            nativeAmount: 0
        });
        
        withdrawReq.superformData.permit2data = new bytes(0);
        withdrawReq.superformData.hasDstSwaps = new bool[](1);
        withdrawReq.superformData.hasDstSwaps[0] = false;
        withdrawReq.superformData.retain4626s = new bool[](1);
        withdrawReq.superformData.retain4626s[0] = false;
        withdrawReq.superformData.receiverAddress = address(vault);
        withdrawReq.superformData.receiverAddressSP = address(vault);
        withdrawReq.superformData.extraFormData = new bytes(0);
        
        bytes memory withdrawData = abi.encode(withdrawReq);
        
        console.log("\n=== Calling Router ===");
        console.log("This will call our vault's withdraw() function");
        
        try IRouterInterface(ROUTER).singleDirectMultiVaultWithdraw(withdrawData) {
            console.log("Router call succeeded");
        } catch (bytes memory reason) {
            console.log("Router call failed");
            console.logBytes(reason);
        }
        
        console.log("\n=== Results ===");
        console.log("Checkpoints:", vault.getCheckpointCount());
        console.log("Quantum detected:", vault.quantumStateDetected() ? 1 : 0);
        console.log("Callback triggered:", vault.callbackTriggered() ? 1 : 0);
        console.log("Max depth:", vault.maxDepth());
        
        if (vault.quantumStateDetected()) {
            console.log("\nQUANTUM STATE DETECTED!");
            console.log("Balance:", vault.quantumBalance());
            console.log("Storage:", vault.quantumStorage());
            console.log("Context:", vault.quantumContext());
        }
        
        // Analyze state transitions
        vault.analyzeStateTransitions();
        
        vm.stopBroadcast();
    }
}






