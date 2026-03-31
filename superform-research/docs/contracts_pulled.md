# Contracts Bytecode Pulled
## Summary of Contracts Retrieved

### Critical Security Contracts:

1. **0x000000000022d473030f116ddee9f6b43ac78ba3**
   - **Role:** External Permission Contract
   - **Function:** `hasProtocolAdminRole(address)` (0xd35911f2)
   - **Used by:** Permission contract `0x17a332dc7b40ae701485023b219e9d6f493a2514`
   - **File:** `0x000000000022d473030f116ddee9f6b43ac78ba3-bytec`
   - **Security Impact:** CRITICAL - This contract verifies protocol admin permissions

2. **0xbb51273d6c746910c7c06fe718f30c936170fed0**
   - **Role:** Implementation Contract (DELEGATECALL target)
   - **Used by:** Main contract via DELEGATECALL at `0x20e`
   - **File:** `0xbb51273d6c746910c7c06fe718f30c936170fed0-bytec`
   - **Security Impact:** CRITICAL - Executes in main contract's storage context

3. **0xf7de3c70f2db39a188a81052d2f3c8e3e217822a**
   - **Role:** Permission Contract
   - **Used by:** Main contract for access control checks
   - **File:** `0xf7de3c70f2db39a188a81052d2f3c8e3e217822a-bytec`
   - **Security Impact:** HIGH - Used in multiple STATICCALL operations

### Additional Contracts:

4. **0xd85ec15a9f814d6173bf1a89273bfb3964aadaec**
   - **Role:** Unknown (referenced in main contract)
   - **File:** `0xd85ec15a9f814d6173bf1a89273bfb3964aadaec-bytec`
   - **Security Impact:** MEDIUM - Requires analysis

5. **0xa195608c2306a26f727d5199d5a382a4508308da**
   - **Role:** Unknown (referenced in main contract)
   - **File:** `0xa195608c2306a26f727d5199d5a382a4508308da-bytec`
   - **Security Impact:** MEDIUM - Requires analysis

### Already Available:

- **0x17a332dc7b40ae701485023b219e9d6f493a2514** - Permission contract (already have bytecode)
- Main contract bytecode (`dis-bytecode`)

### Next Steps:

1. Analyze implementation contract (`0xbb51273d6c746910c7c06fe718f30c936170fed0`) for:
   - Storage slot access patterns
   - Access control mechanisms
   - Potential vulnerabilities in DELEGATECALL context

2. Analyze external permission contract (`0x000000000022d473030f116ddee9f6b43ac78ba3`) for:
   - Role management functions
   - Access control for role modifications
   - Storage layout and slot protection

3. Analyze permission contract (`0xf7de3c70f2db39a188a81052d2f3c8e3e217822a`) for:
   - Function selectors used by main contract
   - Access control patterns
   - Storage operations

4. Analyze other contracts for their roles in the system







