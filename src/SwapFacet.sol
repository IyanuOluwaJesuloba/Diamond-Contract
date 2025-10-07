// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

/**
 * @title SwapFacet
 * @dev Facet for swapping Ether to ERC20 tokens
 */
contract SwapFacet {
    // Storage position for SwapFacet data
    bytes32 constant SWAP_STORAGE_POSITION = keccak256("diamond.swap.storage");

    struct SwapStorage {
        uint256 tokensPerEther;
        bool initialized;
    }

    // Events
    event TokensPurchased(address indexed buyer, uint256 etherAmount, uint256 tokenAmount);
    event ExchangeRateUpdated(uint256 oldRate, uint256 newRate);
    event EtherWithdrawn(address indexed owner, uint256 amount);

    /**
     * @dev Get swap storage
     */
    function getSwapStorage() internal pure returns (SwapStorage storage s) {
        bytes32 position = SWAP_STORAGE_POSITION;
        assembly {
            s.slot := position
        }
    }

    /**
     * @dev Initialize the swap facet
     * @param initialRate_ Initial exchange rate (tokens per Ether)
     */
    function initialize(uint256 initialRate_) external {
        SwapStorage storage s = getSwapStorage();
        require(!s.initialized, "SwapFacet: already initialized");
        require(initialRate_ > 0, "SwapFacet: exchange rate must be greater than 0");
        
        s.tokensPerEther = initialRate_;
        s.initialized = true;
    }

    /**
     * @dev Set the exchange rate (tokens per Ether)
     * @param newRate_ New exchange rate
     */
    function setExchangeRate(uint256 newRate_) external {
        // You should add owner check here using your Diamond's ownership storage
        require(newRate_ > 0, "SwapFacet: exchange rate must be greater than 0");

        SwapStorage storage s = getSwapStorage();
        uint256 oldRate = s.tokensPerEther;
        s.tokensPerEther = newRate_;
        
        emit ExchangeRateUpdated(oldRate, newRate_);
    }

    /**
     * @dev Buy tokens with Ether
     */
    function buyTokens() external payable {
        require(msg.value > 0, "SwapFacet: must send Ether");
        
        SwapStorage storage s = getSwapStorage();
        require(s.tokensPerEther > 0, "SwapFacet: exchange rate not set");

        uint256 tokenAmount = (msg.value * s.tokensPerEther) / 1 ether;

        // Call mint function on the diamond (will use delegatecall internally)
        (bool success,) = address(this).call(
            abi.encodeWithSignature("mint(address,uint256)", msg.sender, tokenAmount)
        );
        require(success, "SwapFacet: token mint failed");

        emit TokensPurchased(msg.sender, msg.value, tokenAmount);
    }

    /**
     * @dev Withdraw accumulated Ether (only owner can call)
     * @param recipient_ Address to receive the Ether
     * @param amount_ Amount of Ether to withdraw
     */
    function withdrawEther(address payable recipient_, uint256 amount_) external {
        // You should add owner check here using your Diamond's ownership storage
        
        uint256 contractBalance = address(this).balance;
        require(amount_ <= contractBalance, "SwapFacet: insufficient balance");

        (bool success,) = recipient_.call{value: amount_}("");
        require(success, "SwapFacet: withdrawal failed");

        emit EtherWithdrawn(msg.sender, amount_);
    }

    /**
     * @dev Get the current Ether balance in the Diamond contract
     * @return Current Ether balance
     */
    function getEtherBalance() external view returns (uint256) {
        return address(this).balance;
    }

    /**
     * @dev Get the current exchange rate
     * @return Current tokens per Ether rate
     */
    function getTokensPerEther() external view returns (uint256) {
        SwapStorage storage s = getSwapStorage();
        return s.tokensPerEther;
    }
}