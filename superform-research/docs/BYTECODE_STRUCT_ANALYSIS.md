# Bytecode Struct Analysis

## Struct Layout (from 0x4540)

Each struct element in `superformsData` array is 0xc0 (192) bytes:

```
Offset  Size   Field
0x00    0x20   bytes offset (0x60 = 96, points to where bytes data starts)
0x20    0x20   bytes length
0x40    0x20   address1 (superform)
0x60    0x20   address2 (vault/tokenizedStrategyAddress) <- THIS IS THE ONE
0x80    0x20   uint8 (formImplementationId) + padding
0xa0    0x20   uint64 (vaultId) + uint256 (amount) combined
```

## Critical Finding

**The vault address (tokenizedStrategyAddress) is at offset 0x60 within each struct element.**

When encoding the struct array:
1. Array encoding: offset (0x20) + length (0x01 for one element) + struct data
2. Each struct element must be 0xc0 bytes
3. The vault address MUST be at byte 0x60 (96) from the start of the struct element

## Current Issue

When we use `abi.encodeWithSelector` with struct fields directly, Solidity's ABI encoder might not be placing the vault address at the correct offset 0x60 within the struct element.

The function expects:
- A single struct parameter containing all arrays
- The `superformsData` array where each element has the vault at offset 0x60

## Solution

We need to ensure the struct encoding matches exactly what the bytecode expects. The vault address must be at offset 0x60 within each struct element in the array.







