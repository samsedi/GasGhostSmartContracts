import "dotenv/config";
import { ethers } from "ethers";
import * as fs from "fs";
import * as path from "path";
import { createRequire } from "module";

const require = createRequire(import.meta.url);

const ForwarderArtifact = require("../artifacts/contracts/Forwarder.sol/Forwarder.json");
const GreeterArtifact = require("../artifacts/contracts/GaslessGreeter.sol/GaslessGreeter.json");

async function main() {
  const alchemyUrl = process.env.ALCHEMY_SEPOLIA_URL;
  const privateKey = process.env.RELAYER_PRIVATE_KEY;

  if (!alchemyUrl) throw new Error("Missing ALCHEMY_SEPOLIA_URL in .env");
  if (!privateKey) throw new Error("Missing RELAYER_PRIVATE_KEY in .env");

  const provider = new ethers.JsonRpcProvider(alchemyUrl);
  const deployer = new ethers.Wallet(privateKey, provider);

  console.log("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━");
  console.log("  Deploying Relayer Contracts to Sepolia");
  console.log("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━");
  console.log(`  Deployer : ${deployer.address}`);

  const balance = await provider.getBalance(deployer.address);
  console.log(`  Balance  : ${ethers.formatEther(balance)} ETH`);
  console.log("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n");

  if (balance === 0n) {
    throw new Error("Wallet has no ETH. Fund it at sepoliafaucet.com");
  }

  // Deploy Forwarder
  console.log("Deploying Forwarder...");
  const ForwarderFactory = new ethers.ContractFactory(
      ForwarderArtifact.abi,
      ForwarderArtifact.bytecode,
      deployer
  );
  const forwarder = await ForwarderFactory.deploy();
  await forwarder.waitForDeployment();
  const forwarderAddress = await forwarder.getAddress();
  console.log(`✓ Forwarder: ${forwarderAddress}\n`);

  // Deploy GaslessGreeter
  console.log("Deploying GaslessGreeter...");
  const GreeterFactory = new ethers.ContractFactory(
      GreeterArtifact.abi,
      GreeterArtifact.bytecode,
      deployer
  );
  const greeter = await GreeterFactory.deploy(forwarderAddress);
  await greeter.waitForDeployment();
  const greeterAddress = await greeter.getAddress();
  console.log(`✓ GaslessGreeter: ${greeterAddress}\n`);

  // Save deployment addresses
  const deployment = {
    network: "sepolia",
    chainId: 11155111,
    forwarder: forwarderAddress,
    greeter: greeterAddress,
    deployedAt: new Date().toISOString(),
    deployer: deployer.address,
  };

  fs.writeFileSync(
      path.join(process.cwd(), "deployment.json"),
      JSON.stringify(deployment, null, 2)
  );

  console.log("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━");
  console.log("  Deployment complete!");
  console.log(`  Forwarder : ${forwarderAddress}`);
  console.log(`  Greeter   : ${greeterAddress}`);
  console.log("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━");
  console.log(`\nView on Etherscan:`);
  console.log(`  https://sepolia.etherscan.io/address/${forwarderAddress}`);
  console.log(`  https://sepolia.etherscan.io/address/${greeterAddress}`);
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});