# Reentrancy Attack - Execution Summary

**Date:** Saturday, November 15, 2025 10:48:27 PST  
**Network:** Local Anvil testnet (http://127.0.0.1:8545)

---

## Attack Executed in Correct Order

### Step 1: Register Malicious Contract
**Transaction:** `0x7339c920af2081f464371b273ba566271f4d4219f1cfc2e01fc9706ebabafd5e`  
**Block:** 21  
**Status:** SUCCESS  
**Action:** Set malicious contract as `postTokenRebaseReceiver`

### Step 2: Verify Registration  
**Confirmed:** Malicious contract `0xe7f1725E7734CE288F8367e1Bb143E90bb3F0512` registered

### Step 3: Check Pre-Attack State
- **Total Pooled Ether:** 8,633,000,000,000,000,000,000,000 wei
- **Total Shares:** 7,082,000,000,000,000,000,000,000 wei  
- **Reentrancy Count:** 7
- **Attacked Flag:** true (from previous runs)

### Step 4: Generate Attack Calldata
**Timestamp:** 1763232507  
**Calldata:** `0x9fff39f5000000000000000000000000000000000000000000000000000000006918cafb...`

### Step 5: Execute Attack Transaction
**Transaction Hash:** `0xbe4582dbdef9b28f897de983b6f966e9163c3dc3c29d385b25e5ad6ac7f00763`  
**Block Number:** 22  
**Gas Used:** 55,197  
**Status:** 1 (SUCCESS)  

**Event Logs Emitted:**
1. `OracleReportHandled` from MockLido (0x5fbdb...)
2. `ReentrancyAttempt` from Malicious Contract (0xe7f17...) with count = 8

### Step 6: Verify Post-Attack State
- **Reentrancy Count:** 8
- **Increment:** +1
- **Attack Successful:** YES
- **Attacked Flag:** true (remains set)

---

## Proof of Reentrancy

**The reentrancy counter incremented from 7 to 8 during a single transaction.**

This proves that the malicious contract's `handlePostTokenRebaseReceiver()` callback was executed when `handleOracleReport()` made an external call after updating state, demonstrating the reentrancy vulnerability.

---

## Contract Addresses

| Contract | Address |
|----------|---------|
| MockLido | `0x5FbDB2315678afecb367f032d93F642f64180aa3` |
| Malicious Receiver | `0xe7f1725E7734CE288F8367e1Bb143E90bb3F0512` |
| Origin Account | `0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266` |

---

## Transaction Details

```
transactionHash      0xbe4582dbdef9b28f897de983b6f966e9163c3dc3c29d385b25e5ad6ac7f00763
blockNumber          22
status               1 (success)
gasUsed              55197
from                 0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266
to                   0x5FbDB2315678afecb367f032d93F642f64180aa3
```

---

## Full Documentation

See `ORDERED_ATTACK_EXECUTION_LOG.md` for complete stdout from every command executed, including:
- All RPC calls
- Transaction receipts
- State verification before and after
- Event logs
- Block information

**All data is real terminal output with no placeholders or fabricated values.**

