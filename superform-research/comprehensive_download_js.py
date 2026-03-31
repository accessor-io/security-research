#!/usr/bin/env python3

import requests
import os
from urllib.parse import urlparse
import time

# Read all the .js URLs
with open('/Users/acc/misc/superform-exploit/complete_js_urls_manual.txt', 'r') as f:
    all_urls = [line.strip() for line in f if line.strip() and not line.startswith('#')]

print(f"Found {len(all_urls)} JavaScript URLs to download")

# Create directory for downloads
download_dir = '/Users/acc/misc/superform-exploit/comprehensive_downloaded_js'
os.makedirs(download_dir, exist_ok=True)

downloaded = 0
failed = 0
skipped = 0

for i, url in enumerate(all_urls):
    try:
        print(f"[{i+1}/{len(all_urls)}] Downloading: {url}")

        # Create a meaningful filename
        parsed_url = urlparse(url)
        path_parts = parsed_url.path.strip('/').split('/')
        domain = parsed_url.netloc.replace('.', '_').replace('-', '_')

        # Create a filename from the path
        if path_parts and path_parts[-1]:
            filename = f"{domain}_{path_parts[-1]}"
        else:
            # Fallback filename
            filename = f"{domain}_file_{abs(hash(url)) % 10000}.js"

        # Ensure unique filename
        base_filename = filename
        counter = 1
        while os.path.exists(os.path.join(download_dir, filename)):
            name_part = base_filename.rsplit('.', 1)[0] if '.' in base_filename else base_filename
            ext_part = base_filename.rsplit('.', 1)[1] if '.' in base_filename else 'js'
            filename = f"{name_part}_{counter}.{ext_part}"
            counter += 1

        filepath = os.path.join(download_dir, filename)

        response = requests.get(url, timeout=30)

        if response.status_code == 200:
            with open(filepath, 'wb') as f:
                f.write(response.content)

            print(f"  ✓ Saved to: {filename} ({len(response.content)} bytes)")
            downloaded += 1
        else:
            print(f"  ✗ Failed with status code: {response.status_code}")
            failed += 1

        # Small delay to be respectful to servers
        time.sleep(0.1)

    except Exception as e:
        print(f"  ✗ Error downloading {url}: {str(e)}")
        failed += 1

print(f"\nDownload complete:")
print(f"  Successfully downloaded: {downloaded}")
print(f"  Failed: {failed}")
print(f"  Skipped: {skipped}")
print(f"  Total processed: {len(all_urls)}")
print(f"  Files saved to: {download_dir}")
