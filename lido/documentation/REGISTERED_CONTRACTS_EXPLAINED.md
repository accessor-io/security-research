# What Does "Registered Contracts" Mean?

## Overview

In the context of Lido's reentrancy vulnerability, "registered contracts" refers to contracts that are **stored and referenced** by the Lido protocol to be called at specific times. Specifically, the `PostTokenRebaseReceiver` is a contract address that gets "registered" (stored) in the protocol's configuration, and then gets called automatically when certain events occur.

## How Contract Registration Works

### 1. Storage Location

**LidoLocator Contract:** `0xC1d0b3DE6792Bf6b4b37EccdcC24e45978Cfd2Eb`

The `PostTokenRebaseReceiver` address is stored in the `LidoLocator` contract, which acts as a central registry for protocol components.

### 2. Registration Process

**Step 1: Contract Deployment**
```solidity
// Origin deploys malicious contract
MaliciousPostTokenRebaseReceiver malicious = new MaliciousPostTokenRebaseReceiver(lidoAddress);
address maliciousAddress = address(malicious);
```

**Step 2: Governance Proposal**
- Origin creates governance proposal
- Proposal includes: "Set PostTokenRebaseReceiver to `maliciousAddress`"
- Proposal must pass Snapshot vote
- Proposal must pass Aragon vote

**Step 3: Execution**
```solidity
// Aragon Agent executes the proposal
lidoLocator.setPostTokenRebaseReceiver(maliciousAddress);
```

**Step 4: Registration Complete**
- Address stored in `LidoLocator.postTokenRebaseReceiver`
- Contract is now "registered"
- Will be called automatically on oracle reports

### 3. How Registered Contracts Are Used

**In Lido.sol (lines 1360-1370):**
```solidity
function _loadOracleReportContracts() internal view returns (OracleReportContracts memory ret) {
    (
        ret.accountingOracle,
        ret.elRewardsVault,
        ret.oracleReportSanityChecker,
        ret.burner,
        ret.withdrawalQueue,
        ret.withdrawalVault,
        ret.postTokenRebaseReceiver  // ← Retrieved from LidoLocator
    ) = getLidoLocator().oracleReportComponentsForLido();
}
```

**In Lido.sol (lines 1326-1344):**
```solidity
function _completeTokenRebase(
    OracleReportedData memory _reportedData,
    OracleReportContext memory _reportContext,
    IPostTokenRebaseReceiver _postTokenRebaseReceiver  // ← Passed in
) internal returns (uint256 postTotalShares, uint256 postTotalPooledEther) {
    postTotalShares = _getTotalShares();
    postTotalPooledEther = _getTotalPooledEther();

    // VULNERABLE: External call to registered contract
    if (_postTokenRebaseReceiver != address(0)) {
        _postTokenRebaseReceiver.handlePostTokenRebase(
            _reportedData.reportTimestamp,
            _reportedData.timeElapsed,
            _reportContext.preTotalShares,
            _reportContext.preTotalPooledEther,
            postTotalShares,
            postTotalPooledEther,
            _reportContext.sharesMintedAsFees
        );
    }
}
```

## What "Registered" Means

### Simple Explanation

**"Registered" = "Stored in the protocol's configuration"**

When a contract is "registered":
1. ✅ Its address is stored in a protocol contract (LidoLocator)
2. ✅ The protocol knows to call it at specific times
3. ✅ It becomes part of the protocol's execution flow
4. ✅ It can be called automatically without manual intervention

### Analogy

Think of it like registering a callback function:
- **Registration:** "Hey protocol, when X happens, call this contract"
- **Protocol:** "Got it, I'll store that address"
- **Event Occurs:** Protocol automatically calls the registered contract
- **Result:** Registered contract executes

## Current State

### How to Check if a Contract is Registered

**Check LidoLocator:**
```bash
cast call 0xC1d0b3DE6792Bf6b4b37EccdcC24e45978Cfd2Eb \
  "postTokenRebaseReceiver()" \
  --rpc-url https://eth.llamarpc.com
```

**Result:**
- `0x0000...0000` = No contract registered (safe)
- `0x1234...5678` = Contract registered at this address

### Current Registration Status

**On Mainnet:**
- Check via LidoLocator contract
- If address is `0x0`, no receiver is registered
- If address is non-zero, a contract is registered

## Why Registration Matters for the Vulnerability

### Without Registration
- No `PostTokenRebaseReceiver` registered
- `_postTokenRebaseReceiver == address(0)`
- External call skipped: `if (_postTokenRebaseReceiver != address(0)) { ... }`
- **Vulnerability cannot be exploited**

### With Malicious Registration
- Malicious contract registered via governance
- `_postTokenRebaseReceiver == maliciousAddress`
- External call executed: `malicious.handlePostTokenRebase(...)`
- **Vulnerability can be exploited**
- Malicious contract can reenter `handleOracleReport()`

## Registration Requirements

### Who Can Register?

**Only Governance (Aragon Agent):**
- Cannot be done by regular users
- Cannot be done by admins directly
- Requires full governance process:
  1. Forum discussion (7+ days)
  2. Snapshot vote (7 days)
  3. Aragon vote (5 days)
  4. Dual governance check
  5. Execution by Aragon Agent

### What Can Be Registered?

**Any Contract Implementing `IPostTokenRebaseReceiver`:**
```solidity
interface IPostTokenRebaseReceiver {
    function handlePostTokenRebase(
        uint256 _reportTimestamp,
        uint256 _timeElapsed,
        uint256 _preTotalShares,
        uint256 _preTotalEther,
        uint256 _postTotalShares,
        uint256 _postTotalEther,
        uint256 _sharesMintedAsFees
    ) external;
}
```

**Requirements:**
- Must implement the interface
- Must be a contract (not EOA)
- Must be deployed on-chain
- Must pass governance approval

## Examples of Registered Contracts

### Legitimate Use Cases

**Example 1: Analytics Contract**
```solidity
contract AnalyticsReceiver is IPostTokenRebaseReceiver {
    function handlePostTokenRebase(...) external {
        // Log rebase data for analytics
        emit RebaseLogged(...);
    }
}
```
- Purpose: Track protocol metrics
- Risk: Low (read-only operations)

**Example 2: Integration Contract**
```solidity
contract DeFiIntegration is IPostTokenRebaseReceiver {
    function handlePostTokenRebase(...) external {
        // Update external DeFi protocol
        externalProtocol.updateRebase(...);
    }
}
```
- Purpose: Integrate with other protocols
- Risk: Medium (external calls)

### Malicious Use Case

**Example: Reentrancy Attack**
```solidity
contract MaliciousReceiver is IPostTokenRebaseReceiver {
    function handlePostTokenRebase(...) external {
        // Reenter handleOracleReport()
        lido.handleOracleReport(...);  // ← REENTRANCY!
    }
}
```
- Purpose: Exploit reentrancy vulnerability
- Risk: Critical (can steal funds)

## Security Implications

### Why Registration is Protected

1. **Governance Gate:** Only governance can register
2. **Multi-Stage Approval:** Multiple voting stages required
3. **Community Scrutiny:** Public discussion and review
4. **Dual Governance:** stETH holders can veto

### Why It's Still Vulnerable

1. **Code Vulnerability:** Reentrancy exists regardless of registration
2. **Governance Risk:** If governance is compromised, registration possible
3. **Social Engineering:** Origin could convince community to register malicious contract
4. **Long-Term Risk:** Vulnerability should be fixed in code, not just protected by governance

## Summary

**"Registered Contract" = Contract address stored in protocol configuration that gets called automatically**

**Key Points:**
- ✅ Stored in LidoLocator contract
- ✅ Called automatically on oracle reports
- ✅ Requires governance approval to register
- ✅ Current state: Check LidoLocator
- ✅ Vulnerability: Only exploitable if malicious contract registered
- ✅ Protection: Governance process provides significant protection
- ✅ Fix: Should still fix code vulnerability regardless

**Bottom Line:**
Registration is the process of storing a contract address in the protocol so it can be called automatically. For the reentrancy vulnerability, a malicious contract would need to be registered via governance before it could exploit the vulnerability.

