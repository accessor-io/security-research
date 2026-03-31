// Real Contract Precision Loss Test
// Tests actual deployed Lido contracts on mainnet

const { ethers } = require('ethers');

// Real mainnet addresses
const LIDO_STETH = '0xae7ab96520DE3A18E5e111B5EaAb095312D7fE84';
const AAVE_POOL_V3 = '0x87870Bca3F3fD6335C3F4ce83959D6E8550F480a';
const CURVE_STETH_POOL = '0xDC24316b9AE028F1497c275EB9192a3Ea0f67022';

// StETH ABI (minimal for testing)
const STETH_ABI = [
    'function getSharesByPooledEth(uint256 _ethAmount) external view returns (uint256)',
    'function getPooledEthByShares(uint256 _sharesAmount) external view returns (uint256)',
    'function submit(address _referral) external payable returns (uint256)',
    'function getTotalPooledEther() external view returns (uint256)',
    'function getTotalShares() external view returns (uint256)',
];

// Aave Pool V3 ABI (minimal)
const AAVE_POOL_ABI = [
    'function supply(address asset, uint256 amount, address onBehalfOf, uint16 referralCode) external',
    'function getUserAccountData(address user) external view returns (uint256 totalCollateralBase, uint256 totalDebtBase, uint256 availableBorrowsBase, uint256 currentLiquidationThreshold, uint256 ltv, uint256 healthFactor)',
];

// Connect to mainnet
const provider = new ethers.JsonRpcProvider('https://eth.llamarpc.com');
const stETH = new ethers.Contract(LIDO_STETH, STETH_ABI, provider);

async function testRealProtocolState() {
    console.log('==========================================');
    console.log('Real Protocol State Check');
    console.log('==========================================');
    console.log('');
    
    try {
        const totalPooled = await stETH.getTotalPooledEther();
        const totalShares = await stETH.getTotalShares();
        const shareRate = (totalShares * BigInt(1e18)) / totalPooled;
        
        console.log('Total pooled ether:', ethers.formatEther(totalPooled), 'ETH');
        console.log('Total shares:', ethers.formatEther(totalShares), 'ETH');
        console.log('Share rate:', ethers.formatEther(shareRate));
        console.log('');
        
        // Test various amounts
        const testAmounts = [
            ethers.parseEther('1'),
            ethers.parseEther('10'),
            ethers.parseEther('100'),
            ethers.parseEther('500'),
            ethers.parseEther('1000'),
        ];
        
        console.log('Share calculations for various amounts:');
        for (const amount of testAmounts) {
            const shares = await stETH.getSharesByPooledEth(amount);
            console.log(`  ${ethers.formatEther(amount)} ETH -> ${shares.toString()} shares`);
        }
        console.log('');
        
        return { totalPooled, totalShares, shareRate };
    } catch (error) {
        console.error('Error:', error.message);
        throw error;
    }
}

async function testManyDepositsVsSingle(state) {
    console.log('==========================================');
    console.log('Many Deposits vs Single Deposit');
    console.log('==========================================');
    console.log('');
    
    const depositAmount = ethers.parseEther('10'); // 10 ETH per deposit
    const depositCount = 100; // 100 deposits
    const totalDeposited = depositAmount * BigInt(depositCount);
    
    console.log('Deposit amount per transaction:', ethers.formatEther(depositAmount), 'ETH');
    console.log('Number of deposits:', depositCount);
    console.log('Total deposited:', ethers.formatEther(totalDeposited), 'ETH');
    console.log('');
    
    // Calculate shares for many individual deposits
    let cumulativeShares = 0n;
    for (let i = 0; i < depositCount; i++) {
        const shares = await stETH.getSharesByPooledEth(depositAmount);
        cumulativeShares += shares;
    }
    
    // Calculate shares for single large deposit
    const singleDepositShares = await stETH.getSharesByPooledEth(totalDeposited);
    
    console.log('Cumulative shares (many deposits):', cumulativeShares.toString());
    console.log('Single deposit shares:', singleDepositShares.toString());
    
    if (singleDepositShares > cumulativeShares) {
        const precisionLoss = singleDepositShares - cumulativeShares;
        const precisionLossPercent = Number((precisionLoss * 10000n) / singleDepositShares);
        const precisionLossEth = await stETH.getPooledEthByShares(precisionLoss);
        
        console.log('Precision loss (shares):', precisionLoss.toString());
        console.log('Precision loss (%):', (precisionLossPercent / 100).toFixed(8), '%');
        console.log('Precision loss (ETH):', ethers.formatEther(precisionLossEth), 'ETH');
        
        const precisionLossUSD = Number(ethers.formatEther(precisionLossEth)) * 2000;
        console.log('Precision loss (USD at $2000/ETH): $', precisionLossUSD.toFixed(2));
    } else {
        console.log('No precision loss detected (unexpected)');
    }
    console.log('');
}

async function testProtocolAggregation(state) {
    console.log('==========================================');
    console.log('Protocol Aggregation (Aave-like)');
    console.log('==========================================');
    console.log('');
    
    const userDepositAmount = ethers.parseEther('10'); // 10 ETH per user
    const userCount = 1000; // 1000 users
    
    console.log('User deposit count:', userCount);
    console.log('User deposit amount:', ethers.formatEther(userDepositAmount), 'ETH');
    console.log('');
    
    // Simulate protocol staking each deposit individually
    let cumulativeShares = 0n;
    for (let i = 0; i < userCount; i++) {
        const shares = await stETH.getSharesByPooledEth(userDepositAmount);
        cumulativeShares += shares;
        
        // Progress indicator
        if ((i + 1) % 100 === 0) {
            console.log(`  Processed ${i + 1}/${userCount} deposits...`);
        }
    }
    
    const totalDeposited = userDepositAmount * BigInt(userCount);
    const batchShares = await stETH.getSharesByPooledEth(totalDeposited);
    
    console.log('');
    console.log('Total deposited:', ethers.formatEther(totalDeposited), 'ETH');
    console.log('Cumulative shares (individual stakes):', cumulativeShares.toString());
    console.log('Batch shares (single stake):', batchShares.toString());
    
    if (batchShares > cumulativeShares) {
        const precisionLoss = batchShares - cumulativeShares;
        const precisionLossPercent = Number((precisionLoss * 10000n) / batchShares);
        const precisionLossEth = await stETH.getPooledEthByShares(precisionLoss);
        
        console.log('Precision loss (shares):', precisionLoss.toString());
        console.log('Precision loss (%):', (precisionLossPercent / 100).toFixed(8), '%');
        console.log('Precision loss (ETH):', ethers.formatEther(precisionLossEth), 'ETH');
        
        const precisionLossUSD = Number(ethers.formatEther(precisionLossEth)) * 2000;
        console.log('Precision loss (USD at $2000/ETH): $', precisionLossUSD.toFixed(2));
    }
    console.log('');
}

async function testWithdrawalPrecisionLoss(state) {
    console.log('==========================================');
    console.log('Withdrawal Precision Loss');
    console.log('==========================================');
    console.log('');
    
    const depositAmount = ethers.parseEther('1000'); // 1000 ETH
    
    console.log('Deposit amount:', ethers.formatEther(depositAmount), 'ETH');
    
    // Calculate shares received
    const sharesReceived = await stETH.getSharesByPooledEth(depositAmount);
    console.log('Shares received:', sharesReceived.toString());
    
    // Calculate ETH received on withdrawal
    const ethReceived = await stETH.getPooledEthByShares(sharesReceived);
    console.log('ETH received on withdrawal:', ethers.formatEther(ethReceived), 'ETH');
    
    if (depositAmount > ethReceived) {
        const precisionLoss = depositAmount - ethReceived;
        const precisionLossPercent = Number((precisionLoss * 10000n) / depositAmount);
        
        console.log('Precision loss:', precisionLoss.toString(), 'wei');
        console.log('Precision loss (%):', (precisionLossPercent / 100).toFixed(10), '%');
        
        const precisionLossUSD = Number(ethers.formatEther(precisionLoss)) * 2000;
        console.log('Precision loss (USD): $', precisionLossUSD.toFixed(2));
    } else {
        console.log('No precision loss detected');
    }
    console.log('');
}

async function testVariousDepositSizes(state) {
    console.log('==========================================');
    console.log('Various Deposit Sizes');
    console.log('==========================================');
    console.log('');
    
    const depositSizes = [
        { size: ethers.parseEther('1'), count: 100, name: '1 ETH' },
        { size: ethers.parseEther('10'), count: 100, name: '10 ETH' },
        { size: ethers.parseEther('100'), count: 100, name: '100 ETH' },
        { size: ethers.parseEther('500'), count: 100, name: '500 ETH' },
        { size: ethers.parseEther('1000'), count: 100, name: '1000 ETH' },
    ];
    
    for (const test of depositSizes) {
        const totalDeposited = test.size * BigInt(test.count);
        
        // Many individual deposits
        let cumulativeShares = 0n;
        for (let i = 0; i < test.count; i++) {
            cumulativeShares += await stETH.getSharesByPooledEth(test.size);
        }
        
        // Single large deposit
        const singleShares = await stETH.getSharesByPooledEth(totalDeposited);
        
        if (singleShares > cumulativeShares) {
            const precisionLoss = singleShares - cumulativeShares;
            const precisionLossPercent = Number((precisionLoss * 10000n) / singleShares);
            const precisionLossEth = await stETH.getPooledEthByShares(precisionLoss);
            
            console.log(`${test.name} (${test.count} deposits):`);
            console.log(`  Total deposited: ${ethers.formatEther(totalDeposited)} ETH`);
            console.log(`  Cumulative shares: ${cumulativeShares.toString()}`);
            console.log(`  Single deposit shares: ${singleShares.toString()}`);
            console.log(`  Precision loss: ${precisionLoss.toString()} shares`);
            console.log(`  Precision loss (%): ${(precisionLossPercent / 100).toFixed(8)}%`);
            console.log(`  Precision loss (ETH): ${ethers.formatEther(precisionLossEth)} ETH`);
            console.log('');
        }
    }
}

async function main() {
    console.log('Connecting to Ethereum mainnet...');
    console.log('Lido stETH address:', LIDO_STETH);
    console.log('');
    
    try {
        // Test 1: Real protocol state
        const state = await testRealProtocolState();
        
        // Test 2: Many deposits vs single
        await testManyDepositsVsSingle(state);
        
        // Test 3: Protocol aggregation
        await testProtocolAggregation(state);
        
        // Test 4: Withdrawal precision loss
        await testWithdrawalPrecisionLoss(state);
        
        // Test 5: Various deposit sizes
        await testVariousDepositSizes(state);
        
        console.log('==========================================');
        console.log('All tests completed successfully');
        console.log('==========================================');
        
    } catch (error) {
        console.error('Test failed:', error);
        process.exit(1);
    }
}

main();


