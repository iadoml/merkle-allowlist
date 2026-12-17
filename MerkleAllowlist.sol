// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title MerkleAllowlist
/// @notice Verifies Merkle proofs against an owner-managed root and records claims per leaf.
/// @dev Leaves are application-defined. A leaf can be claimed once, even if the root is updated.
contract MerkleAllowlist {
    /// @notice Claim metadata for an allowlisted leaf.
    struct ClaimRecord {
        address claimant;
        uint64 claimedAt;
    }

    /// @notice Address allowed to rotate roots and pause claims.
    address public immutable owner;

    /// @notice Current Merkle root for the allowlist.
    bytes32 public allowlistRoot;

    /// @notice Whether new claims are currently accepted.
    bool public claimsPaused;

    /// @notice Total number of successful claims.
    uint256 public totalClaims;

    /// @notice Maximum number of leaves accepted by batchClaim.
    uint256 public constant MAX_BATCH_CLAIMS = 50;

    mapping(bytes32 => ClaimRecord) private _records;

    event RootUpdated(bytes32 indexed previousRoot, bytes32 indexed newRoot);
    event Claimed(bytes32 indexed leaf, address indexed claimant, uint256 indexed claimNumber);
    event ClaimsPaused(address indexed account);
    event ClaimsResumed(address indexed account);

    error NotOwner(address caller);
    error ZeroRoot();
    error EmptyBatch();
    error BatchTooLarge(uint256 length, uint256 maximum);
    error LengthMismatch(uint256 leavesLength, uint256 proofsLength);
    error ClaimsArePaused();
    error LeafAlreadyClaimed(bytes32 leaf);
    error InvalidMerkleProof(bytes32 leaf, bytes32 root);

    modifier onlyOwner() {
        if (msg.sender != owner) revert NotOwner(msg.sender);
        _;
    }

    constructor(bytes32 root_) {
        if (root_ == bytes32(0)) revert ZeroRoot();
        owner = msg.sender;
        allowlistRoot = root_;
        emit RootUpdated(bytes32(0), root_);
    }

    /// @notice Claim an allowlisted leaf with a Merkle proof.
    /// @param proof Sibling hashes from the leaf to the current root.
    /// @param leaf Application-defined leaf hash.
    /// @return Always true when the claim succeeds.
    function claim(bytes32[] calldata proof, bytes32 leaf) external returns (bool) {
        _claim(proof, leaf);
        return true;
    }

    /// @notice Claim several leaves in one transaction.
    /// @param leaves Leaf hashes to claim.
    /// @param proofs Merkle proofs aligned by index with leaves.
    /// @return claimedCount Number of successful claims.
    function batchClaim(bytes32[] calldata leaves, bytes32[][] calldata proofs)
        external
        returns (uint256 claimedCount)
    {
        if (leaves.length == 0) revert EmptyBatch();
        if (leaves.length > MAX_BATCH_CLAIMS) revert BatchTooLarge(leaves.length, MAX_BATCH_CLAIMS);
        if (leaves.length != proofs.length) revert LengthMismatch(leaves.length, proofs.length);
        for (uint256 i = 0; i < leaves.length; i++) {
            _claim(proofs[i], leaves[i]);
            claimedCount++;
        }
    }

    /// @notice Return whether a leaf has already been claimed.
    function isClaimed(bytes32 leaf) external view returns (bool) {
        return _records[leaf].claimedAt != 0;
    }

    /// @notice Return the claimant and timestamp for a leaf, if claimed.
    function claimRecord(bytes32 leaf) external view returns (ClaimRecord memory) {
        return _records[leaf];
    }

    /// @notice Return claim state in one call for dashboards.
    /// @return claimed Whether the leaf has been claimed.
    /// @return claimant Address that claimed the leaf.
    /// @return timestamp Claim time, or zero when unclaimed.
    function claimStatus(bytes32 leaf)
        external
        view
        returns (bool claimed, address claimant, uint64 timestamp)
    {
        ClaimRecord storage record = _records[leaf];
        claimed = record.claimedAt != 0;
        claimant = record.claimant;
        timestamp = record.claimedAt;
    }

    /// @notice Return the claimant for a leaf, or the zero address.
    function claimantOf(bytes32 leaf) external view returns (address) {
        return _records[leaf].claimant;
    }

    /// @notice Return the claim timestamp for a leaf, or zero.
    function claimedAt(bytes32 leaf) external view returns (uint64) {
        return _records[leaf].claimedAt;
    }

    /// @notice Verify a proof against the current root without recording a claim.
    function verify(bytes32[] calldata proof, bytes32 leaf) external view returns (bool) {
        return _verify(proof, leaf, allowlistRoot);
    }

    /// @notice Verify many leaves against the current root.
    /// @dev Reverts if the arrays differ in length.
    function verifyBatch(bytes32[] calldata leaves, bytes32[][] calldata proofs)
        external
        view
        returns (bool[] memory valid)
    {
        if (leaves.length != proofs.length) revert LengthMismatch(leaves.length, proofs.length);
        valid = new bool[](leaves.length);
        for (uint256 i = 0; i < leaves.length; i++) {
            valid[i] = _verify(proofs[i], leaves[i], allowlistRoot);
        }
    }

    /// @notice Replace the allowlist root. Existing claims remain recorded.
    /// @param newRoot Non-zero Merkle root for the new allowlist export.
    function setAllowlistRoot(bytes32 newRoot) external onlyOwner {
        if (newRoot == bytes32(0)) revert ZeroRoot();
        bytes32 previousRoot = allowlistRoot;
        allowlistRoot = newRoot;
        emit RootUpdated(previousRoot, newRoot);
    }

    /// @notice Pause new claims.
    function pauseClaims() external onlyOwner {
        claimsPaused = true;
        emit ClaimsPaused(msg.sender);
    }

    /// @notice Resume new claims.
    function resumeClaims() external onlyOwner {
        claimsPaused = false;
        emit ClaimsResumed(msg.sender);
    }

    function _claim(bytes32[] calldata proof, bytes32 leaf) internal {
        if (claimsPaused) revert ClaimsArePaused();
        if (_records[leaf].claimedAt != 0) revert LeafAlreadyClaimed(leaf);
        if (!_verify(proof, leaf, allowlistRoot)) revert InvalidMerkleProof(leaf, allowlistRoot);
        totalClaims++;
        _records[leaf] = ClaimRecord({ claimant: msg.sender, claimedAt: uint64(block.timestamp) });
        emit Claimed(leaf, msg.sender, totalClaims);
    }

    function _verify(bytes32[] calldata proof, bytes32 leaf, bytes32 root) internal pure returns (bool) {
        bytes32 computed = leaf;
        for (uint256 i = 0; i < proof.length; i++) {
            bytes32 sibling = proof[i];
            if (computed <= sibling) {
                computed = keccak256(abi.encodePacked(computed, sibling));
            } else {
                computed = keccak256(abi.encodePacked(sibling, computed));
            }
        }
        return computed == root;
    }
}
