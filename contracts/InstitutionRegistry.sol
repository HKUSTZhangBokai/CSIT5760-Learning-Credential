// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/access/AccessControl.sol";

contract InstitutionRegistry is AccessControl {
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");

    mapping(address => bool) public isApprovedInstitution;

    event InstitutionApproved(address indexed institution);
    event InstitutionRemoved(address indexed institution);

    error ZeroAddress();
    error AlreadyApproved();
    error NotApproved();

    constructor() {
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(ADMIN_ROLE, msg.sender);
    }

    function approveInstitution(address _institution) external onlyRole(ADMIN_ROLE) {
        if (_institution == address(0)) revert ZeroAddress();
        if (isApprovedInstitution[_institution]) revert AlreadyApproved();

        isApprovedInstitution[_institution] = true;
        emit InstitutionApproved(_institution);
    }

    function removeInstitution(address _institution) external onlyRole(ADMIN_ROLE) {
        if (_institution == address(0)) revert ZeroAddress();
        if (!isApprovedInstitution[_institution]) revert NotApproved();

        isApprovedInstitution[_institution] = false;
        emit InstitutionRemoved(_institution);
    }

    function isAdmin(address _account) external view returns (bool) {
        return hasRole(ADMIN_ROLE, _account);
    }
}