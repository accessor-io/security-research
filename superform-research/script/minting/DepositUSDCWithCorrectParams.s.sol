// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";

/**
 * @title DepositUSDCWithCorrectParams
 * @notice Deposits USDC (router expects USDC, handles conversion to WETH)
 */
contract DepositUSDCWithCorrectParams is Script {
    address constant TARGET = 0xF7DE3c70F2db39a188A81052d2f3C8e3e217822a;
    address constant MALICIOUS_VAULT = 0x3491966dfa58C710ceB4E1ED1e89d28337F545c7;
    address constant AUTHORIZED = 0xC417496D46eD390514cEABE2297ec6d65Df214a4;
    address constant USDC = 0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48;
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
        
        console.log("=== Deposit USDC (Router handles conversion) ===");
        
        uint256 depositAmount = 1000 * 1e6; // 1000 USDC
        
        // Check USDC balance
        (bool balanceSuccess, bytes memory balanceData) = USDC.call(
            abi.encodeWithSignature("balanceOf(address)", AUTHORIZED)
        );
        uint256 usdcBalance = 0;
        if (balanceSuccess && balanceData.length >= 32) {
            usdcBalance = abi.decode(balanceData, (uint256));
            console.log("USDC balance:", usdcBalance);
        }
        
        // Approve USDC for router
        console.log("Approving USDC for router...");
        (bool approveSuccess, ) = USDC.call(
            abi.encodeWithSignature("approve(address,uint256)", TARGET, depositAmount * 2)
        );
        require(approveSuccess, "USDC approval failed");
        console.log("USDC approved!");
        
        // Read slot 2 before
        bytes32 slot2Before = vm.load(TARGET, bytes32(uint256(2)));
        console.log("Slot 2 before:", uint256(slot2Before));
        
        // Deposit with USDC - router should handle conversion
        console.log("Depositing USDC...");
        SingleDirectSingleVaultStateReq memory depositReq;
        depositReq.superformData.superformId = VALID_SUPERFORM_ID;
        depositReq.superformData.amount = depositAmount;
        depositReq.superformData.outputAmount = depositAmount; // Expected shares (will be adjusted)
        depositReq.superformData.maxSlippage = 100; // 1% slippage
        
        // Use USDC as input token - router will handle swap/conversion to WETH
        depositReq.superformData.liqRequest = LiqRequest({
            txData: new bytes(0), // No swap needed for direct deposit? Or router handles it?
            token: USDC, // Input token
            interimToken: address(0),
            bridgeId: 0,
            liqDstChainId: 0,
            nativeAmount: 0
        });
        
        depositReq.superformData.permit2data = new bytes(0);
        depositReq.superformData.hasDstSwap = false; // No destination swap for same-chain
        depositReq.superformData.retain4626 = false;
        depositReq.superformData.receiverAddress = AUTHORIZED;
        depositReq.superformData.receiverAddressSP = AUTHORIZED; // MUST be non-zero for deposits
        depositReq.superformData.extraFormData = new bytes(0);
        
        bytes memory depositCallData = abi.encodeWithSelector(0x6b487e8d, depositReq);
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
        
        // Read slot 2 after
        bytes32 slot2After = vm.load(TARGET, bytes32(uint256(2)));
        console.log("Slot 2 after:", uint256(slot2After));
        
        vm.stopBroadcast();
    }
}






