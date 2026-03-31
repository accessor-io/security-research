# One-File Complete Setup Script

## Overview

`run_complete_exploit.sh` is a **single, self-contained script** that does **EVERYTHING** needed to run the Superform reentrancy vulnerability PoC.

## What It Does (8 Steps - All in One File)

1. **Installs Foundry** (if not installed)
2. **Sets up project** (creates foundry.toml if needed)
3. **Installs all dependencies** (forge-std, OpenZeppelin)
4. **Builds contracts** (with automatic retry)
5. **Starts Anvil fork** (handles existing instances)
6. **Deploys exploit contract** (using forge create)
7. **Sets up and executes exploit** (mints stETH, transfers, enables loop, executes)
8. **Displays results** (transaction hash, gas, callback count)

## Usage

```bash
cd /Users/acc/misc/superform-exploit
./run_complete_exploit.sh
```

That's it! One command does everything.

## What Gets Deployed

The script deploys:
- **MainnetDepositCallbackExploit** contract
  - Constructor args: Router address, SuperPositions address
  - Deployed using `forge create` from within the script

## What Gets Executed

1. **Setup Phase**:
   - Mints 0.01 ETH worth of stETH
   - Transfers stETH to exploit contract
   - Enables unlimited loop mode

2. **Exploit Phase**:
   - Calls `initiateExploit` with 2 wei deposit
   - Triggers reentrancy loop (105+ callbacks)
   - Consumes 11.5M+ gas

## Output

The script displays:
- Exploit contract address
- Transaction hash
- Gas used
- Number of log entries
- Reentrancy callback count
- Full execution output

## Customization

### Custom RPC Endpoint

```bash
export FORK_RPC_URL="https://your-rpc-endpoint"
./run_complete_exploit.sh
```

## Key Features

- **100% Self-Contained**: Everything in one file
- **No Manual Steps**: Fully automated
- **Deploys Contracts**: Uses forge create from script
- **Handles Errors**: Automatic retry and error handling
- **Clean Output**: Color-coded progress indicators

## Files Created During Execution

The script creates temporary files:
- `script/SetupExploit.s.sol` - Setup script (mint, transfer, enable loop)
- `script/InlineExploit.s.sol` - Exploit execution script

These are created inline in the bash script and executed automatically.

## Cleanup

To stop Anvil:
```bash
pkill -f "anvil.*8545"
```

## Complete Automation

This single script provides **complete automation**:
- ✅ No manual Foundry installation
- ✅ No manual dependency installation
- ✅ No manual contract building
- ✅ No manual deployment
- ✅ No manual execution
- ✅ Everything automated in one file

**Just run the script and review the results!**
