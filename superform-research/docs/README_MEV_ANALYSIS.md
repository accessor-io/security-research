# MEV and Front-Running Risk Analysis

This script analyzes addresses that the Superform exploit interacts with to detect MEV bot activity and front-running risks.

## Setup

1. Set your Alchemy API key:
```bash
export ALCHEMY_API_KEY=your_alchemy_api_key_here
```

2. Run the analysis:
```bash
python3 analyze_mev_risk.py
```

## What It Analyzes

The script checks the following addresses for MEV/front-running activity:

- **SUPER_REGISTRY**: `0x17A332dC7B40aE701485023b219E9D6f493a2514`
- **USDC_TOKEN**: `0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48`
- **WETH_TOKEN**: `0xC02aaA39b223FE8D0A0e5C4F27eAD9083C756Cc2`
- **STETH_TOKEN**: `0xae7ab96520DE3A18E5e111B5EaAb095312D7fE84`
- **iETHv2_VAULT**: `0xA0D3707c569ff8C87FA923d3823eC5D81c98Be78`
- **AAVE_POOL**: `0x87870Bca3F3fD6335C3F4ce8392D69350B4fA4E2`

Plus Router, SuperPositions, and Factory addresses (queried from registry).

## Detection Patterns

The script looks for:

1. **Sandwich Attacks**: Multiple transactions in the same block targeting the same token
2. **MEV Bot Patterns**:
   - High transaction frequency
   - Consistent gas prices
   - Multi-hop token swaps
   - Flash loan usage
3. **Front-Running Indicators**:
   - Transactions with higher gas prices in same block
   - Rapid sequential transactions
   - Addresses that frequently interact with target contracts

## Output

Results are saved to `mev_analysis_results.json` with detailed transaction patterns and suspicious addresses.

## Key Risks Identified

Based on the analysis, the exploit faces these MEV risks:

1. **Reentrancy Trigger Visibility**: The `withdraw()`/`redeem()` call is visible in mempool
2. **Multi-Transaction Sequence**: Exploit spans multiple transactions, each front-runnable
3. **No Atomicity**: Without flash loans, transactions can be sandwiched
4. **MEV Bot Activity**: If bots are monitoring these addresses, they can extract value

## Mitigation Recommendations

1. Use private mempools (Flashbots Protect, Eden Network)
2. Bundle all transactions together
3. Consider reintroducing flash loans for atomicity
4. Monitor mempool for competing transactions
5. Use high gas prices to reduce front-running window






