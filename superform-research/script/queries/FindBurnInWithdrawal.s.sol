// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "forge-std/Script.sol";
import "forge-std/console.sol";

/**
 * @title FindBurnInWithdrawal
 * @notice Analyze withdrawal bytecode to find where SuperPositions are burned
 * 
 * Critical question: Does withdrawal:
 * A) Burn → Call Vault → Update State
 * B) Call Vault → Burn → Update State  
 * C) Burn → Update State → Call Vault
 * 
 * If A or C: We need SuperPositions to start, but can mint during reentrancy
 * If B: We might be able to mint BEFORE burn happens!
 */
contract FindBurnInWithdrawal is Script {
    function run() external view {
        console.log("=== Finding Burn Location in Withdrawal ===");
        console.log("\nFrom source code analysis:");
        console.log("Withdrawal should call:");
        console.log("ISuperPositions(...).burnSingle(msg.sender, superformId, amount)");
        
        console.log("\nFrom bytecode analysis:");
        console.log("Function: singleDirectMultiVaultWithdraw (0x2c1c0ba4)");
        console.log("Entry: 0x1b84");
        console.log("\nExecution order:");
        console.log("1. Permission checks (0x1cbf, 0x210d, 0x2065)");
        console.log("2. Validation");
        console.log("3. ??? BURN SuperPositions ???");
        console.log("4. Helper function call (0x3daf -> 0x41e6)");
        console.log("5. CALL to vault (0x4232) ← REENTRANCY POINT");
        console.log("6. State update (0x226f) ← TOO LATE");
        
        console.log("\n=== Need to Find ===");
        console.log("Where is burnSingle called?");
        console.log("Is it before or after CALL at 0x4232?");
        
        console.log("\n=== Strategy ===");
        console.log("If burn is BEFORE vault call:");
        console.log("- Need initial SuperPositions");
        console.log("- But can mint during reentrancy for next call");
        
        console.log("\nIf burn is AFTER vault call:");
        console.log("- Can mint during vault call!");
        console.log("- Then burn happens, but we have more");
        console.log("- Perfect for reentrancy!");
        
        console.log("\n=== Next Steps ===");
        console.log("1. Search bytecode for burnSingle call");
        console.log("2. Find CALL to SuperPositions contract");
        console.log("3. Determine execution order");
        console.log("4. Design exploit based on order");
    }
}






