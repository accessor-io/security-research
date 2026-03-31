/* Query balances on fork: ETH, ERC1155 SuperPositions tokens */
const { ethers } = require("ethers");

const RPC_URL = process.env.RPC_URL || "http://127.0.0.1:8545";
const provider = new ethers.JsonRpcProvider(RPC_URL);

// Addresses
const RECEIVER = "0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266";
const SUPER_REGISTRY = "0x17A332dC7B40aE701485023b219E9D6f493a2514";
const FALLBACK_SUPER_POSITIONS = "0x01dF6fb6a28a89d6bFa53b2b3F20644AbF417678";
const FALLBACK_ROUTER = "0xa195608C2306A26f727d5199D5A382a4508308DA";
const TARGET_SUPERFORM_ID = 6277101736751488202320413448177351359564071351542378021769n;

// ERC1155 ABI for balanceOf
const erc1155Abi = [
  "function balanceOf(address account, uint256 id) view returns (uint256)",
  "function balanceOfBatch(address[] accounts, uint256[] ids) view returns (uint256[])",
];

async function queryBalances() {
  console.log("Querying balances on fork:", RPC_URL);
  console.log("=".repeat(60));

  // Get block number
  const blockNumber = await provider.getBlockNumber();
  console.log(`Block: ${blockNumber}\n`);

  // Try to get SuperPositions address from registry
  let SUPER_POSITIONS = FALLBACK_SUPER_POSITIONS;
  let ROUTER = FALLBACK_ROUTER;
  try {
    const registryAbi = ["function getAddress(bytes32) view returns (address)"];
    const registry = new ethers.Contract(SUPER_REGISTRY, registryAbi, provider);
    const keyPositions = ethers.id("SUPER_POSITIONS");
    const keyRouter = ethers.id("SUPERFORM_ROUTER");
    const resolvedPositions = await registry.getAddress(keyPositions);
    const resolvedRouter = await registry.getAddress(keyRouter);
    if (resolvedPositions && resolvedPositions !== SUPER_REGISTRY) {
      SUPER_POSITIONS = resolvedPositions;
      console.log(`Registry resolved SuperPositions: ${SUPER_POSITIONS}`);
    } else {
      console.log(`Registry returned itself, using fallback: ${SUPER_POSITIONS}`);
    }
    if (resolvedRouter && resolvedRouter !== SUPER_REGISTRY) {
      ROUTER = resolvedRouter;
      console.log(`Registry resolved Router: ${ROUTER}`);
    } else {
      console.log(`Registry returned itself, using fallback: ${ROUTER}`);
    }
    console.log();
  } catch (e) {
    console.log(`Registry query failed, using fallbacks: ${e.message}\n`);
  }

  // ETH balances
  console.log("ETH Balances:");
  const receiverEth = await provider.getBalance(RECEIVER);
  const routerEth = await provider.getBalance(ROUTER);
  const positionsEth = await provider.getBalance(SUPER_POSITIONS);
  console.log(`  Receiver (${RECEIVER}): ${ethers.formatEther(receiverEth)} ETH`);
  console.log(`  Router (${ROUTER}): ${ethers.formatEther(routerEth)} ETH`);
  console.log(`  SuperPositions (${SUPER_POSITIONS}): ${ethers.formatEther(positionsEth)} ETH\n`);

  // ERC1155 SuperPositions balances
  console.log("SuperPositions (ERC1155) Balances:");
  try {
    // Check if contract exists
    const code = await provider.getCode(SUPER_POSITIONS);
    if (code === "0x") {
      console.log(`  ERROR: No contract code at ${SUPER_POSITIONS}`);
      console.log(`  This address may not exist on the fork.`);
    } else {
      console.log(`  Contract exists at ${SUPER_POSITIONS} (code length: ${code.length} bytes)`);
      
      const superPositions = new ethers.Contract(SUPER_POSITIONS, erc1155Abi, provider);
      const balance = await superPositions.balanceOf(RECEIVER, TARGET_SUPERFORM_ID);
      console.log(`  Receiver (${RECEIVER}) balance for SuperForm ID ${TARGET_SUPERFORM_ID.toString()}: ${balance.toString()}`);
      
      // Try a few other common addresses
      const testAddresses = [
        { addr: "0x000000000000000000000000000000000000dEaD", label: "Dead address" },
        { addr: "0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb", label: "Test address" },
        { addr: ROUTER, label: "Router" },
        { addr: "0x70997970C51812dc3A010C7d01b50e0d17dc79C8", label: "Anvil account 1" },
        { addr: "0x3C44CdDdB6a900fa2b585dd299e03d12FA4293BC", label: "Anvil account 2" },
      ];
      console.log("\n  Checking other addresses:");
      for (const { addr, label } of testAddresses) {
        try {
          const bal = await superPositions.balanceOf(addr, TARGET_SUPERFORM_ID);
          if (bal > 0n) {
            console.log(`    ${label} (${addr}): ${bal.toString()}`);
          }
        } catch (e) {
          // Skip if contract doesn't exist or call fails
        }
      }
      
      // Try to call a function to verify contract is callable
      console.log("\n  Testing contract callability:");
      try {
        const testBalance = await superPositions.balanceOf.staticCall(RECEIVER, TARGET_SUPERFORM_ID);
        console.log(`    balanceOf call successful: ${testBalance.toString()}`);
      } catch (e) {
        console.log(`    balanceOf call failed: ${e.message}`);
      }
    }
  } catch (e) {
    console.log(`  Error querying SuperPositions: ${e.message}`);
    console.log(`  Stack: ${e.stack}`);
  }

  console.log("\n" + "=".repeat(60));
}

queryBalances().catch(console.error);




