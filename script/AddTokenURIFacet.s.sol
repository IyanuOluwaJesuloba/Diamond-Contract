// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {Script} from "forge-std/Script.sol";
import {TokenURIFacet} from "../src/TokenURIFacet.sol";

contract AddTokenURIFacet is Script {
    function run() external {
        address owner = 0x1aE1E9dE0b091450391C751813d670162ACc04B0; // Replace with your owner address
        address diamond = 0x13DF7ee33BE6fc067884BD8fc31E5decA37f77A9; // Replace with your diamond address

        // Example SVG - replace with your actual token logo SVG
        string memory svgImage = string(abi.encodePacked(
            '<svg width="500" height="500" viewBox="0 0 500 500" fill="none" xmlns="http://www.w3.org/2000/svg">',
            '<rect width="500" height="500" fill="#4F46E5"/>',
            '<circle cx="250" cy="250" r="150" fill="#F59E0B"/>',
            '<text x="50%" y="50%" font-family="Arial" font-size="60" text-anchor="middle" dominant-baseline="middle" fill="white">TOKEN</text>',
            '</svg>'
        ));

        vm.startBroadcast(owner);

        // Deploy the TokenURIFacet
        TokenURIFacet tokenURIFacet = new TokenURIFacet();

        // Get the function selectors from the TokenURIFacet
        bytes4[] memory functionSelectors = new bytes4[](2);
        functionSelectors[0] = TokenURIFacet.initializeTokenURI.selector;
        functionSelectors[1] = TokenURIFacet.tokenURI.selector;

        // Add the TokenURIFacet directly to the diamond using the addFacet function
        (bool success,) = diamond.call(abi.encodeWithSignature(
            "addFacet(address,bytes4[])",
            address(tokenURIFacet),
            functionSelectors
        ));
        require(success, "Failed to add TokenURIFacet");

        // Initialize the token URI data
        (bool initSuccess,) = diamond.call(abi.encodeWithSignature(
            "initializeTokenURI(string,string,string)",
            "MyToken",
            "MTK",
            svgImage
        ));
        require(initSuccess, "Failed to initialize TokenURI");

        vm.stopBroadcast();
    }
}
