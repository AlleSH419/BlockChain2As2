// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./Base.t.sol";

contract MyTokenInvariantTest is BaseTest {
    function setUp() public override {
        super.setUp();
        targetContract(address(token));

        bytes4[] memory selectors = new bytes4[](3);
        selectors[0] = token.transfer.selector;
        selectors[1] = token.approve.selector;
        selectors[2] = token.transferFrom.selector;
        targetSelector(FuzzSelector({addr: address(token), selectors: selectors}));
    }

    function invariant_TotalSupplyConstant() public {
        assertEq(token.totalSupply(), initialSupply);
    }

    function invariant_BalanceLimit() public {
        assertLe(token.balanceOf(user1), token.totalSupply());
        assertLe(token.balanceOf(user2), token.totalSupply());
    }
}