#!/usr/bin/env python3
"""
Cwallet Source Code Vulnerability Scanner
Analyzes JavaScript source code for common security vulnerabilities
"""

import re
import os
import json
from pathlib import Path

class VulnerabilityScanner:
    def __init__(self):
        self.vulnerabilities = []
        self.patterns = {
            'hardcoded_secrets': [
                r'(api[_-]?key|apikey|secret|password|token|private[_-]?key)\s*[:=]\s*["\']([^"\']{10,})["\']',
                r'(api[_-]?key|apikey|secret|password|token|private[_-]?key)\s*[:=]\s*([A-Za-z0-9+/=]{20,})',
            ],
            'eval_usage': [
                r'eval\s*\(',
                r'Function\s*\(\s*["\']',
                r'setTimeout\s*\(\s*["\']',
                r'setInterval\s*\(\s*["\']',
            ],
            'innerhtml_usage': [
                r'\.innerHTML\s*=',
                r'\.outerHTML\s*=',
                r'\.insertAdjacentHTML\s*\(',
            ],
            'dangerous_functions': [
                r'document\.write\s*\(',
                r'document\.writeln\s*\(',
                r'\.dangerouslySetInnerHTML',
            ],
            'xss_patterns': [
                r'location\.(href|hash|search)\s*=',
                r'window\.location\s*=',
                r'window\.open\s*\(',
            ],
            'insecure_crypto': [
                r'Math\.random\s*\(',
                r'crypto\.getRandomValues\s*=\s*undefined',
            ],
            'localstorage_sensitive': [
                r'localStorage\.(setItem|getItem)\s*\(\s*["\'](password|secret|key|token|private)',
            ],
            'weak_validation': [
                r'if\s*\(\s*!\s*\w+\s*\)\s*return',
                r'if\s*\(\s*\w+\s*==\s*null\s*\)',
            ],
            'sql_injection_patterns': [
                r'["\'].*\+.*\+.*["\']',
                r'query\s*=\s*["\'].*\+',
            ],
            'cors_misconfig': [
                r'Access-Control-Allow-Origin\s*:\s*\*',
                r'Access-Control-Allow-Origin\s*:\s*true',
            ],
            'exposed_endpoints': [
                r'(api|endpoint|url)\s*[:=]\s*["\'](https?://[^"\']+)["\']',
            ],
            'unsafe_deserialization': [
                r'JSON\.parse\s*\(\s*(location|window|document)',
                r'eval\s*\(\s*JSON\.parse',
            ],
        }
    
    def scan_file(self, filepath):
        """Scan a single file for vulnerabilities"""
        try:
            with open(filepath, 'r', encoding='utf-8', errors='ignore') as f:
                content = f.read()
                lines = content.split('\n')
        except Exception as e:
            return []
        
        findings = []
        
        for vuln_type, patterns in self.patterns.items():
            for pattern in patterns:
                matches = re.finditer(pattern, content, re.IGNORECASE | re.MULTILINE)
                for match in matches:
                    line_num = content[:match.start()].count('\n') + 1
                    line_content = lines[line_num - 1] if line_num <= len(lines) else ''
                    
                    findings.append({
                        'type': vuln_type,
                        'severity': self._get_severity(vuln_type),
                        'line': line_num,
                        'match': match.group(0)[:100],
                        'context': line_content.strip()[:200],
                        'file': str(filepath)
                    })
        
        return findings
    
    def _get_severity(self, vuln_type):
        """Determine severity based on vulnerability type"""
        high_severity = ['hardcoded_secrets', 'eval_usage', 'unsafe_deserialization', 'sql_injection_patterns']
        medium_severity = ['innerhtml_usage', 'dangerous_functions', 'xss_patterns', 'insecure_crypto', 'cors_misconfig']
        low_severity = ['localstorage_sensitive', 'weak_validation', 'exposed_endpoints']
        
        if vuln_type in high_severity:
            return 'HIGH'
        elif vuln_type in medium_severity:
            return 'MEDIUM'
        else:
            return 'LOW'
    
    def scan_directory(self, directory):
        """Scan all JavaScript files in a directory"""
        all_findings = []
        js_files = list(Path(directory).glob('*.js'))
        
        for js_file in js_files:
            findings = self.scan_file(js_file)
            all_findings.extend(findings)
        
        return all_findings
    
    def generate_report(self, findings, output_file):
        """Generate a vulnerability report"""
        report = {
            'summary': {
                'total_findings': len(findings),
                'high': len([f for f in findings if f['severity'] == 'HIGH']),
                'medium': len([f for f in findings if f['severity'] == 'MEDIUM']),
                'low': len([f for f in findings if f['severity'] == 'LOW']),
            },
            'findings': findings
        }
        
        with open(output_file, 'w') as f:
            json.dump(report, f, indent=2)
        
        # Generate human-readable report
        txt_report = output_file.replace('.json', '.txt')
        with open(txt_report, 'w') as f:
            f.write("=" * 80 + "\n")
            f.write("CWALLET SOURCE CODE VULNERABILITY ANALYSIS REPORT\n")
            f.write("=" * 80 + "\n\n")
            
            f.write(f"Total Findings: {report['summary']['total_findings']}\n")
            f.write(f"High Severity: {report['summary']['high']}\n")
            f.write(f"Medium Severity: {report['summary']['medium']}\n")
            f.write(f"Low Severity: {report['summary']['low']}\n\n")
            
            f.write("=" * 80 + "\n")
            f.write("DETAILED FINDINGS\n")
            f.write("=" * 80 + "\n\n")
            
            # Group by severity
            for severity in ['HIGH', 'MEDIUM', 'LOW']:
                severity_findings = [f for f in findings if f['severity'] == severity]
                if severity_findings:
                    f.write(f"\n{severity} SEVERITY VULNERABILITIES:\n")
                    f.write("-" * 80 + "\n")
                    
                    for finding in severity_findings:
                        f.write(f"\nType: {finding['type']}\n")
                        f.write(f"File: {finding['file']}\n")
                        f.write(f"Line: {finding['line']}\n")
                        f.write(f"Match: {finding['match']}\n")
                        f.write(f"Context: {finding['context']}\n")
                        f.write("-" * 80 + "\n")
        
        return report

if __name__ == '__main__':
    scanner = VulnerabilityScanner()
    current_dir = Path(__file__).parent
    
    print("[*] Scanning JavaScript files for vulnerabilities...")
    findings = scanner.scan_directory(current_dir)
    
    print(f"[+] Found {len(findings)} potential vulnerabilities")
    
    report_file = current_dir / 'vulnerability_report.json'
    scanner.generate_report(findings, str(report_file))
    
    print(f"[+] Report generated: {report_file}")
    print(f"[+] Text report: {report_file.with_suffix('.txt')}")













