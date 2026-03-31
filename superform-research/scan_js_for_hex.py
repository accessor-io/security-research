#!/usr/bin/env python3

import os
import re
from pathlib import Path

def find_32byte_hex_strings(text):
    """Find 32-byte hex strings (64 hex characters)"""
    # 32 bytes = 64 hex characters
    pattern = r'\b[a-fA-F0-9]{64}\b'
    return re.findall(pattern, text)

def find_ethereum_addresses(text):
    """Find Ethereum addresses (42 characters starting with 0x)"""
    pattern = r'\b0x[a-fA-F0-9]{40}\b'
    return re.findall(pattern, text)

def scan_file_for_hex(filepath):
    """Scan a file for hex strings"""
    try:
        with open(filepath, 'r', encoding='utf-8', errors='ignore') as f:
            content = f.read()

        hex_strings_64 = find_32byte_hex_strings(content)
        eth_addresses = find_ethereum_addresses(content)

        return {
            'file': filepath,
            'hex_64_count': len(hex_strings_64),
            'hex_64_strings': hex_strings_64[:10],  # Limit to first 10
            'eth_addresses_count': len(eth_addresses),
            'eth_addresses': eth_addresses[:10]  # Limit to first 10
        }
    except Exception as e:
        return {
            'file': filepath,
            'error': str(e)
        }

def main():
    # Scan downloaded JS files
    js_dirs = [
        '/Users/acc/misc/superform-exploit/downloaded_js_files',
        '/Users/acc/misc/superform-exploit/comprehensive_downloaded_js'
    ]

    all_results = []

    for js_dir in js_dirs:
        if os.path.exists(js_dir):
            print(f"Scanning directory: {js_dir}")

            for js_file in Path(js_dir).rglob('*.js'):
                result = scan_file_for_hex(js_file)
                if result.get('hex_64_count', 0) > 0 or result.get('eth_addresses_count', 0) > 0:
                    all_results.append(result)
                    print(f"Found in {js_file.name}: {result.get('hex_64_count', 0)} 64-char hex, {result.get('eth_addresses_count', 0)} ETH addresses")

    # Print summary
    print(f"\n=== SUMMARY ===")
    print(f"Files with hex strings: {len(all_results)}")

    for result in all_results:
        print(f"\nFile: {Path(result['file']).name}")
        if 'error' in result:
            print(f"  Error: {result['error']}")
        else:
            print(f"  64-char hex strings: {result['hex_64_count']}")
            if result['hex_64_strings']:
                for hex_str in result['hex_64_strings'][:3]:  # Show first 3
                    print(f"    {hex_str}")
            print(f"  Ethereum addresses: {result['eth_addresses_count']}")
            if result['eth_addresses']:
                for addr in result['eth_addresses'][:3]:  # Show first 3
                    print(f"    {addr}")

if __name__ == "__main__":
    main()
