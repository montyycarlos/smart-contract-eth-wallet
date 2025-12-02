// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

import "src/0-basic/interfaces/IBasicWallet.sol";

contract BasicWallet is IBasicWallet {
    address public owner;

    // ... your code here
    constructor() {
        owner = msg.sender;
    }

    receive() external payable {}

    function transferEth(address payable recipient, uint256 amount) external {
        // ... your code here
        require(msg.sender == owner, NotAuthorized());
        (bool success,) = recipient.call{value: amount}("");
        require(success, FailedTransfer());
    }
}
