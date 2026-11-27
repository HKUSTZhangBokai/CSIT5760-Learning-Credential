const { expect } = require("chai");
const { ethers } = require("hardhat");
const { loadFixture } = require("@nomicfoundation/hardhat-toolbox/network-helpers");

describe("Learning Credential System", function () {
    async function deployCredentialSystemFixture() {
        const [admin, institution, unauthorizedInst, learner1, learner2] = await ethers.getSigners();

        const Registry = await ethers.getContractFactory("InstitutionRegistry");
        const registry = await Registry.deploy();

        const Manager = await ethers.getContractFactory("AchievementManager");
        const manager = await Manager.deploy();

        const NFT = await ethers.getContractFactory("CredentialNFT");
        const nft = await NFT.deploy(await registry.getAddress(), await manager.getAddress());

        await manager.setCredentialNFT(await nft.getAddress());
        await registry.approveInstitution(institution.address);

        const block = await ethers.provider.getBlock("latest");
        const futureExpiry = block.timestamp + 86400; 

        return { registry, manager, nft, admin, institution, unauthorizedInst, learner1, learner2, futureExpiry };
    }

    describe("1. Institution Management & Pause", function () {
        it("Should allow admin to approve an institution", async function () {
            const { registry, unauthorizedInst } = await loadFixture(deployCredentialSystemFixture);
            await expect(registry.approveInstitution(unauthorizedInst.address))
                .to.emit(registry, "InstitutionApproved");
            expect(await registry.isApprovedInstitution(unauthorizedInst.address)).to.be.true;
        });

        it("Should allow admin to pause and unpause the system", async function () {
            const { nft, admin } = await loadFixture(deployCredentialSystemFixture);
            await nft.connect(admin).pause();
            await nft.connect(admin).unpause();
        });
    });

    describe("2. Credential Issuance", function () {
        it("Should allow approved institution to issue a credential", async function () {
            const { nft, manager, institution, learner1, futureExpiry } = await loadFixture(deployCredentialSystemFixture);
            
            const uri = "ipfs://mockuri";
            const category = ethers.encodeBytes32String("MATH");
            const points = 100;

            await expect(nft.connect(institution).issueCredential(learner1.address, uri, category, points, futureExpiry))
                .to.emit(nft, "CredentialIssued")
                .and.to.emit(manager, "TierChanged").withArgs(learner1.address, "Bronze", "Silver");

            expect(await nft.ownerOf(0)).to.equal(learner1.address);
            expect(await manager.achievementPoints(learner1.address)).to.equal(100);
            expect(await nft.isCredentialValid(0)).to.be.true;
        });

        it("Should revert if batch size exceeds 50 (Boundary)", async function () {
            const { nft, institution, futureExpiry } = await loadFixture(deployCredentialSystemFixture);
            const learners = Array(51).fill(institution.address);
            const uris = Array(51).fill("ipfs://");
            const points = Array(51).fill(10);
            const expiries = Array(51).fill(futureExpiry);

            await expect(
                nft.connect(institution).batchIssueCredential(learners, uris, ethers.ZeroHash, points, expiries)
            ).to.be.revertedWithCustomError(nft, "InvalidBatchSize");
        });
    });

    describe("3. Non-Transferable & Advanced Query", function () {
        it("Should revert transfer and return correct detail", async function () {
            const { nft, institution, learner1, learner2, futureExpiry } = await loadFixture(deployCredentialSystemFixture);
            await nft.connect(institution).issueCredential(learner1.address, "ipfs://", ethers.encodeBytes32String("CS"), 10, futureExpiry);

            // Attempt to transfer should revert
            await expect(
                nft.connect(learner1).transferFrom(learner1.address, learner2.address, 0)
            ).to.be.revertedWithCustomError(nft, "NonTransferable");

            // Test advanced query interface
            const detail = await nft.getCredentialDetail(0);
            expect(detail.owner).to.equal(learner1.address);
            expect(detail.isValid).to.be.true;
        });
    });

    describe("4. Revocation and Admin Power", function () {
        it("Should allow Admin (not issuer) to emergency revoke a credential", async function () {
            const { nft, manager, admin, institution, learner1, futureExpiry } = await loadFixture(deployCredentialSystemFixture);
            
            await nft.connect(institution).issueCredential(learner1.address, "ipfs://", ethers.ZeroHash, 100, futureExpiry);
            
            // Admin force revokes with a reason
            await expect(nft.connect(admin).revokeCredential(0, "Fraud detected"))
                .to.emit(nft, "CredentialRevoked")
                .withArgs(0, admin.address, "Fraud detected");

            expect(await nft.isCredentialValid(0)).to.be.false;
            expect(await manager.achievementPoints(learner1.address)).to.equal(0);
        });
    });
});