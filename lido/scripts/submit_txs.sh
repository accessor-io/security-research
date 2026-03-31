#!/bin/bash

set -e

RPC="http://127.0.0.1:8545"
ACCOUNT="0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266"
PRIVATE_KEY="0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80"

if ! pgrep -f "anvil" > /dev/null; then
    anvil --host 127.0.0.1 --port 8545 > /dev/null 2>&1 &
    sleep 2
fi

cd /Users/acc/misc/lido_analysis

forge build --contracts submit_thousands_txs.sol --out /tmp/out 2>&1 | grep -v "Compiler run" || true

BYTECODE=$(cat /tmp/out/SubmitThousandsTxs.sol/SubmitThousandsTxs.json | jq -r '.bytecode.object')

DEPLOY_TX=$(cast send --private-key $PRIVATE_KEY --rpc-url $RPC --create $BYTECODE --json 2>&1 | jq -r '.transactionHash' || echo "")

if [ -z "$DEPLOY_TX" ]; then
    DEPLOY_TX=$(cast send --private-key $PRIVATE_KEY --rpc-url $RPC --create $BYTECODE 2>&1 | grep -oP 'transactionHash: \K0x[a-fA-F0-9]{64}' || echo "")
fi

sleep 1

CONTRACT=$(cast receipt $DEPLOY_TX --rpc-url $RPC --json 2>&1 | jq -r '.contractAddress' || echo "")

if [ -z "$CONTRACT" ]; then
    CONTRACT=$(cast receipt $DEPLOY_TX --rpc-url $RPC 2>&1 | grep -oP 'contractAddress: \K0x[a-fA-F0-9]{40}' || echo "")
fi

echo $CONTRACT

# Submit 1000 transactions of 1 wei each
for i in {1..1000}; do
    cast send $CONTRACT "deposit()" --private-key $PRIVATE_KEY --rpc-url $RPC --value 1 > /dev/null 2>&1
done

# Submit 10000 transactions of 1 wei each
for i in {1..10000}; do
    cast send $CONTRACT "deposit()" --private-key $PRIVATE_KEY --rpc-url $RPC --value 1 > /dev/null 2>&1
done

# Get results
cast call $CONTRACT "getResults(address)" $ACCOUNT --rpc-url $RPC


