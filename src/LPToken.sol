// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./MyToken.sol";

contract LPToken is MyToken {
    address public amm;

    constructor() {
        amm = msg.sender;
        name = "AMM Liquidity Provider Token";
        symbol = "ALP";
    }

    modifier onlyAMM() {
        require(msg.sender == amm, "Only AMM can call this");
        _;
    }

    function mint(address to, uint amount) public override onlyAMM {
        balanceOf[to] += amount;
        totalSupply += amount;
    }

    function burn(address from, uint amount) external onlyAMM {
        balanceOf[from] -= amount;
        totalSupply -= amount;
    }
}