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
 * @title StateCheckpointMintTest
 * @notice Test if minting temporarily modifies state even if it reverts
 * 
 * Strategy: Add multiple SLOAD checkpoints to detect temporary state changes
 */
contract StateCheckpointMintTest is Script {
    address constant SUPER_REGISTRY = 0x17A332dC7B40aE701485023b219E9D6f493a2514;
    uint256 constant SUPERFORM_ID = 6277101736751488202320413448177351359564071351542378021769;
    
    function run() external view {
        console.log("=== State Checkpoint Mint Test ===");
        
        // Get SuperPositions contract
        bytes32 key = keccak256("SUPER_POSITIONS");
        address superPositions = ISuperRegistry(SUPER_REGISTRY).getAddress(key);
        address testAccount = msg.sender;
        
        console.log("SuperPositions:", superPositions);
        console.log("Test Account:", testAccount);
        console.log("SuperformId:", SUPERFORM_ID);
        
        // Checkpoint 1: Initial state
        console.log("\n=== Checkpoint 1: Initial State ===");
        uint256 balance1 = ISuperPositions(superPositions).balanceOf(testAccount, SUPERFORM_ID);
        console.log("Balance (SLOAD):", balance1);
        
        // Checkpoint 2: Before mint attempt
        console.log("\n=== Checkpoint 2: Before Mint Attempt ===");
        uint256 balance2 = ISuperPositions(superPositions).balanceOf(testAccount, SUPERFORM_ID);
        console.log("Balance (SLOAD):", balance2);
        
        // Attempt mint (this will revert, but check state during execution)
        console.log("\n=== Checkpoint 3: Attempting Mint ===");
        console.log("Note: This will revert, but we'll check state during revert");
        
        // We can't check state during a revert in a view function
        // But we can create a contract that checks state in the same transaction
        console.log("\nNeed to deploy a contract that:");
        console.log("1. Checks state before mint");
        console.log("2. Attempts mint in try-catch");
        console.log("3. Checks state immediately after (even if mint failed)");
        console.log("4. Checks state in reentrancy context");
    }
}

/**
 * @title StateCheckpointContract
 * @notice Contract that checks state at multiple points during mint attempt
 */
contract StateCheckpointContract {
    address constant SUPER_REGISTRY = 0x17A332dC7B40aE701485023b219E9D6f493a2514;
    uint256 constant SUPERFORM_ID = 6277101736751488202320413448177351359564071351542378021769;
    
    address public superPositions;
    address public owner;
    
    // State checkpoints
    uint256 public checkpoint1_balance;
    uint256 public checkpoint2_balance;
    uint256 public checkpoint3_balance;
    uint256 public checkpoint4_balance;
    uint256 public checkpoint5_balance;
    
    bool public mintAttempted = false;
    bool public mintSucceeded = false;
    string public lastError = "";
    
    constructor() {
        owner = msg.sender;
        bytes32 key = keccak256("SUPER_POSITIONS");
        superPositions = ISuperRegistry(SUPER_REGISTRY).getAddress(key);
    }
    
    /**
     * @notice Test mint with state checkpoints
     */
    function testMintWithCheckpoints(uint256 amount) external {
        require(msg.sender == owner, "Not owner");
        
        // Checkpoint 1: Initial state
        checkpoint1_balance = ISuperPositions(superPositions).balanceOf(owner, SUPERFORM_ID);
        console.log("Checkpoint 1 - Initial balance:", checkpoint1_balance);
        
        // Checkpoint 2: Before mint (verify no change)
        checkpoint2_balance = ISuperPositions(superPositions).balanceOf(owner, SUPERFORM_ID);
        console.log("Checkpoint 2 - Before mint:", checkpoint2_balance);
        require(checkpoint2_balance == checkpoint1_balance, "State changed unexpectedly");
        
        // Checkpoint 3: Attempt mint (check state DURING mint attempt)
        mintAttempted = true;
        console.log("Checkpoint 3 - Attempting mint...");
        
        // Try to mint and check state immediately
        try ISuperPositions(superPositions).mintSingle(
            owner,
            owner,
            SUPERFORM_ID,
            amount
        ) {
            // Mint succeeded - check state immediately
            mintSucceeded = true;
            checkpoint3_balance = ISuperPositions(superPositions).balanceOf(owner, SUPERFORM_ID);
            console.log("Checkpoint 3 - Mint SUCCEEDED! Balance:", checkpoint3_balance);
            
            // Checkpoint 4: After successful mint
            checkpoint4_balance = ISuperPositions(superPositions).balanceOf(owner, SUPERFORM_ID);
            console.log("Checkpoint 4 - After mint:", checkpoint4_balance);
            
        } catch Error(string memory reason) {
            // Mint failed - but check state anyway
            lastError = reason;
            checkpoint3_balance = ISuperPositions(superPositions).balanceOf(owner, SUPERFORM_ID);
            console.log("Checkpoint 3 - Mint FAILED:", reason);
            console.log("Checkpoint 3 - Balance after failed mint:", checkpoint3_balance);
            
            // Checkpoint 4: After failed mint
            checkpoint4_balance = ISuperPositions(superPositions).balanceOf(owner, SUPERFORM_ID);
            console.log("Checkpoint 4 - Balance after failure:", checkpoint4_balance);
            
        } catch (bytes memory lowLevelData) {
            // Mint reverted - check state
            checkpoint3_balance = ISuperPositions(superPositions).balanceOf(owner, SUPERFORM_ID);
            console.log("Checkpoint 3 - Mint REVERTED (low-level)");
            console.log("Checkpoint 3 - Balance after revert:", checkpoint3_balance);
            console.logBytes(lowLevelData);
            
            // Checkpoint 4: After revert
            checkpoint4_balance = ISuperPositions(superPositions).balanceOf(owner, SUPERFORM_ID);
            console.log("Checkpoint 4 - Balance after revert:", checkpoint4_balance);
        }
        
        // Checkpoint 5: Final state
        checkpoint5_balance = ISuperPositions(superPositions).balanceOf(owner, SUPERFORM_ID);
        console.log("Checkpoint 5 - Final balance:", checkpoint5_balance);
        
        // Analysis
        console.log("\n=== State Change Analysis ===");
        if (checkpoint3_balance != checkpoint2_balance) {
            console.log("WARNING: State changed during mint attempt!");
            console.log("Before:", checkpoint2_balance);
            console.log("During/After:", checkpoint3_balance);
            console.log("This suggests temporary state modification!");
        } else {
            console.log("No state change detected during mint attempt");
        }
        
        if (checkpoint4_balance != checkpoint3_balance) {
            console.log("State changed between checkpoints 3 and 4!");
        }
        
        if (checkpoint5_balance != checkpoint4_balance) {
            console.log("State changed between checkpoints 4 and 5!");
        }
    }
    
    /**
     * @notice Test mint in reentrancy context (called by router)
     */
    function testMintInReentrancyContext(uint256 amount) external {
        // This simulates being called by router
        console.log("=== Testing Mint in Reentrancy Context ===");
        console.log("Caller:", msg.sender);
        
        // Checkpoint: Before
        uint256 before = ISuperPositions(superPositions).balanceOf(owner, SUPERFORM_ID);
        console.log("Balance before (in reentrancy context):", before);
        
        // Attempt mint
        try ISuperPositions(superPositions).mintSingle(
            owner,
            owner,
            SUPERFORM_ID,
            amount
        ) {
            uint256 afterBalance = ISuperPositions(superPositions).balanceOf(owner, SUPERFORM_ID);
            console.log("Mint SUCCEEDED in reentrancy context!");
            console.log("Balance after:", afterBalance);
        } catch {
            uint256 afterBalance = ISuperPositions(superPositions).balanceOf(owner, SUPERFORM_ID);
            console.log("Mint FAILED in reentrancy context");
            console.log("Balance after:", afterBalance);
            
            if (afterBalance != before) {
                console.log("WARNING: State changed even though mint failed!");
            }
        }
    }
}

/**
 * @title DeployAndTestStateCheckpoints
 * @notice Deploy checkpoint contract and test
 */
contract DeployAndTestStateCheckpoints is Script {
    function run() external {
        console.log("=== Deploying State Checkpoint Contract ===");
        
        // Deploy checkpoint contract
        StateCheckpointContract checkpoint = new StateCheckpointContract();
        console.log("Checkpoint contract deployed at:", address(checkpoint));
        console.log("SuperPositions address:", checkpoint.superPositions());
        
        // Test mint with checkpoints
        console.log("\n=== Testing Mint with State Checkpoints ===");
        checkpoint.testMintWithCheckpoints(1e18);
        
        // Report results
        console.log("\n=== Results ===");
        console.log("Checkpoint 1 (initial):", checkpoint.checkpoint1_balance());
        console.log("Checkpoint 2 (before mint):", checkpoint.checkpoint2_balance());
        console.log("Checkpoint 3 (during/after mint):", checkpoint.checkpoint3_balance());
        console.log("Checkpoint 4 (after mint):", checkpoint.checkpoint4_balance());
        console.log("Checkpoint 5 (final):", checkpoint.checkpoint5_balance());
        console.log("Mint attempted:", checkpoint.mintAttempted());
        console.log("Mint succeeded:", checkpoint.mintSucceeded());
        console.log("Last error:", checkpoint.lastError());
        
        // Analysis
        if (checkpoint.checkpoint3_balance() != checkpoint.checkpoint2_balance()) {
            console.log("\nCRITICAL: State changed during mint attempt!");
            console.log("This could indicate temporary state modification");
        }
    }
}






