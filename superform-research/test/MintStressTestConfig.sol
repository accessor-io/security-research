// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title MintStressTestConfig
 * @notice Configuration and constants for SuperForm minting stress tests
 * @dev Centralized configuration for all stress testing parameters
 */
library MintStressTestConfig {
    // ========================================
    // PROTOCOL CONSTANTS
    // ========================================

    // Mainnet contract addresses
    address constant SUPER_REGISTRY = 0x17A332dC7B40ae701485023b219E9D6f493a2514;
    address constant WETH = 0xC02aaA39b223FE8D0A0e5C4F27eAD9083C756Cc2;
    address constant USDC = 0xA0b86a33E6441e88C5F2712C3E9B867fB8B8c2b0;
    address constant DAI = 0x6B175474E89094C44Da98b954EedeAC495271d0F;

    // Slippage constants
    uint256 constant ENTIRE_SLIPPAGE = 10000; // 100% = 10000 basis points
    uint256 constant DEFAULT_SLIPPAGE = 100;  // 1% = 100 basis points

    // ========================================
    // TEST PARAMETERS
    // ========================================

    // Amount ranges for testing
    uint256 constant MIN_TEST_AMOUNT = 1 wei;
    uint256 constant MAX_TEST_AMOUNT = 1000000 ether; // 1M ETH
    uint256 constant DEFAULT_TEST_AMOUNT = 1 ether;

    // Slippage ranges
    uint256 constant MIN_SLIPPAGE = 0;
    uint256 constant MAX_SLIPPAGE = ENTIRE_SLIPPAGE + 1000; // Include invalid values

    // Fuzzing parameters
    uint256 constant FUZZ_RUNS_DEFAULT = 1000;
    uint256 constant FUZZ_RUNS_EXTENDED = 10000;
    uint256 constant MAX_GLOBAL_REJECTIONS = 10000;

    // ========================================
    // TEST ACCOUNTS
    // ========================================

    function getTestAccounts() internal pure returns (address[] memory) {
        address[] memory accounts = new address[](5);
        accounts[0] = makeAddr("alice");
        accounts[1] = makeAddr("bob");
        accounts[2] = makeAddr("charlie");
        accounts[3] = makeAddr("attacker");
        accounts[4] = makeAddr("victim");
        return accounts;
    }

    function getAttackerAccounts() internal pure returns (address[] memory) {
        address[] memory attackers = new address[](3);
        attackers[0] = makeAddr("reentrancy_attacker");
        attackers[1] = makeAddr("slippage_attacker");
        attackers[2] = makeAddr("front_runner");
        return attackers;
    }

    // ========================================
    // VAULT CONFIGURATIONS
    // ========================================

    struct TestVault {
        address vaultAddress;
        address asset;
        string name;
        bool isActive;
    }

    function getTestVaults() internal pure returns (TestVault[] memory) {
        TestVault[] memory vaults = new TestVault[](4);

        vaults[0] = TestVault({
            vaultAddress: WETH,
            asset: WETH,
            name: "WETH",
            isActive: true
        });

        vaults[1] = TestVault({
            vaultAddress: USDC,
            asset: USDC,
            name: "USDC",
            isActive: true
        });

        vaults[2] = TestVault({
            vaultAddress: DAI,
            asset: DAI,
            name: "DAI",
            isActive: true
        });

        vaults[3] = TestVault({
            vaultAddress: address(0), // Mock vault
            asset: WETH,
            name: "MockVault",
            isActive: false // Disabled for safety
        });

        return vaults;
    }

    // ========================================
    // STRESS TEST SCENARIOS
    // ========================================

    enum StressTestType {
        REENTRANCY,
        ACCESS_CONTROL,
        SLIPPAGE_MANIPULATION,
        STATE_CORRUPTION,
        GAS_GRIEFING,
        FRONT_RUNNING,
        CONCURRENT_OPERATIONS,
        EXTREME_VALUES,
        INVALID_INPUTS,
        CROSS_CONTRACT_INTERACTION
    }

    struct StressTestScenario {
        StressTestType testType;
        string description;
        bool enabled;
        uint256 riskLevel; // 1-5, 5 being highest risk
    }

    function getStressTestScenarios() internal pure returns (StressTestScenario[] memory) {
        StressTestScenario[] memory scenarios = new StressTestScenario[](10);

        scenarios[0] = StressTestScenario({
            testType: StressTestType.REENTRANCY,
            description: "Test for reentrancy vulnerabilities in minting callbacks",
            enabled: true,
            riskLevel: 5
        });

        scenarios[1] = StressTestScenario({
            testType: StressTestType.ACCESS_CONTROL,
            description: "Test access control bypasses in onlyMinter modifier",
            enabled: true,
            riskLevel: 4
        });

        scenarios[2] = StressTestScenario({
            testType: StressTestType.SLIPPAGE_MANIPULATION,
            description: "Test slippage parameter manipulation and validation",
            enabled: true,
            riskLevel: 3
        });

        scenarios[3] = StressTestScenario({
            testType: StressTestType.STATE_CORRUPTION,
            description: "Test for state corruption during minting operations",
            enabled: true,
            riskLevel: 5
        });

        scenarios[4] = StressTestScenario({
            testType: StressTestType.GAS_GRIEFING,
            description: "Test for gas griefing attacks during minting",
            enabled: true,
            riskLevel: 2
        });

        scenarios[5] = StressTestScenario({
            testType: StressTestType.FRONT_RUNNING,
            description: "Test for front-running vulnerabilities",
            enabled: true,
            riskLevel: 4
        });

        scenarios[6] = StressTestScenario({
            testType: StressTestType.CONCURRENT_OPERATIONS,
            description: "Test concurrent minting operations",
            enabled: true,
            riskLevel: 3
        });

        scenarios[7] = StressTestScenario({
            testType: StressTestType.EXTREME_VALUES,
            description: "Test with extreme boundary values",
            enabled: true,
            riskLevel: 3
        });

        scenarios[8] = StressTestScenario({
            testType: StressTestType.INVALID_INPUTS,
            description: "Test with invalid and malformed inputs",
            enabled: true,
            riskLevel: 2
        });

        scenarios[9] = StressTestScenario({
            testType: StressTestType.CROSS_CONTRACT_INTERACTION,
            description: "Test cross-contract reentrancy and interactions",
            enabled: true,
            riskLevel: 4
        });

        return scenarios;
    }

    // ========================================
    // INVARIANT DEFINITIONS
    // ========================================

    struct SystemInvariants {
        bool conservationOfValue;
        bool accessControlIntegrity;
        bool stateConsistency;
        bool noUnauthorizedMinting;
        bool reasonableGasUsage;
        bool slippageProtection;
        bool reentrancyProtection;
    }

    function getDefaultInvariants() internal pure returns (SystemInvariants memory) {
        return SystemInvariants({
            conservationOfValue: true,
            accessControlIntegrity: true,
            stateConsistency: true,
            noUnauthorizedMinting: true,
            reasonableGasUsage: true,
            slippageProtection: true,
            reentrancyProtection: true
        });
    }

    // ========================================
    // UTILITY FUNCTIONS
    // ========================================

    function isValidSlippage(uint256 slippage) internal pure returns (bool) {
        return slippage <= ENTIRE_SLIPPAGE;
    }

    function isValidAmount(uint256 amount) internal pure returns (bool) {
        return amount > 0 && amount <= MAX_TEST_AMOUNT;
    }

    function calculateExpectedOutput(uint256 input, uint256 slippage) internal pure returns (uint256) {
        // Simplified calculation - would use actual previewDepositTo in real tests
        return input;
    }

    function getRiskColor(uint256 riskLevel) internal pure returns (string memory) {
        if (riskLevel >= 5) return "RED";
        if (riskLevel >= 4) return "ORANGE";
        if (riskLevel >= 3) return "YELLOW";
        if (riskLevel >= 2) return "BLUE";
        return "GREEN";
    }

    function shouldRunScenario(StressTestScenario memory scenario) internal pure returns (bool) {
        return scenario.enabled && scenario.riskLevel >= 1;
    }

    // ========================================
    // TEST DATA GENERATION
    // ========================================

    function generateRandomAmounts(uint256 count, uint256 seed) internal pure returns (uint256[] memory) {
        uint256[] memory amounts = new uint256[](count);
        for (uint256 i = 0; i < count; i++) {
            amounts[i] = MIN_TEST_AMOUNT + uint256(keccak256(abi.encode(seed, i))) % (MAX_TEST_AMOUNT - MIN_TEST_AMOUNT);
        }
        return amounts;
    }

    function generateRandomSlippages(uint256 count, uint256 seed) internal pure returns (uint256[] memory) {
        uint256[] memory slippages = new uint256[](count);
        for (uint256 i = 0; i < count; i++) {
            slippages[i] = uint256(keccak256(abi.encode(seed, i))) % (MAX_SLIPPAGE + 1);
        }
        return slippages;
    }

    function generateEdgeCaseAmounts() internal pure returns (uint256[] memory) {
        uint256[] memory amounts = new uint256[](10);
        amounts[0] = 0;                    // Zero
        amounts[1] = 1 wei;               // Minimum
        amounts[2] = 1 gwei;
        amounts[3] = 1 ether;
        amounts[4] = 100 ether;           // Large
        amounts[5] = type(uint128).max;   // uint128 max
        amounts[6] = type(uint256).max / 2; // Half max
        amounts[7] = type(uint256).max;   // Max
        amounts[8] = type(uint256).max - 1; // Max - 1
        amounts[9] = 2**200;              // Very large
        return amounts;
    }

    function makeAddr(string memory name) internal pure returns (address) {
        return address(uint160(uint256(keccak256(abi.encodePacked(name)))));
    }
}
