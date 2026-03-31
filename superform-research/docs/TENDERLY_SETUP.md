# Tenderly Fork Setup Guide

## Quick Setup

1. **Create new Tenderly fork:**
   - Go to https://dashboard.tenderly.co
   - Create a new fork
   - Copy the RPC URL

2. **Run setup script:**
   ```bash
   ./setup_new_tenderly.sh <NEW_TENDERLY_RPC_URL>
   ```

3. **Or manually:**

   a. **Fund authorized account:**
   ```bash
   cast send --rpc-url <NEW_RPC_URL> --unlocked --value 1ether 0xC417496D46eD390514cEABE2297ec6d65Df214a4
   ```
   Or fund from Tenderly dashboard.

   b. **Deploy malicious vault:**
   ```bash
   forge script script/DeployVaultFixed.s.sol:DeployVaultFixed \
       --rpc-url <NEW_RPC_URL> \
       --broadcast \
       --sender 0xC417496D46eD390514cEABE2297ec6d65Df214a4 \
       --unlocked \
       --skip-simulation
   ```

   c. **Get vault address:**
   ```bash
   jq -r '.transactions[0].contractAddress' broadcast/DeployVaultFixed.s.sol/*/run-latest.json
   ```

4. **Update scripts with:**
   - New RPC URL
   - New MALICIOUS_VAULT address

## Known Addresses (Mainnet)

- **Target Router:** `0xF7DE3c70F2db39a188A81052d2f3C8e3e217822a`
- **SuperRegistry:** `0x17A332dC7B40aE701485023b219E9D6f493a2514`
- **SuperformFactory:** `0xD85ec15A9F814D6173bF1a89273bFB3964aAdaEC`
- **Authorized Account:** `0xC417496D46eD390514cEABE2297ec6d65Df214a4`
- **USDC:** `0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48`
- **Valid Superform:** `0xeF101508bf4DC6CF0f0a0C135f39a41faB4E4389`
- **Valid SuperformId:** `6277101736751488202320413448177351359564071351542378021769`

## Scripts to Update

Update the RPC URL in:
- `script/DeployVaultFixed.s.sol`
- `script/DepositWithValidSuperform.s.sol`
- `script/DepositThenExploit.s.sol`
- `script/ExecuteExploitFromSource.s.sol`
- `script/QuerySuperforms.s.sol`

Update MALICIOUS_VAULT constant after deployment.






