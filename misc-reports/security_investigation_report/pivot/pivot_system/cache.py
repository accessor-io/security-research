"""
Caching layer for pivot results.
"""

import hashlib
import json
import time
from typing import Any, Optional
from pathlib import Path
import logging


class Cache:
    """Simple file-based cache for pivot results."""
    
    def __init__(self, cache_dir: str = None, ttl: int = 3600):
        self.cache_dir = Path(cache_dir) if cache_dir else Path.home() / ".pivot_system" / "cache"
        self.cache_dir.mkdir(parents=True, exist_ok=True)
        self.ttl = ttl
        self.logger = logging.getLogger(__name__)
    
    def _get_cache_key(self, technique: str, target: str, kwargs: dict) -> str:
        """Generate cache key from technique, target, and kwargs."""
        key_data = f"{technique}:{target}:{json.dumps(kwargs, sort_keys=True)}"
        return hashlib.sha256(key_data.encode()).hexdigest()
    
    def get(self, technique: str, target: str, kwargs: dict = None) -> Optional[Any]:
        """Get cached result."""
        if kwargs is None:
            kwargs = {}
        
        cache_key = self._get_cache_key(technique, target, kwargs)
        cache_file = self.cache_dir / f"{cache_key}.json"
        
        if not cache_file.exists():
            return None
        
        try:
            with open(cache_file, 'r') as f:
                cached = json.load(f)
            
            if time.time() - cached['timestamp'] > self.ttl:
                cache_file.unlink()
                return None
            
            return cached['data']
        except (json.JSONDecodeError, IOError, KeyError) as e:
            self.logger.warning(f"Cache read error: {e}")
            return None
    
    def set(self, technique: str, target: str, data: Any, kwargs: dict = None) -> None:
        """Cache result."""
        if kwargs is None:
            kwargs = {}
        
        cache_key = self._get_cache_key(technique, target, kwargs)
        cache_file = self.cache_dir / f"{cache_key}.json"
        
        try:
            with open(cache_file, 'w') as f:
                json.dump({
                    'timestamp': time.time(),
                    'data': data
                }, f)
        except IOError as e:
            self.logger.warning(f"Cache write error: {e}")
    
    def clear(self) -> None:
        """Clear all cached results."""
        for cache_file in self.cache_dir.glob("*.json"):
            try:
                cache_file.unlink()
            except IOError:
                pass


