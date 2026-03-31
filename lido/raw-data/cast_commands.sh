#!/bin/bash

# Set contract and RPC URL environment variables
export CONTRACT="0x5FbDB2315678afecb367f032d93F642f64180aa3"
export RPC="http://127.0.0.1:8545"

# Helper function to call and decode contract outputs, with improved error handling
decode_and_print() {
    local sig="$1"
    local call="$2"
    echo "Calling: $call"
    local result
    if ! result=$(cast call "$CONTRACT" "$call" --rpc-url "$RPC" 2>/dev/null); then
        echo "Error: call to $call failed or reverted"
        return 1
    fi
    if [ -z "$result" ]; then
        echo "Error: empty response for $call"
        return 1
    fi
    if [[ "$result" =~ ^Error ]]; then
        echo "$result"
        return 1
    fi
    echo "Raw: $result"
    echo -n "Decoded: "
    cast --abi-decode "$sig" "$result" 2>/dev/null || echo "(decode error)"
    echo
}

decode_and_print "demonstratePrecisionLoss()(uint256,uint256,uint256,uint256,uint256,bool)" "demonstratePrecisionLoss()"
decode_and_print "demonstrateTimestampReplay()(uint256,uint256,bool,bool,bool)" "demonstrateTimestampReplay()"
decode_and_print "demonstrateFinalizationManipulation()(uint256,uint256,bool,bool,bool)" "demonstrateFinalizationManipulation()"
decode_and_print "demonstrateAccessControlWeakness()(bool,bool,bool,bool,bool,bool)" "demonstrateAccessControlWeakness()"
decode_and_print "demonstrateUncheckedCall()(bool,bool,bool,bool,bool)" "demonstrateUncheckedCall()"
decode_and_print "getAllProofs()(uint256,bool,bool,bool,bool,bool)" "getAllProofs()"
decode_and_print "accumulationAttack()(uint256,uint256,uint256,bool)" "accumulationAttack()"
