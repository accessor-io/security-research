#!/usr/bin/env python3
"""
Multi-Port Protocol Tester
Tests multiple exposed ports at protocol level to detect honeypot behavior
"""

import socket
import subprocess
import json
import ssl
import time
from datetime import datetime
import sys
import urllib.request
import urllib.error

# IPs with multiple ports open from vulnerability scan
TARGETS = [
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

# Ports to test with their protocols
PORTS_TO_TEST = {
    21: {"name": "FTP", "test_func": "test_ftp"},
    22: {"name": "SSH", "test_func": "test_ssh"},
    23: {"name": "Telnet", "test_func": "test_telnet"},
    25: {"name": "SMTP", "test_func": "test_smtp"},
    80: {"name": "HTTP", "test_func": "test_http"},
    443: {"name": "HTTPS", "test_func": "test_https"},
    3306: {"name": "MySQL", "test_func": "test_mysql"},
    3389: {"name": "RDP", "test_func": "test_rdp"},
    5432: {"name": "PostgreSQL", "test_func": "test_postgresql"},
    6379: {"name": "Redis", "test_func": "test_redis"},
    8080: {"name": "HTTP-Alt", "test_func": "test_http_alt"},
    9200: {"name": "Elasticsearch", "test_func": "test_elasticsearch"},
    27017: {"name": "MongoDB", "test_func": "test_mongodb"},
}

class PortTester:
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
            "ports_tested": {},
            "honeypot_score": 0,
            "behavior_pattern": None
        }
    
    def test_tcp_connection(self, port, timeout=3):
        """Test basic TCP connectivity"""
        try:
            sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
            sock.settimeout(timeout)
            result = sock.connect_ex((self.ip, port))
            sock.close()
            return result == 0
        except:
            return False
    
    def test_ftp(self, port=21, timeout=5):
        """Test FTP protocol"""
        result = {
            "port": port,
            "protocol": "FTP",
            "tcp_open": False,
            "banner_received": False,
            "banner": None,
            "protocol_works": False,
            "timeout": False
        }
        
        try:
            result["tcp_open"] = self.test_tcp_connection(port, timeout=2)
            if not result["tcp_open"]:
                return result
            
            sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
            sock.settimeout(timeout)
            sock.connect((self.ip, port))
            
            # FTP should send banner immediately
            banner = sock.recv(1024).decode('utf-8', errors='ignore')
            sock.close()
            
            if banner:
                result["banner_received"] = True
                result["banner"] = banner.strip()[:200]  # First 200 chars
                result["protocol_works"] = "220" in banner or "FTP" in banner.upper()
            
        except socket.timeout:
            result["timeout"] = True
        except Exception as e:
            result["error"] = str(e)
        
        return result
    
    def test_ssh(self, port=22, timeout=5):
        """Test SSH protocol"""
        result = {
            "port": port,
            "protocol": "SSH",
            "tcp_open": False,
            "banner_received": False,
            "banner": None,
            "protocol_works": False,
            "timeout": False
        }
        
        try:
            result["tcp_open"] = self.test_tcp_connection(port, timeout=2)
            if not result["tcp_open"]:
                return result
            
            sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
            sock.settimeout(timeout)
            sock.connect((self.ip, port))
            
            # SSH should send version banner
            banner = sock.recv(1024).decode('utf-8', errors='ignore')
            sock.close()
            
            if banner:
                result["banner_received"] = True
                result["banner"] = banner.strip()[:200]
                result["protocol_works"] = "SSH" in banner.upper()
            
        except socket.timeout:
            result["timeout"] = True
        except Exception as e:
            result["error"] = str(e)
        
        return result
    
    def test_telnet(self, port=23, timeout=5):
        """Test Telnet protocol"""
        result = {
            "port": port,
            "protocol": "Telnet",
            "tcp_open": False,
            "banner_received": False,
            "banner": None,
            "protocol_works": False,
            "timeout": False
        }
        
        try:
            result["tcp_open"] = self.test_tcp_connection(port, timeout=2)
            if not result["tcp_open"]:
                return result
            
            sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
            sock.settimeout(timeout)
            sock.connect((self.ip, port))
            
            # Telnet usually sends IAC sequences or login prompt
            time.sleep(1)  # Give server time to send banner
            data = sock.recv(1024)
            sock.close()
            
            if data:
                result["banner_received"] = True
                result["banner"] = data[:200].hex()  # Show as hex
                result["protocol_works"] = len(data) > 0
            
        except socket.timeout:
            result["timeout"] = True
        except Exception as e:
            result["error"] = str(e)
        
        return result
    
    def test_smtp(self, port=25, timeout=5):
        """Test SMTP protocol"""
        result = {
            "port": port,
            "protocol": "SMTP",
            "tcp_open": False,
            "banner_received": False,
            "banner": None,
            "protocol_works": False,
            "timeout": False
        }
        
        try:
            result["tcp_open"] = self.test_tcp_connection(port, timeout=2)
            if not result["tcp_open"]:
                return result
            
            sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
            sock.settimeout(timeout)
            sock.connect((self.ip, port))
            
            # SMTP should send 220 banner
            banner = sock.recv(1024).decode('utf-8', errors='ignore')
            
            if banner and "220" in banner:
                result["banner_received"] = True
                result["banner"] = banner.strip()[:200]
                
                # Try EHLO command
                sock.send(b"EHLO test.com\r\n")
                response = sock.recv(1024).decode('utf-8', errors='ignore')
                result["protocol_works"] = "250" in response or "SMTP" in response.upper()
            
            sock.close()
            
        except socket.timeout:
            result["timeout"] = True
        except Exception as e:
            result["error"] = str(e)
        
        return result
    
    def test_http(self, port=80, timeout=5):
        """Test HTTP protocol"""
        result = {
            "port": port,
            "protocol": "HTTP",
            "tcp_open": False,
            "banner_received": False,
            "banner": None,
            "protocol_works": False,
            "timeout": False,
            "http_response": None
        }
        
        try:
            result["tcp_open"] = self.test_tcp_connection(port, timeout=2)
            if not result["tcp_open"]:
                return result
            
            url = f"http://{self.ip}:{port}/"
            req = urllib.request.Request(url, headers={'User-Agent': 'Mozilla/5.0'})
            
            response = urllib.request.urlopen(req, timeout=timeout)
            
            result["banner_received"] = True
            result["protocol_works"] = True
            result["http_response"] = {
                "status": response.status,
                "headers": dict(response.headers),
                "server": response.headers.get('Server', 'Unknown')
            }
            
            # Read first 500 bytes of content
            content = response.read(500)
            result["content_preview"] = content[:200].decode('utf-8', errors='ignore')
            
        except socket.timeout:
            result["timeout"] = True
        except urllib.error.URLError as e:
            result["error"] = str(e)
            if "timed out" in str(e).lower():
                result["timeout"] = True
        except Exception as e:
            result["error"] = str(e)
        
        return result
    
    def test_https(self, port=443, timeout=5):
        """Test HTTPS protocol"""
        result = {
            "port": port,
            "protocol": "HTTPS",
            "tcp_open": False,
            "banner_received": False,
            "protocol_works": False,
            "timeout": False,
            "ssl_info": None
        }
        
        try:
            result["tcp_open"] = self.test_tcp_connection(port, timeout=2)
            if not result["tcp_open"]:
                return result
            
            # Create SSL context that doesn't verify certificates
            ctx = ssl.create_default_context()
            ctx.check_hostname = False
            ctx.verify_mode = ssl.CERT_NONE
            
            url = f"https://{self.ip}:{port}/"
            req = urllib.request.Request(url, headers={'User-Agent': 'Mozilla/5.0'})
            
            response = urllib.request.urlopen(req, timeout=timeout, context=ctx)
            
            result["banner_received"] = True
            result["protocol_works"] = True
            result["http_response"] = {
                "status": response.status,
                "server": response.headers.get('Server', 'Unknown')
            }
            
        except socket.timeout:
            result["timeout"] = True
        except Exception as e:
            result["error"] = str(e)
            if "timed out" in str(e).lower():
                result["timeout"] = True
        
        return result
    
    def test_mysql(self, port=3306, timeout=5):
        """Test MySQL protocol"""
        result = {
            "port": port,
            "protocol": "MySQL",
            "tcp_open": False,
            "banner_received": False,
            "protocol_works": False,
            "timeout": False
        }
        
        try:
            result["tcp_open"] = self.test_tcp_connection(port, timeout=2)
            if not result["tcp_open"]:
                return result
            
            sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
            sock.settimeout(timeout)
            sock.connect((self.ip, port))
            
            # MySQL sends greeting packet immediately
            greeting = sock.recv(1024)
            sock.close()
            
            if greeting and len(greeting) > 5:
                result["banner_received"] = True
                # Check for MySQL protocol byte
                if greeting[0] in [0x0a, 0x09]:  # Protocol version 10 or 9
                    result["protocol_works"] = True
                    # Try to extract version string
                    try:
                        version_end = greeting[1:].index(b'\x00') + 1
                        version = greeting[1:version_end].decode('utf-8', errors='ignore')
                        result["version"] = version
                    except:
                        pass
            
        except socket.timeout:
            result["timeout"] = True
        except Exception as e:
            result["error"] = str(e)
        
        return result
    
    def test_rdp(self, port=3389, timeout=5):
        """Test RDP protocol"""
        result = {
            "port": port,
            "protocol": "RDP",
            "tcp_open": False,
            "banner_received": False,
            "protocol_works": False,
            "timeout": False
        }
        
        try:
            result["tcp_open"] = self.test_tcp_connection(port, timeout=2)
            if not result["tcp_open"]:
                return result
            
            sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
            sock.settimeout(timeout)
            sock.connect((self.ip, port))
            
            # Send RDP Connection Request (X.224)
            rdp_request = (
                b"\x03\x00\x00\x13"  # TPKT Header
                b"\x0e\xe0\x00\x00\x00\x00\x00"  # X.224 Connection Request
                b"\x01\x00\x08\x00\x03\x00\x00\x00"
            )
            
            sock.send(rdp_request)
            response = sock.recv(1024)
            sock.close()
            
            if response:
                result["banner_received"] = True
                # Check for X.224 Connection Confirm
                if len(response) >= 11 and response[5] == 0xd0:
                    result["protocol_works"] = True
            
        except socket.timeout:
            result["timeout"] = True
        except Exception as e:
            result["error"] = str(e)
        
        return result
    
    def test_postgresql(self, port=5432, timeout=5):
        """Test PostgreSQL protocol"""
        result = {
            "port": port,
            "protocol": "PostgreSQL",
            "tcp_open": False,
            "banner_received": False,
            "protocol_works": False,
            "timeout": False
        }
        
        try:
            result["tcp_open"] = self.test_tcp_connection(port, timeout=2)
            if not result["tcp_open"]:
                return result
            
            sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
            sock.settimeout(timeout)
            sock.connect((self.ip, port))
            
            # Send PostgreSQL startup message
            startup = (
                b"\x00\x00\x00\x08"  # Length
                b"\x04\xd2\x16\x2f"  # SSL request
            )
            
            sock.send(startup)
            response = sock.recv(1)
            sock.close()
            
            if response:
                result["banner_received"] = True
                # 'S' = SSL supported, 'N' = SSL not supported
                if response in [b'S', b'N']:
                    result["protocol_works"] = True
            
        except socket.timeout:
            result["timeout"] = True
        except Exception as e:
            result["error"] = str(e)
        
        return result
    
    def test_redis(self, port=6379, timeout=5):
        """Test Redis protocol"""
        result = {
            "port": port,
            "protocol": "Redis",
            "tcp_open": False,
            "banner_received": False,
            "protocol_works": False,
            "timeout": False
        }
        
        try:
            result["tcp_open"] = self.test_tcp_connection(port, timeout=2)
            if not result["tcp_open"]:
                return result
            
            sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
            sock.settimeout(timeout)
            sock.connect((self.ip, port))
            
            # Send PING command
            sock.send(b"PING\r\n")
            response = sock.recv(1024).decode('utf-8', errors='ignore')
            sock.close()
            
            if response:
                result["banner_received"] = True
                # Redis should respond with +PONG or -NOAUTH
                if "PONG" in response or "NOAUTH" in response or response.startswith('+'):
                    result["protocol_works"] = True
                    result["response"] = response.strip()
            
        except socket.timeout:
            result["timeout"] = True
        except Exception as e:
            result["error"] = str(e)
        
        return result
    
    def test_http_alt(self, port=8080, timeout=5):
        """Test HTTP on alternate port"""
        return self.test_http(port, timeout)
    
    def test_elasticsearch(self, port=9200, timeout=5):
        """Test Elasticsearch HTTP API"""
        result = {
            "port": port,
            "protocol": "Elasticsearch",
            "tcp_open": False,
            "banner_received": False,
            "protocol_works": False,
            "timeout": False
        }
        
        try:
            result["tcp_open"] = self.test_tcp_connection(port, timeout=2)
            if not result["tcp_open"]:
                return result
            
            url = f"http://{self.ip}:{port}/"
            req = urllib.request.Request(url, headers={'User-Agent': 'Mozilla/5.0'})
            
            response = urllib.request.urlopen(req, timeout=timeout)
            content = response.read().decode('utf-8', errors='ignore')
            
            result["banner_received"] = True
            # Elasticsearch returns JSON with cluster info
            if "cluster_name" in content or "tagline" in content or "elasticsearch" in content.lower():
                result["protocol_works"] = True
                result["response_preview"] = content[:200]
            
        except socket.timeout:
            result["timeout"] = True
        except Exception as e:
            result["error"] = str(e)
            if "timed out" in str(e).lower():
                result["timeout"] = True
        
        return result
    
    def test_mongodb(self, port=27017, timeout=5):
        """Test MongoDB protocol"""
        result = {
            "port": port,
            "protocol": "MongoDB",
            "tcp_open": False,
            "banner_received": False,
            "protocol_works": False,
            "timeout": False
        }
        
        try:
            result["tcp_open"] = self.test_tcp_connection(port, timeout=2)
            if not result["tcp_open"]:
                return result
            
            sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
            sock.settimeout(timeout)
            sock.connect((self.ip, port))
            
            # Send isMaster command
            # This is a simplified version - real MongoDB wire protocol is more complex
            sock.send(b"\x3a\x00\x00\x00")  # Message length
            time.sleep(0.5)
            response = sock.recv(1024)
            sock.close()
            
            if response:
                result["banner_received"] = True
                if len(response) > 16:  # MongoDB response header is 16 bytes
                    result["protocol_works"] = True
            
        except socket.timeout:
            result["timeout"] = True
        except Exception as e:
            result["error"] = str(e)
        
        return result
    
    def calculate_honeypot_score(self):
        """Calculate likelihood this is a honeypot based on behavior"""
        score = 0
        timeouts = 0
        tcp_open = 0
        protocol_works = 0
        
        for port_data in self.results["ports_tested"].values():
            if port_data.get("tcp_open"):
                tcp_open += 1
            if port_data.get("timeout"):
                timeouts += 1
            if port_data.get("protocol_works"):
                protocol_works += 1
        
        total_tested = len(self.results["ports_tested"])
        
        if total_tested == 0:
            return 0
        
        # High honeypot indicators
        if tcp_open > 0 and protocol_works == 0:
            score += 50  # All ports open but no protocols work
        
        if timeouts > total_tested * 0.7:
            score += 30  # Most connections timeout
        
        if tcp_open == total_tested and protocol_works == 0:
            score += 20  # Perfect tarpit: all open, none work
        
        return min(score, 100)
    
    def run_all_tests(self):
        """Execute all port tests"""
        print(f"\n{'='*70}")
        print(f"Testing: {self.ip} ({self.country}) - {self.type}")
        print(f"ASN: {self.asn}")
        print(f"{'='*70}")
        
        for port, info in PORTS_TO_TEST.items():
            print(f"  [*] Testing {info['name']} on port {port}...")
            
            # Call the test function
            test_method = getattr(self, info['test_func'])
            result = test_method(port)
            
            self.results["ports_tested"][port] = result
            
            # Print result
            if result.get("tcp_open"):
                if result.get("protocol_works"):
                    print(f"    [+] {info['name']} - WORKING PROTOCOL ✓")
                    if result.get("banner"):
                        print(f"        Banner: {result['banner'][:80]}")
                elif result.get("timeout"):
                    print(f"    [!] {info['name']} - TCP OPEN but TIMEOUT ⏱️")
                else:
                    print(f"    [~] {info['name']} - TCP OPEN but NO RESPONSE")
            else:
                print(f"    [-] {info['name']} - PORT CLOSED")
        
        # Calculate honeypot score
        self.results["honeypot_score"] = self.calculate_honeypot_score()
        
        print(f"\n  [*] Honeypot Likelihood Score: {self.results['honeypot_score']}/100")
        
        return self.results


def main():
    print("="*70)
    print("MULTI-PORT PROTOCOL INVESTIGATION")
    print("="*70)
    print(f"Testing {len(TARGETS)} IPs across {len(PORTS_TO_TEST)} ports")
    print(f"Investigation started: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}")
    print("="*70)
    
    all_results = []
    
    # Test each target
    for target in TARGETS:
        tester = PortTester(target)
        results = tester.run_all_tests()
        all_results.append(results)
    
    # Generate summary
    print("\n" + "="*70)
    print("INVESTIGATION SUMMARY")
    print("="*70)
    
    print(f"\nPort Protocol Analysis:")
    for port, info in PORTS_TO_TEST.items():
        working_count = sum(1 for r in all_results if r["ports_tested"].get(port, {}).get("protocol_works"))
        timeout_count = sum(1 for r in all_results if r["ports_tested"].get(port, {}).get("timeout"))
        open_count = sum(1 for r in all_results if r["ports_tested"].get(port, {}).get("tcp_open"))
        
        print(f"  {info['name']:20s} (Port {port:5d}): {open_count:2d} open, {working_count:2d} working, {timeout_count:2d} timeouts")
    
    print(f"\nHoneypot Likelihood Scores:")
    sorted_by_score = sorted(all_results, key=lambda x: x["honeypot_score"], reverse=True)
    for result in sorted_by_score:
        print(f"  {result['ip']:17s} - Score: {result['honeypot_score']:3d}/100 ({result['country']}, {result['type']})")
    
    # Save results
    output_file = f"multi_port_test_results_{datetime.now().strftime('%Y%m%d_%H%M%S')}.json"
    with open(output_file, 'w') as f:
        json.dump(all_results, f, indent=2)
    
    print(f"\n[+] Detailed results saved to: {output_file}")
    print("="*70)
    
    return all_results


if __name__ == "__main__":
    try:
        results = main()
    except KeyboardInterrupt:
        print("\n\n[!] Investigation interrupted by user")
        sys.exit(1)
    except Exception as e:
        print(f"\n[!] Fatal error: {str(e)}")
        import traceback
        traceback.print_exc()
        sys.exit(1)

