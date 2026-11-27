markdown
# CSIT5760 Final Project - NFT-Based Decentralized Learning Credential

This repository contains the complete smart contract solution for the Individual Project. The platform allows approved educational institutions to issue non-transferable ERC-721 credentials to learners, featuring achievement-point tracking, tier calculations, and secure revocation.

## Project Structure
- `contracts/`: Solidity smart contracts (`InstitutionRegistry.sol`, `AchievementManager.sol`, `CredentialNFT.sol`).
- `test/`: Hardhat automated test suite (unit and integration tests).
- `scripts/`: Deployment and interaction scripts (`deploy.js`, `interact.js`).
- `screenshots/`: Proof of testing, coverage, security analysis, and Sepolia deployment.
- `audit/`: Security analysis reports.

## Prerequisites
- Node.js (v18+ recommended)
- Hardhat
- MetaMask

## Installation & Testing
```bash
npm install
npx hardhat compile
npx hardhat test
npx hardhat coverage
```

## Security Analysis
The contracts were analyzed using Remix Static Analyzer and Solhint.

```bash
npx solhint 'contracts/**/*.sol'
```

## Deployment (Sepolia Testnet)
To deploy and verify on Sepolia, ensure your .env file is configured with SEPOLIA_RPC_URL, PRIVATE_KEY, and ETHERSCAN_API_KEY.

```bash
npx hardhat run scripts/deploy.js --network sepolia
```

## Deployed Contract Addresses & Verification
- `InstitutionRegistry/`: 0xC210ad43b8eC9BEaBFAC27C246a56b95a85e5151
- `AchievementManager/`: 0x02834D810143AD273e7521f2101374929536900B
- `CredentialNFT/`: 0xA9A083F74C4444592F27eDC96d2B64fa13697e16

(All source code is verified on Sepolia Etherscan)

## Interaction Demonstration
To run the end-to-end interaction script (deploy -> approve -> issue -> verify -> revoke) locally without spending testnet ETH:

```bash
npx hardhat run scripts/interact.js
```

## Student Information
- `Name/`: ZhangBokai
- `Student ID/`: 21344227