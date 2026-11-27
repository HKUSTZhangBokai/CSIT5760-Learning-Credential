// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/access/AccessControl.sol";

contract AchievementManager is AccessControl {
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");

    mapping(address => uint256) public achievementPoints;
    address public credentialNFT;

    event AchievementUpdated(address indexed learner, uint256 previousPoints, uint256 newPoints);
    event TierChanged(address indexed learner, string previousTier, string newTier);
    event CredentialNFTUpdated(address indexed newNFT);

    error ZeroAddress();
    error Unauthorized();
    error ZeroPoints();

    modifier onlyCredentialNFT() {
        if (msg.sender != credentialNFT) revert Unauthorized();
        _;
    }

    constructor() {
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(ADMIN_ROLE, msg.sender);
    }

    function setCredentialNFT(address _nft) external onlyRole(ADMIN_ROLE) {
        if (_nft == address(0)) revert ZeroAddress();
        credentialNFT = _nft;
        emit CredentialNFTUpdated(_nft);
    }

    // Explicit getter for external/frontend calls
    function getPoints(address _learner) external view returns (uint256) {
        return achievementPoints[_learner];
    }

    function addPoints(address _learner, uint256 _points) external onlyCredentialNFT {
        if (_points == 0) revert ZeroPoints();
        
        string memory oldTier = getLearnerTier(_learner);
        uint256 oldPoints = achievementPoints[_learner];
        
        achievementPoints[_learner] += _points;
        
        emit AchievementUpdated(_learner, oldPoints, achievementPoints[_learner]);
        _emitTierChangeIfNeeded(_learner, oldTier);
    }

    function deductPoints(address _learner, uint256 _points) external onlyCredentialNFT {
        if (_points == 0) revert ZeroPoints();

        string memory oldTier = getLearnerTier(_learner);
        uint256 oldPoints = achievementPoints[_learner];
        uint256 newPoints;
        
        // Business logic: Set to 0 if deduction exceeds current points to ensure revocation never fails due to insufficient points.
        if (oldPoints < _points) {
            newPoints = 0;
        } else {
            newPoints = oldPoints - _points;
        }
        
        achievementPoints[_learner] = newPoints;

        emit AchievementUpdated(_learner, oldPoints, newPoints);
        _emitTierChangeIfNeeded(_learner, oldTier);
    }

    function getLearnerTier(address _learner) public view returns (string memory) {
        uint256 points = achievementPoints[_learner];
        if (points >= 600) return "Platinum";
        if (points >= 300) return "Gold";
        if (points >= 100) return "Silver";
        return "Bronze";
    }

    function _emitTierChangeIfNeeded(address _learner, string memory _oldTier) internal {
        string memory newTier = getLearnerTier(_learner);
        if (keccak256(abi.encodePacked(_oldTier)) != keccak256(abi.encodePacked(newTier))) {
            emit TierChanged(_learner, _oldTier, newTier);
        }
    }
}