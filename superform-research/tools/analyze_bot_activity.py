#!/usr/bin/env python3
"""
Analyze recent MEV bot activity - when they were last active and what they did
"""

import json
import requests
from datetime import datetime
from collections import defaultdict

API_KEY = "YvbIM24ek8LDHyHo_PhQExjUlwu9mrcV"
BASE_URL = f"https://eth-mainnet.g.alchemy.com/v2/{API_KEY}"

def get_block_timestamp(block_num):
    """Get timestamp for a block"""
    params = {
        "id": 1,
        "jsonrpc": "2.0",
        "method": "eth_getBlockByNumber",
        "params": [hex(block_num), False]
    }
    
    try:
        response = requests.post(BASE_URL, json=params, timeout=30)
        data = response.json()
        if "result" in data and data["result"]:
            timestamp_hex = data["result"].get("timestamp", "0x0")
            return int(timestamp_hex, 16)
    except:
        pass
    return None

def get_recent_transactions(address, limit=100):
    """Get recent transactions for an address"""
    params = {
        "id": 1,
        "jsonrpc": "2.0",
        "method": "alchemy_getAssetTransfers",
        "params": [{
            "fromAddress": address,
            "category": ["external", "erc20", "erc721", "erc1155"],
            "maxCount": hex(limit),
            "excludeZeroValue": False,
        }]
    }
    
    try:
        response = requests.post(BASE_URL, json=params, timeout=30)
        data = response.json()
        if "result" in data and "transfers" in data["result"]:
            return data["result"]["transfers"]
    except Exception as e:
        print(f"Error: {e}")
    return []

def analyze_bot_activity():
    # Load MEV analysis results
    with open('mev_analysis_results.json', 'r') as f:
        results = json.load(f)
    
    print("="*70)
    print("MEV BOT RECENT ACTIVITY ANALYSIS")
    print("="*70)
    print()
    
    all_bots = []
    
    # Collect all MEV bots
    for result in results:
        name = result['name']
        address = result['address']
        mev_bots = result.get('mev_bot_interactions', [])
        
        for bot in mev_bots:
            bot_addr = bot['address']
            all_bots.append({
                'address': bot_addr,
                'target': name,
                'target_address': address,
                'tx_count': bot['transaction_count'],
                'patterns': bot['patterns']
            })
    
    # Get unique bots
    unique_bots = {}
    for bot in all_bots:
        addr = bot['address'].lower()
        if addr not in unique_bots:
            unique_bots[addr] = {
                'address': bot['address'],
                'targets': [],
                'total_tx': 0
            }
        unique_bots[addr]['targets'].append(bot['target'])
        unique_bots[addr]['total_tx'] = max(unique_bots[addr]['total_tx'], bot['tx_count'])
    
    # Analyze top 10 most active bots
    sorted_bots = sorted(unique_bots.items(), key=lambda x: x[1]['total_tx'], reverse=True)[:10]
    
    print(f"Analyzing {len(sorted_bots)} most active MEV bots...\n")
    
    for i, (addr, bot_info) in enumerate(sorted_bots, 1):
        print(f"{'='*70}")
        print(f"BOT #{i}: {bot_info['address']}")
        print(f"{'='*70}")
        print(f"Total Transactions: {bot_info['total_tx']}")
        print(f"Targets: {', '.join(set(bot_info['targets']))}")
        print()
        
        # Get recent transactions
        print("Fetching recent transactions...")
        recent_txs = get_recent_transactions(bot_info['address'], limit=50)
        
        if recent_txs:
            # Get block numbers
            blocks = []
            for tx in recent_txs:
                block_hex = tx.get('blockNum', '0x0')
                if block_hex and block_hex != '0x0':
                    block_num = int(block_hex, 16)
                    blocks.append(block_num)
            
            if blocks:
                latest_block = max(blocks)
                oldest_block = min(blocks)
                
                # Get timestamps
                latest_ts = get_block_timestamp(latest_block)
                oldest_ts = get_block_timestamp(oldest_block)
                
                print(f"Recent Activity:")
                print(f"  Latest Block: {latest_block} (0x{latest_block:x})")
                if latest_ts:
                    latest_dt = datetime.fromtimestamp(latest_ts)
                    print(f"  Latest Timestamp: {latest_dt.strftime('%Y-%m-%d %H:%M:%S UTC')}")
                    print(f"  Time Ago: {datetime.now().timestamp() - latest_ts:.0f} seconds ({((datetime.now().timestamp() - latest_ts) / 3600):.1f} hours)")
                
                print(f"  Oldest Block in Sample: {oldest_block} (0x{oldest_block:x})")
                if oldest_ts:
                    oldest_dt = datetime.fromtimestamp(oldest_ts)
                    print(f"  Oldest Timestamp: {oldest_dt.strftime('%Y-%m-%d %H:%M:%S UTC')}")
                
                # Analyze transaction patterns
                print(f"\nTransaction Analysis:")
                print(f"  Sample Size: {len(recent_txs)} transactions")
                
                # Group by asset
                assets = defaultdict(int)
                for tx in recent_txs:
                    asset = tx.get('asset', 'unknown')
                    assets[asset] += 1
                
                print(f"  Assets Interacted With: {len(assets)}")
                if assets:
                    top_assets = sorted(assets.items(), key=lambda x: x[1], reverse=True)[:5]
                    print(f"  Top Assets:")
                    for asset, count in top_assets:
                        print(f"    - {asset}: {count} transactions")
                
                # Group by to/from addresses
                to_addresses = defaultdict(int)
                from_addresses = defaultdict(int)
                for tx in recent_txs:
                    to_addr = tx.get('to', '').lower()
                    from_addr = tx.get('from', '').lower()
                    if to_addr:
                        to_addresses[to_addr] += 1
                    if from_addr:
                        from_addresses[from_addr] += 1
                
                print(f"\n  Interaction Patterns:")
                print(f"    Unique 'To' Addresses: {len(to_addresses)}")
                print(f"    Unique 'From' Addresses: {len(from_addresses)}")
                
                # Show top interactions
                if to_addresses:
                    top_to = sorted(to_addresses.items(), key=lambda x: x[1], reverse=True)[:3]
                    print(f"    Top 'To' Addresses:")
                    for addr, count in top_to:
                        print(f"      - {addr}: {count} interactions")
                
                # Check for sandwich patterns (same block, multiple transactions)
                blocks_with_txs = defaultdict(list)
                for tx in recent_txs:
                    block_hex = tx.get('blockNum', '0x0')
                    if block_hex and block_hex != '0x0':
                        block_num = int(block_hex, 16)
                        blocks_with_txs[block_num].append(tx)
                
                sandwich_blocks = {b: txs for b, txs in blocks_with_txs.items() if len(txs) >= 3}
                if sandwich_blocks:
                    print(f"\n  Sandwich Patterns Detected:")
                    print(f"    Blocks with 3+ transactions: {len(sandwich_blocks)}")
                    for block, txs in list(sandwich_blocks.items())[:3]:
                        print(f"      Block {block}: {len(txs)} transactions")
                        # Show assets in this block
                        block_assets = set(tx.get('asset', 'unknown') for tx in txs)
                        print(f"        Assets: {', '.join(list(block_assets)[:5])}")
            else:
                print("  No block information available")
        else:
            print("  No recent transactions found")
        
        print()
        print()

if __name__ == "__main__":
    analyze_bot_activity()






