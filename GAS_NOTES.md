# Gas notes

Proof verification is the main variable cost. Claim storage adds one mapping write and two event topics.

## Claim cost shape

- Cold claim: proof hashing plus first claim record write.
- Warm duplicate check: reverts before any state write.
- Batch claim: shares transaction overhead across up to 50 leaves.
- Root rotation: one storage write and one event.

## Proof length

A balanced tree with 1,024 leaves needs 10 sibling hashes. Longer proofs increase calldata and hashing cost linearly. Keep allowlist exports close to the target campaign size instead of carrying every historical account in one tree.

## Batch limits

`MAX_BATCH_CLAIMS` is 50. The cap protects block space and keeps failure diagnosis practical. Batch calls revert as a unit if any leaf is already claimed or has an invalid proof.

## Practical checks

- Measure gas on a fork with realistic proof lengths.
- Compare one batch of 20 against 20 single claims.
- Keep events indexed as emitted; off-chain indexing is cheaper than on-chain history.
- Do not add storage writes for values that only the UI needs.
