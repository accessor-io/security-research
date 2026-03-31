"""
Reporting system for pivot results.
"""

import json
import csv
from pathlib import Path
from typing import Dict, Any, List
from datetime import datetime
from .base import PivotResult


class ReportGenerator:
    """Generate reports from pivot results."""
    
    def __init__(self, output_dir: str = "./reports"):
        self.output_dir = Path(output_dir)
        self.output_dir.mkdir(parents=True, exist_ok=True)
    
    def generate_json_report(self, results: Dict[str, PivotResult],
                            filename: Optional[str] = None) -> str:
        """Generate JSON report."""
        if filename is None:
            timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
            filename = f"pivot_report_{timestamp}.json"
        
        filepath = self.output_dir / filename
        
        report = {
            "timestamp": datetime.now().isoformat(),
            "results": {
                name: result.to_dict()
                for name, result in results.items()
            },
            "summary": self._generate_summary(results)
        }
        
        with open(filepath, 'w') as f:
            json.dump(report, f, indent=2)
        
        return str(filepath)
    
    def generate_markdown_report(self, results: Dict[str, PivotResult],
                                 filename: Optional[str] = None) -> str:
        """Generate Markdown report."""
        if filename is None:
            timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
            filename = f"pivot_report_{timestamp}.md"
        
        filepath = self.output_dir / filename
        
        with open(filepath, 'w') as f:
            f.write("# Pivot Investigation Report\n\n")
            f.write(f"Generated: {datetime.now().isoformat()}\n\n")
            f.write("## Summary\n\n")
            
            summary = self._generate_summary(results)
            f.write(f"- Total Techniques: {summary['total_techniques']}\n")
            f.write(f"- Successful: {summary['successful']}\n")
            f.write(f"- Failed: {summary['failed']}\n")
            f.write(f"- Total Findings: {summary['total_findings']}\n\n")
            
            f.write("## Results\n\n")
            
            for name, result in results.items():
                f.write(f"### {name}\n\n")
                f.write(f"**Target:** {result.target}\n\n")
                f.write(f"**Status:** {'Success' if result.success else 'Failed'}\n\n")
                
                if result.error:
                    f.write(f"**Error:** {result.error}\n\n")
                
                if result.findings:
                    f.write("**Findings:**\n\n")
                    for finding in result.findings:
                        f.write(f"- {json.dumps(finding, indent=2)}\n\n")
                
                f.write("---\n\n")
        
        return str(filepath)
    
    def generate_csv_report(self, results: Dict[str, PivotResult],
                           filename: Optional[str] = None) -> str:
        """Generate CSV report."""
        if filename is None:
            timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
            filename = f"pivot_report_{timestamp}.csv"
        
        filepath = self.output_dir / filename
        
        with open(filepath, 'w', newline='') as f:
            writer = csv.writer(f)
            writer.writerow(['Technique', 'Target', 'Success', 'Findings Count', 'Error'])
            
            for name, result in results.items():
                writer.writerow([
                    name,
                    result.target,
                    result.success,
                    len(result.findings),
                    result.error or ''
                ])
        
        return str(filepath)
    
    def _generate_summary(self, results: Dict[str, PivotResult]) -> Dict[str, Any]:
        """Generate summary statistics."""
        total = len(results)
        successful = sum(1 for r in results.values() if r.success)
        failed = total - successful
        total_findings = sum(len(r.findings) for r in results.values())
        
        return {
            "total_techniques": total,
            "successful": successful,
            "failed": failed,
            "total_findings": total_findings
        }


