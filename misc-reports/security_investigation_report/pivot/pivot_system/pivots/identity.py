"""
Identity pivots: GitHub PGP, Discord Snowflake, BSSID, Document Metadata.
"""

import requests
import subprocess
import re
from typing import Dict, Any, Optional
from datetime import datetime
from ..base import PivotModule, PivotResult


class GitHubPGPPivot(PivotModule):
    """GitHub PGP key pivot for extracting email addresses."""
    
    def get_description(self) -> str:
        return "Extract email from GitHub GPG keys"
    
    def validate_target(self, target: str) -> bool:
        return bool(target and not target.startswith('http'))
    
    def execute(self, target: str, **kwargs) -> PivotResult:
        """Download and parse GitHub GPG key."""
        result = self._create_result(target)
        
        try:
            username = target.replace('github.com/', '').replace('/', '')
            gpg_url = f"https://github.com/{username}.gpg"
            
            response = requests.get(gpg_url, timeout=10)
            
            if response.status_code == 200:
                gpg_data = response.content
                
                try:
                    process = subprocess.run(
                        ['gpg', '--list-packets'],
                        input=gpg_data,
                        capture_output=True,
                        text=True,
                        timeout=10
                    )
                    
                    output = process.stdout
                    email_pattern = r'<([^>]+@[^>]+)>'
                    emails = re.findall(email_pattern, output)
                    
                    result.findings.append({
                        "type": "gpg_key_found",
                        "emails": emails,
                        "gpg_url": gpg_url,
                        "raw_output": output[:500]
                    })
                except (subprocess.TimeoutExpired, FileNotFoundError):
                    result.findings.append({
                        "type": "gpg_key_found",
                        "note": "GPG key downloaded but parsing requires gpg command",
                        "gpg_url": gpg_url,
                        "size": len(gpg_data)
                    })
            else:
                result.success = False
                result.error = f"GitHub GPG key not found: {response.status_code}"
        
        except Exception as e:
            result.success = False
            result.error = str(e)
        
        return result


class DiscordSnowflakePivot(PivotModule):
    """Discord Snowflake ID pivot for account age and persistence."""
    
    def get_description(self) -> str:
        return "Extract creation date from Discord Snowflake ID"
    
    def validate_target(self, target: str) -> bool:
        return bool(re.match(r'^\d{17,19}$', target))
    
    def execute(self, target: str, **kwargs) -> PivotResult:
        """Parse Discord Snowflake to get creation timestamp."""
        result = self._create_result(target)
        
        try:
            snowflake = int(target)
            discord_epoch = 1420070400000
            timestamp_ms = (snowflake >> 22) + discord_epoch
            timestamp = datetime.fromtimestamp(timestamp_ms / 1000)
            
            result.findings.append({
                "type": "snowflake_analysis",
                "snowflake_id": target,
                "creation_timestamp": timestamp.isoformat(),
                "creation_date": timestamp.strftime("%Y-%m-%d %H:%M:%S UTC"),
                "age_days": (datetime.now() - timestamp).days,
                "note": "Search this ID in Google and Discord leak databases"
            })
        
        except Exception as e:
            result.success = False
            result.error = str(e)
        
        return result


class BSSIDPivot(PivotModule):
    """BSSID pivot for geolocation via WiFi router MAC addresses."""
    
    def get_description(self) -> str:
        return "Geolocate WiFi router via BSSID (MAC address)"
    
    def validate_target(self, target: str) -> bool:
        return bool(re.match(r'^([0-9A-Fa-f]{2}[:-]){5}([0-9A-Fa-f]{2})$', target))
    
    def execute(self, target: str, **kwargs) -> PivotResult:
        """Query Wigle.net for BSSID location."""
        result = self._create_result(target)
        
        try:
            bssid = target.replace(':', '').replace('-', '').upper()
            
            result.findings.append({
                "type": "bssid_lookup",
                "bssid": target,
                "wigle_url": f"https://wigle.net/search?netid={bssid}",
                "note": "BSSID often leaks in screenshots, app logs, or IoT device headers"
            })
            
            result.metadata = {
                "normalized_bssid": bssid,
                "source": "wigle.net"
            }
        
        except Exception as e:
            result.success = False
            result.error = str(e)
        
        return result


class DocumentMetadataPivot(PivotModule):
    """Document metadata pivot for extracting author information."""
    
    def get_description(self) -> str:
        return "Extract EXIF and metadata from PDFs and images"
    
    def execute(self, target: str, **kwargs) -> PivotResult:
        """Extract metadata from document URL or path."""
        result = self._create_result(target)
        
        try:
            import os
            from pathlib import Path
            
            if target.startswith(('http://', 'https://')):
                response = requests.get(target, timeout=30, stream=True)
                if response.status_code == 200:
                    temp_path = f"/tmp/pivot_metadata_{hash(target)}"
                    with open(temp_path, 'wb') as f:
                        f.write(response.content)
                    target = temp_path
            
            if os.path.exists(target):
                try:
                    process = subprocess.run(
                        ['exiftool', target],
                        capture_output=True,
                        text=True,
                        timeout=30
                    )
                    
                    if process.returncode == 0:
                        metadata = {}
                        for line in process.stdout.split('\n'):
                            if ':' in line:
                                key, value = line.split(':', 1)
                                metadata[key.strip()] = value.strip()
                        
                        result.findings.append({
                            "type": "document_metadata",
                            "metadata": metadata,
                            "file_path": target
                        })
                    else:
                        result.findings.append({
                            "type": "metadata_extraction_failed",
                            "error": process.stderr
                        })
                except FileNotFoundError:
                    result.findings.append({
                        "type": "exiftool_not_found",
                        "note": "Install exiftool: brew install exiftool (macOS) or apt-get install exiftool (Linux)"
                    })
            else:
                result.success = False
                result.error = f"File not found: {target}"
        
        except Exception as e:
            result.success = False
            result.error = str(e)
        
        return result


