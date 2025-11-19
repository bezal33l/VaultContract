// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

interface IERC20 {
    function transfer(address to, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint256);
}


contract Vault{

    //mapping Ether balances
    mapping(address => uint256) public etherBalance;

    //mapping erc20 contract address to token balance for each address
    mapping (address => mapping(address => uint256)) public tokenBalances;

    //Track events
    event EtherDeposit(address sender, uint256 amount);
    event EtherWithdrawal(address sender, uint256 amount);
    event TokenDeposit(address sender, address token, uint256 amount);
    event TokenWithdrawal(address sender, address token, uint256 amount);


    //Ether deposit function
    function depositEther () external payable {
        require(msg.value > 0, "Cant deposit Zero ether");

        etherBalance[msg.sender] += msg.value;

        emit EtherDeposit(msg.sender, msg.value);
    }

    //Ether Withdrawal function
    function withdrawEther (uint256 amount) external{
        require(amount > 0, "Cant withdraw Zero ether");
        require(amount <= etherBalance[msg.sender], "Insufficient withdrawal amount");

        etherBalance[msg.sender] -= amount;

        //Transfer Eth to function caller
        (bool success, ) = payable(msg.sender).call{value: amount}("");
        require(success, "Ether transfer failed");

        emit EtherWithdrawal(msg.sender, amount);
    }

    //Token Deposit function
    function depositToken(address tokenAddress, uint256 amount) external {
        require(amount > 0, "Cant deposit zero tokens");

        IERC20 token = IERC20(tokenAddress);
        
        //check that the Vault has allowance
        uint256 tokenAllowance = token.allowance(msg.sender, address(this));
        require(tokenAllowance >= amount, "Not enough token allowance");

        //transfer token from sender to contract
        bool success = token.transferFrom(msg.sender, address(this), amount);
        require(success, "Token deposit failed");

        //Update token balance in the Vault
        tokenBalances[tokenAddress][msg.sender] += amount;

        emit TokenDeposit(msg.sender, tokenAddress, amount);
    }


    //Token Withdrawal function
    function withdrawToken (address tokenAddress, uint256 amount) external {
        require(amount <= tokenBalances[tokenAddress][msg.sender], "Insufficient Token Balance");
        require(amount > 0, "Cant withdraw zero tokens");

        IERC20 token = IERC20(tokenAddress);

        //update token balance for the address in vault
        tokenBalances[tokenAddress][msg.sender] -= amount;

        //transfer token to sender
        bool success = token.transfer(msg.sender, amount);
        require(success, "transfer failed");

        emit TokenWithdrawal(msg.sender, tokenAddress, amount);
    }

    function getVaultEtherBalance() external view returns (uint256 vaultBalance){
        return address(this).balance;
    }

    function getMyTokenBalance(address tokenAddress) external view returns (uint256 myTokenBalance){
        return tokenBalances[tokenAddress][msg.sender];
    }

    function getMyEtherTokenBalance() external view returns (uint256 myEtherBalance){
        return etherBalance[msg.sender];
    }

}