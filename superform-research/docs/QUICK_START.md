# Quick Start - Run the Exploit

## One-Command Setup

```bash
# Set your exploit directory path. Example:
export SUPERFORM_EXPLOIT_DIR=~/your/path/to/superform-exploit

cd "$SUPERFORM_EXPLOIT_DIR"
./setup_and_run_exploit.sh
```

That's it! The script will:
- Check all dependencies
- Start local fork
- Build contracts
- Run exploit
- Show results

## What You'll See

The exploit will demonstrate:
- **105+ reentrancy callbacks** in a single transaction
- **11.5M+ gas** consumed
- **Unlimited loop** with minimal 2 wei deposits
- **Complete trace** showing the vulnerability

## Prerequisites

1. **Foundry** installed:
   ```bash
   curl -L https://foundry.paradigm.xyz | bash
   foundryup
   ```

2. **RPC Endpoint** (optional):
   - Script uses public RPC by default
   - For better performance, set: `export FORK_RPC_URL="https://your-rpc-endpoint"`

## Troubleshooting

**Anvil port in use?**
```bash
pkill -f anvil
```

**Build fails?**
```bash
cd exploit_current && forge install
```

**Need more details?**
See `README_SETUP.md` for complete documentation.
