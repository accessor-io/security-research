const { ethers } = require('ethers');
require('dotenv').config();

const ALCHEMY_RPC_URL = process.env.ALCHEMY_RPC_URL || 'https://eth-mainnet.g.alchemy.com/v2/8nt9-doWu70XyYyAg5ECE2W2zTKQhmvW';
const ALCHEMY_ORIGIN = process.env.ALCHEMY_ORIGIN;

function createProvider() {
    const options = {};
    if (ALCHEMY_ORIGIN) {
        options.fetchOptions = {
            headers: {
                'Origin': ALCHEMY_ORIGIN
            }
        };
    }
    return new ethers.JsonRpcProvider(ALCHEMY_RPC_URL, undefined, options);
}

async function testAddressAccess(address) {
    if (!ALCHEMY_RPC_URL) {
        throw new Error('ALCHEMY_RPC_URL environment variable is required');
    }

    if (!ethers.isAddress(address)) {
        throw new Error(`Invalid Ethereum address: ${address}`);
    }

    const provider = createProvider();
    const results = {
        address,
        accessible: false,
        balance: null,
        code: null,
        storage: null,
        logs: null,
        errors: []
    };

    try {
        const balance = await provider.getBalance(address);
        results.balance = ethers.formatEther(balance);
        results.accessible = true;
    } catch (error) {
        results.errors.push(`Balance check failed: ${error.message}`);
    }

    try {
        const code = await provider.getCode(address);
        results.code = code === '0x' ? 'EOA (Externally Owned Account)' : `Contract (${code.length} bytes)`;
    } catch (error) {
        results.errors.push(`Code check failed: ${error.message}`);
        if (error.message.includes('allowlist') || error.message.includes('restricted') || error.message.includes('403')) {
            results.accessible = false;
        }
    }

    try {
        const storage = await provider.getStorage(address, 0);
        results.storage = storage;
    } catch (error) {
        if (!error.message.includes('allowlist') && !error.message.includes('restricted')) {
            results.errors.push(`Storage check failed: ${error.message}`);
        } else {
            results.errors.push(`Storage check blocked (likely not in allowlist)`);
            results.accessible = false;
        }
    }

    try {
        const apiKey = ALCHEMY_RPC_URL.split('/v2/')[1];
        const alchemyUrl = `https://eth-mainnet.g.alchemy.com/v2/${apiKey}`;
        
        const headers = {
            'Content-Type': 'application/json',
        };
        
        if (ALCHEMY_ORIGIN) {
            headers['Origin'] = ALCHEMY_ORIGIN;
        }
        
        const response = await fetch(alchemyUrl, {
            method: 'POST',
            headers,
            body: JSON.stringify({
                jsonrpc: '2.0',
                id: 1,
                method: 'eth_getLogs',
                params: [{
                    address: address,
                    fromBlock: 'latest',
                    toBlock: 'latest'
                }]
            })
        });

        const data = await response.json();
        if (data.error) {
            if (data.error.message && (data.error.message.includes('allowlist') || data.error.message.includes('restricted'))) {
                results.errors.push(`Logs access blocked: ${data.error.message}`);
                results.accessible = false;
            } else {
                results.errors.push(`Logs check failed: ${data.error.message}`);
            }
        } else {
            results.logs = data.result.length;
        }
    } catch (error) {
        results.errors.push(`Logs check error: ${error.message}`);
    }

    return results;
}

async function checkMultipleAddresses(addresses) {
    if (!ALCHEMY_RPC_URL) {
        throw new Error('ALCHEMY_RPC_URL environment variable is required');
    }

    const results = [];
    console.log(`Testing ${addresses.length} address(es) against Alchemy allowlist configuration...\n`);

    for (const address of addresses) {
        if (!ethers.isAddress(address)) {
            console.error(`Skipping invalid address: ${address}`);
            continue;
        }

        try {
            const result = await testAddressAccess(address);
            results.push(result);
            
            const status = result.accessible ? 'ACCESSIBLE' : 'RESTRICTED';
            console.log(`${address}: ${status}`);
            if (result.balance !== null) {
                console.log(`  Balance: ${result.balance} ETH`);
            }
            if (result.code) {
                console.log(`  Type: ${result.code}`);
            }
            if (result.errors.length > 0) {
                result.errors.forEach(err => console.log(`  Warning: ${err}`));
            }
            console.log('');
        } catch (error) {
            console.error(`Error testing ${address}:`, error.message);
            results.push({
                address,
                accessible: false,
                errors: [error.message]
            });
        }
    }

    return results;
}

async function checkWalletAddress() {
    if (!process.env.PRIVATE_KEY) {
        throw new Error('PRIVATE_KEY environment variable is required');
    }

    const provider = createProvider();
    const wallet = new ethers.Wallet(process.env.PRIVATE_KEY, provider);
    
    console.log(`Testing wallet address: ${wallet.address}\n`);
    return await testAddressAccess(wallet.address);
}

async function main() {
    const args = process.argv.slice(2);

    if (args.length === 0) {
        if (process.env.PRIVATE_KEY) {
            const result = await checkWalletAddress();
            console.log(`\nAddress: ${result.address}`);
            console.log(`Status: ${result.accessible ? 'ACCESSIBLE' : 'RESTRICTED'}`);
            if (result.balance !== null) {
                console.log(`Balance: ${result.balance} ETH`);
            }
            if (result.code) {
                console.log(`Type: ${result.code}`);
            }
            if (result.errors.length > 0) {
                console.log('\nIssues:');
                result.errors.forEach(err => console.log(`  - ${err}`));
            }
        } else {
            console.error('Usage: node check-alchemy-config.js <address1> [address2] ...');
            console.error('   OR: Set PRIVATE_KEY in .env to check wallet address');
            console.error('\nThis script tests which addresses are accessible through your');
            console.error('Alchemy API key, which indicates if they are configured in the');
            console.error('server-side allowlist.');
            process.exit(1);
        }
    } else if (args.length === 1) {
        const result = await testAddressAccess(args[0]);
        console.log(`\nAddress: ${result.address}`);
        console.log(`Status: ${result.accessible ? 'ACCESSIBLE' : 'RESTRICTED'}`);
        if (result.balance !== null) {
            console.log(`Balance: ${result.balance} ETH`);
        }
        if (result.code) {
            console.log(`Type: ${result.code}`);
        }
        if (result.logs !== null) {
            console.log(`Recent logs: ${result.logs}`);
        }
        if (result.errors.length > 0) {
            console.log('\nIssues:');
            result.errors.forEach(err => console.log(`  - ${err}`));
        }
    } else {
        await checkMultipleAddresses(args);
        
        console.log('='.repeat(70));
        console.log('Note: If addresses show as RESTRICTED, they may not be in the');
        console.log('Alchemy allowlist configured server-side. Check your Alchemy');
        console.log('dashboard under Apps > Security > Allowlist Addresses.');
    }
}

main()
    .then(() => {
        process.exit(0);
    })
    .catch((error) => {
        console.error('Error:', error.message);
        process.exit(1);
    });

