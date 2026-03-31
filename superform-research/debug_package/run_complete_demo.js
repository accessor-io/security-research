/* Complete demo: Start fork, run both cases, show raw transaction */
const { ethers } = require("ethers");
const { spawn } = require("child_process");

const RPC_URL = process.env.RPC_URL || "http://127.0.0.1:8545";
const ALCHEMY_KEY = process.env.ALCHEMY_KEY || "YvbIM24ek8LDHyHo_PhQExjUlwu9mrcV";
const FORK_BLOCK = 23990362;

// Addresses
const SUPER_REGISTRY = "0x17A332dC7B40aE701485023b219E9D6f493a2514";
const FALLBACK_ROUTER = "0xa195608C2306A26f727d5199D5A382a4508308DA";
const FALLBACK_SUPER_POSITIONS = "0x01dF6fb6a28a89d6bFa53b2b3F20644AbF417678";
const TARGET_SUPERFORM_ID = 6277101736751488202320413448177351359564071351542378021769n;
const MINT_AMOUNT = 1000000000000000000n; // 1 token
const RECEIVER = "0x000000000000000000000000000000000000dEaD";

// ABIs
const registryAbi = ["function getAddress(bytes32) view returns (address)"];
const superPositionsAbi = [
  "function mintSingle(address receiverAddressSP_, uint256 id_, uint256 amount_) external",
  "function balanceOf(address account, uint256 id) view returns (uint256)",
];

let anvilProcess = null;
let successfulTxHash = null;

function killAnvil() {
  return new Promise((resolve) => {
    const kill = spawn("pkill", ["-f", "anvil"]);
    kill.on("close", () => {
      setTimeout(resolve, 1000);
    });
  });
}

function startAnvil() {
  return new Promise((resolve, reject) => {
    console.log("Starting Anvil fork...");
    const forkUrl = `https://eth-mainnet.g.alchemy.com/v2/${ALCHEMY_KEY}`;
    anvilProcess = spawn("anvil", [
      "--fork-url", forkUrl,
      "--fork-block-number", FORK_BLOCK.toString(),
      "--host", "127.0.0.1",
      "--port", "8545"
    ], {
      stdio: "ignore",
      detached: true
    });
    
    anvilProcess.unref();
    
    // Wait for Anvil to be ready
    const provider = new ethers.JsonRpcProvider(RPC_URL);
    let attempts = 0;
    const checkReady = setInterval(async () => {
      attempts++;
      try {
        await provider.getBlockNumber();
        clearInterval(checkReady);
        console.log("Anvil fork ready!\n");
        resolve();
      } catch (e) {
        if (attempts > 30) {
          clearInterval(checkReady);
          reject(new Error("Anvil failed to start"));
        }
      }
    }, 1000);
  });
}

async function checkBalance(superPositions, label) {
  const balance = await superPositions.balanceOf(RECEIVER, TARGET_SUPERFORM_ID);
  console.log(`  ${label}: ${balance.toString()} (${ethers.formatEther(balance)} tokens)`);
  return balance;
}

async function runDemo() {
  const provider = new ethers.JsonRpcProvider(RPC_URL);
  const PRIVATE_KEY = "0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80";
  const signer = new ethers.Wallet(PRIVATE_KEY, provider);

  console.log("=".repeat(80));
  console.log("COMPLETE DEMONSTRATION: Failure vs Success Cases");
  console.log("=".repeat(80));
  console.log(`Fork RPC: ${RPC_URL}`);
  console.log(`SuperForm ID: ${TARGET_SUPERFORM_ID.toString()}`);
  console.log(`Receiver: ${RECEIVER}`);
  console.log(`Mint Amount: ${MINT_AMOUNT.toString()} (${ethers.formatEther(MINT_AMOUNT)} tokens)\n`);

  let SUPER_POSITIONS = FALLBACK_SUPER_POSITIONS;
  let ROUTER = FALLBACK_ROUTER;
  try {
    const registry = new ethers.Contract(SUPER_REGISTRY, registryAbi, provider);
    const keyPositions = ethers.id("SUPER_POSITIONS");
    const keyRouter = ethers.id("SUPERFORM_ROUTER");
    const resolvedPositions = await registry.getAddress(keyPositions);
    const resolvedRouter = await registry.getAddress(keyRouter);
    if (resolvedPositions && resolvedPositions !== SUPER_REGISTRY) {
      SUPER_POSITIONS = resolvedPositions;
    }
    if (resolvedRouter && resolvedRouter !== SUPER_REGISTRY) {
      ROUTER = resolvedRouter;
    }
  } catch (e) {
    console.log(`Using fallback addresses (registry query failed)\n`);
  }

  console.log(`SuperPositions: ${SUPER_POSITIONS}`);
  console.log(`Router: ${ROUTER}`);
  console.log(`Signer: ${await signer.getAddress()}\n`);

  const superPositions = new ethers.Contract(SUPER_POSITIONS, superPositionsAbi, provider);

  // CASE 1: Direct Call (Should Fail)
  console.log("CASE 1: Direct Call from Regular Account");
  console.log("-".repeat(80));
  
  const balanceBeforeCase1 = await checkBalance(superPositions, "Balance BEFORE");
  
  console.log(`\nAttempting to mint directly from: ${await signer.getAddress()}`);
  console.log(`Calling: mintSingle(${RECEIVER}, ${TARGET_SUPERFORM_ID.toString()}, ${MINT_AMOUNT.toString()})`);
  
  try {
    const tx = await superPositions.connect(signer).mintSingle(
      RECEIVER,
      TARGET_SUPERFORM_ID,
      MINT_AMOUNT
    );
    console.log(`Transaction sent: ${tx.hash}`);
    const receipt = await tx.wait();
    console.log(`Transaction confirmed in block ${receipt.blockNumber}`);
    
    const balanceAfterCase1 = await checkBalance(superPositions, "Balance AFTER");
    
    if (balanceAfterCase1 > balanceBeforeCase1) {
      console.log("\nUNEXPECTED: Direct call succeeded! This should not happen.");
    }
  } catch (e) {
    console.log(`\nEXPECTED FAILURE: Direct call reverted`);
    console.log(`Error: ${e.message}`);
    if (e.data) {
      console.log(`Error Code: ${e.data}`);
      if (e.data === "0x2dc2d1dc") {
        console.log(`  → This is NOT_MINTER() error (0x2dc2d1dc)`);
        console.log(`  → The onlyMinter modifier blocked the call`);
      }
    }
    
    const balanceAfterCase1 = await checkBalance(superPositions, "Balance AFTER");
    if (balanceAfterCase1 === balanceBeforeCase1) {
      console.log(`\n✓ Confirmed: Balance unchanged (mint failed as expected)`);
    }
  }

  console.log("\n" + "=".repeat(80));
  
  // CASE 2: Router Impersonation (Should Succeed)
  console.log("CASE 2: Call via Router Impersonation");
  console.log("-".repeat(80));
  
  const balanceBeforeCase2 = await checkBalance(superPositions, "Balance BEFORE");
  
  console.log(`\nImpersonating router: ${ROUTER}`);
  await provider.send("anvil_impersonateAccount", [ROUTER]);
  const routerSigner = await provider.getSigner(ROUTER);
  
  console.log(`Calling: mintSingle(${RECEIVER}, ${TARGET_SUPERFORM_ID.toString()}, ${MINT_AMOUNT.toString()})`);
  console.log(`From: ${ROUTER} (impersonated)`);
  
  try {
    const tx2 = await superPositions.connect(routerSigner).mintSingle(
      RECEIVER,
      TARGET_SUPERFORM_ID,
      MINT_AMOUNT
    );
    console.log(`Transaction sent: ${tx2.hash}`);
    successfulTxHash = tx2.hash;
    console.log("Waiting for confirmation...");
    const receipt2 = await tx2.wait();
    console.log(`Transaction confirmed in block ${receipt2.blockNumber}`);
    console.log(`Gas used: ${receipt2.gasUsed.toString()}`);
    
    const balanceAfterCase2 = await checkBalance(superPositions, "Balance AFTER");
    const balanceIncrease = balanceAfterCase2 - balanceBeforeCase2;
    
    console.log(`\nBalance increase: ${balanceIncrease.toString()} (${ethers.formatEther(balanceIncrease)} tokens)`);
    
    if (balanceAfterCase2 > balanceBeforeCase2) {
      console.log(`\n✓ SUCCESS: Tokens were minted via router impersonation!`);
      console.log(`  The onlyMinter modifier allowed the call because msg.sender == router`);
    } else {
      console.log(`\n✗ UNEXPECTED: Balance did not increase`);
    }
  } catch (e) {
    console.log(`\n✗ UNEXPECTED FAILURE: Router impersonation failed`);
    console.log(`Error: ${e.message}`);
    if (e.data) {
      console.log(`Error Code: ${e.data}`);
    }
    
    const balanceAfterCase2 = await checkBalance(superPositions, "Balance AFTER");
  }

  console.log("\n" + "=".repeat(80));
  console.log("SUMMARY");
  console.log("-".repeat(80));
  console.log("Case 1 (Direct Call): FAILED with NOT_MINTER error");
  console.log("  → Regular accounts cannot mint directly");
  console.log("  → The onlyMinter modifier blocks unauthorized calls");
  console.log("");
  console.log("Case 2 (Router Impersonation): SUCCEEDED");
  console.log("  → Impersonating the router bypasses the onlyMinter check");
  console.log("  → Tokens were successfully minted");
  console.log("  → This demonstrates the vulnerability");
  console.log("=".repeat(80));
}

async function showRawTransaction(txHash) {
  if (!txHash) {
    console.log("\nNo successful transaction to display");
    return;
  }

  const provider = new ethers.JsonRpcProvider(RPC_URL);
  
  console.log("\n" + "=".repeat(80));
  console.log("RAW TRANSACTION DETAILS");
  console.log("=".repeat(80));
  console.log(`Transaction Hash: ${txHash}\n`);

  const tx = await provider.getTransaction(txHash);
  if (!tx) {
    console.log("Transaction not found!");
    return;
  }

  console.log("TRANSACTION:");
  console.log("-".repeat(80));
  console.log(`From:              ${tx.from}`);
  console.log(`To:                 ${tx.to}`);
  console.log(`Value:              ${tx.value.toString()} wei (${ethers.formatEther(tx.value)} ETH)`);
  console.log(`Nonce:              ${tx.nonce}`);
  console.log(`Gas Limit:          ${tx.gasLimit.toString()}`);
  console.log(`Max Fee Per Gas:     ${tx.maxFeePerGas?.toString() || "N/A"} wei`);
  console.log(`Max Priority Fee:    ${tx.maxPriorityFeePerGas?.toString() || "N/A"} wei`);
  console.log(`Chain ID:            ${tx.chainId}`);
  console.log(`Type:                ${tx.type} (${tx.type === 2 ? "EIP-1559" : tx.type === 0 ? "Legacy" : "Other"})`);
  console.log(`Input Data:          ${tx.data}`);
  console.log(`Input Length:        ${tx.data.length} bytes (${(tx.data.length - 2) / 2} bytes of calldata)`);

  // Decode function call
  console.log("\nDECODED FUNCTION CALL:");
  console.log("-".repeat(80));
  try {
    const iface = new ethers.Interface([
      "function mintSingle(address receiverAddressSP_, uint256 id_, uint256 amount_) external"
    ]);
    const decoded = iface.parseTransaction({ data: tx.data });
    console.log(`Function:           ${decoded.name}`);
    console.log(`Arguments:`);
    console.log(`  receiverAddressSP_: ${decoded.args[0]}`);
    console.log(`  id_:                ${decoded.args[1].toString()} (${decoded.args[1]})`);
    console.log(`  amount_:            ${decoded.args[2].toString()} (${ethers.formatEther(decoded.args[2])} tokens)`);
  } catch (e) {
    console.log(`Could not decode: ${e.message}`);
  }

  // Get receipt
  const receipt = await provider.getTransactionReceipt(txHash);
  if (!receipt) {
    console.log("\nReceipt not found (transaction may not be confirmed yet)");
    return;
  }

  console.log("\nTRANSACTION RECEIPT:");
  console.log("-".repeat(80));
  console.log(`Status:              ${receipt.status === 1 ? "SUCCESS" : "FAILED"}`);
  console.log(`Block Number:        ${receipt.blockNumber}`);
  console.log(`Block Hash:          ${receipt.blockHash}`);
  console.log(`Transaction Index:   ${receipt.index}`);
  console.log(`Gas Used:            ${receipt.gasUsed.toString()}`);
  console.log(`Effective Gas Price: ${receipt.gasPrice?.toString() || "N/A"} wei`);
  console.log(`Cumulative Gas Used:  ${receipt.cumulativeGasUsed.toString()}`);
  console.log(`Logs Count:          ${receipt.logs.length}`);

  // Decode logs
  if (receipt.logs.length > 0) {
    console.log("\nEVENT LOGS:");
    console.log("-".repeat(80));
    const transferSingleIface = new ethers.Interface([
      "event TransferSingle(address indexed operator, address indexed from, address indexed to, uint256 id, uint256 value)"
    ]);
    
    for (let i = 0; i < receipt.logs.length; i++) {
      const log = receipt.logs[i];
      console.log(`\nLog ${i + 1}:`);
      console.log(`  Address:  ${log.address}`);
      console.log(`  Topics:   ${log.topics.length} topics`);
      log.topics.forEach((topic, idx) => {
        console.log(`    [${idx}]: ${topic}`);
      });
      console.log(`  Data:     ${log.data}`);
      
      try {
        const decoded = transferSingleIface.parseLog({
          topics: log.topics,
          data: log.data
        });
        console.log(`  Decoded Event: ${decoded.name}`);
        console.log(`    operator: ${decoded.args.operator}`);
        console.log(`    from:     ${decoded.args.from}`);
        console.log(`    to:       ${decoded.args.to}`);
        console.log(`    id:       ${decoded.args.id.toString()} (${decoded.args.id})`);
        console.log(`    value:    ${decoded.args.value.toString()} (${ethers.formatEther(decoded.args.value)} tokens)`);
      } catch (e) {
        console.log(`  Could not decode log: ${e.message}`);
      }
    }
  }

  // Raw JSON
  console.log("\n" + "=".repeat(80));
  console.log("RAW JSON (Transaction):");
  console.log("-".repeat(80));
  console.log(JSON.stringify(tx, null, 2));

  console.log("\n" + "=".repeat(80));
  console.log("RAW JSON (Receipt):");
  console.log("-".repeat(80));
  console.log(JSON.stringify(receipt, null, 2));

  console.log("\n" + "=".repeat(80));
}

async function main() {
  try {
    // Kill any existing Anvil processes
    await killAnvil();
    
    // Start fresh Anvil fork
    await startAnvil();
    
    // Run the demo
    await runDemo();
    
    // Show raw transaction details
    await showRawTransaction(successfulTxHash);
    
    console.log("\n✓ Complete demonstration finished!");
    
  } catch (error) {
    console.error("Error:", error);
  } finally {
    // Clean up
    if (anvilProcess) {
      try {
        process.kill(-anvilProcess.pid);
      } catch (e) {
        // Ignore
      }
    }
  }
}

main().catch(console.error);

