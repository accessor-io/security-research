# Setting Up a New Tenderly Fork

## Quick Start

1. **Create new Tenderly fork:**
   - Go to https://dashboard.tenderly.co
   - Click "Create Fork"
   - Select "Ethereum Mainnet"
   - Copy the RPC URL

2. **Update configuration:**
   ```bash
   # Edit tenderly_config.sh and update TENDERLY_RPC_URL
   nano tenderly_config.sh
   # Or use your preferred editor
   ```

3. **Run setup:**
   ```bash
   source tenderly_config.sh
   ./quick_setup.sh
   ```

4. **Update MALICIOUS_VAULT address:**
   ```bash
   # After deployment, update tenderly_config.sh with the new vault address
   # Then source it again
   source tenderly_config.sh
   ```

5. **Run deposit/exploit:**
   ```bash
   # Make sure tenderly_config.sh is sourced
   source tenderly_config.sh
   
   # Deposit to get SuperPositions
   forge script script/DepositWithValidSuperform.s.sol:DepositWithValidSuperform \
       --rpc-url "$TENDERLY_RPC_URL" \
       --broadcast \
       --sender "$AUTHORIZED" \
       --unlocked \
       --skip-simulation
   
   # Then run exploit
   # (Update script with new MALICIOUS_VAULT address first)
   ```

## Manual Steps

If you prefer to do it manually:

1. **Fund account:**
   - Use Tenderly dashboard to fund `0xC417496D46eD390514cEABE2297ec6d65Df214a4` with 1 ETH
   - Or use: `cast send --rpc-url <RPC> --unlocked --value 1ether 0xC417496D46eD390514cEABE2297ec6d65Df214a4`

2. **Deploy vault:**
   ```bash
   forge script script/DeployVaultFixed.s.sol:DeployVaultFixed \
       --rpc-url <NEW_RPC_URL> \
       --broadcast \
       --sender 0xC417496D46eD390514cEABE2297ec6d65Df214a4 \
       --unlocked \
       --skip-simulation
   ```

3. **Get vault address:**
   ```bash
   jq -r '.transactions[0].contractAddress' broadcast/DeployVaultFixed.s.sol/*/run-latest.json
   ```

4. **Update scripts:**
   - Update `MALICIOUS_VAULT` constant in all exploit scripts
   - Update RPC URL in all scripts (or use environment variable)

## Important Addresses

All these are mainnet addresses (same across forks):

- **Target Router:** `0xF7DE3c70F2db39a188A81052d2f3C8e3e217822a`
- **SuperRegistry:** `0x17A332dC7B40aE701485023b219E9D6f493a2514`
- **SuperformFactory:** `0xD85ec15A9F814D6173bF1a89273bFB3964aAdaEC`
- **Authorized Account:** `0xC417496D46eD390514cEABE2297ec6d65Df214a4`
- **USDC:** `0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48`
- **Valid Superform:** `0xeF101508bf4DC6CF0f0a0C135f39a41faB4E4389`
- **Valid SuperformId:** `6277101736751488202320413448177351359564071351542378021769`

## Notes

- The malicious vault address will be different on each new fork
- All other addresses are mainnet addresses and stay the same
- Make sure to fund the authorized account with ETH for gas
- The account should also have USDC for deposits (1000 USDC = 1000000000)






