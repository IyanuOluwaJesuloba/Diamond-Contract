// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

contract TokenURIFacet {
    // Storage position for token metadata
    bytes32 private constant TOKEN_URI_STORAGE_POSITION = 
        keccak256("diamond.token.uri.storage");

    struct TokenURIStorage {
        string tokenName;
        string tokenSymbol;
        string svgImage;
    }

    function getTokenURIStorage() internal pure returns (TokenURIStorage storage ts) {
        bytes32 position = TOKEN_URI_STORAGE_POSITION;
        assembly {
            ts.slot := position
        }
    }

    function initializeTokenURI(
        string memory _name,
        string memory _symbol,
        string memory _svgImage
    ) external {
        _enforceIsContractOwner();
        TokenURIStorage storage ts = getTokenURIStorage();
        ts.tokenName = _name;
        ts.tokenSymbol = _symbol;
        ts.svgImage = _svgImage;
    }

    function tokenURI() external view returns (string memory) {
        TokenURIStorage storage ts = getTokenURIStorage();
        
        // Encode the SVG to base64
        string memory svgBase64 = _base64(bytes(ts.svgImage));
        
        // Create the JSON metadata
        string memory json = string(abi.encodePacked(
            '{"name":"', ts.tokenName, '",',
            '"description":"', ts.tokenName, ' Token",',
            '"image": "data:image/svg+xml;base64,', svgBase64, '",',
            '"attributes": [',
            '{"trait_type":"Name","value":"', ts.tokenName, '"}',
            ',{"trait_type":"Symbol","value":"', ts.tokenSymbol, '"}',
            ']}'
        ));
        
        // Encode the JSON to base64
        string memory output = string(
            abi.encodePacked("data:application/json;base64,", _base64(bytes(json)))
        );
        
        return output;
    }
    
    // Helper function to encode bytes to base64
    function _base64(bytes memory data) internal pure returns (string memory) {
        if (data.length == 0) return "";
        
        // Load the table into memory
        string memory table = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';
        
        // Calculate the length of the output
        uint256 encodedLen = 4 * ((data.length + 2) / 3);
        
        // Add some extra buffer at the end
        string memory result = new string(encodedLen + 32);
        
        assembly {
            // Set the actual output length
            mstore(result, encodedLen)
            
            // Prepare the lookup table
            let tablePtr := add(table, 1)
            
            // Input data pointer
            let dataPtr := data
            let endPtr := add(dataPtr, mload(data))
            
            // Result pointer, jump over length
            let resultPtr := add(result, 32)
            
            // Run over the input, 3 bytes at a time
            for {} lt(dataPtr, endPtr) {}
            {
                dataPtr := add(dataPtr, 3)
                let input := mload(dataPtr)
                
                // Write 4 characters
                mstore8(resultPtr, mload(add(tablePtr, and(shr(18, input), 0x3F))))
                resultPtr := add(resultPtr, 1)
                mstore8(resultPtr, mload(add(tablePtr, and(shr(12, input), 0x3F))))
                resultPtr := add(resultPtr, 1)
                mstore8(resultPtr, mload(add(tablePtr, and(shr(6, input), 0x3F))))
                resultPtr := add(resultPtr, 1)
                mstore8(resultPtr, mload(add(tablePtr, and(input, 0x3F))))
                resultPtr := add(resultPtr, 1)
            }
            
            // Padding with '='
            switch mod(mload(data), 3)
            case 1 {
                mstore(sub(resultPtr, 2), shl(240, 0x3d3d))
            }
            case 2 {
                mstore(sub(resultPtr, 1), shl(8, 0x3d))
            }
        }
        
        return result;
    }

    /**
     * @dev Enforce that the caller is the contract owner
     * This matches the Diamond contract's storage structure (owner at slot 1)
     */
    function _enforceIsContractOwner() internal view {
        address owner;
        // Access the diamond's contractOwner at slot 1
        assembly {
            owner := sload(0x01)
        }
        require(msg.sender == owner, "TokenURIFacet: Must be contract owner");
    }
}
