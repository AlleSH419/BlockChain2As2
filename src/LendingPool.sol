// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./Tokens.sol";

contract LendingPool {
    TokenA public token;

    struct User {
        uint collateral;
        uint debt;
        uint lastUpdate;
    }

    mapping(address => User) public users;

    uint public constant LTV = 75; 
    uint public interestRate = 5; 

    constructor(address _token) {
        token = TokenA(_token);
    }

    function _accrueInterest(address userAddr) internal {
        User storage u = users[userAddr];
        if (u.lastUpdate == 0) {
            u.lastUpdate = block.timestamp;
            return;
        }

        uint timePassed = block.timestamp - u.lastUpdate;
        if (timePassed == 0 || u.debt == 0) {
            u.lastUpdate = block.timestamp;
            return;
        }

        uint interest = (u.debt * interestRate * timePassed) / (365 days * 100);
        
        if (interest > 0) {
            u.debt += interest;
        }
        u.lastUpdate = block.timestamp;
    }

    function deposit(uint amount) external {
        require(amount > 0, "zero");
        _accrueInterest(msg.sender); 

        token.transferFrom(msg.sender, address(this), amount);
        users[msg.sender].collateral += amount;
    }

    function borrow(uint amount) external {
        require(amount > 0, "zero");
        _accrueInterest(msg.sender);

        User storage u = users[msg.sender];
        uint maxBorrow = (u.collateral * LTV) / 100;
        require(u.debt + amount <= maxBorrow, "LTV exceeded");

        u.debt += amount;
        token.transfer(msg.sender, amount);
    }

    function repay(uint amount) external {
        require(amount > 0, "zero");
        _accrueInterest(msg.sender);

        User storage u = users[msg.sender];
        token.transferFrom(msg.sender, address(this), amount);

        if (amount >= u.debt) {
            u.debt = 0;
        } else {
            u.debt -= amount;
        }
    }

    function withdraw(uint amount) external {
        require(amount > 0, "zero");
        _accrueInterest(msg.sender);

        User storage u = users[msg.sender];
        require(u.collateral >= amount, "not enough");

        uint newCollateral = u.collateral - amount;
        uint maxBorrow = (newCollateral * LTV) / 100;
        require(u.debt <= maxBorrow, "health < 1");

        u.collateral = newCollateral;
        token.transfer(msg.sender, amount);
    }

    function liquidate(address userAddr) external {
        _accrueInterest(userAddr);
        User storage u = users[userAddr];

        uint maxBorrow = (u.collateral * LTV) / 100;
        require(u.debt > maxBorrow, "healthy");

        uint debtToPay = u.debt;
        uint collateralToSeize = u.collateral;

        token.transferFrom(msg.sender, address(this), debtToPay);
        
        u.collateral = 0;
        u.debt = 0;

        token.transfer(msg.sender, collateralToSeize);
    }

    function getHealthFactor(address userAddr) public view returns (uint) {
        User memory u = users[userAddr];
        if (u.debt == 0) return type(uint).max;

        uint maxBorrow = (u.collateral * LTV) / 100;
        return (maxBorrow * 1e18) / u.debt;
    }
}