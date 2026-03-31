#!/usr/bin/env python3
"""
Advanced programmatic verification of reentrancy vulnerability
Traces actual execution flow through function calls
"""

import re

def parse_bytecode(filename):
    """Parse disassembled bytecode into structured format"""
    instructions = []
    with open(filename, 'r') as f:
        for line in f:
            match = re.match(r'\s*(0x[0-9a-f]+):\s+(\w+)', line, re.IGNORECASE)
            if match:
                addr = int(match.group(1), 16)
                opcode = match.group(2)
                instructions.append((addr, opcode, line.strip()))
    return instructions

def find_function_calls(instructions):
    """Find all function calls (JUMP to JUMPDEST)"""
    jumpdests = set()
    for addr, opcode, _ in instructions:
        if opcode == 'JUMPDEST':
            jumpdests.add(addr)
    
    calls = {}  # caller_addr -> callee_addr
    for i, (addr, opcode, line) in enumerate(instructions):
        if opcode in ['JUMP', 'JUMPI'] and i > 0:
            prev_addr, prev_opcode, prev_line = instructions[i-1]
            if prev_opcode.startswith('PUSH'):
                hex_match = re.search(r'0x[0-9a-f]+', prev_line, re.IGNORECASE)
                if hex_match:
                    target = int(hex_match.group(0), 16)
                    if target in jumpdests:
                        calls[addr] = target
    return calls, jumpdests

def find_instruction_at(instructions, target_addr):
    """Find instruction at specific address"""
    for idx, (addr, opcode, line) in enumerate(instructions):
        if addr == target_addr:
            return idx, addr, opcode, line
    return None, None, None, None

def trace_to_target(instructions, start_addr, target_addr, calls, visited=None, path=None):
    """Trace execution from start to target, following function calls"""
    if visited is None:
        visited = set()
    if path is None:
        path = []
    
    if start_addr in visited:
        return None
    visited.add(start_addr)
    
    start_idx, _, _, _ = find_instruction_at(instructions, start_addr)
    if start_idx is None:
        return None
    
    # Check if we've reached target
    if start_addr == target_addr:
        return path + [start_addr]
    
    current_path = path + [start_addr]
    
    # Follow execution
    i = start_idx
    while i < len(instructions):
        addr, opcode, line = instructions[i]
        
        # Check if we hit target
        if addr == target_addr:
            return current_path + [addr]
        
        # Handle jumps
        if addr in calls:
            callee = calls[addr]
            # Recursively trace into callee
            result = trace_to_target(instructions, callee, target_addr, calls, visited.copy(), current_path)
            if result:
                return result
        
        # Handle conditional jumps
        if opcode == 'JUMPI' and i > 0:
            prev_addr, prev_opcode, prev_line = instructions[i-1]
            if prev_opcode.startswith('PUSH'):
                hex_match = re.search(r'0x[0-9a-f]+', prev_line, re.IGNORECASE)
                if hex_match:
                    target = int(hex_match.group(0), 16)
                    if target in [j[0] for j in instructions if j[1] == 'JUMPDEST']:
                        # Try both paths
                        result = trace_to_target(instructions, target, target_addr, calls, visited.copy(), current_path)
                        if result:
                            return result
        
        # Continue to next instruction
        i += 1
        if i < len(instructions):
            next_addr = instructions[i][0]
            if next_addr <= addr:  # Hit end of function or jumped
                break
    
    return None

def analyze_call_4232(instructions):
    """Analyze CALL at 0x4232 and SSTORE at 0x226f"""
    print("=" * 80)
    print("ANALYZING CALL at 0x4232 vs SSTORE at 0x226f")
    print("=" * 80)
    
    calls, jumpdests = find_function_calls(instructions)
    
    # Find function containing CALL at 0x4232
    call_idx, call_addr, call_opcode, _ = find_instruction_at(instructions, 0x4232)
    if call_idx is None:
        print("ERROR: CALL at 0x4232 not found")
        return
    
    # Find function start (JUMPDEST before CALL)
    func_start = None
    for i in range(call_idx, max(0, call_idx-200), -1):
        if instructions[i][1] == 'JUMPDEST':
            func_start = instructions[i][0]
            break
    
    print(f"\nCALL at 0x4232:")
    print(f"  Function starts at: 0x{func_start:x}")
    
    # Find where this function is called from
    callers = []
    for caller_addr, callee_addr in calls.items():
        if callee_addr == func_start:
            callers.append(caller_addr)
    
    print(f"  Called from: {[hex(c) for c in callers]}")
    
    # Find function containing SSTORE at 0x226f
    sstore_idx, sstore_addr, sstore_opcode, _ = find_instruction_at(instructions, 0x226f)
    if sstore_idx is None:
        print("ERROR: SSTORE at 0x226f not found")
        return
    
    sstore_func_start = None
    for i in range(sstore_idx, max(0, sstore_idx-200), -1):
        if instructions[i][1] == 'JUMPDEST':
            sstore_func_start = instructions[i][0]
            break
    
    print(f"\nSSTORE at 0x226f:")
    print(f"  Function starts at: 0x{sstore_func_start:x}")
    
    # Check if they're in the same function
    if func_start == sstore_func_start:
        print(f"\n⚠️  Both in same function - checking order...")
        if sstore_addr < call_addr:
            print(f"   SSTORE (0x{sstore_addr:x}) < CALL (0x{call_addr:x})")
            print(f"   ✅ SAFE: State updated before external call")
        else:
            print(f"   CALL (0x{call_addr:x}) < SSTORE (0x{sstore_addr:x})")
            print(f"   🚨 VULNERABLE: State updated after external call")
    else:
        print(f"\n⚠️  Different functions - tracing execution flow...")
        
        # Find parent function that calls both
        # Look for function that calls func_start
        parent_func = None
        for caller_addr in callers:
            # Find function containing caller
            for i, (addr, opcode, _) in enumerate(instructions):
                if addr == caller_addr:
                    for j in range(i, max(0, i-200), -1):
                        if instructions[j][1] == 'JUMPDEST':
                            parent_func = instructions[j][0]
                            break
                    break
            if parent_func:
                break
        
        if parent_func:
            print(f"  Parent function: 0x{parent_func:x}")
            
            # Trace execution in parent function
            # Check order: does CALL happen before SSTORE in execution?
            parent_calls, _ = find_function_calls(instructions)
            
            # Simple check: in parent function, which comes first?
            parent_start_idx, _, _, _ = find_instruction_at(instructions, parent_func)
            if parent_start_idx:
                # Find where func_start is called
                call_to_helper = None
                sstore_in_parent = None
                
                for i in range(parent_start_idx, min(len(instructions), parent_start_idx + 1000)):
                    addr, opcode, _ = instructions[i]
                    if addr in parent_calls and parent_calls[addr] == func_start:
                        call_to_helper = addr
                    if addr == 0x226f:
                        sstore_in_parent = addr
                    if call_to_helper and sstore_in_parent:
                        break
                
                if call_to_helper and sstore_in_parent:
                    if call_to_helper < sstore_in_parent:
                        print(f"  🚨 VULNERABLE: CALL to helper (0x{call_to_helper:x}) < SSTORE (0x{sstore_in_parent:x})")
                        print(f"     Execution order: CALL → SSTORE")
                        print(f"     This violates checks-effects-interactions pattern")
                        return True
                    else:
                        print(f"  ✅ SAFE: SSTORE (0x{sstore_in_parent:x}) < CALL to helper (0x{call_to_helper:x})")
                        return False

def analyze_call_4075(instructions):
    """Analyze CALL at 0x4075"""
    print("\n" + "=" * 80)
    print("ANALYZING CALL at 0x4075")
    print("=" * 80)
    
    call_idx, call_addr, call_opcode, _ = find_instruction_at(instructions, 0x4075)
    if call_idx is None:
        print("ERROR: CALL at 0x4075 not found")
        return
    
    # Find function start
    func_start = None
    for i in range(call_idx, max(0, call_idx-200), -1):
        if instructions[i][1] == 'JUMPDEST':
            func_start = instructions[i][0]
            break
    
    print(f"\nCALL at 0x4075:")
    print(f"  Function starts at: 0x{func_start:x}")
    
    # Find SSTORE operations in this function
    sstores_before = []
    sstores_after = []
    
    if func_start:
        func_start_idx, _, _, _ = find_instruction_at(instructions, func_start)
        if func_start_idx:
            # Look for SSTORE in function (until next function or end)
            for i in range(func_start_idx, min(len(instructions), func_start_idx + 500)):
                addr, opcode, _ = instructions[i]
                if opcode == 'SSTORE':
                    if addr < call_addr:
                        sstores_before.append(addr)
                    elif addr > call_addr:
                        sstores_after.append(addr)
                # Stop at next function
                if i > func_start_idx and opcode == 'JUMPDEST' and addr != func_start:
                    break
    
    print(f"  SSTORE operations before CALL: {len(sstores_before)}")
    if sstores_before:
        print(f"    {[hex(a) for a in sstores_before[:5]]}")
    print(f"  SSTORE operations after CALL: {len(sstores_after)}")
    if sstores_after:
        print(f"    {[hex(a) for a in sstores_after[:5]]}")
    
    if sstores_before and not sstores_after:
        print(f"  ✅ SAFE: State changes occur before external call")
        return False
    elif sstores_after and not sstores_before:
        print(f"  🚨 VULNERABLE: State changes occur after external call")
        return True
    elif sstores_before and sstores_after:
        print(f"  ⚠️  MIXED: Some state changes before, some after")
        print(f"     Need to verify which are critical")
        return True
    else:
        print(f"  ⚠️  No SSTORE operations found in function")
        return False

def main():
    filename = 'dis-bytecode'
    print("Parsing bytecode...")
    instructions = parse_bytecode(filename)
    print(f"Parsed {len(instructions)} instructions\n")
    
    vulnerable_4232 = analyze_call_4232(instructions)
    vulnerable_4075 = analyze_call_4075(instructions)
    
    print("\n" + "=" * 80)
    print("SUMMARY")
    print("=" * 80)
    print(f"CALL at 0x4232: {'🚨 VULNERABLE' if vulnerable_4232 else '✅ SAFE'}")
    print(f"CALL at 0x4075: {'🚨 VULNERABLE' if vulnerable_4075 else '✅ SAFE'}")

if __name__ == '__main__':
    main()







