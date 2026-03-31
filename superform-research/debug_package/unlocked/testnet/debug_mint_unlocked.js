/* Debug script (unlocked variant for testnet): registry & state checks with fallback addresses and code-less receiver.
 * Uses env overrides: RPC_URL, SUPERFORM_ID, MINT_AMOUNT, RECEIVER.
 */
const { ethers } = require("ethers");

// Logging
const LOG_ENDPOINT = "http://127.0.0.1:7242/ingest/2608f1f4-edf2-4994-8a1d-598c264333fe";
const SESSION_ID = "debug-session";
const RUN_ID = `run-router-mint-${Date.now()}`;

const RPC_URL = process.env.RPC_URL || "http://127.0.0.1:8545";
const provider = new ethers.JsonRpcProvider(RPC_URL);

// Addresses/constants
const SUPER_REGISTRY = "0x17A332dC7B40aE701485023b219E9D6f493a2514";
const FALLBACK_ROUTER = "0xa195608C2306A26f727d5199D5A382a4508308DA";
const FALLBACK_SUPERPOSITIONS = "0x01dF6fb6a28a89d6bFa53b2b3F20644AbF417678";
const FALLBACK_FACTORY = "0xD85ec15A9F814D6173bF1a89273bFB3964aAdaEC";
const TARGET_SUPERFORM_ID = BigInt(
  process.env.SUPERFORM_ID ||
    "6277101737415753303494463254943603386773776006977025261621"
);
const MINT_AMOUNT = BigInt(process.env.MINT_AMOUNT || "1000000000000000000");
const RECEIVER = process.env.RECEIVER || "0x000000000000000000000000000000000000dEaD";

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
  await agentLog("H1", "debug_mint_unlocked.js:36", "Start probe", { rpc: RPC_URL, blockNumber });

  const registryAbi = ["function getAddress(bytes32) view returns (address)", "function getStateRegistryId(address) view returns (uint8)"];
  const factoryAbi = [
    "function getSuperformCount() view returns (uint256)",
    "function superforms(uint256) view returns (uint256)",
    "function getSuperform(uint256) view returns (address,uint32,uint64)",
  ];
  const superPositionsAbi = ["function mintSingle(address,uint256,uint256)", "function superRegistry() view returns (address)"];

  const registry = new ethers.Contract(SUPER_REGISTRY, registryAbi, provider);
  const keyRouter = ethers.id("SUPERFORM_ROUTER");
  const keyPositions = ethers.id("SUPER_POSITIONS");
  const keyFactory = ethers.id("SUPERFORM_FACTORY");

  let router = await registry.getAddress(keyRouter);
  let superPositionsAddr = await registry.getAddress(keyPositions);
  let factoryAddr = await registry.getAddress(keyFactory);

  // Fallback if registry points to self/zero
  if (router === SUPER_REGISTRY || router === ethers.ZeroAddress) router = FALLBACK_ROUTER;
  if (superPositionsAddr === SUPER_REGISTRY || superPositionsAddr === ethers.ZeroAddress) superPositionsAddr = FALLBACK_SUPERPOSITIONS;
  if (factoryAddr === SUPER_REGISTRY || factoryAddr === ethers.ZeroAddress) factoryAddr = FALLBACK_FACTORY;

  await agentLog("H2", "debug_mint_unlocked.js:61", "Addresses", { router, superPositionsAddr, factoryAddr });

  // State registry IDs
  const ridRouter = await safeRid(registry, router);
  const ridSP = await safeRid(registry, superPositionsAddr);

  // Factory scan
  const factory = new ethers.Contract(factoryAddr, factoryAbi, provider);
  const count = await factory.getSuperformCount();
  const maxCheck = count < 5 ? Number(count) : 5;
  const sample = [];
  for (let i = 0; i < maxCheck; i++) {
    const id = await factory.superforms(i);
    const formBeaconId = (BigInt(id) >> 224n).toString();
    let meta = {};
    try {
      const [addr, formImplId, chainId] = await factory.getSuperform(id);
      meta = { superformAddr: addr, formImplId: Number(formImplId), chainId: Number(chainId) };
    } catch {
      meta = { error: "getSuperform revert" };
    }
    sample.push({ index: i, id: id.toString(), formBeaconId, ...meta });
  }
  const foundTarget = sample.some((s) => s.id === TARGET_SUPERFORM_ID.toString());
  await agentLog("H1", "debug_mint_unlocked.js:86", "Factory sample", {
    count: count.toString(),
    checked: maxCheck,
    sample,
    foundTarget,
    ridRouter,
    ridSP,
  });

  // Target superform and its rid
  let ridFactory, ridSuperform;
  try {
    const [addr, formImplId, chainId] = await factory.getSuperform(TARGET_SUPERFORM_ID);
    ridFactory = await safeRid(registry, factoryAddr);
    ridSuperform = await safeRid(registry, addr);
    await agentLog("H1", "debug_mint_unlocked.js:100", "getSuperform(target) ok", {
      superformAddr: addr,
      formImplId: Number(formImplId),
      chainId: Number(chainId),
      ridFactory,
      ridSuperform,
    });
  } catch (e) {
    await agentLog("H4", "debug_mint_unlocked.js:107", "getSuperform(target) failed", { error: e.message || String(e) });
  }

  // Mint attempt (staticCall) with code-less receiver
  const superPositions = new ethers.Contract(superPositionsAddr, superPositionsAbi, provider);
  let mintResult = { ok: false, error: "unknown" };
  try {
    await superPositions.mintSingle.staticCall(RECEIVER, TARGET_SUPERFORM_ID, MINT_AMOUNT, { from: router });
    mintResult = { ok: true };
  } catch (e) {
    mintResult = { ok: false, error: e.message || "revert", data: e.data || null };
  }
  await agentLog("H3", "debug_mint_unlocked.js:121", "mintSingle staticCall result", mintResult);
}

async function safeRid(registry, addr) {
  try {
    const v = await registry.getStateRegistryId(addr);
    return Number(v);
  } catch {
    return null;
  }
}

main().catch((err) => {
  agentLog("H4", "debug_mint_unlocked.js:129", "Script failure", { error: err.message || String(err) });
  process.exit(1);
});




