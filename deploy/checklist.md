# Deployment checklist

1. Compile with solc 0.8.20 or newer:
   `solc --bin --abi VersionedRegistry.sol`
2. Confirm `MAX_VALUE_BYTES` and `MAX_BATCH_SIZE` fit the target chain.
3. Deploy from the admin address that should own the registry.
4. Record the deployed address and the constructor owner.
5. Verify `put` on a test key and read it back with `get`.
6. Verify `pause` blocks writes and `unpause` restores them.
7. Transfer ownership only after the new admin confirms access.
8. Keep an archive of old deployments before switching readers.

## Operational checks

- Monitor `ValueStored` for unexpected key volume.
- Watch `Paused` and `Unpaused` events during maintenance.
- Confirm batch writers stay below the 32 item limit.
- Keep cron job specs under 4096 bytes per version.
