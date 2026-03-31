#!/usr/bin/env python3

import requests
import re
import time
import concurrent.futures
from urllib.parse import urlparse
import os

def find_32byte_hex_strings(text):
    """Find 32-byte hex strings (64 hex characters)"""
    pattern = r'\b[a-fA-F0-9]{64}\b'
    return re.findall(pattern, text)

def find_ethereum_addresses(text):
    """Find Ethereum addresses (42 characters starting with 0x)"""
    pattern = r'\b0x[a-fA-F0-9]{40}\b'
    return re.findall(pattern, text)

def check_url_for_hex(url, timeout=10):
    """Check a single URL for hex strings"""
    try:
        headers = {
            'User-Agent': 'Mozilla/5.0 (compatible; AnalysisBot/1.0)'
        }

        response = requests.get(url, timeout=timeout, headers=headers)

        if response.status_code != 200:
            return {
                'url': url,
                'status': f'HTTP {response.status_code}',
                'hex_strings': [],
                'eth_addresses': []
            }

        content = response.text

        hex_strings = find_32byte_hex_strings(content)
        eth_addresses = find_ethereum_addresses(content)

        return {
            'url': url,
            'status': 'success',
            'hex_strings': hex_strings,
            'eth_addresses': eth_addresses,
            'content_length': len(content)
        }

    except Exception as e:
        return {
            'url': url,
            'status': f'error: {str(e)}',
            'hex_strings': [],
            'eth_addresses': []
        }

def process_batch(urls, batch_num, total_batches):
    """Process a batch of URLs"""
    results = []
    print(f"\n=== Processing batch {batch_num}/{total_batches} ({len(urls)} URLs) ===")

    with concurrent.futures.ThreadPoolExecutor(max_workers=10) as executor:
        future_to_url = {executor.submit(check_url_for_hex, url): url for url in urls}
        completed = 0

        for future in concurrent.futures.as_completed(future_to_url):
            completed += 1
            result = future.result()
            results.append(result)

            # Show progress for URLs with findings
            if result['hex_strings'] or result['eth_addresses']:
                print(f"✓ Found in {result['url'][:60]}...: {len(result['hex_strings'])} hex, {len(result['eth_addresses'])} eth")

            if completed % 10 == 0:
                print(f"  Progress: {completed}/{len(urls)} URLs checked")

    return results

def main():
    # Read all URLs - try multiple approaches
    urls = []

    try:
        with open('/Users/acc/misc/superform-exploit/chatlogs/urls', 'r', encoding='utf-8', errors='replace') as f:
            lines = f.readlines()

        print(f"Read {len(lines)} lines from file")

        for i, line in enumerate(lines):
            line = line.strip()
            # Check for URLs (more permissive check)
            if line and ('http://' in line or 'https://' in line):
                urls.append(line)
                if len(urls) <= 5:  # Show first few for debugging
                    print(f"Found URL {len(urls)}: {line[:80]}...")

    except Exception as e:
        print(f"Error reading URLs file: {e}")
        return

    print(f"\nTotal URLs found: {len(urls)}")

    if not urls:
        print("No URLs found. Let me try a different approach...")
        # Try reading the file as binary
        try:
            with open('/Users/acc/misc/superform-exploit/chatlogs/urls', 'rb') as f:
                content = f.read()
                text = content.decode('utf-8', errors='replace')
                lines = text.split('\n')

            for line in lines:
                line = line.strip()
                if line and ('http://' in line or 'https://' in line):
                    urls.append(line)

            print(f"Binary read found {len(urls)} URLs")
        except Exception as e2:
            print(f"Binary read also failed: {e2}")
            return

    if not urls:
        print("Still no URLs found. Checking file contents...")
        try:
            with open('/Users/acc/misc/superform-exploit/chatlogs/urls', 'r', encoding='utf-8', errors='replace') as f:
                content = f.read()
                print(f"File content preview (first 500 chars):")
                print(repr(content[:500]))
        except Exception as e:
            print(f"Cannot read file: {e}")
        return

    # Filter out obvious non-promising URLs to prioritize
    priority_urls = []
    other_urls = []

    for url in urls:
        parsed = urlparse(url)
        domain = parsed.netloc.lower()

        # Prioritize URLs that are more likely to contain hex strings
        if any(keyword in url.lower() for keyword in ['.js', 'api', 'contract', 'address', 'tx', 'blockchain', 'web3']):
            priority_urls.append(url)
        elif not any(skip_domain in domain for skip_domain in ['wikipedia.org', 'wikimedia.org']):
            priority_urls.append(url)
        else:
            other_urls.append(url)

    print(f"Priority URLs: {len(priority_urls)}")
    print(f"Other URLs: {len(other_urls)}")

    # For testing, let's just check the first few URLs to verify the approach works
    test_urls = urls[:10] if len(urls) > 10 else urls
    print(f"\n🧪 Testing with first {len(test_urls)} URLs...")

    results = process_batch(test_urls, 1, 1)
    successful_checks = [r for r in results if r['status'] == 'success']
    urls_with_hex = [r for r in results if r['hex_strings']]
    urls_with_eth = [r for r in results if r['eth_addresses']]

    print(f"\n🧪 TEST RESULTS:")
    print(f"Test URLs checked: {len(results)}")
    print(f"Successful requests: {len(successful_checks)}")
    print(f"URLs with 32-byte hex strings: {len(urls_with_hex)}")
    print(f"URLs with Ethereum addresses: {len(urls_with_eth)}")

    # Ask user if they want to continue with all URLs
    total_urls = len(urls)
    if total_urls > 10:
        print(f"\n⚠️  This will check {total_urls} URLs total. This may take several hours.")
        print("Do you want to continue with ALL URLs? (This will be very time and resource intensive)")
        print("For now, showing test results. Run with --all flag to check everything.")

    # Save test results
    with open('/Users/acc/misc/superform-exploit/test_urls_hex_check.txt', 'w') as f:
        f.write("=== TEST URL HEX CHECK RESULTS ===\n\n")
        f.write(f"Test URLs checked: {len(results)}\n")
        f.write(f"Successful requests: {len(successful_checks)}\n")
        f.write(f"URLs with hex strings: {len(urls_with_hex)}\n")
        f.write(f"URLs with ETH addresses: {len(urls_with_eth)}\n\n")

        for result in results:
            f.write(f"URL: {result['url']}\n")
            f.write(f"Status: {result['status']}\n")
            if result['hex_strings']:
                f.write(f"Hex strings: {result['hex_strings']}\n")
            if result['eth_addresses']:
                f.write(f"ETH addresses: {result['eth_addresses']}\n")
            f.write("\n")

    print(f"\n📄 Test results saved to: test_urls_hex_check.txt")

if __name__ == "__main__":
    main()
