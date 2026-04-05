// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/AMM.sol";
import "../src/Tokens.sol";

contract AMMTest is Test {
    AMM amm;
    TokenA tokenA;
    TokenB tokenB;
    LPToken lpToken;

    address provider1 = address(0x1);
    address provider2 = address(0x2);
    address swapper = address(0x3);

    function setUp() public {
        tokenA = new TokenA();
        tokenB = new TokenB();
        amm = new AMM(address(tokenA), address(tokenB));
        lpToken = amm.lpToken();

        tokenA.mint(provider1, 10000 ether);
        tokenB.mint(provider1, 10000 ether);
        tokenA.mint(provider2, 10000 ether);
        tokenB.mint(provider2, 10000 ether);
        tokenA.mint(swapper, 1000 ether);
        tokenB.mint(swapper, 1000 ether);

        vm.startPrank(provider1);
        tokenA.approve(address(amm), type(uint).max);
        tokenB.approve(address(amm), type(uint).max);
        vm.stopPrank();

        vm.startPrank(provider2);
        tokenA.approve(address(amm), type(uint).max);
        tokenB.approve(address(amm), type(uint).max);
        vm.stopPrank();

        vm.startPrank(swapper);
        tokenA.approve(address(amm), type(uint).max);
        tokenB.approve(address(amm), type(uint).max);
        vm.stopPrank();
    }

    function test_AddLiquidity_FirstProvider() public {
        vm.prank(provider1);
        uint shares = amm.addLiquidity(100 ether, 100 ether);
        assertEq(shares, 100 ether);
        assertEq(amm.reserve0(), 100 ether);
        assertEq(amm.reserve1(), 100 ether);
    }

    function test_AddLiquidity_SubsequentProvider() public {
        vm.prank(provider1);
        amm.addLiquidity(100 ether, 100 ether);

        vm.prank(provider2);
        uint shares = amm.addLiquidity(50 ether, 50 ether);
        assertEq(shares, 50 ether);
        assertEq(amm.reserve0(), 150 ether);
    }

    function test_Revert_SingleSidedLiquidity() public {
        vm.prank(provider1);
        amm.addLiquidity(100 ether, 100 ether);

        vm.expectRevert("Non-proportional amounts");
        vm.prank(provider2);
        amm.addLiquidity(50 ether, 20 ether);
    }

    function test_RemoveLiquidity_Partial() public {
        vm.prank(provider1);
        amm.addLiquidity(100 ether, 100 ether);

        vm.prank(provider1);
        (uint a0, uint a1) = amm.removeLiquidity(50 ether);
        assertEq(a0, 50 ether);
        assertEq(amm.reserve0(), 50 ether);
    }

    function test_RemoveLiquidity_Full() public {
        vm.prank(provider1);
        amm.addLiquidity(100 ether, 100 ether);

        vm.prank(provider1);
        amm.removeLiquidity(100 ether);
        assertEq(amm.reserve0(), 0);
        assertEq(amm.reserve1(), 0);
    }

    function test_Swap_TokenAToTokenB() public {
        vm.prank(provider1);
        amm.addLiquidity(1000 ether, 1000 ether);

        vm.prank(swapper);
        uint out = amm.swap(address(tokenA), 10 ether, 0);
        assertGt(out, 0);
        assertEq(tokenB.balanceOf(swapper), 1000 ether + out);
    }

    function test_Swap_TokenBToTokenA() public {
        vm.prank(provider1);
        amm.addLiquidity(1000 ether, 1000 ether);

        vm.prank(swapper);
        uint out = amm.swap(address(tokenB), 10 ether, 0);
        assertGt(out, 0);
        assertEq(tokenA.balanceOf(swapper), 1000 ether + out);
    }

    function test_Revert_Swap_Slippage() public {
        vm.prank(provider1);
        amm.addLiquidity(1000 ether, 1000 ether);

        vm.expectRevert("Slippage protection: output too low");
        vm.prank(swapper);
        amm.swap(address(tokenA), 10 ether, 10 ether); 
    }

    function test_K_Increases_After_Swap() public {
        vm.prank(provider1);
        amm.addLiquidity(1000 ether, 1000 ether);
        uint kBefore = amm.reserve0() * amm.reserve1();

        vm.prank(swapper);
        amm.swap(address(tokenA), 10 ether, 0);

        uint kAfter = amm.reserve0() * amm.reserve1();
        assertGt(kAfter, kBefore);
    }

    function test_Revert_Swap_ZeroAmount() public {
        vm.expectRevert("Zero amountIn");
        vm.prank(swapper);
        amm.swap(address(tokenA), 0, 0);
    }

    function test_Revert_AddLiquidity_ZeroAmount() public {
        vm.expectRevert("Zero amounts");
        vm.prank(provider1);
        amm.addLiquidity(0, 0);
    }

    function test_GetAmountOut() public {
        uint amountIn = 1000;
        uint resIn = 10000;
        uint resOut = 10000;
        
        uint out = amm.getAmountOut(amountIn, resIn, resOut);
        assertEq(out, 906);
    }

    function test_PriceImpact_LargeSwap() public {
        vm.prank(provider1);
        amm.addLiquidity(100 ether, 100 ether);

        vm.prank(swapper);
        uint out = amm.swap(address(tokenA), 50 ether, 0);
        assertLt(out, 35 ether); 
    }

    function test_Events_LiquidityAdded() public {
        vm.startPrank(provider1);
        vm.expectEmit(true, false, false, true);
        emit AMM.LiquidityAdded(provider1, 100 ether, 100 ether, 100 ether);
        amm.addLiquidity(100 ether, 100 ether);
        vm.stopPrank();
    }

    function testFuzz_Swap(uint256 amountIn) public {
    vm.assume(amountIn > 0.01 ether && amountIn < 500 ether);
    
    vm.prank(provider1);
    amm.addLiquidity(1000 ether, 1000 ether);

    vm.prank(swapper);
    uint out = amm.swap(address(tokenA), amountIn, 0);
    assertGt(out, 0);
}
}