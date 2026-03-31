#!/usr/bin/env node
// Local/fork runner (locked): runs the locked script with defaults against a testnet/fork RPC.
const { spawn } = require("child_process");
const path = require("path");

const env = { ...process.env };
env.RPC_URL = env.RPC_URL || "http://127.0.0.1:8545";

console.log("Running locked script on testnet/fork with RPC:", env.RPC_URL);
console.log("Reminder: delete /Users/acc/misc/.cursor/debug.log before each run.");

const scriptPath = path.join(__dirname, "debug_mint_locked.js");
const child = spawn("node", [scriptPath], { env, stdio: "inherit" });
child.on("exit", (code) => process.exit(code || 0));




