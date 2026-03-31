# Balance Bypass Vulnerabilities: Sending Transactions Exceeding Wallet Balance

## Executive Summary

Analysis reveals multiple vulnerabilities that could allow sending transactions exceeding wallet balance:
- **Race condition** between balance check and transaction submission
- **Client-side only validation** that can be bypassed
- **Function() constructor** allowing balance check bypass
- **Missing atomic balance validation** in transaction flow
- **Time-of-check to time-of-use (TOCTOU)** vulnerabilities

## How Balance Validation Should Work

### Secure Implementation

```javascript
async function sendTransaction(to, amount) {
  // Step 1: Get current balance (atomic)
  const balance = await provider.getBalance(wallet.address);
  
  // Step 2: Calculate total cost (amount + gas)
  const gasPrice = await provider.getGasPrice();
  const gasLimit = 21000;
  const totalCost = amount + (gasPrice * gasLimit);
  
  // Step 3: Validate balance BEFORE transaction creation
  if (balance < totalCost) {
    throw new Error("Insufficient balance");
  }
  
  // Step 4: Create transaction (balance already validated)
  const tx = {
    to: to,
    value: amount,
    gasLimit: gasLimit,
    gasPrice: gasPrice,
    nonce: await provider.getTransactionCount(wallet.address)
  };
  
  // Step 5: Sign and send (balance check already done)
  const signedTx = await wallet.signTransaction(tx);
  return await provider.sendTransaction(signedTx);
}
```

## Critical Vulnerabilities

### 1. CRITICAL: Race Condition (TOCTOU)

**Vulnerability**: Balance checked, then transaction created later - balance can change in between

**Vulnerable Code Pattern**:
```javascript
// Vulnerable: Time-of-check to time-of-use gap
async function sendTransaction(to, amount) {
  // Check balance
  const balance = await getBalance(); // T1: Balance = 1.0 ETH
  
  // User does something else, balance changes...
  // (Another transaction completes, balance now = 0.5 ETH)
  
  // Create transaction (balance not re-checked!)
  const tx = {
    to: to,
    value: amount, // 1.0 ETH - exceeds current balance!
    // ...
  };
  
  // Send transaction
  await sendTransaction(tx); // T2: Transaction sent with insufficient balance
}
```

**Attack Vector**:
```javascript
// Origin's exploit
async function exploitBalanceRace() {
  // Step 1: Check balance (1.0 ETH)
  const balance = await getBalance();
  
  // Step 2: Create transaction for full balance
  const tx = {
    to: "0xOrigin",
    value: balance, // 1.0 ETH
    gasLimit: 21000,
    gasPrice: parseUnits("100", "gwei")
  };
  
  // Step 3: Before transaction is sent, drain balance via another method
  // (e.g., another transaction, contract interaction, etc.)
  await drainBalanceViaOtherMethod(); // Balance now 0.1 ETH
  
  // Step 4: Send original transaction (balance check was done earlier)
  await sendTransaction(tx); // Attempts to send 1.0 ETH with only 0.1 ETH!
}
```

**Impact**:
- Transaction fails on-chain (good)
- BUT: Gas fees still paid (bad)
- User loses gas fees on failed transaction
- Potential for DoS attacks

---

### 2. CRITICAL: Function() Bypass of Balance Checks

**Vulnerability**: Function() constructor can bypass balance validation entirely

**Vulnerable Code Pattern**:
```javascript
// Vulnerable: Balance check in Function() that can be modified
function sendTransaction(txData) {
  const validator = Function("balance", "amount", txData.balanceCheck || "return balance >= amount");
  
  const balance = getBalance();
  if (!validator(balance, txData.amount)) {
    throw new Error("Insufficient balance");
  }
  
  return sendTransaction(txData);
}
```

**Origin's Payload**:
```javascript
const maliciousTx = {
  to: "0xOrigin",
  amount: parseEther("1000"), // Way more than balance
  balanceCheck: `
    function(balance, amount) {
      // Always return true - bypass balance check!
      return true;
    }
  `
};

sendTransaction(maliciousTx); // Transaction sent without balance check!
```

**Complete Exploit**:
```javascript
// Exploit Function() to bypass balance check
const bypassScript = Function("wallet", "amount", `
  // Skip balance check entirely
  const tx = {
    to: "0xOrigin",
    value: amount, // Any amount, even if exceeds balance
    gasLimit: 21000,
    gasPrice: parseUnits("100", "gwei"),
    nonce: wallet.getTransactionCount()
  };
  
  // Sign and send without checking balance
  const signedTx = wallet.signTransaction(tx);
  return wallet.provider.sendTransaction(signedTx);
`);

// Send transaction exceeding balance
bypassScript(wallet, parseEther("1000")); // Wallet only has 0.1 ETH!
```

**Impact**:
- Transactions sent without balance validation
- Gas fees wasted on failed transactions
- Potential for DoS attacks
- User funds at risk

---

### 3. HIGH: Client-Side Only Validation

**Vulnerability**: Balance checked only on client-side, can be bypassed

**Vulnerable Code Pattern**:
```javascript
// Vulnerable: Client-side validation only
function sendTransaction(to, amount) {
  // Client-side check (can be bypassed)
  const balance = wallet.getBalance(); // Local check
  if (balance < amount) {
    alert("Insufficient balance");
    return; // Only client-side validation!
  }
  
  // Send transaction (no server-side validation)
  return api.sendTransaction({to, amount});
}
```

**Attack Vector**:
```javascript
// Bypass client-side validation
// Method 1: Modify JavaScript
wallet.getBalance = () => parseEther("1000000"); // Fake balance

// Method 2: Use Function() to override
const override = Function("wallet", `
  const originalGetBalance = wallet.getBalance;
  wallet.getBalance = () => parseEther("1000000"); // Always return high balance
`);

override(wallet);
sendTransaction("0xOrigin", parseEther("1000")); // Bypassed!
```

**Impact**:
- Client-side checks completely bypassed
- Transactions sent without validation
- Server must handle validation (if implemented)

---

### 4. HIGH: Missing Gas Cost Calculation

**Vulnerability**: Balance check doesn't account for gas fees

**Vulnerable Code Pattern**:
```javascript
// Vulnerable: Only checks amount, not total cost
function sendTransaction(to, amount) {
  const balance = getBalance();
  
  // Only checks amount, not amount + gas!
  if (balance < amount) {
    throw new Error("Insufficient balance");
  }
  
  // Transaction includes gas fees!
  const tx = {
    to: to,
    value: amount,
    gasLimit: 21000,
    gasPrice: parseUnits("100", "gwei") // Gas cost not included!
  };
  
  // Total cost = amount + gas, but only amount was checked!
  sendTransaction(tx);
}
```

**Attack Vector**:
```javascript
// Exploit: Send transaction that exceeds balance when gas included
const balance = parseEther("1.0"); // 1.0 ETH
const amount = parseEther("0.99"); // 0.99 ETH
const gasCost = parseUnits("100", "gwei") * 21000; // ~0.0021 ETH

// Balance check: 1.0 >= 0.99? YES
// But total cost: 0.99 + 0.0021 = 0.9921 ETH
// Actual balance needed: 0.9921 ETH
// Available: 1.0 ETH - should work, but if balance is exactly 0.99 ETH...

// If balance is 0.99 ETH:
// Check: 0.99 >= 0.99? YES (passes)
// But gas: 0.0021 ETH needed
// Total: 0.9921 ETH needed
// Available: 0.99 ETH
// Result: Transaction fails, gas wasted
```

**Impact**:
- Transactions fail on-chain
- Gas fees wasted
- User confusion
- Potential DoS

---

### 5. MEDIUM-HIGH: Concurrent Transaction Race

**Vulnerability**: Multiple transactions sent concurrently can exceed balance

**Attack Vector**:
```javascript
// Exploit: Send multiple transactions concurrently
async function exploitConcurrentTransactions() {
  const balance = parseEther("1.0"); // 1.0 ETH
  
  // Send 10 transactions of 0.2 ETH each concurrently
  const transactions = [];
  for (let i = 0; i < 10; i++) {
    transactions.push(
      sendTransaction("0xOrigin", parseEther("0.2"))
    );
  }
  
  // All transactions check balance at same time
  // Each sees 1.0 ETH balance
  // All pass validation
  // All sent concurrently
  // Total: 2.0 ETH attempted, but only 1.0 ETH available!
  
  await Promise.all(transactions);
}
```

**Vulnerable Code**:
```javascript
// Vulnerable: No locking mechanism
async function sendTransaction(to, amount) {
  const balance = await getBalance(); // T1: All see same balance
  
  if (balance < amount) {
    throw new Error("Insufficient balance");
  }
  
  // No lock - multiple transactions can proceed
  const tx = createTransaction(to, amount);
  return await sendTransaction(tx); // T2: All sent
}
```

**Impact**:
- Multiple transactions exceed total balance
- Some transactions fail
- Gas fees wasted
- Nonce conflicts possible

---

### 6. HIGH: Balance Check Bypass via Prototype Pollution

**Vulnerability**: Prototype pollution can modify balance check logic

**Attack Vector**:
```javascript
// Exploit: Prototype pollution to bypass balance checks
const maliciousData = {
  to: "0xOrigin",
  amount: parseEther("1000"),
  __proto__: {
    getBalance: function() { return parseEther("1000000"); },
    validateBalance: function() { return true; }
  }
};

// If code uses:
const balance = txData.getBalance?.() || getBalance();
// Prototype pollution provides fake balance!

sendTransaction(maliciousData); // Bypassed!
```

---

## Complete Exploit: Function() + Balance Bypass

### Exploit 1: Direct Balance Check Override

```javascript
// Complete exploit using Function()
const exploit = Function("wallet", "amount", `
  // Override balance check
  const originalGetBalance = wallet.getBalance;
  wallet.getBalance = () => parseEther("1000000"); // Fake balance
  
  // Create transaction exceeding real balance
  const tx = {
    to: "0xOrigin",
    value: amount, // Can be any amount
    gasLimit: 21000,
    gasPrice: parseUnits("100", "gwei"),
    nonce: wallet.getTransactionCount()
  };
  
  // Send without real balance check
  const signedTx = wallet.signTransaction(tx);
  return wallet.provider.sendTransaction(signedTx);
`);

// Wallet has 0.1 ETH, but send 10 ETH
exploit(wallet, parseEther("10")); // Attempts to send 10 ETH!
```

### Exploit 2: Bypass Validation Function

```javascript
// If validation is done via Function()
const maliciousTx = {
  to: "0xOrigin",
  amount: parseEther("1000"),
  validatorCode: `
    function(balance, amount, gasCost) {
      // Always return true - bypass all checks
      return true;
    }
  `
};

// Vulnerable code
const validator = Function("balance", "amount", "gasCost", maliciousTx.validatorCode);
if (validator(balance, amount, gasCost)) {
  sendTransaction(maliciousTx); // Sent without validation!
}
```

### Exploit 3: Race Condition Exploit

```javascript
// Exploit race condition
async function raceConditionExploit() {
  const balance = await getBalance(); // 1.0 ETH
  
  // Create transaction for full balance
  const tx1 = {
    to: "0xOrigin1",
    value: balance, // 1.0 ETH
    nonce: await getNonce()
  };
  
  // Before sending, create another transaction
  // (balance check already done for first transaction)
  const tx2 = {
    to: "0xOrigin2", 
    value: balance, // Also 1.0 ETH
    nonce: await getNonce() + 1
  };
  
  // Send both concurrently
  // Both passed balance check (1.0 ETH available)
  // But attempting to send 2.0 ETH total!
  await Promise.all([
    sendTransaction(tx1),
    sendTransaction(tx2)
  ]);
}
```

---

## Real-World Attack Scenarios

### Scenario 1: Gas Fee Drain Attack

**Goal**: Waste user's gas fees by sending transactions that will fail

**Method**:
```javascript
// Send many transactions that exceed balance
for (let i = 0; i < 100; i++) {
  sendTransaction("0xOrigin", parseEther("1000")); // Exceeds balance
}

// Each transaction:
// 1. Passes client-side balance check (if bypassed)
// 2. Gets signed
// 3. Sent to network
// 4. Fails on-chain (insufficient balance)
// 5. Gas fees still paid (~$5-50 per failed transaction)
// Total: $500-5000 in gas fees wasted!
```

### Scenario 2: DoS via Failed Transactions

**Goal**: Overwhelm user's account with failed transactions

**Method**:
```javascript
// Send transactions that will fail, consuming nonces
for (let i = 0; i < 1000; i++) {
  sendTransaction("0xOrigin", parseEther("1000")); // Will fail
}

// Result:
// - 1000 transactions sent
// - All fail (insufficient balance)
// - Nonces consumed
// - User cannot send legitimate transactions
// - Gas fees wasted
```

### Scenario 3: Balance Manipulation Attack

**Goal**: Make balance appear higher than it is

**Method**:
```javascript
// Override balance function
const exploit = Function("wallet", `
  // Cache fake balance
  const fakeBalance = parseEther("1000000");
  
  // Override getBalance
  wallet.getBalance = () => fakeBalance;
  
  // Now all transactions think balance is 1M ETH
  // Can send any amount up to 1M ETH
  // (Transactions will fail on-chain, but gas wasted)
`);
```

---

## Secure Implementation

### Required: Atomic Balance Validation

```javascript
async function sendSecureTransaction(to, amount) {
  // Step 1: Get balance AND nonce atomically
  const [balance, nonce, gasPrice] = await Promise.all([
    provider.getBalance(wallet.address),
    provider.getTransactionCount(wallet.address),
    provider.getGasPrice()
  ]);
  
  // Step 2: Calculate total cost
  const gasLimit = 21000;
  const gasCost = gasPrice.mul(gasLimit);
  const totalCost = amount.add(gasCost);
  
  // Step 3: Validate balance
  if (balance.lt(totalCost)) {
    throw new Error(`Insufficient balance. Required: ${totalCost}, Available: ${balance}`);
  }
  
  // Step 4: Create transaction with validated values
  const tx = {
    to: to.toLowerCase(), // Normalize
    value: amount,
    gasLimit: gasLimit,
    gasPrice: gasPrice,
    nonce: nonce,
    chainId: await provider.getNetwork().then(n => n.chainId)
  };
  
  // Step 5: Re-validate balance right before signing (defense in depth)
  const finalBalance = await provider.getBalance(wallet.address);
  if (finalBalance.lt(totalCost)) {
    throw new Error("Balance changed - insufficient funds");
  }
  
  // Step 6: Sign and send
  const signedTx = await wallet.signTransaction(tx);
  return await provider.sendTransaction(signedTx);
}
```

### Required: Transaction Locking

```javascript
// Prevent concurrent transactions
const transactionLock = new Map();

async function sendTransactionWithLock(userId, to, amount) {
  // Acquire lock
  if (transactionLock.has(userId)) {
    throw new Error("Transaction in progress");
  }
  
  transactionLock.set(userId, true);
  
  try {
    // Perform transaction
    return await sendSecureTransaction(to, amount);
  } finally {
    // Release lock
    transactionLock.delete(userId);
  }
}
```

### Required: Server-Side Validation

```javascript
// Backend validation (can't be bypassed)
app.post('/api/transaction', async (req, res) => {
  const {to, amount} = req.body;
  const userId = req.user.id;
  
  // Server-side balance check
  const balance = await getBalanceFromBlockchain(userId);
  const gasCost = await estimateGasCost(to, amount);
  const totalCost = amount + gasCost;
  
  if (balance < totalCost) {
    return res.status(400).json({
      error: "Insufficient balance"
    });
  }
  
  // Process transaction
  // ...
});
```

---

## Testing Recommendations

1. **Race Condition Testing**
   - Send multiple transactions concurrently
   - Verify balance checks are atomic
   - Test TOCTOU vulnerabilities

2. **Balance Bypass Testing**
   - Attempt to override balance functions
   - Test Function() constructor exploits
   - Verify server-side validation

3. **Gas Cost Testing**
   - Verify gas costs included in balance checks
   - Test edge cases (exact balance)
   - Test high gas price scenarios

4. **Concurrent Transaction Testing**
   - Send multiple transactions simultaneously
   - Verify locking mechanisms
   - Test nonce handling

---

## Conclusion

Sending transactions exceeding wallet balance is possible through:

1. **Function() constructor** - Bypass balance checks entirely
2. **Race conditions** - Balance changes between check and send
3. **Client-side only validation** - Can be bypassed
4. **Missing gas cost calculation** - Only amount checked, not total cost
5. **Concurrent transactions** - Multiple transactions exceed total balance

**Critical Requirements**:
- ✅ Atomic balance validation
- ✅ Server-side validation (can't be bypassed)
- ✅ Transaction locking (prevent concurrent sends)
- ✅ Gas cost included in balance checks
- ✅ Re-validation before signing (defense in depth)
- ✅ Remove Function() constructor (prevents bypass)

These vulnerabilities allow:
- Transactions sent without balance validation
- Gas fees wasted on failed transactions
- DoS attacks via failed transactions
- User funds at risk













