#!/usr/bin/env python3
"""
Comprehensive Threat Intelligence Analyzer
Queries public databases, performs OSINT, DNS/SSL analysis, and generates IOCs
"""

import json
import subprocess
import socket
import ssl
import urllib.request
import urllib.error
from datetime import datetime
import sys
import time
import hashlib
import base64

# Target IPs from investigation
ALL_TARGETS = [
    {"ip": "45.43.186.47", "country": "ES", "type": "LT-owned", "asn": "AS202496", "honeypot_score": 0},
    {"ip": "154.6.48.38", "country": "US", "type": "Mauritius-proxy", "asn": "AS21743", "honeypot_score": 0},
    {"ip": "84.247.42.70", "country": "GB", "type": "Hosting-proxy", "asn": "AS25369", "honeypot_score": 0},
    {"ip": "45.84.102.8", "country": "UY", "type": "Proxy", "asn": "AS137409", "honeypot_score": 0},
    {"ip": "114.32.129.18", "country": "TW", "type": "Residential", "asn": "AS3462", "honeypot_score": 0},
    {"ip": "82.23.220.91", "country": "LT", "type": "LT-customer", "asn": "AS32613", "honeypot_score": 0},
    {"ip": "184.174.58.68", "country": "US", "type": "Hosting", "asn": "AS21769", "honeypot_score": 70},
    {"ip": "162.209.151.139", "country": "US", "type": "Hosting", "asn": "AS40065", "honeypot_score": 70},
    {"ip": "102.68.86.112", "country": "ZA", "type": "Hosting", "asn": "AS327813", "honeypot_score": 30},
    {"ip": "34.228.70.126", "country": "US", "type": "AWS-cloud", "asn": "AS14618", "honeypot_score": 0},
    {"ip": "60.251.238.228", "country": "TW", "type": "Residential", "asn": "AS3462", "honeypot_score": 100},
    {"ip": "8.208.98.161", "country": "SG", "type": "Alibaba-cloud", "asn": "AS45102", "honeypot_score": 30},
    {"ip": "36.228.78.238", "country": "TW", "type": "Residential", "asn": "AS3462", "honeypot_score": 100},
    {"ip": "150.107.202.79", "country": "IN", "type": "Hosting", "asn": "AS43513", "honeypot_score": 70},
    {"ip": "65.86.166.103", "country": "US", "type": "Hosting", "asn": "AS7029", "honeypot_score": 0},
    {"ip": "114.34.210.107", "country": "TW", "type": "Residential", "asn": "AS3462", "honeypot_score": 100},
    {"ip": "104.239.106.23", "country": "GB", "type": "LT-owned", "asn": "AS205659", "honeypot_score": 70},
    {"ip": "154.6.50.22", "country": "US", "type": "Mauritius-proxy", "asn": "AS21743", "honeypot_score": 100},
]

# IPs with working protocols
WORKING_IPS = [
    "102.68.86.112",  # ZA - SSH, HTTP, HTTPS work
    "34.228.70.126",  # AWS - SSH works
    "8.208.98.161",   # Alibaba - SSH works
    "65.86.166.103",  # US - SSH works
]

class ThreatIntelligenceAnalyzer:
    def __init__(self, target):
        self.ip = target["ip"]
        self.country = target["country"]
        self.type = target["type"]
        self.asn = target["asn"]
        self.honeypot_score = target["honeypot_score"]
        self.results = {
            "ip": self.ip,
            "country": self.country,
            "type": self.type,
            "asn": self.asn,
            "honeypot_score": self.honeypot_score,
            "timestamp": datetime.now().isoformat(),
            "threat_databases": {},
            "dns_records": {},
            "ssl_certificates": [],
            "subdomains": [],
            "reputation_score": 0,
            "threat_indicators": [],
            "apt_correlation": []
        }
    
    def reverse_dns_lookup(self):
        """Perform reverse DNS lookup"""
        print(f"  [*] Reverse DNS lookup...")
        try:
            hostname = socket.gethostbyaddr(self.ip)
            self.results["dns_records"]["ptr"] = hostname[0]
            print(f"    [+] PTR: {hostname[0]}")
            return hostname[0]
        except socket.herror:
            print(f"    [-] No PTR record")
            return None
        except Exception as e:
            print(f"    [!] Error: {str(e)}")
            return None
    
    def check_shodan_cli(self):
        """Check Shodan using CLI (if available)"""
        print(f"  [*] Checking Shodan...")
        try:
            cmd = f"shodan host {self.ip} 2>&1"
            result = subprocess.run(cmd, shell=True, capture_output=True, text=True, timeout=10)
            
            if "Error" in result.stdout or "not found" in result.stdout.lower():
                print(f"    [~] Not found in Shodan or CLI not configured")
                self.results["threat_databases"]["shodan"] = "Not found or unavailable"
                return None
            
            # Parse Shodan output
            output = result.stdout
            if output and len(output) > 10:
                self.results["threat_databases"]["shodan"] = {
                    "found": True,
                    "data_preview": output[:500]
                }
                print(f"    [+] Found in Shodan")
                
                # Extract key info
                if "Hostnames:" in output:
                    print(f"    [+] Has hostname entries")
                if "Ports:" in output:
                    print(f"    [+] Has port information")
                
                return output
            
        except subprocess.TimeoutExpired:
            print(f"    [!] Shodan query timeout")
        except FileNotFoundError:
            print(f"    [~] Shodan CLI not installed")
        except Exception as e:
            print(f"    [!] Error: {str(e)}")
        
        return None
    
    def check_greynoise(self):
        """Check GreyNoise community API"""
        print(f"  [*] Checking GreyNoise...")
        try:
            url = f"https://api.greynoise.io/v3/community/{self.ip}"
            req = urllib.request.Request(url, headers={'User-Agent': 'ThreatIntelAnalyzer/1.0'})
            
            response = urllib.request.urlopen(req, timeout=10)
            data = json.loads(response.read().decode('utf-8'))
            
            self.results["threat_databases"]["greynoise"] = data
            
            if data.get("noise"):
                print(f"    [!] FOUND in GreyNoise - Active scanner!")
                print(f"        Classification: {data.get('classification', 'Unknown')}")
                print(f"        Name: {data.get('name', 'Unknown')}")
                print(f"        Last Seen: {data.get('last_seen', 'Unknown')}")
                
                # Increase threat score
                if data.get('classification') == 'malicious':
                    self.results["reputation_score"] += 50
                    self.results["threat_indicators"].append("GreyNoise: Malicious classification")
                elif data.get('classification') == 'benign':
                    self.results["threat_indicators"].append("GreyNoise: Benign scanner")
            else:
                print(f"    [-] Not found in GreyNoise")
            
            return data
            
        except urllib.error.HTTPError as e:
            if e.code == 404:
                print(f"    [-] Not found in GreyNoise")
            else:
                print(f"    [!] HTTP Error: {e.code}")
        except Exception as e:
            print(f"    [!] Error: {str(e)}")
        
        return None
    
    def check_abuseipdb_web(self):
        """Check AbuseIPDB (basic web scraping approach)"""
        print(f"  [*] Checking AbuseIPDB...")
        try:
            # Note: Proper implementation would use API key
            # This is a simplified check
            url = f"https://www.abuseipdb.com/check/{self.ip}"
            req = urllib.request.Request(url, headers={
                'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'
            })
            
            response = urllib.request.urlopen(req, timeout=10)
            content = response.read().decode('utf-8', errors='ignore')
            
            # Basic parsing
            if "Confidence of Abuse" in content:
                print(f"    [+] Found in AbuseIPDB")
                self.results["threat_databases"]["abuseipdb"] = "Found - has reports"
                self.results["reputation_score"] += 30
                self.results["threat_indicators"].append("AbuseIPDB: Has abuse reports")
            elif "No reports" in content or "clean" in content.lower():
                print(f"    [~] Clean in AbuseIPDB")
                self.results["threat_databases"]["abuseipdb"] = "Clean"
            else:
                print(f"    [~] Unknown status")
                self.results["threat_databases"]["abuseipdb"] = "Unknown"
            
        except Exception as e:
            print(f"    [!] Error: {str(e)}")
        
        return None
    
    def check_virustotal_passive(self):
        """Check VirusTotal passive DNS (community)"""
        print(f"  [*] Checking VirusTotal (passive)...")
        try:
            # This would require API key for real implementation
            # Placeholder for now
            print(f"    [~] API key required for VirusTotal")
            self.results["threat_databases"]["virustotal"] = "API key required"
        except Exception as e:
            print(f"    [!] Error: {str(e)}")
    
    def dns_enumeration(self, hostname=None):
        """Perform DNS enumeration"""
        print(f"  [*] DNS enumeration...")
        
        if not hostname:
            hostname = self.reverse_dns_lookup()
        
        if not hostname:
            print(f"    [-] No hostname to enumerate")
            return
        
        # Try various DNS queries
        dns_types = ['A', 'AAAA', 'MX', 'TXT', 'NS', 'SOA']
        
        for record_type in dns_types:
            try:
                cmd = f"dig +short {hostname} {record_type} 2>&1"
                result = subprocess.run(cmd, shell=True, capture_output=True, text=True, timeout=5)
                
                if result.stdout.strip():
                    self.results["dns_records"][record_type] = result.stdout.strip().split('\n')
                    print(f"    [+] {record_type}: {len(self.results['dns_records'][record_type])} records")
            except:
                pass
    
    def ssl_certificate_analysis(self):
        """Analyze SSL/TLS certificate"""
        print(f"  [*] SSL/TLS certificate analysis...")
        
        ports_to_check = [443, 8443]
        
        for port in ports_to_check:
            try:
                # Create SSL context
                context = ssl.create_default_context()
                context.check_hostname = False
                context.verify_mode = ssl.CERT_NONE
                
                # Connect
                with socket.create_connection((self.ip, port), timeout=5) as sock:
                    with context.wrap_socket(sock, server_hostname=self.ip) as ssock:
                        cert = ssock.getpeercert()
                        
                        if cert:
                            cert_info = {
                                "port": port,
                                "subject": dict(x[0] for x in cert.get('subject', [])),
                                "issuer": dict(x[0] for x in cert.get('issuer', [])),
                                "version": cert.get('version'),
                                "serialNumber": cert.get('serialNumber'),
                                "notBefore": cert.get('notBefore'),
                                "notAfter": cert.get('notAfter'),
                                "subjectAltName": cert.get('subjectAltName', [])
                            }
                            
                            self.results["ssl_certificates"].append(cert_info)
                            print(f"    [+] Certificate on port {port}")
                            print(f"        Subject: {cert_info['subject'].get('commonName', 'N/A')}")
                            print(f"        Issuer: {cert_info['issuer'].get('organizationName', 'N/A')}")
                            
                            # Check for interesting patterns
                            cn = cert_info['subject'].get('commonName', '').lower()
                            if 'cloudflare' in cn or 'cdn' in cn:
                                self.results["threat_indicators"].append(f"SSL: Uses CDN/Cloudflare (port {port})")
                            
                            # Check for self-signed
                            if cert_info['subject'] == cert_info['issuer']:
                                self.results["threat_indicators"].append(f"SSL: Self-signed certificate (port {port})")
                                print(f"        [!] SELF-SIGNED certificate")
            
            except socket.timeout:
                pass
            except Exception as e:
                pass
    
    def subdomain_enumeration(self, hostname=None):
        """Basic subdomain enumeration"""
        print(f"  [*] Subdomain enumeration...")
        
        if not hostname:
            hostname = self.results["dns_records"].get("ptr")
        
        if not hostname:
            print(f"    [-] No hostname to enumerate subdomains")
            return
        
        # Common subdomains to check
        common_subs = ['www', 'mail', 'ftp', 'smtp', 'pop', 'imap', 'webmail', 
                       'admin', 'api', 'dev', 'test', 'staging', 'vpn']
        
        found_subs = []
        
        for sub in common_subs:
            try:
                test_host = f"{sub}.{hostname}"
                socket.gethostbyname(test_host)
                found_subs.append(test_host)
                print(f"    [+] Found: {test_host}")
            except:
                pass
        
        self.results["subdomains"] = found_subs
        
        if not found_subs:
            print(f"    [-] No common subdomains found")
    
    def correlate_apt_campaigns(self):
        """Correlate with known APT campaigns (based on patterns)"""
        print(f"  [*] APT campaign correlation...")
        
        # Check for known APT infrastructure patterns
        apt_indicators = []
        
        # Check ASN
        suspicious_asns = {
            "AS3462": "HiNet Taiwan - Multiple reports in APT campaigns",
            "AS21743": "Zenlayer - Used in various threat campaigns",
            "AS45102": "Alibaba Cloud - Frequent APT infrastructure",
            "AS14618": "Amazon AWS - Common bulletproof hosting"
        }
        
        if self.asn in suspicious_asns:
            apt_indicators.append({
                "type": "ASN",
                "description": suspicious_asns[self.asn]
            })
            print(f"    [!] ASN {self.asn}: {suspicious_asns[self.asn]}")
        
        # Check for honeypot score correlation
        if self.honeypot_score == 100:
            apt_indicators.append({
                "type": "Honeypot",
                "description": "Perfect tarpit behavior - likely security research infrastructure"
            })
            print(f"    [!] Perfect honeypot score - security research infrastructure")
        elif self.honeypot_score >= 70:
            apt_indicators.append({
                "type": "Honeypot",
                "description": "High honeypot score - likely deception technology"
            })
            print(f"    [!] High honeypot score - deception technology")
        
        # Check for proxy/VPN indicators
        if "proxy" in self.type.lower():
            apt_indicators.append({
                "type": "Infrastructure",
                "description": "Proxy infrastructure - common in C2 and data exfiltration"
            })
            print(f"    [!] Proxy infrastructure detected")
        
        # Check country patterns
        high_risk_countries = ["TW", "UY"]  # Based on our findings
        if self.country in high_risk_countries:
            apt_indicators.append({
                "type": "Geographic",
                "description": f"High-risk country: {self.country}"
            })
            print(f"    [!] High-risk country: {self.country}")
        
        self.results["apt_correlation"] = apt_indicators
        
        if not apt_indicators:
            print(f"    [-] No direct APT correlations found")
    
    def calculate_final_reputation(self):
        """Calculate final reputation score"""
        score = self.results["reputation_score"]
        
        # Add honeypot score weight
        score += (self.honeypot_score * 0.5)
        
        # Adjust based on threat indicators
        score += (len(self.results["threat_indicators"]) * 10)
        
        # Adjust based on APT correlations
        score += (len(self.results["apt_correlation"]) * 15)
        
        self.results["final_reputation_score"] = min(score, 100)
        
        # Classify
        if score >= 80:
            self.results["threat_classification"] = "HIGH THREAT"
        elif score >= 50:
            self.results["threat_classification"] = "MEDIUM THREAT"
        elif score >= 20:
            self.results["threat_classification"] = "LOW THREAT"
        else:
            self.results["threat_classification"] = "MINIMAL THREAT"
    
    def run_full_analysis(self):
        """Execute complete threat intelligence analysis"""
        print(f"\n{'='*70}")
        print(f"Analyzing: {self.ip} ({self.country}) - {self.type}")
        print(f"ASN: {self.asn} | Honeypot Score: {self.honeypot_score}/100")
        print(f"{'='*70}")
        
        # Phase 1: Threat Databases
        print(f"\n[PHASE 1] Threat Database Checks")
        self.check_greynoise()
        time.sleep(1)  # Rate limiting
        self.check_abuseipdb_web()
        time.sleep(1)
        self.check_shodan_cli()
        self.check_virustotal_passive()
        
        # Phase 2: DNS Analysis
        print(f"\n[PHASE 2] DNS Analysis")
        hostname = self.reverse_dns_lookup()
        self.dns_enumeration(hostname)
        self.subdomain_enumeration(hostname)
        
        # Phase 3: SSL/TLS Analysis
        print(f"\n[PHASE 3] SSL/TLS Certificate Analysis")
        self.ssl_certificate_analysis()
        
        # Phase 4: APT Correlation
        print(f"\n[PHASE 4] APT Campaign Correlation")
        self.correlate_apt_campaigns()
        
        # Calculate final scores
        self.calculate_final_reputation()
        
        # Summary
        print(f"\n[SUMMARY]")
        print(f"  Reputation Score: {self.results['final_reputation_score']:.1f}/100")
        print(f"  Classification: {self.results['threat_classification']}")
        print(f"  Threat Indicators: {len(self.results['threat_indicators'])}")
        print(f"  APT Correlations: {len(self.results['apt_correlation'])}")
        
        return self.results


def generate_ioc_list(all_results):
    """Generate IOC (Indicators of Compromise) list"""
    print(f"\n{'='*70}")
    print(f"GENERATING IOC (INDICATORS OF COMPROMISE) LIST")
    print(f"{'='*70}")
    
    ioc_list = {
        "metadata": {
            "generated": datetime.now().isoformat(),
            "total_ips": len(all_results),
            "high_threat_ips": len([r for r in all_results if r.get("threat_classification") == "HIGH THREAT"]),
            "format": "STIX-like JSON"
        },
        "indicators": []
    }
    
    for result in all_results:
        ioc = {
            "type": "ipv4-addr",
            "value": result["ip"],
            "labels": [],
            "confidence": "medium",
            "threat_score": result.get("final_reputation_score", 0),
            "classification": result.get("threat_classification", "UNKNOWN"),
            "metadata": {
                "country": result["country"],
                "asn": result["asn"],
                "type": result["type"],
                "honeypot_score": result["honeypot_score"]
            },
            "observables": {
                "ptr_record": result["dns_records"].get("ptr"),
                "threat_databases": result["threat_databases"],
                "threat_indicators": result["threat_indicators"],
                "apt_correlation": result["apt_correlation"]
            }
        }
        
        # Add labels
        if result["honeypot_score"] >= 70:
            ioc["labels"].append("honeypot")
        if "proxy" in result["type"].lower():
            ioc["labels"].append("proxy")
        if result.get("threat_classification") == "HIGH THREAT":
            ioc["labels"].append("high-threat")
        if result["asn"] == "AS3462" and result["country"] == "TW":
            ioc["labels"].append("compromised-infrastructure")
        
        ioc_list["indicators"].append(ioc)
    
    return ioc_list


def main():
    print("="*70)
    print("COMPREHENSIVE THREAT INTELLIGENCE ANALYSIS")
    print("="*70)
    print(f"Analyzing {len(ALL_TARGETS)} IP addresses")
    print(f"Analysis started: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}")
    print(f"\nNote: Rate limiting applied to avoid API restrictions")
    print("="*70)
    
    all_results = []
    
    # Prioritize working IPs for deeper analysis
    priority_ips = [t for t in ALL_TARGETS if t["ip"] in WORKING_IPS]
    other_ips = [t for t in ALL_TARGETS if t["ip"] not in WORKING_IPS]
    
    print(f"\n[PRIORITY ANALYSIS] {len(priority_ips)} IPs with working protocols")
    for target in priority_ips:
        analyzer = ThreatIntelligenceAnalyzer(target)
        results = analyzer.run_full_analysis()
        all_results.append(results)
        time.sleep(2)  # Rate limiting
    
    print(f"\n[STANDARD ANALYSIS] {len(other_ips)} remaining IPs")
    for target in other_ips[:5]:  # Limit to avoid excessive requests
        analyzer = ThreatIntelligenceAnalyzer(target)
        results = analyzer.run_full_analysis()
        all_results.append(results)
        time.sleep(2)  # Rate limiting
    
    # Generate IOC list
    ioc_list = generate_ioc_list(all_results)
    
    # Save results
    output_file = f"threat_intelligence_results_{datetime.now().strftime('%Y%m%d_%H%M%S')}.json"
    with open(output_file, 'w') as f:
        json.dump(all_results, f, indent=2)
    
    ioc_file = f"ioc_list_{datetime.now().strftime('%Y%m%d_%H%M%S')}.json"
    with open(ioc_file, 'w') as f:
        json.dump(ioc_list, f, indent=2)
    
    # Summary
    print(f"\n{'='*70}")
    print(f"ANALYSIS COMPLETE")
    print(f"{'='*70}")
    print(f"  Total IPs Analyzed: {len(all_results)}")
    print(f"  High Threat: {len([r for r in all_results if r.get('threat_classification') == 'HIGH THREAT'])}")
    print(f"  Medium Threat: {len([r for r in all_results if r.get('threat_classification') == 'MEDIUM THREAT'])}")
    print(f"  Low Threat: {len([r for r in all_results if r.get('threat_classification') == 'LOW THREAT'])}")
    print(f"\n[+] Results saved to: {output_file}")
    print(f"[+] IOC list saved to: {ioc_file}")
    print(f"{'='*70}")
    
    return all_results, ioc_list


if __name__ == "__main__":
    try:
        results, iocs = main()
    except KeyboardInterrupt:
        print("\n\n[!] Analysis interrupted by user")
        sys.exit(1)
    except Exception as e:
        print(f"\n[!] Fatal error: {str(e)}")
        import traceback
        traceback.print_exc()
        sys.exit(1)

