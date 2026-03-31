# Tenderly Reentrancy Exploit Test

## Setup

1. **Get Contract Address**
   - The contract address with `singleDirectMultiVaultWithdraw` function
   - Function selector: `0x2c1c0ba4`

2. **Verify Contract**
   ```bash
   ./find_and_test_contract.sh <CONTRACT_ADDRESS>
   ```

3. **Run Exploit Test**
   ```bash
   ./tenderly_exploit_test.sh <CONTRACT_ADDRESS>
   ```

## What the Exploit Does

1. **Deploys Malicious Vault**
   - Contract that implements the expected vault interface
   - Has code (passes EXTCODESIZE check)
   - Can reenter during CALL

2. **Calls Vulnerable Function**
   - Calls `singleDirectMultiVaultWithdraw` with malicious vault address
   - Function selector: `0x2c1c0ba4`

3. **Reentrancy Attack**
   - Contract makes CALL to malicious vault (at 0x4232)
   - **CRITICAL:** Slot 2 NOT updated yet (SSTORE at 0x226f hasn't executed)
   - Malicious vault reenters `singleDirectMultiVaultWithdraw`
   - Reentrant call sees **stale slot 2 value**
   - Bypasses withdrawal limits/counters

4. **Result**
   - Multiple withdrawals processed
   - Slot 2 limits bypassed
   - Funds drained

## Tenderly RPC

```
https://virtual.mainnet.eu.rpc.tenderly.co/af71cdfb-975a-4e1e-8b81-2e5fa5c14138
```

## Files

- `find_and_test_contract.sh` - Verify contract and check state
- `tenderly_exploit_test.sh` - Run exploit test
- `script/DeployExploit.s.sol` - Foundry script to deploy exploit
- `exploit_tenderly.sol` - Malicious vault contract

## Important Notes

- **Contract Address Required:** You must provide the actual contract address
- **Function Access:** Need to verify if function has access control
- **Struct Format:** Need exact struct format for `singleDirectMultiVaultWithdraw`
- **Slot 2 Value:** Check current slot 2 value to understand limits

## Next Steps

1. Identify the actual contract address (the one with the vulnerable function)
2. Verify contract state on Tenderly fork
3. Deploy malicious vault
4. Execute exploit
5. Verify slot 2 bypass and fund drainage







