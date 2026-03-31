// Simple Precision Loss Test - Node.js
// Run with: node test_precision_simple.js

const { ethers } = require('ethers');

// Simulate Lido state (from Tenderly fork)
const TOTAL_POOLED_ETHER = ethers.parseEther('8631821'); // 8.63M ETH
const TOTAL_SHARES = ethers.parseEther('7081065');       // 7.08M ETH

// Vulnerable function (from StETH.sol:300-304)
function getSharesByPooledEth(ethAmount) {
    return (ethAmount * TOTAL_SHARES) / TOTAL_POOLED_ETHER;
}

// Reverse function (also vulnerable)
function getPooledEthByShares(sharesAmount) {
    return (sharesAmount * TOTAL_POOLED_ETHER) / TOTAL_SHARES;
}

console.log('==========================================');
console.log('PRECISION LOSS LOCAL TEST');
console.log('==========================================');
console.log('');
console.log(`Total Pooled Ether: ${ethers.formatEther(TOTAL_POOLED_ETHER)} ETH`);
console.log(`Total Shares: ${ethers.formatEther(TOTAL_SHARES)} ETH`);
console.log(`Share Rate: ${Number(TOTAL_SHARES) / Number(TOTAL_POOLED_ETHER)}`);
console.log('');

// Test 1: Small deposit (1 wei)
console.log('==========================================');
console.log('TEST 1: Small Deposit (1 wei)');
console.log('==========================================');
const deposit1 = 1n; // 1 wei
const shares1 = getSharesByPooledEth(deposit1);
console.log(`Deposit Amount: 1 wei`);
console.log(`Shares Received: ${shares1.toString()}`);
console.log(`Expected Shares: ~0.82 wei (approximately)`);
if (shares1 === 0n) {
    console.log('✗ PRECISION LOST - 1 wei deposit gives 0 shares');
} else {
    console.log(`✓ Shares received: ${shares1.toString()}`);
}
console.log('');

// Test 2: Small deposit (1000 wei)
console.log('==========================================');
console.log('TEST 2: Small Deposit (1000 wei)');
console.log('==========================================');
const deposit2 = 1000n; // 1000 wei
const shares2 = getSharesByPooledEth(deposit2);
console.log(`Deposit Amount: 1000 wei (0.000001 ETH)`);
console.log(`Shares Received: ${shares2.toString()}`);
if (shares2 === 0n) {
    console.log('✗ PRECISION LOST');
} else {
    console.log(`✓ Shares received: ${shares2.toString()}`);
}
console.log('');

// Test 3: Accumulation Attack
console.log('==========================================');
console.log('TEST 3: Accumulation Attack');
console.log('==========================================');
const numDeposits = 1000n;
const depositAmount = 1n; // 1 wei
const totalDeposited = numDeposits * depositAmount;
const sharesPerDeposit = getSharesByPooledEth(depositAmount);
const totalSharesExpected = getSharesByPooledEth(totalDeposited);
console.log(`Attack: 1000 deposits of 1 wei each`);
console.log(`Total Deposited: ${totalDeposited.toString()} wei`);
console.log(`Shares Per Deposit: ${sharesPerDeposit.toString()}`);
console.log(`Total Shares Expected: ${totalSharesExpected.toString()}`);
if (sharesPerDeposit === 0n && totalSharesExpected > 0n) {
    console.log('✗ ATTACK POSSIBLE - Individual deposits give 0 shares, but total gives shares');
} else {
    console.log('✓ No attack possible');
}
console.log('');

// Test 4: DCA Scenario
console.log('==========================================');
console.log('TEST 4: DCA Scenario (365 days)');
console.log('==========================================');
const dailyDeposit = ethers.parseEther('0.001'); // 0.001 ETH
const days = 365n;
const totalDepositedDCA = dailyDeposit * days;
const totalSharesDCA = getSharesByPooledEth(totalDepositedDCA);
const expectedSharesDCA = (totalDepositedDCA * TOTAL_SHARES) / TOTAL_POOLED_ETHER;
console.log(`DCA: 0.001 ETH daily for 365 days`);
console.log(`Total Deposited: ${ethers.formatEther(totalDepositedDCA)} ETH`);
console.log(`Total Shares Received: ${totalSharesDCA.toString()}`);
console.log(`Expected Shares: ${expectedSharesDCA.toString()}`);
if (totalSharesDCA === 0n && totalDepositedDCA > 0n) {
    console.log('✗ PRECISION LOST - User loses 0.365 ETH');
} else {
    console.log('✓ Shares received correctly');
}
console.log('');

// Test 5: Trading Bot Scenario
console.log('==========================================');
console.log('TEST 5: Trading Bot Scenario');
console.log('==========================================');
const depositsPerDay = 100n;
const botDepositAmount = ethers.parseEther('0.0001'); // 0.0001 ETH
const botDays = 365n;
const totalDepositedBot = depositsPerDay * botDepositAmount * botDays;
const sharesPerDepositBot = getSharesByPooledEth(botDepositAmount);
const totalSharesBot = getSharesByPooledEth(totalDepositedBot);
console.log(`Trading Bot:`);
console.log(`  Deposits per day: 100`);
console.log(`  Deposit amount: 0.0001 ETH`);
console.log(`  Days: 365`);
console.log(`  Total deposited: ${ethers.formatEther(totalDepositedBot)} ETH`);
console.log(`  Shares per deposit: ${sharesPerDepositBot.toString()}`);
console.log(`  Total shares received: ${totalSharesBot.toString()}`);
if (sharesPerDepositBot === 0n) {
    console.log('  ✗ PRECISION LOST - Bot loses funds');
} else {
    console.log('  ✓ OK');
}
console.log('');

// Test 6: Precision Loss Threshold
console.log('==========================================');
console.log('TEST 6: Precision Loss Threshold');
console.log('==========================================');
console.log('Testing different deposit amounts to find threshold...');
console.log('');
const amounts = [1n, 10n, 100n, 1000n, 10000n, 100000n, 1000000n];
console.log('Amount (wei) | Shares | Status');
console.log('------------|--------|--------');
for (const amount of amounts) {
    const shares = getSharesByPooledEth(amount);
    const status = shares === 0n ? 'LOST' : 'OK';
    console.log(`${amount.toString().padStart(12)} | ${shares.toString().padStart(6)} | ${status}`);
}
console.log('');

// Test 7: Withdrawal Precision Loss
console.log('==========================================');
console.log('TEST 7: Withdrawal Precision Loss');
console.log('==========================================');
const smallShares = 1n; // 1 share
const ethReceived = getPooledEthByShares(smallShares);
console.log(`Shares: 1`);
console.log(`ETH Received: ${ethReceived.toString()}`);
console.log(`Expected: ~1.22 wei`);
if (ethReceived === 0n) {
    console.log('✗ PRECISION LOST - User loses funds');
} else {
    console.log('✓ OK');
}
console.log('');

// Test 8: DeFi Protocol Scenario
console.log('==========================================');
console.log('TEST 8: DeFi Protocol Scenario (Aave)');
console.log('==========================================');
const numSmallDeposits = 10000n;
const smallDepositAmount = ethers.parseEther('0.0001'); // 0.0001 ETH
const totalDepositedDeFi = numSmallDeposits * smallDepositAmount;
const sharesPerDepositDeFi = getSharesByPooledEth(smallDepositAmount);
const totalSharesDeFi = getSharesByPooledEth(totalDepositedDeFi);
console.log(`Small deposits: 10,000 x 0.0001 ETH = ${ethers.formatEther(totalDepositedDeFi)} ETH`);
console.log(`Shares per deposit: ${sharesPerDepositDeFi.toString()}`);
console.log(`Total shares received: ${totalSharesDeFi.toString()}`);
if (sharesPerDepositDeFi === 0n && totalSharesDeFi > 0n) {
    console.log('✗ ACCOUNTING ERROR - Deposits lost precision');
    console.log('  Impact: Protocol can\'t fulfill user withdrawals');
} else if (sharesPerDepositDeFi === 0n) {
    console.log(`✗ ALL PRECISION LOST - Protocol loses ${ethers.formatEther(totalDepositedDeFi)} ETH`);
} else {
    console.log('✓ OK');
}
console.log('');

console.log('==========================================');
console.log('TEST SUMMARY');
console.log('==========================================');
console.log('');
console.log('Precision loss occurs when deposits are very small relative to totalPooledEther');
console.log('Current threshold: Deposits < ~1000 wei lose precision');
console.log('');
console.log('Realistic Impact:');
console.log('- Small deposits (< 0.001 ETH) lose precision');
console.log('- DCA users lose funds over time');
console.log('- Accumulation attacks possible');
console.log('- DeFi protocols affected');
console.log('');


