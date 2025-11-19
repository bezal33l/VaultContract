// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Test} from "forge-std/Test.sol";
import {Vault} from "../src/Vault.sol";

contract MockToken{
  string public name;
  string public symbol;
  uint256 public decimals;

  mapping(address => uint256) public balanceOf;
  mapping(address => mapping(address => uint256)) public allowance;

  function mint (address to, uint256 amount)public {
    balanceOf[to] += amount;
  }

  function approve (address spender, uint256 amount) external returns (bool){
    allowance[msg.sender][spender] = amount;
  }

  function transfer (address to, uint256 amount) external returns (bool){
    require(balanceOf[msg.sender] >= amount, "insufficient token balance");
    balanceOf[msg.sender] -= amount;
    balanceOf[to] += amount;
    return true;
  }

  function transferFrom (address owner, address spender, uint256 amount) external returns (bool){
    require(balanceOf[owner] >= amount, "insufficient token balance");
    require(allowance[owner][msg.sender] >= amount, "insufficient allowance");
    balanceOf[owner] -= amount;
    allowance[owner][msg.sender] -= amount;
    balanceOf[spender] += amount;

    return true;
  }
}



contract VaultTest is Test{

  Vault public vault;
  MockToken public token;


  address public user1 = address(0x123);
  address public user2 = address(0x456);
  address public user3 = address(0x789);

  function setUp () public {

    vault = new Vault();
    token = new MockToken();

    // Give users some ETH for testing
    vm.deal(user1, 100 ether);
    vm.deal(user2, 50 ether);
    vm.deal(user3, 25 ether);
    
    // Mint tokens to users
    token.mint(user1, 1000 ether);
    token.mint(user2, 500 ether);
  }


  //Eth Deposit Tests
  function testDepositEther () public{

    uint256 depositAmount = 10 ether;

    vm.startPrank(user1);

    uint256 balanceBefore = user1.balance;
    uint256 vaultBalanceBefore = address(vault).balance;
    uint256 initialUserBalanceInVault = vault.etherBalance(user1);


    vault.depositEther{value: depositAmount}();

    vm.stopPrank();

    assertEq(user1.balance, balanceBefore - depositAmount);
    assertEq(address(vault).balance, vaultBalanceBefore + depositAmount );
    assertEq(vault.etherBalance(user1), initialUserBalanceInVault + depositAmount);

  }

  function testZeroEthDeposit () public{
    vm.startPrank(user1);

    vm.expectRevert("cant deposit Zero ether");
    vault.depositEther{value: 0}();

    vm.stopPrank();
  }

  //Eth Withdrawal Tests
  function testWithdrawEther () public {
    uint256 depositAmount = 10 ether;
    uint256 withdrawalAmount = 7 ether;

    vm.startPrank(user2);

    vault.depositEther{value: depositAmount}();

    uint256 balanceBefore = user2.balance;
    uint256 vaultBalanceBefore = address(vault).balance;

    vault.withdrawEther(withdrawalAmount);

    vm.stopPrank();

    assertEq(user2.balance, balanceBefore + withdrawalAmount);
    assertEq(vaultBalanceBefore, address(vault).balance + withdrawalAmount);
  }

  function testZeroEthWithdrawal () public {

    vm.startPrank(user1);

    vm.expectRevert("cant withdraw Zero eth");
    vault.withdrawEther(0);

    vm.stopPrank();
  }

  //ERC20 Deposit Tests

  function testDepositToken () public{
    uint256 depositAmount = 100 ether;

    vm.startPrank(user1);

    token.approve(address(vault), depositAmount);

    uint256 balanceBefore = token.balanceOf(user1);
    uint256 vaultBalanceBefore = token.balanceOf(address(vault));

    vault.depositToken(address(token), depositAmount);

    vm.stopPrank();

    assertEq(token.balanceOf(user1), balanceBefore - depositAmount, "User tokens should decrease");
    assertEq(token.balanceOf(address(vault)), vaultBalanceBefore + depositAmount, "Vault tokens should increase");
    assertEq(vault.tokenBalances(address(token), user1), depositAmount, "Tracked balance should match");

  }

  //ERC20 Withdrawal Tests
  function testWithdrawTokenSuccess() public {
    uint256 depositAmount = 100 ether;
    uint256 withdrawAmount = 60 ether;
      
    
    vm.startPrank(user1);
    token.approve(address(vault), depositAmount);
    vault.depositToken(address(token), depositAmount);
        
    uint256 user1TokensBefore = token.balanceOf(user1);
    uint256 vaultTokensBefore = token.balanceOf(address(vault));
        

        
    vault.withdrawToken(address(token), withdrawAmount);
        
    vm.stopPrank();
        
    assertEq(token.balanceOf(user1), user1TokensBefore + withdrawAmount, "User should receive tokens");
    assertEq(token.balanceOf(address(vault)), vaultTokensBefore - withdrawAmount, "Vault tokens should decrease");
    assertEq(vault.tokenBalances(address(token), user1), depositAmount - withdrawAmount, "Tracked balance should decrease");
  }


}