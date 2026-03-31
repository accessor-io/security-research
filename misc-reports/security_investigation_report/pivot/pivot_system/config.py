"""
Configuration management for the pivot system.
"""

import os
import json
from pathlib import Path
from typing import Dict, Any, Optional


class Config:
    """Configuration manager for pivot system."""
    
    def __init__(self, config_path: Optional[str] = None):
        self.config_path = config_path or os.path.join(
            os.path.expanduser("~"), ".pivot_system", "config.json"
        )
        self.config_dir = Path(self.config_path).parent
        self.config_dir.mkdir(parents=True, exist_ok=True)
        self._config: Dict[str, Any] = {}
        self.load()
    
    def load(self) -> None:
        """Load configuration from file."""
        if os.path.exists(self.config_path):
            try:
                with open(self.config_path, 'r') as f:
                    self._config = json.load(f)
            except (json.JSONDecodeError, IOError):
                self._config = {}
        else:
            self._config = self._default_config()
            self.save()
    
    def save(self) -> None:
        """Save configuration to file."""
        with open(self.config_path, 'w') as f:
            json.dump(self._config, f, indent=2)
    
    def _default_config(self) -> Dict[str, Any]:
        """Return default configuration."""
        return {
            "database": {
                "path": str(self.config_dir / "pivot_data.db"),
                "type": "sqlite"
            },
            "api_keys": {
                "shodan": "",
                "censys": "",
                "etherscan": "",
                "solscan": "",
                "dehashed": ""
            },
            "rpc_endpoints": {
                "ethereum": "https://eth.llamarpc.com",
                "solana": "https://api.mainnet-beta.solana.com"
            },
            "output": {
                "format": "json",
                "directory": str(self.config_dir / "reports"),
                "verbose": False
            },
            "processing": {
                "max_workers": 4,
                "timeout": 30,
                "retry_attempts": 3
            },
            "cache": {
                "enabled": True,
                "ttl": 3600
            }
        }
    
    def get(self, key: str, default: Any = None) -> Any:
        """Get configuration value using dot notation."""
        keys = key.split('.')
        value = self._config
        for k in keys:
            if isinstance(value, dict):
                value = value.get(k)
            else:
                return default
            if value is None:
                return default
        return value
    
    def set(self, key: str, value: Any) -> None:
        """Set configuration value using dot notation."""
        keys = key.split('.')
        config = self._config
        for k in keys[:-1]:
            if k not in config:
                config[k] = {}
            config = config[k]
        config[keys[-1]] = value
        self.save()
    
    def get_api_key(self, service: str) -> str:
        """Get API key for a service."""
        return self.get(f"api_keys.{service}", "")
    
    def set_api_key(self, service: str, key: str) -> None:
        """Set API key for a service."""
        self.set(f"api_keys.{service}", key)


