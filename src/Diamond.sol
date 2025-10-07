// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;


contract Diamond {
   

    constructor(address _contractOwner) {
       
        assembly {
            sstore(0x01, _contractOwner)
        }
    }

   
    fallback() external payable {
        address facet;
        
        // Get facet address from storage
        assembly {
            // Calculate storage slot for facets[msg.sig]
            mstore(0x00, calldataload(0x00)) // msg.sig is first 4 bytes of calldata
            mstore(0x20, 0x00) // facets mapping is at slot 0
            let slot := keccak256(0x00, 0x40)
            facet := sload(slot)
        }
        
        require(facet != address(0), "Diamond: function not found");

        // Delegate call to facet
        assembly {
            calldatacopy(0, 0, calldatasize())
            let result := delegatecall(gas(), facet, 0, calldatasize(), 0, 0)
            returndatacopy(0, 0, returndatasize())

            switch result
            case 0 {
                revert(0, returndatasize())
            }
            default {
                return(0, returndatasize())
            }
        }
    }

   
    receive() external payable {}
}
