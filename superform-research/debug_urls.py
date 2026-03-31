#!/usr/bin/env python3

# Debug script to understand what's in the URLs file

def debug_file():
    print("=== DEBUGGING URLS FILE ===")

    # Check file stats
    import os
    file_path = '/Users/acc/misc/superform-exploit/chatlogs/urls'
    stat = os.stat(file_path)
    print(f"File size: {stat.st_size} bytes")
    print(f"File exists: {os.path.exists(file_path)}")

    # Try different reading methods
    print("\n1. Reading as text (utf-8):")
    try:
        with open(file_path, 'r', encoding='utf-8') as f:
            content = f.read()
            print(f"Content length: {len(content)}")
            print(f"First 200 chars: {repr(content[:200])}")
            lines = content.split('\n')
            print(f"Number of lines: {len(lines)}")
            for i, line in enumerate(lines[:10]):
                print(f"Line {i+1}: {repr(line)}")
    except Exception as e:
        print(f"Error: {e}")

    print("\n2. Reading as binary:")
    try:
        with open(file_path, 'rb') as f:
            content = f.read()
            print(f"Binary content length: {len(content)}")
            print(f"First 200 bytes: {content[:200]}")
            text = content.decode('utf-8', errors='replace')
            print(f"Decoded text length: {len(text)}")
            print(f"First 200 chars of decoded: {repr(text[:200])}")
    except Exception as e:
        print(f"Error: {e}")

    print("\n3. Line by line reading:")
    try:
        with open(file_path, 'r', encoding='utf-8', errors='replace') as f:
            line_count = 0
            url_count = 0
            for line in f:
                line_count += 1
                line = line.strip()
                if line:
                    print(f"Line {line_count}: {repr(line)}")
                    if 'http' in line:
                        url_count += 1
                        print(f"  -> URL found!")
                if line_count >= 10:
                    break
            print(f"URLs found in first 10 lines: {url_count}")
    except Exception as e:
        print(f"Error: {e}")

if __name__ == "__main__":
    debug_file()
