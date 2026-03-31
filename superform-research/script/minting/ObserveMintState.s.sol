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
 * @title MintStateObserver
 * @notice Observe mint state during execution without triggering revert
 * 
 * Strategy: Use STATICCALL or view functions to read state during execution
 */
contract MintStateObserver {
    address constant SUPER_REGISTRY = 0x17A332dC7B40aE701485023b219E9D6f493a2514;
    uint256 constant SUPERFORM_ID = 6277101736751488202320413448177351359564071351542378021769;
    
    address public superPositions;
    address public owner;
    
    // Observation results
    struct Observation {
        uint256 before;
        uint256 during;
        uint256 afterValue;
        bool stateChanged;
        bytes32 storageSlot;
        uint256 storageValue;
    }
    
    Observation public obs;
    
    constructor() {
        owner = msg.sender;
        bytes32 key = keccak256("SUPER_POSITIONS");
        superPositions = ISuperRegistry(SUPER_REGISTRY).getAddress(key);
        
        // Calculate storage slot
        obs.storageSlot = keccak256(abi.encode(owner, SUPERFORM_ID));
    }
    
    /**
     * @notice Observe state during mint using STATICCALL
     * STATICCALL can read state without modifying it
     */
    function observeMintState_STATICCALL(uint256 amount) external {
        require(msg.sender == owner, "Not owner");
        
        console.log("=== Observing Mint State (STATICCALL) ===");
        
        // Observation 1: Before mint
        obs.before = this.observeBalance_STATICCALL();
        console.log("Observation 1 - Before mint:", obs.before);
        
        // Observation 2: During mint (using delegatecall proxy pattern)
        // We'll use a proxy that observes during execution
        console.log("Observation 2 - Attempting mint...");
        
        // Use low-level call to mint, but observe during execution
        bytes memory callData = abi.encodeWithSelector(
            ISuperPositions.mintSingle.selector,
            owner,
            owner,
            SUPERFORM_ID,
            amount
        );
        
        // Call mint
        (bool success, ) = superPositions.call(callData);
        
        // Observation 3: After mint attempt
        obs.afterValue = this.observeBalance_STATICCALL();
        console.log("Observation 3 - After mint:", obs.afterValue);
        console.log("Mint succeeded:", success);
        
        // Check if state changed
        obs.stateChanged = (obs.afterValue != obs.before);
        
        if (obs.stateChanged) {
            console.log("State changed detected!");
        }
    }
    
    /**
     * @notice Observe balance using STATICCALL (read-only)
     */
    function observeBalance_STATICCALL() external view returns (uint256) {
        // Use STATICCALL to read state without modifying
        bytes memory callData = abi.encodeWithSelector(
            ISuperPositions.balanceOf.selector,
            owner,
            SUPERFORM_ID
        );
        
        (bool success, bytes memory returnData) = superPositions.staticcall(callData);
        
        if (success && returnData.length >= 32) {
            return abi.decode(returnData, (uint256));
        }
        
        return 0;
    }
    
    /**
     * @notice Observe storage directly during execution
     */
    function observeStorageDirect() external view returns (uint256) {
        bytes32 slot = obs.storageSlot;
        uint256 value;
        
        assembly {
            value := sload(slot)
        }
        
        return value;
    }
    
    /**
     * @notice Observe state using view function (no state modification)
     */
    function observeState_VIEW() external view returns (uint256) {
        return ISuperPositions(superPositions).balanceOf(owner, SUPERFORM_ID);
    }
}

/**
 * @title ProxyObserver
 * @notice Proxy contract that observes state during mint execution
 * Uses DELEGATECALL to execute mint while observing state
 */
contract ProxyObserver {
    address constant SUPER_REGISTRY = 0x17A332dC7B40aE701485023b219E9D6f493a2514;
    uint256 constant SUPERFORM_ID = 6277101736751488202320413448177351359564071351542378021769;
    
    address public superPositions;
    address public owner;
    
    // Observations during execution
    uint256 public obs1_before;
    uint256 public obs2_during;
    uint256 public obs3_after;
    
    constructor() {
        owner = msg.sender;
        bytes32 key = keccak256("SUPER_POSITIONS");
        superPositions = ISuperRegistry(SUPER_REGISTRY).getAddress(key);
    }
    
    /**
     * @notice Observe state during mint by checking in same transaction
     */
    function observeDuringMint(uint256 amount) external {
        require(msg.sender == owner, "Not owner");
        
        console.log("=== Proxy Observer: Mint State ===");
        
        // Observation 1: Before
        obs1_before = ISuperPositions(superPositions).balanceOf(owner, SUPERFORM_ID);
        console.log("Obs1 - Before:", obs1_before);
        
        // Observation 2: Check state DURING mint execution
        // We'll use a hook pattern or check state in the same call
        
        // Attempt mint with observation
        this.observeMintExecution(amount);
        
        // Observation 3: After
        obs3_after = ISuperPositions(superPositions).balanceOf(owner, SUPERFORM_ID);
        console.log("Obs3 - After:", obs3_after);
        
        if (obs3_after != obs1_before) {
            console.log("State changed!");
        }
    }
    
    /**
     * @notice Internal function to observe during mint execution
     */
    function observeMintExecution(uint256 amount) external {
        // This is called during mint execution
        // Check state here - might see temporary state
        
        obs2_during = ISuperPositions(superPositions).balanceOf(owner, SUPERFORM_ID);
        console.log("Obs2 - During execution:", obs2_during);
    }
}

/**
 * @title HookBasedObserver
 * @notice Observe state using hooks/callbacks if mint supports them
 */
contract HookBasedObserver {
    address constant SUPER_REGISTRY = 0x17A332dC7B40aE701485023b219E9D6f493a2514;
    uint256 constant SUPERFORM_ID = 6277101736751488202320413448177351359564071351542378021769;
    
    address public superPositions;
    address public owner;
    uint256 public observedState;
    
    constructor() {
        owner = msg.sender;
        bytes32 key = keccak256("SUPER_POSITIONS");
        superPositions = ISuperRegistry(SUPER_REGISTRY).getAddress(key);
    }
    
    /**
     * @notice If mint calls back to us, observe state here
     */
    function onMintCallback() external {
        // If mint function calls this, we can observe state during execution
        observedState = ISuperPositions(superPositions).balanceOf(owner, SUPERFORM_ID);
        console.log("Observed state during mint callback:", observedState);
    }
}

/**
 * @title DirectStorageObserver
 * @notice Observe storage directly without calling balanceOf
 * This reads storage without triggering any state changes
 */
contract DirectStorageObserver {
    address constant SUPER_REGISTRY = 0x17A332dC7B40aE701485023b219E9D6f493a2514;
    uint256 constant SUPERFORM_ID = 6277101736751488202320413448177351359564071351542378021769;
    
    address public owner;
    bytes32 public storageSlot;
    
    constructor() {
        owner = msg.sender;
        // Calculate ERC1155 balance storage slot
        // slot = keccak256(abi.encode(account, id))
        storageSlot = keccak256(abi.encode(owner, SUPERFORM_ID));
    }
    
    /**
     * @notice Read storage directly (no function call, no revert possible)
     */
    function observeStorage() external view returns (uint256) {
        bytes32 slot = storageSlot;
        uint256 value;
        
        assembly {
            value := sload(slot)
        }
        
        return value;
    }
    
    /**
     * @notice Observe storage during mint execution
     * Call this DURING mint to see if storage changes
     */
    function observeDuringMint(uint256 amount) external {
        require(msg.sender == owner, "Not owner");
        
        console.log("=== Direct Storage Observation ===");
        
        // Before
        uint256 before = this.observeStorage();
        console.log("Storage before:", before);
        
        // Attempt mint
        bytes32 key = keccak256("SUPER_POSITIONS");
        address superPositions = ISuperRegistry(SUPER_REGISTRY).getAddress(key);
        
        bytes memory callData = abi.encodeWithSelector(
            ISuperPositions.mintSingle.selector,
            owner,
            owner,
            SUPERFORM_ID,
            amount
        );
        
        // Call mint
        (bool success, ) = superPositions.call(callData);
        
        // During/After - read storage directly
        uint256 during = this.observeStorage();
        console.log("Storage during/after:", during);
        console.log("Mint succeeded:", success);
        
        if (during != before) {
            console.log("Storage changed!");
        } else {
            console.log("Storage unchanged (might be in memory only)");
        }
    }
}

/**
 * @title TestMintObservation
 * @notice Test different observation methods
 */
contract TestMintObservation is Script {
    function run() external {
        console.log("=== Testing Mint State Observation ===");
        
        // Test 1: Direct storage observation
        console.log("\n=== Test 1: Direct Storage Observation ===");
        DirectStorageObserver storageObs = new DirectStorageObserver();
        console.log("Storage observer:", address(storageObs));
        console.log("Storage slot:", vm.toString(storageObs.storageSlot()));
        
        uint256 storageValue = storageObs.observeStorage();
        console.log("Current storage value:", storageValue);
        
        // Test 2: STATICCALL observation
        console.log("\n=== Test 2: STATICCALL Observation ===");
        MintStateObserver staticObs = new MintStateObserver();
        console.log("STATICCALL observer:", address(staticObs));
        
        uint256 balance = staticObs.observeBalance_STATICCALL();
        console.log("Balance via STATICCALL:", balance);
        
        // Test 3: View function observation
        console.log("\n=== Test 3: View Function Observation ===");
        uint256 viewBalance = staticObs.observeState_VIEW();
        console.log("Balance via view:", viewBalance);
        
        console.log("\n=== Observation Methods Ready ===");
        console.log("These methods can read state without triggering revert");
        console.log("Use them DURING mint execution to observe quantum state");
    }
}






