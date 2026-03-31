#!/usr/bin/env node
// Local/fork runner (unlocked): interactive prompts, then runs the unlocked script with env overrides.
const { spawn } = require("child_process");
const path = require("path");
const readline = require("readline");

const defaults = {
  rpc: "http://127.0.0.1:8545",
  superformId: "6277101737415753303494463254943603386773776006977025261621",
  amount: "1000000000000000000",
  receiver: "0x000000000000000000000000000000000000dEaD",
};

function ask(rl, q, dflt) {
  return new Promise((resolve) => {
    rl.question(`${q} [default: ${dflt}]: `, (ans) => resolve(ans.trim() || dflt));
  });
}

async function main() {
  const rl = readline.createInterface({ input: process.stdin, output: process.stdout });
  const rpc = await ask(rl, "Fork/Testnet RPC URL", defaults.rpc);
  const receiver = await ask(rl, "Receiver (code-less/EOA)", defaults.receiver);
  const superformId = await ask(rl, "Superform ID", defaults.superformId);
  const amount = await ask(rl, "Amount (wei)", defaults.amount);
  rl.close();

  const env = { ...process.env, RPC_URL: rpc, RECEIVER: receiver, SUPERFORM_ID: superformId, MINT_AMOUNT: amount };

  console.log("\nRunning unlocked mint on testnet/fork with:");
  console.log(" RPC_URL      =", env.RPC_URL);
  console.log(" RECEIVER     =", env.RECEIVER);
  console.log(" SUPERFORM_ID =", env.SUPERFORM_ID);
  console.log(" MINT_AMOUNT  =", env.MINT_AMOUNT);
  console.log(" Note: clear /Users/acc/misc/.cursor/debug.log before run.");

  const scriptPath = path.join(__dirname, "debug_mint_unlocked.js");
  const child = spawn("node", [scriptPath], { env, stdio: "inherit" });
  child.on("exit", (code) => process.exit(code || 0));
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});




