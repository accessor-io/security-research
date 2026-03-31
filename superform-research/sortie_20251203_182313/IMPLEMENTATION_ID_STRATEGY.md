# Implementation ID Strategy - Finding the Right Superform

## The Question

**Do we need a superform with non-zero implementation ID, or is ID 0 the right one?**

---

## Understanding Implementation ID 0

### Why ID 0 Should Work

**The vulnerability:**
```solidity
modifier onlyMinter(uint256 superformId) {
    if (msg.sender != router) {
        uint256 formBeaconId = superformId >> 224; // Extract implementation ID
        uint256 registryId = superRegistry.getStateRegistryId(msg.sender); // Returns 0 for non-registered
        
        if (registryId != formBeaconId) { // If formBeaconId is 0, then 0 != 0 is false
            revert Error.NOT_MINTER();
        }
    }
}
```

**If formBeaconId = 0:**
- `formBeaconId = 0` (from superformId >> 224)
- `registryId = 0` (for addresses not in registry)
- `0 != 0` → **FALSE** → Check passes!

**ID 0 is GOOD for us - it should allow minting!**

---

## Why ID 0 Might Not Be Working

### Possible Reasons

**1. Vulnerability Was Patched**
- Added check: `if (registryId == 0) revert()`
- Blocks the ID 0 exploit
- Need to inspect bytecode

**2. Additional Checks After Permission**
- Permission check passes (0 == 0)
- But other checks fail
- Need to see what those checks are

**3. Superform State Requirements**
- Superform must be active
- Superform must be initialized
- Other state requirements

**4. Different Modifier Implementation**
- Actual bytecode might differ
- Need to inspect deployed code

---

## Alternative: Non-Zero Implementation ID

### If We Can Get Registered

**For non-zero implementation ID:**
- `formBeaconId = X` (non-zero)
- `registryId = 0` (we're not registered)
- `0 != X` → **TRUE** → Check fails

**To make it work:**
- We'd need to get registered in the state registry
- Our `registryId` would match `formBeaconId`
- Then we could mint

**But:** Getting registered might be harder than using ID 0

---

## The Real Question

**Do we need:**
1. **A different superform ID with ID 0?** (same vulnerability, different superform)
2. **A superform with non-zero ID where we can get registered?** (different approach)
3. **To fix why ID 0 isn't working?** (investigate the block)

---

## Strategy Options

### Option 1: Find Other ID 0 Superforms

**Why:**
- Our current superform ID has ID 0 but mint fails
- Maybe other ID 0 superforms work
- Different superform might have different checks

**Action:** Find all superforms, filter for ID 0, test each

---

### Option 2: Get Registered for Non-Zero ID

**Why:**
- If we can get registered in state registry
- Our registryId would match formBeaconId
- Then we could mint

**Action:** Investigate how to get registered

---

### Option 3: Investigate Why ID 0 Fails

**Why:**
- ID 0 should work according to vulnerability
- Something is blocking it
- Need to find the block

**Action:** Inspect SuperPositions bytecode for onlyMinter

---

## Recommendation

**ID 0 is the right approach** - it should work according to the vulnerability.

**The issue:** Something is blocking it (patch, additional checks, or state requirements).

**Next steps:**
1. Find other ID 0 superforms (maybe they work)
2. Investigate why ID 0 fails (inspect bytecode)
3. Check if we can get registered (for non-zero IDs)

**But ID 0 is still the easiest path if we can make it work!**






