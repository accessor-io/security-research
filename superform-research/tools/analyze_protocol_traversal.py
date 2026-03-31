#!/usr/bin/env python3
"""
Analyze protocol traversal paths by extracting function selectors and call patterns
"""

import re
import json
from pathlib import Path
from collections import defaultdict, deque

# Known function selectors from analysis
KNOWN_SELECTORS = {
    '0x2c1c0ba4': {
        'name': 'singleDirectMultiVaultWithdraw',
        'contract': '0xf7de3c70f2db39a188a81052d2f3c8e3e217822a',
        'calls': ['0x41e6'],  # Helper function
        'external_calls': ['0x4232'],  # CALL to vault
        'state_writes': ['0x226f'],  # SSTORE slot 2
        'permission_checks': ['0x1cbf', '0x210d', '0x2065'],
    },
    '0x407c7b1d': {
        'name': 'singleDirectSingleVaultWithdraw',
        'contract': '0xf7de3c70f2db39a188a81052d2f3c8e3e217822a',
        'calls': [],
        'external_calls': ['0x14de'],
        'state_reads': ['0x1392', '0x1558'],  # SLOAD slot 2
        'permission_checks': ['0x1352'],  # CALLER check
    },
    '0x3452c8ed': {
        'name': 'unknown',
        'contract': '0xf7de3c70f2db39a188a81052d2f3c8e3e217822a',
        'calls': ['0xd14b23b4'],
        'external_calls': ['0xef5'],
        'state_reads': ['0xc25'],  # SLOAD slot 2
    },
    '0xd14b23b4': {
        'name': 'unknown (called by 0x3452c8ed)',
        'contract': 'external',
    },
    '0x21f8a721': {
        'name': 'getAddress(bytes32)',
        'contract': '0x17a332dc7b40ae701485023b219e9d6f493a2514',
        'writes': ['slot1'],
    },
    '0x48e4a649': {
        'name': 'permission check',
        'contract': '0xf7de3c70f2db39a188a81052d2f3c8e3e217822a',
    },
    '0xb7ba28cd': {
        'name': 'unknown permission check',
        'contract': '0xf7de3c70f2db39a188a81052d2f3c8e3e217822a',
    },
    '0xb60262ca': {
        'name': 'unknown permission check',
        'contract': '0xf7de3c70f2db39a188a81052d2f3c8e3e217822a',
    },
    '0xc7b9d530': {
        'name': 'unknown',
        'contract': '0xf7de3c70f2db39a188a81052d2f3c8e3e217822a',
        'state_writes': ['0x1231'],  # SSTORE slot 7
        'permission_checks': ['0x1203'],
    },
    '0x8a4adf24': {
        'name': 'unknown',
        'contract': '0xf7de3c70f2db39a188a81052d2f3c8e3e217822a',
        'state_writes': ['0xb48'],  # SSTORE slot 0
        'permission_checks': ['0xb56'],
    },
}

# Contract addresses
CONTRACTS = {
    '0xf7de3c70f2db39a188a81052d2f3c8e3e217822a': 'Main Contract (Proxy)',
    '0xbb51273d6c746910c7c06fe718f30c936170fed0': 'Implementation',
    '0x17a332dc7b40ae701485023b219e9d6f493a2514': 'Permission Contract (SuperRegistry)',
    '0x000000000022d473030f116ddee9f6b43ac78ba3': 'External Permission',
    '0xf7de3c70f2db39a188a81052d2f3c8e3e217822a': 'Permission Contract 2',
    '0xd85ec15a9f814d6173bf1a89273bfb3964aadaec': 'SuperformFactory',
    '0xa195608c2306a26f727d5199d5a382a4508308da': 'Unknown (hardcoded address)',
}

def extract_selectors_from_bytecode_precise(bytecode_path):
    """Extract function selectors more precisely"""
    with open(bytecode_path, 'r') as f:
        content = f.read()
    
    selectors = set()
    
    # Look for PUSH4 (0x63) followed by exactly 4 bytes
    # This is the standard pattern for function selector matching
    for match in re.finditer(r'63([0-9a-f]{8})(?![0-9a-f])', content):
        selector = '0x' + match.group(1)
        # Filter out common non-selector patterns
        if not selector.startswith('0x0000') and not selector.startswith('0xffff'):
            selectors.add(selector)
    
    # Also look for selectors in known patterns
    # Function selector is typically 4 bytes after certain opcodes
    return sorted(selectors)

def build_call_graph():
    """Build call graph from known selectors"""
    graph = defaultdict(list)
    
    for selector, info in KNOWN_SELECTORS.items():
        if 'calls' in info:
            for call_addr in info.get('calls', []):
                graph[selector].append(('internal', call_addr))
        
        if 'external_calls' in info:
            for call_addr in info.get('external_calls', []):
                graph[selector].append(('external', call_addr))
    
    return graph

def trace_paths(start_selector, graph, visited=None, depth=0, max_depth=10):
    """Trace all possible paths from a starting selector"""
    if visited is None:
        visited = set()
    
    if depth > max_depth or start_selector in visited:
        return []
    
    visited.add(start_selector)
    paths = [[start_selector]]
    
    if start_selector not in graph:
        return paths
    
    for call_type, target in graph[start_selector]:
        if call_type == 'internal':
            # Internal call - continue tracing
            sub_paths = trace_paths(target, graph, visited.copy(), depth + 1, max_depth)
            for sub_path in sub_paths:
                paths.append([start_selector] + sub_path)
        else:
            # External call - end of path (or reentrancy point)
            paths.append([start_selector, f'EXTERNAL_CALL_{target}'])
    
    return paths

def analyze_traversal_paths():
    """Analyze all possible traversal paths"""
    graph = build_call_graph()
    
    all_paths = {}
    
    # Trace from each known entry point
    entry_points = ['0x2c1c0ba4', '0x407c7b1d', '0x3452c8ed', '0xc7b9d530', '0x8a4adf24']
    
    for entry in entry_points:
        if entry in KNOWN_SELECTORS:
            paths = trace_paths(entry, graph)
            all_paths[entry] = {
                'function': KNOWN_SELECTORS[entry]['name'],
                'paths': paths
            }
    
    return all_paths

def main():
    bcbot_dir = Path('/Users/acc/misc/bcbot')
    sortie_dir = bcbot_dir / 'sortie_20251203_182313'
    
    print("=" * 80)
    print("PROTOCOL TRAVERSAL PATH ANALYSIS")
    print("=" * 80)
    
    # Extract selectors from each contract
    bytecode_files = list(bcbot_dir.glob('0x*-bytec'))
    contract_selectors = {}
    
    for bytecode_file in bytecode_files:
        contract_addr = bytecode_file.stem.replace('-bytec', '')
        selectors = extract_selectors_from_bytecode_precise(bytecode_file)
        contract_selectors[contract_addr] = selectors
        print(f"\n{CONTRACTS.get(contract_addr, contract_addr)}")
        print(f"  Found {len(selectors)} function selectors")
    
    # Analyze traversal paths
    print("\n" + "=" * 80)
    print("TRAVERSAL PATHS")
    print("=" * 80)
    
    traversal_paths = analyze_traversal_paths()
    
    for selector, data in traversal_paths.items():
        func_name = data['function']
        paths = data['paths']
        print(f"\n{selector} ({func_name}):")
        print(f"  {len(paths)} possible paths")
        for i, path in enumerate(paths[:5], 1):
            print(f"    Path {i}: {' -> '.join(str(p) for p in path)}")
        if len(paths) > 5:
            print(f"    ... and {len(paths) - 5} more paths")
    
    # Save results
    output = {
        'contract_selectors': {k: list(v) for k, v in contract_selectors.items()},
        'known_selectors': KNOWN_SELECTORS,
        'traversal_paths': traversal_paths,
        'contracts': CONTRACTS,
    }
    
    output_file = sortie_dir / 'protocol_traversal_analysis.json'
    with open(output_file, 'w') as f:
        json.dump(output, f, indent=2)
    
    print(f"\nResults saved to: {output_file}")
    
    return output

if __name__ == '__main__':
    main()






