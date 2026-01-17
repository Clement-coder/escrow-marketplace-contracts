// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

contract SecureMarketplace {
    enum OrderStatus { Listed, Purchased, Delivered, Completed, Disputed, Cancelled }
    
    struct Product {
        uint256 id;
        string name;
        string description;
        uint256 price;
        address seller;
        bool isActive;
    }
    
    struct Order {
        uint256 productId;
        address buyer;
        address seller;
        uint256 amount;
        OrderStatus status;
        uint256 createdAt;
    }
    
    mapping(uint256 => Product) public products;
    mapping(uint256 => Order) public orders;
    mapping(uint256 => uint256) public escrowBalance;
    
    uint256 public productCount;
    uint256 public orderCount;
    address public owner;
    uint256 public feePercent = 2; // 2% platform fee
    
    event ProductListed(uint256 indexed productId, address indexed seller, string name, uint256 price);
    event ProductPurchased(uint256 indexed orderId, uint256 indexed productId, address indexed buyer);
    event OrderDelivered(uint256 indexed orderId);
    event OrderCompleted(uint256 indexed orderId);
    event FundsReleased(uint256 indexed orderId, address indexed seller, uint256 amount);
    
    modifier onlyOwner() {
        require(msg.sender == owner, "Only owner");
        _;
    }
    
    modifier onlySeller(uint256 _productId) {
        require(products[_productId].seller == msg.sender, "Only seller");
        _;
    }
    
    modifier onlyBuyer(uint256 _orderId) {
        require(orders[_orderId].buyer == msg.sender, "Only buyer");
        _;
    }
    
    constructor() {
        owner = msg.sender;
    }
    
    function listProduct(string memory _name, string memory _description, uint256 _price) external {
        require(_price > 0, "Price must be greater than 0");
        
        products[productCount] = Product(
            productCount,
            _name,
            _description,
            _price,
            msg.sender,
            true
        );
        
        emit ProductListed(productCount, msg.sender, _name, _price);
        productCount++;
    }
    
    function purchaseProduct(uint256 _productId) external payable {
        Product memory product = products[_productId];
        require(product.isActive, "Product not active");
        require(msg.value == product.price, "Incorrect payment amount");
        require(msg.sender != product.seller, "Cannot buy own product");
        
        orders[orderCount] = Order(
            _productId,
            msg.sender,
            product.seller,
            msg.value,
            OrderStatus.Purchased,
            block.timestamp
        );
        
        escrowBalance[orderCount] = msg.value;
        
        emit ProductPurchased(orderCount, _productId, msg.sender);
        orderCount++;
    }
    
    function markDelivered(uint256 _orderId) external {
        Order memory order = orders[_orderId];
        require(products[order.productId].seller == msg.sender, "Only seller");
        require(order.status == OrderStatus.Purchased, "Invalid order status");
        
        orders[_orderId].status = OrderStatus.Delivered;
        emit OrderDelivered(_orderId);
    }
    
    function confirmReceived(uint256 _orderId) external onlyBuyer(_orderId) {
        require(orders[_orderId].status == OrderStatus.Delivered, "Order not delivered");
        
        orders[_orderId].status = OrderStatus.Completed;
        
        uint256 amount = escrowBalance[_orderId];
        uint256 fee = (amount * feePercent) / 100;
        uint256 sellerAmount = amount - fee;
        
        escrowBalance[_orderId] = 0;
        
        payable(orders[_orderId].seller).transfer(sellerAmount);
        payable(owner).transfer(fee);
        
        emit OrderCompleted(_orderId);
        emit FundsReleased(_orderId, orders[_orderId].seller, sellerAmount);
    }
    
    function disputeOrder(uint256 _orderId) external onlyBuyer(_orderId) {
        require(orders[_orderId].status == OrderStatus.Delivered, "Can only dispute delivered orders");
        
        orders[_orderId].status = OrderStatus.Disputed;
    }
    
    function resolveDispute(uint256 _orderId, bool _favorBuyer) external onlyOwner {
        require(orders[_orderId].status == OrderStatus.Disputed, "Order not disputed");
        
        uint256 amount = escrowBalance[_orderId];
        escrowBalance[_orderId] = 0;
        
        if (_favorBuyer) {
            payable(orders[_orderId].buyer).transfer(amount);
        } else {
            uint256 fee = (amount * feePercent) / 100;
            uint256 sellerAmount = amount - fee;
            payable(orders[_orderId].seller).transfer(sellerAmount);
            payable(owner).transfer(fee);
        }
        
        orders[_orderId].status = OrderStatus.Completed;
    }
    
    function getProduct(uint256 _productId) external view returns (Product memory) {
        return products[_productId];
    }
    
    function getOrder(uint256 _orderId) external view returns (Order memory) {
        return orders[_orderId];
    }
}
