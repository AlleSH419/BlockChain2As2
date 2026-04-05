// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/MyToken.sol";

contract BaseTest is Test {
    MyToken public token;
    address public user1 = address(0x1);
    address public user2 = address(0x2);
    address public user3 = address(0x3);
    uint256 public initialSupply = 1500;

    function setUp() public virtual {
        token = new MyToken();
        token.mint(user1, 1000);
        token.mint(user2, 500);
    }
}