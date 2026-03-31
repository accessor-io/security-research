#!/usr/bin/env python3

# Script to find all URLs containing "~/"" and their indices

def find_tilde_urls():
    """Find all URLs containing ~/ and their positions"""
    tilde_urls = []

    try:
        with open('/Users/acc/misc/superform-exploit/chatlogs/urls', 'r', encoding='utf-8', errors='replace') as f:
            for line_num, line in enumerate(f, 1):
                line = line.strip()
                if '~/' in line:
                    # Find the position of ~/ in the URL
                    tilde_pos = line.find('~/')
                    tilde_urls.append({
                        'line': line_num,
                        'url': line,
                        'tilde_index': tilde_pos
                    })
    except Exception as e:
        print(f"Error reading file: {e}")

    return tilde_urls

if __name__ == "__main__":
    urls = find_tilde_urls()

    print(f"Found {len(urls)} URLs containing '~/':\n")

    for i, url_info in enumerate(urls, 1):
        print(f"{i}. Line {url_info['line']}:")
        print(f"   URL: {url_info['url']}")
        print(f"   ~/ index: {url_info['tilde_index']}")
        print()

    # Save to file
    with open('/Users/acc/misc/superform-exploit/tilde_urls_analysis.txt', 'w') as f:
        f.write(f"Found {len(urls)} URLs containing '~/'\n\n")
        for i, url_info in enumerate(urls, 1):
            f.write(f"{i}. Line {url_info['line']}:\n")
            f.write(f"   URL: {url_info['url']}\n")
            f.write(f"   ~/ index: {url_info['tilde_index']}\n")
            f.write("\n")

    print(f"Results saved to tilde_urls_analysis.txt")
