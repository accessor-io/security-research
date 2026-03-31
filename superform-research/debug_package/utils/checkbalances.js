const { ethers } = require("ethers");

// Configuration from your logs
const RPC_URL = "http://127.0.0.1:8545";
const RECEIVER = "0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266" // The code-less address you used
const SP_ADDRESS = "0x01dF6fb6a28a89d6bFa53b2b3F20644AbF417678";
const SP_ID = "6277101737415753303494463254943603386773776006977025261621";
const STETH_ADDRESS = "0xae7ab96520DE3A18E5e111B5EaAb095312D7fE84"; // Mainnet stETH

async function main() {
    const provider = new ethers.JsonRpcProvider(RPC_URL);

    // 1. Native ETH
    const ethBalance = await provider.getBalance(RECEIVER);

    // 2. SuperPositions (ERC1155)
    const spAbi = ["function balanceOf(address, uint256) view returns (uint256)"];
    const spContract = new ethers.Contract(SP_ADDRESS, spAbi, provider);
    const spBalance = await spContract.balanceOf(RECEIVER, SP_ID);

    // 3. stETH (ERC20)
    const erc20Abi = ["function balanceOf(address) view returns (uint256)"];
    const stethContract = new ethers.Contract(STETH_ADDRESS, erc20Abi, provider);
    const stethBalance = await stethContract.balanceOf(RECEIVER);

    console.table({
        "Account": RECEIVER,
        "Native ETH": ethers.formatEther(ethBalance),
        "SuperPositions (Exploit)": ethers.formatEther(spBalance), // Assuming 18 decimals
        "stETH (Underlying)": ethers.formatEther(stethBalance)
    });
}

main().catch(console.error);
