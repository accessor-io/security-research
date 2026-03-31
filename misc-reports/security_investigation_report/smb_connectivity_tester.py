#!/usr/bin/env python3
"""
SMB Connectivity and Vulnerability Tester
Tests SMB (port 445) connectivity and checks for common vulnerabilities
"""

import socket
import subprocess
import json
from datetime import datetime
import sys
import struct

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

class SMBTester:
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
            "smb_accessible": False,
            "smb_version": None,
            "netbios_name": None,
            "shares_enumerated": False,
            "shares": [],
            "anonymous_access": False,
            "eternalblue_vulnerable": None,
            "errors": []
        }
    
    def test_smb_connection(self, timeout=5):
        """Test basic SMB connectivity on port 445"""
        print(f"  [*] Testing SMB connectivity to {self.ip}:445...")
        try:
            sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
            sock.settimeout(timeout)
            result = sock.connect_ex((self.ip, 445))
            sock.close()
            
            if result == 0:
                self.results["smb_accessible"] = True
                print(f"    [+] SMB port 445 is ACCESSIBLE")
                return True
            else:
                print(f"    [-] SMB port 445 is CLOSED or FILTERED")
                return False
        except Exception as e:
            error_msg = f"Connection test failed: {str(e)}"
            self.results["errors"].append(error_msg)
            print(f"    [!] ERROR: {error_msg}")
            return False
    
    def test_smb_negotiate(self, timeout=5):
        """Send SMB negotiate protocol request"""
        print(f"  [*] Testing SMB protocol negotiation...")
        try:
            sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
            sock.settimeout(timeout)
            sock.connect((self.ip, 445))
            
            # SMBv1 Negotiate Protocol Request
            # NetBIOS Session Service header
            negotiate_request = (
                b"\x00\x00\x00\x85"  # NetBIOS Session Service length
                b"\xff\x53\x4d\x42"  # SMB magic "\xffSMB"
                b"\x72"              # SMB command: Negotiate Protocol
                b"\x00\x00\x00\x00"  # NT Status
                b"\x18"              # Flags
                b"\x53\xc8"          # Flags2
                b"\x00\x00"          # Process ID High
                b"\x00\x00\x00\x00\x00\x00\x00\x00"  # Signature
                b"\x00\x00"          # Reserved
                b"\x00\x00"          # Tree ID
                b"\xff\xfe"          # Process ID
                b"\x00\x00"          # User ID
                b"\x00\x00"          # Multiplex ID
                b"\x00"              # Word Count
                b"\x62\x00"          # Byte Count
                b"\x02\x50\x43\x20\x4e\x45\x54\x57\x4f\x52\x4b\x20\x50\x52\x4f\x47\x52\x41\x4d\x20\x31\x2e\x30\x00"  # PC NETWORK PROGRAM 1.0
                b"\x02\x4c\x41\x4e\x4d\x41\x4e\x31\x2e\x30\x00"  # LANMAN1.0
                b"\x02\x57\x69\x6e\x64\x6f\x77\x73\x20\x66\x6f\x72\x20\x57\x6f\x72\x6b\x67\x72\x6f\x75\x70\x73\x20\x33\x2e\x31\x61\x00"  # Windows for Workgroups 3.1a
                b"\x02\x4c\x4d\x31\x2e\x32\x58\x30\x30\x32\x00"  # LM1.2X002
                b"\x02\x4c\x41\x4e\x4d\x41\x4e\x32\x2e\x31\x00"  # LANMAN2.1
                b"\x02\x4e\x54\x20\x4c\x4d\x20\x30\x2e\x31\x32\x00"  # NT LM 0.12
            )
            
            sock.send(negotiate_request)
            response = sock.recv(1024)
            sock.close()
            
            if len(response) > 0:
                # Check for SMB magic bytes in response
                if b"\xff\x53\x4d\x42" in response or b"\xfe\x53\x4d\x42" in response:
                    print(f"    [+] SMB protocol NEGOTIATED successfully")
                    
                    # Try to determine SMB version
                    if b"\xfe\x53\x4d\x42" in response:
                        self.results["smb_version"] = "SMBv2/v3"
                        print(f"    [+] Detected SMBv2/v3")
                    elif b"\xff\x53\x4d\x42" in response:
                        self.results["smb_version"] = "SMBv1"
                        print(f"    [+] Detected SMBv1 (VULNERABLE to EternalBlue)")
                        self.results["eternalblue_vulnerable"] = "LIKELY"
                    
                    return True
                else:
                    print(f"    [-] Unexpected response from SMB service")
                    return False
            else:
                print(f"    [-] No response from SMB service")
                return False
                
        except socket.timeout:
            error_msg = "SMB negotiation timeout"
            self.results["errors"].append(error_msg)
            print(f"    [!] TIMEOUT: {error_msg}")
            return False
        except Exception as e:
            error_msg = f"SMB negotiation failed: {str(e)}"
            self.results["errors"].append(error_msg)
            print(f"    [!] ERROR: {error_msg}")
            return False
    
    def test_with_smbclient(self):
        """Test SMB using smbclient command (if available)"""
        print(f"  [*] Testing with smbclient...")
        try:
            # Try anonymous listing of shares
            cmd = f"smbclient -L //{self.ip} -N -g 2>&1"
            result = subprocess.run(cmd, shell=True, capture_output=True, text=True, timeout=10)
            
            output = result.stdout + result.stderr
            
            if "NT_STATUS_ACCESS_DENIED" in output:
                print(f"    [+] SMB accessible but anonymous access DENIED")
                self.results["anonymous_access"] = False
                return True
            elif "Disk|" in output or "IPC|" in output:
                print(f"    [+] SMB accessible with ANONYMOUS access!")
                self.results["anonymous_access"] = True
                self.results["shares_enumerated"] = True
                
                # Extract shares
                shares = []
                for line in output.split('\n'):
                    if '|' in line:
                        parts = line.split('|')
                        if len(parts) >= 2:
                            shares.append(parts[1])
                
                self.results["shares"] = shares
                if shares:
                    print(f"    [+] Found {len(shares)} shares: {', '.join(shares)}")
                return True
            elif "Connection refused" in output or "Connection reset" in output:
                print(f"    [-] Connection refused by SMB service")
                return False
            else:
                print(f"    [~] Ambiguous smbclient response")
                return False
                
        except subprocess.TimeoutExpired:
            error_msg = "smbclient timeout"
            self.results["errors"].append(error_msg)
            print(f"    [!] TIMEOUT: {error_msg}")
            return False
        except FileNotFoundError:
            print(f"    [!] smbclient not installed (skipping)")
            return None
        except Exception as e:
            error_msg = f"smbclient test failed: {str(e)}"
            self.results["errors"].append(error_msg)
            print(f"    [!] ERROR: {error_msg}")
            return False
    
    def test_with_nmap(self):
        """Test SMB using nmap SMB scripts (if available)"""
        print(f"  [*] Testing with nmap SMB scripts...")
        try:
            cmd = f"nmap -p 445 --script smb-protocols,smb-security-mode {self.ip} 2>&1"
            result = subprocess.run(cmd, shell=True, capture_output=True, text=True, timeout=30)
            
            output = result.stdout
            
            if "dialects:" in output.lower():
                print(f"    [+] Nmap SMB scan successful")
                
                # Check for SMBv1
                if "NT LM 0.12" in output or "SMB 1.0" in output:
                    self.results["smb_version"] = "SMBv1"
                    self.results["eternalblue_vulnerable"] = "POSSIBLE"
                    print(f"    [!] SMBv1 detected - VULNERABLE to EternalBlue!")
                
                # Check for message signing
                if "Message signing enabled but not required" in output:
                    print(f"    [!] SMB signing NOT required - vulnerable to MITM")
                
                return True
            else:
                print(f"    [-] Nmap scan inconclusive")
                return False
                
        except subprocess.TimeoutExpired:
            error_msg = "nmap timeout"
            self.results["errors"].append(error_msg)
            print(f"    [!] TIMEOUT: {error_msg}")
            return False
        except FileNotFoundError:
            print(f"    [!] nmap not installed (skipping)")
            return None
        except Exception as e:
            error_msg = f"nmap test failed: {str(e)}"
            self.results["errors"].append(error_msg)
            print(f"    [!] ERROR: {error_msg}")
            return False
    
    def run_full_test(self):
        """Execute complete SMB connectivity test"""
        print(f"\n{'='*70}")
        print(f"Testing SMB on: {self.ip} ({self.country}) - {self.type}")
        print(f"ASN: {self.asn}")
        print(f"{'='*70}")
        
        # Test 1: Basic connectivity
        if not self.test_smb_connection():
            print(f"  [!] SMB port not accessible, skipping further tests")
            return self.results
        
        # Test 2: SMB protocol negotiation
        self.test_smb_negotiate()
        
        # Test 3: smbclient (if available)
        self.test_with_smbclient()
        
        # Test 4: nmap SMB scripts (if available)
        self.test_with_nmap()
        
        # Summary
        print(f"\n  [*] Test Summary:")
        print(f"    - SMB Accessible: {self.results['smb_accessible']}")
        print(f"    - SMB Version: {self.results['smb_version'] or 'Unknown'}")
        print(f"    - Anonymous Access: {self.results['anonymous_access']}")
        print(f"    - EternalBlue Risk: {self.results['eternalblue_vulnerable'] or 'Unknown'}")
        
        return self.results


def main():
    print("="*70)
    print("SMB CONNECTIVITY AND VULNERABILITY TESTER")
    print("="*70)
    print(f"Testing {len(SMB_TARGETS)} targets with SMB port 445 open")
    print(f"Test initiated: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}")
    print("="*70)
    
    all_results = []
    
    # Test each IP
    for target in SMB_TARGETS:
        tester = SMBTester(target)
        results = tester.run_full_test()
        all_results.append(results)
    
    # Generate summary report
    print("\n" + "="*70)
    print("SMB CONNECTIVITY TEST SUMMARY")
    print("="*70)
    
    accessible_count = sum(1 for r in all_results if r["smb_accessible"])
    anonymous_count = sum(1 for r in all_results if r["anonymous_access"])
    eternalblue_count = sum(1 for r in all_results if r["eternalblue_vulnerable"] in ["LIKELY", "POSSIBLE"])
    
    print(f"\nResults:")
    print(f"  Total Tested: {len(all_results)}")
    print(f"  SMB Accessible: {accessible_count}")
    print(f"  Anonymous Access: {anonymous_count}")
    print(f"  Potential EternalBlue: {eternalblue_count}")
    
    print(f"\nMost Dangerous IPs (SMB concerns):")
    dangerous = [r for r in all_results if r["smb_accessible"]]
    dangerous.sort(key=lambda x: (x.get("anonymous_access", False), x.get("eternalblue_vulnerable") == "LIKELY"), reverse=True)
    
    for i, result in enumerate(dangerous[:10], 1):
        risk_flags = []
        if result.get("anonymous_access"):
            risk_flags.append("ANON ACCESS")
        if result.get("eternalblue_vulnerable") in ["LIKELY", "POSSIBLE"]:
            risk_flags.append("ETERNALBLUE")
        if result.get("smb_version") == "SMBv1":
            risk_flags.append("SMBv1")
        
        flags_str = " | ".join(risk_flags) if risk_flags else "Accessible"
        print(f"  {i}. {result['ip']} - {flags_str}")
    
    # Save detailed results to JSON
    output_file = f"smb_connectivity_test_{datetime.now().strftime('%Y%m%d_%H%M%S')}.json"
    with open(output_file, 'w') as f:
        json.dump(all_results, f, indent=2)
    
    print(f"\n[+] Detailed results saved to: {output_file}")
    print("="*70)
    
    return all_results


if __name__ == "__main__":
    try:
        results = main()
    except KeyboardInterrupt:
        print("\n\n[!] Test interrupted by user")
        sys.exit(1)
    except Exception as e:
        print(f"\n[!] Fatal error: {str(e)}")
        import traceback
        traceback.print_exc()
        sys.exit(1)

