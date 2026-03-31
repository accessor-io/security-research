#!/bin/bash

# Test simulation script for CoinMixer
# Usage: ./test_coin_mixer.sh [rpc_url]

set -e

RPC_URL=${1:-${MAINNET_RPC_URL}}

if [ -z "$RPC_URL" ]; then
    echo "Error: RPC_URL not set. Provide it as argument or set MAINNET_RPC_URL env var"
    echo "Example: ./test_coin_mixer.sh https://eth-mainnet.g.alchemy.com/v2/YOUR_KEY"
    exit 1
fi

# Create output directory
SCRIPT_NAME=$(basename "$0" .sh)
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
OUTPUT_DIR="test_results/${TIMESTAMP}_${SCRIPT_NAME}"
mkdir -p "$OUTPUT_DIR"

# Redirect all output to log file
LOG_FILE="$OUTPUT_DIR/test_output.log"
exec > >(tee "$LOG_FILE")
exec 2>&1

SCRIPT="script/CoinMixerTest.s.sol:CoinMixerTest"

echo "=========================================="
echo "Coin Mixer Test Simulation"
echo "Fork RPC: $RPC_URL"
echo "Mode: DRY RUN (no transactions broadcast)"
echo "Output Directory: $OUTPUT_DIR"
echo "=========================================="
echo ""
echo "This will simulate:"
echo "  1. Generate 10 test wallets"
echo "  2. Save private keys to file"
echo "  3. Check stETH balance"
echo "  4. Swap stETH for ETH (if balance exists)"
echo "  5. Distribute tokens across wallets"
echo "  6. Perform 3 rounds of mixing"
echo "  7. Swap on DEXes (limited)"
echo "  8. Generate operation map"
echo ""
echo "Note: This runs on a fork - no real transactions"
echo ""

# Change to bcbot directory
cd "$(dirname "$0")"

# Compile
echo "Compiling contracts..."
forge build script/CoinMixerTest.s.sol 2>&1 | tail -5

# Run simulation (no --broadcast flag = dry run)
echo ""
echo "Running simulation on fork..."
echo ""

# Use fork mode for testing
forge script $SCRIPT \
  --fork-url "$RPC_URL" \
  --fork-block-number latest \
  -vvv

# Move output files to output directory if they exist
if [ -f "mixer_wallet_keys.txt" ]; then
    mv mixer_wallet_keys.txt "$OUTPUT_DIR/"
fi
if [ -f "mixer_operation_map.txt" ]; then
    mv mixer_operation_map.txt "$OUTPUT_DIR/"
fi

echo ""
echo "=========================================="
echo "Simulation complete!"
echo "=========================================="
echo ""
echo "Output files saved to: $OUTPUT_DIR"
echo "  - test_output.log (full execution log)"
if [ -f "$OUTPUT_DIR/mixer_wallet_keys.txt" ]; then
    echo "  - mixer_wallet_keys.txt (private keys)"
fi
if [ -f "$OUTPUT_DIR/mixer_operation_map.txt" ]; then
    echo "  - mixer_operation_map.txt (operation log)"
fi
echo ""


