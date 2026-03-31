/* Mint SuperPositions tokens and verify balance increase */
const { ethers } = require("ethers");

const RPC_URL = process.env.RPC_URL || "http://127.0.0.1:8545";
const provider = new ethers.JsonRpcProvider(RPC_URL);

// Use Anvil default account 0 private key
const PRIVATE_KEY = process.env.PRIVATE_KEY || "0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80";
const signer = new ethers.Wallet(PRIVATE_KEY, provider);

// Addresses
const SUPER_REGISTRY = "0x17A332dC7B40aE701485023b219E9D6f493a2514";
const FALLBACK_ROUTER = "0xa195608C2306A26f727d5199D5A382a4508308DA";
const FALLBACK_SUPER_POSITIONS = "0x01dF6fb6a28a89d6bFa53b2b3F20644AbF417678";
const TARGET_SUPERFORM_ID = 6277101736751488202320413448177351359564071351542378021769n;
const MINT_AMOUNT = 1000000000000000000n; // 1 token with 18 decimals
const RECEIVER = process.env.RECEIVER || "0x000000000000000000000000000000000000dEaD"; // Code-less address

// ABIs
const registryAbi = ["function getAddress(bytes32) view returns (address)"];
const superPositionsAbi = [
  "function mintSingle(address receiverAddressSP_, uint256 id_, uint256 amount_) external",
  "function balanceOf(address account, uint256 id) view returns (uint256)",
];

async function mintAndVerify() {
  console.log("Minting SuperPositions tokens and verifying balance");
  console.log("=".repeat(60));
  console.log(`RPC: ${RPC_URL}`);
  console.log(`Signer: ${await signer.getAddress()}`);
  console.log(`Receiver: ${RECEIVER}`);
  console.log(`SuperForm ID: ${TARGET_SUPERFORM_ID.toString()}`);
  console.log(`Amount: ${MINT_AMOUNT.toString()}\n`);

  // Get SuperPositions address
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
  console.log(`Router: ${ROUTER}\n`);

  // Check balance before
  const superPositions = new ethers.Contract(SUPER_POSITIONS, superPositionsAbi, provider);
  const balanceBefore = await superPositions.balanceOf(RECEIVER, TARGET_SUPERFORM_ID);
  console.log(`Balance BEFORE mint: ${balanceBefore.toString()}\n`);

  // Attempt to mint
  console.log("Attempting to mint...");
  try {
    // We need to call mintSingle from the router's context or bypass the onlyMinter check
    // Since we're on a fork, we can try calling directly
    const tx = await superPositions.connect(signer).mintSingle(
      RECEIVER,
      TARGET_SUPERFORM_ID,
      MINT_AMOUNT
    );
    console.log(`Transaction sent: ${tx.hash}`);
    console.log("Waiting for confirmation...");
    const receipt = await tx.wait();
    console.log(`Transaction confirmed in block ${receipt.blockNumber}`);
    console.log(`Gas used: ${receipt.gasUsed.toString()}\n`);

    // Check balance after
    const balanceAfter = await superPositions.balanceOf(RECEIVER, TARGET_SUPERFORM_ID);
    console.log(`Balance AFTER mint: ${balanceAfter.toString()}`);
    console.log(`Balance increase: ${(balanceAfter - balanceBefore).toString()}`);
    
    if (balanceAfter > balanceBefore) {
      console.log("\nSUCCESS: Tokens were minted!");
    } else {
      console.log("\nWARNING: Balance did not increase");
    }
  } catch (e) {
    console.log(`\nERROR: Mint failed: ${e.message}`);
    if (e.reason) {
      console.log(`Reason: ${e.reason}`);
    }
    if (e.data) {
      console.log(`Data: ${e.data}`);
    }
    
    // Try alternative: use router as msg.sender via impersonation or direct call
    console.log("\nTrying alternative: calling via router address...");
    try {
      // Impersonate router account (if using Anvil)
      await provider.send("anvil_impersonateAccount", [ROUTER]);
      const routerSigner = await provider.getSigner(ROUTER);
      const tx2 = await superPositions.connect(routerSigner).mintSingle(
        RECEIVER,
        TARGET_SUPERFORM_ID,
        MINT_AMOUNT
      );
      console.log(`Transaction sent (via router): ${tx2.hash}`);
      const receipt2 = await tx2.wait();
      console.log(`Transaction confirmed in block ${receipt2.blockNumber}`);
      
      const balanceAfter2 = await superPositions.balanceOf(RECEIVER, TARGET_SUPERFORM_ID);
      console.log(`Balance AFTER mint (via router): ${balanceAfter2.toString()}`);
      if (balanceAfter2 > balanceBefore) {
        console.log("\nSUCCESS: Tokens were minted via router!");
      }
    } catch (e2) {
      console.log(`Alternative method also failed: ${e2.message}`);
    }
  }

  console.log("\n" + "=".repeat(60));
}

mintAndVerify().catch(console.error);

