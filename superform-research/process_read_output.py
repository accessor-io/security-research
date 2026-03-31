#!/usr/bin/env python3

# Script to process Read tool output and extract .js URLs

def extract_js_from_read_output(read_output):
    """Extract .js URLs from Read tool output format"""
    lines = read_output.split('\n')
    js_urls = []

    for line in lines:
        # Look for lines that start with line numbers and contain URLs with .js
        if '|' in line and '.js' in line and 'https://' in line:
            # Extract the URL part after the |
            parts = line.split('|', 1)
            if len(parts) == 2:
                url = parts[1].strip()
                if url.startswith('https://') and '.js' in url:
                    js_urls.append(url)

    return js_urls

# Example usage:
# Copy the output from Read tool and paste it between the triple quotes below
read_output = """

"""

if read_output.strip():
    urls = extract_js_from_read_output(read_output)
    print(f"Found {len(urls)} .js URLs:")
    for url in urls:
        print(url)
else:
    print("Paste Read tool output between the triple quotes and run again.")
