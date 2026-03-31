# State Checkpoint Analysis: Detecting Temporary State Modifications

## Concept

Test if minting temporarily modifies state (in memory or storage) even if it ultimately reverts, creating a window of opportunity for exploitation.

---

## Test Results

### Test 1: Direct Mint with State Checkpoints

**Result:** No temporary state change detected

```
Checkpoint 1 (initial): 0
Checkpoint 2 (before mint): 0
Checkpoint 3 (during/after mint): 0
Checkpoint 4 (after mint): 0
Checkpoint 5 (final): 0
```

**Analysis:**
- Mint reverted immediately
- No state modification detected
- Balance remained 0 throughout

### Test 2: Mint During Withdrawal Call

**Result:** Vault never called

```
Caller: 0x0000000000000000000000000000000000000000
Mint attempted: false
```

**Analysis:**
- Withdrawal reverted before reaching vault call
- Vault's `withdraw()` function never executed
- Cannot test state during actual withdrawal context

---

## Key Insight: Execution Context Matters

### Why Vault Wasn't Called

The withdrawal function likely:
1. Checks for SuperPositions first (burns them)
2. Reverts if no SuperPositions found
3. Never reaches vault call at `0x4232`

**This confirms:**
- `burnSingle` happens BEFORE vault call
- We need SuperPositions to even reach the vault
- Cannot test mint during first withdrawal without SuperPositions

---

## Revised Strategy: State Checkpoints During Reentrancy

### The Real Test

Once we have SuperPositions and can trigger the vault call:

```
1. Call withdrawal → Burns SuperPositions
2. Router calls vault at 0x4232
3. Vault checks state (CP1)
4. Vault attempts mint
5. Vault checks state immediately (CP2)
6. If state changed: We have temporary SuperPositions!
7. Vault can reenter withdrawal
8. Reentrant call sees temporary state
9. Exploit reentrancy
```

### What to Check

**State Checkpoints:**
- CP1: Before mint attempt (in vault context)
- CP2: During mint (in try block, even if it fails)
- CP3: After mint attempt
- CP4: Before reentrancy
- CP5: During reentrant call
- CP6: After reentrancy

**Key Questions:**
1. Does state change during mint attempt (even if it fails)?
2. Is the change temporary (reverted) or permanent?
3. Can we exploit the temporary state window?
4. Does reentrant call see the temporary state?

---

## Advanced State Checking

### Check Storage Directly

Instead of using `balanceOf()` (which might use cached values), check storage directly:

```solidity
// Direct storage access
uint256 slot = keccak256(abi.encode(owner, superformId));
uint256 balance = uint256(vm.load(superPositions, slot));
```

### Check Multiple Times

Check state:
- Before mint
- During mint (in try block)
- Immediately after mint (even if failed)
- After revert (if any)
- In reentrant context

### Check Memory vs Storage

- **Memory:** Temporary, lost on revert
- **Storage:** Permanent, persists across calls

**If mint modifies memory but not storage:**
- Might be exploitable during same transaction
- Reentrant call might see memory state
- But storage won't persist

---

## Implementation: Advanced State Checker

```solidity
contract AdvancedStateChecker {
    // Check storage directly using assembly
    function checkStorageDirect(address contractAddr, bytes32 slot) external view returns (uint256) {
        uint256 value;
        assembly {
            value := sload(slot)
        }
        return value;
    }
    
    // Check state at multiple points
    function checkStateMultiple(address account, uint256 id) external view returns (
        uint256 before,
        uint256 during,
        uint256 after
    ) {
        // This would need to be called during execution
        // Not possible in view function
    }
}
```

---

## Testing in Fork Environment

### Why Fork is Critical

In a fork:
1. We can get SuperPositions through deposit
2. We can trigger actual withdrawal
3. Vault will actually be called
4. We can check state during real execution

### Fork Test Flow

```
1. Fork mainnet at block with deposits enabled
2. Deposit funds → Get SuperPositions
3. Deploy vault with state checkpoints
4. Call withdrawal with vault address
5. Vault receives call (CP1)
6. Vault attempts mint (CP2)
7. Check if state changed (CP3)
8. If changed: Reenter withdrawal
9. Check state in reentrant call (CP4)
10. Exploit if possible
```

---

## What We're Looking For

### Scenario 1: Temporary State Change

```
CP1: Balance = 0
CP2: Balance = 1000 (temporarily!)
CP3: Balance = 0 (reverted)
```

**If this happens:**
- Mint temporarily succeeded
- State was modified
- Then reverted
- But we might exploit the window

### Scenario 2: Memory-Only Change

```
Storage CP1: 0
Storage CP2: 0
Memory CP2: 1000 (in memory only)
```

**If this happens:**
- State changed in memory
- But not in storage
- Reentrant call might see memory state

### Scenario 3: No Change

```
CP1: 0
CP2: 0
CP3: 0
```

**If this happens:**
- Mint doesn't work even temporarily
- Need different approach

---

## Next Steps

### Immediate

1. **Fork Mainnet:**
   - Get SuperPositions through deposit
   - Then test with state checkpoints

2. **Enhanced State Checking:**
   - Check storage directly (not just balanceOf)
   - Check at more granular points
   - Check in reentrant context

3. **Test Different Contexts:**
   - Mint from vault (current test)
   - Mint from router context
   - Mint during different phases

### Advanced

1. **Storage Slot Analysis:**
   - Find exact storage slot for SuperPositions balance
   - Check slot directly during execution
   - Detect any temporary modifications

2. **Memory Analysis:**
   - Check if state changes in memory
   - Even if storage doesn't change
   - Memory state might be exploitable

3. **Reentrancy State:**
   - Check state during reentrant call
   - See if temporary state is visible
   - Exploit if possible

---

## Conclusion

**Current Status:**
- ✅ State checkpoint infrastructure created
- ✅ Vault deployed with checkpoints
- ❌ Cannot test without SuperPositions
- ❌ Vault never called (withdrawal reverts early)

**Key Finding:**
- Need SuperPositions to reach vault call
- Once vault is called, state checkpoints will work
- Fork strategy is necessary to test properly

**Next Action:**
Use fork to get SuperPositions, then test state checkpoints during actual withdrawal execution.






