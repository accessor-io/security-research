#!/usr/bin/env python3
"""
Web Directory and File Server Enumerator
Checks for accessible directories, files, and services
"""

import urllib.request
import urllib.error
import ssl
import json
from datetime import datetime

# Working IPs with HTTP/HTTPS or SSH
TARGETS = [
    {"ip": "102.68.86.112", "protocols": ["http", "https", "ssh"], "country": "ZA"},
    {"ip": "34.228.70.126", "protocols": ["ssh"], "country": "US", "hostname": "ec2-34-228-70-126.compute-1.amazonaws.com"},
    {"ip": "8.208.98.161", "protocols": ["ssh"], "country": "SG"},
    {"ip": "65.86.166.103", "protocols": ["ssh"], "country": "US"},
]

# Common web paths to check
WEB_PATHS = [
    '/',
    '/admin',
    '/administrator',
    '/login',
    '/dashboard',
    '/api',
    '/files',
    '/uploads',
    '/download',
    '/downloads',
    '/backup',
    '/backups',
    '/data',
    '/share',
    '/shared',
    '/public',
    '/private',
    '/docs',
    '/documents',
    '/media',
    '/images',
    '/assets',
    '/static',
    '/tmp',
    '/temp',
    '/.git',
    '/.env',
    '/config',
    '/config.php',
    '/wp-admin',
    '/phpmyadmin',
    '/webmail',
    '/ftp',
    '/sftp',
    '/server-status',
    '/server-info',
    '/.well-known',
    '/robots.txt',
    '/sitemap.xml',
    '/.DS_Store',
    '/web.config',
    '/error_log',
]

def check_url(url, timeout=5):
    """Check if URL is accessible"""
    try:
        # Disable SSL verification
        ctx = ssl.create_default_context()
        ctx.check_hostname = False
        ctx.verify_mode = ssl.CERT_NONE
        
        req = urllib.request.Request(url, headers={
            'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'
        })
        
        response = urllib.request.urlopen(req, timeout=timeout, context=ctx)
        
        return {
            'accessible': True,
            'status': response.status,
            'headers': dict(response.headers),
            'content_length': response.headers.get('Content-Length', 'Unknown'),
            'content_type': response.headers.get('Content-Type', 'Unknown'),
            'server': response.headers.get('Server', 'Unknown')
        }
        
    except urllib.error.HTTPError as e:
        return {
            'accessible': False,
            'status': e.code,
            'error': str(e.reason)
        }
    except urllib.error.URLError as e:
        return {
            'accessible': False,
            'error': str(e.reason)
        }
    except Exception as e:
        return {
            'accessible': False,
            'error': str(e)
        }

def enumerate_web_directories(ip, protocol='http'):
    """Enumerate web directories"""
    print(f"\n{'='*70}")
    print(f"Enumerating: {protocol}://{ip}")
    print(f"{'='*70}")
    
    results = {
        'ip': ip,
        'protocol': protocol,
        'timestamp': datetime.now().isoformat(),
        'accessible_paths': [],
        'interesting_findings': []
    }
    
    for path in WEB_PATHS:
        url = f"{protocol}://{ip}{path}"
        print(f"  [*] Checking: {path}...", end='')
        
        result = check_url(url, timeout=3)
        
        if result.get('accessible'):
            print(f" ✓ ACCESSIBLE (Status: {result['status']})")
            
            finding = {
                'path': path,
                'url': url,
                'status': result['status'],
                'content_length': result['content_length'],
                'content_type': result['content_type'],
                'server': result['server']
            }
            
            results['accessible_paths'].append(finding)
            
            # Flag interesting findings
            if path in ['/.git', '/.env', '/config.php', '/backup', '/backups']:
                results['interesting_findings'].append(f"SENSITIVE: {path}")
                print(f"      [!] SENSITIVE FILE/DIRECTORY!")
            
            if result['status'] == 200 and result['content_length'] != '0':
                print(f"      Content-Length: {result['content_length']}")
                print(f"      Content-Type: {result['content_type']}")
        
        elif result.get('status') in [301, 302, 303, 307, 308]:
            print(f" → REDIRECT ({result['status']})")
        elif result.get('status') == 403:
            print(f" 🔒 FORBIDDEN")
            results['accessible_paths'].append({
                'path': path,
                'url': url,
                'status': 403,
                'note': 'Exists but forbidden'
            })
        elif result.get('status') == 401:
            print(f" 🔐 AUTH REQUIRED")
            results['accessible_paths'].append({
                'path': path,
                'url': url,
                'status': 401,
                'note': 'Requires authentication'
            })
        else:
            print(f" ✗")
    
    return results

def check_directory_listing(ip, protocol='http'):
    """Check if directory listing is enabled"""
    print(f"\n  [*] Checking for directory listing...")
    
    test_dirs = ['/files/', '/uploads/', '/backup/', '/data/', '/tmp/']
    
    for dir_path in test_dirs:
        url = f"{protocol}://{ip}{dir_path}"
        result = check_url(url)
        
        if result.get('accessible') and result.get('content_type', '').startswith('text/html'):
            print(f"    [+] {dir_path} may have directory listing")
            
            # Try to fetch content to check
            try:
                ctx = ssl.create_default_context()
                ctx.check_hostname = False
                ctx.verify_mode = ssl.CERT_NONE
                req = urllib.request.Request(url, headers={'User-Agent': 'Mozilla/5.0'})
                response = urllib.request.urlopen(req, timeout=3, context=ctx)
                content = response.read(500).decode('utf-8', errors='ignore')
                
                if 'Index of' in content or 'Directory listing' in content:
                    print(f"      [!] CONFIRMED: Directory listing enabled!")
                    return True
            except:
                pass

def check_common_files(ip, protocol='http'):
    """Check for common configuration/sensitive files"""
    print(f"\n  [*] Checking for sensitive files...")
    
    sensitive_files = [
        '/.env',
        '/.git/config',
        '/config.php',
        '/configuration.php',
        '/web.config',
        '/wp-config.php',
        '/.htaccess',
        '/phpinfo.php',
        '/info.php',
        '/test.php',
        '/backup.sql',
        '/database.sql',
        '/dump.sql',
        '/.bash_history',
        '/.ssh/id_rsa',
        '/.ssh/authorized_keys',
    ]
    
    found_files = []
    
    for file_path in sensitive_files:
        url = f"{protocol}://{ip}{file_path}"
        result = check_url(url)
        
        if result.get('accessible') or result.get('status') == 403:
            print(f"    [!] {file_path} - Status: {result.get('status', 'Unknown')}")
            found_files.append(file_path)
    
    return found_files

def main():
    print("="*70)
    print("WEB DIRECTORY & FILE SERVER ENUMERATOR")
    print("="*70)
    print(f"Starting enumeration: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}")
    print("="*70)
    
    all_results = []
    
    for target in TARGETS:
        ip = target['ip']
        protocols = target['protocols']
        
        print(f"\n\n{'='*70}")
        print(f"TARGET: {ip} ({target['country']})")
        print(f"Available Protocols: {', '.join(protocols)}")
        if 'hostname' in target:
            print(f"Hostname: {target['hostname']}")
        print(f"{'='*70}")
        
        # Test HTTP if available
        if 'http' in protocols:
            results = enumerate_web_directories(ip, 'http')
            check_directory_listing(ip, 'http')
            check_common_files(ip, 'http')
            all_results.append(results)
        
        # Test HTTPS if available
        if 'https' in protocols:
            results = enumerate_web_directories(ip, 'https')
            check_directory_listing(ip, 'https')
            check_common_files(ip, 'https')
            all_results.append(results)
        
        # Note about SSH
        if 'ssh' in protocols and 'http' not in protocols and 'https' not in protocols:
            print(f"\n  [*] SSH available but no web services")
            print(f"      SSH access requires credentials")
            print(f"      Cannot enumerate without authentication")
    
    # Summary
    print(f"\n\n{'='*70}")
    print("ENUMERATION SUMMARY")
    print(f"{'='*70}")
    
    total_accessible = sum(len(r['accessible_paths']) for r in all_results)
    total_interesting = sum(len(r['interesting_findings']) for r in all_results)
    
    print(f"\nTotal Accessible Paths: {total_accessible}")
    print(f"Total Interesting Findings: {total_interesting}")
    
    if total_interesting > 0:
        print(f"\n[!] SENSITIVE PATHS FOUND:")
        for result in all_results:
            for finding in result['interesting_findings']:
                print(f"    {result['ip']}: {finding}")
    
    # Save results
    output_file = f"web_enumeration_results_{datetime.now().strftime('%Y%m%d_%H%M%S')}.json"
    with open(output_file, 'w') as f:
        json.dump(all_results, f, indent=2)
    
    print(f"\n[+] Results saved to: {output_file}")
    print("="*70)
    
    return all_results

if __name__ == "__main__":
    try:
        results = main()
    except KeyboardInterrupt:
        print("\n\n[!] Enumeration interrupted")
    except Exception as e:
        print(f"\n[!] Error: {str(e)}")
        import traceback
        traceback.print_exc()

