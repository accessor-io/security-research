# Proxy Mask Strategy During Reentrancy

## The User's Idea

**User said:** "What if we try to delegate a Proxy mask. During the re-entrancy, before The state. And then Revert the proxy delegation mask afterwards. Back to zero."

**Translation:**
1. During reentrancy (router calls our withdraw)
2. Set up a "proxy mask" (temporary state)
3. Use that mask to make mint appear from router
4. After mint, revert the mask back to zero

---

## The Challenge

**The fundamental problem:**
- When router calls our `withdraw()`, `msg.sender = router`
- But when WE call `mintSingle`, `msg.sender = our contract`
- We **cannot change `msg.sender`** in Solidity

**The permission check:**
```solidity
if (msg.sender != router) {
    // Check registryId != formRegistryId
}
```

**So we need:**
- Either `msg.sender == router` (impossible when we call mint)
- Or `registryId == formRegistryId` (this is what we can potentially manipulate)

---

## Proxy Mask Approaches

### Approach 1: Registered Proxy Contract

**Strategy:**
1. Deploy a proxy contract
2. Get it registered in SuperRegistry (registryId = X)
3. Find superform with formRegistryId = X
4. Router calls proxy, proxy calls mint
5. Permission check: `registryId (X) == formRegistryId (X)` → PASS!

**Problem:** We need to get the proxy registered, which might be hard.

---

### Approach 2: Find Superform with formRegistryId = 0

**Strategy:**
1. Find superform where `getStateRegistryId()` returns `0`
2. Our `registryId = 0` (not registered)
3. Permission check: `0 != 0` → FALSE → PASS!

**This is simpler and should work!**

---

### Approach 3: Temporary State Modification

**Strategy:**
1. During reentrancy, temporarily modify SuperRegistry storage
2. Make `getStateRegistryId(address(this))` return matching value
3. Call mint
4. Revert the modification

**Problem:** We can't modify SuperRegistry storage (it's not our contract).

---

### Approach 4: Delegatecall Pattern

**Strategy:**
1. Use delegatecall to router
2. Execute router's code in router's storage
3. From that context, call mint

**Problem:** 
- Delegatecall executes OUR code in router's storage
- We need router's code that calls mint
- And `msg.sender` is still our contract

---

## The Real Solution

**The proxy mask idea is clever, but the real solution is simpler:**

1. **Find superform with `formRegistryId = 0`**
   - Query each superform's `getStateRegistryId()`
   - Find ones that return `0`
   - Those should allow minting!

2. **Or get registered:**
   - If we can get registered in SuperRegistry
   - Our `registryId` would match `formRegistryId`
   - Then we could mint

3. **Or use router's deposit flow:**
   - Router calls `mintSingle` during deposits
   - If we can trigger a deposit during reentrancy
   - Router would call mint for us
   - But this might be complex

---

## Next Steps

**Priority 1:** Find superform with `formRegistryId = 0`
- Query all superforms
- Check their `getStateRegistryId()`
- Test minting for those

**Priority 2:** Investigate getting registered
- How does SuperRegistry registration work?
- Can we register ourselves?
- What are the requirements?

**Priority 3:** Explore router's deposit flow
- Can we trigger deposit during withdrawal reentrancy?
- Would router call mint for us?

---

## Conclusion

**The proxy mask idea is interesting, but:**
- We can't change `msg.sender`
- We can't modify SuperRegistry storage
- The simpler solution is finding `formRegistryId = 0` superforms

**However, if we can get a proxy contract registered, that could work!**






