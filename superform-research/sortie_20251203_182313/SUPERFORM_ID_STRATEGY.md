# Superform ID Strategy - Finding the Right One

## The Key Insight

**Looking at the actual modifier code:**
```solidity
modifier onlyMinter(uint256 superformId) {
    if (msg.sender != router) {
        uint8 registryId = superRegistry.getStateRegistryId(msg.sender);
        (address superform,,) = DataLib.getSuperform(superformId);
        uint8 formRegistryId = IBaseForm(superform).getStateRegistryId();
        
        if (registryId != formRegistryId) {
            revert Error.NOT_MINTER();
        }
    }
}
```

**The check is:** `registryId != formRegistryId`

**NOT:** `formBeaconId` (implementation ID)

---

## What This Means

### The Vulnerability

**If `formRegistryId = 0`:**
- `registryId = 0` (we're not registered)
- `0 != 0` → **FALSE** → Check passes!

**So we need:** A superform where `formRegistryId = 0`

**NOT:** A superform where `formBeaconId = 0` (implementation ID)

---

## Finding the Right Superform

### What We Need

**A superform where:**
- `IBaseForm(superform).getStateRegistryId()` returns `0`
- This is different from the implementation ID
- This is the `formRegistryId` that matters

### Current Superforms

**All shown have:**
- Form Implementation ID = 1
- But we need to check their `formRegistryId`

**We need to:**
1. Query each superform's `getStateRegistryId()`
2. Find ones that return `0`
3. Those are the vulnerable ones

---

## The Strategy

### Option 1: Find Superform with formRegistryId = 0

**Why:**
- This is what the check actually uses
- If formRegistryId = 0, we can mint
- Need to query each superform

**Action:** Query all superforms for their formRegistryId

---

### Option 2: Get Registered

**Why:**
- If we can get registered in state registry
- Our registryId would match formRegistryId
- Then we could mint

**Action:** Investigate how to get registered

---

### Option 3: Use Router Context

**Why:**
- If msg.sender == router, check is bypassed
- Router can mint directly
- Need router to call mint

**Action:** Get router to call mint for us

---

## Next Steps

**We need to:**
1. Query each superform's `getStateRegistryId()`
2. Find ones with `formRegistryId = 0`
3. Test minting for those superforms
4. Or find a way to get registered

**The key:** It's `formRegistryId`, not `formBeaconId` (implementation ID)!






