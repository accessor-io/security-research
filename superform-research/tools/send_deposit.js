// #region agent log
// Sends raw deposit tx with pre-encoded data using ethers.
// #endregion
const fs = require("fs");
const { JsonRpcProvider, Wallet, Interface } = require("ethers");

const RPC = "http://127.0.0.1:8545";
const ROUTER = "0xa195608c2306a26f727d5199d5a382a4508308da";
const VAULT = "0xA0D3707c569ff8C87FA923d3823eC5D81c98Be78";
const PK = "0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80";
const LOG_ENDPOINT =
  "http://127.0.0.1:7242/ingest/2608f1f4-edf2-4994-8a1d-598c264333fe";
const LOG_PATH = "/Users/acc/misc/.cursor/debug.log";
const SESSION_ID = "debug-session";
const RUN_ID = `pre-fix-${Date.now()}`;

const iface = new Interface([
  "function singleDirectMultiVaultDeposit(((uint256[] superformIds,uint256[] amounts,uint256[] outputAmounts,uint256[] maxSlippages,(bytes txData,address token,address interimToken,uint8 bridgeId,uint64 liqDstChainId,uint256 nativeAmount)[] liqRequests,bytes permit2data,bool[] hasDstSwaps,bool[] retain4626s,address receiverAddress,address receiverAddressSP,bytes extraFormData)))",
]);

const TARGET = "6277101737415753303494463254943603386773776006977025261621";
const AMT = "1000000000000000000"; // 1 stETH
const TOKEN = "0xae7ab96520DE3A18E5e111B5EaAb095312D7fE84";

const depositReq = {
  superformIds: [TARGET],
  amounts: [AMT],
  outputAmounts: [AMT],
  maxSlippages: ["10000"],
  liqRequests: [
    {
      txData: "0x",
      token: TOKEN,
      interimToken: "0x0000000000000000000000000000000000000000",
      bridgeId: 0,
      liqDstChainId: 0,
      nativeAmount: 0,
    },
  ],
  permit2data: "0x",
  hasDstSwaps: [false],
  retain4626s: [false],
  // Hypothesis: router expects vault as receiver fields for this superform
  receiverAddress: VAULT,
  receiverAddressSP: VAULT,
  extraFormData: "0x",
};

const data = iface.encodeFunctionData(
  "singleDirectMultiVaultDeposit",
  [depositReq]
);

// #region agent log helper
async function logDebug(hypothesisId, message, dataObj, location) {
  const payload = {
    sessionId: SESSION_ID,
    runId: RUN_ID,
    hypothesisId,
    location,
    message,
    data: dataObj,
    timestamp: Date.now(),
  };
  const body = JSON.stringify(payload);

  // Send to HTTP endpoint
  try {
    await fetch(LOG_ENDPOINT, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body,
    });
  } catch (_e) {
    // ignore HTTP failure
  }

  // Always append locally to preserve evidence
  try {
    fs.appendFileSync(LOG_PATH, `${body}\n`, { encoding: "utf8" });
  } catch (_e) {
    // swallow to avoid masking main flow
  }
}
// #endregion

async function main() {
  const provider = new JsonRpcProvider(RPC);
  const wallet = new Wallet(PK, provider);

  const context = {
    superformIds: depositReq.superformIds,
    amounts: depositReq.amounts,
    outputAmounts: depositReq.outputAmounts,
    maxSlippages: depositReq.maxSlippages,
    token: depositReq.liqRequests[0].token,
    interimToken: depositReq.liqRequests[0].interimToken,
    receiverAddress: depositReq.receiverAddress,
    receiverAddressSP: depositReq.receiverAddressSP,
    liqBridgeId: depositReq.liqRequests[0].bridgeId,
    liqDstChainId: depositReq.liqRequests[0].liqDstChainId,
    extraFormData: depositReq.extraFormData,
    permit2data: depositReq.permit2data,
  };

  await logDebug("H1", "pre-call payload", context, "send_deposit.js:58");

  // Static call to capture revert data without sending a tx
  try {
    const staticRes = await provider.call({ to: ROUTER, data });
    await logDebug(
      "H2",
      "callStatic success",
      { returnData: staticRes },
      "send_deposit.js:66"
    );
  } catch (err) {
    await logDebug(
      "H2",
      "callStatic revert",
      {
        error: err?.message,
        data: err?.data || err?.error?.data,
        errorName: err?.errorName,
        errorSignature: err?.errorSignature,
      },
      "send_deposit.js:75"
    );
  }

  const tx = await wallet.sendTransaction({
    to: ROUTER,
    data,
    gasLimit: 900000,
  });
  await logDebug(
    "H3",
    "tx sent",
    { hash: tx.hash, gasLimit: tx.gasLimit?.toString() },
    "send_deposit.js:89"
  );
  console.log("sent", tx.hash);

  const rec = await tx.wait();
  await logDebug(
    "H3",
    "tx mined",
    { status: rec.status, gasUsed: rec.gasUsed?.toString() },
    "send_deposit.js:97"
  );
  console.log("status", rec.status);
}

main().catch(async (e) => {
  await logDebug(
    "H4",
    "script failure",
    { error: e?.message, stack: e?.stack },
    "send_deposit.js:107"
  );
  console.error(e);
  process.exit(1);
});
