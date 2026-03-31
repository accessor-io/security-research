"""
Base classes for pivot modules.
"""

from abc import ABC, abstractmethod
from typing import Dict, Any, List, Optional
from dataclasses import dataclass, field
from datetime import datetime
import logging


@dataclass
class PivotResult:
    """Result from a pivot operation."""
    technique: str
    target: str
    findings: List[Dict[str, Any]] = field(default_factory=list)
    metadata: Dict[str, Any] = field(default_factory=dict)
    timestamp: datetime = field(default_factory=datetime.now)
    success: bool = True
    error: Optional[str] = None
    
    def to_dict(self) -> Dict[str, Any]:
        """Convert result to dictionary."""
        return {
            "technique": self.technique,
            "target": self.target,
            "findings": self.findings,
            "metadata": self.metadata,
            "timestamp": self.timestamp.isoformat(),
            "success": self.success,
            "error": self.error
        }


class PivotModule(ABC):
    """Base class for all pivot modules."""
    
    def __init__(self, config=None, logger=None):
        self.config = config
        self.logger = logger or logging.getLogger(self.__class__.__name__)
        self.name = self.__class__.__name__
    
    @abstractmethod
    def execute(self, target: str, **kwargs) -> PivotResult:
        """
        Execute the pivot technique.
        
        Args:
            target: The target to investigate (address, domain, etc.)
            **kwargs: Additional parameters specific to the pivot
            
        Returns:
            PivotResult object with findings
        """
        pass
    
    @abstractmethod
    def get_description(self) -> str:
        """Get description of the pivot technique."""
        pass
    
    def validate_target(self, target: str) -> bool:
        """Validate target format. Override in subclasses."""
        return bool(target and isinstance(target, str))
    
    def _create_result(self, target: str, success: bool = True, 
                      error: Optional[str] = None) -> PivotResult:
        """Create a PivotResult instance."""
        return PivotResult(
            technique=self.name,
            target=target,
            success=success,
            error=error
        )


