// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";

/**
 * @title DepositWETHWithoutPreview
 * @notice Deposits WETH without calling previewDepositTo (use amount as outputAmount)
 */
contract DepositWETHWithoutPreview is Script {
    address constant TARGET = 0xF7DE3c70F2db39a188A81052d2f3C8e3e217822a;
    address constant MALICIOUS_VAULT = 0x3491966dfa58C710ceB4E1ED1e89d28337F545c7;
    address constant AUTHORIZED = 0xC417496D46eD390514cEABE2297ec6d65Df214a4;
    address constant WETH = 0xC02aaA39b223FE8D0A0e5C4F27eAD9083C756Cc2;
    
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
        
        console.log("=== Deposit WETH (skip previewDepositTo) ===");
        
        uint256 depositAmount = 1 ether; // 1 WETH
        
        // Check WETH balance
        (bool balanceSuccess, bytes memory balanceData) = WETH.call(
            abi.encodeWithSignature("balanceOf(address)", AUTHORIZED)
        );
        uint256 wethBalance = 0;
        if (balanceSuccess && balanceData.length >= 32) {
            wethBalance = abi.decode(balanceData, (uint256));
            console.log("WETH balance:", wethBalance);
        }
        
        // Approve WETH
        console.log("Approving WETH for router...");
        (bool approveSuccess, ) = WETH.call(
            abi.encodeWithSignature("approve(address,uint256)", TARGET, depositAmount * 2)
        );
        require(approveSuccess, "WETH approval failed");
        console.log("WETH approved!");
        
        // Deposit - use amount as outputAmount (will be validated by contract)
        // The contract will check slippage, so we use a reasonable value
        console.log("Depositing WETH...");
        SingleDirectSingleVaultStateReq memory depositReq;
        depositReq.superformData.superformId = VALID_SUPERFORM_ID;
        depositReq.superformData.amount = depositAmount;
        depositReq.superformData.outputAmount = depositAmount; // Use same as amount (1:1 for new vaults)
        depositReq.superformData.maxSlippage = 10000; // 100% slippage to allow any amount
        
        depositReq.superformData.liqRequest = LiqRequest({
            txData: new bytes(0),
            token: WETH,
            interimToken: address(0),
            bridgeId: 0,
            liqDstChainId: 0,
            nativeAmount: 0
        });
        
        depositReq.superformData.permit2data = new bytes(0);
        depositReq.superformData.hasDstSwap = false;
        depositReq.superformData.retain4626 = false;
        depositReq.superformData.receiverAddress = AUTHORIZED;
        depositReq.superformData.receiverAddressSP = AUTHORIZED;
        depositReq.superformData.extraFormData = new bytes(0);
        
        console.log("Amount:", depositAmount);
        console.log("OutputAmount:", depositAmount);
        console.log("MaxSlippage: 100% (to allow any shares)");
        
        bytes memory depositCallData = abi.encodeWithSelector(0x6b487e8d, depositReq);
        (bool depositSuccess, bytes memory depositReturn) = TARGET.call(depositCallData);
        
        if (depositSuccess) {
            console.log("Deposit successful!");
        } else {
            console.log("Deposit failed:");
            console.logBytes(depositReturn);
        }
        
        vm.stopBroadcast();
    }
}






