// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./Base.t.sol";

contract MyTokenFuzzTest is BaseTest {
    function testFuzz_Transfer(address to, uint256 amount) public {
        vm.assume(to != address(0));
        vm.assume(to != user1); 
        vm.assume(amount > 0 && amount <= 1000);

        uint256 initialBalanceTo = token.balanceOf(to);

        vm.prank(user1);
        token.transfer(to, amount);

        assertEq(token.balanceOf(to), initialBalanceTo + amount);
        assertEq(token.balanceOf(user1), 1000 - amount);
    }
}