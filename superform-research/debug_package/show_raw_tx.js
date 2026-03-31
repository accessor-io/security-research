/* Display raw transaction details */
const { ethers } = require("ethers");

const RPC_URL = process.env.RPC_URL || "http://127.0.0.1:8545";
const provider = new ethers.JsonRpcProvider(RPC_URL);

const TX_HASH = "0xcc688ae08f8cf5aac4725f11c610263153da1d20b14f49e39c35057977150976";

async function showRawTransaction() {
  console.log("=".repeat(80));
  console.log("RAW TRANSACTION DETAILS");
  console.log("=".repeat(80));
  console.log(`Transaction Hash: ${TX_HASH}\n`);

  // Get transaction
  const tx = await provider.getTransaction(TX_HASH);
  if (!tx) {
    console.log("Transaction not found!");
    return;
  }

  console.log("TRANSACTION:");
  console.log("-".repeat(80));
  console.log(`From:              ${tx.from}`);
  console.log(`To:                ${tx.to}`);
  console.log(`Value:             ${tx.value.toString()} wei (${ethers.formatEther(tx.value)} ETH)`);
  console.log(`Nonce:             ${tx.nonce}`);
  console.log(`Gas Limit:         ${tx.gasLimit.toString()}`);
  console.log(`Max Fee Per Gas:    ${tx.maxFeePerGas?.toString() || "N/A"} wei`);
  console.log(`Max Priority Fee:   ${tx.maxPriorityFeePerGas?.toString() || "N/A"} wei`);
  console.log(`Chain ID:           ${tx.chainId}`);
  console.log(`Type:               ${tx.type} (${tx.type === 2 ? "EIP-1559" : tx.type === 0 ? "Legacy" : "Other"})`);
  console.log(`Input Data:         ${tx.data}`);
  console.log(`Input Length:       ${tx.data.length} bytes (${(tx.data.length - 2) / 2} bytes of calldata)`);

  // Decode function call
  console.log("\nDECODED FUNCTION CALL:");
  console.log("-".repeat(80));
  try {
    const iface = new ethers.Interface([
      "function mintSingle(address receiverAddressSP_, uint256 id_, uint256 amount_) external"
    ]);
    const decoded = iface.parseTransaction({ data: tx.data });
    console.log(`Function:          ${decoded.name}`);
    console.log(`Arguments:`);
    console.log(`  receiverAddressSP_: ${decoded.args[0]}`);
    console.log(`  id_:                 ${decoded.args[1].toString()} (${decoded.args[1]})`);
    console.log(`  amount_:             ${decoded.args[2].toString()} (${ethers.formatEther(decoded.args[2])} tokens)`);
  } catch (e) {
    console.log(`Could not decode: ${e.message}`);
  }

  // Get receipt
  const receipt = await provider.getTransactionReceipt(TX_HASH);
  if (!receipt) {
    console.log("\nReceipt not found (transaction may not be confirmed yet)");
    return;
  }

  console.log("\nTRANSACTION RECEIPT:");
  console.log("-".repeat(80));
  console.log(`Status:             ${receipt.status === 1 ? "SUCCESS" : "FAILED"}`);
  console.log(`Block Number:       ${receipt.blockNumber}`);
  console.log(`Block Hash:         ${receipt.blockHash}`);
  console.log(`Transaction Index:  ${receipt.index}`);
  console.log(`Gas Used:           ${receipt.gasUsed.toString()}`);
  console.log(`Effective Gas Price: ${receipt.gasPrice?.toString() || "N/A"} wei`);
  console.log(`Cumulative Gas Used: ${receipt.cumulativeGasUsed.toString()}`);
  console.log(`Logs Count:         ${receipt.logs.length}`);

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

showRawTransaction().catch(console.error);

