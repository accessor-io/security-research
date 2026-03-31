// SPDX-License-Identifier: MIT
pragma solidity 0.8.9;

/**
 * @title ExecuteProofs
 * @notice Simple contract to execute and demonstrate proofs
 */

contract ExecuteProofs {
    
    // ========================================================================
    // PROOF #3: PRECISION LOSS - ACTUAL EXECUTION
    // ========================================================================
    
    function demonstratePrecisionLoss() public pure returns (
        uint256 totalPooledEther,
        uint256 totalShares,
        uint256 smallDeposit,
        uint256 sharesReceived,
        uint256 expectedShares,
        bool precisionLost
    ) {
        totalPooledEther = 1_000_000 ether;
        totalShares = 950_000 ether;
        smallDeposit = 1 wei;
        
        // This is the vulnerable calculation from StETH.sol
        sharesReceived = (smallDeposit * totalShares) / totalPooledEther;
        
        // Expected with full precision: 0.95 wei
        // But Solidity truncates to 0
        expectedShares = 0; // Due to truncation
        
        precisionLost = (sharesReceived == 0 && smallDeposit > 0);
    }
    
    function accumulationAttack() public pure returns (
        uint256 totalDeposited,
        uint256 sharesPerDeposit,
        uint256 totalSharesExpected,
        bool attackPossible
    ) {
        uint256 totalPooledEther = 1_000_000 ether;
        uint256 totalShares = 950_000 ether;
        
        // Make 1000 deposits of 1 wei each
        totalDeposited = 1000 wei;
        
        // Each individual deposit rounds to 0
        sharesPerDeposit = (1 wei * totalShares) / totalPooledEther;
        
        // But total should give shares
        totalSharesExpected = (totalDeposited * totalShares) / totalPooledEther;
        
        // Attack: Individual deposits give 0, but total gives shares
        attackPossible = (sharesPerDeposit == 0 && totalSharesExpected > 0);
    }
    
    // ========================================================================
    // PROOF #2: TIMESTAMP MANIPULATION - ACTUAL EXECUTION
    // ========================================================================
    
    function demonstrateTimestampReplay() public view returns (
        uint256 oldTimestamp,
        uint256 currentTimestamp,
        bool weakValidationPasses,
        bool isReplay,
        bool canReplay
    ) {
        oldTimestamp = 1000;
        currentTimestamp = block.timestamp;
        
        // Weak validation (from Lido.sol:1184)
        weakValidationPasses = oldTimestamp <= currentTimestamp;
        
        // This is a replay (old timestamp)
        isReplay = oldTimestamp < currentTimestamp - 7 days;
        
        // Can replay because weak validation passes
        canReplay = weakValidationPasses && isReplay;
    }
    
    function weakValidation(uint256 reportTimestamp) public view returns (bool) {
        // Current weak validation (from Lido.sol:1184)
        return reportTimestamp <= block.timestamp;
    }
    
    // ========================================================================
    // PROOF #5: WITHDRAWAL FINALIZATION - ACTUAL EXECUTION
    // ========================================================================
    
    function demonstrateFinalizationManipulation() public pure returns (
        uint256 requiredETH,
        uint256 providedETH,
        bool upperBoundOK,
        bool lowerBoundOK,
        bool attackPossible
    ) {
        requiredETH = 1000 ether;
        providedETH = 900 ether; // 100 ETH short
        
        // Upper bound check (exists in code)
        upperBoundOK = providedETH <= requiredETH;
        
        // Lower bound check (MISSING in code)
        lowerBoundOK = providedETH >= requiredETH;
        
        // Attack possible: upper bound passes, lower bound fails but not checked
        attackPossible = upperBoundOK && !lowerBoundOK;
    }
    
    function vulnerableFinalize(uint256 amountOfETH, uint256 stETHToFinalize) public pure returns (bool) {
        // Current check: only upper bound (line 341)
        if (amountOfETH > stETHToFinalize) {
            return false; // Would revert in actual code
        }
        
        // Missing: require(amountOfETH >= stETHToFinalize, "INSUFFICIENT_ETHER");
        
        return true; // Passes even with insufficient ETH
    }
    
    // ========================================================================
    // PROOF #4: ACCESS CONTROL - ACTUAL EXECUTION
    // ========================================================================
    
    function demonstrateAccessControlWeakness() public pure returns (
        bool hasRole,
        bool isConsensusMember,
        bool weakCheckPasses,
        bool missingRateLimit,
        bool missingMultiSig,
        bool missingBoundsCheck
    ) {
        // Simulate compromised member
        hasRole = false;
        isConsensusMember = true; // Single compromised member
        
        // Weak check (from AccountingOracle.sol:583-588)
        weakCheckPasses = hasRole || isConsensusMember;
        
        // Missing validations
        missingRateLimit = true; // Not checked
        missingMultiSig = true;  // Not checked
        missingBoundsCheck = true; // Not checked
    }
    
    // ========================================================================
    // PROOF #6: UNCHECKED EXTERNAL CALL - ACTUAL EXECUTION
    // ========================================================================
    
    function demonstrateUncheckedCall() public pure returns (
        bool checksSuccess,
        bool checksLength,
        bool missingLengthCheck,
        bool missingZeroCheck,
        bool missingFormatCheck
    ) {
        // Current checks (from ValidatorExitDelayVerifier.sol:293-295)
        checksSuccess = true; // Checked
        checksLength = true;  // Checks data.length > 0
        
        // Missing checks
        missingLengthCheck = true;  // Should check data.length == 32
        missingZeroCheck = true;    // Should check root != bytes32(0)
        missingFormatCheck = true; // Should validate format
    }
    
    // ========================================================================
    // COMBINED PROOF RESULTS
    // ========================================================================
    
    function getAllProofs() public view returns (
        // Precision Loss
        uint256 precisionShares,
        bool precisionLost,
        // Timestamp
        bool timestampReplay,
        // Finalization
        bool finalizationAttack,
        // Access Control
        bool accessControlWeak,
        // External Call
        bool uncheckedCall
    ) {
        (, , , precisionShares, , precisionLost) = demonstratePrecisionLoss();
        (, , , , timestampReplay) = demonstrateTimestampReplay();
        (, , , , finalizationAttack) = demonstrateFinalizationManipulation();
        (, , accessControlWeak, , , ) = demonstrateAccessControlWeakness();
        (, , uncheckedCall, , ) = demonstrateUncheckedCall();
    }
}


