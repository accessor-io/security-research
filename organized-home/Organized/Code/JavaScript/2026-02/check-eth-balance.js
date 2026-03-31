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

async function checkBalance(address) {
    if (!ALCHEMY_RPC_URL) {
        throw new Error('ALCHEMY_RPC_URL environment variable is required');
    }

    if (!ethers.isAddress(address)) {
        throw new Error(`Invalid Ethereum address: ${address}`);
    }

    const provider = createProvider();
    const balance = await provider.getBalance(address);
    const balanceInETH = ethers.formatEther(balance);
    const balanceInWei = balance.toString();

    return {
        address,
        balanceInETH,
        balanceInWei
    };
}

async function checkMultipleBalances(addresses) {
    if (!ALCHEMY_RPC_URL) {
        throw new Error('ALCHEMY_RPC_URL environment variable is required');
    }

    const provider = createProvider();
    const results = [];

    for (const address of addresses) {
        if (!ethers.isAddress(address)) {
            console.error(`Invalid address: ${address}`);
            continue;
        }

        try {
            const balance = await provider.getBalance(address);
            const balanceInETH = ethers.formatEther(balance);
            results.push({
                address,
                balanceInETH,
                balanceInWei: balance.toString()
            });
        } catch (error) {
            console.error(`Error checking balance for ${address}:`, error.message);
        }
    }

    return results;
}

async function checkWalletBalance() {
    if (!process.env.PRIVATE_KEY) {
        throw new Error('PRIVATE_KEY environment variable is required');
    }

    const provider = createProvider();
    const wallet = new ethers.Wallet(process.env.PRIVATE_KEY, provider);
    
    const balance = await provider.getBalance(wallet.address);
    const balanceInETH = ethers.formatEther(balance);

    return {
        address: wallet.address,
        balanceInETH,
        balanceInWei: balance.toString()
    };
}

async function main() {
    const args = process.argv.slice(2);

    if (args.length === 0) {
        if (process.env.PRIVATE_KEY) {
            const result = await checkWalletBalance();
            console.log(`Address: ${result.address}`);
            console.log(`Balance: ${result.balanceInETH} ETH`);
            console.log(`Balance (Wei): ${result.balanceInWei}`);
        } else {
            console.error('Usage: node check-eth-balance.js <address1> [address2] ...');
            console.error('   OR: Set PRIVATE_KEY in .env to check wallet balance');
            process.exit(1);
        }
    } else if (args.length === 1) {
        const result = await checkBalance(args[0]);
        console.log(`Address: ${result.address}`);
        console.log(`Balance: ${result.balanceInETH} ETH`);
        console.log(`Balance (Wei): ${result.balanceInWei}`);
    } else {
        const results = await checkMultipleBalances(args);
        console.log('\nBalance Results:');
        console.log('='.repeat(60));
        results.forEach(result => {
            console.log(`${result.address}: ${result.balanceInETH} ETH`);
        });
        console.log('='.repeat(60));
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

