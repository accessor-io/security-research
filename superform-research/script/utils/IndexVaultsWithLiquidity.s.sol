// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";

/**
 * @title IndexVaultsWithLiquidity
 * @notice Queries all Superforms and indexes which vaults have underlying assets with substantial balances
 */
interface ISuperformFactory {
    function getSuperformCount() external view returns (uint256);
    function superforms(uint256 index) external view returns (uint256);
    function getSuperform(uint256 superformId) external view returns (address, uint32, uint64);
}

interface IBaseForm {
    function asset() external view returns (address);
    function getVaultAddress() external view returns (address);
}

interface IERC20 {
    function balanceOf(address account) external view returns (uint256);
    function symbol() external view returns (string memory);
    function decimals() external view returns (uint8);
}

contract IndexVaultsWithLiquidity is Script {
    address constant SUPERFORM_FACTORY = 0xD85ec15A9F814D6173bF1a89273bFB3964aAdaEC;
    
    struct VaultInfo {
        uint256 superformId;
        address superform;
        address vault;
        address asset;
        string assetSymbol;
        uint8 assetDecimals;
        uint256 vaultBalance;
        bool hasLiquidity;
    }
    
    function run() external view {
        console.log("=== INDEXING VAULTS WITH LIQUIDITY ===");
        console.log("SuperformFactory:");
        console.log(SUPERFORM_FACTORY);
        console.log("");
        
        ISuperformFactory factory = ISuperformFactory(SUPERFORM_FACTORY);
        
        // Get total count
        uint256 totalCount = factory.getSuperformCount();
        console.log("Total superforms:");
        console.log(totalCount);
        console.log("");
        
        // Minimum balance threshold (10000 USDC or equivalent)
        uint256 minThreshold = 10000000000; // 10000 USDC (6 decimals) = 10000000000
        
        uint256 checked = 0;
        uint256 withLiquidity = 0;
        uint256 maxToCheck = totalCount < 500 ? totalCount : 500; // Check up to 500
        
        console.log("Checking first");
        console.log(maxToCheck);
        console.log("superforms for vault liquidity...");
        console.log("Minimum threshold:");
        console.log(minThreshold);
        console.log("");
        
        // Array to store vaults with liquidity
        VaultInfo[] memory vaultsWithLiquidity = new VaultInfo[](maxToCheck);
        
        for (uint256 i = 0; i < maxToCheck; i++) {
            unchecked {
                checked = i + 1;
            }
            
            try factory.superforms(i) returns (uint256 superformId) {
                try factory.getSuperform(superformId) returns (address superform, uint32, uint64) {
                    // Get vault and asset info
                    address vaultAddr = address(0);
                    address assetAddr = address(0);
                    string memory assetSymbol = "N/A";
                    uint8 assetDecimals = 18;
                    uint256 vaultBalance = 0;
                    
                    try IBaseForm(superform).getVaultAddress() returns (address v) {
                        vaultAddr = v;
                    } catch {}
                    
                    try IBaseForm(superform).asset() returns (address a) {
                        assetAddr = a;
                        
                        // Get asset symbol
                        try IERC20(a).symbol() returns (string memory sym) {
                            assetSymbol = sym;
                        } catch {}
                        
                        // Get asset decimals
                        try IERC20(a).decimals() returns (uint8 dec) {
                            assetDecimals = dec;
                        } catch {}
                        
                        // Check underlying vault balance
                        if (vaultAddr != address(0)) {
                            try IERC20(assetAddr).balanceOf(vaultAddr) returns (uint256 balance) {
                                vaultBalance = balance;
                                
                                // Check if vault has sufficient liquidity
                                // Adjust threshold based on decimals
                                uint256 adjustedThreshold = minThreshold;
                                if (assetDecimals == 6) {
                                    // USDC/USDT - 6 decimals
                                    adjustedThreshold = 10000000000; // 10000 USDC
                                } else if (assetDecimals == 18) {
                                    // WETH/DAI - 18 decimals
                                    adjustedThreshold = 10000000000000000000000; // 10000 tokens
                                } else {
                                    // Other decimals - use base threshold
                                    adjustedThreshold = minThreshold;
                                }
                                
                                if (vaultBalance >= adjustedThreshold) {
                                    vaultsWithLiquidity[withLiquidity] = VaultInfo({
                                        superformId: superformId,
                                        superform: superform,
                                        vault: vaultAddr,
                                        asset: assetAddr,
                                        assetSymbol: assetSymbol,
                                        assetDecimals: assetDecimals,
                                        vaultBalance: vaultBalance,
                                        hasLiquidity: true
                                    });
                                    unchecked {
                                        withLiquidity++;
                                    }
                                    
                                    console.log("=== VAULT WITH LIQUIDITY #");
                                    console.log(withLiquidity);
                                    console.log("Index:");
                                    console.log(i);
                                    console.log("SuperformId:");
                                    console.log(superformId);
                                    console.log("Superform:");
                                    console.log(superform);
                                    console.log("Vault:");
                                    console.log(vaultAddr);
                                    console.log("Asset:");
                                    console.log(assetAddr);
                                    console.log("Asset Symbol:");
                                    console.log(assetSymbol);
                                    console.log("Asset Decimals:");
                                    console.log(assetDecimals);
                                    console.log("Vault Balance:");
                                    console.log(vaultBalance);
                                    console.log("");
                                }
                            } catch {}
                        }
                    } catch {}
                } catch {}
            } catch {}
        }
        
        console.log("");
        console.log("=== INDEX SUMMARY ===");
        console.log("Total superforms checked:");
        console.log(checked);
        console.log("Vaults with sufficient liquidity:");
        console.log(withLiquidity);
        console.log("");
        console.log("=== SUPERFORM IDs WITH LIQUIDITY ===");
        console.log("Use these SuperformIds in your exploit script:");
        console.log("");
        
        for (uint256 j = 0; j < withLiquidity; j++) {
            console.log("SuperformId:");
            console.log(vaultsWithLiquidity[j].superformId);
            console.log("  Asset:");
            console.log(vaultsWithLiquidity[j].assetSymbol);
            console.log("  Balance:");
            console.log(vaultsWithLiquidity[j].vaultBalance);
            console.log("");
        }
        
        console.log("=== END INDEX ===");
    }
}






