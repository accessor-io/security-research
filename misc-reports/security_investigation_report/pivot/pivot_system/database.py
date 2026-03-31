"""
Database layer for storing pivot results and relationships.
"""

import sqlite3
import json
from typing import Dict, Any, List, Optional
from datetime import datetime
from pathlib import Path
import logging


class PivotDatabase:
    """Database for storing pivot results and building relationship graphs."""
    
    def __init__(self, db_path: str):
        self.db_path = db_path
        self.logger = logging.getLogger(__name__)
        Path(db_path).parent.mkdir(parents=True, exist_ok=True)
        self._init_db()
    
    def _init_db(self) -> None:
        """Initialize database schema."""
        conn = sqlite3.connect(self.db_path)
        cursor = conn.cursor()
        
        cursor.execute("""
            CREATE TABLE IF NOT EXISTS pivot_results (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                technique TEXT NOT NULL,
                target TEXT NOT NULL,
                findings TEXT NOT NULL,
                metadata TEXT,
                timestamp TEXT NOT NULL,
                success INTEGER NOT NULL,
                error TEXT
            )
        """)
        
        cursor.execute("""
            CREATE TABLE IF NOT EXISTS relationships (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                source_type TEXT NOT NULL,
                source_value TEXT NOT NULL,
                relationship_type TEXT NOT NULL,
                target_type TEXT NOT NULL,
                target_value TEXT NOT NULL,
                confidence REAL,
                metadata TEXT,
                timestamp TEXT NOT NULL
            )
        """)
        
        cursor.execute("""
            CREATE TABLE IF NOT EXISTS targets (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                target_type TEXT NOT NULL,
                target_value TEXT UNIQUE NOT NULL,
                first_seen TEXT NOT NULL,
                last_seen TEXT NOT NULL,
                metadata TEXT
            )
        """)
        
        cursor.execute("""
            CREATE INDEX IF NOT EXISTS idx_target ON pivot_results(target)
        """)
        
        cursor.execute("""
            CREATE INDEX IF NOT EXISTS idx_technique ON pivot_results(technique)
        """)
        
        cursor.execute("""
            CREATE INDEX IF NOT EXISTS idx_source ON relationships(source_value)
        """)
        
        cursor.execute("""
            CREATE INDEX IF NOT EXISTS idx_target_rel ON relationships(target_value)
        """)
        
        conn.commit()
        conn.close()
    
    def store_result(self, result: Dict[str, Any]) -> int:
        """Store a pivot result."""
        conn = sqlite3.connect(self.db_path)
        cursor = conn.cursor()
        
        cursor.execute("""
            INSERT INTO pivot_results 
            (technique, target, findings, metadata, timestamp, success, error)
            VALUES (?, ?, ?, ?, ?, ?, ?)
        """, (
            result.get('technique'),
            result.get('target'),
            json.dumps(result.get('findings', [])),
            json.dumps(result.get('metadata', {})),
            result.get('timestamp'),
            int(result.get('success', True)),
            result.get('error')
        ))
        
        result_id = cursor.lastrowid
        conn.commit()
        conn.close()
        return result_id
    
    def store_relationship(self, source_type: str, source_value: str,
                          relationship_type: str, target_type: str,
                          target_value: str, confidence: float = 1.0,
                          metadata: Optional[Dict] = None) -> int:
        """Store a relationship between entities."""
        conn = sqlite3.connect(self.db_path)
        cursor = conn.cursor()
        
        cursor.execute("""
            INSERT INTO relationships
            (source_type, source_value, relationship_type, target_type,
             target_value, confidence, metadata, timestamp)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        """, (
            source_type, source_value, relationship_type, target_type,
            target_value, confidence,
            json.dumps(metadata or {}),
            datetime.now().isoformat()
        ))
        
        rel_id = cursor.lastrowid
        conn.commit()
        conn.close()
        return rel_id
    
    def get_results(self, target: Optional[str] = None,
                   technique: Optional[str] = None,
                   limit: int = 100) -> List[Dict[str, Any]]:
        """Retrieve pivot results."""
        conn = sqlite3.connect(self.db_path)
        conn.row_factory = sqlite3.Row
        cursor = conn.cursor()
        
        query = "SELECT * FROM pivot_results WHERE 1=1"
        params = []
        
        if target:
            query += " AND target = ?"
            params.append(target)
        
        if technique:
            query += " AND technique = ?"
            params.append(technique)
        
        query += " ORDER BY timestamp DESC LIMIT ?"
        params.append(limit)
        
        cursor.execute(query, params)
        rows = cursor.fetchall()
        conn.close()
        
        results = []
        for row in rows:
            result = dict(row)
            result['findings'] = json.loads(result['findings'])
            result['metadata'] = json.loads(result['metadata'] or '{}')
            results.append(result)
        
        return results
    
    def get_relationships(self, entity: str) -> List[Dict[str, Any]]:
        """Get all relationships for an entity."""
        conn = sqlite3.connect(self.db_path)
        conn.row_factory = sqlite3.Row
        cursor = conn.cursor()
        
        cursor.execute("""
            SELECT * FROM relationships
            WHERE source_value = ? OR target_value = ?
            ORDER BY timestamp DESC
        """, (entity, entity))
        
        rows = cursor.fetchall()
        conn.close()
        
        relationships = []
        for row in rows:
            rel = dict(row)
            rel['metadata'] = json.loads(rel['metadata'] or '{}')
            relationships.append(rel)
        
        return relationships
    
    def get_target_graph(self, target: str, depth: int = 2) -> Dict[str, Any]:
        """Build a relationship graph for a target."""
        visited = set()
        graph = {"nodes": [], "edges": []}
        
        def traverse(entity: str, current_depth: int):
            if current_depth > depth or entity in visited:
                return
            
            visited.add(entity)
            graph["nodes"].append({"id": entity, "depth": current_depth})
            
            relationships = self.get_relationships(entity)
            for rel in relationships:
                source = rel['source_value']
                target_val = rel['target_value']
                other = target_val if source == entity else source
                
                if other not in [n['id'] for n in graph["nodes"]]:
                    graph["nodes"].append({"id": other, "depth": current_depth + 1})
                
                graph["edges"].append({
                    "source": source,
                    "target": target_val,
                    "type": rel['relationship_type'],
                    "confidence": rel['confidence']
                })
                
                if current_depth < depth:
                    traverse(other, current_depth + 1)
        
        traverse(target, 0)
        return graph


