# Exploit CLI - Interactive Monitoring and Execution Tool

## Overview

Interactive command-line interface for monitoring and executing the Superform exploit.

## Installation

No additional dependencies required - uses standard Python 3 and Foundry tools.

## Usage

### Interactive Mode

```bash
cd /Users/acc/misc/bcbot
python3 exploit_cli.py
```

### Command-Line Mode

```bash
# Monitor balances
python3 exploit_cli.py --monitor

# Run simulation
python3 exploit_cli.py --simulate

# Execute exploit
python3 exploit_cli.py --execute

# Calculate cost
python3 exploit_cli.py --cost 0.02

# Use custom RPC
python3 exploit_cli.py --rpc-url https://virtual.mainnet.eu.rpc.tenderly.co/YOUR_FORK_ID
```

## Available Commands (Interactive Mode)

- `status` - Show current status and balances
- `monitor` - Monitor key balances (origin ETH, stETH, vault stETH)
- `simulate` - Run exploit simulation (dry run, no broadcast)
- `execute` - Execute exploit (broadcasts transactions)
- `cost` - Calculate exploit cost at given gas price
- `config` - Show configuration
- `help` - Show help
- `exit` - Exit CLI

## Configuration

Set environment variables:

```bash
export MAINNET_RPC_URL="https://eth-mainnet.g.alchemy.com/v2/YOUR_KEY"
export TENDERLY_RPC_URL="https://virtual.mainnet.eu.rpc.tenderly.co/YOUR_FORK_ID"
```

Or edit the `CONFIG` dictionary in `exploit_cli.py`.

## Features

- Real-time balance monitoring
- Exploit simulation (dry run)
- Exploit execution (broadcast)
- Cost calculation
- Colorized output
- Error handling

## Example Session

```
exploit> status
=== Exploit Status ===
Configuration:
  RPC URL: https://eth-mainnet.g.alchemy.com/v2/demo
  Origin: 0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266
  ...

exploit> monitor
=== Balance Monitor ===
Origin ETH: 1.000000 ETH
Origin stETH: 0.000000 ETH
iETHv2 Vault stETH: 19,821.364430 ETH

exploit> simulate
=== Running Exploit Simulation ===
...

exploit> cost
Gas price (gwei, default 0.02): 0.02
=== Cost Calculator ===
Total Cost: 0.000102198 ETH ($0.31 @ $3000/ETH)

exploit> exit
```






