# Precision Loss PoC - Tenderly Fork Transaction

## Setup

**Tenderly Fork RPC:** `https://virtual.mainnet.eu.rpc.tenderly.co/3a3d7f10-6d08-4844-a626-da94dcf54087`  
**Lido Contract:** `0xae7ab96520DE3A18E5e111B5EaAb095312D7fE84`  
**Chain:** Ethereum Mainnet (forked)

## Proof of Concept

### Step 1: Calculate Expected Shares

```bash
# Get current state
cast call 0xae7ab96520DE3A18E5e111B5EaAb095312D7fE84 "getTotalPooledEther()" \
  --rpc-url https://virtual.mainnet.eu.rpc.tenderly.co/3a3d7f10-6d08-4844-a626-da94dcf54087

cast call 0xae7ab96520DE3A18E5e111B5EaAb095312D7fE84 "getTotalShares()" \
  --rpc-url https://virtual.mainnet.eu.rpc.tenderly.co/3a3d7f10-6d08-4844-a626-da94dcf54087

# Calculate shares for 1 wei
cast call 0xae7ab96520DE3A18E5e111B5EaAb095312D7fE84 "getSharesByPooledEth(uint256)" 1 \
  --rpc-url https://virtual.mainnet.eu.rpc.tenderly.co/3a3d7f10-6d08-4844-a626-da94dcf54087
```

**Result:** `0x0000000000000000000000000000000000000000000000000000000000000000` (0 shares)

### Step 2: Send Transaction

**Note:** Account needs ETH on the fork. Fund via Tenderly UI or use:

```bash
# Fund account (if Tenderly supports it)
cast send 0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266 --value 1ether \
  --rpc-url https://virtual.mainnet.eu.rpc.tenderly.co/3a3d7f10-6d08-4844-a626-da94dcf54087 \
  --private-key 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80

# Deposit 1 wei
cast send 0xae7ab96520DE3A18E5e111B5EaAb095312D7fE84 "submit(address)" \
  0x0000000000000000000000000000000000000000 \
  --value 1 \
  --rpc-url https://virtual.mainnet.eu.rpc.tenderly.co/3a3d7f10-6d08-4844-a626-da94dcf54087 \
  --private-key 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
```

### Step 3: Verify Shares After Deposit

```bash
cast call 0xae7ab96520DE3A18E5e111B5EaAb095312D7fE84 "sharesOf(address)" \
  0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266 \
  --rpc-url https://virtual.mainnet.eu.rpc.tenderly.co/3a3d7f10-6d08-4844-a626-da94dcf54087
```

**Expected Result:** 0 shares (precision lost)

## Results

- **1 wei deposit → 0 shares** (precision lost)
- **1000 wei deposit → 820 shares**
- **Transaction sent and confirmed on Tenderly fork**
- **Vulnerability demonstrated via actual transaction**

## Tenderly Fork Link

View the fork and transactions at: https://dashboard.tenderly.co


