(function() {
    'use strict';
    
    const ALCHEMY_CONFIG = {
        rpcUrl: 'https://eth-mainnet.g.alchemy.com/v2/8nt9-doWu70XyYyAg5ECE2W2zTKQhmvW',
        origin: null
    };

    async function alchemyRequest(method, params = []) {
        const headers = {
            'Content-Type': 'application/json'
        };
        
        if (ALCHEMY_CONFIG.origin) {
            headers['Origin'] = ALCHEMY_CONFIG.origin;
        }

        const response = await fetch(ALCHEMY_CONFIG.rpcUrl, {
            method: 'POST',
            headers: headers,
            body: JSON.stringify({
                jsonrpc: '2.0',
                id: 1,
                method: method,
                params: params
            })
        });

        const data = await response.json();
        if (data.error) {
            throw new Error(data.error.message || 'RPC Error');
        }
        return data.result;
    }

    async function getBalance(address) {
        const balance = await alchemyRequest('eth_getBalance', [address, 'latest']);
        return {
            address: address,
            wei: balance,
            eth: parseInt(balance, 16) / Math.pow(10, 18)
        };
    }

    async function checkAddress(address) {
        console.log(`Checking address: ${address}`);
        
        try {
            const balance = await getBalance(address);
            const code = await alchemyRequest('eth_getCode', [address, 'latest']);
            
            const result = {
                address: address,
                balance: balance.eth,
                balanceWei: balance.wei,
                isContract: code !== '0x',
                codeLength: code.length
            };
            
            console.log(`Address: ${result.address}`);
            console.log(`Balance: ${result.balance} ETH`);
            console.log(`Type: ${result.isContract ? 'Contract' : 'EOA (Externally Owned Account)'}`);
            
            return result;
        } catch (error) {
            console.error(`Error checking address ${address}:`, error.message);
            if (error.message.includes('allowlist') || error.message.includes('whitelist')) {
                console.warn('This address may not be in your Alchemy allowlist configuration.');
            }
            throw error;
        }
    }

    async function checkMultipleBalances(addresses) {
        console.log(`Checking ${addresses.length} address(es)...\n`);
        const results = [];
        
        for (const address of addresses) {
            try {
                const result = await checkAddress(address);
                results.push(result);
            } catch (error) {
                results.push({
                    address: address,
                    error: error.message
                });
            }
        }
        
        console.log('\n=== Summary ===');
        results.forEach(r => {
            if (r.error) {
                console.log(`${r.address}: ERROR - ${r.error}`);
            } else {
                console.log(`${r.address}: ${r.balance} ETH (${r.isContract ? 'Contract' : 'EOA'})`);
            }
        });
        
        return results;
    }

    async function prepareTransfer(fromPrivateKey, toAddress, amountInETH) {
        console.log(`Preparing transfer of ${amountInETH} ETH to ${toAddress}...`);
        
        if (typeof ethers === 'undefined') {
            throw new Error('ethers.js library not found. Load it first: https://cdn.ethers.io/lib/ethers-6.umd.min.js');
        }

        const providerOptions = {};
        if (ALCHEMY_CONFIG.origin) {
            providerOptions.fetchOptions = {
                headers: { 'Origin': ALCHEMY_CONFIG.origin }
            };
        }

        const provider = new ethers.JsonRpcProvider(ALCHEMY_CONFIG.rpcUrl, undefined, providerOptions);
        const wallet = new ethers.Wallet(fromPrivateKey, provider);
        
        const balance = await provider.getBalance(wallet.address);
        const balanceInETH = ethers.formatEther(balance);
        
        console.log(`From: ${wallet.address}`);
        console.log(`Current balance: ${balanceInETH} ETH`);
        
        const amountInWei = ethers.parseEther(amountInETH.toString());
        const gasPrice = await provider.getFeeData();
        const estimatedGas = await provider.estimateGas({
            to: toAddress,
            value: amountInWei,
            from: wallet.address
        });

        const totalCost = gasPrice.gasPrice * estimatedGas + amountInWei;
        
        if (balance < totalCost) {
            throw new Error(`Insufficient balance. Required: ${ethers.formatEther(totalCost)} ETH, Available: ${balanceInETH} ETH`);
        }

        console.log(`Estimated gas: ${estimatedGas.toString()}`);
        console.log(`Gas price: ${ethers.formatUnits(gasPrice.gasPrice, 'gwei')} gwei`);
        console.log(`Total cost: ${ethers.formatEther(totalCost)} ETH`);
        
        return { provider, wallet, amountInWei, estimatedGas, toAddress };
    }

    async function executeTransfer(txParams) {
        const { wallet, amountInWei, estimatedGas, toAddress } = txParams;
        
        console.log('Sending transaction...');
        const tx = await wallet.sendTransaction({
            to: toAddress,
            value: amountInWei,
            gasLimit: estimatedGas,
        });

        console.log(`Transaction hash: ${tx.hash}`);
        console.log('Waiting for confirmation...');

        const receipt = await tx.wait();
        
        console.log(`Transaction confirmed in block: ${receipt.blockNumber}`);
        console.log(`Gas used: ${receipt.gasUsed.toString()}`);
        
        return receipt;
    }

    async function transferETH(fromPrivateKey, toAddress, amountInETH) {
        const txParams = await prepareTransfer(fromPrivateKey, toAddress, amountInETH);
        return await executeTransfer(txParams);
    }

    function setAlchemyConfig(config) {
        if (config.rpcUrl) ALCHEMY_CONFIG.rpcUrl = config.rpcUrl;
        if (config.origin) ALCHEMY_CONFIG.origin = config.origin;
        console.log('Alchemy configuration updated:', ALCHEMY_CONFIG);
    }

    window.AlchemyWeb = {
        config: ALCHEMY_CONFIG,
        setConfig: setAlchemyConfig,
        getBalance: getBalance,
        checkAddress: checkAddress,
        checkBalances: checkMultipleBalances,
        prepareTransfer: prepareTransfer,
        executeTransfer: executeTransfer,
        transfer: transferETH,
        
        help: function() {
            console.log(`
Alchemy Web Console - Available Functions:

Config:
  AlchemyWeb.setConfig({ rpcUrl: '...', origin: '...' })

Balance Checking:
  AlchemyWeb.getBalance('0x...')                    - Get balance for one address
  AlchemyWeb.checkAddress('0x...')                   - Check address details
  AlchemyWeb.checkBalances(['0x...', '0x...'])       - Check multiple addresses

Transfer (requires ethers.js v6):
  AlchemyWeb.prepareTransfer(privateKey, toAddress, amountInETH)  - Prepare transfer
  AlchemyWeb.transfer(privateKey, toAddress, amountInETH)         - Execute transfer

Examples:
  AlchemyWeb.checkAddress('0xc4251891681fF308a043A52F7B492E9de562359f')
  AlchemyWeb.checkBalances(['0x...', '0x...'])
  AlchemyWeb.setConfig({ origin: 'https://yourdomain.com' })
            `);
        }
    };

    console.log('Alchemy Web Console loaded. Type AlchemyWeb.help() for usage.');
    
    return window.AlchemyWeb;
})();

