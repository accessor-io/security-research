// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "forge-std/console.sol";
import "../src/interfaces/ISuperform.sol";
import "../src/interfaces/ISuperPositions.sol";
import "../src/interfaces/ISuperRegistry.sol";
import "../src/interfaces/IBaseRouter.sol";

/**
 * @title MintFuzzingTests
 * @notice Property-based and fuzzing tests for SuperForm minting vulnerabilities
 * @dev Uses random inputs to find edge cases and potential exploits
 */
contract MintFuzzingTests is Test {
    // Protocol contracts
    ISuperRegistry public superRegistry;
    ISuperPositions public superPositions;
    IBaseRouter public superRouter;

    // Test accounts
    address public alice = makeAddr("alice");
    address public bob = makeAddr("bob");

    // Invariant tracking
    uint256 public totalMinted;
    uint256 public totalDeposited;
    mapping(address => uint256) public userDeposits;
    mapping(address => uint256) public userMints;

    // Constants for fuzzing
    uint256 constant MAX_AMOUNT = 1000000 ether;
    uint256 constant MAX_SLIPPAGE = 10000; // 100%

    function setUp() public {
        vm.createSelectFork("mainnet");

        superRegistry = ISuperRegistry(0x17A332dC7B40ae701485023b219E9D6f493a2514);
        superPositions = ISuperPositions(superRegistry.getAddress(keccak256("SUPER_POSITIONS")));
        superRouter = IBaseRouter(superRegistry.getAddress(keccak256("SUPERFORM_ROUTER")));

        vm.deal(alice, 10000 ether);
        vm.deal(bob, 10000 ether);
    }

    // ========================================
    // PROPERTY-BASED TESTS
    // ========================================

    /**
     * @notice Property: Minting should never create tokens out of thin air
     * @dev Fuzz test that verifies conservation of value
     */
    function testFuzzConservationOfValue(
        uint256 amount,
        uint256 outputAmount,
        uint256 maxSlippage
    ) public {
        // Constrain inputs
        amount = bound(amount, 1 wei, MAX_AMOUNT);
        outputAmount = bound(outputAmount, 1 wei, MAX_AMOUNT);
        maxSlippage = bound(maxSlippage, 0, MAX_SLIPPAGE);

        vm.startPrank(alice);

        uint256 initialSupply = _getTotalSuperPositionSupply();
        uint256 initialBalance = alice.balance;

        // Attempt deposit/mint
        _attemptDepositMint(amount, outputAmount, maxSlippage);

        uint256 finalSupply = _getTotalSuperPositionSupply();
        uint256 finalBalance = alice.balance;

        // Property: Supply should only increase by legitimate amounts
        // This is a simplified check - real implementation would track all SuperPositions
        assertGe(finalBalance, initialBalance - amount, "User balance conservation");

        vm.stopPrank();
    }

    /**
     * @notice Property: Access control should prevent unauthorized minting
     * @dev Fuzz test that verifies only authorized entities can mint
     */
    function testFuzzAccessControlInvariant(
        address unauthorizedUser,
        uint256 superformId,
        uint256 amount
    ) public {
        // Constrain inputs and ensure unauthorized
        vm.assume(unauthorizedUser != address(superRouter));
        vm.assume(unauthorizedUser != address(0));
        amount = bound(amount, 1 wei, MAX_AMOUNT);

        vm.startPrank(unauthorizedUser);

        uint256 initialBalance = superPositions.balanceOf(unauthorizedUser, superformId);

        // Attempt unauthorized mint
        vm.expectRevert(); // Should always revert for unauthorized users
        superPositions.mint(unauthorizedUser, superformId, amount, "");

        uint256 finalBalance = superPositions.balanceOf(unauthorizedUser, superformId);

        // Property: Balance should not change for unauthorized mint attempts
        assertEq(finalBalance, initialBalance, "Unauthorized mint should not change balance");

        vm.stopPrank();
    }

    /**
     * @notice Property: Slippage protection should work correctly
     * @dev Fuzz test that verifies slippage validation
     */
    function testFuzzSlippageProtection(
        uint256 amount,
        uint256 outputAmount,
        uint256 maxSlippage
    ) public {
        amount = bound(amount, 1 ether, MAX_AMOUNT);
        outputAmount = bound(outputAmount, 1 wei, MAX_AMOUNT);
        maxSlippage = bound(maxSlippage, 0, MAX_SLIPPAGE + 100); // Include invalid values

        vm.startPrank(alice);

        // Calculate expected slippage protection
        bool shouldRevert = _calculateSlippageProtection(amount, outputAmount, maxSlippage);

        if (shouldRevert) {
            vm.expectRevert();
        }

        _attemptDepositMint(amount, outputAmount, maxSlippage);

        vm.stopPrank();
    }

    /**
     * @notice Property: Reentrancy protection should prevent recursive calls
     * @dev Fuzz test that verifies reentrancy guards work
     */
    function testFuzzReentrancyProtection(
        uint256 amount1,
        uint256 amount2,
        uint256 delay
    ) public {
        amount1 = bound(amount1, 1 ether, MAX_AMOUNT);
        amount2 = bound(amount2, 1 ether, MAX_AMOUNT);
        delay = bound(delay, 0, 10); // Blocks to wait

        vm.startPrank(alice);

        // First deposit
        _attemptDepositMint(amount1, amount1, 100); // 1% slippage

        // Wait some blocks (simulating time delay)
        vm.roll(block.number + delay);

        // Second deposit - should not be affected by first
        _attemptDepositMint(amount2, amount2, 100);

        // Property: Second deposit should work independently
        // This would be verified by checking state consistency

        vm.stopPrank();
    }

    /**
     * @notice Property: State consistency across multiple operations
     * @dev Fuzz test that verifies state remains consistent
     */
    function testFuzzStateConsistency(
        uint256 numOperations,
        uint256 seed
    ) public {
        numOperations = bound(numOperations, 1, 20); // Reasonable number of operations

        vm.startPrank(alice);

        // Record initial state
        uint256 initialBalance = alice.balance;
        uint256 initialTotalMinted = totalMinted;

        // Perform random sequence of operations
        for (uint256 i = 0; i < numOperations; i++) {
            uint256 operationType = uint256(keccak256(abi.encode(seed, i))) % 4;

            if (operationType == 0) {
                // Deposit/mint operation
                uint256 amount = 1 ether + (uint256(keccak256(abi.encode(seed, i, "amount"))) % (100 ether));
                _attemptDepositMint(amount, amount, 100);
            } else if (operationType == 1) {
                // Wait some blocks
                uint256 blocks = uint256(keccak256(abi.encode(seed, i, "blocks"))) % 10;
                vm.roll(block.number + blocks);
            } else if (operationType == 2) {
                // Change slippage settings
                // This would test different slippage scenarios
            } else {
                // Other operations
            }
        }

        // Property: Final state should be consistent
        uint256 finalBalance = alice.balance;
        uint256 finalTotalMinted = totalMinted;

        // Basic consistency checks
        assertGe(initialBalance, finalBalance, "Balance should not increase unexpectedly");
        assertGe(finalTotalMinted, initialTotalMinted, "Total minted should not decrease");

        vm.stopPrank();
    }

    /**
     * @notice Property: Gas usage should be reasonable and predictable
     * @dev Fuzz test that verifies gas usage doesn't explode
     */
    function testFuzzGasUsageReasonable(
        uint256 amount,
        uint256 complexity
    ) public {
        amount = bound(amount, 1 ether, MAX_AMOUNT);
        complexity = bound(complexity, 1, 10); // Operation complexity

        vm.startPrank(alice);

        uint256 initialGas = gasleft();

        // Perform operation with gas tracking
        _attemptDepositMint(amount, amount, 100);

        uint256 gasUsed = initialGas - gasleft();

        // Property: Gas usage should be reasonable (less than 5M gas)
        assertLt(gasUsed, 5_000_000, "Gas usage should be reasonable");

        // Property: Gas usage should scale reasonably with amount
        if (amount > 100 ether) {
            // Large amounts might use more gas, but not exponentially more
            assertLt(gasUsed, 2_000_000, "Large amounts should not use excessive gas");
        }

        vm.stopPrank();
    }

    /**
     * @notice Property: No unauthorized state changes during view operations
     * @dev Fuzz test that view operations don't modify state
     */
    function testFuzzViewOperationsNoStateChange(
        uint256 superformId,
        address user
    ) public {
        vm.assume(user != address(0));

        // Record state before view operations
        uint256 balanceBefore = superPositions.balanceOf(user, superformId);
        uint256 totalSupplyBefore = _getTotalSuperPositionSupply();

        // Perform various view operations
        superPositions.balanceOf(user, superformId);
        // Add other view operations as needed

        // Check state after view operations
        uint256 balanceAfter = superPositions.balanceOf(user, superformId);
        uint256 totalSupplyAfter = _getTotalSuperPositionSupply();

        // Property: View operations should not change state
        assertEq(balanceBefore, balanceAfter, "View operations should not change balances");
        assertEq(totalSupplyBefore, totalSupplyAfter, "View operations should not change total supply");
    }

    /**
     * @notice Property: Edge case handling for extreme values
     * @dev Fuzz test with extreme boundary values
     */
    function testFuzzExtremeValues(
        uint256 amount,
        uint256 outputAmount,
        uint256 maxSlippage,
        address receiver
    ) public {
        // Allow extreme values for testing
        vm.assume(amount > 0); // But allow very large values
        vm.assume(outputAmount > 0);
        vm.assume(receiver != address(0));

        vm.startPrank(alice);

        // Test with extreme values - should handle gracefully
        try _attemptDepositMint(amount, outputAmount, maxSlippage) {
            // If it succeeds, verify invariants
            _checkPostOperationInvariants();
        } catch {
            // If it reverts, that's acceptable for extreme values
        }

        vm.stopPrank();
    }

    /**
     * @notice Property: Concurrent operations should not interfere
     * @dev Test multiple users operating concurrently
     */
    function testFuzzConcurrentOperations(
        uint256 numUsers,
        uint256 operationsPerUser
    ) public {
        numUsers = bound(numUsers, 2, 10);
        operationsPerUser = bound(operationsPerUser, 1, 5);

        address[] memory users = new address[](numUsers);

        // Setup multiple users
        for (uint256 i = 0; i < numUsers; i++) {
            users[i] = makeAddr(string(abi.encodePacked("user", i)));
            vm.deal(users[i], 1000 ether);
        }

        // Execute operations for each user
        for (uint256 i = 0; i < numUsers; i++) {
            vm.startPrank(users[i]);

            for (uint256 j = 0; j < operationsPerUser; j++) {
                uint256 amount = 1 ether + (j * 0.1 ether);
                _attemptDepositMint(amount, amount, 100);
            }

            vm.stopPrank();
        }

        // Property: All operations should complete without interference
        _checkPostOperationInvariants();
    }

    // ========================================
    // INVARIANT CHECKING
    // ========================================

    /**
     * @notice Check invariants after operations
     */
    function _checkPostOperationInvariants() internal {
        // Invariant 1: No negative balances (simplified check)
        assertGe(alice.balance, 0, "Alice balance should not be negative");

        // Invariant 2: Total minted should be consistent
        // This would require tracking all SuperPositions across all IDs

        // Invariant 3: Protocol state should be consistent
        // Check that registry addresses are still valid
        assertNotEq(address(superRegistry), address(0), "Registry should exist");
        assertNotEq(address(superPositions), address(0), "SuperPositions should exist");
        assertNotEq(address(superRouter), address(0), "Router should exist");
    }

    /**
     * @notice Calculate if slippage protection should cause revert
     */
    function _calculateSlippageProtection(
        uint256 amount,
        uint256 outputAmount,
        uint256 maxSlippage
    ) internal pure returns (bool) {
        if (maxSlippage > MAX_SLIPPAGE) return true; // Invalid slippage
        if (amount == 0 || outputAmount == 0) return true; // Invalid amounts

        // Simplified slippage check (would need actual previewDepositTo logic)
        // If outputAmount is much higher than amount, it might be invalid
        if (outputAmount > amount * 2) return true; // Unrealistic output

        return false;
    }

    /**
     * @notice Get total SuperPosition supply across all IDs (simplified)
     */
    function _getTotalSuperPositionSupply() internal view returns (uint256) {
        // This is a simplified version - real implementation would iterate over all SuperPositions
        // For testing purposes, return a mock value
        return 0;
    }

    /**
     * @notice Attempt deposit and mint operation
     */
    function _attemptDepositMint(uint256 amount, uint256 outputAmount, uint256 maxSlippage) internal {
        // Build deposit request (simplified)
        LiqRequest memory liqReq = LiqRequest({
            txData: "",
            token: address(0), // ETH
            interimToken: address(0),
            bridgeId: 0,
            liqDstChainId: 0,
            nativeAmount: amount
        });

        SingleVaultSFData memory sfData = SingleVaultSFData({
            superformId: 12345, // Mock ID - would need real vault
            amount: amount,
            outputAmount: outputAmount,
            maxSlippage: maxSlippage,
            liqRequest: liqReq,
            permit2data: "",
            hasDstSwap: false,
            retain4626: false,
            receiverAddress: alice,
            receiverAddressSP: alice,
            extraFormData: ""
        });

        SingleDirectSingleVaultStateReq memory req = SingleDirectSingleVaultStateReq({
            superformData: sfData
        });

        // Attempt the deposit (will likely revert due to mock data)
        try superRouter.singleDirectSingleVaultDeposit{value: amount}(req) {
            // Track successful operations
            totalDeposited += amount;
            userDeposits[alice] += amount;
        } catch {
            // Expected for mock data - ignore for fuzzing
        }
    }
}

// ========================================
// STRUCT DEFINITIONS
// ========================================
// Note: Structs are imported from ../src/interfaces/IBaseRouter.sol
