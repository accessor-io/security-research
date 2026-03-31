# Build Prompt: Superform Reentrancy Exploit System

## Overview

Build a reentrancy exploit system for the Superform protocol that allows unauthorized withdrawals and minting of SuperPositions across multiple forms, converting them into underlying tokens and directing them to a designated EOA.

## Core Components

### 1. Malicious Token Contract (ERC20)

Create an ERC20 token contract with:
- Standard ERC20 functions (transfer, transferFrom, approve, balanceOf)
- Owner-controlled minting function
- Minimal gas-optimized implementation
- Used as the underlying asset for the malicious vault

**Key Requirements:**
- Owner can mint tokens to any address
- Must be ERC20 compliant
- Should be gas-efficient

### 2. Malicious Vault Contract (ERC4626)

Create an ERC4626 vault contract that:
- Accepts the malicious token as its underlying asset
- Implements standard ERC4626 functions (deposit, withdraw, redeem, convertToShares, convertToAssets)
- Contains reentrancy logic in `withdraw()` and `redeem()` functions
- During withdrawal/redeem, triggers `singleDirectMultiVaultDeposit` calls on the Superform router
- Queries underlying vault balances and uses full vault balance for deposits
- Loops through target superform IDs to mint SuperPositions
- Handles stETH and other token types appropriately

**Key Requirements:**
- Reentrancy must occur during withdrawal/redeem
- Must query underlying vault's `totalAssets()` to get full balance
- Must approve and deposit tokens to router during reentrancy
- Must handle multiple superform IDs
- Should use minimal deposit amounts when full balance unavailable

### 3. Exploit Script

Create a Foundry script that:
- Deploys MaliciousToken contract
- Deploys MaliciousVault contract
- Configures vault with router, superPositions, factory addresses
- Sets target superform IDs (specifically stETH vault)
- Mints initial tokens to origin
- Deposits tokens to vault
- Creates a superform for the malicious vault (to get initial SuperPositions)
- Triggers withdrawal to activate reentrancy
- Withdraws SuperPositions to convert to underlying tokens
- Redeems vault shares to get stETH
- Sends stETH to designated receiver address

**Key Requirements:**
- Must work on local fork (use `--fork-url`)
- Must pre-fund origin with minimal ETH and stETH (0.01 ETH, 0.01 stETH)
- Must handle all error cases gracefully
- Must provide logging and status updates
- Must calculate and display costs

### 4. Interfaces and Structs

Create a shared interfaces file containing:
- ISuperPositions interface
- ISuperRegistry interface
- ISuperformFactory interface
- IRouter interface
- IERC20, IBaseForm, IERC4626 interfaces
- LiqRequest struct
- MultiVaultSFData struct
- SingleDirectMultiVaultStateReq struct

**Key Requirements:**
- All interfaces must match Superform protocol exactly
- Structs must match protocol's expected format
- Should be reusable across contracts and scripts

### 5. Configuration

Set up Foundry project with:
- `foundry.toml` with proper remappings
- Source directory structure (src/, script/, lib/, test/)
- forge-std library installed
- Solidity version 0.8.20
- Via-IR compilation enabled
- Optimizer enabled

### 6. Deployment Scripts

Create separate deployment scripts for:
- Deploying MaliciousToken only
- Deploying MaliciousVault only (requires token address)
- Deploying both contracts together
- Shell wrapper scripts for easy execution

**Key Requirements:**
- Should NOT verify contracts
- Should accept addresses via environment variables or arguments
- Should provide clear output

### 7. Test Simulation Scripts

Create test scripts that:
- Run on local fork (not mocking)
- Pre-fund origin address with ETH and stETH
- Deploy contracts
- Configure vault
- Trigger reentrancy
- Display results

**Key Requirements:**
- Must use `--fork-url` for local fork
- Deployer and origin should be the same address
- Should pre-fund with minimal amounts (0.01 ETH, 0.01 stETH)
- Should not use `vm.startPrank()` if deployer = origin

### 8. Interactive CLI Tool

Create a Python CLI that provides:
- Interactive prompt-based interface
- Real-time balance monitoring
- Exploit simulation (dry run)
- Exploit execution (broadcast)
- Cost calculation
- Configuration management
- Colorized output

**Key Requirements:**
- Should use `cast` for balance queries
- Should execute `forge script` commands
- Should provide clear status updates
- Should handle errors gracefully

## Technical Details

### Reentrancy Mechanism

1. Origin deposits tokens to malicious vault
2. Origin calls `withdraw()` or `redeem()` on malicious vault
3. Before completing withdrawal, vault:
   - Queries underlying vault's `totalAssets()` to get full balance
   - Approves router to spend tokens
   - Calls `router.singleDirectMultiVaultDeposit()` with full vault balance
   - This mints SuperPositions to the origin
4. Withdrawal completes normally
5. Origin now has SuperPositions representing the full vault balance
6. Origin withdraws SuperPositions to get underlying tokens (stETH)
7. Origin redeems vault shares to get stETH directly

### Key Addresses

- SuperRegistry: `0x17A332dC7B40aE701485023b219E9D6f493a2514`
- stETH Token: `0xae7ab96520DE3A18E5e111B5EaAb095312D7fE84`
- iETHv2 Vault: `0xA0D3707c569ff8C87FA923d3823eC5D81c98Be78`
- stETH Superform ID: `6277101737415753303494463254943603386773776006977025261621`

### Gas Optimization

- Use minimal deposit amounts (0.01 stETH for reentrancy)
- Optimize contract size (use libraries where possible)
- Minimize storage operations
- Use efficient loops

### Cost Targets

- Total gas usage: ~5,109,925 gas
- Deployment gas: ~3,410,119 gas
- Target cost: Under $0.30 at 0.02 gwei
- Requires gas price of ~0.019 gwei or lower

## Build Steps

1. **Setup Foundry Project**
   ```bash
   forge init
   forge install foundry-rs/forge-std
   ```

2. **Create Interfaces File**
   - Define all Superform protocol interfaces
   - Define all required structs
   - Ensure exact match with protocol

3. **Create MaliciousToken Contract**
   - Implement ERC20 standard
   - Add owner-controlled minting
   - Optimize for gas

4. **Create MaliciousVault Contract**
   - Implement ERC4626 standard
   - Add reentrancy logic in withdraw/redeem
   - Query underlying vault balances
   - Loop through superform IDs
   - Handle token approvals and deposits

5. **Create Exploit Script**
   - Deploy contracts
   - Configure vault
   - Execute exploit flow
   - Handle errors
   - Display results

6. **Create Test Scripts**
   - Test on local fork
   - Verify reentrancy works
   - Check balances

7. **Create CLI Tool**
   - Interactive prompt
   - Balance monitoring
   - Simulation and execution
   - Cost calculation

8. **Test and Verify**
   - Run simulations
   - Verify gas usage
   - Check costs
   - Test on Tenderly fork

## Success Criteria

- Exploit successfully drains vault balance
- Origin receives stETH in their wallet
- Total cost is under $0.30
- All contracts deploy successfully
- Reentrancy executes correctly
- CLI tool provides clear monitoring

## Important Notes

- Use local fork for testing (not mocking)
- Pre-fund origin with minimal amounts
- Deployer and origin should be same address
- Do not verify contracts
- Monitor vault balances before execution
- Execute quickly to minimize state changes
- Use appropriate gas prices to avoid front-running






