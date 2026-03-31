#!/usr/bin/env node
// Mainnet helper (unlocked): prompts for RPC, sender PK, receiver, superform ID, amount; signs and sends mintSingle.

const { ethers } = require("ethers");
const readline = require("readline");

const defaults = {
  rpc: "https://eth-mainnet.g.alchemy.com/v2/your_key_here",
  superformId: "6277101737415753303494463254943603386773776006977025261621",
  amount: "1000000000000000000",
  receiver: "0x000000000000000000000000000000000000dEaD",
};

function ask(rl, q, dflt, hidden = false) {
  return new Promise((resolve) => {
    if (hidden) {
      rl.question(`${q} [hidden]: `, (ans) => resolve(ans.trim()));
      rl.stdoutMuted = true;
    } else {
      rl.question(`${q} [default: ${dflt}]: `, (ans) => resolve(ans.trim() || dflt));
    }
  });
}

async function main() {
  const rl = readline.createInterface({ input: process.stdin, output: process.stdout });
  const rpc = await ask(rl, "Mainnet RPC URL", defaults.rpc);
  const pk = await ask(rl, "Sender private key (0x...)", "", true);
  rl.stdoutMuted = false;
  const receiver = await ask(rl, "Receiver (code-less/EOA)", defaults.receiver);
  const superformId = await ask(rl, "Superform ID", defaults.superformId);
  const amount = await ask(rl, "Amount (wei)", defaults.amount);
  rl.close();

  if (!pk) {
    console.error("Private key required.");
    process.exit(1);
  }

  console.log("\nRunning mainnet mint with:");
  console.log(" RPC_URL      =", rpc);
  console.log(" RECEIVER     =", receiver);
  console.log(" SUPERFORM_ID =", superformId);
  console.log(" MINT_AMOUNT  =", amount);
  console.log(" Note: ensure /Users/acc/misc/.cursor/debug.log is cleared before run.");

  const provider = new ethers.JsonRpcProvider(rpc);
  const wallet = new ethers.Wallet(pk, provider);

  const superPositionsAddr = "0x01dF6fb6a28a89d6bFa53b2b3F20644AbF417678"; // from registry
  const abi = ["function mintSingle(address,uint256,uint256)"];
  const sp = new ethers.Contract(superPositionsAddr, abi, wallet);

  try {
    const tx = await sp.mintSingle(receiver, BigInt(superformId), BigInt(amount));
    console.log("Sent tx:", tx.hash);
    const rcpt = await tx.wait();
    console.log("Mined in block:", rcpt.blockNumber);
  } catch (e) {
    console.error("Mint failed:", e);
    process.exit(1);
  }
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
