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

interface IRouter {
    function singleDirectMultiVaultWithdraw(bytes memory data) external payable;
}

/**
 * @title VaultWithStateCheckpoints
 * @notice Vault that checks state at multiple points during withdrawal call
 * 
 * This tests if state is temporarily modified during the withdrawal process,
 * even if minting ultimately fails or reverts.
 */
contract VaultWithStateCheckpoints {
    address constant SUPER_REGISTRY = 0x17A332dC7B40aE701485023b219E9D6f493a2514;
    uint256 constant SUPERFORM_ID = 6277101736751488202320413448177351359564071351542378021769;
    
    address public owner;
    address public superPositions;
    
    // State checkpoints during withdrawal call
    uint256 public cp1_beforeWithdraw;      // Before withdraw() is called
    uint256 public cp2_afterEntry;          // Immediately after function entry
    uint256 public cp3_beforeMint;          // Before mint attempt
    uint256 public cp4_duringMint;         // During mint (in try block)
    uint256 public cp5_afterMint;          // After mint attempt
    uint256 public cp6_beforeReturn;       // Before returning
    
    bool public mintAttempted = false;
    bool public mintSucceeded = false;
    address public caller;
    
    constructor() {
        owner = msg.sender;
        bytes32 key = keccak256("SUPER_POSITIONS");
        superPositions = ISuperRegistry(SUPER_REGISTRY).getAddress(key);
    }
    
    /**
     * @notice Called by router during withdrawal
     * Checks state at multiple points to detect temporary modifications
     */
    function withdraw(uint256 amount) external returns (uint256) {
        // Checkpoint 1: Before any operations
        cp1_beforeWithdraw = ISuperPositions(superPositions).balanceOf(owner, SUPERFORM_ID);
        caller = msg.sender;
        console.log("=== Vault withdraw() called ===");
        console.log("Caller (should be router):", msg.sender);
        console.log("CP1 - Before any ops:", cp1_beforeWithdraw);
        
        // Checkpoint 2: After entry, before mint
        cp2_afterEntry = ISuperPositions(superPositions).balanceOf(owner, SUPERFORM_ID);
        console.log("CP2 - After entry:", cp2_afterEntry);
        
        if (cp2_afterEntry != cp1_beforeWithdraw) {
            console.log("WARNING: State changed between CP1 and CP2!");
        }
        
        // Checkpoint 3: Before mint attempt
        cp3_beforeMint = ISuperPositions(superPositions).balanceOf(owner, SUPERFORM_ID);
        console.log("CP3 - Before mint:", cp3_beforeMint);
        
        // Attempt mint
        mintAttempted = true;
        console.log("CP3 - Attempting mint...");
        
        try ISuperPositions(superPositions).mintSingle(
            owner,
            owner,
            SUPERFORM_ID,
            amount
        ) {
            // Checkpoint 4: During/after successful mint
            cp4_duringMint = ISuperPositions(superPositions).balanceOf(owner, SUPERFORM_ID);
            mintSucceeded = true;
            console.log("CP4 - Mint SUCCEEDED! Balance:", cp4_duringMint);
            
            if (cp4_duringMint != cp3_beforeMint) {
                console.log("SUCCESS: State changed! Mint worked!");
            }
            
        } catch Error(string memory reason) {
            // Mint failed - check state anyway
            cp4_duringMint = ISuperPositions(superPositions).balanceOf(owner, SUPERFORM_ID);
            console.log("CP4 - Mint FAILED:", reason);
            console.log("CP4 - Balance after failure:", cp4_duringMint);
            
            if (cp4_duringMint != cp3_beforeMint) {
                console.log("WARNING: State changed even though mint failed!");
                console.log("This could indicate temporary state modification");
            }
            
        } catch (bytes memory lowLevelData) {
            // Mint reverted - check state
            cp4_duringMint = ISuperPositions(superPositions).balanceOf(owner, SUPERFORM_ID);
            console.log("CP4 - Mint REVERTED");
            console.log("CP4 - Balance after revert:", cp4_duringMint);
            console.logBytes(lowLevelData);
            
            if (cp4_duringMint != cp3_beforeMint) {
                console.log("WARNING: State changed even though mint reverted!");
                console.log("This could indicate temporary state modification");
            }
        }
        
        // Checkpoint 5: After mint attempt
        cp5_afterMint = ISuperPositions(superPositions).balanceOf(owner, SUPERFORM_ID);
        console.log("CP5 - After mint attempt:", cp5_afterMint);
        
        // Checkpoint 6: Before return
        cp6_beforeReturn = ISuperPositions(superPositions).balanceOf(owner, SUPERFORM_ID);
        console.log("CP6 - Before return:", cp6_beforeReturn);
        
        // Final analysis
        console.log("\n=== State Change Analysis ===");
        if (cp4_duringMint != cp3_beforeMint) {
            console.log("CRITICAL: State changed during mint!");
            console.log("Before:", cp3_beforeMint);
            console.log("During:", cp4_duringMint);
            console.log("Change:", cp4_duringMint - cp3_beforeMint);
        }
        
        if (cp5_afterMint != cp4_duringMint) {
            console.log("State changed between CP4 and CP5!");
        }
        
        if (cp6_beforeReturn != cp5_afterMint) {
            console.log("State changed between CP5 and CP6!");
        }
        
        return amount;
    }
    
    receive() external payable {}
    
    function getStateSummary() external view returns (
        uint256 cp1,
        uint256 cp2,
        uint256 cp3,
        uint256 cp4,
        uint256 cp5,
        uint256 cp6,
        bool attempted,
        bool succeeded,
        address callerAddr
    ) {
        return (
            cp1_beforeWithdraw,
            cp2_afterEntry,
            cp3_beforeMint,
            cp4_duringMint,
            cp5_afterMint,
            cp6_beforeReturn,
            mintAttempted,
            mintSucceeded,
            caller
        );
    }
}

/**
 * @title TestWithdrawalStateCheckpoints
 * @notice Test state checkpoints during actual withdrawal call
 */
contract TestWithdrawalStateCheckpoints is Script {
    address constant ROUTER = 0xF7DE3c70F2db39a188A81052d2f3C8e3e217822a;
    
    function run() external {
        console.log("=== Testing State Checkpoints During Withdrawal ===");
        
        // Deploy vault with state checkpoints
        VaultWithStateCheckpoints vault = new VaultWithStateCheckpoints();
        console.log("Vault deployed at:", address(vault));
        console.log("Vault owner:", vault.owner());
        console.log("SuperPositions:", vault.superPositions());
        
        // Check initial state
        bytes32 key = keccak256("SUPER_POSITIONS");
        address superPositions = ISuperRegistry(0x17A332dC7B40aE701485023b219E9D6f493a2514).getAddress(key);
        uint256 initialBalance = ISuperPositions(superPositions).balanceOf(vault.owner(), 6277101736751488202320413448177351359564071351542378021769);
        console.log("\nInitial balance:", initialBalance);
        
        console.log("\n=== Attempting Withdrawal Call ===");
        console.log("Note: This will call vault.withdraw()");
        console.log("Vault will check state at multiple points");
        console.log("Even if withdrawal reverts, vault state will be recorded");
        
        // Try calling withdrawal (will likely revert, but vault state is recorded)
        bytes memory withdrawalData = "";
        
        try IRouter(ROUTER).singleDirectMultiVaultWithdraw(withdrawalData) {
            console.log("Withdrawal succeeded!");
        } catch {
            console.log("Withdrawal reverted (expected)");
        }
        
        // Check vault state checkpoints
        console.log("\n=== Vault State Checkpoints ===");
        (
            uint256 cp1,
            uint256 cp2,
            uint256 cp3,
            uint256 cp4,
            uint256 cp5,
            uint256 cp6,
            bool attempted,
            bool succeeded,
            address callerAddr
        ) = vault.getStateSummary();
        
        console.log("CP1 (before withdraw):", cp1);
        console.log("CP2 (after entry):", cp2);
        console.log("CP3 (before mint):", cp3);
        console.log("CP4 (during mint):", cp4);
        console.log("CP5 (after mint):", cp5);
        console.log("CP6 (before return):", cp6);
        console.log("Mint attempted:", attempted);
        console.log("Mint succeeded:", succeeded);
        console.log("Caller:", callerAddr);
        
        // Analysis
        console.log("\n=== Analysis ===");
        if (cp4 != cp3) {
            console.log("CRITICAL: State changed during mint attempt!");
            console.log("This suggests temporary state modification");
            console.log("Change:", cp4 > cp3 ? "Increased" : "Decreased", "by", cp4 > cp3 ? cp4 - cp3 : cp3 - cp4);
        } else {
            console.log("No state change detected during mint");
        }
        
        if (attempted && !succeeded && cp4 != cp3) {
            console.log("\nINTERESTING: Mint failed but state changed!");
            console.log("This could indicate:");
            console.log("1. Temporary state modification that was reverted");
            console.log("2. State change in memory but not storage");
            console.log("3. Window of opportunity for exploitation");
        }
    }
}






