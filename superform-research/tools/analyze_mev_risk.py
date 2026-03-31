#!/usr/bin/env python3
"""
Analyze MEV and front-running risks for Superform exploit addresses.
Queries Alchemy API to check for suspicious transaction patterns.
"""

import os
import json
import requests
import time
from collections import defaultdict
from typing import Dict, List, Optional
from datetime import datetime, timedelta

# Addresses from the exploit
ADDRESSES = {
    "SUPER_REGISTRY": "0x17A332dC7B40aE701485023b219E9D6f493a2514",
    "USDC_TOKEN": "0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48",
    "WETH_TOKEN": "0xC02aaA39b223FE8D0A0e5C4F27eAD9083C756Cc2",
    "STETH_TOKEN": "0xae7ab96520DE3A18E5e111B5EaAb095312D7fE84",
    "iETHv2_VAULT": "0xA0D3707c569ff8C87FA923d3823eC5D81c98Be78",
    "AAVE_POOL": "0x87870Bca3F3fD6335C3F4ce8392D69350B4fA4E2",
}

# Known MEV bot addresses (common patterns)
MEV_BOT_PATTERNS = [
    "0x0000000000000000000000000000000000000000",  # Placeholder - will be replaced with actual patterns
]

# Router, SuperPositions, Factory addresses (will be fetched from registry)
DERIVED_ADDRESSES = {}

class AlchemyAnalyzer:
    def __init__(self, api_key: Optional[str] = None):
        self.api_key = api_key or os.getenv("ALCHEMY_API_KEY")
        if not self.api_key:
            raise ValueError("ALCHEMY_API_KEY environment variable not set")
        
        self.base_url = f"https://eth-mainnet.g.alchemy.com/v2/{self.api_key}"
        self.session = requests.Session()
        
    def get_transactions(self, address: str, from_block: Optional[int] = None, 
                        to_block: Optional[int] = None, limit: int = 100) -> List[Dict]:
        """Get transactions for an address"""
        params = {
            "id": 1,
            "jsonrpc": "2.0",
            "method": "alchemy_getAssetTransfers",
            "params": [{
                "fromAddress": address,
                "category": ["external", "erc20", "erc721", "erc1155"],
                "maxCount": hex(min(limit, 1000)),  # Hex string, max 1000
                "excludeZeroValue": False,
            }]
        }
        
        if from_block:
            params["params"][0]["fromBlock"] = hex(from_block)
        if to_block:
            params["params"][0]["toBlock"] = hex(to_block)
            
        try:
            response = self.session.post(self.base_url, json=params, timeout=30)
            response.raise_for_status()
            data = response.json()
            
            if "error" in data:
                print(f"API Error: {data['error']}")
                return []
            
            if "result" in data and "transfers" in data["result"]:
                return data["result"]["transfers"]
            return []
        except Exception as e:
            print(f"Error fetching transactions for {address}: {e}")
            if hasattr(e, 'response') and e.response is not None:
                try:
                    error_data = e.response.json()
                    print(f"Response error: {error_data}")
                except:
                    print(f"Response text: {e.response.text[:200]}")
            return []
    
    def get_transactions_to(self, address: str, limit: int = 100) -> List[Dict]:
        """Get transactions TO an address (incoming)"""
        params = {
            "id": 1,
            "jsonrpc": "2.0",
            "method": "alchemy_getAssetTransfers",
            "params": [{
                "toAddress": address,
                "category": ["external", "erc20", "erc721", "erc1155"],
                "maxCount": hex(min(limit, 1000)),  # Hex string, max 1000
                "excludeZeroValue": False,
            }]
        }
        
        try:
            response = self.session.post(self.base_url, json=params, timeout=30)
            response.raise_for_status()
            data = response.json()
            
            if "error" in data:
                print(f"API Error: {data['error']}")
                return []
            
            if "result" in data and "transfers" in data["result"]:
                return data["result"]["transfers"]
            return []
        except Exception as e:
            print(f"Error fetching incoming transactions for {address}: {e}")
            if hasattr(e, 'response') and e.response is not None:
                try:
                    error_data = e.response.json()
                    print(f"Response error: {error_data}")
                except:
                    print(f"Response text: {e.response.text[:200]}")
            return []
    
    def get_recent_block_number(self) -> int:
        """Get the latest block number"""
        params = {
            "id": 1,
            "jsonrpc": "2.0",
            "method": "eth_blockNumber",
            "params": []
        }
        
        try:
            response = self.session.post(self.base_url, json=params, timeout=30)
            response.raise_for_status()
            data = response.json()
            return int(data["result"], 16)
        except Exception as e:
            print(f"Error fetching block number: {e}")
            return 0
    
    def call_contract(self, contract_address: str, data: str) -> Optional[str]:
        """Call a contract method"""
        params = {
            "id": 1,
            "jsonrpc": "2.0",
            "method": "eth_call",
            "params": [{
                "to": contract_address,
                "data": data
            }, "latest"]
        }
        
        try:
            response = self.session.post(self.base_url, json=params, timeout=30)
            response.raise_for_status()
            result = response.json()
            return result.get("result")
        except Exception as e:
            print(f"Error calling contract {contract_address}: {e}")
            return None
    
    def get_registry_address(self, registry_address: str, key_name: str) -> Optional[str]:
        """Get an address from the SuperRegistry"""
        try:
            # Try using web3 if available, otherwise use known addresses
            try:
                from Crypto.Hash import keccak
                keccak_hash = keccak.new(digest_bits=256)
                keccak_hash.update(key_name.encode('utf-8'))
                key_hash = keccak_hash.hexdigest()
            except ImportError:
                # Fallback: use known addresses or skip
                # For Superform protocol, these are typically known
                known_addresses = {
                    "SUPERFORM_ROUTER": None,  # Will be looked up
                    "SUPER_POSITIONS": None,
                    "SUPERFORM_FACTORY": None,
                }
                return known_addresses.get(key_name)
            
            # Function selector: getAddress(bytes32) = 0x21f8a721
            function_selector = "0x21f8a721"
            # Pad key_hash to 64 hex chars (32 bytes)
            padded_key = key_hash[:64].rjust(64, '0')
            data = function_selector + padded_key
            
            result = self.call_contract(registry_address, data)
            if result and result != "0x":
                # Extract address from result (last 40 chars after 0x)
                if len(result) >= 42:
                    # Address is in the last 20 bytes (40 hex chars)
                    addr = "0x" + result[-40:].lower()
                    # Validate it's a valid address
                    if len(addr) == 42:
                        return addr
        except Exception as e:
            print(f"Error getting registry address for {key_name}: {e}")
        return None
    
    def analyze_transaction_patterns(self, transactions: List[Dict]) -> Dict:
        """Analyze transactions for MEV patterns"""
        analysis = {
            "total_transactions": len(transactions),
            "unique_senders": set(),
            "unique_receivers": set(),
            "gas_price_distribution": [],
            "timing_patterns": [],
            "sandwich_candidates": [],
            "front_run_candidates": [],
            "back_run_candidates": [],
        }
        
        # Group transactions by block
        transactions_by_block = defaultdict(list)
        for tx in transactions:
            block_num = int(tx.get("blockNum", "0x0"), 16) if tx.get("blockNum") else 0
            transactions_by_block[block_num].append(tx)
        
        # Analyze patterns
        for block_num, txs in sorted(transactions_by_block.items()):
            if len(txs) > 1:
                # Multiple transactions in same block - potential MEV
                analysis["sandwich_candidates"].append({
                    "block": block_num,
                    "count": len(txs),
                    "transactions": txs
                })
        
        # Analyze gas prices
        for tx in transactions:
            if "gas" in tx:
                gas_price = int(tx.get("gas", "0x0"), 16) if isinstance(tx.get("gas"), str) else tx.get("gas", 0)
                analysis["gas_price_distribution"].append(gas_price)
        
        return analysis
    
    def check_for_mev_bots(self, address: str) -> Dict:
        """Check if an address shows MEV bot behavior"""
        transactions = self.get_transactions(address, limit=1000)
        
        if not transactions:
            return {"is_mev_bot": False, "reason": "No transactions found"}
        
        # Check patterns
        patterns = {
            "high_frequency": len(transactions) > 100,
            "consistent_gas": False,
            "multi_hop": False,
            "flash_loan_usage": False,
        }
        
        # Check for consistent gas prices (MEV bots often use similar gas)
        if transactions:
            gas_prices = [int(tx.get("gas", "0x0"), 16) if isinstance(tx.get("gas"), str) else tx.get("gas", 0) 
                         for tx in transactions if tx.get("gas")]
            if gas_prices:
                avg_gas = sum(gas_prices) / len(gas_prices)
                std_dev = (sum((g - avg_gas) ** 2 for g in gas_prices) / len(gas_prices)) ** 0.5
                patterns["consistent_gas"] = std_dev / avg_gas < 0.1 if avg_gas > 0 else False
        
        # Check for flash loan patterns (multiple token transfers in same block)
        transactions_by_block = defaultdict(list)
        for tx in transactions:
            block_num = int(tx.get("blockNum", "0x0"), 16) if tx.get("blockNum") else 0
            transactions_by_block[block_num].append(tx)
        
        multi_token_blocks = sum(1 for txs in transactions_by_block.values() if len(set(
            tx.get("asset", "") for tx in txs if tx.get("asset")
        )) > 2)
        patterns["multi_hop"] = multi_token_blocks > len(transactions) * 0.1
        
        is_mev_bot = any(patterns.values())
        
        return {
            "is_mev_bot": is_mev_bot,
            "patterns": patterns,
            "transaction_count": len(transactions),
            "address": address
        }


def get_registry_addresses(analyzer: AlchemyAnalyzer) -> Dict[str, str]:
    """Get Router, SuperPositions, and Factory addresses from registry"""
    registry_address = ADDRESSES["SUPER_REGISTRY"]
    
    # These would need to be queried via contract calls
    # For now, we'll use known addresses or fetch from recent transactions
    print(f"Note: Registry address: {registry_address}")
    print("To get Router/SuperPositions/Factory, we'd need to query the registry contract")
    print("Using known addresses from Superform protocol...")
    
    # These are typically derived from the registry
    # We'll analyze transactions to/from registry to find them
    transactions = analyzer.get_transactions(registry_address, limit=50)
    
    derived = {}
    # Look for common interaction patterns
    for tx in transactions:
        if tx.get("to"):
            derived[tx["to"]] = tx.get("hash", "")
    
    return derived


def detect_sandwich_pattern(transactions: List[Dict]) -> List[Dict]:
    """Detect sandwich attack patterns"""
    sandwiches = []
    
    # Group by block
    by_block = defaultdict(list)
    for tx in transactions:
        block_num = int(tx.get("blockNum", "0x0"), 16) if tx.get("blockNum") else 0
        if block_num > 0:
            by_block[block_num].append(tx)
    
    # Look for patterns: multiple transactions in same block with same token
    for block_num, txs in by_block.items():
        if len(txs) >= 3:  # Minimum for sandwich: front-run, target, back-run
            # Group by token
            by_token = defaultdict(list)
            for tx in txs:
                token = tx.get("asset", "").lower()
                if token:
                    by_token[token].append(tx)
            
            # Check for sandwich pattern per token
            for token, token_txs in by_token.items():
                if len(token_txs) >= 3:
                    # Check if there's a pattern: buy -> target -> sell
                    # This is simplified - real detection would analyze amounts and timing
                    sandwiches.append({
                        "block": block_num,
                        "token": token,
                        "transaction_count": len(token_txs),
                        "transactions": token_txs
                    })
    
    return sandwiches


def analyze_address(analyzer: AlchemyAnalyzer, address: str, name: str) -> Dict:
    """Analyze a specific address for MEV risks"""
    print(f"\n{'='*60}")
    print(f"Analyzing: {name}")
    print(f"Address: {address}")
    print(f"{'='*60}")
    
    # Get transactions
    print("Fetching transactions...")
    transactions_from = analyzer.get_transactions(address, limit=500)
    transactions_to = analyzer.get_transactions_to(address, limit=500)
    
    print(f"Found {len(transactions_from)} outgoing transfers")
    print(f"Found {len(transactions_to)} incoming transfers")
    
    # Analyze patterns
    analysis_from = analyzer.analyze_transaction_patterns(transactions_from)
    analysis_to = analyzer.analyze_transaction_patterns(transactions_to)
    
    # Detect sandwich patterns
    sandwiches_from = detect_sandwich_pattern(transactions_from)
    sandwiches_to = detect_sandwich_pattern(transactions_to)
    
    print(f"Detected {len(sandwiches_from)} potential sandwich patterns (outgoing)")
    print(f"Detected {len(sandwiches_to)} potential sandwich patterns (incoming)")
    
    # Check for MEV bots interacting with this address
    print("\nChecking for MEV bot interactions...")
    unique_addresses = set()
    for tx in transactions_from + transactions_to:
        if tx.get("from"):
            unique_addresses.add(tx["from"].lower())
        if tx.get("to"):
            unique_addresses.add(tx["to"].lower())
    
    mev_bot_checks = []
    suspicious_addresses = []
    
    # Sample addresses to check (prioritize frequent interactors)
    address_counts = defaultdict(int)
    for tx in transactions_from + transactions_to:
        if tx.get("from"):
            address_counts[tx["from"].lower()] += 1
        if tx.get("to"):
            address_counts[tx["to"].lower()] += 1
    
    # Check top interactors
    top_addresses = sorted(address_counts.items(), key=lambda x: x[1], reverse=True)[:15]
    
    for addr, count in top_addresses:
        if addr == address.lower():
            continue
        try:
            check = analyzer.check_for_mev_bots(addr)
            if check["is_mev_bot"]:
                mev_bot_checks.append(check)
                suspicious_addresses.append({
                    "address": addr,
                    "interaction_count": count,
                    "patterns": check["patterns"]
                })
        except Exception as e:
            pass  # Skip on error
    
    return {
        "name": name,
        "address": address,
        "outgoing": analysis_from,
        "incoming": analysis_to,
        "sandwiches_outgoing": len(sandwiches_from),
        "sandwiches_incoming": len(sandwiches_to),
        "sandwich_details": sandwiches_from[:5] + sandwiches_to[:5],  # Limit details
        "mev_bot_interactions": mev_bot_checks,
        "suspicious_addresses": suspicious_addresses,
        "unique_interactors": len(unique_addresses),
        "top_interactors": dict(top_addresses[:10])
    }


def main():
    import sys
    
    print("="*60)
    print("MEV and Front-Running Risk Analysis")
    print("Superform Exploit Addresses")
    print("="*60)
    
    # Get API key from command line or environment
    api_key = None
    if len(sys.argv) > 1:
        api_key = sys.argv[1]
    else:
        api_key = os.getenv("ALCHEMY_API_KEY")
    
    if not api_key:
        print("\nERROR: ALCHEMY_API_KEY not provided")
        print("Usage: python3 analyze_mev_risk.py <alchemy_api_key>")
        print("   OR: export ALCHEMY_API_KEY=your_key_here && python3 analyze_mev_risk.py")
        return
    
    analyzer = AlchemyAnalyzer(api_key)
    
    # Get current block
    current_block = analyzer.get_recent_block_number()
    print(f"\nCurrent block: {current_block}")
    
    # Get registry addresses
    registry_addrs = get_registry_addresses(analyzer)
    if registry_addrs:
        ADDRESSES.update(registry_addrs)
        print(f"\nAdded {len(registry_addrs)} addresses from registry")
    
    # Analyze each address
    results = []
    for name, address in ADDRESSES.items():
        try:
            result = analyze_address(analyzer, address, name)
            results.append(result)
            time.sleep(1)  # Rate limiting
        except Exception as e:
            print(f"Error analyzing {name}: {e}")
            continue
    
    # Summary
    print("\n" + "="*60)
    print("SUMMARY")
    print("="*60)
    
    for result in results:
        print(f"\n{result['name']}: {result['address']}")
        print(f"  Unique interactors: {result['unique_interactors']}")
        print(f"  Outgoing transactions analyzed: {result['outgoing']['total_transactions']}")
        print(f"  Incoming transactions analyzed: {result['incoming']['total_transactions']}")
        print(f"  Sandwich patterns (outgoing): {result.get('sandwiches_outgoing', 0)}")
        print(f"  Sandwich patterns (incoming): {result.get('sandwiches_incoming', 0)}")
        print(f"  MEV bot interactions detected: {len(result['mev_bot_interactions'])}")
        
        if result.get('suspicious_addresses'):
            print(f"  WARNING: Suspicious addresses detected!")
            for sus in result['suspicious_addresses'][:5]:
                print(f"    - {sus['address']}: {sus['interaction_count']} interactions")
                print(f"      Patterns: {sus['patterns']}")
        
        if result['mev_bot_interactions']:
            print(f"  WARNING: MEV bot activity detected!")
            for bot in result['mev_bot_interactions']:
                print(f"    - {bot['address']}: {bot['transaction_count']} transactions")
                print(f"      Patterns: {bot['patterns']}")
    
    # Save results
    output_file = "mev_analysis_results.json"
    with open(output_file, "w") as f:
        json.dump(results, f, indent=2, default=str)
    
    print(f"\nDetailed results saved to: {output_file}")


if __name__ == "__main__":
    main()
