#!/usr/bin/env node
// Interactive helper: ask for settings, then invoke the unlocked mint debug script.
// Prompts for: RPC URL, sender (router), receiver (code-less recommended), superform ID, amount (wei).

const { spawn } = require("child_process");
const path = require("path");
const readline = require("readline");

const defaults = {
  rpc: "http://127.0.0.1:8545",
  superformId: "6277101737415753303494463254943603386773776006977025261621",
  amount: "1000000000000000000",
  receiver: "0x000000000000000000000000000000000000dEaD",
};

function ask(question, fallback) {
  return new Promise((resolve) => {
    rl.question(`${question} [default: ${fallback}]: `, (ans) => {
      resolve(ans && ans.trim() ? ans.trim() : fallback);
    });
  });
}

const rl = readline.createInterface({ input: process.stdin, output: process.stdout });

async function main() {
  console.log("=== Mint Helper (unlocked) ===");
  console.log("Reminder: delete /Users/acc/misc/.cursor/debug.log before each run (per debugging rules).");
  const rpc = await ask("RPC URL", defaults.rpc);
  const receiver = await ask("Receiver (use code-less EOA or 0x...dEaD)", defaults.receiver);
  const superformId = await ask("Superform ID", defaults.superformId);
  const amount = await ask("Amount (wei)", defaults.amount);

  rl.close();

  const env = { ...process.env };
  env.RPC_URL = rpc;
  env.RECEIVER = receiver;
  env.SUPERFORM_ID = superformId;
  env.MINT_AMOUNT = amount;

  console.log("\nRunning with:");
  console.log("  RPC_URL      =", env.RPC_URL);
  console.log("  RECEIVER     =", env.RECEIVER);
  console.log("  SUPERFORM_ID =", env.SUPERFORM_ID);
  console.log("  MINT_AMOUNT  =", env.MINT_AMOUNT);
  console.log("Note: sender defaults to router via script logic; ensure fork storage patches remain if needed.");

  const scriptPath = path.join(__dirname, "debug_mint_unlocked.js");
  const child = spawn("node", [scriptPath], { env, stdio: "inherit" });
  child.on("exit", (code) => process.exit(code || 0));
}

main().catch((err) => {
  console.error("Helper failed:", err);
  process.exit(1);
});




