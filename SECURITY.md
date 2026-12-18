# Security notes

## Assumptions

- The owner key is controlled by the allowlist operator.
- Off-chain leaf encoding is stable and domain separated.
- CSV exports are frozen before a root is published.
- Claim clients submit the proof for the leaf they intend to claim.

## Risks

- A compromised owner can rotate to an attacker-controlled root.
- Reusing one leaf across campaigns can cause cross-claim confusion.
- First-write-wins means a leaked proof can be claimed by anyone who submits it first.
- Pausing does not reverse claims already recorded.

## Operator checks

- Verify `allowlistRoot()` after every deployment or rotation.
- Keep a checksum of the CSV export used for each root.
- Use a distinct leaf prefix per campaign.
- Test one proof with `verify` before enabling public claims.
- Monitor `Claimed` events for unexpected bursts.
