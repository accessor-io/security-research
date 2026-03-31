# Superform Bug Bounty Scope Analysis

## Immunefi Program Details

**Source**: https://immunefi.com/bug-bounty/superform/information/#top

### Rewards
- **Critical**: Max $50,000, Min $5,000
- **High**: Max $5,000, Min $1,000
- Rewards: 10% of funds directly affected (up to max)

### Prohibited Activities

**Key Prohibition**:
> "Any denial of service attacks that are **executed** against project assets"

**Critical Distinction**: The prohibition says "**executed**" - this means:
- ❌ **Executing/Performing** a DoS attack on **mainnet or public testnet** = Prohibited
- ✅ **Reporting** a DoS vulnerability = In scope (if it's a smart contract bug)
-  **Testing on local fork** = Allowed (not mainnet/public testnet)

This is explicitly listed under "Default prohibited activities" and refers to **testing activities on live/public networks**, not vulnerability reporting or local testing.

### In-Scope Impacts

**Primacy of Impact** (prioritizes impact over specific assets):
- Smart Contract - Critical
- Smart Contract - High

**Primacy of Rules** (bound by program terms):
- All other impacts

## Our Vulnerability Analysis

### Vulnerability Type
- **Reentrancy vulnerability** that can be exploited to cause DoS
- Root cause: Missing reentrancy guard on deposit callback
- Exploitation: Unlimited reentrancy loop with minimal deposits (2 wei)
- Impact: Can front-run transactions to consume block gas, preventing access
- Cost to exploit: $18.60 per attack, $55,940/year to block all transactions

### Classification

#### Primary Classification: **Reentrancy Vulnerability (Critical)**
- **Status**: **LIKELY IN SCOPE**
- **Reason**: 
  - This is a **smart contract bug** (reentrancy vulnerability)
  - The prohibition is about **executing** attacks, not **reporting** vulnerabilities
  - Reentrancy vulnerabilities are typically Critical severity
  - The bug exists in the smart contract code itself

#### Impact Classification
- **Impact**: DoS (temporary freezing of contract access)
- **Severity**: Could be Critical or High depending on:
  - Whether funds can be permanently frozen
  - Whether the attack can be sustained long-term
  - The value of assets at risk

#### Key Distinction
- **Executing** the DoS attack = Prohibited (testing activity)
- **Reporting** the reentrancy vulnerability = In scope (bug report)
- The vulnerability is a **smart contract bug**, not just an attack method

## Key Questions

1. **Is reentrancy that causes DoS considered "DoS attack" or "reentrancy bug"?**
   - The vulnerability is reentrancy
   - The impact is DoS
   - The prohibition says "DoS attacks" not "DoS impacts"

2. **Does "project assets" refer to funds or contracts?**
   - Our attack targets the Router contract functionality
   - It doesn't directly steal funds, but prevents access
   - Is preventing contract access considered "against project assets"?

3. **Could this be classified as "temporary freezing of funds"?**
   - The attack can temporarily prevent transactions
   - High-level rewards mention "temporary freezing"
   - But DoS is explicitly prohibited

## Recommendation

### Likely Status: **IN SCOPE** ✅

**Reasons**:
1. **This is a smart contract bug** (reentrancy vulnerability), not just an attack
2. The prohibition is about **executing** attacks during testing, not reporting vulnerabilities
3. Reentrancy vulnerabilities are typically **Critical** severity
4. The bug exists in the contract code itself (missing reentrancy guard)

### How to Submit

1. **Frame as Reentrancy Vulnerability**:
   - Title: "Reentrancy Vulnerability in Deposit Callback Allows Unlimited Loop"
   - Emphasize: Missing reentrancy guard on `onERC1155Received` callback
   - Impact: Can be exploited to cause DoS, but the bug is reentrancy

2. **Impact Description**:
   - Primary: Reentrancy vulnerability
   - Secondary impact: Can be exploited for DoS
   - Note: DoS is the exploitation method, not the bug type

3. **PoC Requirements**:
   - Provide PoC demonstrating reentrancy
   - Show the unlimited loop capability
   - Calculate cost to exploit ($18.60 per attack)
   - **Do NOT execute on mainnet** (prohibited)

4. **Severity Assessment**:
   - **Critical**: If it can permanently freeze funds or cause significant damage
   - **High**: If it's temporary DoS with high cost to maintain
   - Based on real data: $55,940/year to block all transactions

### Submission Strategy

**Recommended Approach**:
1. Submit as **Smart Contract - Critical** (Reentrancy Vulnerability)
2. Title: "Reentrancy in Deposit Callback Enables DoS Attack"
3. Emphasize the **reentrancy bug**, mention DoS as **exploitation impact**
4. Provide PoC on local fork (not mainnet)
5. Include cost analysis showing economic viability

## Conclusion

**Status**: ✅ **IN SCOPE** as a reentrancy vulnerability

**Key Points**:
1. The prohibition is about **executing** attacks on **mainnet/public testnet**, not **reporting** bugs
2. This is a **smart contract bug** (reentrancy), not just an attack method
3. Reentrancy vulnerabilities are typically Critical
4. Frame as reentrancy bug with DoS as exploitation impact
5. **Our PoC is on local fork** - fully compliant with testing restrictions

**Compliance**:
- ✅ PoC tested on local fork (not mainnet/public testnet)
- ✅ No actual DoS attack executed on live networks
- ✅ Only reporting the vulnerability, not executing it
- ✅ Fully compliant with bug bounty program rules

**Reward Potential**:
- **Critical**: $5,000 - $50,000 (10% of funds at risk, up to max)
- Based on real transaction data and economic analysis
- Should qualify for significant reward given the impact

**Submission Ready**: Yes - vulnerability is in scope and PoC is compliant
