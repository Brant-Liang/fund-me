// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test, console} from "forge-std/Test.sol";
import {FundMe, FundMe__NotOwner} from "../../src/FundMe.sol";
import {DeployFundMe} from "../../script/DeployFundMe.s.sol";

contract FundMeTest is Test {
    FundMe fundMe;
    address USER = makeAddr("user");
    uint256 constant STARTING_BALANCE = 10 ether;
    uint256 constant SEND_VALUE = 0.1 ether;

    function setUp() external {
        DeployFundMe deployer = new DeployFundMe();
        fundMe = deployer.run();
        vm.deal(USER, STARTING_BALANCE);
    }

    function testMinimumDollarIsFive() external view {
        assertEq(fundMe.MINIMUM_USD(), 5e18);
    }

    function testOwnerIsMsgSender() external view {
        console.log("address(this)", address(this));
        console.log("msg.sender", msg.sender);
        console.log("fundMe.i_owner()", fundMe.getOwner());
        // assertEq(address(this), msg.sender);
        assertEq(fundMe.getOwner(), msg.sender);
    }

    function testPriceFeedVersionIsAccurate() public view {
        uint256 version = fundMe.getVersion();
        assertEq(version, 4);
    }

    function testFundFailsWithoutEnoughEth() external {
        vm.expectRevert("You need to spend more ETH!"); // the next line should revert
        fundMe.fund{value: 1e15}(); // 0.001 ETH, definitely less than $5
    }

    function testFundUpdatesFundedDataStructure() external {
        vm.prank(USER);
        fundMe.fund{value: SEND_VALUE}();

        uint256 amountFunded = fundMe.getAddressToAmountFunded(USER);
        assertEq(amountFunded, SEND_VALUE);
    }

    function testAddsFunderToArrayOfFunders() external {
        vm.prank(USER);
        fundMe.fund{value: SEND_VALUE}();

        address funder = fundMe.getFunder(0);
        assertEq(funder, USER);
    }

    modifier funded() {
        vm.prank(USER);
        fundMe.fund{value: SEND_VALUE}();
        _;
    }

    function testOnlyOwnerCanWithdraw() public funded {
        vm.expectRevert();
        vm.prank(USER);
        fundMe.withdraw();
    }

    function testWithDrawASingleFunder() public funded {
        // Arrange
        uint256 startingOwnerBalance = fundMe.getOwner().balance;
        uint256 startingFundMeBalance = address(fundMe).balance;

        // Act
        uint256 gasleftBefore = gasleft();
        console.log("gasleftBefore", gasleftBefore);
        vm.prank(fundMe.getOwner());
        fundMe.withdraw();
        uint256 gasleftAfter = gasleft();
        console.log("gasleftAfter", gasleftAfter);
        uint256 gasUsed = gasleftBefore - gasleftAfter;
        console.log("gasUsed", gasUsed);
        // Assert
        uint256 endingOwnerBalance = fundMe.getOwner().balance;
        uint256 endingFundMeBalance = address(fundMe).balance;
        assertEq(endingFundMeBalance, 0);
        assertEq(
            startingFundMeBalance + startingOwnerBalance,
            endingOwnerBalance
        );
    }

    function testMutipleFundersWithdraw() public funded {
        // Arrange
        uint256 startingOwnerBalance = fundMe.getOwner().balance;

        // Act
        uint160 numberOfFunders = 10;
        uint160 startingFunderIndex = 1;

        for (uint160 i = startingFunderIndex; i < numberOfFunders; i++) {
            // vm.prank(address(i)); // This will not work, because address(i) is not a valid private key
            // Instead, we use makeAddr to create a new address
            address funder = address(uint160(i));
            // vm.deal(funder, SEND_VALUE);
            // vm.prank(funder);
            hoax(funder, SEND_VALUE);
            fundMe.fund{value: SEND_VALUE}();
        }
        uint256 startingFundMeBalance = address(fundMe).balance;

        vm.prank(fundMe.getOwner());
        fundMe.withdraw();
        // Assert
        uint256 endingOwnerBalance = fundMe.getOwner().balance;
        uint256 endingFundMeBalance = address(fundMe).balance;
        assertEq(endingFundMeBalance, 0);
        assertEq(
            startingFundMeBalance + startingOwnerBalance,
            endingOwnerBalance
        );
    }

    function testMutipleFundersCheaperWithdraw() public funded {
        // Arrange
        uint256 startingOwnerBalance = fundMe.getOwner().balance;

        // Act
        uint160 numberOfFunders = 10;
        uint160 startingFunderIndex = 1;

        for (uint160 i = startingFunderIndex; i < numberOfFunders; i++) {
            // vm.prank(address(i)); // This will not work, because address(i) is not a valid private key
            // Instead, we use makeAddr to create a new address
            address funder = address(uint160(i));
            // vm.deal(funder, SEND_VALUE);
            // vm.prank(funder);
            hoax(funder, SEND_VALUE);
            fundMe.fund{value: SEND_VALUE}();
        }
        uint256 startingFundMeBalance = address(fundMe).balance;

        vm.prank(fundMe.getOwner());
        fundMe.cheaperWithdraw();
        // Assert
        uint256 endingOwnerBalance = fundMe.getOwner().balance;
        uint256 endingFundMeBalance = address(fundMe).balance;
        assertEq(endingFundMeBalance, 0);
        assertEq(
            startingFundMeBalance + startingOwnerBalance,
            endingOwnerBalance
        );
    }
    // function testMultipleFundersCanFund() external {
    //     // Create multiple test addresses
    //     address user1 = makeAddr("user1");
    //     address user2 = makeAddr("user2");
    //     uint256 fundAmount = 1e18;

    //     // Give them some ETH
    //     vm.deal(user1, fundAmount * 2);
    //     vm.deal(user2, fundAmount * 2);

    //     // User1 funds
    //     vm.prank(user1);
    //     fundMe.fund{value: fundAmount}();

    //     // User2 funds
    //     vm.prank(user2);
    //     fundMe.fund{value: fundAmount}();

    //     // Check both users are recorded
    //     assertEq(fundMe.getAddressToAmountFunded(user1), fundAmount);
    //     assertEq(fundMe.getAddressToAmountFunded(user2), fundAmount);
    //     assertEq(fundMe.getFunder(0), user1);
    //     assertEq(fundMe.getFunder(1), user2);
    // }

    // function testSameFunderCanFundMultipleTimes() external {
    //     uint256 firstAmount = 1e18;
    //     uint256 secondAmount = 2e18;

    //     // First funding
    //     fundMe.fund{value: firstAmount}();

    //     // Second funding
    //     fundMe.fund{value: secondAmount}();

    //     // Check total amount is cumulative
    //     uint256 totalFunded = fundMe.getAddressToAmountFunded(address(this));
    //     assertEq(totalFunded, firstAmount + secondAmount);

    //     // Check funder appears twice in array
    //     assertEq(fundMe.getFunder(0), address(this));
    //     assertEq(fundMe.getFunder(1), address(this));
    // }

    // function testOnlyOwnerCanWithdraw() external {
    //     // Fund the contract first
    //     fundMe.fund{value: 1e18}();

    //     // Try to withdraw as non-owner
    //     address notOwner = makeAddr("notOwner");
    //     vm.prank(notOwner);
    //     vm.expectRevert(FundMe__NotOwner.selector);
    //     fundMe.withdraw();
    // }

    // function testWithdrawResetsDataStructures() external {
    //     // Setup multiple funders
    //     address user1 = makeAddr("user1");
    //     address user2 = makeAddr("user2");
    //     uint256 fundAmount = 1e18;

    //     vm.deal(user1, fundAmount);
    //     vm.deal(user2, fundAmount);

    //     vm.prank(user1);
    //     fundMe.fund{value: fundAmount}();

    //     vm.prank(user2);
    //     fundMe.fund{value: fundAmount}();

    //     // Record initial balances
    //     uint256 ownerInitialBalance = fundMe.getOwner().balance;
    //     uint256 contractBalance = address(fundMe).balance;

    //     // Withdraw as owner
    //     vm.prank(fundMe.getOwner());
    //     fundMe.withdraw();

    //     // Check contract balance is 0
    //     assertEq(address(fundMe).balance, 0);

    //     // Check owner received the funds
    //     assertEq(
    //         fundMe.getOwner().balance,
    //         ownerInitialBalance + contractBalance
    //     );

    //     // Check data structures are reset
    //     assertEq(fundMe.getAddressToAmountFunded(user1), 0);
    //     assertEq(fundMe.getAddressToAmountFunded(user2), 0);

    //     // Check funders array is empty (this will revert if array is not empty)
    //     vm.expectRevert();
    //     fundMe.getFunder(0);
    // }

    // function testCheaperWithdrawResetsDataStructures() external {
    //     // Setup multiple funders
    //     address user1 = makeAddr("user1");
    //     address user2 = makeAddr("user2");
    //     uint256 fundAmount = 1e18;

    //     vm.deal(user1, fundAmount);
    //     vm.deal(user2, fundAmount);

    //     vm.prank(user1);
    //     fundMe.fund{value: fundAmount}();

    //     vm.prank(user2);
    //     fundMe.fund{value: fundAmount}();

    //     // Record initial balances
    //     uint256 ownerInitialBalance = fundMe.getOwner().balance;
    //     uint256 contractBalance = address(fundMe).balance;

    //     // Withdraw using cheaper method as owner
    //     vm.prank(fundMe.getOwner());
    //     fundMe.cheaperWithdraw();

    //     // Check contract balance is 0
    //     assertEq(address(fundMe).balance, 0);

    //     // Check owner received the funds
    //     assertEq(
    //         fundMe.getOwner().balance,
    //         ownerInitialBalance + contractBalance
    //     );

    //     // Check data structures are reset
    //     assertEq(fundMe.getAddressToAmountFunded(user1), 0);
    //     assertEq(fundMe.getAddressToAmountFunded(user2), 0);

    //     // Check funders array is empty
    //     vm.expectRevert();
    //     fundMe.getFunder(0);
    // }

    // function testOnlyOwnerCanCheaperWithdraw() external {
    //     // Fund the contract first
    //     fundMe.fund{value: 1e18}();

    //     // Try to withdraw as non-owner
    //     address notOwner = makeAddr("notOwner");
    //     vm.prank(notOwner);
    //     vm.expectRevert(FundMe__NotOwner.selector);
    //     fundMe.cheaperWithdraw();
    // }

    // function testGetOwnerReturnsCorrectOwner() external view {
    //     assertEq(fundMe.getOwner(), msg.sender);
    // }

    // function testGetPriceFeedReturnsCorrectAddress() external view {
    //     address priceFeedAddress = address(fundMe.getPriceFeed());
    //     assertTrue(priceFeedAddress != address(0));
    // }

    // function testContractBalanceAfterFunding() external {
    //     uint256 fundAmount = 2e18;
    //     uint256 initialBalance = address(fundMe).balance;

    //     fundMe.fund{value: fundAmount}();

    //     assertEq(address(fundMe).balance, initialBalance + fundAmount);
    // }

    // function testConstructorSetsOwnerCorrectly() external view {
    //     // The owner should be msg.sender (which is the test contract)
    //     assertEq(fundMe.i_owner(), msg.sender);
    // }

    // // Additional edge case tests
    // function testConstructorRevertsWithZeroAddress() external {
    //     vm.expectRevert("Invalid price feed address");
    //     new FundMe(address(0));
    // }

    // function testCannotGetFunderFromEmptyArray() external {
    //     // Should revert when trying to access non-existent index
    //     vm.expectRevert();
    //     fundMe.getFunder(0);
    // }

    // function testGetFunderWithValidIndex() external {
    //     // Fund first
    //     fundMe.fund{value: 1e18}();

    //     // Should return the funder address
    //     assertEq(fundMe.getFunder(0), address(this));
    // }

    // function testWithdrawWithNoBalance() external {
    //     // Should work even with 0 balance
    //     vm.prank(fundMe.getOwner());
    //     fundMe.withdraw();

    //     assertEq(address(fundMe).balance, 0);
    // }

    // function testMultipleWithdrawsAfterFunding() external {
    //     // Fund and withdraw multiple times
    //     fundMe.fund{value: 1e18}();

    //     vm.prank(fundMe.getOwner());
    //     fundMe.withdraw();
    //     assertEq(address(fundMe).balance, 0);

    //     // Fund again
    //     fundMe.fund{value: 2e18}();

    //     vm.prank(fundMe.getOwner());
    //     fundMe.cheaperWithdraw();
    //     assertEq(address(fundMe).balance, 0);
    // }

    // function testFundingUpdatesBalance() external {
    //     uint256 initialBalance = address(fundMe).balance;
    //     uint256 fundAmount1 = 1e18;
    //     uint256 fundAmount2 = 2e18;

    //     fundMe.fund{value: fundAmount1}();
    //     assertEq(address(fundMe).balance, initialBalance + fundAmount1);

    //     fundMe.fund{value: fundAmount2}();
    //     assertEq(
    //         address(fundMe).balance,
    //         initialBalance + fundAmount1 + fundAmount2
    //     );
    // }

    // function testReentrancyProtectionOnWithdraw() external {
    //     // This test would be more complex in practice, but demonstrates the concept
    //     // The nonReentrant modifier prevents any reentrancy attacks
    //     fundMe.fund{value: 1e18}();

    //     vm.prank(fundMe.getOwner());
    //     fundMe.withdraw(); // Should work normally

    //     // Contract balance should be 0 after successful withdrawal
    //     assertEq(address(fundMe).balance, 0);
    // }
}
