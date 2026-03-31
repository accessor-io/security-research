// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";

/**
 * @title DepositWithValidSuperform
 * @notice Deposits using a validated superformId from the factory
 */
contract DepositWithValidSuperform is Script {
    address constant TARGET = 0xF7DE3c70F2db39a188A81052d2f3C8e3e217822a;
    address constant MALICIOUS_VAULT = 0x3491966dfa58C710ceB4E1ED1e89d28337F545c7; // Updated for new fork
    address constant AUTHORIZED = 0xC417496D46eD390514cEABE2297ec6d65Df214a4;
    address constant USDC = 0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48;
    
    // Valid superform from factory query
    // SuperformId: 6277101736751488202320413448177351359564071351542378021769
    // Superform Address: 0xeF101508bf4DC6CF0f0a0C135f39a41faB4E4389
    // Form Implementation ID: 0, Chain ID: 1
    uint256 constant VALID_SUPERFORM_ID = 6277101736751488202320413448177351359564071351542378021769;
    address constant VALID_SUPERFORM = 0xeF101508bf4DC6CF0f0a0C135f39a41faB4E4389;
    
    struct LiqRequest {
        bytes txData;
        address token;
        address interimToken;
        uint8 bridgeId;
        uint64 liqDstChainId;
        uint256 nativeAmount;
    }
    
    struct SingleVaultSFData {
        uint256 superformId;
        uint256 amount;
        uint256 outputAmount;
        uint256 maxSlippage;
        LiqRequest liqRequest;
        bytes permit2data;
        bool hasDstSwap;
        bool retain4626;
        address receiverAddress;
        address receiverAddressSP;
        bytes extraFormData;
    }
    
    struct SingleDirectSingleVaultStateReq {
        SingleVaultSFData superformData;
    }
    
    function run() external {
        vm.startBroadcast();
        
        console.log("Using validated superform from factory");
        console.log("SuperformId:", VALID_SUPERFORM_ID);
        console.log("Superform Address:", VALID_SUPERFORM);
        
        // Check USDC balance
        (bool balanceSuccess, bytes memory balanceData) = USDC.call(
            abi.encodeWithSignature("balanceOf(address)", AUTHORIZED)
        );
        uint256 usdcBalance = 0;
        if (balanceSuccess && balanceData.length >= 32) {
            usdcBalance = abi.decode(balanceData, (uint256));
            console.log("USDC balance:", usdcBalance);
        }
        
        uint256 depositAmount = 1000 * 1e6; // 1000 USDC
        
        // Approve USDC for router
        console.log("Approving USDC for router...");
        (bool approveSuccess, ) = USDC.call(
            abi.encodeWithSignature("approve(address,uint256)", TARGET, depositAmount * 2)
        );
        if (!approveSuccess) {
            console.log("USDC approval failed");
            vm.stopBroadcast();
            return;
        }
        console.log("USDC approval successful!");
        
        // Also approve USDC for the Superform (might be needed)
        console.log("Approving USDC for Superform...");
        (bool approveSuperformSuccess, ) = USDC.call(
            abi.encodeWithSignature("approve(address,uint256)", VALID_SUPERFORM, depositAmount)
        );
        if (approveSuperformSuccess) {
            console.log("USDC approval for Superform successful!");
        }
        
        // Create deposit request
        SingleDirectSingleVaultStateReq memory depositReq;
        depositReq.superformData.superformId = VALID_SUPERFORM_ID;
        depositReq.superformData.amount = depositAmount;
        depositReq.superformData.outputAmount = depositAmount;  // Will be adjusted by vault
        depositReq.superformData.maxSlippage = 100;  // 1% slippage
        
        depositReq.superformData.liqRequest = LiqRequest({
            txData: new bytes(0),
            token: USDC,
            interimToken: address(0),
            bridgeId: 0,
            liqDstChainId: 0,
            nativeAmount: 0
        });
        
        depositReq.superformData.permit2data = new bytes(0);
        depositReq.superformData.hasDstSwap = false;
        depositReq.superformData.retain4626 = false;
        depositReq.superformData.receiverAddress = AUTHORIZED;
        depositReq.superformData.receiverAddressSP = AUTHORIZED;  // MUST be non-zero for deposits
        depositReq.superformData.extraFormData = new bytes(0);
        
        bytes memory depositCallData = abi.encodeWithSelector(
            0x6b487e8d, // singleDirectSingleVaultDeposit selector
            depositReq
        );
        
        console.log("Executing deposit transaction...");
        (bool depositSuccess, bytes memory depositReturn) = TARGET.call(depositCallData);
        
        if (depositSuccess) {
            console.log("Deposit successful!");
            if (depositReturn.length > 0) {
                console.log("Return data length:", depositReturn.length);
            }
        } else {
            console.log("Deposit failed:");
            console.logBytes(depositReturn);
        }
        
        vm.stopBroadcast();
    }
}






