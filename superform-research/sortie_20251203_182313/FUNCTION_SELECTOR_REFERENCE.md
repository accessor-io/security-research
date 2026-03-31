# Function Selector Reference

## Quick Reference

### Main Contract: `0xF7DE3c70F2db39a188A81052d2f3C8e3e217822a`

| Selector | Function | Entry | Vulnerability | Priority |
|----------|----------|-------|---------------|----------|
| `0x2c1c0ba4` | `singleDirectMultiVaultWithdraw` | `0x1b84` | Reentrancy (CALL before SSTORE) | CRITICAL |
| `0x407c7b1d` | `singleDirectSingleVaultWithdraw` | `0x138f` | Reentrancy risk | HIGH |
| `0x3452c8ed` | Unknown | Unknown | Loop bound manipulation | HIGH |
| `0xc7b9d530` | Unknown | `0x5d2` | Permission dependency | MEDIUM |
| `0x8a4adf24` | Unknown | Unknown | Owner slot write | MEDIUM |
| `0xd65ba11a` | Unknown | Unknown | Unknown | UNKNOWN |
| `0xecf70858` | Unknown | Unknown | Unknown | UNKNOWN |
| `0xf23a6e61` | Unknown | Unknown | Unknown | UNKNOWN |
| `0xfde813a8` | Unknown | Unknown | Unknown | UNKNOWN |

### Permission Contracts

| Selector | Contract | Function | Purpose |
|----------|----------|----------|---------|
| `0x21f8a721` | `0x17a332dc7b40ae701485023b219e9d6f493a2514` | `getAddress(bytes32)` | Registry lookup |
| `0x48e4a649` | `0xf7de3c70f2db39a188a81052d2f3c8e3e217822a` | Permission check | User authorization |
| `0xb7ba28cd` | Unknown | Unknown | Permission validation |
| `0xb60262ca` | Unknown | Unknown | Permission validation |
| `0xd35911f2` | `0x000000000022d473030f116ddee9f6b43ac78ba3` | `hasProtocolAdminRole(address)` | Role check |

### External Functions Called

| Selector | Called From | Purpose | Risk |
|----------|-------------|---------|------|
| `0xd14b23b4` | `0x3452c8ed` | Unknown external function | HIGH (user-controlled) |

---

## Function Selector Extraction Summary

**Total Selectors Found:**
- Main Contract: 9+ identified
- Permission Contracts: 5 identified
- External Functions: 1 identified

**Extraction Method:**
- Bytecode pattern matching (PUSH4 0x63XXXXXXXX)
- Analysis document review
- Known function signatures

**Status:**
- Known functions: 2 (withdraw functions)
- Unknown functions: 7+ (need identification)
- Permission functions: 5 (identified)

---

## Traversal Path Summary

**Total Paths Identified:** 3 vulnerable paths

1. **Multi-Vault Withdrawal Path** - CRITICAL
2. **Single-Vault Withdrawal Path** - HIGH
3. **Loop Function Path** - HIGH

**See:** `PROTOCOL_TRAVERSAL_PATHS_DETAILED.md` for complete path analysis






