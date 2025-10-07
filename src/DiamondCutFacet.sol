// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

/**
 * @title DiamondCutFacet
 * @dev Provides functionality to add, replace, and remove facets
 */
contract DiamondCutFacet {
    event DiamondCut(address indexed facetAddress, bytes4[] functionSelectors, bytes32 action);

    enum FacetCutAction {
        Add,
        Replace,
        Remove
    }

    struct FacetCut {
        address facetAddress;
        FacetCutAction action;
        bytes4[] functionSelectors;
    }

    /**
     * @dev Cut facets from the diamond
     * @param facetCuts Array of facet cuts to perform
     * @param init Address of contract to call after cut (unused for now)
     * @param calldata_ Calldata to pass to init contract (unused for now)
     */
    function diamondCut(
        FacetCut[] calldata facetCuts,
        address init,
        bytes calldata calldata_
    ) external {
        // Check that the caller is the diamond owner
        _enforceIsContractOwner();

        for (uint256 i = 0; i < facetCuts.length; i++) {
            FacetCut memory cut = facetCuts[i];

            if (cut.action == FacetCutAction.Add) {
                _addFacet(cut.facetAddress, cut.functionSelectors);
            } else if (cut.action == FacetCutAction.Replace) {
                _replaceFacet(cut.facetAddress, cut.functionSelectors);
            } else if (cut.action == FacetCutAction.Remove) {
                _removeFacet(cut.functionSelectors);
            }

            emit DiamondCut(cut.facetAddress, cut.functionSelectors, keccak256(abi.encodePacked(cut.action)));
        }
    }

    /**
     * @dev Add a new facet to the diamond
     * @param facetAddress Address of the facet to add
     * @param functionSelectors Array of function selectors the facet implements
     */
    function _addFacet(address facetAddress, bytes4[] memory functionSelectors) internal {
        require(facetAddress != address(0), "DiamondCut: facet address cannot be zero");

        for (uint256 i = 0; i < functionSelectors.length; i++) {
            bytes4 selector = functionSelectors[i];
            _setFacetAddress(selector, facetAddress);
        }
    }

    /**
     * @dev Replace an existing facet in the diamond
     * @param facetAddress Address of the new facet
     * @param functionSelectors Array of function selectors to replace
     */
    function _replaceFacet(address facetAddress, bytes4[] memory functionSelectors) internal {
        require(facetAddress != address(0), "DiamondCut: facet address cannot be zero");

        for (uint256 i = 0; i < functionSelectors.length; i++) {
            bytes4 selector = functionSelectors[i];
            address oldFacet = _getFacetAddress(selector);
            require(oldFacet != address(0), "DiamondCut: cannot replace non-existent facet");

            _setFacetAddress(selector, facetAddress);
        }
    }

    /**
     * @dev Remove facets from the diamond
     * @param functionSelectors Array of function selectors to remove
     */
    function _removeFacet(bytes4[] memory functionSelectors) internal {
        for (uint256 i = 0; i < functionSelectors.length; i++) {
            bytes4 selector = functionSelectors[i];
            address facet = _getFacetAddress(selector);
            require(facet != address(0), "DiamondCut: cannot remove non-existent facet");

            _setFacetAddress(selector, address(0));
        }
    }

    /**
     * @dev Set the facet address for a function selector (internal function)
     * @param selector Function selector
     * @param facetAddress Facet address
     */
    function _setFacetAddress(bytes4 selector, address facetAddress) internal {
        // Access the diamond's storage directly using inline assembly
        // The diamond stores facets mapping at slot 0
        assembly {
            // Calculate storage slot for facets[selector]
            mstore(0x00, selector)
            mstore(0x20, 0x00) // facets mapping is at slot 0
            let slot := keccak256(0x00, 0x40)
            sstore(slot, facetAddress)
        }
    }

    /**
     * @dev Get the facet address for a function selector (internal function)
     * @param selector Function selector
     * @return facetAddress Facet address
     */
    function _getFacetAddress(bytes4 selector) internal view returns (address facetAddress) {
        // Access the diamond's storage directly using inline assembly
        // The diamond stores facets mapping at slot 0
        assembly {
            // Calculate storage slot for facets[selector]
            mstore(0x00, selector)
            mstore(0x20, 0x00) // facets mapping is at slot 0
            let slot := keccak256(0x00, 0x40)
            facetAddress := sload(slot)
        }
    }

    /**
     * @dev Enforce that the caller is the contract owner
     */
    function _enforceIsContractOwner() internal view {
        address owner;
        // Access the diamond's contractOwner at slot 1
        assembly {
            owner := sload(0x01)
        }
        require(msg.sender == owner, "DiamondCut: caller is not the owner");
    }
}

// Interface for IDiamondCut
interface IDiamondCut {
    enum FacetCutAction {Add, Replace, Remove}

    struct FacetCut {
        address facetAddress;
        FacetCutAction action;
        bytes4[] functionSelectors;
    }

    function diamondCut(
        FacetCut[] calldata _diamondCut,
        address _init,
        bytes calldata _calldata
    ) external;
}
