// Test precision loss for deposits above 500 ETH
// Tests various amounts >= 500 ETH to see if precision loss continues

const { ethers } = require('ethers');

// Real mainnet addresses
const LIDO_STETH = '0xae7ab96520DE3A18E5e111B5EaAb095312D7fE84';

const STETH_ABI = [
    'function getSharesByPooledEth(uint256 _ethAmount) external view returns (uint256)',
    'function getPooledEthByShares(uint256 _sharesAmount) external view returns (uint256)',
    'function getTotalPooledEther() external view returns (uint256)',
    'function getTotalShares() external view returns (uint256)',
];

const provider = new ethers.JsonRpcProvider('https://eth.llamarpc.com');
const stETH = new ethers.Contract(LIDO_STETH, STETH_ABI, provider);

async function testAbove500ETH() {
    console.log('==========================================');
    console.log('Precision Loss for Deposits >= 500 ETH');
    console.log('==========================================');
    console.log('');
    
    // Get current protocol state
    const totalPooled = await stETH.getTotalPooledEther();
    const totalShares = await stETH.getTotalShares();
    
    console.log('Protocol State:');
    console.log(`  Total Pooled Ether: ${ethers.formatEther(totalPooled)} ETH`);
    console.log(`  Total Shares: ${ethers.formatEther(totalShares)} ETH`);
    console.log('');
    
    // Test various amounts >= 500 ETH
    const testAmounts = [
        { amount: ethers.parseEther('500'), name: '500 ETH' },
        { amount: ethers.parseEther('501'), name: '501 ETH' },
        { amount: ethers.parseEther('750'), name: '750 ETH' },
        { amount: ethers.parseEther('1000'), name: '1000 ETH' },
        { amount: ethers.parseEther('2000'), name: '2000 ETH' },
        { amount: ethers.parseEther('5000'), name: '5000 ETH' },
        { amount: ethers.parseEther('10000'), name: '10000 ETH' },
    ];
    
    const depositCount = 100; // 100 deposits of each size
    
    console.log('Testing 100 deposits of each amount:');
    console.log('');
    
    for (const test of testAmounts) {
        const totalDeposited = test.amount * BigInt(depositCount);
        
        // Calculate shares for many individual deposits
        let cumulativeShares = 0n;
        for (let i = 0; i < depositCount; i++) {
            const shares = await stETH.getSharesByPooledEth(test.amount);
            cumulativeShares += shares;
        }
        
        // Calculate shares for single large deposit
        const singleDepositShares = await stETH.getSharesByPooledEth(totalDeposited);
        
        if (singleDepositShares > cumulativeShares) {
            const precisionLoss = singleDepositShares - cumulativeShares;
            const precisionLossPercent = Number((precisionLoss * 10000n) / singleDepositShares);
            const precisionLossEth = await stETH.getPooledEthByShares(precisionLoss);
            const precisionLossUSD = Number(ethers.formatEther(precisionLossEth)) * 2000;
            
            console.log(`${test.name}:`);
            console.log(`  Total deposited: ${ethers.formatEther(totalDeposited)} ETH`);
            console.log(`  Cumulative shares: ${cumulativeShares.toString()}`);
            console.log(`  Single deposit shares: ${singleDepositShares.toString()}`);
            console.log(`  Precision loss: ${precisionLoss.toString()} shares`);
            console.log(`  Precision loss (%): ${(precisionLossPercent / 100).toFixed(8)}%`);
            console.log(`  Precision loss (ETH): ${ethers.formatEther(precisionLossEth)} ETH`);
            console.log(`  Precision loss (USD): $${precisionLossUSD.toFixed(2)}`);
            console.log('');
        } else {
            console.log(`${test.name}: No precision loss detected`);
            console.log('');
        }
    }
    
    // Test edge cases around 500 ETH
    console.log('==========================================');
    console.log('Edge Cases Around 500 ETH');
    console.log('==========================================');
    console.log('');
    
    const edgeCases = [
        { amount: ethers.parseEther('499'), name: '499 ETH' },
        { amount: ethers.parseEther('500'), name: '500 ETH' },
        { amount: ethers.parseEther('501'), name: '501 ETH' },
        { amount: ethers.parseEther('1000'), name: '1000 ETH' },
        { amount: ethers.parseEther('2000'), name: '2000 ETH' },
    ];
    
    for (const test of edgeCases) {
        const shares = await stETH.getSharesByPooledEth(test.amount);
        const sharesPerWei = shares / test.amount;
        
        console.log(`${test.name}:`);
        console.log(`  Shares: ${shares.toString()}`);
        console.log(`  Shares per wei: ${sharesPerWei.toString()}`);
        console.log('');
    }
    
    // Test if precision loss increases with amount
    console.log('==========================================');
    console.log('Precision Loss vs Deposit Amount');
    console.log('==========================================');
    console.log('');
    
    const amounts = [
        ethers.parseEther('500'),
        ethers.parseEther('1000'),
        ethers.parseEther('2000'),
        ethers.parseEther('5000'),
        ethers.parseEther('10000'),
    ];
    
    console.log('Precision loss per deposit (100 deposits each):');
    for (const amount of amounts) {
        const total = amount * 100n;
        
        // Many deposits
        let cumulative = 0n;
        for (let i = 0; i < 100; i++) {
            cumulative += await stETH.getSharesByPooledEth(amount);
        }
        
        // Single deposit
        const single = await stETH.getSharesByPooledEth(total);
        
        if (single > cumulative) {
            const loss = single - cumulative;
            const lossPerDeposit = loss / 100n;
            const lossEth = await stETH.getPooledEthByShares(lossPerDeposit);
            
            console.log(`  ${ethers.formatEther(amount)} ETH: ${lossPerDeposit.toString()} shares per deposit (${ethers.formatEther(lossEth)} ETH)`);
        }
    }
    console.log('');
}

testAbove500ETH().catch(console.error);


