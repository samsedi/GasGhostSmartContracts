import { defineConfig } from "hardhat/config";
import hardhatToolboxMochaEthers from "@nomicfoundation/hardhat-toolbox-mocha-ethers";
import * as dotenv from "dotenv";

dotenv.config();

export default defineConfig({
  plugins: [hardhatToolboxMochaEthers],
  solidity: "0.8.28",
  paths: {
    sources: "./contracts",
  },
  networks: {
    hardhat: {
      type: "edr-simulated",
      chainId: 31337,
    },
    sepolia: {
      type: "http",
      url: process.env.ALCHEMY_SEPOLIA_URL ?? "",
      accounts: process.env.RELAYER_PRIVATE_KEY
          ? [process.env.RELAYER_PRIVATE_KEY]
          : [],
      chainId: 11155111,
    },
  },
});