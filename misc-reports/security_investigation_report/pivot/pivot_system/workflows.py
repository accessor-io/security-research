"""
Predefined workflows for common investigation scenarios.
"""

from typing import List, Dict, Any
from .engine import PivotEngine
from .base import PivotResult


class WorkflowManager:
    """Manager for predefined investigation workflows."""
    
    def __init__(self, engine: PivotEngine):
        self.engine = engine
    
    def wallet_investigation(self, address: str) -> Dict[str, PivotResult]:
        """Complete wallet investigation workflow."""
        techniques = [
            'ENSPivot',
            'FirstGasPivot',
            'BridgePivot',
            'POAPPivot',
            'NonceReusePivot',
            'ProfanityPivot',
        ]
        return self.engine.execute_workflow(address, techniques, parallel=True)
    
    def domain_investigation(self, domain: str) -> Dict[str, PivotResult]:
        """Complete domain investigation workflow."""
        techniques = [
            'FaviconHashPivot',
            'SSLCertificatePivot',
            'GoogleAnalyticsPivot',
        ]
        return self.engine.execute_workflow(domain, techniques, parallel=True)
    
    def contract_audit(self, contract_address: str) -> Dict[str, PivotResult]:
        """Smart contract security audit workflow."""
        techniques = [
            'HoneypotPivot',
            'Create2Pivot',
            'StorageSlotPivot',
        ]
        return self.engine.execute_workflow(contract_address, techniques, parallel=True)
    
    def identity_investigation(self, identifier: str) -> Dict[str, PivotResult]:
        """Identity investigation workflow."""
        techniques = []
        
        if identifier.isdigit() and len(identifier) >= 17:
            techniques.append('DiscordSnowflakePivot')
        elif 'github.com' in identifier or '/' in identifier:
            techniques.append('GitHubPGPPivot')
        elif ':' in identifier or '-' in identifier:
            techniques.append('BSSIDPivot')
        else:
            techniques.extend(['GitHubPGPPivot', 'DiscordSnowflakePivot'])
        
        return self.engine.execute_workflow(identifier, techniques, parallel=True)
    
    def crypto_osint(self, target: str) -> Dict[str, PivotResult]:
        """Crypto OSINT workflow."""
        techniques = [
            'ENSPivot',
            'BridgePivot',
            'POAPPivot',
            'FirstGasPivot',
        ]
        return self.engine.execute_workflow(target, techniques, parallel=True)


