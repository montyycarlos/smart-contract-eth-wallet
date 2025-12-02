// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

import "src/2-multisig/interfaces/IMultisigWallet.sol";

contract MultisigWallet is IMultisigWallet {
    address[] public admins;
    // maps actions to # of approvals
    mapping(bytes32 => address[]) public approvals;

    constructor(address[] memory _admins) {
        // ... your code here
        require(_admins.length == 3, BadConfig());
        // less gas than squared for loop for 3 admins
        require(_admins[0] != _admins[1] && _admins[0] != _admins[2]
        && _admins[1] != _admins[2], BadConfig());
        admins = _admins;
    }

    function approve(bytes calldata action) external {
        // ... your code here
        // require that msg.sender is in admin array
        require(
            msg.sender == admins[0] ||
                msg.sender == admins[1] ||
                msg.sender == admins[2],
            NotAuthorized()
        );
        bytes32 key = keccak256(action);
        // Prevent duplicate approvals
        address[] storage approved = approvals[key];
        for (uint i = 0; i < approved.length; i++) {
            if (approved[i] == msg.sender) {
                revert AlreadyApproved();
            }
        }

        // Append sender
        approved.push(msg.sender);
        emit Approved(msg.sender, action);
    }

    function execute(bytes calldata action) external {
        // ... your code here
        bytes32 key = keccak256(action);
        address[] storage approved = approvals[key];
        if (_isAdmin(msg.sender) && !_inApprovals(key, msg.sender)) {
            approved.push(msg.sender);
            emit Approved(msg.sender, action);
        }
        require(approvals[key].length >= 2, NotAuthorized());
        // if multisig conditions are met, execute action
        (bool success, ) = address(this).call(action);
        require(success);
        // remove action from array 
        delete approvals[key];
        emit Executed(msg.sender, action);
    }

    function _isAdmin(address sender) internal view returns (bool) {
        for (uint i = 0; i < admins.length; i++) {
            if (admins[i] == sender) {
                return true;
            }
        }
        return false;
    }

    function _inApprovals(bytes32 key, address sender) internal view returns (bool) {
        address[] storage approved = approvals[key];
        for (uint i = 0; i < approved.length; i++) {
            if (approved[i] == sender) {
                return true;
            }
        }
        return false;
    }

    function transferEth(address payable recipient, uint256 amount) external {
        // ...
        //  check for proper approval 
        bytes32 key = keccak256(msg.data);
        require(approvals[key].length >= 2, NotAuthorized());

        (bool success,) = recipient.call{value: amount}("");
        require(success, FailedTransfer());
    }
}
