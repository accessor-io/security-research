# WARP.md

This file provides guidance to WARP (warp.dev) when working with code in this repository.

## Project Overview

This repository contains a Superform protocol security research project focused on a reentrancy vulnerability exploit. The main implementation includes both a standard exploit and a flash loan-based proof of concept (PoC).

**Primary Focus**: Flash loan looping strategy to drain vulnerable vaults through reentrancy during withdrawal operations.

## Architecture

### Core Components

1. **Flash Loan Exploit** (`testnet_exploit/`)
   - Main exploit using Aave flash loans (1000 WETH)
   - Looping strategy to drain vaults iteratively
   - Contracts: `FlashLoanLoopExploit.sol` (orchestrator), `MaliciousToken.sol`, `MaliciousVault.sol`
   - Entry point: `testnet_exploit/script/FlashLoanLoopExploit.s.sol`

2. **Standard Exploit** (`script/FullExploitChain.s.sol`)
   - Direct attack without flash loans
   - Used for testing and comparison
   - Uses Anvil local forks for testing

3. **Analysis Tools** (Python scripts)
   - `exploit_cli.py`: Interactive CLI for monitoring and execution
   - `analyze_mev_risk.py`: MEV/front-running risk analysis
   - `verify_reentrancy.py`: Bytecode reentrancy verification

4. **Superform Source** (`superform_repo/`)
   - Cloned Superform protocol source for reference
   - Used for understanding contract interactions

### Exploit Mechanism

The reentrancy vulnerability exists in `singleDirectMultiVaultWithdraw`:
1. Deploy malicious ERC20 token and ERC4626 vault
2. Create Superform with malicious vault
3. Trigger withdrawal that calls vault's `redeem()`
4. During `redeem()`, reenter and deposit to mint SuperPositions
5. Loop: withdraw SuperPositions → get stETH → reenter for more SuperPositions
6. Convert vault shares (iETHv2) to stETH

**Flash Loan Strategy**: Use 1000 WETH flash loan from Aave, loop 25-30 times to drain 20,000+ stETH, repay loan + premium (0.9 WETH), keep profit.

## Development Commands

### Foundry/Solidity

**Build**:
```bash
forge build --via-ir
```
Note: `--via-ir` flag is required for optimization (specified in foundry.toml).

**Run Flash Loan Exploit** (Tenderly fork):
```bash
cd testnet_exploit
forge script script/FlashLoanLoopExploit.s.sol:FlashLoanLoopExploitScript \
  --rpc-url $TENDERLY_RPC_URL \
  --via-ir \
  --sender 0x8831a70Fc761D23e7d7B1ED147e7A7FE1A0a90E0 \
  --unlocked \
  --broadcast
```

**Run Standard Exploit** (Local Anvil fork):
```bash
./run_local_fork.sh
```
This starts Anvil, forks mainnet, and executes `script/FullExploitChain.s.sol`.

**Quick Setup** (Tenderly):
```bash
source tenderly_config.sh  # Update TENDERLY_RPC_URL first
./quick_setup.sh
```
Deploys malicious vault and extracts address.

**Deploy Contracts**:
```bash
# Token only
cd testnet_exploit
./deploy_token.sh testnet $TESTNET_RPC_URL

# Vault only (requires token address)
./deploy_vault.sh <TOKEN_ADDRESS> testnet $TESTNET_RPC_URL

# Both together
./deploy_both.sh testnet $TESTNET_RPC_URL
```

### Testing

**Run Foundry Tests**:
```bash
forge test -vvv
```

**Test Deployment**:
```bash
cd testnet_exploit
./test_deployment.sh
```

**Dry Run Simulation**:
```bash
cd testnet_exploit
./test_dry_run.sh
```

**Full Simulation** (Anvil):
```bash
cd testnet_exploit
./simulate_anvil.sh
```

### Python Tools

**Interactive Exploit CLI**:
```bash
python3 exploit_cli.py
```
Commands: `status`, `monitor`, `simulate`, `execute`, `cost`, `config`.

**MEV Risk Analysis**:
```bash
export ALCHEMY_API_KEY=your_key
python3 analyze_mev_risk.py
```

**Reentrancy Verification**:
```bash
python3 verify_reentrancy.py
```

## Configuration Files

- **`foundry.toml`**: Solidity 0.8.20, optimizer enabled, via_ir required
- **`tenderly_config.sh`**: Tenderly RPC URL, contract addresses, authorized accounts
- **`testnet_exploit/foundry.toml`**: Separate config for testnet exploit (via_ir enabled)
- **`config.json`**: Trading bot config (legacy, not primary focus)

## Key Addresses (Mainnet)

```solidity
TARGET_ROUTER = 0xF7DE3c70F2db39a188A81052d2f3C8e3e217822a
SUPER_REGISTRY = 0x17A332dC7B40aE701485023b219E9D6f493a2514
SUPERFORM_FACTORY = 0xD85ec15A9F814D6173bF1a89273bFB3964aAdaEC
AUTHORIZED_ACCOUNT = 0xC417496D46eD390514cEABE2297ec6d65Df214a4
iETHv2_VAULT = 0xA0D3707c569ff8C87FA923d3823eC5D81c98Be78
AAVE_POOL = 0x87870Bca3F3fD6335C3F4ce8392D69350B4fA4E2
WETH = 0xC02aaA39b223FE8D0A0e5C4F27eAD9083C756Cc2
STETH = 0xae7ab96520DE3A18E5e111B5EaAb095312D7fE84
CURVE_STETH_POOL = 0xDC24316b9AE028F1497c275EB9192a3Ea0f67022
```

## Flash Loan Origin Credentials

**Address**: `0x8831a70Fc761D23e7d7B1ED147e7A7FE1A0a90E0`
**Private Key**: Hardcoded in `FlashLoanLoopExploit.s.sol` (line 15)

## Gas & Cost Estimates

**Flash Loan Strategy**:
- Flash loan premium: 0.9 WETH (0.09% of 1000 WETH)
- Swap fees: ~6 WETH (WETH↔stETH on Curve)
- Gas per loop: ~1.05M gas
- Max loops: 25-30 (within 30M gas limit)
- Total gas: ~29M gas (~0.1 WETH at 20 gwei)
- **Total cost: ~7 WETH**
- **Expected profit: 18,000+ WETH** (drain 20,000 stETH minus costs)

## Important Notes

1. **Always use `--via-ir` flag** with forge commands (optimizer requirement)
2. **Anvil fork management**: `run_local_fork.sh` reuses existing Anvil if responsive (port 8545)
3. **Tenderly forks**: Update `tenderly_config.sh` after creating new fork
4. **Private keys**: Flash loan exploit has hardcoded keys for testing only
5. **Output directories**: Test results saved to `test_results/<timestamp>_<script>/`
6. **SuperformId format**: 256-bit packed value (address + formId + chainId)
7. **stETH handling**: Exploit keeps stETH (no Lido queue delay), can swap on DEXs
8. **Loop termination**: Stops at gas limit (3M), max loops (30), or no progress

## Debugging

**Check Tenderly transaction**:
```bash
./check_tenderly_transaction.sh <TX_HASH>
```

**View Anvil logs**:
```bash
tail -f /tmp/anvil.log
```

**Kill Anvil**:
```bash
pkill -f 'anvil.*fork'
# Or: kill $(lsof -ti:8545)
```

**Check fork state**:
```bash
cast block-number --rpc-url http://localhost:8545
cast balance <ADDRESS> --rpc-url http://localhost:8545
```

## Documentation

Key reference files:
- `testnet_exploit/FLASH_LOAN_LOOP_README.md`: Complete flash loan strategy guide
- `testnet_exploit/FLASH_LOAN_UPDATES.md`: Latest changes to flash loan exploit
- `testnet_exploit/SIMULATION_GUIDE.md`: Step-by-step simulation instructions
- `CONTRACT_ANALYSIS_SUMMARY.md`: Superform contract analysis
- `FINAL_SECURITY_AUDIT_REPORT.md`: Security audit findings
- `README_CLI.md`: Interactive CLI usage
- `README_MEV_ANALYSIS.md`: MEV risk analysis guide
- `TENDERLY_SETUP.md`: Tenderly fork setup guide