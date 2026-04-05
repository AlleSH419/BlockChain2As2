// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./Base.t.sol";

contract MyTokenTransferTest is BaseTest {
    function test_Mint() public {
        token.mint(user3, 200);
        assertEq(token.balanceOf(user3), 200);
        assertEq(token.totalSupply(), initialSupply + 200);
    }

    function test_TransferSuccess() public {
        vm.prank(user1);
        token.transfer(user2, 100);
        assertEq(token.balanceOf(user1), 900);
        assertEq(token.balanceOf(user2), 600);
    }

    function test_TransferFail_NotEnoughBalance() public {
        vm.expectRevert("Not enough balance");
        vm.prank(user2);
        token.transfer(user1, 1000);
    }

    function test_TransferZero() public {
        vm.prank(user1);
        token.transfer(user2, 0);
        assertEq(token.balanceOf(user1), 1000);
    }
}