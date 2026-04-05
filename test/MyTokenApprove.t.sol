// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./Base.t.sol";

contract MyTokenApproveTest is BaseTest {
    function test_Approve() public {
        vm.prank(user1);
        token.approve(user2, 200);
        assertEq(token.allowance(user1, user2), 200);
    }

    function test_ApproveOverwrite() public {
        vm.prank(user1);
        token.approve(user2, 200);
        vm.prank(user1);
        token.approve(user2, 500);
        assertEq(token.allowance(user1, user2), 500);
    }

    function test_TransferFromSuccess() public {
        vm.prank(user1);
        token.approve(user2, 200);
        vm.prank(user2);
        token.transferFrom(user1, user3, 100);
        assertEq(token.balanceOf(user3), 100);
    }

    function test_TransferFromFail_NoAllowance() public {
        vm.expectRevert("Not allowed");
        vm.prank(user2);
        token.transferFrom(user1, user3, 100);
    }

    function test_TransferFromFail_NotEnoughBalance() public {
        vm.prank(user1);
        token.approve(user2, 2000);
        vm.expectRevert("Not enough balance");
        vm.prank(user2);
        token.transferFrom(user1, user3, 1500);
    }
}