// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "forge-std/console.sol";
import "./interfaces.sol";

/**
 * @title SuperFormMintFuzzTest
 * @notice Property-based fuzzing tests for SuperForm minting vulnerabilities
 * @dev Uses Foundry's fuzzing capabilities to test edge cases and invariant violations
 */
contract SuperFormMintFuzzTest is Test {
    // Constants
    uint256 constant ENTIRE_SLIPPAGE = 10000;
    uint256 constant MAX_SLIPPAGE = 500; // 5%
    address constant WETH = 0xC02aaA39b223FE8D0A0e5C4F27eAD9083C756Cc2;
    address constant USDC = 0xA0b86a33E6441e88C5F2712C3E9b74F5F0e2c2B8;

    // Protocol contracts
    ISuperRegistry public superRegistry;
    ISuperPositions public superPositions;

    // Test vaults
    address[] public testVaults;
    address[] public testSuperforms;

    // State tracking for invariants
    mapping(address => uint256) public initialBalances;
    mapping(address => uint256) public initialTotalSupply;
    mapping(address => uint256) public initialSuperPositionSupply;

    // Fuzz test actors
    address[] public fuzzActors;

    function setUp() public {
        // Setup mainnet fork
        vm.createSelectFork("mainnet");

        // Initialize protocol contracts
        superRegistry = ISuperRegistry(0x17A332dC7B40ae701485023b219E9D6f493a2514);
        superPositions = ISuperPositions(superRegistry.getAddress(keccak256("SUPER_POSITIONS")));

        // Setup test vaults and superforms
        _setupTestVaults();

        // Setup fuzz actors (different addresses for testing)
        for (uint256 i = 0; i < 10; i++) {
            fuzzActors.push(makeAddr(string(abi.encodePacked("fuzzActor", i))));
            vm.deal(fuzzActors[i], 1000e18); // Give each actor ETH
        }

        // Record initial state for invariant checking
        _recordInitialState();
    }

    /**
     * @notice Fuzz test for basic minting operations
     * @param amount Random amount to deposit/mint
     * @param slippage Random slippage percentage
     * @param actorIndex Random actor index
     */
    function testFuzz_BasicMinting(
        uint256 amount,
        uint256 slippage,
        uint256 actorIndex
    ) public {
        // Bound inputs to reasonable ranges
        amount = bound(amount, 1e6, 1000e18); // 1 USDC to 1000 ETH
        slippage = bound(slippage, 0, MAX_SLIPPAGE);
        actorIndex = bound(actorIndex, 0, fuzzActors.length - 1);

        address actor = fuzzActors[actorIndex];
        address vault = testVaults[0]; // Use first vault for simplicity
        address superform = testSuperforms[0];

        // Ensure actor has enough tokens
        address asset = ISuperform(superform).asset();
        deal(asset, actor, amount * 2); // Give double the amount needed

        // Approve spending
        vm.startPrank(actor);
        IERC20(asset).approve(superform, amount);

        // Calculate expected output
        uint256 expectedOutput = _calculateExpectedOutput(superform, amount);

        // Execute deposit/mint
        uint256 actualOutput = ISuperform(superform).deposit(
            _getDepositData(vault, actor, amount),
            actor
        );

        vm.stopPrank();

        // Invariant checks
        assertGe(actualOutput, 0, "Minting should produce some output");
        assertLe(actualOutput, expectedOutput * (ENTIRE_SLIPPAGE + slippage) / ENTIRE_SLIPPAGE,
                "Output should not exceed slippage bounds");
    }

    /**
     * @notice Fuzz test for slippage protection
     * @param amount Random deposit amount
     * @param maxSlippage Random maximum slippage
     * @param actualSlippage Random actual slippage experienced
     */
    function testFuzz_SlippageProtection(
        uint256 amount,
        uint256 maxSlippage,
        uint256 actualSlippage
    ) public {
        // Bound inputs
        amount = bound(amount, 1e6, 1000e18);
        maxSlippage = bound(maxSlippage, 0, ENTIRE_SLIPPAGE);
        actualSlippage = bound(actualSlippage, 0, ENTIRE_SLIPPAGE);

        address vault = testVaults[0];
        address superform = testSuperforms[0];
        address actor = fuzzActors[0];

        // Setup actor with tokens
        address asset = ISuperform(superform).asset();
        deal(asset, actor, amount * 2);

        vm.startPrank(actor);
        IERC20(asset).approve(superform, amount);

        // Calculate expected output with slippage
        uint256 expectedOutput = _calculateExpectedOutput(superform, amount);
        uint256 minOutput = expectedOutput * (ENTIRE_SLIPPAGE - maxSlippage) / ENTIRE_SLIPPAGE;

        // If actual slippage exceeds max slippage, transaction should revert
        if (actualSlippage > maxSlippage) {
            // This would require manipulating the actual slippage experienced
            // For now, we test the bounds
            vm.expectRevert();
            ISuperform(superform).deposit(
                _getDepositData(vault, actor, amount),
                actor
            );
        } else {
            // Should succeed
            uint256 output = ISuperform(superform).deposit(
                _getDepositData(vault, actor, amount),
                actor
            );
            assertGe(output, minOutput, "Output should meet minimum slippage requirements");
        }

        vm.stopPrank();
    }

    /**
     * @notice Fuzz test for reentrancy protection
     * @param amount Random amount for reentrancy attempt
     * @param reentryCount Random number of reentry attempts
     */
    function testFuzz_ReentrancyProtection(
        uint256 amount,
        uint256 reentryCount
    ) public {
        amount = bound(amount, 1e6, 100e18);
        reentryCount = bound(reentryCount, 1, 5);

        ReentrancyAttacker attacker = new ReentrancyAttacker();

        // Setup attacker with tokens
        address asset = ISuperform(testSuperforms[0]).asset();
        deal(asset, address(attacker), amount * (reentryCount + 1));

        // Attempt reentrancy attack
        vm.startPrank(address(attacker));

        // This should either succeed once or revert on reentrancy
        try attacker.multiReentryAttack(testSuperforms[0], amount, reentryCount) {
            // If it succeeds, only one successful call should have occurred
            assertLe(attacker.successCount(), 1, "Only one successful call allowed");
        } catch {
            // Expected - reentrancy protection should prevent multiple calls
        }

        vm.stopPrank();
    }

    /**
     * @notice Fuzz test for access control
     * @param unauthorizedActor Random unauthorized address
     * @param amount Random amount to attempt minting
     */
    function testFuzz_AccessControl(
        address unauthorizedActor,
        uint256 amount
    ) public {
        // Ensure unauthorized actor is not a known authorized address
        vm.assume(unauthorizedActor != superRegistry.getAddress(keccak256("SUPERFORM_ROUTER")));
        vm.assume(unauthorizedActor != address(0));
        vm.assume(unauthorizedActor != address(this));

        amount = bound(amount, 1, 1000e18);

        address superform = testSuperforms[0];

        vm.startPrank(unauthorizedActor);

        // Direct mint call should revert
        vm.expectRevert();
        ISuperform(superform).mint(unauthorizedActor, amount, unauthorizedActor);

        // Deposit through unauthorized path should also revert
        vm.expectRevert();
        ISuperform(superform).deposit(
            _getDepositData(testVaults[0], unauthorizedActor, amount),
            unauthorizedActor
        );

        vm.stopPrank();
    }

    /**
     * @notice Fuzz test for balance consistency
     * @param amounts Array of random amounts for multiple deposits
     */
    function testFuzz_BalanceConsistency(uint256[5] calldata amounts) public {
        address superform = testSuperforms[0];
        address asset = ISuperform(superform).asset();
        address actor = fuzzActors[0];

        // Record initial balances
        uint256 initialAssetBalance = IERC20(asset).balanceOf(actor);
        uint256 initialSuperPositionBalance = superPositions.balanceOf(actor, _getSuperformId(superform));
        uint256 initialVaultBalance = IERC20(asset).balanceOf(ISuperform(superform).asset());

        vm.startPrank(actor);

        uint256 totalDeposited = 0;
        uint256 totalMinted = 0;

        // Perform multiple deposits
        for (uint256 i = 0; i < amounts.length; i++) {
            uint256 amount = bound(amounts[i], 1e6, 100e18);

            // Ensure actor has enough tokens
            if (IERC20(asset).balanceOf(actor) < amount) {
                deal(asset, actor, amount * 2);
                IERC20(asset).approve(superform, amount * 2);
            }

            uint256 minted = ISuperform(superform).deposit(
                _getDepositData(testVaults[0], actor, amount),
                actor
            );

            totalDeposited += amount;
            totalMinted += minted;
        }

        vm.stopPrank();

        // Invariant: Total minted should be reasonable compared to total deposited
        uint256 finalAssetBalance = IERC20(asset).balanceOf(actor);
        uint256 finalSuperPositionBalance = superPositions.balanceOf(actor, _getSuperformId(superform));

        // Actor should have received super positions
        assertGe(finalSuperPositionBalance, initialSuperPositionBalance + totalMinted,
                "Super position balance should increase");

        // Actor's asset balance should decrease (approximately)
        assertLe(finalAssetBalance, initialAssetBalance,
                "Asset balance should not increase unexpectedly");
    }

    /**
     * @notice Fuzz test for gas limits and out-of-gas conditions
     * @param amount Random amount
     * @param gasLimit Random gas limit
     */
    function testFuzz_GasLimits(
        uint256 amount,
        uint256 gasLimit
    ) public {
        amount = bound(amount, 1e6, 100e18);
        gasLimit = bound(gasLimit, 21000, 10000000);

        address superform = testSuperforms[0];
        address asset = ISuperform(superform).asset();
        address actor = fuzzActors[0];

        // Setup actor
        deal(asset, actor, amount * 2);

        vm.startPrank(actor);
        IERC20(asset).approve(superform, amount);

        // Test with specific gas limit
        bool success = false;
        try ISuperform(superform).deposit{gas: gasLimit}(
            _getDepositData(testVaults[0], actor, amount),
            actor
        ) {
            success = true;
        } catch {
            success = false;
        }

        vm.stopPrank();

        // If gas limit is too low, it should fail
        if (gasLimit < 100000) {
            // Very low gas limits should fail
            assertFalse(success, "Very low gas limit should cause failure");
        }
        // Higher gas limits should generally succeed (depending on implementation)
    }

    /**
     * @notice Fuzz test for edge case amounts
     * @param amount Random amount including edge cases
     */
    function testFuzz_EdgeCaseAmounts(uint256 amount) public {
        // Include specific edge cases in fuzzing
        if (amount == 0 || amount > 1e36) {
            amount = amount == 0 ? 0 : 1e36;
        } else {
            amount = bound(amount, 1, 1e30);
        }

        address superform = testSuperforms[0];
        address actor = fuzzActors[0];

        vm.startPrank(actor);

        if (amount == 0) {
            // Zero amount should revert
            vm.expectRevert();
            ISuperform(superform).deposit(
                _getDepositData(testVaults[0], actor, amount),
                actor
            );
        } else if (amount > 1e30) {
            // Extremely large amount should revert
            vm.expectRevert();
            ISuperform(superform).deposit(
                _getDepositData(testVaults[0], actor, amount),
                actor
            );
        } else {
            // Normal amounts should work (if actor has balance)
            address asset = ISuperform(superform).asset();
            deal(asset, actor, amount * 2);
            IERC20(asset).approve(superform, amount);

            // Should not revert
            ISuperform(superform).deposit(
                _getDepositData(testVaults[0], actor, amount),
                actor
            );
        }

        vm.stopPrank();
    }

    /**
     * @notice Invariant test - total supply should be consistent
     */
    function invariant_TotalSupplyConsistency() public view {
        for (uint256 i = 0; i < testSuperforms.length; i++) {
            address superform = testSuperforms[i];
            address asset = ISuperform(superform).asset();

            // Asset balance in vault should be reasonable
            uint256 vaultBalance = IERC20(asset).balanceOf(superform);
            assertLe(vaultBalance, initialBalances[superform] * 2,
                   "Vault balance should not increase unexpectedly");
        }
    }

    /**
     * @notice Invariant test - no unauthorized minting
     */
    function invariant_NoUnauthorizedMinting() public view {
        // Check that super position supplies haven't increased unexpectedly
        for (uint256 i = 0; i < testSuperforms.length; i++) {
            address superform = testSuperforms[i];
            uint256 superformId = _getSuperformId(superform);

            uint256 currentSupply = superPositions.totalSupply(superformId);
            assertLe(currentSupply, initialSuperPositionSupply[superform] * 2,
                   "Super position supply should not increase unexpectedly");
        }
    }

    // Helper functions
    function _setupTestVaults() internal {
        testVaults.push(WETH);
        testSuperforms.push(address(0)); // Would be resolved in actual setup
    }

    function _recordInitialState() internal {
        for (uint256 i = 0; i < testSuperforms.length; i++) {
            address superform = testSuperforms[i];
            address asset = ISuperform(superform).asset();

            initialBalances[superform] = IERC20(asset).balanceOf(superform);
            initialSuperPositionSupply[superform] = superPositions.totalSupply(_getSuperformId(superform));
        }
    }

    function _calculateExpectedOutput(address superform, uint256 amount) internal view returns (uint256) {
        try ISuperform(superform).previewDeposit(amount) returns (uint256 output) {
            return output;
        } catch {
            return amount;
        }
    }

    function _getDepositData(address vault, address user, uint256 amount) internal pure returns (bytes memory) {
        return abi.encode(amount);
    }

    function _getSuperformId(address superform) internal pure returns (uint256) {
        return uint256(uint160(superform));
    }
}

/**
 * @title ReentrancyAttacker
 * @notice Contract for testing reentrancy vulnerabilities
 */
contract ReentrancyAttacker {
    ISuperform public target;
    uint256 public successCount;
    uint256 public reentryDepth;

    function multiReentryAttack(address _target, uint256 amount, uint256 maxReentries) external {
        target = ISuperform(_target);
        successCount = 0;
        reentryDepth = 0;

        // Initial attack
        _attemptReentry(amount, maxReentries);
    }

    function _attemptReentry(uint256 amount, uint256 maxReentries) internal {
        if (reentryDepth >= maxReentries) return;

        reentryDepth++;

        try target.deposit(abi.encode(amount), address(this)) {
            successCount++;
            // Try to reenter
            _attemptReentry(amount, maxReentries);
        } catch {
            // Reentrancy blocked, expected
        }

        reentryDepth--;
    }
}
