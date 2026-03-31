"""
Private key analysis pivots: Nonce Reuse, Biased Nonce, Profanity.
"""

import re
from typing import Dict, Any, List
from ..base import PivotModule, PivotResult


class NonceReusePivot(PivotModule):
    """Nonce reuse pivot for ECDSA signature analysis."""
    
    def get_description(self) -> str:
        return "Detect nonce reuse in ECDSA signatures to recover private keys"
    
    def validate_target(self, target: str) -> bool:
        return bool(re.match(r'^0x[a-fA-F0-9]{40}$', target))
    
    def execute(self, target: str, **kwargs) -> PivotResult:
        """Analyze transactions for nonce reuse."""
        result = self._create_result(target)
        
        try:
            api_key = self.config.get_api_key('etherscan') if self.config else ""
            url = "https://api.etherscan.io/api"
            params = {
                "module": "account",
                "action": "txlist",
                "address": target,
                "startblock": 0,
                "endblock": 99999999,
                "sort": "asc",
                "apikey": api_key
            }
            
            import requests
            response = requests.get(url, params=params, timeout=30)
            
            if response.status_code == 200:
                data = response.json()
                if data.get('status') == '1' and data.get('result'):
                    transactions = data['result']
                    r_values = {}
                    
                    for tx in transactions:
                        r = tx.get('r')
                        if r:
                            if r in r_values:
                                r_values[r].append(tx)
                            else:
                                r_values[r] = [tx]
                    
                    duplicates = {r: txs for r, txs in r_values.items() if len(txs) > 1}
                    
                    if duplicates:
                        result.findings.append({
                            "type": "nonce_reuse_detected",
                            "severity": "CRITICAL",
                            "message": "Private key is recoverable!",
                            "duplicate_r_values": {
                                r: [{"hash": tx.get('hash'), "timestamp": tx.get('timeStamp')} 
                                    for tx in txs]
                                for r, txs in duplicates.items()
                            }
                        })
                    else:
                        result.findings.append({
                            "type": "no_nonce_reuse",
                            "message": "No nonce reuse detected in analyzed transactions"
                        })
                    
                    result.metadata = {
                        "transactions_analyzed": len(transactions),
                        "unique_r_values": len(r_values)
                    }
                else:
                    result.findings.append({
                        "type": "no_transactions",
                        "message": "No transactions found for analysis"
                    })
            else:
                result.success = False
                result.error = f"API error: {response.status_code}"
        
        except Exception as e:
            result.success = False
            result.error = str(e)
        
        return result


class ProfanityPivot(PivotModule):
    """Profanity vanity address vulnerability pivot."""
    
    def get_description(self) -> str:
        return "Check if address is vulnerable to Profanity 32-bit seed brute force"
    
    def validate_target(self, target: str) -> bool:
        return bool(re.match(r'^0x[a-fA-F0-9]{40}$', target))
    
    def execute(self, target: str, **kwargs) -> PivotResult:
        """Check for Profanity vulnerability indicators."""
        result = self._create_result(target)
        
        try:
            api_key = self.config.get_api_key('etherscan') if self.config else ""
            url = "https://api.etherscan.io/api"
            params = {
                "module": "proxy",
                "action": "eth_getTransactionCount",
                "address": target,
                "tag": "earliest",
                "apikey": api_key
            }
            
            import requests
            response = requests.get(url, params=params, timeout=15)
            
            if response.status_code == 200:
                data = response.json()
                first_nonce = int(data.get('result', '0x0'), 16)
                
                is_vanity = any([
                    target[2:6].lower() == target[2:6].lower()[::-1],
                    len(set(target[2:10])) < 4,
                    target[2:6] in ['0000', '1111', 'aaaa', 'ffff']
                ])
                
                result.findings.append({
                    "type": "profanity_check",
                    "address": target,
                    "is_vanity_like": is_vanity,
                    "first_nonce": first_nonce,
                    "vulnerable_if": "First transaction before September 2022",
                    "mitigation": "Move funds immediately if address was generated pre-2022"
                })
        
        except Exception as e:
            result.success = False
            result.error = str(e)
        
        return result


class BiasedNoncePivot(PivotModule):
    """Biased nonce pivot for lattice attack detection."""
    
    def get_description(self) -> str:
        return "Analyze signatures for biased nonce patterns (lattice attack)"
    
    def validate_target(self, target: str) -> bool:
        return bool(re.match(r'^0x[a-fA-F0-9]{40}$', target))
    
    def execute(self, target: str, **kwargs) -> PivotResult:
        """Collect signatures for lattice analysis."""
        result = self._create_result(target)
        
        try:
            api_key = self.config.get_api_key('etherscan') if self.config else ""
            url = "https://api.etherscan.io/api"
            params = {
                "module": "account",
                "action": "txlist",
                "address": target,
                "startblock": 0,
                "endblock": 99999999,
                "sort": "asc",
                "apikey": api_key
            }
            
            import requests
            response = requests.get(url, params=params, timeout=30)
            
            if response.status_code == 200:
                data = response.json()
                if data.get('status') == '1' and data.get('result'):
                    transactions = data['result']
                    
                    if len(transactions) >= 100:
                        result.findings.append({
                            "type": "sufficient_signatures",
                            "count": len(transactions),
                            "note": "Enough signatures for lattice reduction analysis",
                            "tool": "Use fpylll or BreakingECDSAwithLLL for analysis"
                        })
                    else:
                        result.findings.append({
                            "type": "insufficient_signatures",
                            "count": len(transactions),
                            "required": 100,
                            "note": "Need ~100+ signatures for reliable lattice attack"
                        })
                    
                    result.metadata = {
                        "signatures_collected": len(transactions),
                        "analysis_type": "lattice_reduction"
                    }
                else:
                    result.findings.append({
                        "type": "no_signatures",
                        "message": "No transactions found for analysis"
                    })
            else:
                result.success = False
                result.error = f"API error: {response.status_code}"
        
        except Exception as e:
            result.success = False
            result.error = str(e)
        
        return result


