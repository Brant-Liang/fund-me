// 1 Deploy mocks when we are on a local anvil chain
// 2.keep track of contract addresses across different chains

// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script} from "forge-std/Script.sol";
import {AggregatorV3Interface} from "@chainlink/contracts/src/v0.8/shared/interfaces/AggregatorV3Interface.sol";
import {MockV3Aggregator} from "../test/mocks/MockV3Aggregator.sol";

contract HelperConfig is Script {
    struct NetworkConfig {
        address priceFeed;
    }

    NetworkConfig public s_activeNetworkConfig;

    uint8 public constant DECIMALS = 8;
    int256 public constant INITIAL_ANSWER = 2000e8;

    constructor() {
        if (block.chainid == 11155111) {
            // Sepolia
            s_activeNetworkConfig = getSepliaEthUsdPriceFeed();
        } else if (block.chainid == 1) {
            // Mainnet
            s_activeNetworkConfig = getMainnetEthConfig();
        } else {
            s_activeNetworkConfig = getOrCreateAnvilEthConfig();
        }
    }

    // if we are on a local anvil chain, deploy mocks
    // otherwise, grab the existing address from the live network
    function getSepliaEthUsdPriceFeed()
        public
        pure
        returns (NetworkConfig memory)
    {
        // price feed addresss
        // Sepolia ETH/USD = 0x694AA1769357215DE4FAC081bf1f309aDC325306
        // Anvil (local) ETH/USD = 0x694AA1769357215
        NetworkConfig memory sepoliaConfig = NetworkConfig({
            priceFeed: 0x694AA1769357215DE4FAC081bf1f309aDC325306
        });
        return sepoliaConfig;
    }

    // to do
    function getOrCreateAnvilEthConfig() public returns (NetworkConfig memory) {
        if (s_activeNetworkConfig.priceFeed != address(0)) {
            return s_activeNetworkConfig;
        }
        // 1. Deploy the mocks

        // 2. Return the mock address
        vm.startBroadcast();
        MockV3Aggregator mockPriceFeed = new MockV3Aggregator(
            DECIMALS,
            INITIAL_ANSWER
        );
        vm.stopBroadcast();
        NetworkConfig memory anvilConfig = NetworkConfig({
            priceFeed: address(mockPriceFeed)
        });
        return anvilConfig;
    }

    function getMainnetEthConfig() public pure returns (NetworkConfig memory) {
        return
            NetworkConfig({
                priceFeed: 0x5f4eC3Df9cbd43714FE2740f5E3616155c5b8419
            }); // Mainnet ETH/USD
    }
}
