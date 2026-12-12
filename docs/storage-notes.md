# Storage notes

The registry stores two layers of state per key.

- `_states` tracks the latest version and whether the key exists.
- `_versions` maps a key and version to the value plus the block timestamp.
- Version numbers start at 1. Zero is reserved as an invalid version.
- A write increments the latest version by one, so history is append-only.
- Reads never mutate state and remain available while writes are paused.
- `putMany` appends values in array order and returns the first and last version.
- `latestMany` is a bounded view helper for dashboards and cron runners.

## Limits

- Values must be non-empty and at most `MAX_VALUE_BYTES` (4096 bytes).
- Batch writes and `latestMany` accept at most `MAX_BATCH_SIZE` (32) items.
- A batch write with no values reverts with `NoValues`.
- Unknown keys and versions revert instead of returning empty strings.
- Stored timestamps use `uint64(block.timestamp)`.

## Upgrade path

The contract is immutable. A new deployment can copy history by reading
`versionCount`, `versionInfo`, and `get` for each key. Keep the old address
available until readers have migrated.
