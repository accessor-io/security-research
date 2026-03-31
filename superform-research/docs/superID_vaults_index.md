# SuperID Vaults Index

This index was extracted from the `vault_index.log` file which contains execution traces from running `IndexVaultsWithLiquidity.s.sol`.

## Summary
- **Total Superforms Checked:** 481 (script checks first 500 or total count, whichever is less)
- **Minimum Threshold:** 10,000 USDC equivalent (10000000000 for 6 decimals, 10000000000000000000000 for 18 decimals)
- **SuperformFactory:** 0xD85ec15A9F814D6173bF1a89273bFB3964aAdaEC

## Vaults with Liquidity

### Vault #1
- **Index:** 4
- **SuperformId:** 6277101737456037289555605066134104205517904335159219112654
- **Superform Address:** 0x6a7927e88d5CD064d4ee5dA8488a47EeDE3aCaCE
- **Vault Address:** 0x004626A008B1aCdC4c74ab51644093b155e59A23
- **Asset Address:** 0x1a7e4e63778B4f12a199C062f3eFdD288afCBce8
- **Asset Symbol:** EURA
- **Asset Decimals:** 18
- **Vault Balance:** 1736229186293883259952222 (1.736e24)

## Other Vaults Checked (No Liquidity Above Threshold)

The log shows several vaults were checked but did not meet the liquidity threshold:

1. **Index 0:**
   - SuperformId: 6277101737734295208820733375796559277775261799520822252622
   - Superform: 0x9b36Ac2aF8B4778B5D7F88A91dc3e38a42D6544E
   - Vault: 0x87Ed92648fAE3b3930577c92c8A247b127ED8949
   - Asset: 0x6c3F90f043a72FA612cbac8115EE7e52BDe6E490 (3Crv)
   - Balance: 0

2. **Index 1:**
   - SuperformId: 6277101737826651589912131082131274588043050268540263498649
   - Superform: 0xAb64136D8f50a95921D3077ad461e3c895148399
   - Vault: 0x03928473f25bb2da6Bc880b07eCBaDC636822264
   - Asset: 0x4d5F47FA6A74757f35C14fD3a6Ef8E3C9BC514E8
   - Balance: 70825706049982932854 (7.082e19) - Below threshold

3. **Index 2:**
   - SuperformId: 6277101737647896604788322520673461412049122315639537910666
   - Superform: 0x8c146CD592eCe1cBe6c46A62827031F13dc5C38a
   - Vault: 0x02c2d189b45CE213a40097b62D311cf0dD16eC92
   - Asset: 0x98C23E9d8f34FEFb1B7BD6a91B7FF122F4e16F5c (6 decimals)
   - Balance: 0

4. **Index 3:**
   - SuperformId: 6277101736986902223856918949484492327722051320923292250304
   - Superform: 0x184c6977cC6F88F28a8714cD736d189c5cC930c0
   - Vault: 0xe24BA27551aBE96Ca401D39761cA2319Ea14e3CB
   - Asset: 0x6B175474E89094C44Da98b954EedeAC495271d0F (DAI)
   - Balance: 500000000000000000 (5e17) - Below threshold

5. **Index 5:**
   - SuperformId: 6277101737726123896473755212676309614041339619539953635694
   - Superform: 0x99C8421a36Fdd407110a3865fEe20E38cd7bD16E
   - Vault: 0x7CEbA0cAeC8CbE74DB35b26D7705BA68Cb38D725
   - Asset: 0xA1290d69c65A6Fe4DF752f95823fae25cB99e5A7 (rsETH)
   - Balance: 0

6. **Index 6:**
   - SuperformId: 6277101737251430408189144553443539785981499555073264950520
   - Superform: 0x46a24419968D8215d19Fb576E3386a0D0d879Cf8
   - Vault: 0x79c4fE26f3b2809fD29Ec8588242036b8136f32D
   - Asset: 0x6B175474E89094C44Da98b954EedeAC495271d0F (DAI)
   - Balance: 0

7. **Index 7:**
   - SuperformId: 6277101736981901830172357481765295193622367209555405517324
   - Superform: 0x176C2Fc37A755c12B738A5a20468bD7cbeaB320C
   - Vault: 0xA9F908DA2E3Ec7475a743e97Bb5B06081B688aE4
   - Asset: 0x6B175474E89094C44Da98b954EedeAC495271d0F (DAI)
   - Balance: 0

8. **Index 8:**
   - SuperformId: 6277101737662328769967253876618711811007567573031009328804
   - Superform: 0x8e9B95f72b398c80287AfEAd8D824aD331031Ea4
   - Vault: 0x291eEcab3a2d3f403745968C14edBB227d183636
   - Asset: 0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48 (USDC)
   - Balance: 0

9. **Index 9:**
   - SuperformId: 6277101738111103053134388679070542342363736556487185258273
   - Superform: 0xDd375215Cfe3b4912FBaff9adebC3768d23Bd721
   - Vault: 0xa35B7A9fe5DC4cD51bA47ACdf67B0f41c893329A
   - Asset: 0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48 (USDC)
   - Balance: 6940 (Below threshold for 6 decimals)

## Notes

- The log file appears to be truncated and only shows the first few vaults checked
- To get a complete index, you may need to re-run the `IndexVaultsWithLiquidity.s.sol` script
- The script checks vaults for liquidity above the minimum threshold (10,000 USDC equivalent)
- Only vaults meeting the threshold are logged as "VAULT WITH LIQUIDITY"

## Script Location

The indexing script is located at: `/Users/acc/misc/bcbot/script/IndexVaultsWithLiquidity.s.sol`

To regenerate a complete index, run:
```bash
forge script script/IndexVaultsWithLiquidity.s.sol:IndexVaultsWithLiquidity --rpc-url <your-rpc-url> -vvv > vault_index.log
```





