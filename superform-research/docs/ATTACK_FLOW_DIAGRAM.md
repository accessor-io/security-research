# Reentrancy Attack Flow Diagram

## Complete Attack Flow Visualization

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                    CRITICAL REENTRANCY VULNERABILITY                         │
│              Superform Protocol → Instadapp iETHv2 Vault                     │
└─────────────────────────────────────────────────────────────────────────────┘


PHASE 1: ORIGIN SETUP
═════════════════════════

    [Origin]
        │
        ├─► Deploy MaliciousVault.sol
        │   ├─► Implements ERC-4626 interface
        │   ├─► Includes reentrancy callback
        │   └─► Address: [Origin Controlled]
        │
        └─► Obtain SuperPositions
            ├─► Option 1: Fork mainnet at earlier block
            ├─► Option 2: Transfer from existing holder
            └─► Option 3: Acquire via other means 


PHASE 2: INITIAL VULNERABLE CALL
══════════════════════════════════

    Transaction: singleDirectMultiVaultWithdraw()
    ┌────────────────────────────────────────────────────────────────────┐
    │ Superform Router: 0xF7DE3c70F2db39a188A81052d2f3C8e3e217822a      │
    │ Function: singleDirectMultiVaultWithdraw (0x2c1c0ba4)             │
    └────────────────────────────────────────────────────────────────────┘
        │
        │ Step 1: Permission Checks
        ├─► STATICCALL 0x17a332dc7b40ae701485023b219e9d6f493a2514 ✅
        ├─► STATICCALL 0xf7de3c70f2db39a188a81052d2f3c8e3e217822a ✅
        │
        │ Step 2: Parameter Validation ✅
        │
        │ Step 3: Burn SuperPositions
        ├─► burnBatch() at line 503-505 ✅
        │   └─► ERC-1155 tokens burned FIRST
        │
        │ Step 4: Read Storage Slot 2
        ├─► SLOAD slot 2 = N (current counter) ✅
        │
        │ Step 5: Call Helper Function (offset 0x3daf)
        │   │
        │   └─► Helper Function (starts 0x41e6)
        │       │
        │       │ Step 6: EXTERNAL CALL ⚠️ VULNERABLE POINT
        │       ├─► CALL at offset 0x4232
        │       │   ├─ Address: DUP6 (Malicious Vault)
        │       │   ├─ Value: DUP5 (amount)
        │       │   ├─ Calldata: Prepared via 0x4f98
        │       │   └─ Gas: GAS opcode
        │       │
        │       │ ⚠️ CRITICAL: Slot 2 NOT updated yet!
        │       │ ⚠️ SSTORE at 0x226f hasn't executed
        │       │
        │       └─► [CALL EXECUTES]
        │
        │ Step 7: State Update (TOO LATE) ⚠️
        └─► SSTORE slot 2 = N+1 (but reentrancy already happened)


PHASE 3: REENTRANCY ATTACK
═══════════════════════════

    [Malicious Vault] receives CALL
        │
        ├─► Vault's withdraw() callback executes
        │
        └─► REENTERS singleDirectMultiVaultWithdraw()
            │
            ▼
    ┌────────────────────────────────────────────────────────────────────┐
    │ REENTRANT EXECUTION (Nested Call Stack)                            │
    │ Superform Router: singleDirectMultiVaultWithdraw                   │
    └────────────────────────────────────────────────────────────────────┘
            │
            │ Step 1: Permission Checks ✅ (same checks, pass again)
            │
            │ Step 2: Parameter Validation ✅
            │
            │ Step 3: Burn SuperPositions ✅ (if origin has more)
            │
            │ Step 4: Read Storage Slot 2 ⚠️ SEES STALE VALUE
            ├─► SLOAD slot 2 = N (NOT N+1)
            │   └─► State hasn't been updated yet!
            │   └─► Bypasses withdrawal counter protection
            │
            │ Step 5: Process Withdrawal with Stale State
            ├─► Uses stale counter value N
            ├─► Bypasses limits that depend on slot 2
            └─► Receives iETHv2 vault shares
                │
                └─► From Instadapp iETHv2: 0xA0D3707c569ff8C87FA923d3823eC5D81c98Be78


PHASE 4: MULTIPLE REENTRANT CALLS
══════════════════════════════════

    [Malicious Vault] can chain multiple reentrant calls:
    
    Call Stack:
    ┌─────────────────────────────────────┐
    │ Original Call                        │
    │ ├─ Slot 2 = N                       │
    │ └─ CALL to Malicious Vault           │
    │     ┌─────────────────────────────┐ │
    │     │ Reentrant Call #1            │ │
    │     │ ├─ Slot 2 = N (STALE) ⚠️     │ │
    │     │ └─ Process withdrawal         │ │
    │     │     ┌─────────────────────┐ │ │
    │     │     │ Reentrant Call #2    │ │ │
    │     │     │ ├─ Slot 2 = N (STALE)│ │ │
    │     │     │ └─ Process withdrawal │ │ │
    │     │     │     ┌─────────────┐ │ │ │
    │     │     │     │ Call #3...  │ │ │ │
    │     │     │     └─────────────┘ │ │ │
    │     │     └─────────────────────┘ │ │
    │     └─────────────────────────────┘ │
    └─────────────────────────────────────┘
    
    ⚠️ Each reentrant call sees SAME stale value N
    ⚠️ Multiple withdrawals processed with same counter
    ⚠️ Bypasses "one withdrawal per counter" protection


PHASE 5: FUND EXTRACTION
═════════════════════════

    [Origin] receives funds
        │
        ├─► iETHv2 Vault Shares
        │   └─► Contract: 0xA0D3707c569ff8C87FA923d3823eC5D81c98Be78
        │   └─► Amount: Multiple withdrawals worth
        │
        └─► Redeem iETHv2 → stETH
            │
            ├─► Call: IERC4626(iETHv2_VAULT).redeem(shares, origin, origin)
            │
            └─► Receive: stETH directly
                └─► Amount: Up to $63M+ (entire vault TVL)


TIMELINE DIAGRAM
═════════════════

    Execution Timeline:
    
    T0 ────────────────────────────────────────────────────────────────►
    
    T0: [Origin] calls singleDirectMultiVaultWithdraw()
        │
    T1: Permission checks (STATICCALL) ✅
        │
    T2: Burn SuperPositions ✅
        │
    T3: Read Slot 2 = N ✅
        │
    T4: ┌─────────────────────────────────────────────────────────┐
        │ VULNERABLE WINDOW - External CALL before state update    │
        │                                                          │
        │ CALL to Malicious Vault (offset 0x4232)                 │
        │   │                                                      │
        │   ├─► [REENTRANCY OCCURS HERE]                          │
        │   │   │                                                  │
        │   │   T4.1: Reentrant call reads Slot 2 = N (STALE)     │
        │   │   T4.2: Process withdrawal with stale value         │
        │   │   T4.3: Receive iETHv2 shares                       │
        │   │   T4.4: Can chain multiple reentrant calls           │
        │   │                                                      │
        │   └─► Return from CALL                                  │
        └─────────────────────────────────────────────────────────┘
        │
    T5: SSTORE Slot 2 = N+1 ⚠️ TOO LATE
        │
    T6: Transaction completes
        │
    └─► Result: Multiple withdrawals processed, funds drained


STATE UPDATE ORDER COMPARISON
══════════════════════════════

    CORRECT PATTERN (Checks-Effects-Interactions):
    ┌─────────────────────────────────────────────┐
    │ 1. Checks   → Validate inputs/permissions    │ ✅
    │ 2. Effects  → Update state (SSTORE slot 2)  │ ✅
    │ 3. Interactions → External CALL             │ ✅
    └─────────────────────────────────────────────┘
    
    ACTUAL PATTERN (Vulnerable):
    ┌─────────────────────────────────────────────┐
    │ 1. Checks   → Validate inputs/permissions    │ ✅
    │ 2. Interactions → External CALL               │ ⚠️ BEFORE state update
    │ 3. Effects  → Update state (SSTORE slot 2)   │ ⚠️ AFTER external call
    └─────────────────────────────────────────────┘
    
    ⚠️ VIOLATION: External CALL happens BEFORE state update
    ⚠️ Allows reentrancy with stale state values
    ⚠️ Bypasses protections that depend on slot 2


STORAGE SLOT 2 STATE ANALYSIS
══════════════════════════════

    Original Call Execution:        Reentrant Call Execution:
    ┌──────────────────────┐       ┌──────────────────────┐
    │ T3: Read Slot 2      │       │ T4.1: Read Slot 2     │
    │      = N             │       │      = N (STALE) ⚠️    │
    │                      │       │                       │
    │ T4: CALL to Vault    │──────►│ T4.2: Process         │
    │                      │       │      withdrawal      │
    │ T5: Write Slot 2     │       │      with stale N     │
    │      = N+1           │       │                       │
    │      (TOO LATE) ⚠️   │       │ T5: Write Slot 2      │
    │                      │       │      = N+1             │
    │                      │       │      (TOO LATE) ⚠️     │
    └──────────────────────┘       └──────────────────────┘
    
    ⚠️ Reentrant call sees stale value N instead of updated N+1
    ⚠️ Multiple withdrawals processed with same counter value
    ⚠️ Bypasses withdrawal limits and counter-based protections


INSTADAPP iETHv2 VAULT INTEGRATION FLOW
════════════════════════════════════════

    Normal Flow (Legitimate):              Attack Flow (Exploited):
    
    ┌──────────────┐                      ┌──────────────┐
    │ User deposits│                      │ Origin     │
    │ stETH        │                      │ exploits     │
    └──────┬───────┘                      └──────┬───────┘
           │                                     │
           ▼                                     ▼
    ┌──────────────┐                      ┌──────────────┐
    │ Superform    │                      │ Superform    │
    │ Protocol     │                      │ Protocol     │
    └──────┬───────┘                      └──────┬───────┘
           │                                     │
           ▼                                     │
    ┌──────────────┐                            │
    │ Deposit to   │                            │
    │ iETHv2 Vault │                            │
    │ ($63M+ TVL) │                            │
    └──────┬───────┘                            │
           │                                     │
           ▼                                     │
    ┌──────────────┐                            │
    │ Receive      │                            │
    │ SuperPositions│                           │
    └──────────────┘                            │
                                                │
    ┌──────────────┐                            │
    │ User withdraws│                           │
    └──────┬───────┘                            │
           │                                     │
           ▼                                     │
    ┌──────────────┐                            │
    │ Receive      │                            │
    │ iETHv2 shares│                            │
    └──────┬───────┘                            │
           │                                     │
           ▼                                     │
    ┌──────────────┐                            │
    │ Redeem to    │                            │
    │ stETH        │                            │
    └──────────────┘                            │
                                                │
                                                ▼
                                        ┌──────────────┐
                                        │ REENTRANCY  │
                                        │ ATTACK      │
                                        └──────┬───────┘
                                               │
                                               ▼
                                        ┌──────────────┐
                                        │ Receive      │
                                        │ iETHv2 shares│
                                        │ (via exploit)│
                                        └──────┬───────┘
                                               │
                                               ▼
                                        ┌──────────────┐
                                        │ Redeem to    │
                                        │ stETH        │
                                        └──────┬───────┘
                                               │
                                               ▼
                                        ┌──────────────┐
                                        │ Origin     │
                                        │ receives     │
                                        │ stETH        │
                                        └──────────────┘
                                               │
                                               ▼
                                        [Users lose funds]


BYTECODE EXECUTION FLOW
════════════════════════

    Function: singleDirectMultiVaultWithdraw (selector: 0x2c1c0ba4)
    
    Offset  Description                          State Update
    ──────  ──────────────────────────────────  ──────────────
    0x0000  Function entry, selector check       -
    0x823   STATICCALL permission check         -
    0x1cbf  STATICCALL permission check          -
    0x1203  STATICCALL permission check          -
    [503-505] burnBatch() (from source)         -
    0x3daf  Call helper function                 -
    0x41e6  Helper function entry               -
    0x420e  DUP6 (vault address)                 -
    0x4232  CALL to vault ⚠️ VULNERABLE         Slot 2 = N (stale)
    0x43ae  Return data validation               -
    0x43c3  EXTCODESIZE check                    -
    0x226f  SSTORE slot 2 ⚠️ TOO LATE          Slot 2 = N+1
    
    ⚠️ CALL at 0x4232 executes BEFORE SSTORE at 0x226f
    ⚠️ Reentrancy possible during CALL execution
    ⚠️ Reentrant call reads stale slot 2 value


ATTACK SURFACE ANALYSIS
════════════════════════

    Vulnerable Components:
    
    ┌─────────────────────────────────────────────────────────┐
    │ 1. No Reentrancy Guard                                   │
    │    └─► Function lacks ReentrancyGuard modifier          │
    │                                                          │
    │ 2. No Vault Whitelist                                    │
    │    └─► Only EXTCODESIZE check (address must have code)  │
    │    └─► Any contract can be used as vault                │
    │                                                          │
    │ 3. State Update Order                                    │
    │    └─► SSTORE happens AFTER external CALL                │
    │    └─► Violates checks-effects-interactions pattern      │
    │                                                          │
    │ 4. Slot 2 Dependency                                     │
    │    └─► Multiple functions read slot 2                   │
    │    └─► All see stale value during reentrancy            │
    │                                                          │
    │ 5. Public Access                                         │
    │    └─► Function callable by anyone with SuperPositions  │
    └─────────────────────────────────────────────────────────┘


IMPACT VISUALIZATION
═════════════════════

    Funds at Risk:
    
    Instadapp iETHv2 Vault
    ┌─────────────────────────────────────┐
    │ Total Value Locked: $63,101,608     │
    │ Underlying Asset: 20,343.67 stETH  │
    │                                     │
    │ ┌───────────────────────────────┐  │
    │ │ All funds vulnerable          │  │
    │ │ to reentrancy attack          │  │
    │ └───────────────────────────────┘  │
    └─────────────────────────────────────┘
              │
              │ Exploit via Superform
              │
              ▼
    ┌─────────────────────────────────────┐
    │ Origin receives:                  │
    │ - iETHv2 vault shares               │
    │ - Redeemed to stETH                 │
    │ - Up to entire vault TVL            │
    └─────────────────────────────────────┘
              │
              ▼
    ┌─────────────────────────────────────┐
    │ Instadapp users lose:               │
    │ - Their iETHv2 deposits             │
    │ - Access to funds                   │
    │ - Protocol becomes insolvent        │
    └─────────────────────────────────────┘


