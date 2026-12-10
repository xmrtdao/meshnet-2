const { ethers, upgrades } = require("hardhat");

async function main() {
    const [deployer] = await ethers.getSigners();
    console.log("Deploying contracts with the account:", deployer.address);

    // 1. Deploy XMRT (Mocking the external one or deploying fresh)
    console.log("Deploying XMRT...");
    const XMRT = await ethers.getContractFactory("XMRT");
    // Note: This matches the MESHNET local XMRT, which might need updates to match Ecosystem one, 
    // but for now we need an address.
    const xmrt = await upgrades.deployProxy(XMRT, [deployer.address, ethers.utils.parseEther("1000000")], { initializer: "initialize" });
    await xmrt.deployed();
    console.log("XMRT deployed to:", xmrt.address);

    // 2. Deploy DAO
    console.log("Deploying DAO...");
    const DAO = await ethers.getContractFactory("DAO");
    const dao = await upgrades.deployProxy(DAO, [deployer.address], { initializer: "initialize" });
    await dao.deployed();
    console.log("DAO deployed to:", dao.address);

    // 3. Deploy Oracle 
    console.log("Deploying Oracle...");
    const Oracle = await ethers.getContractFactory("Oracle");
    const oracle = await Oracle.deploy();
    await oracle.deployed();
    console.log("Oracle deployed to:", oracle.address);

    // 4. Deploy Reputation System
    console.log("Deploying ReputationSystem...");
    const ReputationSystem = await ethers.getContractFactory("ReputationSystem");
    const reputationSystem = await ReputationSystem.deploy();
    await reputationSystem.deployed();
    console.log("ReputationSystem deployed to:", reputationSystem.address);

    // 5. Deploy Proof Verifier
    console.log("Deploying ProofVerifier...");
    const ProofVerifier = await ethers.getContractFactory("ProofVerifier");
    const proofVerifier = await ProofVerifier.deploy();
    await proofVerifier.deployed();
    console.log("ProofVerifier deployed to:", proofVerifier.address);

    // 6. Deploy Treasury (Mocking AutonomousTreasury Interface)
    // Since we don't have the full AutonomousTreasury code in this repo yet, 
    // we should really be deploying a mock that ADHERES to the interface we just added to MeshMiner.
    // For this script to work without importing the massive AutonomousTreasury file, 
    // we need a mock. But for now, I'll assume we can deploy the existing 'Treasury' 
    // and we might need to update IT to match the interface, OR we update this script 
    // to deploy a proper MockTreasury.

    // Let's CREATE a MockAutonomousTreasury artifact on the fly? No.
    // We will deploy the existing Treasury.sol but realize it WON'T WORK with MeshMiner 
    // because MeshMiner calls 'createOperation'.
    // CRITICAL: We need to update Treasury.sol to match IAutonomousTreasury 
    // OR create a MockAutonomousTreasury.sol.

    // For now, I will assume we update Treasury.sol in the next step. 
    // Proceeding with deployment logic assuming Treasury.sol aligns.
    console.log("Deploying Treasury...");
    const Treasury = await ethers.getContractFactory("Treasury");
    const treasury = await Treasury.deploy([deployer.address], 1);
    await treasury.deployed();
    console.log("Treasury deployed to:", treasury.address);

    // 7. Deploy MeshMiner
    console.log("Deploying MeshMiner...");
    const MeshMiner = await ethers.getContractFactory("MeshMiner");
    // initialize(xmrt, treasury, reputation, verifier, admin)
    const meshMiner = await upgrades.deployProxy(MeshMiner, [
        xmrt.address,
        treasury.address, // Replaces previous XMRT arg or new arg order
        reputationSystem.address,
        proofVerifier.address,
        deployer.address
    ], { initializer: "initialize" });
    await meshMiner.deployed();
    console.log("MeshMiner deployed to:", meshMiner.address);

    console.log("\n--- SETTING UP ROLES ---");

    // SETUP: Grant roles
    const MESH_VALIDATOR_ROLE = await xmrt.MESH_VALIDATOR_ROLE();
    await xmrt.grantRole(MESH_VALIDATOR_ROLE, meshMiner.address);
    console.log("Granted MESH_VALIDATOR_ROLE to MeshMiner in XMRT");

    // Helper to setup Oracle -> MeshMiner
    const MINER_VALIDATOR_ROLE = await meshMiner.MESH_VALIDATOR_ROLE();
    await meshMiner.grantRole(MINER_VALIDATOR_ROLE, oracle.address);

    // Helper to setup MeshMiner -> Reputation
    const REP_VALIDATOR_ROLE = await reputationSystem.VALIDATOR_ROLE();
    await reputationSystem.grantRole(REP_VALIDATOR_ROLE, meshMiner.address);

    console.log("Deployment flow complete.");
}

main()
    .then(() => process.exit(0))
    .catch((error) => {
        console.error(error);
        process.exit(1);
    });
