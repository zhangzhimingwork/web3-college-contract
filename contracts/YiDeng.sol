// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {ERC20Permit} from "@openzeppelin/contracts/token/ERC20/extensions/ERC20Permit.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

contract YiDeng is ERC20, ERC20Permit, Ownable, ReentrancyGuard {
    uint256 public constant EXCHANGE_RATE = 4000; // 1 ETH = 4000 YD

    event TokensExchanged(
        address indexed user,
        uint256 ethAmount,
        uint256 tokenAmount
    );

    constructor()
        ERC20("YiDeng", "YD")
        ERC20Permit("YiDeng")
        Ownable(msg.sender)
    {
        // 初始发币量为1万个，精度为18位小数
        _mint(msg.sender, 10000 * 10 ** decimals());
    }

    /**
     * @dev 用户可以用ETH兑换YD代币
     * 兑换比例：1 ETH = 4000 YD
     */
    function exchangeETHForTokens() external payable nonReentrant {
        require(msg.value > 0, "Must send ETH to exchange");

        uint256 tokenAmount = msg.value * EXCHANGE_RATE;

        // 给用户铸造代币
        _mint(msg.sender, tokenAmount);

        emit TokensExchanged(msg.sender, msg.value, tokenAmount);
    }

    /**
     * @dev 合约拥有者可以提取合约中的ETH
     */
    function withdrawETH() external onlyOwner {
        uint256 balance = address(this).balance;
        require(balance > 0, "No ETH to withdraw");

        (bool success, ) = payable(owner()).call{value: balance}("");
        require(success, "ETH withdrawal failed");
    }

    /**
     * @dev 获取合约ETH余额
     */
    function getContractETHBalance() external view returns (uint256) {
        return address(this).balance;
    }

    /**
     * @dev 获取兑换预览：输入ETH数量，返回可兑换的YD数量
     */
    function getExchangePreview(
        uint256 ethAmount
    ) external pure returns (uint256) {
        return ethAmount * EXCHANGE_RATE;
    }
}
