// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import "@openzeppelin/contracts/metatx/ERC2771Context.sol";

/**
 * @title GaslessGreeter
 * @notice A simple target contract that demonstrates gasless transactions.
 *         Users can store a greeting on-chain without paying any gas.
 *         The relayer pays gas, but _msgSender() still returns the real user.
 *
 * @dev Extends ERC2771Context so _msgSender() correctly identifies
 *      the original user even when called via the Forwarder.
 */
contract GaslessGreeter is ERC2771Context {

    // ── State ────────────────────────────────────────────────────────
    mapping(address => string) private _greetings;
    address[] private _users;

    // ── Events ───────────────────────────────────────────────────────
    event GreetingSet(address indexed user, string greeting);

    // ── Constructor ──────────────────────────────────────────────────
    /// @param trustedForwarder Address of the deployed Forwarder contract
    constructor(address trustedForwarder)
        ERC2771Context(trustedForwarder)
    {}

    // ── Functions ────────────────────────────────────────────────────

    /**
     * @notice Store a greeting on-chain — gaslessly via the relayer.
     *         _msgSender() returns the real user, NOT the relayer address.
     */
    function setGreeting(string calldata greeting) external {
        address user = _msgSender(); // ← real user, not the relayer

        if (bytes(_greetings[user]).length == 0) {
            _users.push(user);
        }

        _greetings[user] = greeting;
        emit GreetingSet(user, greeting);
    }

    /// @notice Read a user's stored greeting
    function getGreeting(address user) external view returns (string memory) {
        return _greetings[user];
    }

    /// @notice Read your own greeting
    function myGreeting() external view returns (string memory) {
        return _greetings[_msgSender()];
    }

    /// @notice Total number of unique users who have set a greeting
    function totalUsers() external view returns (uint256) {
        return _users.length;
    }
}
