// Test: Thousands of Small Transactions
// Simulates submitting thousands of small transactions to demonstrate precision loss accumulation

const { ethers } = require('ethers');

// Simulate Lido state (from Tenderly fork)
const TOTAL_POOLED_ETHER = ethers.parseEther('8631821'); // 8.63M ETH
const TOTAL_SHARES = ethers.parseEther('7081065');       // 7.08M ETH

// Vulnerable function (from StETH.sol:300-304)
function getSharesByPooledEth(ethAmount) {
    return (ethAmount * TOTAL_SHARES) / TOTAL_POOLED_ETHER;
}

console.log('==========================================');
console.log('THOUSANDS OF SMALL TRANSACTIONS TEST');
console.log('==========================================');
console.log('');
console.log(`Total Pooled Ether: ${ethers.formatEther(TOTAL_POOLED_ETHER)} ETH`);
console.log(`Total Shares: ${ethers.formatEther(TOTAL_SHARES)} ETH`);
console.log(`Share Rate: ${Number(TOTAL_SHARES) / Number(TOTAL_POOLED_ETHER)}`);
console.log('');

// Test scenarios
const scenarios = [
    { name: '1 wei deposits', amount: 1n, count: 1000 },
    { name: '1 wei deposits', amount: 1n, count: 10000 },
    { name: '1 wei deposits', amount: 1n, count: 100000 },
    { name: '10 wei deposits', amount: 10n, count: 1000 },
    { name: '100 wei deposits', amount: 100n, count: 1000 },
    { name: '1000 wei deposits', amount: 1000n, count: 1000 },
];

for (const scenario of scenarios) {
    console.log('==========================================');
    console.log(`SCENARIO: ${scenario.count.toLocaleString()} x ${scenario.amount} wei`);
    console.log('==========================================');
    
    const sharesPerDeposit = getSharesByPooledEth(scenario.amount);
    const totalDeposited = scenario.amount * BigInt(scenario.count);
    const totalSharesIfSingle = getSharesByPooledEth(totalDeposited);
    
    // Calculate cumulative shares (each transaction individually)
    let cumulativeShares = 0n;
    let depositsWithZeroShares = 0;
    let depositsWithShares = 0;
    
    for (let i = 0; i < scenario.count; i++) {
        const shares = getSharesByPooledEth(scenario.amount);
        cumulativeShares += shares;
        if (shares === 0n) {
            depositsWithZeroShares++;
        } else {
            depositsWithShares++;
        }
    }
    
    // Calculate ETH values (shares are in wei, need to convert)
    // Share rate: 1 share = totalPooledEther / totalShares ETH
    const shareRate = Number(TOTAL_POOLED_ETHER) / Number(TOTAL_SHARES);
    const cumulativeSharesEth = Number(cumulativeShares) * shareRate / 1e18;
    const totalSharesIfSingleEth = Number(totalSharesIfSingle) * shareRate / 1e18;
    const totalDepositedEth = Number(totalDeposited) / 1e18;
    const precisionLossShares = totalSharesIfSingle - cumulativeShares;
    const precisionLossEth = precisionLossShares * shareRate / 1e18;
    
    console.log(`Deposit Amount: ${scenario.amount} wei`);
    console.log(`Number of Transactions: ${scenario.count.toLocaleString()}`);
    console.log(`Total Deposited: ${totalDeposited.toString()} wei (${totalDepositedEth.toFixed(12)} ETH)`);
    console.log('');
    console.log('Individual Transaction Results:');
    console.log(`  Shares per deposit: ${sharesPerDeposit.toString()} shares`);
    console.log(`  Deposits with 0 shares: ${depositsWithZeroShares.toLocaleString()} (${(depositsWithZeroShares/scenario.count*100).toFixed(2)}%)`);
    console.log(`  Deposits with shares: ${depositsWithShares.toLocaleString()} (${(depositsWithShares/scenario.count*100).toFixed(2)}%)`);
    console.log('');
    console.log('Cumulative Results:');
    console.log(`  Cumulative shares (individual txs): ${cumulativeShares.toString()} shares`);
    console.log(`  Cumulative shares (ETH value): ${cumulativeSharesEth.toFixed(12)} ETH`);
    console.log(`  Total shares if single deposit: ${totalSharesIfSingle.toString()} shares`);
    console.log(`  Total shares (ETH value): ${totalSharesIfSingleEth.toFixed(12)} ETH`);
    console.log(`  Precision Loss: ${precisionLossShares.toString()} shares (${precisionLossEth.toFixed(12)} ETH)`);
    console.log('');
    
    if (cumulativeShares === 0n && totalSharesIfSingle > 0n) {
        console.log('✗ CRITICAL: All deposits lost precision!');
        console.log(`  User deposited: ${totalDeposited.toString()} wei (${totalDepositedEth.toFixed(12)} ETH)`);
        console.log(`  User received: 0 shares (0 ETH)`);
        console.log(`  User should have received: ${totalSharesIfSingle.toString()} shares (${totalSharesIfSingleEth.toFixed(12)} ETH)`);
        console.log(`  User loss: ${totalDeposited.toString()} wei (${totalDepositedEth.toFixed(12)} ETH)`);
    } else if (cumulativeShares < totalSharesIfSingle) {
        console.log('⚠ PARTIAL PRECISION LOSS');
        console.log(`  User deposited: ${totalDeposited.toString()} wei (${totalDepositedEth.toFixed(12)} ETH)`);
        console.log(`  User received: ${cumulativeShares.toString()} shares (${cumulativeSharesEth.toFixed(12)} ETH)`);
        console.log(`  User should have received: ${totalSharesIfSingle.toString()} shares (${totalSharesIfSingleEth.toFixed(12)} ETH)`);
        console.log(`  User loss: ${precisionLossShares.toString()} shares (${precisionLossEth.toFixed(12)} ETH)`);
    } else {
        console.log('✓ No precision loss');
    }
    
    console.log('');
}

// Realistic attack scenario: Bot making many small deposits
console.log('==========================================');
console.log('REALISTIC ATTACK SCENARIO');
console.log('==========================================');
console.log('');

const attackScenarios = [
    { name: 'Bot: 1 wei deposits', amount: 1n, count: 100000, description: 'Bot makes 100k deposits of 1 wei' },
    { name: 'Bot: 1 wei deposits', amount: 1n, count: 1000000, description: 'Bot makes 1M deposits of 1 wei' },
    { name: 'User: DCA with tiny amounts', amount: 1n, count: 365, description: 'User DCA: 1 wei daily for 1 year' },
    { name: 'User: DCA with tiny amounts', amount: 10n, count: 365, description: 'User DCA: 10 wei daily for 1 year' },
];

for (const attack of attackScenarios) {
    console.log(`--- ${attack.description} ---`);
    const sharesPerDeposit = getSharesByPooledEth(attack.amount);
    const totalDeposited = attack.amount * BigInt(attack.count);
    const totalSharesIfSingle = getSharesByPooledEth(totalDeposited);
    
    let cumulativeShares = 0n;
    for (let i = 0; i < attack.count; i++) {
        cumulativeShares += getSharesByPooledEth(attack.amount);
    }
    
    const shareRate = Number(TOTAL_POOLED_ETHER) / Number(TOTAL_SHARES);
    const totalDepositedEth = Number(totalDeposited) / 1e18;
    const cumulativeSharesEth = Number(cumulativeShares) * shareRate / 1e18;
    const totalSharesIfSingleEth = Number(totalSharesIfSingle) * shareRate / 1e18;
    const userLossEth = totalDepositedEth - cumulativeSharesEth;
    
    console.log(`Transactions: ${attack.count.toLocaleString()} x ${attack.amount} wei`);
    console.log(`Total Deposited: ${totalDeposited.toString()} wei (${totalDepositedEth.toFixed(12)} ETH)`);
    console.log(`Shares per deposit: ${sharesPerDeposit.toString()} shares`);
    console.log(`Cumulative shares: ${cumulativeShares.toString()} shares (${cumulativeSharesEth.toFixed(12)} ETH)`);
    console.log(`Expected if single deposit: ${totalSharesIfSingle.toString()} shares (${totalSharesIfSingleEth.toFixed(12)} ETH)`);
    
    if (cumulativeShares === 0n) {
        console.log(`✗ TOTAL LOSS: User loses ${totalDeposited.toString()} wei (${totalDepositedEth.toFixed(12)} ETH)`);
    } else if (cumulativeShares < totalSharesIfSingle) {
        const lossShares = totalSharesIfSingle - cumulativeShares;
        const lossEth = Number(lossShares) * shareRate / 1e18;
        console.log(`⚠ PARTIAL LOSS: User loses ${lossShares.toString()} shares (${lossEth.toFixed(12)} ETH)`);
    } else {
        console.log(`✓ No loss`);
    }
    console.log('');
}

// Calculate gas costs for attack
console.log('==========================================');
console.log('ATTACK COST ANALYSIS');
console.log('==========================================');
console.log('');

const gasPerTx = 50000n; // Estimated gas per deposit
const gasPrice = 20n * 10n**9n; // 20 gwei
const ethPrice = 2000n; // $2000 per ETH

for (const attack of attackScenarios) {
    const totalGas = gasPerTx * BigInt(attack.count);
    const totalGasCost = (totalGas * gasPrice) / 10n**18n;
    const totalGasCostUSD = Number(totalGasCost) * Number(ethPrice);
    
    const shareRate = Number(TOTAL_POOLED_ETHER) / Number(TOTAL_SHARES);
    const totalDeposited = attack.amount * BigInt(attack.count);
    const totalDepositedEth = Number(totalDeposited) / 1e18;
    const totalDepositedUSD = totalDepositedEth * Number(ethPrice);
    
    const sharesPerDeposit = getSharesByPooledEth(attack.amount);
    let cumulativeShares = 0n;
    for (let i = 0; i < attack.count; i++) {
        cumulativeShares += getSharesByPooledEth(attack.amount);
    }
    
    const cumulativeSharesEth = Number(cumulativeShares) * shareRate / 1e18;
    const userLossEth = totalDepositedEth - cumulativeSharesEth;
    const userLossUSD = userLossEth * Number(ethPrice);
    
    console.log(`${attack.description}:`);
    console.log(`  Transactions: ${attack.count.toLocaleString()}`);
    console.log(`  Gas cost: ${Number(totalGasCost).toFixed(6)} ETH ($${totalGasCostUSD.toFixed(2)})`);
    console.log(`  Deposited: ${totalDepositedEth.toFixed(9)} ETH ($${totalDepositedUSD.toFixed(2)})`);
    console.log(`  User loss: ${userLossEth.toFixed(9)} ETH ($${userLossUSD.toFixed(2)})`);
    console.log(`  Total cost: $${(totalGasCostUSD + userLossUSD).toFixed(2)}`);
    console.log(`  Net result: ${userLossUSD > 0 ? 'LOSS' : 'PROFIT'} of $${Math.abs(userLossUSD - totalGasCostUSD).toFixed(2)}`);
    console.log('');
}

console.log('==========================================');
console.log('SUMMARY');
console.log('==========================================');
console.log('');
console.log('Key Findings:');
console.log('- Thousands of 1 wei deposits result in 0 shares');
console.log('- User loses entire deposit amount');
console.log('- Attack is not profitable (gas costs exceed losses)');
console.log('- But demonstrates precision loss vulnerability');
console.log('');

