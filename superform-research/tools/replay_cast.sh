#!/usr/bin/env bash

# Replay a Foundry broadcast JSON with cast against a running RPC (e.g., an Anvil fork)
# Usage: ./replay_cast.sh [broadcast_json] [rpc_url]
# Defaults:
#   broadcast_json = broadcast/FullExploitChain.s.sol/1/run-latest.json
#   rpc_url        = http://localhost:8545
#   private key    = $PRIVATE_KEY or $PK or the first Anvil key

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

BROADCAST_JSON="${1:-$SCRIPT_DIR/broadcast/FullExploitChain.s.sol/1/run-latest.json}"
RPC_URL="${RPC_URL:-${2:-http://localhost:8545}}"
PRIVATE_KEY="${PRIVATE_KEY:-${PK:-0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80}}"

if [ ! -f "$BROADCAST_JSON" ]; then
  echo "Broadcast file not found: $BROADCAST_JSON" >&2
  exit 1
fi

if ! command -v jq >/dev/null; then
  echo "jq is required (brew install jq)" >&2
  exit 1
fi

SENDER=$(jq -r '.transactions[0].transaction.from' "$BROADCAST_JSON")
START_NONCE_HEX=$(jq -r '.transactions[0].transaction.nonce' "$BROADCAST_JSON")

echo "Using sender: $SENDER"
echo "Starting nonce (hex): $START_NONCE_HEX"

if cast rpc anvil_setNonce "$SENDER" "$START_NONCE_HEX" --rpc-url "$RPC_URL" >/dev/null 2>&1; then
  echo "Set nonce on Anvil to $START_NONCE_HEX"
else
  echo "Warning: anvil_setNonce failed (non-Anvil RPC?). Continuing without manual nonce set."
fi

while IFS= read -r tx; do
  IDX=$(jq -r '.idx' <<<"$tx")
  TYPE=$(jq -r '.type' <<<"$tx")
  TO=$(jq -r '.to' <<<"$tx")
  DATA=$(jq -r '.data' <<<"$tx")
  VALUE_HEX=$(jq -r '.value' <<<"$tx")
  NONCE_HEX=$(jq -r '.nonce' <<<"$tx")
  GAS_HEX=$(jq -r '.gas' <<<"$tx")
  NAME=$(jq -r '.name' <<<"$tx")
  FUNC=$(jq -r '.func' <<<"$tx")

  VALUE_DEC=$(cast --to-dec "$VALUE_HEX")
  NONCE_DEC=$(cast --to-dec "$NONCE_HEX")

  ARGS=(--rpc-url "$RPC_URL" --private-key "$PRIVATE_KEY" --nonce "$NONCE_DEC")

  if [ "$GAS_HEX" != "null" ]; then
    ARGS+=(--gas-limit "$(cast --to-dec "$GAS_HEX")")
  fi

  if [ "$VALUE_DEC" != "0" ]; then
    ARGS+=(--value "$VALUE_DEC")
  fi

  if [ "$TYPE" = "CREATE" ] || [ "$TYPE" = "CREATE2" ]; then
    echo "[$IDX] deploy ${NAME:-unknown} (nonce $NONCE_DEC)"
    cast send "${ARGS[@]}" --create "$DATA"
  else
    echo "[$IDX] call ${NAME:-unknown}#${FUNC:-raw} -> $TO (nonce $NONCE_DEC)"
    cast send "${ARGS[@]}" "$TO" "$DATA"
  fi
done < <(
  jq -c '.transactions | to_entries[] | {
    idx: .key,
    type: .value.transactionType,
    to: (.value.transaction.to // ""),
    data: .value.transaction.input,
    value: .value.transaction.value,
    nonce: .value.transaction.nonce,
    gas: (.value.transaction.gas // null),
    name: (.value.contractName // ""),
    func: (.value.function // "")
  }' "$BROADCAST_JSON"
)

echo "Replay complete."

