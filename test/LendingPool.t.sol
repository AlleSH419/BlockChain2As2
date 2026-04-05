// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/LendingPool.sol";
import "../src/Tokens.sol";

contract LendingPoolTest is Test {
    TokenA token;
    LendingPool pool;

    address user = address(1);
    address liquidator = address(2);

    function setUp() public {
        token = new TokenA();
        pool = new LendingPool(address(token));

        token.mint(user, 1000);

        vm.startPrank(user);
        token.approve(address(pool), type(uint).max);
        vm.stopPrank();
    }

    function testDeposit() public {
        vm.prank(user);
        pool.deposit(500);

        (uint col,,) = pool.users(user);
        assertEq(col, 500);
    }

    function testBorrowWithinLTV() public {
        vm.startPrank(user);
        pool.deposit(1000);
        pool.borrow(700);
        vm.stopPrank();

        (,uint debt,) = pool.users(user);
        assertEq(debt, 700);
    }

    function testBorrowExceedLTV() public {
        vm.startPrank(user);
        pool.deposit(1000);
        vm.expectRevert("LTV exceeded");
        pool.borrow(800);
        vm.stopPrank();
    }

    function testRepayFull() public {
        vm.startPrank(user);
        pool.deposit(1000);
        pool.borrow(500);
        pool.repay(500);
        vm.stopPrank();

        (,uint debt,) = pool.users(user);
        assertEq(debt, 0);
    }

    function testRepayPartial() public {
        vm.startPrank(user);
        pool.deposit(1000);
        pool.borrow(500);
        pool.repay(200);
        vm.stopPrank();

        (,uint debt,) = pool.users(user);
        assertEq(debt, 300);
    }

    function testWithdraw() public {
        vm.startPrank(user);
        pool.deposit(1000);
        pool.withdraw(500);
        vm.stopPrank();

        (uint col,,) = pool.users(user);
        assertEq(col, 500);
    }

    function testWithdrawFailWithDebt() public {
        vm.startPrank(user);
        pool.deposit(1000);
        pool.borrow(700);
        vm.expectRevert("health < 1");
        pool.withdraw(500);
        vm.stopPrank();
    }

    function testInterestAccrual() public {
        vm.startPrank(user);
        pool.deposit(1000);
        pool.borrow(500);
        vm.stopPrank();

        vm.warp(block.timestamp + 365 days);

        vm.prank(user);
        pool.repay(1); 

        (,uint debt,) = pool.users(user);
        assertGt(debt, 500);
    }

    function testLiquidation() public {
        vm.startPrank(user);
        pool.deposit(1000);
        pool.borrow(750);
        vm.stopPrank();

        vm.warp(block.timestamp + 10 * 365 days);

        token.mint(liquidator, 5000); 
        vm.startPrank(liquidator);
        token.approve(address(pool), type(uint).max);

        pool.liquidate(user);
        vm.stopPrank();

        (uint col, uint debt,) = pool.users(user);
        assertEq(col, 0);  
        assertEq(debt, 0); 
        assertGt(token.balanceOf(liquidator), 5000 - 750); 
    }

    function testHealthFactor() public {
        vm.startPrank(user);
        pool.deposit(1000);
        pool.borrow(500);
        vm.stopPrank();

        uint hf = pool.getHealthFactor(user);
        assertGt(hf, 1e18);
    }
}