# Superform Reentrancy Vulnerability - Setup Guide

## Quick Start

Run the complete setup and exploit script (ONE COMMAND - installs everything):

```bash
cd /Users/acc/misc/superform-exploit
./setup_and_run_exploit.sh
```

This script will automatically:
1. **Install Foundry** (if not installed)
2. **Install all contract dependencies** (forge-std, OpenZeppelin, etc.)
3. **Create foundry.toml** (if missing)
4. **Start a local Anvil fork** of Ethereum mainnet
5. **Build the exploit contracts**
6. **Deploy and execute the exploit**
7. **Display results**

**Everything is automated - no manual setup required!**

## Prerequisites

### Required Tools

1. **Foundry** - Install from https://book.getfoundry.sh/getting-started/installation
   ```bash
   curl -L https://foundry.paradigm.xyz | bash
   foundryup
   ```

2. **Node.js** (optional, for JSON parsing)
   - Used for parsing transaction data
   - Install from https://nodejs.org/

### Required Access

- **Fork RPC URL**: You need access to an Ethereum mainnet RPC endpoint
  - Default: Uses Alchemy demo endpoint (may have rate limits)
  - Set custom: `export FORK_RPC_URL="https://your-rpc-endpoint"`
  - Options:
    - Alchemy: https://www.alchemy.com/
    - Infura: https://www.infura.io/
    - QuickNode: https://www.quicknode.com/
    - Public RPC: https://eth.llamarpc.com (may be slower)

## Manual Setup (Alternative)

If you prefer to run steps manually:

### 1. Start Anvil Fork

```bash
anvil --fork-url https://eth-mainnet.g.alchemy.com/v2/YOUR_KEY --port 8545
```

### 2. Build Contracts

```bash
cd exploit_current
forge build
```

### 3. Run Exploit

```bash
PRIVATE_KEY=0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80 \
forge script script/RunExploitOnFork.s.sol:RunExploitOnFork \
  --rpc-url http://127.0.0.1:8545 \
  --broadcast
```

## What the Exploit Does

1. **Deploys Exploit Contract**: Creates a contract that implements `IERC1155Receiver`
2. **Enables DoS Mode**: Sets unlimited reentrancy loop mode
3. **Deposits 2 wei**: Initiates a minimal deposit to the Router
4. **Triggers Reentrancy**: In the `onERC1155BatchReceived` callback, calls Router again
5. **Creates Loop**: This continues for 100+ iterations until gas/depth limit

## Expected Results

- **105+ callbacks** triggered in single transaction
- **11.5M+ gas** consumed
- **455+ log entries** in transaction receipt
- **Reentrancy loop** clearly visible in trace

## Verification

### Check Transaction Receipt

```bash
# Get latest transaction hash
TX_HASH=$(cast block latest --rpc-url http://127.0.0.1:8545 --json | jq -r '.transactions[-1]')

# View receipt
cast receipt $TX_HASH --rpc-url http://127.0.0.1:8545
```

### View Execution Trace

```bash
# Get transaction hash
TX_HASH=$(cast block latest --rpc-url http://127.0.0.1:8545 --json | jq -r '.transactions[-1]')

# View trace (first 100 lines)
cast run $TX_HASH --rpc-url http://127.0.0.1:8545 --trace-printer | head -100
```

### Check Exploit Contract State

```bash
# Get exploit contract address from output
EXPLOIT_ADDRESS="0x..."  # From script output

# Check reentrancy depth
cast call $EXPLOIT_ADDRESS "exploitAttempts()" --rpc-url http://127.0.0.1:8545

# Check unlimited loop mode
cast call $EXPLOIT_ADDRESS "unlimitedLoopMode()" --rpc-url http://127.0.0.1:8545
```

## Troubleshooting

### Anvil Won't Start

- **Port in use**: Kill existing anvil: `pkill -f anvil`
- **RPC endpoint down**: Try a different RPC URL
- **Rate limiting**: Use your own RPC endpoint with higher limits

### Build Fails

- **Missing dependencies**: Run `forge install` in `exploit_current/`
- **Solidity version**: Ensure Foundry is up to date: `foundryup`

### Exploit Fails

- **Insufficient balance**: Anvil fork should have unlimited ETH for default account
- **Contract not found**: Ensure fork is at correct block (recent mainnet block)
- **Gas issues**: Anvil has 60M gas limit by default, should be sufficient

### No Output

- **Check anvil logs**: `tail -f /tmp/anvil.log`
- **Verify RPC**: `cast block-number --rpc-url http://127.0.0.1:8545`
- **Check script output**: Script saves output to stdout

## Files Generated

After running the exploit:

- **Transaction Receipt**: Can be retrieved with `cast receipt`
- **Trace Logs**: Can be generated with `cast run --trace-printer`
- **Contract State**: Can be queried with `cast call`

## Cleanup

To stop Anvil:

```bash
# Kill by port
pkill -f "anvil.*8545"

# Or kill by PID (shown in script output)
kill <ANVIL_PID>
```

## Additional Resources

- **Bug Bounty Report**: See `BUG_BOUNTY_REPORT.md`
- **Scope Analysis**: See `BUG_BOUNTY_SCOPE_ANALYSIS.md`
- **Transaction Statistics**: See `TRANSACTION_STATISTICS.md`
- **Cost Analysis**: See `DOS_COST_ANALYSIS_0.2_GWEI.md`

## Support

For questions or issues:
1. Check the bug bounty report for detailed vulnerability explanation
2. Review the exploit contract code in `exploit_current/src/MainnetDepositCallbackExploit.sol`
3. Check Anvil logs: `/tmp/anvil.log`
