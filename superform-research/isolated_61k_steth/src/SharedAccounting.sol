// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

/**
 * @title SharedAccounting
 * @notice Shared accounting storage for multiple ERC4626 vaults
 */
contract SharedAccounting {
    // Shared state across all vaults
    uint256 public totalAssets;
    uint256 public totalSupply;
    mapping(address => uint256) public balanceOf;
    
    // Only vaults can modify accounting
    mapping(address => bool) public authorizedVaults;
    address public owner;
    
    constructor() {
        owner = msg.sender;
    }
    
    function authorizeVault(address vault) external {
        require(msg.sender == owner, "Not owner");
        authorizedVaults[vault] = true;
    }
    
    function revokeVault(address vault) external {
        require(msg.sender == owner, "Not owner");
        authorizedVaults[vault] = false;
    }
    
    modifier onlyVault() {
        require(authorizedVaults[msg.sender], "Not authorized vault");
        _;
    }
    
    function addAssets(uint256 amount) external onlyVault {
        totalAssets += amount;
    }
    
    function removeAssets(uint256 amount) external onlyVault {
        require(totalAssets >= amount, "Insufficient assets");
        totalAssets -= amount;
    }
    
    function addSupply(uint256 amount) external onlyVault {
        totalSupply += amount;
    }
    
    function removeSupply(uint256 amount) external onlyVault {
        require(totalSupply >= amount, "Insufficient supply");
        totalSupply -= amount;
    }
    
    function addBalance(address account, uint256 amount) external onlyVault {
        balanceOf[account] += amount;
    }
    
    function removeBalance(address account, uint256 amount) external onlyVault {
        require(balanceOf[account] >= amount, "Insufficient balance");
        balanceOf[account] -= amount;
    }
    
    function transferBalance(address from, address to, uint256 amount) external onlyVault {
        require(balanceOf[from] >= amount, "Insufficient balance");
        balanceOf[from] -= amount;
        balanceOf[to] += amount;
    }
}






