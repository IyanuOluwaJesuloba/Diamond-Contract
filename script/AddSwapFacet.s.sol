// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {Script} from "forge-std/Script.sol";
import {console} from "forge-std/console.sol";
import {Diamond} from "../src/Diamond.sol";
import {SwapFacet} from "../src/SwapFacet.sol";

/**
 * @title AddSwapFacet
 * @dev Script to add SwapFacet to an existing deployed diamond
 */
contract AddSwapFacet is Script {
    function run() external {
        // Get the deployed diamond address
        address diamondAddress = vm.envAddress("DIAMOND_ADDRESS");
        require(diamondAddress != address(0), "DIAMOND_ADDRESS not set");

        // Initial exchange rate: 1000 tokens per Ether
        uint256 initialExchangeRate = 1000 * 10**18;

        // Start broadcasting transactions
        vm.startBroadcast(vm.envUint("PRIVATE_KEY"));

        // Deploy the SwapFacet
        SwapFacet swapFacet = new SwapFacet();
        console.log("SwapFacet deployed at:", address(swapFacet));

        // Set up the SwapFacet function selectors
        bytes4[] memory swapSelectors = new bytes4[](6);
        swapSelectors[0] = SwapFacet.initialize.selector;
        swapSelectors[1] = SwapFacet.buyTokens.selector;
        swapSelectors[2] = SwapFacet.setExchangeRate.selector;
        swapSelectors[3] = SwapFacet.withdrawEther.selector;
        swapSelectors[4] = SwapFacet.getEtherBalance.selector;
        swapSelectors[5] = SwapFacet.getTokensPerEther.selector;

        // Add SwapFacet to the diamond
        Diamond diamond = Diamond(payable(diamondAddress));
        diamond.addFacet(address(swapFacet), swapSelectors);
        console.log("SwapFacet added to diamond");

        // Initialize the SwapFacet through the diamond
        // IMPORTANT: Only pass the initialRate parameter, not the diamond address
        (bool success, bytes memory returnData) = diamondAddress.call(
            abi.encodeWithSignature("initialize(uint256)", initialExchangeRate)
        );
        
        if (!success) {
            // If initialization fails, check if it's already initialized
            string memory errorMsg = string(returnData);
            console.log("Initialization failed:", errorMsg);
            
            // Try to check if already initialized by calling getTokensPerEther
            (bool checkSuccess, bytes memory rateData) = diamondAddress.call(
                abi.encodeWithSignature("getTokensPerEther()")
            );
            
            if (checkSuccess && rateData.length > 0) {
                uint256 currentRate = abi.decode(rateData, (uint256));
                console.log("SwapFacet already initialized with rate:", currentRate);
            } else {
                revert("Failed to initialize SwapFacet and cannot verify state");
            }
        } else {
            console.log("SwapFacet initialized successfully");
        }

        // Stop broadcasting
        vm.stopBroadcast();

        // Log deployment information
        console.log("SwapFacet successfully added to diamond at:", diamondAddress);
        console.log("Exchange rate:", initialExchangeRate, "tokens per Ether");

        // Test that the facet was added correctly
        bytes4 buyTokensSelector = SwapFacet.buyTokens.selector;
        address facetAddress = diamond.facetAddress(buyTokensSelector);
        console.log("SwapFacet address for buyTokens function:", facetAddress);

        require(facetAddress == address(swapFacet), "SwapFacet not properly added to diamond");
        
        console.log("All checks passed!");
    }
}