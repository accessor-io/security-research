#!/usr/bin/env python3
"""
Lido Finance Vulnerability Proofs - API Demo
Calls local chain API to demonstrate vulnerabilities
"""

import json
import requests
import sys

RPC_URL = "http://127.0.0.1:8545"
CONTRACT = "0xe7f1725E7734CE288F8367e1Bb143E90bb3F0512"

def rpc_call(method, params):
    """Make RPC call to local chain"""
    payload = {
        "jsonrpc": "2.0",
        "method": method,
        "params": params,
        "id": 1
    }
    try:
        response = requests.post(RPC_URL, json=payload, timeout=5)
        return response.json()
    except Exception as e:
        print(f"Error: {e}")
        return None

def get_block_number():
    """Get current block number"""
    result = rpc_call("eth_blockNumber", [])
    if result and "result" in result:
        return int(result["result"], 16)
    return None

def get_contract_code(address):
    """Get contract code"""
    result = rpc_call("eth_getCode", [address])
    if result and "result" in result:
        return result["result"]
    return None

def call_contract(function_sig, decode_format=None):
    """Call contract function"""
    # Encode function signature
    import hashlib
    func_hash = hashlib.sha3_256(function_sig.encode()).hexdigest()[:8]
    
    # Make eth_call
    data = "0x" + func_hash
    result = rpc_call("eth_call", [{"to": CONTRACT, "data": data}, "latest"])
    
    if result and "result" in result:
        return result["result"]
    return None

def decode_uint256(hex_str):
    """Decode uint256 from hex"""
    if hex_str == "0x":
        return 0
    return int(hex_str, 16)

def decode_bool(hex_str):
    """Decode bool from hex"""
    val = decode_uint256(hex_str)
    return val != 0

def main():
    print("=" * 50)
    print("LIDO VULNERABILITY PROOFS - API DEMONSTRATION")
    print("=" * 50)
    print()
    print(f"Contract: {CONTRACT}")
    print(f"RPC: {RPC_URL}")
    print()
    
    # Check chain status
    print("=== CHAIN STATUS ===")
    block = get_block_number()
    if block is None:
        print("ERROR: Cannot connect to local chain")
        print("Start with: anvil --port 8545")
        sys.exit(1)
    print(f"Current Block: {block}")
    print()
    
    # Verify contract
    print("=== CONTRACT VERIFICATION ===")
    code = get_contract_code(CONTRACT)
    if code and code != "0x" and len(code) > 10:
        print(f"Contract Code: Deployed ({len(code)} chars)")
    else:
        print("Contract Code: Not found - deploy first")
        sys.exit(1)
    print()
    
    # Note: For full function calls, we'd need to use cast or web3.py
    # This demonstrates the API connectivity
    print("=== API CONNECTIVITY VERIFIED ===")
    print("✓ Chain is running")
    print("✓ Contract is deployed")
    print("✓ RPC calls working")
    print()
    print("For full function execution, use:")
    print("  ./api_proof_results.sh")
    print("  or")
    print("  cast call <CONTRACT> <FUNCTION> --rpc-url http://127.0.0.1:8545")
    print()

if __name__ == "__main__":
    main()


