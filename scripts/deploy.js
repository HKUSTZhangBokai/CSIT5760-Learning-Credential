const { ethers } = require("hardhat");

async function main() {
  const [deployer] = await ethers.getSigners();
  console.log("Deploying contracts with the account:", deployer.address);
  console.log("Account balance:", (await deployer.provider.getBalance(deployer.address)).toString());

  // 1. Deploy InstitutionRegistry
  const Registry = await ethers.getContractFactory("InstitutionRegistry");
  const registry = await Registry.deploy();
  await registry.waitForDeployment();
  console.log("InstitutionRegistry deployed to:", await registry.getAddress());

  // 2. Deploy AchievementManager
  const Manager = await ethers.getContractFactory("AchievementManager");
  const manager = await Manager.deploy();
  await manager.waitForDeployment();
  console.log("AchievementManager deployed to:", await manager.getAddress());

  // 3. Deploy CredentialNFT
  const NFT = await ethers.getContractFactory("CredentialNFT");
  const nft = await NFT.deploy(await registry.getAddress(), await manager.getAddress());
  await nft.waitForDeployment();
  console.log("CredentialNFT deployed to:", await nft.getAddress());

  // 4. Set CredentialNFT in Manager
  const tx1 = await manager.setCredentialNFT(await nft.getAddress());
  await tx1.wait();
  console.log("AchievementManager updated with CredentialNFT address");

  // 5. Approve an institution 
  const institutionAddress = "0x50Fe321722091ebCE241263974876C57B06E45a4"; 
  if (institutionAddress !== "YOUR_TEST_INSTITUTION_ADDRESS") {
      const tx2 = await registry.approveInstitution(institutionAddress);
      await tx2.wait();
      console.log("Institution approved:", institutionAddress);
  }
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });