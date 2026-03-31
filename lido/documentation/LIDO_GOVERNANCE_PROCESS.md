# Lido DAO Governance Process Explained

## Overview

Lido DAO uses a multi-stage governance process involving off-chain discussion, Snapshot voting, and on-chain Aragon voting. Understanding this process is critical for assessing the exploitability of the reentrancy vulnerability.

## Governance Architecture

### Aragon DAO Components

**Aragon Agent:** `0x3e40D73EB977Dc6a537aF587D48316feE66E9C8c`  
**Aragon Voting:** `0x2e59A20f205bB85a89C53f1936454680651E618e`  
**Aragon Finance:** `0xB9E5CBB9CA5b0d659238807E84D0176930753d86`  
**Aragon TokenManager:** `0xf73a1260d222f447210581DDf212D915c09a3249`

### Governance Token

**LDO Token:** ERC20 token used for voting  
**Minimum to Create Proposal:** 1,000 LDO tokens  
**Quorum Requirement:** 5% of total LDO supply  
**Voting Threshold:** Simple majority (50%+)

## Governance Process Steps

### Step 1: Proposal Discussion (Off-Chain)

**Platform:** Lido Research Forum (https://research.lido.fi/)  
**Duration:** Minimum 7 days  
**Purpose:** Community discussion and feedback

**Process:**
1. Community member posts proposal on forum
2. Discussion and feedback period (7+ days)
3. Proposal refined based on community input
4. Proposal moves to Snapshot if supported

**For Reentrancy Attack:**
- Origin would need to propose registering malicious PostTokenRebaseReceiver
- Would need to justify why this receiver is needed
- Community would review and discuss
- **Risk:** Community might detect malicious intent

### Step 2: Off-Chain Voting (Snapshot)

**Platform:** Snapshot (off-chain voting)  
**Duration:** 7 days  
**Requirements:**
- Minimum 1,000 LDO tokens to create proposal
- Simple majority to pass
- 5% quorum of total LDO supply

**Process:**
1. Proposal created on Snapshot
2. LDO holders vote (for/against/abstain)
3. Voting period: 7 days
4. Proposal passes if:
   - Simple majority (50%+)
   - Quorum met (5% of LDO supply)

**For Reentrancy Attack:**
- Origin needs 1,000+ LDO tokens
- Origin needs to convince community to vote yes
- Origin needs 5% quorum participation
- **Risk:** High - requires significant community support

### Step 3: On-Chain Voting (Aragon)

**Platform:** Aragon Voting (`0x2e59A20f205bB85a89C53f1936454680651E618e`)  
**Duration:** 5 days (3 days main + 2 days objection)  
**Requirements:**
- Simple majority to pass
- 5% quorum of total LDO supply

**Process:**
1. Successful Snapshot proposal moves to Aragon
2. On-chain voting begins
3. LDO holders vote on-chain
4. Voting period: 5 days
   - 3 days: Main voting phase
   - 2 days: Objection phase
5. Proposal executes if:
   - Simple majority (50%+)
   - Quorum met (5% of LDO supply)

**For Reentrancy Attack:**
- Proposal must pass Snapshot first
- On-chain voting requires same thresholds
- **Risk:** High - requires significant community support

### Step 4: Dual Governance (stETH Holders)

**Mechanism:** stETH holders can delay/veto proposals  
**Thresholds:**
- 1% stETH locked: 5-45 day delay
- 10% stETH locked: Proposal frozen

**Process:**
1. stETH holders can lock tokens in opposition
2. If 1% locked: Proposal delayed 5-45 days
3. If 10% locked: Proposal frozen until opposition withdrawn
4. Provides additional security layer

**For Reentrancy Attack:**
- stETH holders could delay/veto malicious proposal
- Provides protection against governance attacks
- **Risk:** Medium - requires significant stETH opposition

### Step 5: Execution

**Executor:** Aragon Agent (`0x3e40D73EB977Dc6a537aF587D48316feE66E9C8c`)  
**Process:**
1. Successful proposal executed by Aragon Agent
2. Agent calls target contract functions
3. Changes applied to protocol

**For Reentrancy Attack:**
- Agent would call `setPostTokenRebaseReceiver(maliciousAddress)`
- Malicious contract registered
- Exploit becomes possible

## Setting PostTokenRebaseReceiver

### Function Call

**Function:** `setPostTokenRebaseReceiver(address)`  
**Function Selector:** `0xd680a876`  
**Access Control:** Governance only (via Aragon Agent)

### Governance Path

1. **Proposal Created**
   - Forum discussion
   - Snapshot vote
   - Aragon vote

2. **Proposal Executed**
   - Aragon Agent calls Lido contract
   - `setPostTokenRebaseReceiver(maliciousAddress)` executed
   - Malicious contract registered

3. **Exploit Triggered**
   - Oracle submits report
   - `handleOracleReport()` called
   - Malicious contract's `handlePostTokenRebase()` called
   - Reentrancy attack executed

## Attack Difficulty Assessment

### Requirements for Attack

**Step 1: Acquire LDO Tokens**
- Minimum: 1,000 LDO to create proposal
- Recommended: Significant holdings for influence
- **Difficulty:** Medium (requires capital)

**Step 2: Create Convincing Proposal**
- Must justify malicious receiver
- Must pass community scrutiny
- **Difficulty:** High (requires social engineering)

**Step 3: Pass Snapshot Vote**
- Need simple majority
- Need 5% quorum
- **Difficulty:** Very High (requires community support)

**Step 4: Pass Aragon Vote**
- Need simple majority
- Need 5% quorum
- **Difficulty:** Very High (requires community support)

**Step 5: Avoid Dual Governance Veto**
- Must avoid 1% stETH opposition
- Must avoid 10% stETH opposition
- **Difficulty:** High (requires avoiding detection)

### Attack Scenarios

**Scenario 1: Legitimate Governance Attack**
- Origin acquires large LDO holdings
- Origin creates legitimate-seeming proposal
- Origin manipulates voting through large holdings
- **Difficulty:** Very High
- **Likelihood:** Low

**Scenario 2: Social Engineering Attack**
- Origin creates convincing proposal
- Origin gains community trust
- Origin passes governance votes
- **Difficulty:** Very High
- **Likelihood:** Low

**Scenario 3: Governance Compromise**
- Origin compromises key governance participants
- Origin gains control of voting power
- Origin passes malicious proposal
- **Difficulty:** Very High
- **Likelihood:** Very Low

**Scenario 4: Long-Term Infiltration**
- Origin joins community over time
- Origin builds reputation
- Origin gradually introduces malicious proposal
- **Difficulty:** Very High
- **Likelihood:** Very Low

## Current Governance State

### LDO Token Distribution

**Total Supply:** Variable (check current state)  
**Quorum Requirement:** 5% of supply  
**Voting Power:** Concentrated in large holders

### Protection Mechanisms

1. **Multi-Stage Process**
   - Forum discussion (7+ days)
   - Snapshot vote (7 days)
   - Aragon vote (5 days)
   - Total: 19+ days minimum

2. **Quorum Requirements**
   - 5% of LDO supply must participate
   - Prevents small group attacks

3. **Dual Governance**
   - stETH holders can delay/veto
   - Additional security layer

4. **Community Scrutiny**
   - Public discussion and review
   - Code review expected
   - Security audit expected

## Exploitability Assessment

### Difficulty: Very High

**Reasons:**
1. Requires significant LDO holdings
2. Requires community support
3. Requires passing multiple voting stages
4. Requires avoiding dual governance veto
5. Requires social engineering or governance compromise

### Likelihood: Very Low

**Reasons:**
1. Multi-stage process provides multiple checkpoints
2. Community scrutiny likely to detect malicious intent
3. Code review expected for contract changes
4. Security audit expected for critical changes
5. Dual governance provides additional protection

### Impact: Critical (if Exploited)

**If Attack Succeeds:**
- Direct theft of user funds
- Protocol insolvency risk
- Estimated loss: $100M-$1B+

## Mitigation Recommendations

### For Governance

1. **Enhanced Proposal Review**
   - Mandatory code review for contract changes
   - Mandatory security audit for critical changes
   - Community review period extension

2. **Access Control Improvements**
   - Require timelock for critical functions
   - Require multi-sig for critical changes
   - Require additional approvals

3. **Monitoring**
   - Monitor governance proposals for suspicious patterns
   - Alert on PostTokenRebaseReceiver changes
   - Track voting patterns

### For Code

1. **Fix Reentrancy Vulnerability**
   - Add ReentrancyGuard
   - Implement checks-effects-interactions pattern
   - Remove external call or move before state updates

2. **Reduce Governance Attack Surface**
   - Minimize functions requiring governance
   - Add additional security checks
   - Implement timelock delays

## Conclusion

**Governance Process:**
- Multi-stage process (Forum → Snapshot → Aragon)
- Requires community support at each stage
- Dual governance provides additional protection
- Total time: 19+ days minimum

**Attack Difficulty:**
- Very High - requires significant resources and community support
- Very Low likelihood of success
- Multiple checkpoints prevent easy exploitation

**Vulnerability Status:**
- Vulnerability exists in code
- Exploitation requires governance approval
- Governance process provides significant protection
- **Priority:** Fix code vulnerability regardless of governance protection

**Key Insight:**
While the governance process provides significant protection, the vulnerability should still be fixed in the code. Governance protection is not a substitute for secure code, and a determined origin with sufficient resources could potentially exploit it.

