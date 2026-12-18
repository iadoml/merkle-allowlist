# merkle-allowlist

Merkle allowlist claims in one self-contained Solidity contract.

## Quick start

```
solc --bin --abi MerkleAllowlist.sol
```

Sample output:

```
Binary: 608060405234801561001057600080fd5b50...
ABI: [constructor(bytes32), claim(bytes32[],bytes32)]
```

The constructor rejects a zero root. Deploy with the root produced from your allowlist export.

## Claim flow

1. Build leaves from exported CSV rows.
2. Publish the root with deployment.
3. Call claim(proof, leaf) from the claimant address.
4. The contract records claimant and block timestamp.

The leaf is opaque. Use `keccak256(abi.encodePacked(account))` or a domain-separated hash. Keep the same encoding off-chain and on-chain.

## Example leaf encoding

```
bytes32 leaf = keccak256(abi.encodePacked(msg.sender));
```

Use a prefix if one root serves multiple campaigns:

```
bytes32 leaf = keccak256(abi.encodePacked('allowlist:v1', msg.sender));
```

Keep the prefix byte-for-byte identical in the CSV builder.

## Contract surface

`claim(bytes32[] proof, bytes32 leaf)` verifies and records one claim.
`batchClaim(bytes32[] leaves, bytes32[][] proofs)` claims up to 50 leaves.
`verify(bytes32[] proof, bytes32 leaf)` checks a proof without writing state.
`verifyBatch(...)` checks many proofs in one call.
`isClaimed`, `claimRecord`, `claimStatus`, `claimantOf`, `claimedAt` expose claim state.
`setAllowlistRoot`, `pauseClaims`, `resumeClaims` are owner-only.

## Root rotation

Root updates do not clear prior claims. A leaf already recorded stays recorded. Rotate only after exporting current claims and confirming the new CSV export. If a claim must be replayed, deploy a new contract or use a new leaf namespace.

## Files

`MerkleAllowlist.sol` contains the contract and all proof logic.
`DEPLOYMENT.md` has the deploy checklist and CSV export notes.
`GAS_NOTES.md` covers proof length and batch costs.
`SECURITY.md` lists assumptions and operational risks.

## Development checks

```
solc --bin --abi MerkleAllowlist.sol
```

Compile with solc 0.8.20 or newer. No imports, no framework, no external libraries. Run the same command in CI before deploying.

## Limitations

Claims are first-write-wins. The contract does not validate what a leaf represents. Proof generation and CSV export hygiene remain off-chain responsibilities. Pausing blocks new claims but does not undo recorded state.
