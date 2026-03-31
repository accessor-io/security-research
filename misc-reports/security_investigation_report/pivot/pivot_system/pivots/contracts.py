"""
Smart contract forensics: Honeypot, Storage Slot, Sandwich, CREATE2.
"""

import re
import requests
from typing import Dict, Any
from ..base import PivotModule, PivotResult


class HoneypotPivot(PivotModule):
    """Honeypot detection pivot for malicious token contracts."""
    
    def get_description(self) -> str:
        return "Detect honeypot contracts that prevent selling"
    
    def validate_target(self, target: str) -> bool:
        return bool(re.match(r'^0x[a-fA-F0-9]{40}$', target))
    
    def execute(self, target: str, **kwargs) -> PivotResult:
        """Analyze contract for honeypot indicators."""
        result = self._create_result(target)
        
        try:
            api_key = self.config.get_api_key('etherscan') if self.config else ""
            url = "https://api.etherscan.io/api"
            
            params = {
                "module": "contract",
                "action": "getsourcecode",
                "address": target,
                "apikey": api_key
            }
            
            response = requests.get(url, params=params, timeout=15)
            
            if response.status_code == 200:
                data = response.json()
                if data.get('status') == '1' and data.get('result'):
                    source = data['result'][0].get('SourceCode', '')
                    
                    honeypot_indicators = []
                    
                    if 'isAllowed' in source or 'whitelist' in source.lower():
                        honeypot_indicators.append("Whitelist check detected")
                    
                    if 'require(sender == owner' in source or 'require(msg.sender == owner' in source:
                        honeypot_indicators.append("Owner-only transfer restriction")
                    
                    if 'selfdestruct' in source.lower():
                        honeypot_indicators.append("Selfdestruct present - may be metamorphic")
                    
                    result.findings.append({
                        "type": "honeypot_analysis",
                        "contract_address": target,
                        "indicators": honeypot_indicators,
                        "severity": "HIGH" if honeypot_indicators else "LOW",
                        "note": "Manual code review required for definitive assessment"
                    })
                else:
                    result.findings.append({
                        "type": "no_source_code",
                        "message": "Contract source code not verified on Etherscan"
                    })
            else:
                result.success = False
                result.error = f"API error: {response.status_code}"
        
        except Exception as e:
            result.success = False
            result.error = str(e)
        
        return result


class StorageSlotPivot(PivotModule):
    """Storage slot pivot for reading private variables."""
    
    def get_description(self) -> str:
        return "Read private variables from contract storage slots"
    
    def validate_target(self, target: str) -> bool:
        return bool(re.match(r'^0x[a-fA-F0-9]{40}$', target))
    
    def execute(self, target: str, slot: int = 0, **kwargs) -> PivotResult:
        """Read storage slot from contract."""
        result = self._create_result(target)
        
        try:
            api_key = self.config.get_api_key('etherscan') if self.config else ""
            url = "https://api.etherscan.io/api"
            
            slot_hex = hex(slot)
            params = {
                "module": "proxy",
                "action": "eth_getStorageAt",
                "address": target,
                "position": slot_hex,
                "tag": "latest",
                "apikey": api_key
            }
            
            response = requests.get(url, params=params, timeout=15)
            
            if response.status_code == 200:
                data = response.json()
                if data.get('result'):
                    storage_value = data['result']
                    
                    result.findings.append({
                        "type": "storage_slot",
                        "contract": target,
                        "slot": slot,
                        "value_hex": storage_value,
                        "note": "Decode based on variable type (string, uint256, address, etc.)"
                    })
                    
                    result.metadata = {
                        "slot_number": slot,
                        "raw_value": storage_value
                    }
                else:
                    result.success = False
                    result.error = "No storage value returned"
            else:
                result.success = False
                result.error = f"API error: {response.status_code}"
        
        except Exception as e:
            result.success = False
            result.error = str(e)
        
        return result


class SandwichPivot(PivotModule):
    """Sandwich attack detection in mempool."""
    
    def get_description(self) -> str:
        return "Detect MEV sandwich attacks on transactions"
    
    def validate_target(self, target: str) -> bool:
        return bool(re.match(r'^0x[a-fA-F0-9]{64}$', target))
    
    def execute(self, target: str, **kwargs) -> PivotResult:
        """Analyze transaction for sandwich attack indicators."""
        result = self._create_result(target)
        
        try:
            api_key = self.config.get_api_key('etherscan') if self.config else ""
            url = "https://api.etherscan.io/api"
            
            params = {
                "module": "proxy",
                "action": "eth_getTransactionByHash",
                "txhash": target,
                "apikey": api_key
            }
            
            response = requests.get(url, params=params, timeout=15)
            
            if response.status_code == 200:
                data = response.json()
                if data.get('result'):
                    tx = data['result']
                    block_number = int(tx.get('blockNumber', '0x0'), 16)
                    
                    params_block = {
                        "module": "proxy",
                        "action": "eth_getBlockByNumber",
                        "tag": hex(block_number),
                        "boolean": "true",
                        "apikey": api_key
                    }
                    
                    block_response = requests.get(url, params=params_block, timeout=15)
                    
                    if block_response.status_code == 200:
                        block_data = block_response.json()
                        if block_data.get('result'):
                            transactions = block_data['result'].get('transactions', [])
                            
                            result.findings.append({
                                "type": "sandwich_analysis",
                                "transaction_hash": target,
                                "block_number": block_number,
                                "transactions_in_block": len(transactions),
                                "note": "Check for front-run and back-run transactions in same block"
                            })
            
        except Exception as e:
            result.success = False
            result.error = str(e)
        
        return result


class Create2Pivot(PivotModule):
    """CREATE2 pivot for detecting metamorphic contracts."""
    
    def get_description(self) -> str:
        return "Detect metamorphic contracts using CREATE2 and SELFDESTRUCT"
    
    def validate_target(self, target: str) -> bool:
        return bool(re.match(r'^0x[a-fA-F0-9]{40}$', target))
    
    def execute(self, target: str, **kwargs) -> PivotResult:
        """Check contract for metamorphic indicators."""
        result = self._create_result(target)
        
        try:
            api_key = self.config.get_api_key('etherscan') if self.config else ""
            url = "https://api.etherscan.io/api"
            
            params = {
                "module": "contract",
                "action": "getsourcecode",
                "address": target,
                "apikey": api_key
            }
            
            response = requests.get(url, params=params, timeout=15)
            
            if response.status_code == 200:
                data = response.json()
                if data.get('status') == '1' and data.get('result'):
                    source = data['result'][0].get('SourceCode', '')
                    
                    is_metamorphic = 'selfdestruct' in source.lower() or 'SELFDESTRUCT' in source
                    
                    result.findings.append({
                        "type": "create2_analysis",
                        "contract_address": target,
                        "is_metamorphic": is_metamorphic,
                        "severity": "HIGH" if is_metamorphic else "LOW",
                        "warning": "Metamorphic contracts can change code at same address",
                        "note": "Check deployment history for CREATE2 usage"
                    })
                else:
                    result.findings.append({
                        "type": "no_source_code",
                        "message": "Contract source code not verified"
                    })
            else:
                result.success = False
                result.error = f"API error: {response.status_code}"
        
        except Exception as e:
            result.success = False
            result.error = str(e)
        
        return result


