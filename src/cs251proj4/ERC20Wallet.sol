// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

import "src/1-erc20/interfaces/IERC20Wallet.sol";
import "openzeppelin-contracts/contracts/token/ERC20/utils/SafeERC20.sol";

contract ERC20Wallet is IERC20Wallet {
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

    function transferERC20(address token, address recipient, uint256 amount) external {
        // ... your code here
        require(msg.sender == owner, NotAuthorized());
        SafeERC20.safeTransfer(IERC20(token), recipient, amount);
    }

    function approveERC20(address token, address spender, uint256 amount) external {
        // ... your code here
        require(msg.sender == owner, NotAuthorized());
        SafeERC20.forceApprove(IERC20(token), spender, amount);
    }
}
