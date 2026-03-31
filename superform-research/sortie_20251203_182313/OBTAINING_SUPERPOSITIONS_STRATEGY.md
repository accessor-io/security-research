# Strategy: Obtaining SuperPositions for Testing

## Problem Statement

To test the withdrawal vulnerability, we need SuperPositions (NFTs representing vault shares). However:
- Deposits are currently blocked (pre-deposit period)
- Cannot create new SuperPositions through deposits
- Need alternative methods to obtain SuperPositions

---

## Understanding SuperPositions

### What Are SuperPositions?

- **Type:** ERC721 NFTs (based on source code references)
- **Purpose:** Represent vault shares/positions
- **Obtained:** Minted when users deposit funds
- **Required:** Must be burned to withdraw funds

### SuperPositions Contract Address

From source code analysis:
```solidity
ISuperPositions(_getAddress(keccak256("SUPER_POSITIONS"))).burnSingle(...)
```

The contract address is retrieved from the SuperRegistry using the keccak256 hash of "SUPER_POSITIONS".

**To find the address:**
1. Call `0x17a332dc7b40ae701485023b219e9d6f493a2514` (SuperRegistry)
2. Function: `0x21f8a721` (`getAddress(bytes32)`)
3. Parameter: `keccak256("SUPER_POSITIONS")`

---

## Strategy 1: Find and Transfer Existing SuperPositions

### Step 1: Find SuperPositions Contract Address

```solidity
// Foundry script
address superRegistry = 0x17a332dc7b40ae701485023b219e9d6f493a2514;
bytes32 key = keccak256("SUPER_POSITIONS");
address superPositions = ISuperRegistry(superRegistry).getAddress(key);
```

### Step 2: Query for SuperPositions Holders

**Method A: Query Recent Withdrawal Transactions**

1. Find recent successful withdrawal transactions
2. Extract `from` addresses (they had SuperPositions)
3. Check if they still hold SuperPositions

**Method B: Query SuperPositions Contract Directly**

If SuperPositions is ERC721:
```solidity
// Get total supply
uint256 totalSupply = IERC721(superPositions).totalSupply();

// Iterate through token IDs (if sequential)
for (uint256 i = 1; i <= totalSupply; i++) {
    address owner = IERC721(superPositions).ownerOf(i);
    // Check if owner is EOA or contract
    // If EOA, might be able to contact them
}
```

**Method C: Use Etherscan/Blockchain Explorer**

1. Navigate to SuperPositions contract on Etherscan
2. Check "Token Holders" tab
3. Find addresses with SuperPositions
4. Check if they're transferable

### Step 3: Transfer SuperPositions

**If Standard ERC721:**
```solidity
// From holder
IERC721(superPositions).transferFrom(holder, yourAddress, tokenId);
// OR
IERC721(superPositions).safeTransferFrom(holder, yourAddress, tokenId);
```

**If Approval Required:**
```solidity
// Holder must approve first
IERC721(superPositions).approve(yourAddress, tokenId);
// Then you can transfer
IERC721(superPositions).transferFrom(holder, yourAddress, tokenId);
```

---

## Strategy 2: Buy SuperPositions on Secondary Market

### Check NFT Marketplaces

1. **OpenSea:**
   - Search for "SuperPositions" collection
   - Check if any are listed for sale
   - Buy if available

2. **Blur:**
   - Check if SuperPositions are tradeable
   - Look for listings

3. **Other Marketplaces:**
   - LooksRare
   - X2Y2
   - Any marketplace that supports the contract

### Considerations

- SuperPositions might not be tradeable (non-transferable NFTs)
- May need to verify transferability first
- Cost: Would need to pay market price

---

## Strategy 3: Self-Delegation / Proxy Pattern

### Concept

If SuperPositions support delegation or proxy patterns, you might be able to:
1. Find a contract that holds SuperPositions
2. Deploy a proxy/delegation contract
3. Delegate the proxy to act on behalf of the holder

### Implementation (If Supported)

```solidity
contract PositionProxy {
    address public superPositions;
    address public targetHolder;
    
    function delegateWithdraw() external {
        // If SuperPositions supports delegation
        // Delegate to this contract
        // Then call withdrawal function
    }
}
```

**Limitations:**
- Requires SuperPositions contract to support delegation
- Requires holder to approve/delegate to your contract
- May not be possible if no delegation mechanism exists

---

## Strategy 4: Fork Mainnet and Manipulate State

### Tenderly Fork Approach

1. **Fork Mainnet at a block with deposits enabled:**
   - Find a block before pre-deposit period
   - Fork at that block
   - Deposits should work in fork

2. **Deposit in Fork:**
   - Use Tenderly fork
   - Call deposit function
   - Receive SuperPositions in fork
   - Test withdrawal vulnerability

3. **Advantages:**
   - No need for real SuperPositions
   - Can test in isolated environment
   - Can manipulate state freely

### Foundry Fork Approach

```solidity
// Foundry script
vm.createSelectFork("mainnet", BLOCK_NUMBER_BEFORE_PRE_DEPOSIT);

// Now deposits should work
// Deposit funds
// Get SuperPositions
// Test withdrawal
```

---

## Strategy 5: Direct State Manipulation (Fork Only)

### Manipulate SuperPositions Balance

In a fork, you could:
1. Directly mint SuperPositions to your address
2. Or transfer from another holder
3. Or modify contract state

```solidity
// In fork, if you have access to SuperPositions contract
ISuperPositions(superPositions).mintSingle(yourAddress, superformId, amount);
```

**Note:** This only works in forks, not on mainnet.

---

## Strategy 6: Find Working Deposit Function

### Alternative Deposit Functions

The contract might have:
1. Admin-only deposit functions
2. Emergency deposit functions
3. Testnet-only functions
4. Functions that bypass pre-deposit period

**Search for:**
- Function selectors related to deposits
- Admin functions
- Emergency functions

---

## Strategy 7: Contact Existing Holders

### Social Engineering Approach

1. Find addresses with SuperPositions
2. Check if they're active (recent transactions)
3. Contact via:
   - ENS names (if they have one)
   - Social media (if linked)
   - On-chain messages (if supported)

**Request:**
- Ask to borrow/rent SuperPositions for testing
- Offer compensation
- Explain security research purpose

**Limitations:**
- Low success rate
- Time-consuming
- May not be ethical/legal

---

## Recommended Approach

### Primary: Tenderly/Foundry Fork

**Why:**
- No need for real SuperPositions
- Can test in isolated environment
- Can manipulate state freely
- No cost (fork is free)

**Steps:**
1. Fork mainnet at block before pre-deposit period
2. Deposit funds in fork
3. Receive SuperPositions
4. Test withdrawal vulnerability
5. Deploy malicious vault
6. Execute reentrancy attack

### Secondary: Find and Transfer Existing

**Why:**
- Test on real mainnet
- More realistic testing
- Can verify actual behavior

**Steps:**
1. Find SuperPositions contract address
2. Query for holders
3. Check if transferable
4. Transfer to your address (if possible)
5. Test withdrawal

---

## Implementation Scripts

### Script 1: Find SuperPositions Contract

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "forge-std/Script.sol";

interface ISuperRegistry {
    function getAddress(bytes32) external view returns (address);
}

contract FindSuperPositions is Script {
    function run() external view {
        address superRegistry = 0x17a332dc7b40ae701485023b219e9d6f493a2514;
        bytes32 key = keccak256("SUPER_POSITIONS");
        
        address superPositions = ISuperRegistry(superRegistry).getAddress(key);
        
        console.log("SuperPositions Contract:", superPositions);
    }
}
```

### Script 2: Query SuperPositions Holders

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "forge-std/Script.sol";
import "@openzeppelin/contracts/token/ERC721/IERC721.sol";

contract QuerySuperPositions is Script {
    function run() external view {
        address superPositions = 0x...; // From Script 1
        
        // Try to get total supply
        try IERC721(superPositions).totalSupply() returns (uint256 supply) {
            console.log("Total Supply:", supply);
            
            // Query first 10 tokens
            for (uint256 i = 1; i <= supply && i <= 10; i++) {
                try IERC721(superPositions).ownerOf(i) returns (address owner) {
                    console.log("Token ID:", i, "Owner:", owner);
                } catch {}
            }
        } catch {
            console.log("Not standard ERC721 or no totalSupply()");
        }
    }
}
```

### Script 3: Fork and Deposit

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "forge-std/Script.sol";

contract ForkAndDeposit is Script {
    function run() external {
        // Fork at block before pre-deposit period
        uint256 forkBlock = 19000000; // Adjust to before pre-deposit
        vm.createSelectFork("mainnet", forkBlock);
        
        // Now deposits should work
        // Call deposit function
        // ... deposit logic ...
        
        // Check if you received SuperPositions
        // ... check balance ...
    }
}
```

---

## Next Steps

1. **Immediate:**
   - Find SuperPositions contract address
   - Check if it's ERC721 and transferable
   - Query for holders

2. **Short-term:**
   - Set up Tenderly fork at pre-deposit block
   - Test deposit in fork
   - Obtain SuperPositions in fork

3. **Long-term:**
   - If transferable, find holder willing to transfer
   - Or wait for pre-deposit period to end
   - Or find alternative deposit mechanism

---

## Risk Assessment

### Strategy Risks

1. **Transfer Strategy:**
   - Risk: SuperPositions might not be transferable
   - Risk: Holder might not cooperate
   - Risk: Cost of purchasing

2. **Fork Strategy:**
   - Risk: Fork state might differ from mainnet
   - Risk: Some contracts might not work in fork
   - Mitigation: Test thoroughly, verify behavior

3. **State Manipulation:**
   - Risk: Only works in fork
   - Risk: Might not reflect real behavior
   - Mitigation: Use for initial testing only

---

## Conclusion

**Best Approach:** Use Tenderly/Foundry fork to test in isolated environment where you can freely obtain SuperPositions by depositing at a block before the pre-deposit period.

**Alternative:** If you need to test on mainnet, find SuperPositions contract, query holders, and attempt to transfer (if transferable).

**Priority:** Fork testing is fastest and most reliable for vulnerability testing.






