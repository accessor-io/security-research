// Test Various ETH Amounts for Precision Loss
// Tests different deposit amounts to find all precision loss thresholds

const { ethers } = require('ethers');

// Simulate Lido state (from Tenderly fork)
const TOTAL_POOLED_ETHER = ethers.parseEther('8631821'); // 8.63M ETH
const TOTAL_SHARES = ethers.parseEther('7081065');       // 7.08M ETH

// Vulnerable function (from StETH.sol:300-304)
function getSharesByPooledEth(ethAmount) {
    return (ethAmount * TOTAL_SHARES) / TOTAL_POOLED_ETHER;
}

// Test various amounts up to 1000 ETH
const testAmounts = [
    // Very small amounts (wei)
    1n, 2n, 5n, 10n, 20n, 50n, 100n, 200n, 500n, 1000n,
    // Small amounts (gwei)
    2000n, 5000n, 10000n, 20000n, 50000n, 100000n, 200000n, 500000n, 1000000n,
    // Medium amounts
    ethers.parseEther('0.000001'),  // 1e12 wei
    ethers.parseEther('0.00001'),   // 1e13 wei
    ethers.parseEther('0.0001'),    // 1e14 wei
    ethers.parseEther('0.001'),     // 1e15 wei
    ethers.parseEther('0.01'),      // 1e16 wei
    ethers.parseEther('0.1'),       // 1e17 wei
    ethers.parseEther('1'),         // 1e18 wei
    ethers.parseEther('2'),         // 2 ETH
    ethers.parseEther('5'),         // 5 ETH
    ethers.parseEther('10'),         // 10 ETH
    ethers.parseEther('20'),         // 20 ETH
    ethers.parseEther('50'),         // 50 ETH
    ethers.parseEther('100'),        // 100 ETH
    ethers.parseEther('200'),        // 200 ETH
    ethers.parseEther('500'),        // 500 ETH
    ethers.parseEther('1000'),       // 1000 ETH
];

console.log('==========================================');
console.log('PRECISION LOSS THRESHOLD TESTING');
console.log('==========================================');
console.log('');
console.log(`Total Pooled Ether: ${ethers.formatEther(TOTAL_POOLED_ETHER)} ETH`);
console.log(`Total Shares: ${ethers.formatEther(TOTAL_SHARES)} ETH`);
console.log(`Share Rate: ${Number(TOTAL_SHARES) / Number(TOTAL_POOLED_ETHER)}`);
console.log('');

const shareRate = Number(TOTAL_POOLED_ETHER) / Number(TOTAL_SHARES);
const results = [];

for (const amount of testAmounts) {
    const shares = getSharesByPooledEth(amount);
    const amountEth = Number(amount) / 1e18;
    const sharesEth = Number(shares) * shareRate / 1e18;
    const expectedSharesEth = amountEth * (Number(TOTAL_SHARES) / Number(TOTAL_POOLED_ETHER));
    const precisionLoss = expectedSharesEth - sharesEth;
    const precisionLossPercent = sharesEth > 0 ? (precisionLoss / expectedSharesEth * 100) : 100;
    
    results.push({
        amount: amount.toString(),
        amountEth: amountEth,
        shares: shares.toString(),
        sharesEth: sharesEth,
        expectedSharesEth: expectedSharesEth,
        precisionLoss: precisionLoss,
        precisionLossPercent: precisionLossPercent,
        status: shares === 0n ? 'LOST' : (precisionLossPercent > 1 ? 'PARTIAL' : 'OK')
    });
}

console.log('Amount (wei) | Shares | Expected Shares | Loss % | Status');
console.log('-------------|--------|-----------------|--------|--------');

for (const result of results) {
    const amountStr = result.amount.padStart(12);
    const sharesStr = result.shares.padStart(10);
    const expectedStr = result.expectedSharesEth > 0 ? result.expectedSharesEth.toFixed(6) : '0.000000';
    const lossPercentStr = result.precisionLossPercent.toFixed(2).padStart(6);
    const statusStr = result.status.padStart(6);
    
    console.log(`${amountStr} | ${sharesStr} | ${expectedStr.padStart(15)} | ${lossPercentStr}% | ${statusStr}`);
}

console.log('');
console.log('==========================================');
console.log('PRECISION LOSS THRESHOLDS');
console.log('==========================================');
console.log('');

// Find thresholds
let firstOK = null;
let lastLost = null;
let firstPartial = null;

for (let i = 0; i < results.length; i++) {
    if (results[i].status === 'OK' && firstOK === null) {
        firstOK = i;
    }
    if (results[i].status === 'LOST') {
        lastLost = i;
    }
    if (results[i].status === 'PARTIAL' && firstPartial === null) {
        firstPartial = i;
    }
}

console.log('Threshold Analysis:');
if (firstOK !== null) {
    console.log(`  First amount with shares: ${results[firstOK].amount} wei (${results[firstOK].amountEth.toExponential()} ETH)`);
}
if (lastLost !== null) {
    console.log(`  Last amount with 0 shares: ${results[lastLost].amount} wei (${results[lastLost].amountEth.toExponential()} ETH)`);
}
if (firstPartial !== null) {
    console.log(`  First partial loss: ${results[firstPartial].amount} wei (${results[firstPartial].amountEth.toExponential()} ETH)`);
}
console.log('');

// Test accumulation scenarios
console.log('==========================================');
console.log('ACCUMULATION SCENARIOS');
console.log('==========================================');
console.log('');

const accumulationTests = [
    { name: '1000 x 1 wei', count: 1000, amount: 1n },
    { name: '10000 x 1 wei', count: 10000, amount: 1n },
    { name: '100000 x 1 wei', count: 100000, amount: 1n },
    { name: '1000 x 10 wei', count: 1000, amount: 10n },
    { name: '1000 x 100 wei', count: 1000, amount: 100n },
    { name: '1000 x 1000 wei', count: 1000, amount: 1000n },
    { name: '100 x 0.001 ETH', count: 100, amount: ethers.parseEther('0.001') },
    { name: '100 x 0.01 ETH', count: 100, amount: ethers.parseEther('0.01') },
    { name: '100 x 0.1 ETH', count: 100, amount: ethers.parseEther('0.1') },
    { name: '100 x 1 ETH', count: 100, amount: ethers.parseEther('1') },
    { name: '10 x 10 ETH', count: 10, amount: ethers.parseEther('10') },
    { name: '10 x 100 ETH', count: 10, amount: ethers.parseEther('100') },
];

for (const test of accumulationTests) {
    const sharesPerDeposit = getSharesByPooledEth(test.amount);
    const totalDeposited = test.amount * BigInt(test.count);
    const totalSharesIfSingle = getSharesByPooledEth(totalDeposited);
    
    let cumulativeShares = 0n;
    for (let i = 0; i < test.count; i++) {
        cumulativeShares += getSharesByPooledEth(test.amount);
    }
    
    const totalDepositedEth = Number(totalDeposited) / 1e18;
    const cumulativeSharesEth = Number(cumulativeShares) * shareRate / 1e18;
    const totalSharesIfSingleEth = Number(totalSharesIfSingle) * shareRate / 1e18;
    const precisionLossEth = totalSharesIfSingleEth - cumulativeSharesEth;
    const precisionLossPercent = totalSharesIfSingleEth > 0 ? (precisionLossEth / totalSharesIfSingleEth * 100) : 100;
    
    console.log(`${test.name}:`);
    console.log(`  Total Deposited: ${totalDepositedEth.toFixed(12)} ETH`);
    console.log(`  Shares per deposit: ${sharesPerDeposit.toString()}`);
    console.log(`  Cumulative shares: ${cumulativeShares.toString()} (${cumulativeSharesEth.toFixed(12)} ETH)`);
    console.log(`  Expected if single: ${totalSharesIfSingle.toString()} (${totalSharesIfSingleEth.toFixed(12)} ETH)`);
    console.log(`  Precision Loss: ${precisionLossEth.toFixed(12)} ETH (${precisionLossPercent.toFixed(2)}%)`);
    console.log('');
}

// Test edge cases
console.log('==========================================');
console.log('EDGE CASE TESTING');
console.log('==========================================');
console.log('');

const edgeCases = [
    { name: 'Minimum to get 1 share', amount: null },
    { name: 'Minimum to get 10 shares', amount: null },
    { name: 'Minimum to get 100 shares', amount: null },
    { name: 'Amount that gives exactly 1 share', amount: null },
];

// Calculate minimum amounts
const minFor1Share = (TOTAL_POOLED_ETHER / TOTAL_SHARES) + 1n;
const minFor10Shares = (TOTAL_POOLED_ETHER * 10n / TOTAL_SHARES) + 1n;
const minFor100Shares = (TOTAL_POOLED_ETHER * 100n / TOTAL_SHARES) + 1n;

edgeCases[0].amount = minFor1Share;
edgeCases[1].amount = minFor10Shares;
edgeCases[2].amount = minFor100Shares;

// Find amount that gives exactly 1 share
let exact1Share = null;
for (let amount = 1n; amount < 1000000n; amount++) {
    const shares = getSharesByPooledEth(amount);
    if (shares === 1n) {
        exact1Share = amount;
        break;
    }
}
edgeCases[3].amount = exact1Share || 0n;

for (const edgeCase of edgeCases) {
    if (edgeCase.amount === null || edgeCase.amount === 0n) continue;
    
    const shares = getSharesByPooledEth(edgeCase.amount);
    const amountEth = Number(edgeCase.amount) / 1e18;
    const sharesEth = Number(shares) * shareRate / 1e18;
    
    console.log(`${edgeCase.name}:`);
    console.log(`  Amount: ${edgeCase.amount.toString()} wei (${amountEth.toFixed(12)} ETH)`);
    console.log(`  Shares: ${shares.toString()} (${sharesEth.toFixed(12)} ETH)`);
    console.log('');
}

console.log('==========================================');
console.log('SUMMARY');
console.log('==========================================');
console.log('');
console.log('Precision Loss Thresholds:');
if (firstOK !== null) {
    console.log(`  Complete loss: Deposits < ${results[firstOK].amount} wei`);
    console.log(`  Safe threshold: Deposits >= ${results[firstOK].amount} wei`);
}
if (firstPartial !== null) {
    console.log(`  Partial loss starts: Deposits < ${results[firstPartial].amount} wei`);
}
console.log('');

// Analyze large amount precision loss
console.log('==========================================');
console.log('LARGE AMOUNT PRECISION ANALYSIS');
console.log('==========================================');
console.log('');

const largeAmounts = results.filter(r => {
    const amountEth = Number(r.amount) / 1e18;
    return amountEth >= 1.0;
});

if (largeAmounts.length > 0) {
    console.log('Large Amounts (>= 1 ETH):');
    console.log('Amount (ETH) | Shares | Expected | Loss % | Status');
    console.log('-------------|--------|----------|--------|--------');
    
    for (const result of largeAmounts) {
        const amountEth = Number(result.amount) / 1e18;
        const sharesEth = Number(result.shares) * shareRate / 1e18;
        const expectedEth = result.expectedSharesEth;
        const lossPercent = result.precisionLossPercent.toFixed(6);
        const statusStr = result.status.padStart(6);
        
        console.log(`${amountEth.toFixed(2).padStart(12)} | ${result.shares.padStart(8)} | ${expectedEth.toFixed(6).padStart(8)} | ${lossPercent.padStart(6)}% | ${statusStr}`);
    }
    console.log('');
}

// Find maximum precision loss at large amounts
let maxLoss = null;
let maxLossAmount = null;
for (const result of results) {
    const amountEth = Number(result.amount) / 1e18;
    if (amountEth >= 1.0 && result.precisionLossPercent > (maxLoss?.precisionLossPercent || 0)) {
        maxLoss = result;
        maxLossAmount = amountEth;
    }
}

if (maxLoss) {
    console.log(`Maximum precision loss at large amounts:`);
    console.log(`  Amount: ${maxLossAmount.toFixed(2)} ETH (${maxLoss.amount} wei)`);
    console.log(`  Loss: ${maxLoss.precisionLossPercent.toFixed(6)}%`);
    console.log(`  Shares received: ${maxLoss.shares}`);
    console.log(`  Expected shares: ${maxLoss.expectedSharesEth.toFixed(6)}`);
    console.log('');
}

// Additional precision loss analysis
console.log('==========================================');
console.log('DETAILED PRECISION LOSS ANALYSIS');
console.log('==========================================');
console.log('');

// Test specific problematic ranges
const problematicRanges = [
    { start: 1n, end: 10n, step: 1n, name: '1-10 wei' },
    { start: 10n, end: 100n, step: 10n, name: '10-100 wei' },
    { start: 100n, end: 1000n, step: 100n, name: '100-1000 wei' },
    { start: 1000n, end: 10000n, step: 1000n, name: '1000-10000 wei' },
    { start: ethers.parseEther('0.001'), end: ethers.parseEther('0.01'), step: ethers.parseEther('0.001'), name: '0.001-0.01 ETH' },
    { start: ethers.parseEther('0.01'), end: ethers.parseEther('0.1'), step: ethers.parseEther('0.01'), name: '0.01-0.1 ETH' },
    { start: ethers.parseEther('0.1'), end: ethers.parseEther('1'), step: ethers.parseEther('0.1'), name: '0.1-1 ETH' },
    { start: ethers.parseEther('1'), end: ethers.parseEther('10'), step: ethers.parseEther('1'), name: '1-10 ETH' },
    { start: ethers.parseEther('10'), end: ethers.parseEther('100'), step: ethers.parseEther('10'), name: '10-100 ETH' },
    { start: ethers.parseEther('100'), end: ethers.parseEther('1000'), step: ethers.parseEther('100'), name: '100-1000 ETH' },
];

for (const range of problematicRanges) {
    console.log(`Range: ${range.name}`);
    let zeroShares = 0;
    let partialLoss = 0;
    let totalLoss = 0n;
    
    for (let amount = range.start; amount <= range.end; amount += range.step) {
        const shares = getSharesByPooledEth(amount);
        const expectedShares = (amount * TOTAL_SHARES) / TOTAL_POOLED_ETHER;
        const loss = expectedShares - shares;
        
        if (shares === 0n) {
            zeroShares++;
            totalLoss += expectedShares;
        } else if (loss > 0n) {
            partialLoss++;
            totalLoss += loss;
        }
    }
    
    const count = Number((range.end - range.start) / range.step) + 1;
    console.log(`  Zero shares: ${zeroShares}/${count} (${(zeroShares/count*100).toFixed(1)}%)`);
    console.log(`  Partial loss: ${partialLoss}/${count} (${(partialLoss/count*100).toFixed(1)}%)`);
    console.log(`  Total shares lost: ${totalLoss.toString()}`);
    console.log('');
}

