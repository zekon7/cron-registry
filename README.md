# cron-registry

Single-file Solidity registry for versioned cron job specs.

Each key keeps a monotonic version history. `put` appends a value and returns
its version; `get` reads any stored version.

The contract has no imports and targets solc 0.8.20 or newer.

solc --bin --abi VersionedRegistry.sol
