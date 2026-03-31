# Vault Address Source Analysis

## Function Signature
`singleDirectMultiVaultWithdraw(((uint256[],uint256[],uint256[],uint256[],(bytes,address,address,uint8,uint64,uint256)[],bytes,bool[],bool[],address,address,bytes)))`

## Address Fields in Struct
The function takes a struct containing:
1. **Array of structs:** `(bytes,address,address,uint8,uint64,uint256)[]`
   - Each struct has 2 address fields
2. **Two standalone addresses** at the end of the struct

## Vault Address Usage
- At `0x420e`: `DUP6` is used as the vault address
- This means the 6th item on the stack when helper function is called
- Address is masked: `PUSH1 0x1, PUSH1 0x1, PUSH1 0xa0, SHL, SUB, AND` (standard address validation)

## Validation Checks
- **EXTCODESIZE check** at `0x43c3` (after CALL)
  - Validates that the called address has code
  - Reverts with `AddressEmptyCode(address)` if no code
- **Return data validation** at `0x43ae`
  - Checks return data size
  - Validates return data format

## Critical Finding
**NO WHITELIST CHECK FOUND:**
- No storage lookup for vault whitelist
- No comparison against hardcoded addresses
- No permission check for vault address
- Address appears to come directly from function parameters

## Exploitation Feasibility
**HIGH - Vault address appears to be USER-CONTROLLED**

1. Origin can specify any vault address in function parameters
2. Only validation is EXTCODESIZE (address must have code)
3. Origin can deploy malicious contract with code
4. Malicious vault can reenter during CALL at 0x4232
5. Reentrant call sees stale slot 2 value

## Attack Vector
1. Deploy malicious vault contract (implements expected interface)
2. Call `singleDirectMultiVaultWithdraw` with malicious vault address
3. Contract validates address has code (EXTCODESIZE check passes)
4. Contract makes CALL to malicious vault
5. Malicious vault reenters `singleDirectMultiVaultWithdraw`
6. Reentrant call sees stale slot 2 value
7. Bypass protections and drain funds

## Recommendation
**CRITICAL:** Verify if vault addresses are whitelisted or if there are additional access controls not visible in this bytecode analysis.







