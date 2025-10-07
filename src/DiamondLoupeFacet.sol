// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

/**
 * @title DiamondLoupeFacet
 * @dev Provides introspection capabilities for the diamond
 */
contract DiamondLoupeFacet {
    struct Facet {
        address facetAddress;
        bytes4[] functionSelectors;
    }

    /**
     * @dev Get all facet addresses and their function selectors
     * @return facets_ Array of facets
     */
    function facets() external view returns (Facet[] memory facets_) {
        // Get the diamond contract address from the current context
        address diamond = address(this);

        // Get all function selectors from the diamond
        bytes4[] memory functionSelectors = getAllFunctionSelectors();

        // Count unique facet addresses
        uint256 uniqueFacets = 0;
        address[] memory facetAddressesList = new address[](functionSelectors.length);

        for (uint256 i = 0; i < functionSelectors.length; i++) {
            address facet = getFacetAddress(functionSelectors[i]);
            bool found = false;

            for (uint256 j = 0; j < uniqueFacets; j++) {
                if (facetAddressesList[j] == facet) {
                    found = true;
                    break;
                }
            }

            if (!found) {
                facetAddressesList[uniqueFacets] = facet;
                uniqueFacets++;
            }
        }

        // Create facets array
        facets_ = new Facet[](uniqueFacets);

        for (uint256 i = 0; i < uniqueFacets; i++) {
            bytes4[] memory selectors = getFacetFunctionSelectors(facetAddressesList[i]);
            facets_[i] = Facet(facetAddressesList[i], selectors);
        }
    }

    /**
     * @dev Get facet function selectors for a given facet address
     * @param facetAddr Address of the facet
     * @return sel Array of function selectors
     */
    function facetFunctionSelectors(address facetAddr) external view returns (bytes4[] memory sel) {
        return getFacetFunctionSelectors(facetAddr);
    }

    /**
     * @dev Get all function selectors supported by the diamond
     * @return facetAddresses_ Array of all function selectors
     */
    function facetAddresses() external view returns (address[] memory facetAddresses_) {
        bytes4[] memory functionSelectors = getAllFunctionSelectors();

        // Count unique facet addresses
        uint256 uniqueFacets = 0;
        address[] memory facetsList = new address[](functionSelectors.length);

        for (uint256 i = 0; i < functionSelectors.length; i++) {
            address facet = getFacetAddress(functionSelectors[i]);
            bool found = false;

            for (uint256 j = 0; j < uniqueFacets; j++) {
                if (facetsList[j] == facet) {
                    found = true;
                    break;
                }
            }

            if (!found) {
                facetsList[uniqueFacets] = facet;
                uniqueFacets++;
            }
        }

        // Create return array with correct size
        facetAddresses_ = new address[](uniqueFacets);
        for (uint256 i = 0; i < uniqueFacets; i++) {
            facetAddresses_[i] = facetsList[i];
        }
    }

    /**
     * @dev Get the facet that supports the given selector
     * @param selector Function selector to query
     * @return addr Address of the facet
     */
    function facetAddress(bytes4 selector) external view returns (address addr) {
        return getFacetAddress(selector);
    }

    /**
     * @dev Check if the diamond supports a specific interface
     * @param interfaceId Interface ID to check
     * @return Whether the interface is supported
     */
    function supportsInterface(bytes4 interfaceId) external pure returns (bool) {
        // ERC165 interface ID
        if (interfaceId == 0x01ffc9a7) {
            return true;
        }

        // ERC20 interface ID
        if (interfaceId == 0x36372b07) {
            return true;
        }

        return false;
    }

    // Internal functions that access diamond storage
    function getAllFunctionSelectors() internal view returns (bytes4[] memory) {
        // Note: This is a simplified implementation
        // In a full implementation, you would need to track all registered selectors
        // For now, return the known facet selectors
        bytes4[] memory selectors = new bytes4[](8);
        
        // DiamondCut facet selectors
        selectors[0] = bytes4(keccak256("diamondCut((address,uint8,bytes4[])[],address,bytes)"));
        
        // DiamondLoupe facet selectors
        selectors[1] = bytes4(keccak256("facets()"));
        selectors[2] = bytes4(keccak256("facetFunctionSelectors(address)"));
        selectors[3] = bytes4(keccak256("facetAddresses()"));
        selectors[4] = bytes4(keccak256("facetAddress(bytes4)"));
        selectors[5] = bytes4(keccak256("supportsInterface(bytes4)"));
        
        // Ownership facet selectors
        selectors[6] = bytes4(keccak256("transferOwnership(address)"));
        selectors[7] = bytes4(keccak256("owner()"));
        
        return selectors;
    }

    function getFacetAddress(bytes4 functionSelector) internal view returns (address facetAddress) {
        // Access the diamond's storage directly using inline assembly
        // The diamond stores facets mapping at slot 0
        assembly {
            // Calculate storage slot for facets[functionSelector]
            mstore(0x00, functionSelector)
            mstore(0x20, 0x00) // facets mapping is at slot 0
            let slot := keccak256(0x00, 0x40)
            facetAddress := sload(slot)
        }
    }

    function getFacetFunctionSelectors(address facetAddr) internal view returns (bytes4[] memory selectors) {
        // Get all function selectors and filter by facet address
        bytes4[] memory allSelectors = getAllFunctionSelectors();
        uint256 count = 0;
        
        // Count selectors for this facet
        for (uint256 i = 0; i < allSelectors.length; i++) {
            if (getFacetAddress(allSelectors[i]) == facetAddr) {
                count++;
            }
        }
        
        // Create array with correct size
        selectors = new bytes4[](count);
        uint256 index = 0;
        
        // Fill array with selectors for this facet
        for (uint256 i = 0; i < allSelectors.length; i++) {
            if (getFacetAddress(allSelectors[i]) == facetAddr) {
                selectors[index] = allSelectors[i];
                index++;
            }
        }
    }
}
