// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract ERC20 {
    string public name;
    string public symbol;
    uint8 public decimals = 18;
    uint public totalSupply;
    mapping(address => uint) public balanceOf;
    mapping(address => mapping(address => uint)) public allowance;

    event Transfer(address indexed from, address indexed to, uint value);
    event Approval(address indexed owner, address indexed spender, uint value);

    function _mint(address to, uint amount) internal {
        balanceOf[to] += amount;
        totalSupply += amount;
        emit Transfer(address(0), to, amount);
    }

    function _burn(address from, uint amount) internal {
        balanceOf[from] -= amount;
        totalSupply -= amount;
        emit Transfer(from, address(0), amount);
    }

    function transfer(address to, uint amount) external returns (bool) {
        require(balanceOf[msg.sender] >= amount, "Insufficient balance");
        balanceOf[msg.sender] -= amount;
        balanceOf[to] += amount;
        emit Transfer(msg.sender, to, amount);
        return true;
    }

    function approve(address spender, uint amount) external returns (bool) {
        allowance[msg.sender][spender] = amount;
        emit Approval(msg.sender, spender, amount);
        return true;
    }

    function transferFrom(address from, address to, uint amount) external returns (bool) {
        require(allowance[from][msg.sender] >= amount, "Insufficient allowance");
        require(balanceOf[from] >= amount, "Insufficient balance");
        allowance[from][msg.sender] -= amount;
        balanceOf[from] -= amount;
        balanceOf[to] += amount;
        emit Transfer(from, to, amount);
        return true;
    }
}

contract TokenA is ERC20 {
    constructor() { name = "Token A"; symbol = "TKNA"; }
    function mint(address to, uint amount) external { _mint(to, amount); }
}

contract TokenB is ERC20 {
    constructor() { name = "Token B"; symbol = "TKNB"; }
    function mint(address to, uint amount) external { _mint(to, amount); }
}

contract LPToken is ERC20 {
    address public amm;
    
    constructor() {
        amm = msg.sender;
        name = "AMM LP Token";
        symbol = "ALP";
    }

    modifier onlyAMM() {
        require(msg.sender == amm, "Only AMM");
        _;
    }

    function mint(address to, uint amount) external onlyAMM { _mint(to, amount); }
    function burn(address from, uint amount) external onlyAMM { _burn(from, amount); }
}