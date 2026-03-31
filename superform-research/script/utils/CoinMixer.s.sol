// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "forge-std/console.sol";
import "forge-std/StdCheats.sol";

/**
 * @title CoinMixer
 * @notice Advanced ERC20 coin mixer that scatters tokens across newly generated wallets,
 *         performs complex mixing patterns, and swaps across multiple DEXes and bridges
 */
contract CoinMixer is Script {
    // Token addresses (Mainnet)
    address constant STETH = 0xae7ab96520DE3A18E5e111B5EaAb095312D7fE84;
    address constant WETH = 0xC02aaA39b223FE8D0A0e5C4F27eAD9083C756Cc2;
    address constant USDC = 0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48;
    address constant USDT = 0xdAC17F958D2ee523a2206206994597C13D831ec7;
    address constant DAI = 0x6B175474E89094C44Da98b954EedeAC495271d0F;
    
    // DEX Router addresses
    address constant UNISWAP_V2_ROUTER = 0x7a250d5630B4cF539739dF2C5dAcb4c659F2488D;
    address constant UNISWAP_V3_ROUTER = 0xE592427A0AEce92De3Edee1F18E0157C05861564;
    address constant SUSHISWAP_ROUTER = 0xd9e1cE17f2641f24aE83637ab66a2cca9C378B9F;
    address constant CURVE_ROUTER = 0x81C46fECa27B31F3ADC2b91eE4be9717d1cd3DD7;
    address constant BALANCER_VAULT = 0xBA12222222228d8Ba445958a75a0704d566BF2C8;
    
    // Bridge addresses
    address constant HOP_BRIDGE = 0xb8901acB165ed027E32754E0FFe830802919727f;
    address constant ACROSS_BRIDGE = 0x4D9079Bb4165aeb4084c526a32695dCfd2F77381;
    address constant STARGATE_ROUTER = 0x8731d54E9D02c286767d56ac03e8037C07e01e98;
    
    // Decentralized tokens with no black/whitelists (examples)
    address[] public decentralizedTokens = [
        0x1f9840a85d5aF5bf1D1762F925BDADdC4201F984, // UNI
        0x514910771AF9Ca656af840dff83E8264EcF986CA, // LINK
        0x2260FAC5E5542a773Aa44fBCfeDf7C193bc2C599, // WBTC
        0xC011a73ee8576Fb46F5E1c5751cA3B9Fe0af2a6F, // SNX
        0x0bc529c00C6401aEF6D220BE8C6Ea1667F6Ad93e, // YFI
        0x7D1AfA7B718fb893dB30A3aBc0Cfc608AaCfeBB0, // MATIC
        0x6B3595068778DD592e39A122f4f5a5cF09C90fE2, // SUSHI
        0x9f8F72aA9304c8B593d555F12eF6589cC3A579A2  // MKR
    ];
    
    struct WalletInfo {
        address wallet;
        uint256 privateKey;
        uint256 stETHBalance;
        uint256 ethBalance;
    }
    
    struct MixOperation {
        uint256 timestamp;
        address fromWallet;
        address toWallet;
        address token;
        uint256 amount;
        string operationType; // "transfer", "swap", "bridge"
        address dexOrBridge;
        bytes32 txHash;
    }
    
    WalletInfo[] public wallets;
    MixOperation[] public mixOperations;
    address public mainWallet;
    uint256 public mainWalletPrivateKey;
    
    // Operation tracking maps
    mapping(address => address[]) public walletTransferHistory;
    mapping(address => mapping(address => uint256)) public walletTokenHistory;
    mapping(address => mapping(address => uint256)) public walletTokenBalances; // wallet => token => balance
    
    function run() external virtual {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        mainWallet = vm.addr(deployerPrivateKey);
        mainWalletPrivateKey = deployerPrivateKey;
        
        console.log("=== Coin Mixer Starting ===");
        console.log("Main Wallet:", mainWallet);
        
        // Step 1: Generate wallets
        uint256 numWallets = 50; // Generate 50 wallets
        console.log("\n=== Generating Wallets ===");
        generateWallets(numWallets);
        
        // Step 2: Save private keys to document
        savePrivateKeys();
        
        // Step 3: Check initial stETH balance
        IERC20 stETH = IERC20(STETH);
        uint256 initialStETHBalance = stETH.balanceOf(mainWallet);
        console.log("\n=== Initial State ===");
        console.log("Initial stETH Balance:", initialStETHBalance);
        console.log("Initial ETH Balance:", mainWallet.balance);
        
        require(initialStETHBalance > 0, "No stETH in main wallet");
        
        // Step 4: Swap portion of stETH for ETH (for gas)
        uint256 swapPercentage = 10; // Swap 10% for gas
        uint256 stETHToSwap = (initialStETHBalance * swapPercentage) / 100;
        console.log("\n=== Swapping stETH for ETH ===");
        console.log("Swapping stETH:", stETHToSwap);
        
        uint256 ethReceived = swapStETHForETH(stETHToSwap);
        console.log("ETH Received:", ethReceived);
        
        // Step 5: Distribute remaining stETH evenly across wallets
        uint256 remainingStETH = initialStETHBalance - stETHToSwap;
        uint256 stETHPerWallet = remainingStETH / numWallets;
        console.log("\n=== Distributing stETH ===");
        console.log("Distributing stETH:", remainingStETH);
        console.log("Across wallets:", numWallets);
        console.log("Per wallet:", stETHPerWallet);
        
        distributeStETH(stETHPerWallet);
        
        // Step 6: Distribute ETH for gas to each wallet
        uint256 ethPerWallet = (ethReceived * 80) / 100 / numWallets; // Use 80% for gas distribution
        console.log("\n=== Distributing ETH for Gas ===");
        console.log("Distributing ETH per wallet:", ethPerWallet);
        
        distributeETH(ethPerWallet);
        
        // Step 7: Perform complex mixing operations
        console.log("\n=== Starting Mixing Operations ===");
        performMixingOperations();
        
        // Step 8: Swap stETH on different protocols
        console.log("\n=== Swapping stETH on Different Protocols ===");
        swapStETHOnMultipleProtocols();
        
        // Step 9: Bridge operations (optional - for cross-chain mixing)
        console.log("\n=== Bridge Operations (Optional) ===");
        // performBridgeOperations(); // Uncomment if bridges are needed
        
        // Step 10: Final mixing round with swapped tokens
        console.log("\n=== Final Mixing Round ===");
        performFinalMixingRound();
        
        // Step 11: Generate operation map
        console.log("\n=== Generating Operation Map ===");
        generateOperationMap();
        
        console.log("\n=== Coin Mixer Complete ===");
    }
    
    function generateWallets(uint256 count) internal {
        for (uint256 i = 0; i < count; i++) {
            string memory label = string(abi.encodePacked("MixerWallet_", vm.toString(i)));
            VmSafe.Wallet memory wallet = vm.createWallet(label);
            
            WalletInfo storage walletInfo;
            // Create new storage slot
            wallets.push();
            walletInfo = wallets[wallets.length - 1];
            walletInfo.wallet = wallet.addr;
            walletInfo.privateKey = wallet.privateKey;
            
            console.log("Generated Wallet:");
            console.log(wallet.addr);
        }
        console.log("Total wallets generated:", wallets.length);
    }
    
    function savePrivateKeys() internal {
        string memory filename = "out/mixer_wallet_keys.txt";
        string memory header = "=== COIN MIXER WALLET PRIVATE KEYS ===\n";
        header = string(abi.encodePacked(header, "Main Wallet: ", vm.toString(mainWallet), "\n"));
        header = string(abi.encodePacked(header, "Main Wallet Private Key: ", vm.toString(mainWalletPrivateKey), "\n\n"));
        
        vm.writeFile(filename, header);
        
        for (uint256 i = 0; i < wallets.length; i++) {
            string memory line = string(abi.encodePacked(
                "Wallet ", vm.toString(i), ":\n",
                "  Address: ", vm.toString(wallets[i].wallet), "\n",
                "  Private Key: ", vm.toString(wallets[i].privateKey), "\n\n"
            ));
            vm.writeFile(filename, string(abi.encodePacked(vm.readFile(filename), line)));
        }
        
        console.log("Private keys saved to:", filename);
    }
    
    function swapStETHForETH(uint256 amount) internal returns (uint256) {
        IERC20 stETH = IERC20(STETH);
        
        // Use Uniswap V2 for initial swap
        vm.startBroadcast(mainWalletPrivateKey);
        
        stETH.approve(UNISWAP_V2_ROUTER, amount);
        
        address[] memory path = new address[](2);
        path[0] = STETH;
        path[1] = WETH;
        
        uint256[] memory amounts = IUniswapV2Router(UNISWAP_V2_ROUTER).swapExactTokensForETH(
            amount,
            0, // Accept any amount of ETH
            path,
            mainWallet,
            block.timestamp + 300
        );
        
        uint256 ethAmount = amounts[amounts.length - 1];
        
        // Unwrap WETH to ETH
        IWETH weth = IWETH(WETH);
        weth.withdraw(ethAmount);
        
        vm.stopBroadcast();
        
        // Record operation
        recordOperation(
            mainWallet,
            mainWallet,
            STETH,
            amount,
            "swap",
            UNISWAP_V2_ROUTER,
            keccak256(abi.encodePacked(block.timestamp, mainWallet))
        );
        
        return ethAmount;
    }
    
    function distributeStETH(uint256 amountPerWallet) internal {
        IERC20 stETH = IERC20(STETH);
        
        vm.startBroadcast(mainWalletPrivateKey);
        
        for (uint256 i = 0; i < wallets.length; i++) {
            stETH.transfer(wallets[i].wallet, amountPerWallet);
            wallets[i].stETHBalance = amountPerWallet;
            
            recordOperation(
                mainWallet,
                wallets[i].wallet,
                STETH,
                amountPerWallet,
                "transfer",
                address(0),
                keccak256(abi.encodePacked(block.timestamp, i))
            );
        }
        
        vm.stopBroadcast();
    }
    
    function distributeETH(uint256 amountPerWallet) internal {
        vm.startBroadcast(mainWalletPrivateKey);
        
        for (uint256 i = 0; i < wallets.length; i++) {
            (bool success, ) = payable(wallets[i].wallet).call{value: amountPerWallet}("");
            require(success, "ETH transfer failed");
            wallets[i].ethBalance = amountPerWallet;
        }
        
        vm.stopBroadcast();
    }
    
    function performMixingOperations() internal {
        // Complex mixing algorithm with multiple rounds and patterns
        uint256 numRounds = 7;
        
        for (uint256 round = 0; round < numRounds; round++) {
            console.log("Mixing Round:", round + 1);
            
            // Randomize wallet order using block hash
            uint256 seed = uint256(keccak256(abi.encodePacked(block.timestamp, round, block.number)));
            
            // Pattern 1: Circular transfers with varying amounts
            for (uint256 i = 0; i < wallets.length; i++) {
                uint256 nextIndex = (i + 1) % wallets.length;
                
                if (wallets[i].stETHBalance > 0.001 ether) {
                    // Vary transfer amount based on round
                    uint256 divisor = 3 + (round % 3); // 3, 4, or 5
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
            
            // Pattern 2: Random cross-wallet transfers with seed-based selection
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
            
            // Pattern 3: Split and merge pattern (split into 2, then merge back)
            if (round % 2 == 0) {
                for (uint256 i = 0; i < wallets.length / 3; i++) {
                    uint256 walletIndex = (i * 3) % wallets.length;
                    uint256 splitIndex1 = (walletIndex + 1) % wallets.length;
                    uint256 splitIndex2 = (walletIndex + 2) % wallets.length;
                    
                    if (wallets[walletIndex].stETHBalance > 0.002 ether) {
                        uint256 splitAmount = wallets[walletIndex].stETHBalance / 2;
                        
                        // Split to two wallets
                        vm.startBroadcast(wallets[walletIndex].privateKey);
                        IERC20 stETH = IERC20(STETH);
                        stETH.transfer(wallets[splitIndex1].wallet, splitAmount / 2);
                        stETH.transfer(wallets[splitIndex2].wallet, splitAmount / 2);
                        vm.stopBroadcast();
                        
                        wallets[walletIndex].stETHBalance -= splitAmount;
                        wallets[splitIndex1].stETHBalance += splitAmount / 2;
                        wallets[splitIndex2].stETHBalance += splitAmount / 2;
                        
                        recordOperation(
                            wallets[walletIndex].wallet,
                            wallets[splitIndex1].wallet,
                            STETH,
                            splitAmount / 2,
                            "transfer",
                            address(0),
                            keccak256(abi.encodePacked(block.timestamp, round, walletIndex, "split1"))
                        );
                        
                        recordOperation(
                            wallets[walletIndex].wallet,
                            wallets[splitIndex2].wallet,
                            STETH,
                            splitAmount / 2,
                            "transfer",
                            address(0),
                            keccak256(abi.encodePacked(block.timestamp, round, walletIndex, "split2"))
                        );
                    }
                }
            } else {
                // Merge pattern - combine from multiple wallets
                for (uint256 i = 0; i < wallets.length / 4; i++) {
                    uint256 mergeIndex = (i * 4) % wallets.length;
                    uint256 source1 = (mergeIndex + 1) % wallets.length;
                    uint256 source2 = (mergeIndex + 2) % wallets.length;
                    
                    if (wallets[source1].stETHBalance > 0.001 ether && wallets[source2].stETHBalance > 0.001 ether) {
                        uint256 amount1 = wallets[source1].stETHBalance / 2;
                        uint256 amount2 = wallets[source2].stETHBalance / 2;
                        
                        vm.startBroadcast(wallets[source1].privateKey);
                        IERC20 stETH = IERC20(STETH);
                        stETH.transfer(wallets[mergeIndex].wallet, amount1);
                        vm.stopBroadcast();
                        
                        vm.startBroadcast(wallets[source2].privateKey);
                        stETH.transfer(wallets[mergeIndex].wallet, amount2);
                        vm.stopBroadcast();
                        
                        wallets[source1].stETHBalance -= amount1;
                        wallets[source2].stETHBalance -= amount2;
                        wallets[mergeIndex].stETHBalance += amount1 + amount2;
                        
                        recordOperation(
                            wallets[source1].wallet,
                            wallets[mergeIndex].wallet,
                            STETH,
                            amount1,
                            "transfer",
                            address(0),
                            keccak256(abi.encodePacked(block.timestamp, round, source1, "merge"))
                        );
                        
                        recordOperation(
                            wallets[source2].wallet,
                            wallets[mergeIndex].wallet,
                            STETH,
                            amount2,
                            "transfer",
                            address(0),
                            keccak256(abi.encodePacked(block.timestamp, round, source2, "merge"))
                        );
                    }
                }
            }
            
            // Pattern 4: Chain transfers (A->B->C->D)
            if (round % 3 == 0) {
                for (uint256 i = 0; i < wallets.length / 5; i++) {
                    uint256 startIndex = (i * 5) % wallets.length;
                    uint256 chainLength = 4;
                    
                    uint256 currentAmount = wallets[startIndex].stETHBalance / 3;
                    if (currentAmount < 0.001 ether) continue;
                    
                    for (uint256 j = 0; j < chainLength; j++) {
                        uint256 fromIdx = (startIndex + j) % wallets.length;
                        uint256 toIdx = (startIndex + j + 1) % wallets.length;
                        
                        if (j == 0) {
                            vm.startBroadcast(wallets[fromIdx].privateKey);
                            IERC20 stETH = IERC20(STETH);
                            stETH.transfer(wallets[toIdx].wallet, currentAmount);
                            vm.stopBroadcast();
                            
                            wallets[fromIdx].stETHBalance -= currentAmount;
                            wallets[toIdx].stETHBalance += currentAmount;
                        } else {
                            // Continue chain with smaller amounts
                            uint256 chainAmount = currentAmount / (j + 1);
                            if (wallets[fromIdx].stETHBalance >= chainAmount) {
                                vm.startBroadcast(wallets[fromIdx].privateKey);
                                IERC20 stETH = IERC20(STETH);
                                stETH.transfer(wallets[toIdx].wallet, chainAmount);
                                vm.stopBroadcast();
                                
                                wallets[fromIdx].stETHBalance -= chainAmount;
                                wallets[toIdx].stETHBalance += chainAmount;
                                currentAmount = chainAmount;
                            }
                        }
                        
                        recordOperation(
                            wallets[fromIdx].wallet,
                            wallets[toIdx].wallet,
                            STETH,
                            j == 0 ? currentAmount : currentAmount / (j + 1),
                            "transfer",
                            address(0),
                            keccak256(abi.encodePacked(block.timestamp, round, i, j, "chain"))
                        );
                    }
                }
            }
        }
    }
    
    function swapStETHOnMultipleProtocols() internal {
        // Distribute swaps across different DEXes
        address[] memory dexes = new address[](2);
        dexes[0] = UNISWAP_V2_ROUTER;
        dexes[1] = SUSHISWAP_ROUTER;
        
        uint256 swapCount = 0;
        for (uint256 i = 0; i < wallets.length && swapCount < decentralizedTokens.length; i++) {
            if (wallets[i].stETHBalance > 0.01 ether) { // Minimum threshold
                address targetToken = decentralizedTokens[swapCount % decentralizedTokens.length];
                uint256 swapAmount = wallets[i].stETHBalance / 2; // Swap half
                address dex = dexes[swapCount % dexes.length];
                
                performSwap(wallets[i], STETH, targetToken, swapAmount, dex);
                swapCount++;
            }
        }
    }
    
    function performFinalMixingRound() internal {
        // Mix the swapped tokens across wallets
        for (uint256 i = 0; i < decentralizedTokens.length; i++) {
            address token = decentralizedTokens[i];
            
            // Find wallets with this token
            address[] memory holders = new address[](wallets.length);
            uint256 holderCount = 0;
            
            for (uint256 j = 0; j < wallets.length; j++) {
                if (walletTokenBalances[wallets[j].wallet][token] > 0) {
                    holders[holderCount] = wallets[j].wallet;
                    holderCount++;
                }
            }
            
            // Perform cross-wallet transfers of swapped tokens
            for (uint256 j = 0; j < holderCount && j < wallets.length / 2; j++) {
                uint256 fromIdx = uint256(keccak256(abi.encodePacked(block.timestamp, i, j))) % holderCount;
                uint256 toIdx = uint256(keccak256(abi.encodePacked(block.timestamp, i, j + 100))) % wallets.length;
                
                address fromWallet = holders[fromIdx];
                address toWallet = wallets[toIdx].wallet;
                
                if (fromWallet != toWallet) {
                    uint256 balance = walletTokenBalances[fromWallet][token];
                    if (balance > 0) {
                        uint256 transferAmount = balance / 3;
                        
                        // Find private key for fromWallet
                        uint256 fromPrivateKey = 0;
                        for (uint256 k = 0; k < wallets.length; k++) {
                            if (wallets[k].wallet == fromWallet) {
                                fromPrivateKey = wallets[k].privateKey;
                                break;
                            }
                        }
                        
                        if (fromPrivateKey > 0) {
                            vm.startBroadcast(fromPrivateKey);
                            IERC20(token).transfer(toWallet, transferAmount);
                            vm.stopBroadcast();
                            
                            walletTokenBalances[fromWallet][token] -= transferAmount;
                            walletTokenBalances[toWallet][token] += transferAmount;
                            
                            recordOperation(
                                fromWallet,
                                toWallet,
                                token,
                                transferAmount,
                                "transfer",
                                address(0),
                                keccak256(abi.encodePacked(block.timestamp, i, j, "final_mix"))
                            );
                        }
                    }
                }
            }
        }
    }
    
    function performSwap(
        WalletInfo storage wallet,
        address tokenIn,
        address tokenOut,
        uint256 amountIn,
        address dex
    ) internal {
        vm.startBroadcast(wallet.privateKey);
        
        IERC20 token = IERC20(tokenIn);
        token.approve(dex, amountIn);
        
        if (dex == UNISWAP_V2_ROUTER || dex == SUSHISWAP_ROUTER) {
            address[] memory path = new address[](2);
            path[0] = tokenIn;
            path[1] = tokenOut;
            
            try IUniswapV2Router(dex).swapExactTokensForTokens(
                amountIn,
                0,
                path,
                wallet.wallet,
                block.timestamp + 300
            ) {
                uint256 balanceOut = IERC20(tokenOut).balanceOf(wallet.wallet);
                walletTokenBalances[wallet.wallet][tokenOut] = balanceOut;
                wallet.stETHBalance -= amountIn;
                
                recordOperation(
                    wallet.wallet,
                    wallet.wallet,
                    tokenIn,
                    amountIn,
                    "swap",
                    dex,
                    keccak256(abi.encodePacked(block.timestamp, wallet.wallet))
                );
            } catch {
                console.log("Swap failed for wallet:", wallet.wallet);
            }
        }
        
        vm.stopBroadcast();
    }
    
    function recordOperation(
        address from,
        address to,
        address token,
        uint256 amount,
        string memory opType,
        address dexOrBridge,
        bytes32 txHash
    ) internal {
        MixOperation memory op = MixOperation({
            timestamp: block.timestamp,
            fromWallet: from,
            toWallet: to,
            token: token,
            amount: amount,
            operationType: opType,
            dexOrBridge: dexOrBridge,
            txHash: txHash
        });
        
        mixOperations.push(op);
        walletTransferHistory[from].push(to);
        walletTokenHistory[from][token] += amount;
    }
    
    function generateOperationMap() internal {
        string memory filename = "out/mixer_operation_map.txt";
        string memory header = "=== COIN MIXER OPERATION MAP ===\n\n";
        header = string(abi.encodePacked(header, "Total Operations: ", vm.toString(mixOperations.length), "\n\n"));
        
        vm.writeFile(filename, header);
        
        for (uint256 i = 0; i < mixOperations.length; i++) {
            MixOperation memory op = mixOperations[i];
            
            string memory line = string(abi.encodePacked(
                "Operation ", vm.toString(i), ":\n",
                "  Timestamp: ", vm.toString(op.timestamp), "\n",
                "  Type: ", op.operationType, "\n",
                "  From: ", vm.toString(op.fromWallet), "\n",
                "  To: ", vm.toString(op.toWallet), "\n",
                "  Token: ", vm.toString(op.token), "\n",
                "  Amount: ", vm.toString(op.amount), "\n",
                "  DEX/Bridge: ", vm.toString(op.dexOrBridge), "\n",
                "  TX Hash: ", vm.toString(uint256(op.txHash)), "\n\n"
            ));
            
            vm.writeFile(filename, string(abi.encodePacked(vm.readFile(filename), line)));
        }
        
        // Add wallet summary
        string memory walletSummary = "\n=== WALLET SUMMARY ===\n\n";
        for (uint256 i = 0; i < wallets.length; i++) {
            walletSummary = string(abi.encodePacked(
                walletSummary,
                "Wallet ", vm.toString(i), " (", vm.toString(wallets[i].wallet), "):\n",
                "  stETH Balance: ", vm.toString(wallets[i].stETHBalance), "\n",
                "  ETH Balance: ", vm.toString(wallets[i].ethBalance), "\n"
            ));
            
            // Add token balances
            for (uint256 j = 0; j < decentralizedTokens.length; j++) {
                uint256 balance = walletTokenBalances[wallets[i].wallet][decentralizedTokens[j]];
                if (balance > 0) {
                    walletSummary = string(abi.encodePacked(
                        walletSummary,
                        "  ", vm.toString(decentralizedTokens[j]), ": ",
                        vm.toString(balance), "\n"
                    ));
                }
            }
            walletSummary = string(abi.encodePacked(walletSummary, "\n"));
        }
        
        vm.writeFile(filename, string(abi.encodePacked(vm.readFile(filename), walletSummary)));
        
        console.log("Operation map saved to:", filename);
    }
}

// Interfaces
interface IERC20 {
    function transfer(address to, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function approve(address spender, uint256 amount) external returns (bool);
    function balanceOf(address account) external view returns (uint256);
}

interface IWETH {
    function deposit() external payable;
    function withdraw(uint256 amount) external;
}

interface IUniswapV2Router {
    function swapExactTokensForETH(
        uint256 amountIn,
        uint256 amountOutMin,
        address[] calldata path,
        address to,
        uint256 deadline
    ) external returns (uint256[] memory amounts);
    
    function swapExactTokensForTokens(
        uint256 amountIn,
        uint256 amountOutMin,
        address[] calldata path,
        address to,
        uint256 deadline
    ) external returns (uint256[] memory amounts);
}





