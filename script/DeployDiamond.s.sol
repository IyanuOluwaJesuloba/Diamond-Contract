// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {Script} from "forge-std/Script.sol";
import {console} from "forge-std/console.sol";
import {Diamond} from "../src/Diamond.sol";
import {ERC20Facet} from "../src/ERC20Facet.sol";
import {DiamondLoupeFacet} from "../src/DiamondLoupeFacet.sol";
import {DiamondCutFacet, IDiamondCut} from "../src/DiamondCutFacet.sol";
import {OwnershipFacet} from "../src/OwnershipFacet.sol";

/**
 * @title DeployDiamond
 * @dev Deployment script for the ERC20 Diamond contract
 */
contract DeployDiamond is Script {
    function run() external {
        // Get deployment parameters
        string memory name = "MyDiamondToken";
        string memory symbol = "MDT";
        uint8 decimals = 18;
        uint256 initialSupply = 1000000 * 10**decimals; // 1 million tokens

        // Start broadcasting transactions
        vm.startBroadcast();

        // Deploy the Diamond contract with msg.sender as owner
        Diamond diamond = new Diamond(msg.sender);

        // Deploy the facets
        ERC20Facet erc20Facet = new ERC20Facet();
        DiamondLoupeFacet loupeFacet = new DiamondLoupeFacet();
        DiamondCutFacet cutFacet = new DiamondCutFacet();
        OwnershipFacet ownershipFacet = new OwnershipFacet();

        // First, we need to manually add the DiamondCut facet to enable diamond cuts
        // This is done by directly setting the storage since we need diamondCut to add other facets
        bytes4[] memory cutSelectors = new bytes4[](1);
        cutSelectors[0] = DiamondCutFacet.diamondCut.selector;
        
        // Manually set the diamondCut selector in diamond storage
        // This is a bootstrap step - in production, this would be done in the constructor
        vm.store(
            address(diamond),
            keccak256(abi.encode(DiamondCutFacet.diamondCut.selector, 0)),
            bytes32(uint256(uint160(address(cutFacet))))
        );

        // Now we can use diamondCut to add other facets
        IDiamondCut.FacetCut[] memory cuts = new IDiamondCut.FacetCut[](3);

        // Set up the ERC20 facet function selectors
        bytes4[] memory erc20Selectors = new bytes4[](12);
        erc20Selectors[0] = ERC20Facet.name.selector;
        erc20Selectors[1] = ERC20Facet.symbol.selector;
        erc20Selectors[2] = ERC20Facet.decimals.selector;
        erc20Selectors[3] = ERC20Facet.totalSupply.selector;
        erc20Selectors[4] = ERC20Facet.balanceOf.selector;
        erc20Selectors[5] = ERC20Facet.transfer.selector;
        erc20Selectors[6] = ERC20Facet.allowance.selector;
        erc20Selectors[7] = ERC20Facet.approve.selector;
        erc20Selectors[8] = ERC20Facet.transferFrom.selector;
        erc20Selectors[9] = ERC20Facet.increaseAllowance.selector;
        erc20Selectors[10] = ERC20Facet.decreaseAllowance.selector;
        erc20Selectors[11] = ERC20Facet.initialize.selector;

        // Set up the DiamondLoupe facet function selectors
        bytes4[] memory loupeSelectors = new bytes4[](5);
        loupeSelectors[0] = DiamondLoupeFacet.facets.selector;
        loupeSelectors[1] = DiamondLoupeFacet.facetFunctionSelectors.selector;
        loupeSelectors[2] = DiamondLoupeFacet.facetAddresses.selector;
        loupeSelectors[3] = DiamondLoupeFacet.facetAddress.selector;
        loupeSelectors[4] = DiamondLoupeFacet.supportsInterface.selector;

        // Set up the Ownership facet function selectors
        bytes4[] memory ownershipSelectors = new bytes4[](2);
        ownershipSelectors[0] = OwnershipFacet.transferOwnership.selector;
        ownershipSelectors[1] = OwnershipFacet.owner.selector;

        // Prepare facet cuts
        cuts[0] = IDiamondCut.FacetCut({
            facetAddress: address(erc20Facet),
            action: IDiamondCut.FacetCutAction.Add,
            functionSelectors: erc20Selectors
        });

        cuts[1] = IDiamondCut.FacetCut({
            facetAddress: address(loupeFacet),
            action: IDiamondCut.FacetCutAction.Add,
            functionSelectors: loupeSelectors
        });

        cuts[2] = IDiamondCut.FacetCut({
            facetAddress: address(ownershipFacet),
            action: IDiamondCut.FacetCutAction.Add,
            functionSelectors: ownershipSelectors
        });

        // Initialize the ERC20 token directly on the facet first (to avoid delegatecall issues with strings)
        erc20Facet.initialize(name, symbol, decimals, initialSupply);

        // Execute the diamond cut to add all facets
        IDiamondCut(address(diamond)).diamondCut(cuts, address(0), "");

        // Stop broadcasting
        vm.stopBroadcast();

        // Log deployment information
        console.log("Diamond deployed at:", address(diamond));
        console.log("ERC20Facet deployed at:", address(erc20Facet));
        console.log("DiamondLoupeFacet deployed at:", address(loupeFacet));
        console.log("DiamondCutFacet deployed at:", address(cutFacet));
        console.log("OwnershipFacet deployed at:", address(ownershipFacet));
        console.log("Token initialized with name:", name, "symbol:", symbol);
    }
}
