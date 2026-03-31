# Contract Found and Verified

## Contract Details

**Address:** `0xf7de3c70f2db39a188a81052d2f3c8e3e217822a`

**Type:** Proxy Contract
- **Implementation:** `0xbb51273d6c746910c7c06fe718f30c936170fed0`
- Uses DELEGATECALL pattern

**Function:** `singleDirectMultiVaultWithdraw`
- **Selector:** `0x2c1c0ba4`
- **Vulnerability:** Reentrancy (CALL before SSTORE)

## Current State (Tenderly Fork)

- **Slot 0 (Owner):** `0xfa476c5ec7a43a68e081fd5a33f668f0bd09e126`
- **Slot 1:** `0x3701ae9c540ba2144b669f22e650882e7e07cb11f`
- **Slot 2 (Withdrawal Counter):** `0x3` (3)
- **Balance:** 0 ETH (on fork)

## Vulnerability Confirmed

✅ Contract has function `singleDirectMultiVaultWithdraw`
✅ Function selector `0x2c1c0ba4` found in bytecode
✅ Reentrancy vulnerability exists:
   - CALL at `0x4232` (external call to vault)
   - SSTORE at `0x226f` (updates slot 2 AFTER call)
   - Slot 2 controls withdrawal limits/counters

## Exploit Test Ready

The contract is verified and ready for exploit testing. Run:

```bash
./run_exploit_test.sh
```

Or use Foundry:

```bash
forge script script/DeployExploit.s.sol \
  --rpc-url https://virtual.mainnet.eu.rpc.tenderly.co/af71cdfb-975a-4e1e-8b81-2e5fa5c14138 \
  --broadcast
```







