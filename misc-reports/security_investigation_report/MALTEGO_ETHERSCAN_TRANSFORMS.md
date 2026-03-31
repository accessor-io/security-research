MALTEGO + ETHERSCAN TRANSFORM PACKAGE
====================================

Overview
--------
This package adds three Etherscan-backed transforms that pivot from Ethereum addresses inside Maltego graphs. The transforms share a lightweight API client that centralizes authentication, rate limiting, and data normalization logic.

Environment Variables
---------------------
- `ETHERSCAN_API_KEY` (required) – personal API key from https://etherscan.io/myapikey
- `ETHERSCAN_API_BASE` (optional) – override the default `https://api.etherscan.io/api`
- `ETHERSCAN_TIMEOUT` (optional) – HTTP timeout in seconds, defaults to `10`
- `ETHERSCAN_TX_LIMIT` (optional) – maximum number of transactions returned per transform, defaults to `5` for summary and `10` for the transaction detail transform

NAT Specifications
------------------
NAT:Transform.Etherscan.AddressSummary  
Type: Maltego Local Transform  
Input Entities: `maltego.EthereumAddress`, `maltego.Phrase` (0x-prefixed address string)  
Output Entities: `maltego.Phrase` (balance, contract metadata), `maltego.URL` (Etherscan link)  
Description: Retrieves live Ether balance, detects verified contracts, and emits the latest on-chain transactions for context.

NAT:Transform.Etherscan.RecentTransactions  
Type: Maltego Local Transform  
Input Entities: `maltego.EthereumAddress`, `maltego.Phrase`  
Output Entities: `maltego.Phrase` (transaction summary), `maltego.URL` (tx detail page)  
Description: Lists the most recent normal transactions for an address, tagging each with value, direction, method ID, and counterparties.

NAT:Transform.Etherscan.ContractProfile  
Type: Maltego Local Transform  
Input Entities: `maltego.EthereumAddress`, `maltego.Phrase`  
Output Entities: `maltego.Phrase` (contract metadata), `maltego.URL` (verified source view)  
Description: Loads compiler settings, license metadata, and partial source for verified contracts.

Linking Transforms Into Maltego
-------------------------------
1. Copy the transform scripts and `etherscan_client.py` into your Maltego transform folder or package the directory into a custom transform seed.  
2. In Maltego, open *Manage Transforms* → *New Local Transform* and point to each script.  
3. Set the input entity type to `maltego.EthereumAddress` (or `Phrase` if you plan to pivot from generic nodes).  
4. Define keyed input named `address` if using CLI execution; otherwise pass the value via Maltego’s standard value substitution.  
5. Store `ETHERSCAN_API_KEY` in your shell profile or Maltego transform set configuration.  
6. Optionally, run the scripts manually for validation, e.g.:

```
python3 maltego_transform_etherscan_address_summary.py 0xde0B295669a9FD93d5F28D9Ec85E40f4cb697BAe
```

Operational Notes
-----------------
- The transforms only perform read requests; no transactions are signed or broadcast.  
- API quotas on the free Etherscan tier are limited to 5 requests per second; Maltego throttling should respect that limit when chaining transforms.  
- Transaction entities include direction (“inbound”, “outbound”, “self”) and the counterparty address to ease graphing.  
- Contract profiles are only returned for addresses with verified source on Etherscan; otherwise the transform exits with an informational message.  
- The shared client performs strict address validation to guard against malformed pivot data and to ensure request integrity.

















