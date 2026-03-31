// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "forge-std/Script.sol";
import "forge-std/console.sol";

interface IERC721 {
    function totalSupply() external view returns (uint256);
    function ownerOf(uint256 tokenId) external view returns (address);
    function balanceOf(address owner) external view returns (uint256);
    function tokenOfOwnerByIndex(address owner, uint256 index) external view returns (uint256);
}

interface IERC721Enumerable is IERC721 {
    function tokenByIndex(uint256 index) external view returns (uint256);
}

contract QuerySuperPositionsHolders is Script {
    // Set this after running FindSuperPositions.s.sol
    address constant SUPER_POSITIONS = address(0); // UPDATE THIS
    
    function run() external view {
        require(SUPER_POSITIONS != address(0), "Set SUPER_POSITIONS address first");
        
        console.log("=== Querying SuperPositions Holders ===");
        console.log("Contract:", SUPER_POSITIONS);
        
        // Try standard ERC721
        try IERC721(SUPER_POSITIONS).totalSupply() returns (uint256 supply) {
            console.log("\nTotal Supply:", supply);
            
            // Query all tokens and group by owner
            console.log("\n=== Token Ownership ===");
            uint256 maxTokens = supply > 100 ? 100 : supply; // Limit to 100 for gas
            
            for (uint256 i = 1; i <= maxTokens; i++) {
                try IERC721(SUPER_POSITIONS).ownerOf(i) returns (address owner) {
                    console.log("Token", i, "->", owner);
                } catch {
                    // Token might not exist
                }
            }
        } catch {
            console.log("Not standard ERC721 with totalSupply()");
            
            // Try ERC721Enumerable
            try IERC721Enumerable(SUPER_POSITIONS).totalSupply() returns (uint256 supply) {
                console.log("\nTotal Supply (Enumerable):", supply);
                
                for (uint256 i = 0; i < supply && i < 100; i++) {
                    try IERC721Enumerable(SUPER_POSITIONS).tokenByIndex(i) returns (uint256 tokenId) {
                        address owner = IERC721(SUPER_POSITIONS).ownerOf(tokenId);
                        console.log("Token", tokenId, "->", owner);
                    } catch {}
                }
            } catch {
                console.log("Contract does not support standard queries");
                console.log("You may need to query events or use a subgraph");
            }
        }
    }
}






