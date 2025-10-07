// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

library LibDiamond {
    bytes32 constant DIAMOND_STORAGE_POSITION = keccak256("diamond.standard.diamond.storage");

    struct DiamondStorage {
        // function selector => facet address and selector position in selectors array
        mapping(bytes4 => bytes32) facets;
        // array of function selectors
        bytes4[] selectors;
        // mapping of function selector to position in selectors array
        mapping(bytes4 => uint256) selectorSlots;
        // owner of the contract
        address contractOwner;
    }

    function diamondStorage() internal pure returns (DiamondStorage storage ds) {
        bytes32 position = DIAMOND_STORAGE_POSITION;
        assembly {
            ds.slot := position
        }
    }

    function enforceIsContractOwner() internal view {
        require(msg.sender == diamondStorage().contractOwner, "LibDiamond: Must be contract owner");
    }
}
