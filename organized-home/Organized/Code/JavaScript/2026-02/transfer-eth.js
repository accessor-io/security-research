const { ethers } = require('ethers');
require('dotenv').config();

const TARGET_ADDRESS = process.env.TARGET_ADDRESS || '0xc4251891681fF308a043A52F7B492E9de562359f';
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

async function transferETH(amountInETH) {
    if (!process.env.PRIVATE_KEY) {
        throw new Error('PRIVATE_KEY environment variable is required');
    }

    if (!ALCHEMY_RPC_URL) {
        throw new Error('ALCHEMY_RPC_URL environment variable is required');
    }

    const provider = createProvider();
    const wallet = new ethers.Wallet(process.env.PRIVATE_KEY, provider);

    const balance = await provider.getBalance(wallet.address);
    const balanceInETH = ethers.formatEther(balance);
    
    console.log(`Sender address: ${wallet.address}`);
    console.log(`Current balance: ${balanceInETH} ETH`);
    console.log(`Target address: ${TARGET_ADDRESS}`);
    console.log(`Amount to transfer: ${amountInETH} ETH`);

    const amountInWei = ethers.parseEther(amountInETH.toString());
    const gasPrice = await provider.getFeeData();
    
    const estimatedGas = await provider.estimateGas({
        to: TARGET_ADDRESS,
        value: amountInWei,
        from: wallet.address
    });

    const totalCost = gasPrice.gasPrice * estimatedGas + amountInWei;
    
    if (balance < totalCost) {
        throw new Error(`Insufficient balance. Required: ${ethers.formatEther(totalCost)} ETH, Available: ${balanceInETH} ETH`);
    }

    console.log(`Estimated gas: ${estimatedGas.toString()}`);
    console.log(`Gas price: ${ethers.formatUnits(gasPrice.gasPrice, 'gwei')} gwei`);
    
    const tx = await wallet.sendTransaction({
        to: TARGET_ADDRESS,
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
    
const amountInETH = process.argv[2];
if (!amountInETH) {
    console.error('Usage: node transfer-eth.js <amount_in_ETH>');
    console.error('Example: node transfer-eth.js 0.1');
    process.exit(1);
}

transferETH(amountInETH)
    .then(() => {
        console.log('Transfer completed successfully');
        process.exit(0);
    })
    .catch((error) => {
        console.error('Transfer failed:', error.message);
        process.exit(1);
    });

