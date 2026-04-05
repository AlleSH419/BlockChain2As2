// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./Tokens.sol";

contract AMM {
    ERC20 public immutable token0;
    ERC20 public immutable token1;
    LPToken public immutable lpToken;

    uint public reserve0;
    uint public reserve1;

    event LiquidityAdded(address indexed provider, uint amount0, uint amount1, uint shares);
    event LiquidityRemoved(address indexed provider, uint amount0, uint amount1, uint shares);
    event Swap(address indexed user, address tokenIn, uint amountIn, uint amountOut);

    constructor(address _token0, address _token1) {
        token0 = ERC20(_token0);
        token1 = ERC20(_token1);
        lpToken = new LPToken();
    }

    function _sqrt(uint y) internal pure returns (uint z) {
        if (y > 3) {
            z = y;
            uint x = y / 2 + 1;
            while (x < z) { z = x; x = (y / x + x) / 2; }
        } else if (y != 0) { z = 1; }
    }

    function addLiquidity(uint amount0, uint amount1) external returns (uint shares) {
        require(amount0 > 0 && amount1 > 0, "Zero amounts");

        if (reserve0 > 0 || reserve1 > 0) {
            require(reserve0 * amount1 == reserve1 * amount0, "Non-proportional amounts");
        }

        token0.transferFrom(msg.sender, address(this), amount0);
        token1.transferFrom(msg.sender, address(this), amount1);

        uint totalSupply = lpToken.totalSupply();
        if (totalSupply == 0) {
            shares = _sqrt(amount0 * amount1);
        } else {
            uint share0 = (amount0 * totalSupply) / reserve0;
            uint share1 = (amount1 * totalSupply) / reserve1;
            shares = share0 < share1 ? share0 : share1;
        }

        require(shares > 0, "Shares = 0");
        lpToken.mint(msg.sender, shares);

        _updateReserves();
        emit LiquidityAdded(msg.sender, amount0, amount1, shares);
    }

    function removeLiquidity(uint shares) external returns (uint amount0, uint amount1) {
        require(shares > 0, "Zero shares");
        
        uint totalSupply = lpToken.totalSupply();
        amount0 = (shares * reserve0) / totalSupply;
        amount1 = (shares * reserve1) / totalSupply;

        lpToken.burn(msg.sender, shares);
        token0.transfer(msg.sender, amount0);
        token1.transfer(msg.sender, amount1);

        _updateReserves();
        emit LiquidityRemoved(msg.sender, amount0, amount1, shares);
    }

    function getAmountOut(uint amountIn, uint reserveIn, uint reserveOut) public pure returns (uint amountOut) {
        require(amountIn > 0, "Zero amountIn");
        require(reserveIn > 0 && reserveOut > 0, "Insufficient liquidity");

        // fee: dy = (y * dx * 997) / (x * 1000 + dx * 997)
        uint amountInWithFee = amountIn * 997;
        uint numerator = amountInWithFee * reserveOut;
        uint denominator = (reserveIn * 1000) + amountInWithFee;
        amountOut = numerator / denominator;
    }

    function swap(address tokenIn, uint amountIn, uint minAmountOut) external returns (uint amountOut) {
    require(tokenIn == address(token0) || tokenIn == address(token1), "Invalid token");
    require(amountIn > 0, "Zero amountIn");

    bool isToken0 = tokenIn == address(token0);
    (, ERC20 tOut, uint resIn, uint resOut) = isToken0 
        ? (token0, token1, reserve0, reserve1) 
        : (token1, token0, reserve1, reserve0);

    require(ERC20(tokenIn).transferFrom(msg.sender, address(this), amountIn), "Transfer failed");

    amountOut = getAmountOut(amountIn, resIn, resOut);
    require(amountOut >= minAmountOut, "Slippage protection: output too low");

    tOut.transfer(msg.sender, amountOut);

    _updateReserves();
    emit Swap(msg.sender, tokenIn, amountIn, amountOut);
}

    function _updateReserves() internal {
        reserve0 = token0.balanceOf(address(this));
        reserve1 = token1.balanceOf(address(this));
    }
}