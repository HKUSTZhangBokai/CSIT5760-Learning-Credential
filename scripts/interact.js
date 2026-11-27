const { ethers } = require("hardhat");

async function main() {
  console.log("==================================================");
  console.log("Starting Credential Platform Interaction Demo (Local)");
  console.log("==================================================\n");

  const [admin, institution, learner] = await ethers.getSigners();

  // 1. Dynamically deploy all contracts locally
  console.log("--- 0. Deploying Contracts Locally ---");
  const Registry = await ethers.getContractFactory("InstitutionRegistry");
  const registry = await Registry.deploy();
  await registry.waitForDeployment();

  const Manager = await ethers.getContractFactory("AchievementManager");
  const manager = await Manager.deploy();
  await manager.waitForDeployment();

  const NFT = await ethers.getContractFactory("CredentialNFT");
  const nft = await NFT.deploy(await registry.getAddress(), await manager.getAddress());
  await nft.waitForDeployment();

  await (await manager.setCredentialNFT(await nft.getAddress())).wait();
  console.log("Contracts deployed and linked successfully.\n");

  // 2. Approve institution
  console.log("--- 1. Admin Approving Institution ---");
  await (await registry.connect(admin).approveInstitution(institution.address)).wait();
  console.log(`Institution approved: ${institution.address}\n`);

  // 3. Issue credential by institution
  console.log("--- 2. Institution Issuing Credential ---");
  const mockURI = "ipfs://bafybeigdyrzt5sfp7udm7hu76utq6vhkbbvti4n5xq2w4z7vj6p7b2xq4e";
  const category = ethers.encodeBytes32String("CS101");
  const expiry = Math.floor(Date.now() / 1000) + 86400; 

  const tx = await nft.connect(institution).issueCredential(
      learner.address, 
      mockURI, 
      category, 
      150, 
      expiry
  );
  await tx.wait();
  console.log("Credential issued successfully! TokenID: 0\n");

  // 4. Query learner points and tier
  console.log("--- 3. Query Learner Points and Tier ---");
  let points = await manager.getPoints(learner.address);
  let tier = await manager.getLearnerTier(learner.address);
  console.log(`Learner current points: ${points}`);
  console.log(`Learner current tier: ${tier}\n`); 

  // 5. Revoke credential
  console.log("--- 4. Institution Revoking Credential ---");
  const revokeTx = await nft.connect(institution).revokeCredential(0, "Academic misconduct");
  await revokeTx.wait();
  console.log("Credential revoked successfully.");
  
  points = await manager.getPoints(learner.address);
  tier = await manager.getLearnerTier(learner.address);
  const isValid = await nft.isCredentialValid(0);
  
  console.log(`\nAfter revocation -> Points: ${points}, Tier: ${tier}, Is Valid: ${isValid}`);
  console.log("==================================================");
}

main().then(() => process.exit(0)).catch((error) => {
  console.error(error);
  process.exit(1);
});