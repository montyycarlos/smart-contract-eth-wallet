// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

import "src/3-aave/interfaces/IAaveSupplier.sol";
import "src/3-aave/interfaces/IPool.sol";
import "src/3-aave/AaveAddresses.sol";
import "src/3-aave/interfaces/IWETH.sol";
import "openzeppelin-contracts/contracts/token/ERC20/utils/SafeERC20.sol";

contract AaveSupplier is IAaveSupplier {
    address public owner;
    IPool pool = IPool(AaveAddresses.POOL);
    IWETH iweth = IWETH(AaveAddresses.WETH);

    constructor() {
        owner = msg.sender;
    }

    receive() external payable {}

    // deposit ERC20 tokens owned by this contract to Aave
    function depositERC20(address asset, uint256 amount) external {
        require(msg.sender == owner);
        uint256 balance = IERC20(asset).balanceOf(address(this));
        require(amount <= balance, "Not enough amount");
        SafeERC20.forceApprove(IERC20(asset), AaveAddresses.POOL, amount);
        pool.supply(asset, amount, address(this), 0);
    }

    // withdraw ERC20 tokens from Aave , send them to the recipient
    function withdrawERC20(
        address asset,
        uint256 amount,
        address recipient
    ) external {
        // ...
        require(msg.sender == owner);
        uint256 balance = IERC20(AaveAddresses.getAToken(asset)).balanceOf(address(this));
        require(amount <= balance, "Not enough amount");
        pool.withdraw(asset, amount, recipient);
    }

    // wraps the contract balance of ETH to WETH and deposits it to Aave
    function depositEth() external payable {
        // ...
        require(msg.sender == owner);
        uint256 ethBal = address(this).balance;
        require(ethBal > 0, "No ETH to wrap");
        iweth.deposit{value: ethBal}();
        // approve Aave Pool to spend WETH
        SafeERC20.forceApprove(
            IERC20(AaveAddresses.WETH),
            AaveAddresses.POOL,
            ethBal
        );
        // deposit WETH into Aave
        pool.supply(AaveAddresses.WETH, ethBal, address(this), 0);
    }

    // withdraws the contract balance of WETH from Aave, unwraps it to ETH
    // and sends it to the recipient
    function withdrawEth(address recipient) external returns (uint256) {
        require(msg.sender == owner);

        uint256 aWethBal = IERC20(AaveAddresses.aWETH).balanceOf(address(this));
        require(aWethBal > 0, "Nothing to withdraw");

        uint256 wethReceived = pool.withdraw(
            AaveAddresses.WETH,
            type(uint256).max,
            address(this)
        );
        require(wethReceived > 0, "Withdraw returned 0");

        uint256 wethBal = IERC20(AaveAddresses.WETH).balanceOf(address(this));
        require(wethBal > 0, "Insufficient WETH for unwrap");
        iweth.withdraw(wethBal);

        (bool success, ) = recipient.call{value: wethReceived}("");
        require(success, "ETH transfer failed");

        return wethReceived;
    }
}
