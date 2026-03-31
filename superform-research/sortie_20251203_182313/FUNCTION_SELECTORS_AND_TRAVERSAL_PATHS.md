# Function Selectors and Protocol Traversal Paths

## Overview

This document enumerates all function selectors found in the protocol bytecode and traces all possible traversal paths through the protocol.

---

## Contract Addresses

- **Main Contract (Proxy):** `0xF7DE3c70F2db39a188A81052d2f3C8e3e217822a`
- **Implementation:** `0xbb51273d6c746910c7c06fe718f30c936170fed0`
- **Permission Contract (SuperRegistry):** `0x17a332dc7b40ae701485023b219e9d6f493a2514`
- **External Permission:** `0x000000000022d473030f116ddee9f6b43ac78ba3`
- **Permission Contract 2:** `0xf7de3c70f2db39a188a81052d2f3c8e3e217822a`
- **SuperformFactory:** `0xD85ec15A9F814D6173bF1a89273bFB3964aAdaEC`
- **Hardcoded Address:** `0xa195608c2306a26f727d5199d5a382a4508308da`

---

## Function Selectors by Contract

### Main Contract (Proxy): `0xF7DE3c70F2db39a188A81052d2f3C8e3e217822a`

#### Withdrawal Functions

**1. `0x2c1c0ba4` - `singleDirectMultiVaultWithdraw`**
- **Function Entry:** `0x1b84`
- **Purpose:** Withdraw from multiple vaults in single transaction
- **Parameters:** Complex struct with arrays
- **Access Control:**
  - STATICCALL at `0x1cbf` to `0x17a332dc7b40ae701485023b219e9d6f493a2514` (function `0x21f8a721`)
  - STATICCALL at `0x210d` (function `0xb7ba28cd`)
  - STATICCALL at `0x2065` (function `0xb60262ca`)
- **Internal Calls:**
  - Helper function at `0x41e6` (called from `0x3daf`)
  - Function at `0x4433` (called from `0x2251`, `0x2265`)
- **External Calls:**
  - CALL at `0x4232` to vault address (user-controlled)
- **State Operations:**
  - Reads slot 2 (implicitly via validation)
  - Writes slot 2 at `0x226f` (AFTER external CALL - VULNERABLE)
  - Writes dynamic storage at `0x4439`, `0x445d`
- **Vulnerabilities:**
  - Reentrancy: CALL before SSTORE slot 2
  - No vault whitelist check

**2. `0x407c7b1d` - `singleDirectSingleVaultWithdraw`**
- **Function Entry:** `0x138f`
- **Purpose:** Withdraw from single vault
- **Access Control:**
  - CALLER check at `0x1352` (purpose unclear)
- **State Operations:**
  - Reads slot 2 at `0x1392` (conditional check)
  - Reads slot 2 at `0x1558` (after CALL)
  - Reads slot 6 at `0x155c` (after CALL)
- **External Calls:**
  - CALL at `0x14de` to vault/token address (BEFORE state changes)
- **Vulnerabilities:**
  - Reentrancy risk: CALL before state changes
  - CALLER check purpose unclear

#### Other Functions

**3. `0x3452c8ed` - Unknown Function**
- **Function Entry:** Unknown
- **Purpose:** Unknown (prepares call with selector `0xd14b23b4`)
- **State Operations:**
  - Reads slot 2 at `0xc25` (used as loop bound)
- **External Calls:**
  - CALL at `0xef5` (function `0xd14b23b4`)
- **Internal Calls:**
  - Function at `0x19f3` (jump at `0xe6b`)
- **Vulnerabilities:**
  - Uses slot 2 as loop bound (sees stale value during reentrancy)
  - CALL before state changes

**4. `0xc7b9d530` - Unknown Function**
- **Function Entry:** `0x5d2`
- **Purpose:** Unknown
- **State Operations:**
  - Writes slot 7 at `0x1231`
- **Access Control:**
  - STATICCALL at `0x1203` to `0xf7de3c70f2db39a188a81052d2f3c8e3e217822a` (function `0x48e4a649`)
- **Internal Calls:**
  - Function at `0x11a3`

**5. `0x8a4adf24` - Unknown Function**
- **Function Entry:** Unknown
- **Purpose:** Unknown
- **State Operations:**
  - Reads slot 0 at `0xb4c`
  - Writes slot 0 at `0xb48`
- **Access Control:**
  - CALLER check at `0xb56` (SLOAD slot 0 → CALLER → EQ)

**6. `0xd65ba11a` - Unknown Function**
- **Function Entry:** Unknown
- **Purpose:** Unknown

**7. `0xecf70858` - Unknown Function**
- **Function Entry:** Unknown
- **Purpose:** Unknown

**8. `0xf23a6e61` - Unknown Function**
- **Function Entry:** Unknown
- **Purpose:** Unknown

**9. `0xfde813a8` - Unknown Function**
- **Function Entry:** Unknown
- **Purpose:** Unknown

#### Permission Check Functions (Called Internally)

**10. `0x21f8a721` - `getAddress(bytes32)`**
- **Contract:** `0x17a332dc7b40ae701485023b219e9d6f493a2514`
- **Called From:** Multiple functions via STATICCALL
- **Purpose:** Retrieve contract addresses from registry
- **Access Control:** Read-only (STATICCALL)

**11. `0x48e4a649` - Permission Check**
- **Contract:** `0xf7de3c70f2db39a188a81052d2f3c8e3e217822a`
- **Called From:** Function `0xc7b9d530` at `0x1203`
- **Purpose:** Check user permissions
- **Access Control:** External permission contract

**12. `0xb7ba28cd` - Unknown Permission Check**
- **Contract:** Unknown (called via STATICCALL at `0x210d`)
- **Called From:** Function `0x2c1c0ba4`
- **Purpose:** Additional permission validation

**13. `0xb60262ca` - Unknown Permission Check**
- **Contract:** Unknown (called via STATICCALL at `0x2065`)
- **Called From:** Function `0x2c1c0ba4`
- **Purpose:** Additional permission validation

**14. `0xd14b23b4` - Unknown Function**
- **Contract:** External (called by function `0x3452c8ed`)
- **Called From:** Function `0x3452c8ed` at `0xef5`
- **Purpose:** Unknown external function

---

### Permission Contract: `0x17a332dc7b40ae701485023b219e9d6f493a2514`

**1. `0x21f8a721` - `getAddress(bytes32)`**
- **Purpose:** Retrieve contract address from registry
- **State Operations:**
  - Writes slot 1 (one-time initialization)
- **Access Control:**
  - STATICCALL to `0x000000000022d473030f116ddee9f6b43ac78ba3` (function `0xd35911f2`)
  - One-time initialization pattern
- **Called By:**
  - Main contract functions via STATICCALL at `0x823`, `0x1cbf`

---

### External Permission Contract: `0x000000000022d473030f116ddee9f6b43ac78ba3`

**1. `0xd35911f2` - `hasProtocolAdminRole(address)`**
- **Purpose:** Check if address has protocol admin role
- **Called By:**
  - Permission contract `0x17a332dc7b40ae701485023b219e9d6f493a2514`

---

## Protocol Traversal Paths

### Path 1: Multi-Vault Withdrawal Flow

```
Entry Point: 0x2c1c0ba4 (singleDirectMultiVaultWithdraw)
│
├─> Permission Check 1: STATICCALL 0x1cbf
│   └─> 0x17a332dc7b40ae701485023b219e9d6f493a2514::0x21f8a721
│       └─> getAddress(bytes32)
│           └─> (Read-only, safe)
│
├─> Permission Check 2: STATICCALL 0x210d
│   └─> Function 0xb7ba28cd
│       └─> (Unknown permission check)
│
├─> Permission Check 3: STATICCALL 0x2065
│   └─> Function 0xb60262ca
│       └─> (Unknown permission check)
│
├─> Validation: Array bounds, data integrity
│   └─> Jumps: 0x4aff, 0x4b59, 0x4fb3
│
├─> Internal Call: 0x3daf → Helper Function 0x41e6
│   │
│   ├─> SELFBALANCE check: 0x41ea-0x41eb
│   │
│   ├─> CALL preparation: Function 0x4f98
│   │
│   └─> EXTERNAL CALL: 0x4232 ← REENTRANCY POINT
│       └─> Target: Vault address (user-controlled)
│       └─> Can reenter: YES
│
├─> Return from helper
│
├─> State Update: SSTORE 0x226f (slot 2) ← TOO LATE
│   └─> Value: DUP8 (counter/index)
│
└─> Dynamic Storage Writes: 0x4439, 0x445d
    └─> User-specific data updates
```

**Vulnerability:** External CALL at `0x4232` occurs BEFORE slot 2 update at `0x226f`

**Reentrancy Path:**
```
0x2c1c0ba4 (entry)
  → 0x41e6 (helper)
    → 0x4232 (CALL to vault) ← REENTER HERE
      → 0x2c1c0ba4 (reentrant call)
        → Sees stale slot 2 value
        → Bypasses limits
```

---

### Path 2: Single-Vault Withdrawal Flow

```
Entry Point: 0x407c7b1d (singleDirectSingleVaultWithdraw)
│
├─> CALLER Check: 0x1352
│   └─> CALLER EQ ADDRESS (purpose unclear)
│
├─> Read Slot 2: 0x1392
│   └─> Compare with: 0xa195608c2306a26f727d5199d5a382a4508308da - 1
│   └─> Conditional logic based on slot 2 value
│
├─> EXTERNAL CALL: 0x14de ← REENTRANCY POINT
│   └─> Target: Vault/token address
│   └─> Can reenter: YES
│
├─> Read Slot 2: 0x1558 (after CALL)
│
└─> Read Slot 6: 0x155c (after CALL)
```

**Vulnerability:** External CALL at `0x14de` occurs BEFORE state changes

**Reentrancy Path:**
```
0x407c7b1d (entry)
  → 0x14de (CALL) ← REENTER HERE
    → 0x2c1c0ba4 (reentrant call)
      → Sees stale slot 2 value
      → Bypasses conditional logic
```

---

### Path 3: Function 0x3452c8ed Flow

```
Entry Point: 0x3452c8ed
│
├─> Read Slot 2: 0xc25
│   └─> Used as loop bound: DUP6 < slot2
│
├─> Validation: Loops, array bounds (0xd49 loop)
│
├─> Internal Call: 0x19f3 (jump at 0xe6b)
│
├─> Hash computation and memory operations
│
├─> EXTCODESIZE check: 0xee7
│   └─> Reverts if target has no code
│
└─> EXTERNAL CALL: 0xef5 ← REENTRANCY POINT
    └─> Function: 0xd14b23b4
    └─> Target: From calldata (DUP3 at 0xec5)
    └─> Can reenter: YES
```

**Vulnerability:** Uses slot 2 as loop bound, sees stale value during reentrancy

**Reentrancy Path:**
```
0x3452c8ed (entry)
  → 0xc25 (read slot 2 for loop bound)
  → 0xef5 (CALL) ← REENTER HERE
    → 0x2c1c0ba4 (reentrant call)
      → Updates slot 2
      → Returns
  → Loop uses stale slot 2 value
```

---

### Path 4: Function 0xc7b9d530 Flow

```
Entry Point: 0xc7b9d530 (at 0x5d2)
│
├─> Internal Call: 0x11a3
│
├─> Permission Check: STATICCALL 0x1203
│   └─> 0xf7de3c70f2db39a188a81052d2f3c8e3e217822a::0x48e4a649
│       └─> Permission check
│
└─> State Write: SSTORE 0x1231 (slot 7)
```

**Access Control:** Protected by external permission check

---

### Path 5: Function 0x8a4adf24 Flow

```
Entry Point: 0x8a4adf24
│
├─> Read Slot 0: 0xb4c (owner)
│
├─> CALLER Check: 0xb56
│   └─> SLOAD slot 0 → CALLER → EQ
│
└─> State Write: SSTORE 0xb48 (slot 0 - owner)
```

**Access Control:** Protected by CALLER check

---

## Cross-Contract Call Patterns

### Pattern 1: Main Contract → Permission Contract

```
Main Contract Function
  → STATICCALL to 0x17a332dc7b40ae701485023b219e9d6f493a2514
    → Function 0x21f8a721 (getAddress)
      → STATICCALL to 0x000000000022d473030f116ddee9f6b43ac78ba3
        → Function 0xd35911f2 (hasProtocolAdminRole)
          → Returns permission status
```

**Functions Using This Pattern:**
- `0x2c1c0ba4` (at `0x1cbf`, `0x823`)
- Multiple other functions

**Security:** STATICCALL is read-only, cannot modify state

---

### Pattern 2: Main Contract → Permission Contract 2

```
Main Contract Function
  → STATICCALL to 0xf7de3c70f2db39a188a81052d2f3c8e3e217822a
    → Function 0x48e4a649 (permission check)
      → Returns permission status
```

**Functions Using This Pattern:**
- `0xc7b9d530` (at `0x1203`)

**Security:** STATICCALL is read-only, cannot modify state

---

### Pattern 3: Main Contract → User-Controlled Vault

```
Main Contract Function
  → CALL to vault address (from function parameters)
    → Vault contract code executes
      → Can reenter main contract ← VULNERABILITY
```

**Functions Using This Pattern:**
- `0x2c1c0ba4` (at `0x4232`)
- `0x407c7b1d` (at `0x14de`)
- `0x3452c8ed` (at `0xef5`)

**Security:** HIGH RISK - User-controlled address, can reenter

---

### Pattern 4: Main Contract → Implementation Contract

```
Main Contract (Proxy)
  → DELEGATECALL to 0xbb51273d6c746910c7c06fe718f30c936170fed0
    → Implementation code executes in proxy's storage context
      → Can modify proxy storage
```

**Security:** CRITICAL - Implementation can modify proxy storage

---

## State-Dependent Traversal Paths

### Path Dependent on Slot 2 Value

**Conditional Branch at 0x1392:**
```
Function 0x407c7b1d
  → Read Slot 2: 0x1392
  │
  ├─> If slot 2 == (0xa195608c2306a26f727d5199d5a382a4508308da - 1):
  │   └─> Jump to 0x143d
  │       └─> Different execution path
  │
  └─> If slot 2 != (0xa195608c2306a26f727d5199d5a382a4508308da - 1):
      └─> Call function at 0x2392
          └─> Different execution path
```

**Vulnerability:** Reentrancy can exploit conditional logic by seeing stale slot 2 value

---

### Path Dependent on Slot 2 Loop Bound

**Loop at 0xc25:**
```
Function 0x3452c8ed
  → Read Slot 2: 0xc25
  │
  └─> Loop: DUP6 < slot2
      └─> Process operations
      └─> Loop bound determined by slot 2 value
```

**Vulnerability:** Reentrancy can change slot 2, affecting loop iterations

---

## Reentrancy Attack Paths

### Attack Path 1: Multi-Vault Withdrawal Reentrancy

```
1. Origin calls 0x2c1c0ba4 (singleDirectMultiVaultWithdraw)
   │
   ├─> Permission checks pass
   ├─> Validation passes
   │
   ├─> Helper function 0x41e6 called
   │   └─> EXTERNAL CALL 0x4232 to malicious vault ← REENTRANCY POINT
   │       │
   │       └─> Malicious vault receives call
   │           └─> Reenters 0x2c1c0ba4
   │               │
   │               ├─> Permission checks pass (same caller)
   │               ├─> Validation passes
   │               ├─> Reads slot 2 ← SEES STALE VALUE
   │               ├─> Helper function called again
   │               │   └─> EXTERNAL CALL to different vault
   │               │       └─> Funds transferred
   │               │
   │               └─> Returns
   │
   └─> Original call continues
       └─> Updates slot 2 at 0x226f ← TOO LATE
       └─> Funds transferred again
```

**Result:** Multiple withdrawals with same slot 2 value, bypassing limits

---

### Attack Path 2: Single-Vault Withdrawal Reentrancy

```
1. Origin calls 0x407c7b1d (singleDirectSingleVaultWithdraw)
   │
   ├─> CALLER check passes
   ├─> Reads slot 2 at 0x1392 ← SEES STALE VALUE
   ├─> Conditional logic based on stale value
   │
   └─> EXTERNAL CALL 0x14de ← REENTRANCY POINT
       │
       └─> Malicious vault receives call
           └─> Reenters 0x2c1c0ba4
               │
               ├─> Updates slot 2
               │
               └─> Returns
```

**Result:** Conditional logic bypassed, different execution path taken

---

### Attack Path 3: Loop Bound Exploitation

```
1. Origin calls 0x3452c8ed
   │
   ├─> Reads slot 2 at 0xc25 (loop bound)
   │
   └─> EXTERNAL CALL 0xef5 ← REENTRANCY POINT
       │
       └─> Malicious contract receives call
           └─> Reenters 0x2c1c0ba4
               │
               ├─> Updates slot 2
               │
               └─> Returns
   │
   └─> Loop uses stale slot 2 value
       └─> Incorrect number of iterations
       └─> Processes wrong amount of operations
```

**Result:** Loop processes incorrect number of iterations

---

## Complete Function Selector Inventory

### Main Contract Selectors

| Selector | Function Name | Entry Point | Purpose |
|----------|--------------|-------------|---------|
| `0x2c1c0ba4` | `singleDirectMultiVaultWithdraw` | `0x1b84` | Multi-vault withdrawal |
| `0x407c7b1d` | `singleDirectSingleVaultWithdraw` | `0x138f` | Single-vault withdrawal |
| `0x3452c8ed` | Unknown | Unknown | Calls `0xd14b23b4` |
| `0xc7b9d530` | Unknown | `0x5d2` | Writes slot 7 |
| `0x8a4adf24` | Unknown | Unknown | Writes slot 0 |
| `0xd65ba11a` | Unknown | Unknown | Unknown |
| `0xecf70858` | Unknown | Unknown | Unknown |
| `0xf23a6e61` | Unknown | Unknown | Unknown |
| `0xfde813a8` | Unknown | Unknown | Unknown |

### Permission Contract Selectors

| Selector | Function Name | Purpose |
|----------|--------------|---------|
| `0x21f8a721` | `getAddress(bytes32)` | Retrieve contract address |

### External Function Selectors (Called)

| Selector | Contract | Called From | Purpose |
|----------|----------|------------|---------|
| `0x21f8a721` | `0x17a332dc7b40ae701485023b219e9d6f493a2514` | Multiple | Get address |
| `0x48e4a649` | `0xf7de3c70f2db39a188a81052d2f3c8e3e217822a` | `0xc7b9d530` | Permission check |
| `0xb7ba28cd` | Unknown | `0x2c1c0ba4` | Permission check |
| `0xb60262ca` | Unknown | `0x2c1c0ba4` | Permission check |
| `0xd14b23b4` | External | `0x3452c8ed` | Unknown function |
| `0xd35911f2` | `0x000000000022d473030f116ddee9f6b43ac78ba3` | `0x21f8a721` | Role check |

---

## Critical Traversal Paths

### Path 1: Withdrawal with Reentrancy

```
User → 0x2c1c0ba4
  → Permission checks
  → Helper 0x41e6
    → CALL 0x4232 (vault) ← REENTER
      → 0x2c1c0ba4 (reentrant)
        → Sees stale slot 2
        → Bypasses limits
        → Withdraws funds
      → Returns
  → Updates slot 2 ← TOO LATE
  → Withdraws funds again
```

**Vulnerability:** CRITICAL - Multiple withdrawals possible

---

### Path 2: Conditional Logic Bypass

```
User → 0x407c7b1d
  → Reads slot 2 (conditional)
  → CALL 0x14de ← REENTER
    → 0x2c1c0ba4 (reentrant)
      → Updates slot 2
      → Returns
  → Conditional logic uses stale value
  → Takes wrong execution path
```

**Vulnerability:** HIGH - Logic bypass possible

---

### Path 3: Loop Bound Manipulation

```
User → 0x3452c8ed
  → Reads slot 2 (loop bound)
  → CALL 0xef5 ← REENTER
    → 0x2c1c0ba4 (reentrant)
      → Updates slot 2
      → Returns
  → Loop uses stale slot 2 value
  → Processes wrong number of iterations
```

**Vulnerability:** HIGH - Loop manipulation possible

---

## State Access Patterns in Traversal

### Slot 2 Access Chain

```
Function 0x2c1c0ba4:
  Read: Implicit (via validation)
  Write: 0x226f (AFTER external call)

Function 0x407c7b1d:
  Read: 0x1392 (conditional), 0x1558 (after call)

Function 0x3452c8ed:
  Read: 0xc25 (loop bound)
```

**Vulnerability:** Functions reading slot 2 see stale value during reentrancy

---

## Recommendations

### CRITICAL:

1. **Fix Reentrancy in All Paths:**
   - Move all state updates before external CALLs
   - Add reentrancy guards to all withdrawal functions

2. **Implement Vault Whitelist:**
   - Check vault address against whitelist before CALL
   - Prevent user-controlled vault addresses

3. **Fix State Dependencies:**
   - Update slot 2 before external calls
   - Ensure all functions see consistent state

### HIGH PRIORITY:

1. **Map All Function Selectors:**
   - Identify purpose of unknown functions
   - Document all function signatures
   - Verify access control for each

2. **Trace All Call Paths:**
   - Document all internal call chains
   - Identify all reentrancy points
   - Test all traversal paths

3. **Verify Permission Contracts:**
   - Audit all permission check functions
   - Verify they cannot be bypassed
   - Check for upgradeability risks

---

## Conclusion

**Total Function Selectors Identified:** 9+ in main contract

**Critical Traversal Paths:** 3 identified with reentrancy vulnerabilities

**State Dependencies:** Slot 2 creates vulnerable dependency chain

**Risk Level:** HIGH to CRITICAL

**Immediate Actions:**
1. Fix reentrancy in all identified paths
2. Implement vault whitelist
3. Update state before external calls
4. Add reentrancy guards






