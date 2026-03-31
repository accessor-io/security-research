"""
Crypto pivots: ENS, Bridge, POAP, Mint Authority, First Gas.
"""

import requests
import re
from typing import Dict, Any, Optional
from ..base import PivotModule, PivotResult


class ENSPivot(PivotModule):
    """ENS name pivot for resolving addresses and records."""
    
    def get_description(self) -> str:
        return "Resolve ENS names to addresses and retrieve text records"
    
    def validate_target(self, target: str) -> bool:
        return bool(target and (target.endswith('.eth') or re.match(r'^0x[a-fA-F0-9]{40}$', target)))
    
    def execute(self, target: str, **kwargs) -> PivotResult:
        """Resolve ENS name or reverse lookup."""
        result = self._create_result(target)
        
        try:
            if target.endswith('.eth'):
                url = f"https://api.ensideas.com/ens/resolve/{target}"
            else:
                url = f"https://api.ensideas.com/ens/reverse/{target}"
            
            response = requests.get(url, timeout=10)
            
            if response.status_code == 200:
                data = response.json()
                result.findings.append({
                    "type": "ens_resolution",
                    "data": data
                })
            else:
                result.success = False
                result.error = f"ENS API error: {response.status_code}"
        
        except Exception as e:
            result.success = False
            result.error = str(e)
        
        return result


class BridgePivot(PivotModule):
    """Bridge transaction pivot for linking EVM and Solana addresses."""
    
    def get_description(self) -> str:
        return "Find cross-chain bridge transactions linking addresses"
    
    def validate_target(self, target: str) -> bool:
        return bool(re.match(r'^(0x[a-fA-F0-9]{40}|[1-9A-HJ-NP-Za-km-z]{32,44})$', target))
    
    def execute(self, target: str, **kwargs) -> PivotResult:
        """Search for bridge transactions."""
        result = self._create_result(target)
        
        bridge_contracts = {
            "ethereum": [
                "0x3ee18B2214AFF97000D974cf647E7C347E8fa585",  # Wormhole
                "0xa0c68c638235ee32657e8f720a23cec1bfc77c77",  # Portal Bridge
            ]
        }
        
        try:
            if target.startswith('0x'):
                chain = "ethereum"
                for bridge_addr in bridge_contracts.get(chain, []):
                    result.findings.append({
                        "type": "bridge_contract",
                        "chain": chain,
                        "bridge_address": bridge_addr,
                        "explorer_url": f"https://etherscan.io/address/{bridge_addr}"
                    })
            
            result.metadata = {
                "note": "Use WormholeScan.io or LayerZero Scan for detailed bridge analysis"
            }
        
        except Exception as e:
            result.success = False
            result.error = str(e)
        
        return result


class POAPPivot(PivotModule):
    """POAP pivot for physical location tracking."""
    
    def get_description(self) -> str:
        return "Query POAP collections to determine travel history"
    
    def execute(self, target: str, **kwargs) -> PivotResult:
        """Query POAP data for an address."""
        result = self._create_result(target)
        
        try:
            if target.startswith('0x'):
                url = f"https://api.poap.tech/actions/scan/{target}"
            else:
                url = f"https://api.poap.tech/actions/scan/{target}"
            
            response = requests.get(url, timeout=15)
            
            if response.status_code == 200:
                poaps = response.json()
                events = []
                
                for poap in poaps:
                    events.append({
                        "event_id": poap.get('event', {}).get('id'),
                        "event_name": poap.get('event', {}).get('name'),
                        "event_city": poap.get('event', {}).get('city'),
                        "event_country": poap.get('event', {}).get('country'),
                        "event_date": poap.get('event', {}).get('start_date'),
                    })
                
                result.findings = events
                result.metadata = {
                    "total_poaps": len(events),
                    "source": "poap.tech"
                }
            else:
                result.success = False
                result.error = f"POAP API error: {response.status_code}"
        
        except Exception as e:
            result.success = False
            result.error = str(e)
        
        return result


class FirstGasPivot(PivotModule):
    """First Gas pivot for finding wallet funding source."""
    
    def get_description(self) -> str:
        return "Find the first transaction to identify wallet funding source"
    
    def validate_target(self, target: str) -> bool:
        return bool(re.match(r'^0x[a-fA-F0-9]{40}$', target))
    
    def execute(self, target: str, **kwargs) -> PivotResult:
        """Find first transaction for an address."""
        result = self._create_result(target)
        
        try:
            api_key = self.config.get_api_key('etherscan') if self.config else ""
            url = f"https://api.etherscan.io/api"
            params = {
                "module": "account",
                "action": "txlist",
                "address": target,
                "startblock": 0,
                "endblock": 99999999,
                "sort": "asc",
                "apikey": api_key
            }
            
            response = requests.get(url, params=params, timeout=15)
            
            if response.status_code == 200:
                data = response.json()
                if data.get('status') == '1' and data.get('result'):
                    first_tx = data['result'][0]
                    result.findings.append({
                        "type": "first_transaction",
                        "from": first_tx.get('from'),
                        "to": first_tx.get('to'),
                        "value": first_tx.get('value'),
                        "timestamp": first_tx.get('timeStamp'),
                        "hash": first_tx.get('hash'),
                        "note": "This is the 'umbilical cord' linking to funding source"
                    })
                else:
                    result.findings.append({
                        "type": "no_transactions",
                        "message": "No transactions found for this address"
                    })
            else:
                result.success = False
                result.error = f"Etherscan API error: {response.status_code}"
        
        except Exception as e:
            result.success = False
            result.error = str(e)
        
        return result


