const { ethers } = require('ethers');
const fs = require('fs');
const path = require('path');
require('dotenv').config();

const ALCHEMY_RPC_URL = process.env.ALCHEMY_RPC_URL || 'https://eth-mainnet.g.alchemy.com/v2/8nt9-doWu70XyYyAg5ECE2W2zTKQhmvW';
const ADDRESSES_FILE = path.join(__dirname, '.alchemy-addresses.json');

function loadAddresses() {
    if (fs.existsSync(ADDRESSES_FILE)) {
        try {
            const data = fs.readFileSync(ADDRESSES_FILE, 'utf8');
            return JSON.parse(data);
        } catch (error) {
            console.error('Error reading addresses file:', error.message);
            return { addresses: [] };
        }
    }
    return { addresses: [] };
}

function saveAddresses(addresses) {
    fs.writeFileSync(ADDRESSES_FILE, JSON.stringify({ addresses }, null, 2));
}

async function getAddressesFromTransactionHistory(address, limit = 100) {
    if (!ALCHEMY_RPC_URL) {
        throw new Error('ALCHEMY_RPC_URL environment variable is required');
    }

    const provider = new ethers.JsonRpcProvider(ALCHEMY_RPC_URL);
    const seenAddresses = new Set([address.toLowerCase()]);
    
    try {
        const apiKey = ALCHEMY_RPC_URL.split('/v2/')[1];
        const alchemyUrl = `https://eth-mainnet.g.alchemy.com/v2/${apiKey}`;
        
        const response = await fetch(`${alchemyUrl}`, {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json',
            },
            body: JSON.stringify({
                jsonrpc: '2.0',
                id: 1,
                method: 'alchemy_getAssetTransfers',
                params: [{
                    fromBlock: '0x0',
                    toBlock: 'latest',
                    fromAddress: address,
                    category: ['external', 'erc20', 'erc721', 'erc1155'],
                    maxCount: limit.toString()
                }]
            })
        });

        const data = await response.json();
        
        if (data.result && data.result.transfers) {
            data.result.transfers.forEach(transfer => {
                if (transfer.from) seenAddresses.add(transfer.from.toLowerCase());
                if (transfer.to) seenAddresses.add(transfer.to.toLowerCase());
            });
        }

        const responseTo = await fetch(`${alchemyUrl}`, {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json',
            },
            body: JSON.stringify({
                jsonrpc: '2.0',
                id: 2,
                method: 'alchemy_getAssetTransfers',
                params: [{
                    fromBlock: '0x0',
                    toBlock: 'latest',
                    toAddress: address,
                    category: ['external', 'erc20', 'erc721', 'erc1155'],
                    maxCount: limit.toString()
                }]
            })
        });

        const dataTo = await responseTo.json();
        
        if (dataTo.result && dataTo.result.transfers) {
            dataTo.result.transfers.forEach(transfer => {
                if (transfer.from) seenAddresses.add(transfer.from.toLowerCase());
                if (transfer.to) seenAddresses.add(transfer.to.toLowerCase());
            });
        }

    } catch (error) {
        console.error('Error fetching transaction history:', error.message);
    }

    return Array.from(seenAddresses);
}

async function checkBalancesForAddresses(addresses) {
    if (!ALCHEMY_RPC_URL) {
        throw new Error('ALCHEMY_RPC_URL environment variable is required');
    }

    const provider = new ethers.JsonRpcProvider(ALCHEMY_RPC_URL);
    const results = [];

    for (const address of addresses) {
        if (!ethers.isAddress(address)) {
            continue;
        }

        try {
            const balance = await provider.getBalance(address);
            const balanceInETH = ethers.formatEther(balance);
            
            if (parseFloat(balanceInETH) > 0 || process.env.SHOW_ZERO_BALANCES === 'true') {
                results.push({
                    address,
                    balanceInETH,
                    balanceInWei: balance.toString()
                });
            }
        } catch (error) {
            console.error(`Error checking balance for ${address}:`, error.message);
        }
    }

    return results;
}

async function main() {
    const args = process.argv.slice(2);
    const command = args[0];

    if (command === 'add' && args[1]) {
        const addresses = loadAddresses();
        const newAddress = args[1];
        
        if (!ethers.isAddress(newAddress)) {
            console.error(`Invalid address: ${newAddress}`);
            process.exit(1);
        }

        if (!addresses.addresses.includes(newAddress.toLowerCase())) {
            addresses.addresses.push(newAddress.toLowerCase());
            saveAddresses(addresses);
            console.log(`Added address: ${newAddress}`);
        } else {
            console.log(`Address already in list: ${newAddress}`);
        }
    } else if (command === 'remove' && args[1]) {
        const addresses = loadAddresses();
        const removeAddress = args[1].toLowerCase();
        
        addresses.addresses = addresses.addresses.filter(addr => addr !== removeAddress);
        saveAddresses(addresses);
        console.log(`Removed address: ${removeAddress}`);
    } else if (command === 'list') {
        const addresses = loadAddresses();
        if (addresses.addresses.length === 0) {
            console.log('No addresses configured. Use "add <address>" to add addresses.');
        } else {
            console.log('\nConfigured Addresses:');
            addresses.addresses.forEach(addr => console.log(`  ${addr}`));
        }
    } else if (command === 'discover' && args[1]) {
        const seedAddress = args[1];
        if (!ethers.isAddress(seedAddress)) {
            console.error(`Invalid address: ${seedAddress}`);
            process.exit(1);
        }

        console.log(`Discovering addresses from transaction history for: ${seedAddress}`);
        const discovered = await getAddressesFromTransactionHistory(seedAddress);
        console.log(`\nFound ${discovered.length} unique addresses`);
        
        const balances = await checkBalancesForAddresses(discovered);
        console.log(`\nAddresses with balances:`);
        balances.forEach(result => {
            console.log(`  ${result.address}: ${result.balanceInETH} ETH`);
        });
    } else if (command === 'check' || command === undefined) {
        const addresses = loadAddresses();
        
        if (addresses.addresses.length === 0) {
            console.error('No addresses configured. Use "add <address>" to add addresses.');
            console.error('Or use "discover <address>" to find addresses from transaction history.');
            process.exit(1);
        }

        console.log(`Checking balances for ${addresses.addresses.length} address(es)...\n`);
        const results = await checkBalancesForAddresses(addresses.addresses);
        
        if (results.length === 0) {
            console.log('No addresses with balances found.');
        } else {
            console.log('Balance Results:');
            console.log('='.repeat(70));
            results.forEach(result => {
                console.log(`${result.address}: ${result.balanceInETH} ETH`);
            });
            console.log('='.repeat(70));
        }
    } else {
        console.log('Usage:');
        console.log('  node list-alchemy-addresses.js check              - Check balances for all configured addresses');
        console.log('  node list-alchemy-addresses.js add <address>      - Add an address to the list');
        console.log('  node list-alchemy-addresses.js remove <address>   - Remove an address from the list');
        console.log('  node list-alchemy-addresses.js list               - List all configured addresses');
        console.log('  node list-alchemy-addresses.js discover <address> - Discover addresses from transaction history');
        process.exit(1);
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

