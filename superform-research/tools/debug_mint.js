/* Debug script: probe Superform registry and attempt router-side mintSingle.
 * Runs against local fork RPC (default 127.0.0.1:8545).
 * Emits folded debug logs to the provided ingestion endpoint for hypotheses H1-H4.
 */
const { ethers } = require("ethers");

// Logging config (from system reminder)
const LOG_ENDPOINT = "http://127.0.0.1:7242/ingest/2608f1f4-edf2-4994-8a1d-598c264333fe";
const SESSION_ID = "debug-session";
const RUN_ID = `run-router-mint-${Date.now()}`;

const RPC_URL = process.env.RPC_URL || "http://127.0.0.1:8545";
const provider = new ethers.JsonRpcProvider(RPC_URL);

// Addresses/constants
const SUPER_REGISTRY = "0x17A332dC7B40aE701485023b219E9D6f493a2514";
const TARGET_SUPERFORM_ID = 6277101736751488202320413448177351359564071351542378021769n; // from scripts
const MINT_AMOUNT = 1000000000000000000n; // 1e18

async function agentLog(hypothesisId, location, message, data) {
  // #region agent log
  return fetch(LOG_ENDPOINT, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      sessionId: SESSION_ID,
      runId: RUN_ID,
      hypothesisId,
      location,
      message,
      data,
      timestamp: Date.now(),
    }),
  }).catch(() => {});
  // #endregion
}

async function main() {
  const blockNumber = await provider.getBlockNumber();
  await agentLog(
    "H1",
    "debug_mint.js:38",
    "Start probe",
    { rpc: RPC_URL, blockNumber }
  );

  const registryAbi = [
    "function getAddress(bytes32) view returns (address)",
  ];
  const factoryAbi = [
    "function getSuperformCount() view returns (uint256)",
    "function superforms(uint256) view returns (uint256)",
    "function getSuperform(uint256) view returns (address,uint32,uint64)",
  ];
  const superPositionsAbi = [
    "function mintSingle(address,uint256,uint256)",
  ];

  const registry = new ethers.Contract(SUPER_REGISTRY, registryAbi, provider);
  const keyRouter = ethers.id("SUPERFORM_ROUTER");
  const keyPositions = ethers.id("SUPER_POSITIONS");
  const keyFactory = ethers.id("SUPERFORM_FACTORY");

  const router = await registry.getAddress(keyRouter);
  const superPositionsAddr = await registry.getAddress(keyPositions);
  const factoryAddr = await registry.getAddress(keyFactory);

  await agentLog(
    "H2",
    "debug_mint.js:63",
    "Registry resolved",
    { router, superPositionsAddr, factoryAddr }
  );

  const factory = new ethers.Contract(factoryAddr, factoryAbi, provider);
  const count = (await factory.getSuperformCount());
  const sample = [];
  const maxCheck = count < 5 ? Number(count) : 5;
  for (let i = 0; i < maxCheck; i++) {
    const id = await factory.superforms(i);
    const formBeaconId = (BigInt(id) >> 224n).toString();
    let meta = {};
    try {
      const [addr, formImplId, chainId] = await factory.getSuperform(id);
      meta = { superformAddr: addr, formImplId: Number(formImplId), chainId: Number(chainId) };
    } catch (e) {
      meta = { error: "getSuperform revert" };
    }
    sample.push({ index: i, id: id.toString(), formBeaconId, ...meta });
  }

  // Check if target id is present in the first window
  const foundTarget = sample.some((s) => s.id === TARGET_SUPERFORM_ID.toString());

  await agentLog(
    "H1",
    "debug_mint.js:89",
    "Factory sample",
    { count: count.toString(), checked: maxCheck, sample, foundTarget }
  );

  // Try callStatic mintSingle from router context
  const superPositions = new ethers.Contract(superPositionsAddr, superPositionsAbi, provider);
  let mintResult = { ok: false, error: "unknown" };
  try {
    await superPositions.connect(provider).callStatic.mintSingle(
      "0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266",
      TARGET_SUPERFORM_ID,
      MINT_AMOUNT,
      { from: router }
    );
    mintResult = { ok: true };
  } catch (e) {
    mintResult = { ok: false, error: e.message || "revert" };
  }

  await agentLog(
    "H3",
    "debug_mint.js:108",
    "mintSingle callStatic result",
    mintResult
  );
}

main().catch((err) => {
  agentLog("H4", "debug_mint.js:116", "Script failure", { error: err.message || String(err) });
  process.exit(1);
});
