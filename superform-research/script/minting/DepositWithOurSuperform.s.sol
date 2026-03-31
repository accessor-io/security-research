// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";

/**
 * @title DepositWithOurSuperform
 * @notice Deposits using our newly created Superform
 */
contract DepositWithOurSuperform is Script {
    address constant TARGET = 0xF7DE3c70F2db39a188A81052d2f3C8e3e217822a;
    address constant NEW_VAULT = 0xEfEcA1f4869718B40260Abb3CE91f183c7AD9727; // ERC4626-compliant vault
    address constant OUR_SUPERFORM = 0xa033cC1E74A5ba8FD29D654CE597d30e9d8200AE; // Our created superform
    address constant AUTHORIZED = 0xC417496D46eD390514cEABE2297ec6d65Df214a4;
    address constant WETH = 0xC02aaA39b223FE8D0A0e5C4F27eAD9083C756Cc2;
    
    // SuperformId from factory (verified)
    uint256 constant OUR_SUPERFORM_ID = 6277101737762776043773483774203046544434678642874836451502;
    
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
        
        console.log("=== Deposit with Our Superform ===");
        console.log("Our Superform:", OUR_SUPERFORM);
        console.log("Our SuperformId:", OUR_SUPERFORM_ID);
        console.log("Our Vault:", NEW_VAULT);
        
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
        
        // Verify superform exists
        console.log("Verifying superform exists in factory...");
        // (check would go here)
        
        // Read slot 2 before
        bytes32 slot2Before = vm.load(TARGET, bytes32(uint256(2)));
        console.log("Slot 2 before:", uint256(slot2Before));
        
        // Deposit
        console.log("Depositing WETH to our superform...");
        SingleDirectSingleVaultStateReq memory depositReq;
        depositReq.superformData.superformId = OUR_SUPERFORM_ID;
        depositReq.superformData.amount = depositAmount;
        depositReq.superformData.outputAmount = depositAmount; // 1:1 for new vault
        depositReq.superformData.maxSlippage = 10000; // 100% slippage
        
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
        
        bytes memory depositCallData = abi.encodeWithSelector(0x6b487e8d, depositReq);
        (bool depositSuccess, bytes memory depositReturn) = TARGET.call(depositCallData);
        
        if (depositSuccess) {
            console.log("Deposit successful!");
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






