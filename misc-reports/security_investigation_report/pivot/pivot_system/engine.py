"""
Main pivot engine for orchestrating investigations.
"""

import logging
from typing import Dict, Any, List, Optional
from concurrent.futures import ThreadPoolExecutor, as_completed
from .base import PivotModule, PivotResult
from .database import PivotDatabase
from .config import Config


class PivotEngine:
    """Main engine for executing pivot techniques."""
    
    def __init__(self, config: Optional[Config] = None, db: Optional[PivotDatabase] = None):
        self.config = config or Config()
        self.db = db or PivotDatabase(self.config.get("database.path"))
        self.logger = logging.getLogger(__name__)
        self.modules: Dict[str, PivotModule] = {}
        self._register_default_modules()
    
    def _register_default_modules(self):
        """Register all available pivot modules."""
        from .pivots.infrastructure import FaviconHashPivot, SSLCertificatePivot, GoogleAnalyticsPivot
        from .pivots.crypto import ENSPivot, BridgePivot, POAPPivot, FirstGasPivot
        from .pivots.identity import GitHubPGPPivot, DiscordSnowflakePivot, BSSIDPivot, DocumentMetadataPivot
        from .pivots.keys import NonceReusePivot, ProfanityPivot, BiasedNoncePivot
        from .pivots.contracts import HoneypotPivot, StorageSlotPivot, SandwichPivot, Create2Pivot
        
        modules = [
            FaviconHashPivot(self.config, self.logger),
            SSLCertificatePivot(self.config, self.logger),
            GoogleAnalyticsPivot(self.config, self.logger),
            ENSPivot(self.config, self.logger),
            BridgePivot(self.config, self.logger),
            POAPPivot(self.config, self.logger),
            FirstGasPivot(self.config, self.logger),
            GitHubPGPPivot(self.config, self.logger),
            DiscordSnowflakePivot(self.config, self.logger),
            BSSIDPivot(self.config, self.logger),
            DocumentMetadataPivot(self.config, self.logger),
            NonceReusePivot(self.config, self.logger),
            ProfanityPivot(self.config, self.logger),
            BiasedNoncePivot(self.config, self.logger),
            HoneypotPivot(self.config, self.logger),
            StorageSlotPivot(self.config, self.logger),
            SandwichPivot(self.config, self.logger),
            Create2Pivot(self.config, self.logger),
        ]
        
        for module in modules:
            self.modules[module.name] = module
    
    def register_module(self, module: PivotModule):
        """Register a custom pivot module."""
        self.modules[module.name] = module
    
    def execute_pivot(self, technique: str, target: str, **kwargs) -> PivotResult:
        """Execute a single pivot technique."""
        if technique not in self.modules:
            result = PivotResult(
                technique=technique,
                target=target,
                success=False,
                error=f"Unknown technique: {technique}"
            )
            return result
        
        module = self.modules[technique]
        
        if not module.validate_target(target):
            result = PivotResult(
                technique=technique,
                target=target,
                success=False,
                error=f"Invalid target format for {technique}"
            )
            return result
        
        try:
            result = module.execute(target, **kwargs)
            self.db.store_result(result.to_dict())
            return result
        except Exception as e:
            self.logger.error(f"Error executing {technique}: {e}")
            result = PivotResult(
                technique=technique,
                target=target,
                success=False,
                error=str(e)
            )
            return result
    
    def execute_workflow(self, target: str, techniques: Optional[List[str]] = None,
                        parallel: bool = True) -> Dict[str, PivotResult]:
        """Execute multiple pivot techniques on a target."""
        if techniques is None:
            techniques = list(self.modules.keys())
        
        results = {}
        
        if parallel and len(techniques) > 1:
            max_workers = self.config.get("processing.max_workers", 4)
            with ThreadPoolExecutor(max_workers=max_workers) as executor:
                futures = {
                    executor.submit(self.execute_pivot, tech, target): tech
                    for tech in techniques
                }
                
                for future in as_completed(futures):
                    technique = futures[future]
                    try:
                        result = future.result()
                        results[technique] = result
                    except Exception as e:
                        self.logger.error(f"Error in {technique}: {e}")
                        results[technique] = PivotResult(
                            technique=technique,
                            target=target,
                            success=False,
                            error=str(e)
                        )
        else:
            for technique in techniques:
                results[technique] = self.execute_pivot(technique, target)
        
        return results
    
    def get_available_techniques(self) -> Dict[str, str]:
        """Get list of available techniques with descriptions."""
        return {
            name: module.get_description()
            for name, module in self.modules.items()
        }
    
    def build_relationship_graph(self, target: str, depth: int = 2) -> Dict[str, Any]:
        """Build relationship graph for a target."""
        return self.db.get_target_graph(target, depth)
    
    def get_history(self, target: Optional[str] = None,
                   technique: Optional[str] = None) -> List[Dict[str, Any]]:
        """Get investigation history."""
        return self.db.get_results(target, technique)


