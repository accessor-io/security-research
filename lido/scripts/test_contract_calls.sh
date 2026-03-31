#!/bin/bash

CONTRACT="${CONTRACT:-0x5FbDB2315678afecb367f032d93F642f64180aa3}"
RPC="${RPC:-http://127.0.0.1:8545}"

call() {
  local DATA=$1
  local NAME=$2
  echo -n "Calling $NAME ($DATA): "
  curl -s -X POST "$RPC" \
    -H "Content-Type: application/json" \
    --data "{\"jsonrpc\":\"2.0\",\"method\":\"eth_call\",\"params\":[{\"to\":\"$CONTRACT\",\"data\":\"$DATA\"},\"latest\"],\"id\":1}" | jq -r '.result // .error.message' 2>/dev/null || echo "Failed"
}

echo "Testing contract calls"
echo "Contract: $CONTRACT"
echo "RPC: $RPC"
echo ""

call "0x54d7ba3f" "Function 1"
call "0x74717c53" "Function 2"
call "0x926352e3" "Function 3"
call "0xd6ee98bc" "Function 4"
call "0xfd3ba9ad" "Function 5"
call "0x0965fb19" "Function 6"

echo ""
echo "Getting contract bytecode..."
curl -s -X POST "$RPC" \
  -H "Content-Type: application/json" \
  --data "{\"jsonrpc\":\"2.0\",\"method\":\"eth_getCode\",\"params\":[\"$CONTRACT\",\"latest\"],\"id\":1}" | jq -r '.result[0:100]' 2>/dev/null || echo "Failed"

echo ""
echo "Getting block number..."
curl -s -X POST "$RPC" \
  -H "Content-Type: application/json" \
  --data "{\"jsonrpc\":\"2.0\",\"method\":\"eth_blockNumber\",\"params\":[],\"id\":1}" | jq -r '.result' 2>/dev/null || echo "Failed"




