#!/usr/bin/env python3
"""
SMB Directory Traversal and Enumeration Tool
Connects to SMB shares, enumerates directories, and catalogs accessible content
"""

import subprocess
import json
from datetime import datetime
import sys
import os
import re

# IPs with SMB port 445 open from vulnerability scan
SMB_TARGETS = [
    {"ip": "184.174.58.68", "country": "US", "type": "Hosting", "asn": "AS21769"},
    {"ip": "162.209.151.139", "country": "US", "type": "Hosting", "asn": "AS40065"},
    {"ip": "102.68.86.112", "country": "ZA", "type": "Hosting", "asn": "AS327813"},
    {"ip": "34.228.70.126", "country": "US", "type": "AWS-cloud", "asn": "AS14618"},
    {"ip": "60.251.238.228", "country": "TW", "type": "Residential", "asn": "AS3462"},
    {"ip": "8.208.98.161", "country": "SG", "type": "Alibaba-cloud", "asn": "AS45102"},
    {"ip": "36.228.78.238", "country": "TW", "type": "Residential", "asn": "AS3462"},
    {"ip": "150.107.202.79", "country": "IN", "type": "Hosting", "asn": "AS43513"},
    {"ip": "65.86.166.103", "country": "US", "type": "Hosting", "asn": "AS7029"},
    {"ip": "114.34.210.107", "country": "TW", "type": "Residential", "asn": "AS3462"},
    {"ip": "104.239.106.23", "country": "GB", "type": "LT-owned", "asn": "AS205659"},
    {"ip": "154.6.50.22", "country": "US", "type": "Mauritius-proxy", "asn": "AS21743"},
]

class SMBEnumerator:
    def __init__(self, target):
        self.ip = target["ip"]
        self.country = target["country"]
        self.type = target["type"]
        self.asn = target["asn"]
        self.results = {
            "ip": self.ip,
            "country": self.country,
            "type": self.type,
            "asn": self.asn,
            "timestamp": datetime.now().isoformat(),
            "accessible": False,
            "shares": [],
            "enumerated_shares": [],
            "total_files_found": 0,
            "total_dirs_found": 0,
            "sensitive_files": [],
            "errors": []
        }
    
    def enumerate_shares(self):
        """Enumerate available SMB shares"""
        print(f"  [*] Enumerating shares on {self.ip}...")
        try:
            # Try anonymous share listing
            cmd = f"smbclient -L //{self.ip} -N 2>&1"
            result = subprocess.run(cmd, shell=True, capture_output=True, text=True, timeout=10)
            
            output = result.stdout + result.stderr
            shares = []
            
            # Parse output for shares
            lines = output.split('\n')
            in_share_section = False
            
            for line in lines:
                if 'Sharename' in line or 'Share' in line:
                    in_share_section = True
                    continue
                
                if in_share_section and line.strip():
                    # Match share lines (format: "ShareName    Type    Comment")
                    parts = line.split()
                    if len(parts) >= 2 and not line.startswith('-'):
                        share_name = parts[0]
                        share_type = parts[1] if len(parts) > 1 else "Unknown"
                        
                        # Skip special shares typically not browseable
                        if share_name not in ['IPC$', 'print$'] and not share_name.endswith('$'):
                            shares.append({
                                "name": share_name,
                                "type": share_type,
                                "accessible": None,
                                "contents": []
                            })
                            print(f"    [+] Found share: {share_name} ({share_type})")
            
            # Also try common default shares
            common_shares = ['C$', 'ADMIN$', 'Users', 'Public', 'Share', 'Data', 'Backup']
            for share in common_shares:
                if share not in [s["name"] for s in shares]:
                    shares.append({
                        "name": share,
                        "type": "Disk",
                        "accessible": None,
                        "contents": []
                    })
            
            self.results["shares"] = shares
            
            if shares:
                self.results["accessible"] = True
                print(f"    [+] Found {len(shares)} potential shares")
                return shares
            else:
                print(f"    [-] No accessible shares found")
                return []
                
        except subprocess.TimeoutExpired:
            error_msg = "Share enumeration timeout"
            self.results["errors"].append(error_msg)
            print(f"    [!] TIMEOUT: {error_msg}")
            return []
        except Exception as e:
            error_msg = f"Share enumeration failed: {str(e)}"
            self.results["errors"].append(error_msg)
            print(f"    [!] ERROR: {error_msg}")
            return []
    
    def list_share_contents(self, share_name, path="", max_depth=3, current_depth=0):
        """Recursively list contents of a share"""
        if current_depth >= max_depth:
            return []
        
        try:
            # Build SMB path
            smb_path = f"//{self.ip}/{share_name}"
            if path:
                smb_path += "/" + path
            
            # Try to list directory
            cmd = f"smbclient //{self.ip}/{share_name} -N -c 'ls {path}' 2>&1"
            result = subprocess.run(cmd, shell=True, capture_output=True, text=True, timeout=15)
            
            output = result.stdout + result.stderr
            
            # Check for access denied
            if "NT_STATUS_ACCESS_DENIED" in output or "LOGON_FAILURE" in output:
                return None  # Access denied
            
            if "NT_STATUS_BAD_NETWORK_NAME" in output or "NT_STATUS_OBJECT_NAME_NOT_FOUND" in output:
                return None  # Share doesn't exist
            
            # Parse directory listing
            entries = []
            lines = output.split('\n')
            
            for line in lines:
                line = line.strip()
                
                # Match typical smbclient output format
                # Example: "  filename.txt    A    12345  Thu Jan 30 12:34:56 2026"
                if line and not line.startswith('.') and not 'blocks of size' in line.lower():
                    # Extract filename and attributes
                    parts = line.split()
                    if len(parts) >= 2:
                        filename = parts[0]
                        attributes = parts[1] if len(parts) > 1 else ""
                        
                        # Skip . and ..
                        if filename in ['.', '..']:
                            continue
                        
                        is_dir = 'D' in attributes
                        
                        entry = {
                            "name": filename,
                            "path": f"{path}/{filename}" if path else filename,
                            "is_directory": is_dir,
                            "attributes": attributes
                        }
                        
                        entries.append(entry)
                        
                        # Check for sensitive files
                        if self.is_sensitive_file(filename):
                            self.results["sensitive_files"].append({
                                "share": share_name,
                                "path": entry["path"],
                                "filename": filename
                            })
                        
                        # Recursively traverse directories
                        if is_dir and current_depth < max_depth - 1:
                            subpath = entry["path"]
                            sub_entries = self.list_share_contents(share_name, subpath, max_depth, current_depth + 1)
                            if sub_entries:
                                entry["contents"] = sub_entries
            
            return entries
            
        except subprocess.TimeoutExpired:
            print(f"    [!] Timeout listing {share_name}/{path}")
            return []
        except Exception as e:
            print(f"    [!] Error listing {share_name}/{path}: {str(e)}")
            return []
    
    def is_sensitive_file(self, filename):
        """Check if filename indicates sensitive content"""
        sensitive_patterns = [
            r'(?i)password',
            r'(?i)passwd',
            r'(?i)credential',
            r'(?i)secret',
            r'(?i)private',
            r'(?i)\.key$',
            r'(?i)\.pem$',
            r'(?i)\.pfx$',
            r'(?i)id_rsa',
            r'(?i)wallet',
            r'(?i)backup',
            r'(?i)confidential',
            r'(?i)\.env$',
            r'(?i)config\.php',
            r'(?i)web\.config',
            r'(?i)database',
            r'(?i)\.sql$',
            r'(?i)\.db$'
        ]
        
        for pattern in sensitive_patterns:
            if re.search(pattern, filename):
                return True
        return False
    
    def enumerate_share_directories(self, share):
        """Enumerate and traverse a specific share"""
        share_name = share["name"]
        print(f"  [*] Enumerating share: {share_name}")
        
        # Test if share is accessible
        contents = self.list_share_contents(share_name)
        
        if contents is None:
            print(f"    [-] Share '{share_name}' - ACCESS DENIED")
            share["accessible"] = False
            return False
        elif contents == []:
            print(f"    [~] Share '{share_name}' - Empty or inaccessible")
            share["accessible"] = False
            return False
        else:
            print(f"    [+] Share '{share_name}' - ACCESSIBLE!")
            share["accessible"] = True
            share["contents"] = contents
            
            # Count files and directories
            def count_items(items):
                files = 0
                dirs = 0
                for item in items:
                    if item["is_directory"]:
                        dirs += 1
                        if "contents" in item:
                            f, d = count_items(item["contents"])
                            files += f
                            dirs += d
                    else:
                        files += 1
                return files, dirs
            
            file_count, dir_count = count_items(contents)
            self.results["total_files_found"] += file_count
            self.results["total_dirs_found"] += dir_count
            
            print(f"    [+] Found {file_count} files and {dir_count} directories")
            
            # Show first few items
            for i, item in enumerate(contents[:5]):
                item_type = "DIR" if item["is_directory"] else "FILE"
                print(f"      - [{item_type}] {item['name']}")
            
            if len(contents) > 5:
                print(f"      ... and {len(contents) - 5} more items")
            
            self.results["enumerated_shares"].append(share_name)
            return True
    
    def test_null_session(self):
        """Test for null session access"""
        print(f"  [*] Testing null session access...")
        try:
            cmd = f"rpcclient -U '' -N {self.ip} -c 'enumdomusers' 2>&1"
            result = subprocess.run(cmd, shell=True, capture_output=True, text=True, timeout=10)
            
            output = result.stdout + result.stderr
            
            if "user:" in output.lower():
                print(f"    [+] NULL SESSION ACCESS - Users enumerated!")
                return True
            else:
                print(f"    [-] NULL SESSION denied or unavailable")
                return False
                
        except Exception as e:
            print(f"    [!] rpcclient not available or error: {str(e)}")
            return None
    
    def run_full_enumeration(self):
        """Execute complete SMB enumeration"""
        print(f"\n{'='*70}")
        print(f"Enumerating SMB on: {self.ip} ({self.country}) - {self.type}")
        print(f"ASN: {self.asn}")
        print(f"{'='*70}")
        
        # Step 1: Enumerate shares
        shares = self.enumerate_shares()
        
        if not shares:
            print(f"  [!] No shares found or SMB inaccessible")
            return self.results
        
        # Step 2: Test null session
        self.test_null_session()
        
        # Step 3: Try to enumerate each share
        print(f"\n  [*] Attempting to enumerate share contents...")
        for share in shares:
            self.enumerate_share_directories(share)
        
        # Summary
        print(f"\n  [*] Enumeration Summary:")
        print(f"    - Total Shares Found: {len(shares)}")
        accessible_shares = [s for s in shares if s.get("accessible")]
        print(f"    - Accessible Shares: {len(accessible_shares)}")
        print(f"    - Total Files Found: {self.results['total_files_found']}")
        print(f"    - Total Directories Found: {self.results['total_dirs_found']}")
        print(f"    - Sensitive Files Found: {len(self.results['sensitive_files'])}")
        
        if self.results['sensitive_files']:
            print(f"\n    [!] SENSITIVE FILES DETECTED:")
            for sf in self.results['sensitive_files'][:10]:
                print(f"      - {sf['share']}/{sf['path']}")
            if len(self.results['sensitive_files']) > 10:
                print(f"      ... and {len(self.results['sensitive_files']) - 10} more")
        
        return self.results


def main():
    print("="*70)
    print("SMB DIRECTORY TRAVERSAL AND ENUMERATION TOOL")
    print("="*70)
    print(f"Enumerating {len(SMB_TARGETS)} targets with SMB exposed")
    print(f"Enumeration started: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}")
    print("="*70)
    
    # Check for required tools
    print("\n[*] Checking for required tools...")
    tools_available = {"smbclient": False, "rpcclient": False}
    
    try:
        subprocess.run("smbclient --version", shell=True, capture_output=True, timeout=5)
        tools_available["smbclient"] = True
        print("  [+] smbclient found")
    except:
        print("  [!] smbclient NOT FOUND - install with: brew install samba")
    
    try:
        subprocess.run("rpcclient --version", shell=True, capture_output=True, timeout=5)
        tools_available["rpcclient"] = True
        print("  [+] rpcclient found")
    except:
        print("  [!] rpcclient not found (optional)")
    
    if not tools_available["smbclient"]:
        print("\n[!] ERROR: smbclient is required for SMB enumeration")
        print("[!] Install with: brew install samba")
        return None
    
    all_results = []
    
    # Enumerate each IP
    for target in SMB_TARGETS:
        enumerator = SMBEnumerator(target)
        results = enumerator.run_full_enumeration()
        all_results.append(results)
    
    # Generate comprehensive summary
    print("\n" + "="*70)
    print("SMB ENUMERATION SUMMARY REPORT")
    print("="*70)
    
    accessible_count = sum(1 for r in all_results if r["accessible"])
    total_files = sum(r["total_files_found"] for r in all_results)
    total_dirs = sum(r["total_dirs_found"] for r in all_results)
    total_sensitive = sum(len(r["sensitive_files"]) for r in all_results)
    
    print(f"\nOverall Statistics:")
    print(f"  Total IPs Tested: {len(all_results)}")
    print(f"  IPs with Accessible SMB: {accessible_count}")
    print(f"  Total Files Discovered: {total_files}")
    print(f"  Total Directories Discovered: {total_dirs}")
    print(f"  Total Sensitive Files Found: {total_sensitive}")
    
    print(f"\nMost Exposed Systems:")
    exposed = [r for r in all_results if r["accessible"]]
    exposed.sort(key=lambda x: x["total_files_found"], reverse=True)
    
    for i, result in enumerate(exposed[:10], 1):
        shares_count = len([s for s in result["shares"] if s.get("accessible")])
        print(f"  {i}. {result['ip']} ({result['country']}) - "
              f"{shares_count} accessible shares, "
              f"{result['total_files_found']} files, "
              f"{len(result['sensitive_files'])} sensitive")
    
    if total_sensitive > 0:
        print(f"\n[!] CRITICAL: {total_sensitive} SENSITIVE FILES FOUND ACROSS ALL SYSTEMS")
        print(f"[!] These systems may contain credentials, keys, or confidential data!")
    
    # Save detailed results to JSON
    output_file = f"smb_enumeration_results_{datetime.now().strftime('%Y%m%d_%H%M%S')}.json"
    with open(output_file, 'w') as f:
        json.dump(all_results, f, indent=2)
    
    print(f"\n[+] Detailed results saved to: {output_file}")
    
    # Also save a human-readable report
    report_file = f"smb_enumeration_report_{datetime.now().strftime('%Y%m%d_%H%M%S')}.txt"
    with open(report_file, 'w') as f:
        f.write("SMB ENUMERATION DETAILED REPORT\n")
        f.write("="*70 + "\n\n")
        
        for result in all_results:
            f.write(f"IP: {result['ip']} ({result['country']}) - {result['type']}\n")
            f.write(f"ASN: {result['asn']}\n")
            f.write(f"Accessible: {result['accessible']}\n")
            
            if result['accessible']:
                f.write(f"Enumerated Shares: {', '.join(result['enumerated_shares'])}\n")
                f.write(f"Files Found: {result['total_files_found']}\n")
                f.write(f"Directories Found: {result['total_dirs_found']}\n")
                
                if result['sensitive_files']:
                    f.write(f"\nSENSITIVE FILES:\n")
                    for sf in result['sensitive_files']:
                        f.write(f"  - {sf['share']}/{sf['path']}\n")
            
            f.write("\n" + "-"*70 + "\n\n")
    
    print(f"[+] Human-readable report saved to: {report_file}")
    print("="*70)
    
    return all_results


if __name__ == "__main__":
    try:
        results = main()
    except KeyboardInterrupt:
        print("\n\n[!] Enumeration interrupted by user")
        sys.exit(1)
    except Exception as e:
        print(f"\n[!] Fatal error: {str(e)}")
        import traceback
        traceback.print_exc()
        sys.exit(1)

