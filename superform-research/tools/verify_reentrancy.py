#!/usr/bin/env python3
"""
Programmatic verification of reentrancy vulnerability in CALL at 0x4232
Checks execution flow and state change order
"""

import re
from collections import defaultdict

def parse_bytecode(filename):
    """Parse disassembled bytecode into structured format"""
    instructions = []
    with open(filename, 'r') as f:
        for line in f:
            # Match pattern: 0xXXXX: OPCODE
            match = re.match(r'\s*(0x[0-9a-f]+):\s+(\w+)', line, re.IGNORECASE)
            if match:
                addr = int(match.group(1), 16)
                opcode = match.group(2)
                instructions.append((addr, opcode, line.strip()))
    return instructions

def find_jumps(instructions):
    """Build jump graph"""
    jumps = {}  # addr -> target
    jumpdests = set()  # valid jump destinations
    
    for addr, opcode, _ in instructions:
        if opcode == 'JUMPDEST':
            jumpdests.add(addr)
    
    for i, (addr, opcode, line) in enumerate(instructions):
        if opcode in ['JUMP', 'JUMPI']:
            # Look for PUSH before JUMP/JUMPI
            if i > 0:
                prev_addr, prev_opcode, prev_line = instructions[i-1]
                if prev_opcode.startswith('PUSH'):
                    # Extract hex value from PUSH instruction
                    hex_match = re.search(r'0x[0-9a-f]+', prev_line, re.IGNORECASE)
                    if hex_match:
                        target = int(hex_match.group(0), 16)
                        if target in jumpdests:
                            jumps[addr] = target
    
    return jumps, jumpdests

def trace_execution(instructions, start_addr, target_addrs, max_depth=100):
    """Trace execution flow from start_addr to target addresses"""
    jumps, jumpdests = find_jumps(instructions)
    visited = set()
    paths = []
    
    def dfs(current_addr, path, depth):
        if depth > max_depth or current_addr in visited:
            return
        visited.add(current_addr)
        
        # Find instruction at current address
        current_idx = None
        for idx, (addr, _, _) in enumerate(instructions):
            if addr == current_addr:
                current_idx = idx
                break
        
        if current_idx is None:
            return
        
        # Check if we reached a target
        if current_addr in target_addrs:
            paths.append(path + [current_addr])
            return
        
        # Get current instruction
        _, opcode, _ = instructions[current_idx]
        
        # Find next instruction
        next_idx = current_idx + 1
        if next_idx < len(instructions):
            next_addr, next_opcode, _ = instructions[next_idx]
            
            # Handle jumps
            if current_addr in jumps:
                target = jumps[current_addr]
                if opcode == 'JUMPI':
                    # Conditional jump - follow both paths
                    dfs(target, path + [current_addr], depth + 1)  # jump taken
                    dfs(next_addr, path + [current_addr], depth + 1)  # jump not taken
                else:
                    # Unconditional jump
                    dfs(target, path + [current_addr], depth + 1)
            else:
                # Normal flow
                dfs(next_addr, path + [current_addr], depth + 1)
    
    dfs(start_addr, [], 0)
    return paths

def analyze_reentrancy(instructions):
    """Analyze reentrancy vulnerability"""
    results = {
        'call_4232': {},
        'call_4075': {},
        'sstore_226f': {}
    }
    
    # Find key instructions
    call_4232 = None
    call_4075 = None
    sstore_226f = None
    
    for addr, opcode, line in instructions:
        if addr == 0x4232 and opcode == 'CALL':
            call_4232 = addr
        if addr == 0x4075 and opcode == 'CALL':
            call_4075 = addr
        if addr == 0x226f and opcode == 'SSTORE':
            sstore_226f = addr
    
    print("=" * 80)
    print("REENTRANCY VULNERABILITY VERIFICATION")
    print("=" * 80)
    
    # Analyze CALL at 0x4232
    if call_4232:
        print(f"\n[CALL at 0x4232]")
        print(f"Found CALL instruction at 0x4232")
        
        # Find function entry point (look backwards for JUMPDEST)
        func_start = None
        for i, (addr, opcode, _) in enumerate(instructions):
            if addr == 0x4232:
                # Look backwards for JUMPDEST
                for j in range(i, max(0, i-100), -1):
                    if instructions[j][1] == 'JUMPDEST':
                        func_start = instructions[j][0]
                        break
                break
        
        if func_start:
            print(f"Function starts at: 0x{func_start:x}")
        
        # Check for SSTORE before CALL
        sstores_before = []
        sstores_after = []
        
        for addr, opcode, _ in instructions:
            if opcode == 'SSTORE':
                if addr < 0x4232:
                    sstores_before.append(addr)
                elif addr > 0x4232:
                    sstores_after.append(addr)
        
        # Check if 0x226f is before or after
        if sstore_226f:
            if sstore_226f < 0x4232:
                print(f"⚠️  SSTORE at 0x226f occurs BEFORE CALL at 0x4232")
                print(f"   This would be SAFE (state updated before external call)")
            else:
                print(f"🚨 SSTORE at 0x226f occurs AFTER CALL at 0x4232")
                print(f"   This is VULNERABLE (state updated after external call)")
                print(f"   Reentrancy risk: HIGH")
        
        # Trace execution path
        print(f"\nTracing execution flow...")
        if func_start:
            paths_to_call = trace_execution(instructions, func_start, [0x4232], max_depth=200)
            paths_to_sstore = trace_execution(instructions, func_start, [0x226f], max_depth=200)
            
            print(f"Paths to CALL at 0x4232: {len(paths_to_call)}")
            print(f"Paths to SSTORE at 0x226f: {len(paths_to_sstore)}")
            
            # Check if there's a path where SSTORE comes after CALL
            vulnerable = False
            for path in paths_to_sstore:
                if 0x4232 in path and 0x226f in path:
                    call_idx = path.index(0x4232)
                    sstore_idx = path.index(0x226f)
                    if sstore_idx > call_idx:
                        vulnerable = True
                        print(f"🚨 VULNERABLE PATH FOUND:")
                        print(f"   CALL at 0x4232 (index {call_idx})")
                        print(f"   SSTORE at 0x226f (index {sstore_idx})")
                        print(f"   SSTORE occurs {sstore_idx - call_idx} instructions after CALL")
                        break
            
            if not vulnerable:
                print(f"✅ No vulnerable path found (SSTORE always before CALL)")
    
    # Analyze CALL at 0x4075
    if call_4075:
        print(f"\n[CALL at 0x4075]")
        print(f"Found CALL instruction at 0x4075")
        
        # Find function entry point
        func_start = None
        for i, (addr, opcode, _) in enumerate(instructions):
            if addr == 0x4075:
                for j in range(i, max(0, i-100), -1):
                    if instructions[j][1] == 'JUMPDEST':
                        func_start = instructions[j][0]
                        break
                break
        
        if func_start:
            print(f"Function starts at: 0x{func_start:x}")
        
        # Check for SSTORE before/after
        sstores_before = []
        sstores_after = []
        
        for addr, opcode, _ in instructions:
            if opcode == 'SSTORE':
                if addr < 0x4075:
                    sstores_before.append(addr)
                elif addr > 0x4075:
                    sstores_after.append(addr)
        
        print(f"SSTORE operations before CALL: {len(sstores_before)}")
        print(f"SSTORE operations after CALL: {len(sstores_after)}")
        
        if sstores_before:
            print(f"✅ State changes occur before CALL (safe)")
        elif sstores_after:
            print(f"⚠️  State changes occur after CALL (potential reentrancy risk)")
        else:
            print(f"⚠️  No SSTORE operations found in this function (verify manually)")
    
    return results

def main():
    filename = 'dis-bytecode'
    print(f"Parsing bytecode from {filename}...")
    instructions = parse_bytecode(filename)
    print(f"Parsed {len(instructions)} instructions")
    
    results = analyze_reentrancy(instructions)
    
    print("\n" + "=" * 80)
    print("ANALYSIS COMPLETE")
    print("=" * 80)

if __name__ == '__main__':
    main()







