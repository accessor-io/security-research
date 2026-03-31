# How to Find the Contract Address

## The Problem
We need the contract address that has the `singleDirectMultiVaultWithdraw` function (selector `0x2c1c0ba4`).

## Methods to Find It

### Method 1: Check Tenderly Dashboard (Easiest)
1. Go to your Tenderly dashboard
2. Find the transaction that created this fork
3. Look at the transaction details:
   - **"To" address** = Contract address
   - **Transaction hash** = Can use with script below

### Method 2: Use Transaction Hash
If you have a transaction hash from Tenderly:

```bash
./check_tenderly_transaction.sh <TRANSACTION_HASH>
```

This will:
- Get the transaction receipt
- Extract the contract address
- Verify it has the function

### Method 3: Search Known Addresses
We know some related addresses. Try:

```bash
./find_contract_address.sh
```

This checks:
- `0xf7de3c70f2db39a188a81052d2f3c8e3e217822a` (Permission contract)
- `0xbb51273d6c746910c7c06fe718f30c936170fed0` (Implementation)
- `0x17a332dc7b40ae701485023b219e9d6f493a2514` (Permission contract)

### Method 4: Check Recent Transactions
If there are transactions in the fork:

```bash
TENDERLY_RPC="https://virtual.mainnet.eu.rpc.tenderly.co/af71cdfb-975a-4e1e-8b81-2e5fa5c14138"

# Get latest block
cast block latest --rpc-url "$TENDERLY_RPC"

# Get transaction from block
cast block <BLOCK_NUMBER> --rpc-url "$TENDERLY_RPC" | grep -A 5 "transactions"
```

### Method 5: Search by Function Selector
The contract bytecode should contain: `2c1c0ba4` (function selector without 0x)

You could:
1. Get a list of contracts from Tenderly
2. Check each one's bytecode for this selector
3. Find the match

## What We're Looking For

**Function:** `singleDirectMultiVaultWithdraw`
- **Selector:** `0x2c1c0ba4`
- **Signature:** `singleDirectMultiVaultWithdraw((uint256[],uint256[],uint256[],uint256[],(bytes,address,address,uint8,uint64,uint256)[],bytes,bool[],bool[],address,address,bytes))`

**Vulnerability:**
- CALL at `0x4232` (external call to vault)
- SSTORE at `0x226f` (updates slot 2 AFTER call)
- Reentrancy vulnerability

## Once You Have the Address

1. **Verify it:**
   ```bash
   ./find_and_test_contract.sh <CONTRACT_ADDRESS>
   ```

2. **Run exploit test:**
   ```bash
   ./tenderly_exploit_test.sh <CONTRACT_ADDRESS>
   ```

## Quick Check

If you think you have the address, verify it has the function:

```bash
CONTRACT="0x<YOUR_ADDRESS>"
FUNC_SELECTOR="0x2c1c0ba4"
TENDERLY_RPC="https://virtual.mainnet.eu.rpc.tenderly.co/af71cdfb-975a-4e1e-8b81-2e5fa5c14138"

# Check if contract has the function selector
cast code "$CONTRACT" --rpc-url "$TENDERLY_RPC" | grep -q "${FUNC_SELECTOR:2}" && echo "✓ Found!" || echo "✗ Not found"
```







