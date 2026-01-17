// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

import "forge-std/Test.sol";
import "../src/SecureMarketplace.sol";

contract MarketplaceTest is Test {
    SecureMarketplace marketplace;
    address seller = address(0x1);
    address buyer = address(0x2);
    
    function setUp() public {
        marketplace = new SecureMarketplace();
        vm.deal(buyer, 10 ether);
        vm.deal(seller, 1 ether);
    }
    
    function testListProduct() public {
        vm.prank(seller);
        marketplace.listProduct("iPhone", "Latest model", 1 ether);
        
        SecureMarketplace.Product memory product = marketplace.getProduct(0);
        assertEq(product.name, "iPhone");
        assertEq(product.price, 1 ether);
        assertEq(product.seller, seller);
    }
    
    function testPurchaseProduct() public {
        vm.prank(seller);
        marketplace.listProduct("iPhone", "Latest model", 1 ether);
        
        vm.prank(buyer);
        marketplace.purchaseProduct{value: 1 ether}(0);
        
        SecureMarketplace.Order memory order = marketplace.getOrder(0);
        assertEq(order.buyer, buyer);
        assertEq(order.amount, 1 ether);
        assertTrue(uint(order.status) == uint(SecureMarketplace.OrderStatus.Purchased));
    }
    
    function testCompleteOrder() public {
        vm.prank(seller);
        marketplace.listProduct("iPhone", "Latest model", 1 ether);
        
        vm.prank(buyer);
        marketplace.purchaseProduct{value: 1 ether}(0);
        
        vm.prank(seller);
        marketplace.markDelivered(0);
        
        vm.prank(buyer);
        marketplace.confirmReceived(0);
        
        SecureMarketplace.Order memory order = marketplace.getOrder(0);
        assertTrue(uint(order.status) == uint(SecureMarketplace.OrderStatus.Completed));
    }
}
