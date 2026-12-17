# Deployment checklist

Use this sequence for each allowlist release.

1. Export the allowlist from the source system as CSV.
2. Confirm the leaf column is stable and normalized.
3. Hash each row with the same encoding used by the claim UI.
4. Build the Merkle tree and store the root.
5. Deploy `MerkleAllowlist` with the root.
6. Verify the root on-chain before announcing the address.
7. Publish the proof endpoint or CSV export path.

## CSV export shape

Expected header:

```
leaf,account,label
```

The `leaf` column contains a 0x-prefixed 32-byte hash. Do not regenerate leaves during deployment. Treat the exported file as the source of truth for that root.

## Root rotation

- Export current claims before changing the root.
- Deploy or rotate only after the new CSV is frozen.
- Keep old roots in release notes for audit.
- Never reuse a leaf across unrelated campaigns.

## Verification

```
solc --bin --abi MerkleAllowlist.sol
```

Check that the constructor argument matches the published root. Confirm `allowlistRoot()` after deployment. Run one known proof through `verify` before enabling claims.

## Operational notes

Claims are first-write-wins. Pausing stops new claims but does not clear state. Keep deployment logs with the CSV checksum and compiler version.
