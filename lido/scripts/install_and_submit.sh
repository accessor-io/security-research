#!/bin/bash

set -e

if ! command -v forge &> /dev/null; then
    curl -L https://foundry.paradigm.xyz | bash
    source $HOME/.foundry/bin/foundryup
fi

export PRIVATE_KEY=0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80

if ! pgrep -f "anvil" > /dev/null; then
    anvil --host 127.0.0.1 --port 8545 > /dev/null 2>&1 &
    sleep 3
fi

cd /Users/acc/misc/lido_analysis

forge script script/SubmitTxs.s.sol:SubmitTxsScript --rpc-url http://127.0.0.1:8545 --broadcast -vvv


