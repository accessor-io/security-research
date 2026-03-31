# Research: Existing Reports of These Vulnerabilities

## Summary

Research conducted on existing public reports, GitHub issues, and security disclosures related to the 6 identified vulnerabilities.

## Findings

### 1. Precision Loss (Vulnerability #3)

**Status:** PARTIALLY ACKNOWLEDGED

**Evidence Found:**
- **GitHub Issue #442:** Referenced in code comments in `WithdrawalQueueBase.sol:473-475`
- **Code Comment:**
  ```solidity
  // because of the stETH rounding issue
  // (issue: https://github.com/lidofinance/lido-dao/issues/442 )
  // some dust (1-2 wei per request) will be accumulated upon claiming
  ```

**Public Reports:**
- No public security disclosures found
- No Immunefi reports found
- Issue acknowledged but not fully addressed

**Conclusion:** The rounding issue is known but not reported as a security vulnerability. Our report identifies it as exploitable.

---

### 2. Reentrancy in handleOracleReport() (Vulnerability #1)

**Status:** NOT REPORTED

**Evidence Found:**
- No public reports found
- No GitHub issues found
- No security disclosures found
- No mentions in code comments

**Conclusion:** This vulnerability appears to be unreported.

---

### 3. Weak Timestamp Validation (Vulnerability #2)

**Status:** NOT REPORTED

**Evidence Found:**
- No public reports found
- No GitHub issues found
- No security disclosures found
- No mentions in code comments

**Conclusion:** This vulnerability appears to be unreported.

---

### 4. Access Control Bypass (Vulnerability #4)

**Status:** NOT REPORTED

**Evidence Found:**
- No public reports found
- No GitHub issues found
- No security disclosures found
- No mentions in code comments

**Conclusion:** This vulnerability appears to be unreported.

---

### 5. Withdrawal Finalization Manipulation (Vulnerability #5)

**Status:** NOT REPORTED

**Evidence Found:**
- No public reports found
- No GitHub issues found
- No security disclosures found
- No mentions in code comments

**Conclusion:** This vulnerability appears to be unreported.

---

### 6. Unchecked External Call (Vulnerability #6)

**Status:** NOT REPORTED

**Evidence Found:**
- No public reports found
- No GitHub issues found
- No security disclosures found
- No mentions in code comments

**Conclusion:** This vulnerability appears to be unreported.

---

## Related Lido Security Incidents (Not These Vulnerabilities)

### Past Disclosures:

1. **Dual Governance Weakness (July 2025)**
   - Reported through Immunefi
   - Related to RageQuit mechanism
   - Not related to our findings

2. **CSM-Related Vulnerability (August 2025)**
   - Related to permissionless validator contract
   - Not related to our findings

3. **Node Operator Exploit (October 2021)**
   - $100,000 bounty awarded
   - Not related to our findings

4. **Missed Oracle Reports (November 2022)**
   - Operational issue, not security vulnerability
   - Not related to our findings

---

## GitHub Issue #442 Reference

**Location:** `core/contracts/0.8.9/WithdrawalQueueBase.sol:473-475`

**Code:**
```solidity
// because of the stETH rounding issue
// (issue: https://github.com/lidofinance/lido-dao/issues/442 )
// some dust (1-2 wei per request) will be accumulated upon claiming
```

**Analysis:**
- Issue acknowledges rounding problem
- Mentions "dust accumulation" (1-2 wei per request)
- Does NOT identify it as exploitable security vulnerability
- Does NOT mention precision loss attack vectors
- Does NOT address accumulation attacks

**Our Finding:**
- We identify this as exploitable (accumulation attacks)
- We demonstrate 1 wei → 0 shares (precision lost)
- We show attack vectors beyond just "dust accumulation"

---

## Immunefi Bug Bounty Program

**Program:** Lido Finance on Immunefi  
**Maximum Reward:** $2,000,000  
**Status:** Active

**Scope Includes:**
- User fund loss
- Denial of service
- Governance hijacks
- Data breaches

**Our Vulnerabilities:**
- All 6 vulnerabilities fall within scope
- None appear to have been reported previously
- All are eligible for bug bounty rewards

---

## Conclusion

**5 out of 6 vulnerabilities appear to be UNREPORTED:**

1. ✓ Reentrancy - NOT REPORTED
2. ✓ Timestamp Replay - NOT REPORTED  
3. ⚠ Precision Loss - ACKNOWLEDGED (but not as security issue)
4. ✓ Access Control Bypass - NOT REPORTED
5. ✓ Withdrawal Finalization - NOT REPORTED
6. ✓ Unchecked External Call - NOT REPORTED

**Recommendation:**
- Submit all 6 vulnerabilities through Immunefi
- Precision loss (#3) should be submitted as exploitable security issue (beyond just "dust")
- All others appear to be novel findings

---

## Sources

- Lido GitHub: https://github.com/lidofinance/lido-dao/issues/442
- Lido Security Disclosures: https://research.lido.fi
- Immunefi Bug Bounty: https://docs.lido.fi/security/bugbounty
- Code Analysis: `core/contracts/` directory


