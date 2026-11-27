// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/token/ERC721/IERC721.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import "@openzeppelin/contracts/utils/Pausable.sol";
import "./InstitutionRegistry.sol";
import "./AchievementManager.sol";

contract CredentialNFT is ERC721URIStorage, ReentrancyGuard, Pausable {
    InstitutionRegistry public registry;
    AchievementManager public achievementManager;

    uint256 public nextTokenId;
    uint256 public constant MAX_BATCH_SIZE = 50;

    struct Credential {
        address issuer;
        bytes32 category;
        uint256 points;
        uint256 expiryTimestamp;
        bool isRevoked;
    }

    mapping(uint256 => Credential) public credentials;

    event CredentialIssued(uint256 indexed tokenId, address indexed learner, address indexed issuer, uint256 points);
    event CredentialRevoked(uint256 indexed tokenId, address indexed issuer, string reason);

    error ZeroAddress();
    error EmptyURI();
    error UnauthorizedInstitution();
    error InvalidBatchSize();
    error ArrayLengthMismatch();
    error InvalidExpiry();
    error CredentialAlreadyRevoked();
    error NonTransferable();
    error TokenNotExist();

    modifier onlyApprovedInstitution() {
        if (!registry.isApprovedInstitution(msg.sender)) revert UnauthorizedInstitution();
        _;
    }

    modifier onlyAdmin() {
        if (!registry.isAdmin(msg.sender)) revert UnauthorizedInstitution();
        _;
    }

    constructor(address _registry, address _achievementManager) 
        ERC721("LearningCredential", "LCT") 
    {
        if (_registry == address(0) || _achievementManager == address(0)) revert ZeroAddress();
        registry = InstitutionRegistry(_registry);
        achievementManager = AchievementManager(_achievementManager);
    }

    function pause() external onlyAdmin { _pause(); }
    function unpause() external onlyAdmin { _unpause(); }

    function _update(address to, uint256 tokenId, address auth) internal override returns (address) {
        address from = _ownerOf(tokenId);
        if (from != address(0) && to != address(0)) {
            revert NonTransferable();
        }
        return super._update(to, tokenId, auth);
    }

    function approve(address to, uint256 tokenId) public pure override(ERC721, IERC721) {
        revert NonTransferable();
    }

    function setApprovalForAll(address operator, bool approved) public pure override(ERC721, IERC721) {
        revert NonTransferable();
    }

    function issueCredential(
        address _learner,
        string memory _uri,
        bytes32 _category,
        uint256 _points,
        uint256 _expiryTimestamp
    ) external onlyApprovedInstitution nonReentrant whenNotPaused returns (uint256) {
        if (_learner == address(0)) revert ZeroAddress();
        if (_expiryTimestamp <= block.timestamp) revert InvalidExpiry();
        if (bytes(_uri).length == 0) revert EmptyURI();

        uint256 tokenId = nextTokenId++;
        
        _safeMint(_learner, tokenId);
        _setTokenURI(tokenId, _uri);

        credentials[tokenId] = Credential({
            issuer: msg.sender,
            category: _category,
            points: _points,
            expiryTimestamp: _expiryTimestamp,
            isRevoked: false
        });

        if (_points > 0) {
            achievementManager.addPoints(_learner, _points);
        }

        emit CredentialIssued(tokenId, _learner, msg.sender, _points);
        return tokenId;
    }

    function batchIssueCredential(
        address[] memory _learners,
        string[] memory _uris,
        bytes32 _category,
        uint256[] memory _points,
        uint256[] memory _expiryTimestamps
    ) external onlyApprovedInstitution nonReentrant whenNotPaused {
        uint256 length = _learners.length;
        if (length == 0 || length > MAX_BATCH_SIZE) revert InvalidBatchSize();
        if (length != _uris.length || length != _points.length || length != _expiryTimestamps.length) {
            revert ArrayLengthMismatch();
        }

        for (uint256 i = 0; i < length; i++) {
            if (_learners[i] == address(0)) revert ZeroAddress();
            if (_expiryTimestamps[i] <= block.timestamp) revert InvalidExpiry();
            if (bytes(_uris[i]).length == 0) revert EmptyURI();

            uint256 tokenId = nextTokenId++;
            _safeMint(_learners[i], tokenId);
            _setTokenURI(tokenId, _uris[i]);

            credentials[tokenId] = Credential({
                issuer: msg.sender,
                category: _category,
                points: _points[i],
                expiryTimestamp: _expiryTimestamps[i],
                isRevoked: false
            });

            if (_points[i] > 0) {
                achievementManager.addPoints(_learners[i], _points[i]);
            }

            emit CredentialIssued(tokenId, _learners[i], msg.sender, _points[i]);
        }
    }

    // Added whenNotPaused circuit breaker protection
    function revokeCredential(uint256 _tokenId, string calldata _reason) external whenNotPaused {
        Credential storage cred = credentials[_tokenId];
        
        if (cred.issuer != msg.sender && !registry.isAdmin(msg.sender)) {
            revert UnauthorizedInstitution(); 
        }
        
        if (cred.isRevoked) revert CredentialAlreadyRevoked();

        cred.isRevoked = true;
        
        if (cred.points > 0) {
            achievementManager.deductPoints(ownerOf(_tokenId), cred.points);
        }

        emit CredentialRevoked(_tokenId, msg.sender, _reason);
    }

    // Fixed vulnerability where non-existent token returns true (compatible with OZ v5)
    function isCredentialValid(uint256 _tokenId) public view returns (bool) {
        if (_ownerOf(_tokenId) == address(0)) return false; // 检查 Token 是否存在
        
        Credential memory cred = credentials[_tokenId];
        if (cred.isRevoked) return false;
        if (block.timestamp >= cred.expiryTimestamp) return false;
        return true;
    }

    // Advanced feature: Returns all credential details in a single call, highly convenient for frontend
    function getCredentialDetail(uint256 _tokenId) external view returns (
        address issuer,
        bytes32 category,
        uint256 points,
        uint256 expiryTimestamp,
        bool isRevoked,
        bool isValid,
        address owner
    ) {
        if (_ownerOf(_tokenId) == address(0)) revert TokenNotExist();
        
        Credential memory cred = credentials[_tokenId];
        return (
            cred.issuer,
            cred.category,
            cred.points,
            cred.expiryTimestamp,
            cred.isRevoked,
            isCredentialValid(_tokenId),
            ownerOf(_tokenId)
        );
    }

    function tokenURI(uint256 tokenId) public view override(ERC721URIStorage) returns (string memory) {
        return super.tokenURI(tokenId);
    }

    function supportsInterface(bytes4 interfaceId) public view override(ERC721URIStorage) returns (bool) {
        return super.supportsInterface(interfaceId);
    }
}