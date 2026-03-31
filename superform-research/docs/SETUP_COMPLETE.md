# Complete Setup Script - One Command Setup

## Overview

The `setup_and_run_exploit.sh` script provides **complete automation** for running the Superform reentrancy vulnerability PoC. It handles **everything** - from installing Foundry to executing the exploit.

## What It Does (7 Steps)

1. **Installs Foundry** (if not already installed)
   - Automatically downloads and installs Foundry toolkit
   - Verifies installation of forge, cast, and anvil

2. **Checks for Existing Anvil**
   - Detects if Anvil is already running
   - Optionally kills existing instance

3. **Starts Anvil Fork**
   - Forks Ethereum mainnet at current block
   - Waits for fork to be ready
   - Displays fork block number

4. **Installs All Contract Dependencies**
   - Creates `foundry.toml` if missing (uses existing if present)
   - Installs `forge-std` (required for Script.sol, console.sol)
   - Installs `OpenZeppelin` contracts (if needed)
   - Builds all contracts with automatic retry on errors

5. **Runs Exploit**
   - Deploys exploit contract
   - Sets up initial balances
   - Enables unlimited loop mode
   - Executes reentrancy attack with 2 wei deposit

6. **Verifies Contract Deployment**
   - Checks exploit contract code on-chain
   - Confirms successful deployment

7. **Displays Results**
   - Transaction hash
   - Gas used
   - Callback count (reentrancy iterations)
   - Full exploit output
   - Cleanup instructions

## Usage

```bash
cd /Users/acc/misc/superform-exploit
./setup_and_run_exploit.sh
```

That's it! No manual setup required.

## Customization

### Custom RPC Endpoint

```bash
export FORK_RPC_URL="https://your-rpc-endpoint"
./setup_and_run_exploit.sh
```

### Custom Directory

```bash
export SUPERFORM_EXPLOIT_DIR="/path/to/superform-exploit"
cd "$SUPERFORM_EXPLOIT_DIR"
./setup_and_run_exploit.sh
```

## What Gets Installed

- **Foundry** (if missing): Complete Foundry toolkit
- **forge-std**: Foundry standard library (Script.sol, console.sol, etc.)
- **OpenZeppelin Contracts**: If contracts import OpenZeppelin
- **foundry.toml**: Foundry configuration file

## Expected Output

The script will show:
- Step-by-step progress with colored output
- Exploit contract address
- Transaction hash
- Gas consumption
- Number of reentrancy callbacks triggered
- Full execution logs

## Troubleshooting

### Foundry Installation Fails

If automatic Foundry installation fails:
```bash
curl -L https://foundry.paradigm.xyz | bash
foundryup
```

### Build Fails

The script automatically retries with dependency installation. If it still fails:
1. Check `/tmp/forge_build.log` for errors
2. Manually install dependencies: `./INSTALL_ALL_DEPENDENCIES.sh`
3. Try building: `cd exploit_current && forge build`

### Anvil Won't Start

- Check `/tmp/anvil.log` for errors
- Verify RPC endpoint is accessible
- Try a different RPC endpoint

## Files Created

After running:
- Exploit contract deployed on fork
- Transaction hash available for inspection
- All logs saved to stdout

## Next Steps After Running

1. **View Transaction Receipt**:
   ```bash
   cast receipt <TX_HASH> --rpc-url http://127.0.0.1:8545
   ```

2. **View Execution Trace**:
   ```bash
   cast run <TX_HASH> --rpc-url http://127.0.0.1:8545 --trace-printer | head -100
   ```

3. **Query Contract State**:
   ```bash
   cast call <EXPLOIT_ADDRESS> "exploitAttempts()" --rpc-url http://127.0.0.1:8545
   ```

## Cleanup

To stop Anvil:
```bash
pkill -f "anvil.*8545"
```

Or use the PID shown in script output:
```bash
kill <ANVIL_PID>
```

## Complete Automation

This script provides **100% automation**:
- ✅ No manual dependency installation
- ✅ No manual configuration
- ✅ No manual contract building
- ✅ No manual exploit execution
- ✅ Everything handled automatically

**Just run the script and review the results!**
