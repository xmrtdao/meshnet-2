// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

interface IXMRT {
    // Standard ERC20 or XMRT specific interface
    function transfer(address to, uint256 amount) external returns (bool);
}

interface IAutonomousTreasury {
    enum OperationType {
        Transfer,
        Investment,
        Withdrawal,
        Swap,
        Stake,
        Unstake,
        Yield,
        Rebalance,
        Emergency
    }
    
    function createOperation(
        OperationType _operationType,
        address _targetToken,
        uint256 _amount,
        address _recipient,
        bytes memory _operationData,
        string memory _description,
        uint256 _priority
    ) external returns (uint256);

    function executeOperation(uint256 _operationId) external;
}

interface IReputationSystem {
    function updateReputationOnValidProof(bytes32 rigId) external;
    function updateReputationOnInvalidProof(bytes32 rigId, string memory reason) external;
    function isRigTrustworthy(bytes32 rigId) external view returns (bool);
}

interface IProofVerifier {
    function verifyMiningProof(
        bytes32 rigId,
        uint256 hashCount,
        bytes32 blockHash,
        uint256 timestamp,
        uint256 nonce,
        bytes memory signature,
        address expectedSigner
    ) external returns (bool);
}

contract MeshMiner is AccessControl, Initializable {
    bytes32 public constant MESH_VALIDATOR_ROLE = keccak256("MESH_VALIDATOR_ROLE");

    mapping(bytes32 => address) public rigIdToOwner;
    mapping(bytes32 => uint256) public rigIdToHashes;

    event RigRegistered(bytes32 indexed rigId, address indexed owner);
    event ProofSubmitted(bytes32 indexed rigId, uint256 hashes, bytes signature);
    event RewardDistributed(address indexed miner, uint256 rewardAmount);

    IXMRT public xmrtToken; // Keep reference to token address for treasury request
    IAutonomousTreasury public treasury; // The source of funds
    IReputationSystem public reputationSystem;
    IProofVerifier public proofVerifier;

    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor() {
        _disableInitializers();
    }

    function initialize(
        address _xmrtAddress, 
        address _treasuryAddress,
        address _reputationAddress,
        address _proofVerifierAddress,
        address defaultAdmin
    ) public initializer {
        xmrtToken = IXMRT(_xmrtAddress);
        treasury = IAutonomousTreasury(_treasuryAddress);
        reputationSystem = IReputationSystem(_reputationAddress);
        proofVerifier = IProofVerifier(_proofVerifierAddress);
        __AccessControl_init();
        _setupRole(DEFAULT_ADMIN_ROLE, defaultAdmin);
    }

    function registerRig(bytes32 rigId, address owner) public {
        require(rigIdToOwner[rigId] == address(0), "Rig already registered");
        rigIdToOwner[rigId] = owner;
        emit RigRegistered(rigId, owner);
    }

    function submitProof(
        bytes32 rigId, 
        uint256 hashes, 
        bytes memory signature,
        bytes32 blockHash,
        uint256 timestamp,
        uint256 nonce
    ) public onlyRole(MESH_VALIDATOR_ROLE) {
        // 1. Verify Trustworthiness
        if (address(reputationSystem) != address(0)) {
            require(reputationSystem.isRigTrustworthy(rigId), "Rig not trustworthy");
        }

        // 2. Verify Cryptographic Proof
        bool isValid = true;
        if (address(proofVerifier) != address(0)) {
             // Derive expected signer from rigId (assuming rigId is based on address or mapped)
             address expectedSigner = rigIdToOwner[rigId];
             isValid = proofVerifier.verifyMiningProof(
                rigId, hashes, blockHash, timestamp, nonce, signature, expectedSigner
             );
        }

        if (isValid) {
            rigIdToHashes[rigId] = hashes;
            emit ProofSubmitted(rigId, hashes, signature);
            
            // Update Reputation
            if (address(reputationSystem) != address(0)) {
                reputationSystem.updateReputationOnValidProof(rigId);
            }
        } else {
            if (address(reputationSystem) != address(0)) {
                reputationSystem.updateReputationOnInvalidProof(rigId, "Invalid Proof");
            }
            revert("Invalid Proof");
        }
    }

    event RewardQueued(address indexed miner, uint256 amount, uint256 operationId);

    function distributeReward(address miner, uint256 rewardAmount) public onlyRole(MESH_VALIDATOR_ROLE) {
        // Request transfer from Treasury instead of Minting
        // This makes it compatible with the fixed-supply XMRT in the Ecosystem repo
        
        try treasury.createOperation(
            IAutonomousTreasury.OperationType.Transfer,
            address(xmrtToken),
            rewardAmount,
            miner,
            "",
            "Mining Reward",
            1 // High Priority
        ) returns (uint256 opId) {
            
            // Try to auto-execute (if within limits)
            try treasury.executeOperation(opId) {
                emit RewardDistributed(miner, rewardAmount);
            } catch {
                emit RewardQueued(miner, rewardAmount, opId);
            }
            
        } catch Error(string memory reason) {
            revert(string(abi.encodePacked("Treasury Request Failed: ", reason)));
        } catch {
            revert("Treasury Request Failed");
        }
        
    }

    // This function is a placeholder for off-chain signature validation by Eliza/Oracle.
    // It is not intended to be called on-chain for actual validation in this contract.
    function validateMeshSig(bytes32 rigId, bytes memory signature) public pure returns (bool) {
        return true;
    }
}


