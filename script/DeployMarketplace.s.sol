// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

import "forge-std/Script.sol";
import "../src/SecureMarketplace.sol";

contract DeployMarketplace is Script {
    function run() external {
        vm.startBroadcast();
        
        SecureMarketplace marketplace = new SecureMarketplace();
        
        vm.stopBroadcast();
        
        console.log("SecureMarketplace deployed at:", address(marketplace));
    }
}
