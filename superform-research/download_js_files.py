#!/usr/bin/env python3

import requests
import os
from urllib.parse import urlparse

# Read the URLs from the file
with open('/Users/acc/misc/superform-exploit/js_urls.txt', 'r') as f:
    urls = [line.strip() for line in f if line.strip() and not line.startswith('#')]

print(f"Found {len(urls)} JavaScript URLs to download")

# Create directory for downloads
download_dir = '/Users/acc/misc/superform-exploit/downloaded_js_files'
os.makedirs(download_dir, exist_ok=True)

downloaded = 0
failed = 0

for url in urls:
    try:
        print(f"Downloading: {url}")
        response = requests.get(url, timeout=30)

        if response.status_code == 200:
            # Extract filename from URL
            parsed_url = urlparse(url)
            filename = os.path.basename(parsed_url.path)
            if not filename:
                # If no filename in path, create one from query params or use a hash
                filename = f"file_{abs(hash(url)) % 10000}.js"

            filepath = os.path.join(download_dir, filename)
            with open(filepath, 'wb') as f:
                f.write(response.content)

            print(f"  ✓ Saved to: {filepath}")
            downloaded += 1
        else:
            print(f"  ✗ Failed with status code: {response.status_code}")
            failed += 1

    except Exception as e:
        print(f"  ✗ Error downloading {url}: {str(e)}")
        failed += 1

print(f"\nDownload complete:")
print(f"  Successfully downloaded: {downloaded}")
print(f"  Failed: {failed}")
print(f"  Files saved to: {download_dir}")
