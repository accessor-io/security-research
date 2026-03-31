# Form Registry ID vs Implementation ID - Clarification

## The Confusion

**You asked:** "Do I need to find a new ID that is more than zero state?"

**The answer:** It's not about the implementation ID - it's about the **formRegistryId**!

---

## The Actual Check

**Looking at the modifier:**
```solidity
modifier onlyMinter(uint256 superformId) {
    if (msg.sender != router) {
        uint8 registryId = superRegistry.getStateRegistryId(msg.sender); // Returns 0 for us
        (address superform,,) = DataLib.getSuperform(superformId);
        uint8 formRegistryId = IBaseForm(superform).getStateRegistryId(); // From superform contract
        
        if (registryId != formRegistryId) { // This is the check!
            revert Error.NOT_MINTER();
        }
    }
}
```

**The check is:** `registryId != formRegistryId`

**NOT:** `registryId != formBeaconId` (implementation ID)

---

## What We Need

### For Permission Bypass

**We need:** A superform where `formRegistryId = 0`

**Why:**
- `registryId = 0` (we're not registered)
- `formRegistryId = 0` (from superform)
- `0 != 0` → **FALSE** → Check passes!

**This is different from:**
- Form Implementation ID (formBeaconId) - this is in the superformId
- Form Registry ID (formRegistryId) - this comes from the superform contract

---

## The Strategy

### Option 1: Find Superform with formRegistryId = 0

**Why:**
- This is what the check actually uses
- If formRegistryId = 0, we can mint
- Need to query each superform's `getStateRegistryId()`

**Action:** Query all superforms, find ones with formRegistryId = 0

---

### Option 2: Get Registered

**Why:**
- If we can get registered in state registry
- Our registryId would match formRegistryId
- Then we could mint for any superform

**Action:** Investigate how to get registered

---

### Option 3: Use Our Known Superform

**Why:**
- We know it has implementation ID 0
- But need to check its formRegistryId
- If formRegistryId = 0, it should work

**Action:** Query our known superform's getStateRegistryId()

---

## Next Steps

**We need to:**
1. Query each superform's `getStateRegistryId()` method
2. Find ones that return `0`
3. Those are the vulnerable ones
4. Try minting for those superforms

**The key:** It's `formRegistryId` (from superform contract), not `formBeaconId` (implementation ID in superformId)!






