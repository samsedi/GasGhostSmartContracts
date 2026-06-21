// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";
import "@openzeppelin/contracts/utils/cryptography/EIP712.sol";

/**
 * @title Forwarder
 * @notice Verifies EIP-712 signed meta-transactions and forwards
 *         them to the target contract. The relayer calls this and
 *         pays the gas — the original user only signs off-chain.
 */
contract Forwarder is EIP712 {
    using ECDSA for bytes32;

    // ── Typed data struct ────────────────────────────────────────────
    struct ForwardRequest {
        address from;    // original user (signer)
        address to;      // target contract
        uint256 value;   // ETH to forward (usually 0)
        uint256 nonce;   // replay protection
        uint256 deadline; // expiration timestamp
        bytes   data;    // encoded function call
    }

    bytes32 private constant _TYPEHASH = keccak256(
        "ForwardRequest(address from,address to,uint256 value,uint256 nonce,uint256 deadline,bytes data)"
    );

    // ── Nonce tracking (prevents replay attacks) ─────────────────────
    mapping(address => uint256) private _nonces;

    // ── Events ───────────────────────────────────────────────────────
    event MetaTransactionExecuted(
        address indexed from,
        address indexed to,
        bool success
    );

    constructor() EIP712("Relayer", "1") {}

    // ── Public getters ───────────────────────────────────────────────

    /// @notice Returns the current nonce for a user address
    function getNonce(address from) public view returns (uint256) {
        return _nonces[from];
    }

    /// @notice Verifies a signature without executing
    function verify(
        ForwardRequest calldata req,
        bytes calldata signature
    ) public view returns (bool) {
        if (block.timestamp > req.deadline) {
            return false;
        }

        address signer = _hashTypedDataV4(
            keccak256(abi.encode(
                _TYPEHASH,
                req.from,
                req.to,
                req.value,
                req.nonce,
                req.deadline,
                keccak256(req.data)
            ))
        ).recover(signature);

        return _nonces[req.from] == req.nonce && signer == req.from;
    }

    // ── Core execute function ─────────────────────────────────────────

    /**
     * @notice Called by the relayer backend.
     *         Verifies the user's EIP-712 signature then calls
     *         the target contract on their behalf.
     */
    function execute(
        ForwardRequest calldata req,
        bytes calldata signature
    ) public payable returns (bool, bytes memory) {
        require(verify(req, signature), "Forwarder: invalid signature or expired");

        // Increment nonce before call (prevents reentrancy replay)
        _nonces[req.from]++;

        // Forward the call — append the original user address so
        // target contracts using ERC2771Context can read _msgSender()
        (bool success, bytes memory result) = req.to.call{value: req.value}(
            abi.encodePacked(req.data, req.from)
        );

        emit MetaTransactionExecuted(req.from, req.to, success);

        return (success, result);
    }
}
