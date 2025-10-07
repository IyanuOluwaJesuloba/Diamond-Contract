// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {Script} from "forge-std/Script.sol";
import {console} from "forge-std/console.sol";
import {Diamond} from "../src/Diamond.sol";
import {MultiSigFacet} from "../src/MultiSigFacet.sol";

/**
 * @title AddMultiSigFacet
 * @dev Script to add MultiSigFacet to an existing deployed diamond
 */
contract AddMultiSigFacet is Script {
    function run() external {
        // Get the deployed diamond address
        address diamondAddress = vm.envAddress("DIAMOND_ADDRESS");
        require(diamondAddress != address(0), "DIAMOND_ADDRESS not set");

        // Set up initial multisig configuration
        // In a real scenario, these would be provided as environment variables
        address[] memory initialOwners = new address[](3);
        initialOwners[0] = 0x742d35cC6635c053B5C9c7f5c5F3E5a5F5c8b8f8; // Example owner 1
        initialOwners[1] = 0x8bA1F109551bd4328030123c7c7f9E6e6f9E6E6E; // Example owner 2
        initialOwners[2] = 0x1234567890123456789012345678901234567890; // Example owner 3

        uint256 requiredSignatures = 2; // Require 2 out of 3 signatures

        // Start broadcasting transactions
        vm.startBroadcast(vm.envUint("PRIVATE_KEY"));

        // Deploy the MultiSigFacet
        MultiSigFacet multiSigFacet = new MultiSigFacet();
        console.log("MultiSigFacet deployed at:", address(multiSigFacet));

        // Set up the MultiSigFacet function selectors
        bytes4[] memory multiSigSelectors = new bytes4[](20);
        multiSigSelectors[0] = MultiSigFacet.initialize.selector;
        multiSigSelectors[1] = MultiSigFacet.submitTransaction.selector;
        multiSigSelectors[2] = MultiSigFacet.confirmTransaction.selector;
        multiSigSelectors[3] = MultiSigFacet.revokeConfirmation.selector;
        multiSigSelectors[4] = MultiSigFacet.executeTransaction.selector;
        multiSigSelectors[5] = MultiSigFacet.addOwner.selector;
        multiSigSelectors[6] = MultiSigFacet.removeOwner.selector;
        multiSigSelectors[7] = MultiSigFacet.changeRequirement.selector;
        multiSigSelectors[8] = MultiSigFacet.getTransaction.selector;
        multiSigSelectors[9] = MultiSigFacet.getTransactionConfirmation.selector;
        multiSigSelectors[10] = MultiSigFacet.getTransactionConfirmations.selector;
        multiSigSelectors[11] = MultiSigFacet.getOwners.selector;
        multiSigSelectors[12] = MultiSigFacet.getRequiredSignatures.selector;
        multiSigSelectors[13] = MultiSigFacet.getTransactionCount.selector;
        multiSigSelectors[14] = MultiSigFacet.isOwnerAddress.selector;
        multiSigSelectors[15] = MultiSigFacet.getExecutableTransactions.selector;
        multiSigSelectors[16] = MultiSigFacet.getPendingTransactions.selector;

        // Add MultiSigFacet to the diamond
        Diamond diamond = Diamond(payable(diamondAddress));
        diamond.addFacet(address(multiSigFacet), multiSigSelectors);
        console.log("MultiSigFacet added to diamond");

        // Initialize the MultiSigFacet through the diamond
        (bool success, bytes memory returnData) = diamondAddress.call(
            abi.encodeWithSignature(
                "initialize(address[],uint256)",
                initialOwners,
                requiredSignatures
            )
        );

        if (!success) {
            // If initialization fails, check if it's already initialized
            string memory errorMsg = string(returnData);
            console.log("Initialization failed:", errorMsg);

            // Try to check if already initialized by calling getOwners
            (bool checkSuccess, bytes memory ownersData) = diamondAddress.call(
                abi.encodeWithSignature("getOwners()")
            );

            if (checkSuccess && ownersData.length > 0) {
                address[] memory currentOwners = abi.decode(ownersData, (address[]));
                console.log("MultiSigFacet already initialized with", currentOwners.length, "owners");
            } else {
                revert("Failed to initialize MultiSigFacet and cannot verify state");
            }
        } else {
            console.log("MultiSigFacet initialized successfully");
        }

        // Stop broadcasting
        vm.stopBroadcast();

        // Log deployment information
        console.log("MultiSigFacet successfully added to diamond at:", diamondAddress);
        console.log("Initial owners count:", initialOwners.length);
        console.log("Required signatures:", requiredSignatures);

        // Test that the facet was added correctly
        bytes4 submitTransactionSelector = MultiSigFacet.submitTransaction.selector;
        address facetAddress = diamond.facetAddress(submitTransactionSelector);
        console.log("MultiSigFacet address for submitTransaction function:", facetAddress);

        require(facetAddress == address(multiSigFacet), "MultiSigFacet not properly added to diamond");

        // Test basic functionality
        (bool testSuccess, bytes memory testData) = diamondAddress.call(
            abi.encodeWithSignature("getRequiredSignatures()")
        );

        if (testSuccess && testData.length > 0) {
            uint256 currentRequirement = abi.decode(testData, (uint256));
            console.log("Current required signatures:", currentRequirement);
        }

        console.log("All checks passed!");
    }
}
