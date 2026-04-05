// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";

interface IERC20 {
    function totalSupply() external view returns (uint256);
    function balanceOf(address account) external view returns (uint256);
}

interface IUniswapV2Router {
    function swapExactETHForTokens(
        uint amountOutMin,
        address[] calldata path,
        address to,
        uint deadline
    ) external payable returns (uint[] memory amounts);
}

contract ForkTest is Test {
    address constant USDC = 0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48;
    address constant WETH = 0xC02aaA39b223FE8D0A0e5C4F27eAD9083C756Cc2;
    address constant UNISWAP_ROUTER = 0x7a250d5630B4cF539739dF2C5dAcb4c659F2488D;

    string MAINNET_RPC_URL = "https://eth-mainnet.g.alchemy.com/v2/2ZoPeapnFwrV6h_g0pVQ6";

    function setUp() public {
        vm.createSelectFork(MAINNET_RPC_URL);
    }

    function test_ReadUSDCTotalSupply() public {
        uint256 total = IERC20(USDC).totalSupply();
        console.log("USDC Total Supply in Mainnet:", total);
        assertGt(total, 0);
    }

    function test_SwapOnUniswap() public {
        address user = address(100);
        vm.deal(user, 10 ether); 

        address[] memory path = new address[](2);
        path[0] = WETH; 
        path[1] = USDC; 

        vm.prank(user);
        IUniswapV2Router(UNISWAP_ROUTER).swapExactETHForTokens{value: 1 ether}(
            0, 
            path,
            user,
            block.timestamp + 15 minutes
        );

        uint256 userUsdcBalance = IERC20(USDC).balanceOf(user);
        console.log("User USDC balance after swap:", userUsdcBalance);
        
        assertGt(userUsdcBalance, 0); 
    }
}