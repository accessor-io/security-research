"""
Command-line interface for pivot system.
"""

import argparse
import sys
import json
from typing import List, Optional
from .engine import PivotEngine
from .config import Config
from .reporting import ReportGenerator


def main():
    """Main CLI entry point."""
    parser = argparse.ArgumentParser(
        description="OSINT Pivot System - Security Investigation Framework"
    )
    
    subparsers = parser.add_subparsers(dest='command', help='Commands')
    
    pivot_parser = subparsers.add_parser('pivot', help='Execute pivot technique')
    pivot_parser.add_argument('technique', help='Pivot technique name')
    pivot_parser.add_argument('target', help='Target to investigate')
    pivot_parser.add_argument('--kwargs', type=json.loads, default={},
                             help='Additional arguments as JSON')
    
    workflow_parser = subparsers.add_parser('workflow', help='Execute workflow')
    workflow_parser.add_argument('target', help='Target to investigate')
    workflow_parser.add_argument('--techniques', nargs='+',
                                help='Specific techniques to run (default: all)')
    workflow_parser.add_argument('--parallel', action='store_true', default=True,
                                help='Run techniques in parallel')
    
    list_parser = subparsers.add_parser('list', help='List available techniques')
    
    config_parser = subparsers.add_parser('config', help='Manage configuration')
    config_parser.add_argument('action', choices=['get', 'set', 'show'],
                              help='Configuration action')
    config_parser.add_argument('--key', help='Configuration key')
    config_parser.add_argument('--value', help='Configuration value')
    
    report_parser = subparsers.add_parser('report', help='Generate report')
    report_parser.add_argument('target', help='Target to generate report for')
    report_parser.add_argument('--format', choices=['json', 'markdown', 'csv'],
                             default='json', help='Report format')
    
    history_parser = subparsers.add_parser('history', help='View investigation history')
    history_parser.add_argument('--target', help='Filter by target')
    history_parser.add_argument('--technique', help='Filter by technique')
    
    graph_parser = subparsers.add_parser('graph', help='Build relationship graph')
    graph_parser.add_argument('target', help='Target entity')
    graph_parser.add_argument('--depth', type=int, default=2, help='Graph depth')
    
    args = parser.parse_args()
    
    if not args.command:
        parser.print_help()
        sys.exit(1)
    
    config = Config()
    engine = PivotEngine(config)
    
    if args.command == 'pivot':
        result = engine.execute_pivot(args.technique, args.target, **args.kwargs)
        print(json.dumps(result.to_dict(), indent=2))
    
    elif args.command == 'workflow':
        results = engine.execute_workflow(
            args.target,
            args.techniques,
            args.parallel
        )
        
        reporter = ReportGenerator(config.get("output.directory"))
        report_path = reporter.generate_json_report(results)
        print(f"Report saved to: {report_path}")
        print(f"\nSummary:")
        print(f"  Total techniques: {len(results)}")
        print(f"  Successful: {sum(1 for r in results.values() if r.success)}")
        print(f"  Failed: {sum(1 for r in results.values() if not r.success)}")
    
    elif args.command == 'list':
        techniques = engine.get_available_techniques()
        print("Available Pivot Techniques:\n")
        for name, desc in techniques.items():
            print(f"  {name:30} - {desc}")
    
    elif args.command == 'config':
        if args.action == 'show':
            print(json.dumps(config._config, indent=2))
        elif args.action == 'get':
            if args.key:
                value = config.get(args.key)
                print(value)
            else:
                print("Error: --key required for get action")
        elif args.action == 'set':
            if args.key and args.value:
                config.set(args.key, args.value)
                print(f"Set {args.key} = {args.value}")
            else:
                print("Error: --key and --value required for set action")
    
    elif args.command == 'report':
        history = engine.get_history(args.target)
        if not history:
            print(f"No history found for target: {args.target}")
            sys.exit(1)
        
        reporter = ReportGenerator(config.get("output.directory"))
        if args.format == 'json':
            path = reporter.generate_json_report({})
        elif args.format == 'markdown':
            path = reporter.generate_markdown_report({})
        else:
            path = reporter.generate_csv_report({})
        print(f"Report saved to: {path}")
    
    elif args.command == 'history':
        history = engine.get_history(args.target, args.technique)
        print(json.dumps(history, indent=2))
    
    elif args.command == 'graph':
        graph = engine.build_relationship_graph(args.target, args.depth)
        print(json.dumps(graph, indent=2))


if __name__ == '__main__':
    main()


