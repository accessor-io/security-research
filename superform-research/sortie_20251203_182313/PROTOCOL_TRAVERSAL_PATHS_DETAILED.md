# Protocol Traversal Paths - Detailed Analysis

## Executive Summary

This document provides a complete enumeration of function selectors and traces all possible traversal paths through the Superform protocol, identifying reentrancy points, state dependencies, and vulnerable execution flows.

---

## Function Selector Inventory

### Main Contract: `0xF7DE3c70F2db39a188A81052d2f3C8e3e217822a`

#### Public Functions (Entry Points)

| Selector | Name | Entry | Access Control | State Reads | State Writes | External Calls |
|----------|------|-------|----------------|-------------|--------------|----------------|
| `0x2c1c0ba4` | `singleDirectMultiVaultWithdraw` | `0x1b84` | STATICCALL permissions | Slot 2 (implicit) | Slot 2 (`0x226f`), Dynamic | `0x4232` (vault) |
| `0x407c7b1d` | `singleDirectSingleVaultWithdraw` | `0x138f` | CALLER check | Slot 2 (`0x1392`, `0x1558`), Slot 6 | None visible | `0x14de` (vault/token) |
| `0x3452c8ed` | Unknown | Unknown | EXTCODESIZE | Slot 2 (`0xc25`) | None visible | `0xef5` (`0xd14b23b4`) |
| `0xc7b9d530` | Unknown | `0x5d2` | STATICCALL permission | None visible | Slot 7 (`0x1231`) | None |
| `0x8a4adf24` | Unknown | Unknown | CALLER check | Slot 0 (`0xb4c`) | Slot 0 (`0xb48`) | None |
| `0xd65ba11a` | Unknown | Unknown | Unknown | Unknown | Unknown | Unknown |
| `0xecf70858` | Unknown | Unknown | Unknown | Unknown | Unknown | Unknown |
| `0xf23a6e61` | Unknown | Unknown | Unknown | Unknown | Unknown | Unknown |
| `0xfde813a8` | Unknown | Unknown | Unknown | Unknown | Unknown | Unknown |

#### Internal Functions (Called by Public Functions)

| Address | Called From | Purpose | State Operations |
|---------|-------------|---------|-------------------|
| `0x41e6` | `0x2c1c0ba4` (`0x3daf`) | Helper for vault calls | None (makes external CALL) |
| `0x4433` | `0x2c1c0ba4` (`0x2251`, `0x2265`) | Validation function | Dynamic storage (`0x4439`, `0x445d`) |
| `0x11a3` | `0xc7b9d530` | Unknown | Unknown |
| `0x2392` | `0x407c7b1d` (conditional) | Conditional function | Unknown |
| `0x4f98` | `0x41e6` | Calldata encoding | None |

#### Permission Check Functions

| Selector | Contract | Called From | Purpose |
|----------|----------|------------|---------|
| `0x21f8a721` | `0x17a332dc7b40ae701485023b219e9d6f493a2514` | Multiple | Get contract address |
| `0x48e4a649` | `0xf7de3c70f2db39a188a81052d2f3c8e3e217822a` | `0xc7b9d530` | Permission check |
| `0xb7ba28cd` | Unknown | `0x2c1c0ba4` | Permission validation |
| `0xb60262ca` | Unknown | `0x2c1c0ba4` | Permission validation |

---

## Complete Traversal Paths

### Path 1: Multi-Vault Withdrawal (Vulnerable)

```
┌─────────────────────────────────────────────────────────────┐
│ Entry: 0x2c1c0ba4 (singleDirectMultiVaultWithdraw)           │
└─────────────────────────────────────────────────────────────┘
                            │
                            ▼
        ┌───────────────────────────────────────┐
        │ Permission Check 1: STATICCALL 0x1cbf │
        │ → 0x17a332dc7b40ae701485023b219e9d6f  │
        │   493a2514::0x21f8a721                │
        │   (getAddress)                        │
        └───────────────────────────────────────┘
                            │
                            ▼
        ┌───────────────────────────────────────┐
        │ Permission Check 2: STATICCALL 0x210d  │
        │ → Function 0xb7ba28cd                 │
        └───────────────────────────────────────┘
                            │
                            ▼
        ┌───────────────────────────────────────┐
        │ Permission Check 3: STATICCALL 0x2065  │
        │ → Function 0xb60262ca                 │
        └───────────────────────────────────────┘
                            │
                            ▼
        ┌───────────────────────────────────────┐
        │ Validation: Array bounds, data         │
        │ Jumps: 0x4aff, 0x4b59, 0x4fb3         │
        └───────────────────────────────────────┘
                            │
                            ▼
        ┌───────────────────────────────────────┐
        │ Internal Call: 0x3daf → 0x41e6        │
        │ (Helper function)                      │
        └───────────────────────────────────────┘
                            │
                            ▼
        ┌───────────────────────────────────────┐
        │ SELFBALANCE check: 0x41ea-0x41eb       │
        │ (Requires balance >= 0x60)             │
        └───────────────────────────────────────┘
                            │
                            ▼
        ┌───────────────────────────────────────┐
        │ CALL preparation: Function 0x4f98    │
        │ (Calldata encoding)                   │
        └───────────────────────────────────────┘
                            │
                            ▼
        ┌───────────────────────────────────────┐
        │ ⚠️ EXTERNAL CALL: 0x4232              │
        │ → Vault address (USER-CONTROLLED)     │
        │ ← REENTRANCY POINT                    │
        └───────────────────────────────────────┘
                            │
        ┌───────────────────┴───────────────────┐
        │                                         │
        ▼                                         ▼
┌───────────────────┐              ┌──────────────────────────┐
│ Normal Return     │              │ REENTRANCY ATTACK        │
│ (vault returns)   │              │ (vault reenters)         │
└───────────────────┘              └──────────────────────────┘
        │                                         │
        │                                         ▼
        │                          ┌──────────────────────────┐
        │                          │ Reentrant Call:          │
        │                          │ 0x2c1c0ba4               │
        │                          │ → Sees STALE slot 2      │
        │                          │ → Bypasses limits        │
        │                          │ → Withdraws funds       │
        │                          └──────────────────────────┘
        │                                         │
        │                                         ▼
        └─────────────────────────────────────────┘
                            │
                            ▼
        ┌───────────────────────────────────────┐
        │ Return data validation: 0x4237-0x4265 │
        │ → Jump to 0x43ae                       │
        └───────────────────────────────────────┘
                            │
                            ▼
        ┌───────────────────────────────────────┐
        │ Conditional validation: 0x43ae         │
        │ → EXTCODESIZE check: 0x43c3           │
        │ → Return or revert                     │
        └───────────────────────────────────────┘
                            │
                            ▼
        ┌───────────────────────────────────────┐
        │ ⚠️ STATE UPDATE: SSTORE 0x226f         │
        │ → Slot 2 (TOO LATE - after CALL)      │
        │ → Value: DUP8 (counter/index)         │
        └───────────────────────────────────────┘
                            │
                            ▼
        ┌───────────────────────────────────────┐
        │ Dynamic storage writes:                │
        │ → 0x4439, 0x445d (user data)          │
        └───────────────────────────────────────┘
                            │
                            ▼
                        [RETURN]
```

**Vulnerability:** State update occurs AFTER external call, enabling reentrancy

---

### Path 2: Single-Vault Withdrawal (Vulnerable)

```
┌─────────────────────────────────────────────────────────────┐
│ Entry: 0x407c7b1d (singleDirectSingleVaultWithdraw)        │
└─────────────────────────────────────────────────────────────┘
                            │
                            ▼
        ┌───────────────────────────────────────┐
        │ CALLER Check: 0x1352                  │
        │ → CALLER EQ ADDRESS                    │
        │ (Purpose unclear)                      │
        └───────────────────────────────────────┘
                            │
                            ▼
        ┌───────────────────────────────────────┐
        │ ⚠️ Read Slot 2: 0x1392                │
        │ → Compare with:                        │
        │   0xa195608c2306a26f727d5199d5a382a   │
        │   4508308da - 1                        │
        │ → Conditional logic                    │
        └───────────────────────────────────────┘
                            │
        ┌───────────────────┴───────────────────┐
        │                                         │
        ▼                                         ▼
┌───────────────────┐              ┌──────────────────────────┐
│ If equal:         │              │ If not equal:             │
│ Jump to 0x143d    │              │ Call function 0x2392      │
└───────────────────┘              └──────────────────────────┘
        │                                         │
        └───────────────────┬─────────────────────┘
                            │
                            ▼
        ┌───────────────────────────────────────┐
        │ ⚠️ EXTERNAL CALL: 0x14de              │
        │ → Vault/token address                 │
        │ ← REENTRANCY POINT                    │
        └───────────────────────────────────────┘
                            │
        ┌───────────────────┴───────────────────┐
        │                                         │
        ▼                                         ▼
┌───────────────────┐              ┌──────────────────────────┐
│ Normal Return     │              │ REENTRANCY ATTACK        │
│ (vault returns)   │              │ (vault reenters)         │
└───────────────────┘              └──────────────────────────┘
        │                                         │
        │                                         ▼
        │                          ┌──────────────────────────┐
        │                          │ Reentrant Call:          │
        │                          │ 0x2c1c0ba4               │
        │                          │ → Updates slot 2         │
        │                          │ → Returns                │
        │                          └──────────────────────────┘
        │                                         │
        └─────────────────────────────────────────┘
                            │
                            ▼
        ┌───────────────────────────────────────┐
        │ Read Slot 2: 0x1558 (after CALL)      │
        │ → State verification                   │
        └───────────────────────────────────────┘
                            │
                            ▼
        ┌───────────────────────────────────────┐
        │ Read Slot 6: 0x155c (after CALL)      │
        │ → Additional state check              │
        └───────────────────────────────────────┘
                            │
                            ▼
                        [RETURN]
```

**Vulnerability:** External call before state changes, conditional logic uses stale slot 2

---

### Path 3: Function 0x3452c8ed (Vulnerable)

```
┌─────────────────────────────────────────────────────────────┐
│ Entry: 0x3452c8ed (Unknown function)                       │
└─────────────────────────────────────────────────────────────┘
                            │
                            ▼
        ┌───────────────────────────────────────┐
        │ ⚠️ Read Slot 2: 0xc25                 │
        │ → Used as loop bound: DUP6 < slot2    │
        └───────────────────────────────────────┘
                            │
                            ▼
        ┌───────────────────────────────────────┐
        │ Validation loops: 0xd49               │
        │ → Array bounds checking               │
        └───────────────────────────────────────┘
                            │
                            ▼
        ┌───────────────────────────────────────┐
        │ Internal Call: 0x19f3 (jump 0xe6b)    │
        │ → Hash computation                    │
        └───────────────────────────────────────┘
                            │
                            ▼
        ┌───────────────────────────────────────┐
        │ EXTCODESIZE check: 0xee7              │
        │ → Reverts if target has no code       │
        └───────────────────────────────────────┘
                            │
                            ▼
        ┌───────────────────────────────────────┐
        │ ⚠️ EXTERNAL CALL: 0xef5               │
        │ → Function: 0xd14b23b4                │
        │ → Target: From calldata (DUP3)        │
        │ ← REENTRANCY POINT                    │
        └───────────────────────────────────────┘
                            │
        ┌───────────────────┴───────────────────┐
        │                                         │
        ▼                                         ▼
┌───────────────────┐              ┌──────────────────────────┐
│ Normal Return     │              │ REENTRANCY ATTACK        │
│ (external returns)│              │ (external reenters)      │
└───────────────────┘              └──────────────────────────┘
        │                                         │
        │                                         ▼
        │                          ┌──────────────────────────┐
        │                          │ Reentrant Call:          │
        │                          │ 0x2c1c0ba4               │
        │                          │ → Updates slot 2         │
        │                          │ → Returns                │
        │                          └──────────────────────────┘
        │                                         │
        └─────────────────────────────────────────┘
                            │
                            ▼
        ┌───────────────────────────────────────┐
        │ Return data validation                │
        │ → Revert on failure                   │
        └───────────────────────────────────────┘
                            │
                            ▼
        ┌───────────────────────────────────────┐
        │ ⚠️ Loop uses STALE slot 2 value       │
        │ → Incorrect number of iterations      │
        │ → Processes wrong amount              │
        └───────────────────────────────────────┘
                            │
                            ▼
                        [RETURN]
```

**Vulnerability:** Loop bound determined by slot 2, sees stale value during reentrancy

---

## State Dependency Graph

```
                    ┌─────────────┐
                    │   Slot 2    │
                    │ (Counter/   │
                    │   State)    │
                    └─────────────┘
                           │
        ┌──────────────────┼──────────────────┐
        │                  │                  │
        ▼                  ▼                  ▼
┌──────────────┐  ┌──────────────┐  ┌──────────────┐
│ 0x2c1c0ba4   │  │ 0x407c7b1d   │  │ 0x3452c8ed   │
│ (Writes)     │  │ (Reads)      │  │ (Reads)      │
│              │  │              │  │              │
│ 0x226f       │  │ 0x1392       │  │ 0xc25        │
│ (AFTER CALL)│  │ (Conditional)│  │ (Loop bound) │
│              │  │              │  │              │
│              │  │ 0x1558       │  │              │
│              │  │ (After CALL)│  │              │
└──────────────┘  └──────────────┘  └──────────────┘
        │                  │                  │
        │                  │                  │
        └──────────────────┴──────────────────┘
                           │
                    ┌──────▼──────┐
                    │ REENTRANCY  │
                    │ VULNERABILITY│
                    └─────────────┘
```

**Critical Issue:** All three functions depend on slot 2, creating vulnerable dependency chain

---

## Reentrancy Attack Scenarios

### Scenario 1: Multi-Vault Withdrawal Reentrancy

**Attack Flow:**
```
1. Origin calls 0x2c1c0ba4 with malicious vault address
   │
   ├─> Permission checks: PASS
   ├─> Validation: PASS
   │
   ├─> Helper 0x41e6 called
   │   └─> CALL 0x4232 to malicious vault
   │       │
   │       └─> Malicious vault receives call
   │           │
   │           └─> Reenters 0x2c1c0ba4
   │               │
   │               ├─> Permission checks: PASS (same caller)
   │               ├─> Validation: PASS
   │               ├─> Reads slot 2: SEES STALE VALUE (not updated yet)
   │               │
   │               ├─> Helper 0x41e6 called again
   │               │   └─> CALL to different vault
   │               │       └─> Funds transferred
   │               │
   │               └─> Returns
   │
   └─> Original call continues
       ├─> Updates slot 2 at 0x226f ← TOO LATE
       └─> Funds transferred again
```

**Result:** Multiple withdrawals with same slot 2 value

---

### Scenario 2: Conditional Logic Bypass

**Attack Flow:**
```
1. Origin calls 0x407c7b1d
   │
   ├─> CALLER check: PASS
   │
   ├─> Reads slot 2 at 0x1392
   │   └─> Value: X (determines execution path)
   │
   ├─> Conditional: If X == (hardcoded - 1)
   │   └─> Takes path A
   │   Else
   │   └─> Takes path B
   │
   └─> CALL 0x14de to malicious contract
       │
       └─> Malicious contract reenters 0x2c1c0ba4
           │
           ├─> Updates slot 2 to Y
           │
           └─> Returns
   │
   └─> Conditional logic still sees X (stale)
       └─> Takes wrong execution path
```

**Result:** Conditional logic bypassed, wrong execution path taken

---

### Scenario 3: Loop Bound Manipulation

**Attack Flow:**
```
1. Origin calls 0x3452c8ed
   │
   ├─> Reads slot 2 at 0xc25
   │   └─> Value: 10 (loop bound)
   │
   ├─> Loop: for i in 0..10
   │   │
   │   └─> CALL 0xef5 ← REENTER HERE
   │       │
   │       └─> Malicious contract reenters 0x2c1c0ba4
   │           │
   │           ├─> Updates slot 2 to 5
   │           │
   │           └─> Returns
   │
   └─> Loop continues with stale bound (10)
       └─> Processes 10 iterations instead of 5
       └─> Incorrect processing
```

**Result:** Loop processes incorrect number of iterations

---

## Cross-Contract Call Matrix

| From Function | To Contract | Function | Call Type | Purpose | Reentrancy Risk |
|--------------|-------------|----------|-----------|---------|-----------------|
| `0x2c1c0ba4` | `0x17a332dc7b40ae701485023b219e9d6f493a2514` | `0x21f8a721` | STATICCALL | Get address | None (read-only) |
| `0x2c1c0ba4` | Unknown | `0xb7ba28cd` | STATICCALL | Permission | None (read-only) |
| `0x2c1c0ba4` | Unknown | `0xb60262ca` | STATICCALL | Permission | None (read-only) |
| `0x2c1c0ba4` | User-controlled | Vault | CALL | Withdrawal | HIGH (reentrancy) |
| `0x407c7b1d` | User-controlled | Vault/token | CALL | Withdrawal | HIGH (reentrancy) |
| `0x3452c8ed` | User-controlled | `0xd14b23b4` | CALL | Unknown | HIGH (reentrancy) |
| `0xc7b9d530` | `0xf7de3c70f2db39a188a81052d2f3c8e3e217822a` | `0x48e4a649` | STATICCALL | Permission | None (read-only) |
| `0x21f8a721` | `0x000000000022d473030f116ddee9f6b43ac78ba3` | `0xd35911f2` | STATICCALL | Role check | None (read-only) |

---

## State Access Timeline

### Normal Execution (No Reentrancy)

```
Time  T1  T2  T3  T4  T5  T6  T7  T8
      │   │   │   │   │   │   │   │
      ▼   ▼   ▼   ▼   ▼   ▼   ▼   ▼
0x2c1c0ba4:
  [Read] [Perm] [Perm] [Perm] [Val] [Call] [Update] [Write]
  slot2  check  check  check  idate  vault  slot2   dynamic
```

### Reentrancy Attack Execution

```
Time  T1  T2  T3  T4  T5  T6  T7  T8  T9  T10 T11 T12
      │   │   │   │   │   │   │   │   │   │   │   │
      ▼   ▼   ▼   ▼   ▼   ▼   ▼   ▼   ▼   ▼   ▼   ▼
0x2c1c0ba4 (original):
  [Read] [Perm] [Perm] [Perm] [Val] [Call]────────┐
  slot2  check  check  check  idate  vault         │
                                                    │
0x2c1c0ba4 (reentrant):                            │
                              [Read] [Perm] [Call] │
                              slot2  check  vault │
                              (STALE)              │
                                                    │
0x2c1c0ba4 (original):                             │
                              [Update] [Write]     │
                              slot2    dynamic     │
                              (TOO LATE)           │
```

**Critical:** Reentrant call sees stale slot 2, original call updates too late

---

## Function Call Graph

```
┌─────────────────────────────────────────────────────────┐
│                    Entry Points                          │
└─────────────────────────────────────────────────────────┘
         │              │              │              │
         ▼              ▼              ▼              ▼
   0x2c1c0ba4     0x407c7b1d     0x3452c8ed     0xc7b9d530
         │              │              │              │
         │              │              │              │
    ┌────┴────┐    ┌────┴────┐    ┌────┴────┐    ┌────┴────┐
    │         │    │         │    │         │    │         │
    ▼         ▼    ▼         ▼    ▼         ▼    ▼         ▼
0x41e6   0x4433  0x1392   0x14de  0xc25    0xef5  0x1203  0x11a3
(helper) (valid) (cond)   (call) (loop)   (call) (perm)  (call)
    │         │    │         │     │        │     │        │
    │         │    │         │     │        │     │        │
    ▼         ▼    │         ▼     │        ▼     │        │
0x4232   0x4439    │      [REENTRY] │    [REENTRY] │        │
(CALL)   (write)   │         │     │        │     │        │
    │         │    │         │     │        │     │        │
    │         │    │         └─────┴────────┘     │        │
    │         │    │            │                  │        │
    │         │    └────────────┴────────────────┘        │
    │         │              │                              │
    │         │              ▼                              │
    │         │        [Reentrancy                         │
    │         │         Vulnerability]                     │
    │         │                                              │
    └─────────┴────────────────────────────────────────────┘
                        │
                        ▼
                  [State Updates]
```

---

## Vulnerable Path Combinations

### Combination 1: Multi-Vault → Single-Vault Reentrancy

```
0x2c1c0ba4 (original)
  → CALL 0x4232 (malicious vault)
    → Vault reenters 0x407c7b1d
      → Reads stale slot 2
      → Bypasses conditional logic
      → Withdraws funds
    → Returns
  → Updates slot 2 (too late)
  → Withdraws funds again
```

### Combination 2: Single-Vault → Multi-Vault Reentrancy

```
0x407c7b1d (original)
  → CALL 0x14de (malicious contract)
    → Contract reenters 0x2c1c0ba4
      → Sees stale slot 2
      → Bypasses limits
      → Withdraws funds
    → Returns
  → Reads stale slot 2 again
  → Continues with wrong state
```

### Combination 3: Loop Function → Multi-Vault Reentrancy

```
0x3452c8ed (original)
  → Reads slot 2 (loop bound = 10)
  → CALL 0xef5 (malicious contract)
    → Contract reenters 0x2c1c0ba4
      → Updates slot 2 to 5
      → Returns
  → Loop uses stale bound (10)
  → Processes 10 iterations incorrectly
```

---

## Access Control Traversal

### Path with Permission Checks

```
User Call
  │
  ├─> Function Entry
  │
  ├─> Permission Check 1 (STATICCALL)
  │   └─> Revert if fails
  │
  ├─> Permission Check 2 (STATICCALL)
  │   └─> Revert if fails
  │
  ├─> Permission Check 3 (STATICCALL)
  │   └─> Revert if fails
  │
  ├─> Validation
  │   └─> Revert if fails
  │
  └─> Protected Operation
```

**Functions Using This Pattern:**
- `0x2c1c0ba4` - Three permission checks
- `0xc7b9d530` - One permission check

### Path with CALLER Check

```
User Call
  │
  ├─> Function Entry
  │
  ├─> CALLER Check
  │   └─> SLOAD slot 0/1 → CALLER → EQ
  │   └─> Revert if fails
  │
  └─> Protected Operation
```

**Functions Using This Pattern:**
- `0x8a4adf24` - CALLER check with slot 0
- `0x407c7b1d` - CALLER check (purpose unclear)

---

## State Modification Traversal

### Path with State Update Before Call (Safe)

```
Function Entry
  │
  ├─> Validation
  │
  ├─> State Update (SSTORE)
  │   └─> Update before external interaction
  │
  └─> External Call
      └─> Safe (state already updated)
```

**Status:** No functions found with this safe pattern

### Path with State Update After Call (Vulnerable)

```
Function Entry
  │
  ├─> Validation
  │
  ├─> External Call ← REENTRANCY POINT
  │   └─> Can reenter before state update
  │
  └─> State Update (SSTORE)
      └─> Too late - reentrancy already possible
```

**Functions with This Pattern:**
- `0x2c1c0ba4` - Updates slot 2 after CALL
- `0x407c7b1d` - No state update, but CALL before any updates
- `0x3452c8ed` - CALL before state updates

---

## Recommendations by Traversal Path

### Path 1: `0x2c1c0ba4` (Multi-Vault Withdrawal)

**CRITICAL FIXES:**
1. Move SSTORE at `0x226f` to occur BEFORE CALL at `0x4232`
2. Add reentrancy guard
3. Implement vault whitelist

**Expected Flow After Fix:**
```
Entry → Permission checks → Validation → State update → External call → Return
```

### Path 2: `0x407c7b1d` (Single-Vault Withdrawal)

**CRITICAL FIXES:**
1. Update state before CALL at `0x14de`
2. Add reentrancy guard
3. Clarify CALLER check purpose

**Expected Flow After Fix:**
```
Entry → CALLER check → State update → External call → Return
```

### Path 3: `0x3452c8ed` (Loop Function)

**CRITICAL FIXES:**
1. Update slot 2 before CALL at `0xef5`
2. Add reentrancy guard
3. Verify loop bound cannot be manipulated

**Expected Flow After Fix:**
```
Entry → Read slot 2 → State update → External call → Loop → Return
```

---

## Conclusion

**Total Function Selectors:** 9+ identified in main contract

**Vulnerable Traversal Paths:** 3 identified with reentrancy

**State Dependencies:** Slot 2 creates critical dependency chain

**Reentrancy Points:** 3 external CALLs identified

**Risk Level:** HIGH to CRITICAL

**Immediate Actions:**
1. Fix all state update orders
2. Add reentrancy guards
3. Implement vault whitelist
4. Test all traversal paths






