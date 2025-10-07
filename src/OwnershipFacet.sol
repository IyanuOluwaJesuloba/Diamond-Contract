// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

/**
 * @title OwnershipFacet
 * @dev Handles ownership functionality for the diamond
 */
contract OwnershipFacet {
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    /**
     * @dev Transfer ownership of the diamond to a new owner
     * @param newOwner Address of the new owner
     */
    function transferOwnership(address newOwner) external {
        _enforceIsContractOwner();
        require(newOwner != address(0), "Ownership: new owner is the zero address");
        
        address previousOwner = _getOwner();
        _setOwner(newOwner);
        emit OwnershipTransferred(previousOwner, newOwner);
    }

    /**
     * @dev Get the current owner of the diamond
     * @return The address of the current owner
     */
    function owner() external view returns (address) {
        return _getOwner();
    }

    /**
     * @dev Internal function to get the owner from diamond storage
     * @return owner_ The address of the current owner
     */
    function _getOwner() internal view returns (address owner_) {
        // Access the diamond's contractOwner at slot 1
        assembly {
            owner_ := sload(0x01)
        }
    }

    /**
     * @dev Internal function to set the owner in diamond storage
     * @param newOwner The address of the new owner
     */
    function _setOwner(address newOwner) internal {
        // Set the diamond's contractOwner at slot 1
        assembly {
            sstore(0x01, newOwner)
        }
    }

    /**
     * @dev Enforce that the caller is the contract owner
     */
    function _enforceIsContractOwner() internal view {
        address owner_ = _getOwner();
        require(msg.sender == owner_, "Ownership: caller is not the owner");
    }
}

// Interface for IOwnership
interface IOwnership {
    function transferOwnership(address newOwner) external;
    function owner() external view returns (address);
}
