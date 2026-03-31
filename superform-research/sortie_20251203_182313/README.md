# Superform Protocol Security Analysis Sortie

## Overview

This directory contains the analysis and findings from a security investigation of the Superform protocol contract system, focusing on bytecode analysis, reentrancy vulnerabilities, and access control patterns.

## Directory Structure

- `analysis/` - Analysis documents and findings
- `bytecode/` - Contract bytecode files
- `scripts/` - Analysis and verification scripts

## Key Findings

### Critical Vulnerabilities

1. **Reentrancy Vulnerability in `singleDirectMultiVaultWithdraw`**
   - Slot 2 updated AFTER external CALL
   - Enables bypass of withdrawal limits
   - Severity: HIGH to CRITICAL

2. **No Vault Whitelist**
   - User-controlled vault addresses
   - Enables malicious vault reentrancy attacks
   - Severity: HIGH

3. **Owner Slot Overwrite Risk**
   - Loop at `0x4598` writes to slot 0
   - Access control unknown
   - Severity: MEDIUM-HIGH

### Analysis Documents

- `DISCOVERY_NOTES.md` - Complete findings summary
- `PUBLIC_ACCESS_WITHDRAW_VULNERABILITIES.md` - Public access analysis
- `STATE_ACCESS_PERMISSIONS_ANALYSIS.md` - Cross-function state access analysis
- `FUNCTION_SELECTORS_AND_TRAVERSAL_PATHS.md` - Function selector enumeration and traversal paths
- `PROTOCOL_TRAVERSAL_PATHS_DETAILED.md` - Detailed traversal path analysis with diagrams
- `FUNCTION_SELECTOR_REFERENCE.md` - Quick reference for function selectors
- `vulnerability_analysis.md` - Detailed vulnerability analysis
- `vulnerable_funds_analysis.md` - Funds at risk assessment
- `FINAL_SECURITY_AUDIT_REPORT.md` - Complete audit report

### Data Files

- `function_selectors.json` - Extracted function selectors from all contracts
- `protocol_traversal_analysis.json` - Traversal path analysis data

### Strategy Documents

- `OBTAINING_SUPERPOSITIONS_STRATEGY.md` - Strategies to obtain SuperPositions for testing
- `REENTRANCY_MINT_STRATEGY.md` - Exploiting minting during reentrancy
- `MINT_ACCESS_CONTROL_ANALYSIS.md` - Analysis of who can mint SuperPositions

## Contract Addresses

- **Main Contract (Proxy):** `0xF7DE3c70F2db39a188A81052d2f3C8e3e217822a`
- **Implementation:** `0xbb51273d6c746910c7c06fe718f30c936170fed0`
- **Permission Contract:** `0x17a332dc7b40ae701485023b219e9d6f493a2514`
- **External Permission:** `0x000000000022d473030f116ddee9f6b43ac78ba3`
- **Permission Contract 2:** `0xf7de3c70f2db39a188a81052d2f3c8e3e217822a`

## Status

- Vulnerability identified: ✅
- Exploitation attempted: ⚠️ (blocked by pre-deposit period and struct encoding issues)
- Root cause analysis: ✅
- Recommendations provided: ✅

## Next Steps

1. Fix reentrancy vulnerability (move state updates before external calls)
2. Implement vault whitelist
3. Verify owner slot protection
4. Audit permission contracts
