"""
Infrastructure pivots: Favicon Hash, SSL Certificate, Google Analytics.
"""

import hashlib
import mmh3
import requests
import re
from typing import Dict, Any
from urllib.parse import urlparse
from ..base import PivotModule, PivotResult


class FaviconHashPivot(PivotModule):
    """Favicon Hash pivot for finding hidden infrastructure."""
    
    def get_description(self) -> str:
        return "Calculate favicon hash to find hidden servers via Shodan"
    
    def execute(self, target: str, **kwargs) -> PivotResult:
        """Calculate favicon hash for Shodan search."""
        result = self._create_result(target)
        
        try:
            if not target.startswith(('http://', 'https://')):
                target = f"https://{target}"
            
            favicon_url = f"{target}/favicon.ico"
            response = requests.get(favicon_url, timeout=10, verify=False)
            
            if response.status_code == 200:
                favicon_data = response.content
                hash_value = mmh3.hash(favicon_data, signed=False)
                
                result.findings.append({
                    "type": "favicon_hash",
                    "hash": hash_value,
                    "shodan_query": f"http.favicon.hash:{hash_value}",
                    "url": favicon_url
                })
                
                result.metadata = {
                    "hash_algorithm": "mmh3",
                    "favicon_size": len(favicon_data)
                }
            else:
                result.success = False
                result.error = f"Failed to fetch favicon: {response.status_code}"
        
        except Exception as e:
            result.success = False
            result.error = str(e)
        
        return result


class SSLCertificatePivot(PivotModule):
    """SSL Certificate pivot for finding subdomains via Certificate Transparency."""
    
    def get_description(self) -> str:
        return "Find subdomains via SSL certificate Subject Alternative Names"
    
    def execute(self, target: str, **kwargs) -> PivotResult:
        """Query crt.sh for certificate transparency logs."""
        result = self._create_result(target)
        
        try:
            domain = target.replace('http://', '').replace('https://', '').split('/')[0]
            
            url = f"https://crt.sh/?q=%.{domain}&output=json"
            response = requests.get(url, timeout=15)
            
            if response.status_code == 200:
                certificates = response.json()
                subdomains = set()
                
                for cert in certificates:
                    name_value = cert.get('name_value', '')
                    for name in name_value.split('\n'):
                        name = name.strip()
                        if name and domain in name:
                            subdomains.add(name)
                
                result.findings = [
                    {"type": "subdomain", "value": sub} 
                    for sub in sorted(subdomains)
                ]
                
                result.metadata = {
                    "total_certificates": len(certificates),
                    "unique_subdomains": len(subdomains),
                    "source": "crt.sh"
                }
            else:
                result.success = False
                result.error = f"Failed to query crt.sh: {response.status_code}"
        
        except Exception as e:
            result.success = False
            result.error = str(e)
        
        return result


class GoogleAnalyticsPivot(PivotModule):
    """Google Analytics ID pivot for linking related domains."""
    
    def get_description(self) -> str:
        return "Extract Google Analytics/Tag Manager IDs to find related sites"
    
    def execute(self, target: str, **kwargs) -> PivotResult:
        """Extract tracking IDs from website source."""
        result = self._create_result(target)
        
        try:
            if not target.startswith(('http://', 'https://')):
                target = f"https://{target}"
            
            response = requests.get(target, timeout=15, verify=False)
            
            if response.status_code == 200:
                content = response.text
                tracking_ids = []
                
                ga_pattern = r'UA-\d{4,10}-\d{1,4}'
                gtm_pattern = r'GTM-[A-Z0-9]+'
                gid_pattern = r'G-[A-Z0-9]+'
                
                for pattern, id_type in [
                    (ga_pattern, "Google Analytics"),
                    (gtm_pattern, "Google Tag Manager"),
                    (gid_pattern, "Google Analytics 4")
                ]:
                    matches = re.findall(pattern, content)
                    for match in matches:
                        tracking_ids.append({
                            "type": id_type,
                            "id": match,
                            "reverse_search_url": f"https://dnslytics.com/reverse-analytics/{match}"
                        })
                
                result.findings = tracking_ids
                result.metadata = {
                    "total_ids": len(tracking_ids),
                    "source_url": target
                }
            else:
                result.success = False
                result.error = f"Failed to fetch page: {response.status_code}"
        
        except Exception as e:
            result.success = False
            result.error = str(e)
        
        return result


