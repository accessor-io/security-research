# Execute Exploit on Tenderly

## Contract Found
- **Address:** `0xF7DE3c70F2db39a188A81052d2f3C8e3e217822a`
- **Function:** `singleDirectMultiVaultWithdraw` (selector `0x2c1c0ba4`)
- **Slot 2 (counter):** `0x3`

## Steps to Execute

### 1. Fund Account on Tenderly
The account `0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266` needs ETH. On Tenderly:
- Go to Tenderly dashboard
- Use "Set Balance" or transfer ETH to the account
- Or use a different account that has ETH

### 2. Deploy Malicious Vault
```bash
forge script script/DeployVault.s.sol:DeployVault \
  --rpc-url https://virtual.mainnet.eu.rpc.tenderly.co/af71cdfb-975a-4e1e-8b81-2e5fa5c14138 \
  --broadcast \
  --sender 0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266 \
  --unlocked
```

This will deploy the malicious vault contract.

### 3. Execute Exploit
Once vault is deployed, call `singleDirectMultiVaultWithdraw` with the malicious vault address.

The exploit will:
1. Contract calls malicious vault
2. Malicious vault reenters `singleDirectMultiVaultWithdraw`
3. Reentrant call sees stale slot 2 value (0x3)
4. Bypass withdrawal limits

## Current Status
- Malicious vault bytecode ready
- Deployment script ready
- Need to fund account or use funded account
- Need correct struct encoding for function call

## Next Steps
1. Fund account on Tenderly (or use existing funded account)
2. Deploy malicious vault
3. Construct proper function call with correct struct
4. Execute exploit transaction







