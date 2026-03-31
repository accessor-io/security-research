// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "forge-std/console.sol";
import "forge-std/StdCheats.sol";
import "./CoinMixer.s.sol";

/**
 * @title CoinMixerTestWithFunding
 * @notice Test simulation that funds the test account with stETH from a whale
 *         This allows testing without needing real stETH in the wallet
 */
contract CoinMixerTestWithFunding is CoinMixer {
    // Known stETH whale addresses on mainnet (for testing on fork)
    address constant STETH_WHALE_1 = 0x1982B2f5814301D4e9A8B0201555376E616f1f6e; // Large stETH holder
    address constant STETH_WHALE_2 = 0x3dDfA8EC3052539b6C9549F12cea84c0bf2a5b0c; // Another large holder
    
    function run() external override {
        // Use a test private key
        uint256 deployerPrivateKey;
        try vm.envUint("PRIVATE_KEY") returns (uint256 key) {
            deployerPrivateKey = key;
        } catch {
            deployerPrivateKey = 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80;
        }
        
        mainWallet = vm.addr(deployerPrivateKey);
        mainWalletPrivateKey = deployerPrivateKey;
        
        console.log("=== Coin Mixer TEST SIMULATION WITH FUNDING ===");
        console.log("Main Wallet:", mainWallet);
        console.log("Fork Block:", block.number);
        console.log("Chain ID:", block.chainid);
        
        // Fund the test wallet with stETH from a whale (on fork only)
        IERC20 stETH = IERC20(STETH);
        uint256 initialBalance = stETH.balanceOf(mainWallet);
        
        console.log("\n=== Funding Test Wallet ===");
        console.log("Initial stETH Balance:", initialBalance);
        
        if (initialBalance < 10 ether) {
            // Try to get stETH from whale
            uint256 whaleBalance1 = stETH.balanceOf(STETH_WHALE_1);
            uint256 whaleBalance2 = stETH.balanceOf(STETH_WHALE_2);
            
            console.log("Whale 1 stETH Balance:", whaleBalance1);
            console.log("Whale 2 stETH Balance:", whaleBalance2);
            
            address whaleToUse = whaleBalance1 > whaleBalance2 ? STETH_WHALE_1 : STETH_WHALE_2;
            uint256 whaleBalance = whaleBalance1 > whaleBalance2 ? whaleBalance1 : whaleBalance2;
            
            if (whaleBalance > 100 ether) {
                // Impersonate whale and transfer stETH to test wallet
                uint256 transferAmount = 50 ether; // Transfer 50 stETH for testing
                
                console.log("Transferring", transferAmount, "stETH from whale to test wallet");
                console.log("Whale address:", whaleToUse);
                
                vm.startPrank(whaleToUse);
                stETH.transfer(mainWallet, transferAmount);
                vm.stopPrank();
                
                uint256 newBalance = stETH.balanceOf(mainWallet);
                console.log("New stETH Balance:", newBalance);
            } else {
                console.log("WARNING: Whale balances too low, cannot fund test wallet");
                console.log("You may need to manually fund the wallet or use a different fork block");
            }
        } else {
            console.log("Test wallet already has sufficient stETH");
        }
        
        // Also fund with ETH for gas
        if (mainWallet.balance < 10 ether) {
            console.log("Funding test wallet with ETH...");
            vm.deal(mainWallet, 20 ether);
            console.log("New ETH Balance:", mainWallet.balance);
        }
        
        // Now run the normal test (inline the test logic)
        console.log("\n=== Running Coin Mixer Test ===");
        
        // Step 1: Generate wallets (reduced for testing)
        uint256 numWallets = 10;
        console.log("\n=== Generating Wallets ===");
        generateWallets(numWallets);
        
        // Step 2: Save private keys
        savePrivateKeys();
        
        // Step 3: Check stETH balance
        uint256 initialStETHBalance = stETH.balanceOf(mainWallet);
        console.log("\n=== Initial State ===");
        console.log("Initial stETH Balance:", initialStETHBalance);
        console.log("Initial ETH Balance:", mainWallet.balance);
        
        if (initialStETHBalance == 0) {
            console.log("ERROR: No stETH after funding attempt");
            return;
        }
        
        // Step 4: Swap portion of stETH for ETH
        uint256 swapPercentage = 10;
        uint256 stETHToSwap = (initialStETHBalance * swapPercentage) / 100;
        console.log("\n=== Swapping stETH for ETH ===");
        console.log("Swapping stETH:", stETHToSwap);
        
        uint256 ethReceived = swapStETHForETH(stETHToSwap);
        console.log("ETH Received:", ethReceived);
        
        // Step 5: Distribute stETH
        uint256 remainingStETH = initialStETHBalance - stETHToSwap;
        uint256 stETHPerWallet = remainingStETH / numWallets;
        console.log("\n=== Distributing stETH ===");
        console.log("Distributing stETH:", remainingStETH);
        console.log("Across wallets:", numWallets);
        console.log("Per wallet:", stETHPerWallet);
        
        distributeStETH(stETHPerWallet);
        
        // Step 6: Distribute ETH for gas
        uint256 ethPerWallet = (ethReceived * 80) / 100 / numWallets;
        console.log("\n=== Distributing ETH for Gas ===");
        console.log("Distributing ETH per wallet:", ethPerWallet);
        
        distributeETH(ethPerWallet);
        
        // Step 7: Perform mixing (reduced rounds for testing)
        console.log("\n=== Starting Mixing Operations ===");
        performMixingOperationsTest();
        
        // Step 8: Swap on protocols (limited for testing)
        console.log("\n=== Swapping stETH on Different Protocols ===");
        swapStETHOnMultipleProtocolsTest();
        
        // Step 9: Final mixing
        console.log("\n=== Final Mixing Round ===");
        performFinalMixingRound();
        
        // Step 10: Generate operation map
        console.log("\n=== Generating Operation Map ===");
        generateOperationMap();
        
        // Step 11: Print summary
        printTestSummary();
        
        console.log("\n=== Coin Mixer Test Simulation Complete ===");
    }
    
    function performMixingOperationsTest() internal {
        // Reduced mixing for testing - 3 rounds instead of 7
        uint256 numRounds = 3;
        
        for (uint256 round = 0; round < numRounds; round++) {
            console.log("Mixing Round:", round + 1);
            
            uint256 seed = uint256(keccak256(abi.encodePacked(block.timestamp, round, block.number)));
            
            // Pattern 1: Circular transfers
            for (uint256 i = 0; i < wallets.length; i++) {
                uint256 nextIndex = (i + 1) % wallets.length;
                
                if (wallets[i].stETHBalance > 0.001 ether) {
                    uint256 divisor = 3 + (round % 3);
                    uint256 transferAmount = wallets[i].stETHBalance / divisor;
                    
                    vm.startBroadcast(wallets[i].privateKey);
                    IERC20 stETH = IERC20(STETH);
                    stETH.transfer(wallets[nextIndex].wallet, transferAmount);
                    vm.stopBroadcast();
                    
                    wallets[i].stETHBalance -= transferAmount;
                    wallets[nextIndex].stETHBalance += transferAmount;
                    
                    recordOperation(
                        wallets[i].wallet,
                        wallets[nextIndex].wallet,
                        STETH,
                        transferAmount,
                        "transfer",
                        address(0),
                        keccak256(abi.encodePacked(block.timestamp, round, i, "circular"))
                    );
                }
            }
            
            // Pattern 2: Random cross-wallet transfers
            for (uint256 i = 0; i < wallets.length / 2; i++) {
                uint256 fromSeed = uint256(keccak256(abi.encodePacked(seed, i, "from")));
                uint256 toSeed = uint256(keccak256(abi.encodePacked(seed, i, "to")));
                uint256 fromIndex = fromSeed % wallets.length;
                uint256 toIndex = toSeed % wallets.length;
                
                if (fromIndex != toIndex && wallets[fromIndex].stETHBalance > 0.001 ether) {
                    uint256 amount = wallets[fromIndex].stETHBalance / (4 + (i % 3));
                    
                    vm.startBroadcast(wallets[fromIndex].privateKey);
                    IERC20 stETH = IERC20(STETH);
                    stETH.transfer(wallets[toIndex].wallet, amount);
                    vm.stopBroadcast();
                    
                    wallets[fromIndex].stETHBalance -= amount;
                    wallets[toIndex].stETHBalance += amount;
                    
                    recordOperation(
                        wallets[fromIndex].wallet,
                        wallets[toIndex].wallet,
                        STETH,
                        amount,
                        "transfer",
                        address(0),
                        keccak256(abi.encodePacked(block.timestamp, round, fromIndex, toIndex, "random"))
                    );
                }
            }
        }
    }
    
    function swapStETHOnMultipleProtocolsTest() internal {
        // Limited swaps for testing - only first 3 wallets
        address[] memory dexes = new address[](2);
        dexes[0] = UNISWAP_V2_ROUTER;
        dexes[1] = SUSHISWAP_ROUTER;
        
        uint256 swapCount = 0;
        uint256 maxSwaps = 3; // Limit swaps for testing
        
        for (uint256 i = 0; i < wallets.length && swapCount < maxSwaps && swapCount < decentralizedTokens.length; i++) {
            if (wallets[i].stETHBalance > 0.01 ether) {
                address targetToken = decentralizedTokens[swapCount % decentralizedTokens.length];
                uint256 swapAmount = wallets[i].stETHBalance / 2;
                address dex = dexes[swapCount % dexes.length];
                
                console.log("Swapping wallet", i);
                performSwap(wallets[i], STETH, targetToken, swapAmount, dex);
                swapCount++;
            }
        }
    }
    
    function printTestSummary() internal {
        console.log("\n=== TEST SUMMARY ===");
        console.log("Total Wallets Generated:", wallets.length);
        console.log("Total Operations Recorded:", mixOperations.length);
        
        uint256 totalStETH = 0;
        uint256 totalETH = 0;
        
        for (uint256 i = 0; i < wallets.length; i++) {
            totalStETH += wallets[i].stETHBalance;
            totalETH += wallets[i].ethBalance;
        }
        
        console.log("Total stETH in wallets:", totalStETH);
        console.log("Total ETH in wallets:", totalETH);
        
        // Count swaps
        uint256 swapCount = 0;
        for (uint256 i = 0; i < mixOperations.length; i++) {
            if (keccak256(bytes(mixOperations[i].operationType)) == keccak256(bytes("swap"))) {
                swapCount++;
            }
        }
        console.log("Total swaps performed:", swapCount);
    }
}





