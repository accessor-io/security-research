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
 * @title TestComplexAlgorithmExecution
 * @notice Actually test the algorithm by simulating reentrancy
 */
contract MockRouter {
    ComplexReentrancyAlgorithm public vault;
    
    constructor(address payable _vault) {
        vault = ComplexReentrancyAlgorithm(_vault);
    }
    
    function triggerWithdrawal(uint256 amount) external {
        vault.withdraw(amount);
    }
}

contract ComplexReentrancyAlgorithm {
    address constant SUPER_REGISTRY = 0x17A332dC7B40aE701485023b219E9D6f493a2514;
    address constant ROUTER = 0xF7DE3c70F2db39a188A81052d2f3C8e3e217822a;
    uint256 constant SUPERFORM_ID = 6277101736751488202320413448177351359564071351542378021769;
    
    address public superPositions;
    address public owner;
    MockRouter public mockRouter;
    
    uint256 public callStackDepth = 0;
    uint256 public totalCalls = 0;
    
    mapping(uint256 => mapping(uint256 => uint256)) public stateMatrix;
    
    struct CallNode {
        uint256 callId;
        uint256 parentCallId;
        uint256 depth;
        uint256 stateBefore;
        uint256 stateAfter;
        uint256 stateBetween;
        bool hasQuantumState;
    }
    
    mapping(uint256 => CallNode) public callGraph;
    uint256 public nodeCount = 0;
    
    struct QuantumState {
        uint256 callId;
        uint256 stateValue;
        uint256 storageValue;
        bool exists;
        uint256 timestamp;
    }
    
    mapping(uint256 => QuantumState) public quantumStates;
    uint256 public quantumStateCount = 0;
    
    constructor() {
        owner = msg.sender;
        bytes32 key = keccak256("SUPER_POSITIONS");
        superPositions = ISuperRegistry(SUPER_REGISTRY).getAddress(key);
    }
    
    function setMockRouter(address payable _router) external {
        mockRouter = MockRouter(_router);
    }
    
    function withdraw(uint256 amount) external returns (uint256) {
        uint256 currentCallId = totalCalls++;
        callStackDepth++;
        
        console.log("=== Algorithm: Call");
        console.log(currentCallId);
        console.log("at Depth");
        console.log(callStackDepth);
        
        CallNode memory node;
        node.callId = currentCallId;
        node.depth = callStackDepth;
        node.parentCallId = (callStackDepth > 1) ? currentCallId - 1 : 0;
        
        node.stateBefore = this.observeState(currentCallId, 0);
        console.log("State before:");
        console.log(node.stateBefore);
        
        stateMatrix[currentCallId][0] = node.stateBefore;
        stateMatrix[currentCallId][1] = this.readStorageDirect();
        stateMatrix[currentCallId][2] = this.readSlot2();
        
        console.log("Attempting mint at call");
        console.log(currentCallId);
        uint256 mintStateBefore = this.observeState(currentCallId, 0);
        
        try ISuperPositions(superPositions).mintSingle(
            owner,
            owner,
            SUPERFORM_ID,
            amount
        ) {
            stateMatrix[currentCallId][3] = 1;
            console.log("Mint succeeded at call");
            console.log(currentCallId);
            
        } catch {
            uint256 mintStateDuring = this.observeState(currentCallId, 0);
            uint256 mintStorageDuring = this.readStorageDirect();
            
            console.log("Mint failed, but state observed:");
            console.log("  During:");
            console.log(mintStateDuring);
            console.log("  Storage:");
            console.log(mintStorageDuring);
            
            if (mintStateDuring != mintStateBefore || mintStorageDuring != stateMatrix[currentCallId][1]) {
                console.log("QUANTUM STATE DETECTED at call");
                console.log(currentCallId);
                
                QuantumState memory qs;
                qs.callId = currentCallId;
                qs.stateValue = mintStateDuring;
                qs.storageValue = mintStorageDuring;
                qs.exists = true;
                qs.timestamp = block.timestamp;
                
                quantumStates[quantumStateCount++] = qs;
                node.hasQuantumState = true;
            }
            
            stateMatrix[currentCallId][3] = 0;
        }
        
        node.stateAfter = this.observeState(currentCallId, 0);
        console.log("State after:");
        console.log(node.stateAfter);
        
        if (node.parentCallId > 0) {
            node.stateBetween = this.observeStateBetweenCalls(node.parentCallId, currentCallId);
            console.log("State between calls:");
            console.log(node.stateBetween);
            
            if (node.stateBetween != node.stateBefore && node.stateBetween != node.stateAfter) {
                console.log("QUANTUM STATE BETWEEN CALLS!");
                node.hasQuantumState = true;
            }
        }
        
        callGraph[nodeCount++] = node;
        
        if (callStackDepth < 5 && address(mockRouter) != address(0)) {
            console.log("Reentering from call");
            console.log(currentCallId);
            mockRouter.triggerWithdrawal(amount);
        }
        
        callStackDepth--;
        
        return amount;
    }
    
    function observeState(uint256, uint256 stateType) external view returns (uint256) {
        if (stateType == 0) {
            return ISuperPositions(superPositions).balanceOf(owner, SUPERFORM_ID);
        } else if (stateType == 1) {
            return this.readStorageDirect();
        } else if (stateType == 2) {
            return this.readSlot2();
        }
        return 0;
    }
    
    function observeStateBetweenCalls(uint256, uint256) external view returns (uint256) {
        return ISuperPositions(superPositions).balanceOf(owner, SUPERFORM_ID);
    }
    
    function readStorageDirect() external view returns (uint256) {
        bytes32 slot = keccak256(abi.encode(owner, SUPERFORM_ID));
        uint256 value;
        assembly {
            value := sload(slot)
        }
        return value;
    }
    
    function readSlot2() external view returns (uint256) {
        uint256 value;
        assembly {
            value := sload(2)
        }
        return value;
    }
    
    function analyzeStateTransitions() external view {
        console.log("=== State Transition Analysis ===");
        console.log("Total calls:");
        console.log(totalCalls);
        console.log("Quantum states detected:");
        console.log(quantumStateCount);
        
        for (uint256 i = 0; i < nodeCount; i++) {
            CallNode memory node = callGraph[i];
            console.log("\nCall");
            console.log(node.callId);
            console.log("  Depth:");
            console.log(node.depth);
            console.log("  Parent:");
            console.log(node.parentCallId);
            console.log("  State before:");
            console.log(node.stateBefore);
            console.log("  State between:");
            console.log(node.stateBetween);
            console.log("  State after:");
            console.log(node.stateAfter);
            console.log("  Has quantum state:");
            console.log(node.hasQuantumState ? 1 : 0);
        }
    }
    
    receive() external payable {}
}

contract TestComplexAlgorithmExecution is Script {
    function run() external {
        console.log("=== Testing Complex Algorithm Execution ===");
        
        vm.startBroadcast();
        
        ComplexReentrancyAlgorithm algo = new ComplexReentrancyAlgorithm();
        console.log("Algorithm deployed:");
        console.log(address(algo));
        
        MockRouter mockRouter = new MockRouter(payable(address(algo)));
        console.log("Mock router deployed:");
        console.log(address(mockRouter));
        
        algo.setMockRouter(payable(address(mockRouter)));
        
        console.log("\n=== Triggering Reentrancy Test ===");
        console.log("This will simulate nested reentrancy calls");
        console.log("and track state at each level");
        
        mockRouter.triggerWithdrawal(1 ether);
        
        console.log("\n=== Analysis ===");
        algo.analyzeStateTransitions();
        
        console.log("\n=== Results ===");
        console.log("Total calls:");
        console.log(algo.totalCalls());
        console.log("Quantum states found:");
        console.log(algo.quantumStateCount());
        console.log("Max depth:");
        console.log(algo.callStackDepth());
        
        vm.stopBroadcast();
    }
}






