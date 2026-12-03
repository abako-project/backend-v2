# Operational Runbooks

These steps are for the local POC. Run Compose commands from the repository root with the startup environment variables still set.

```sh
docker compose -f infra/compose.yaml ps
docker compose -f infra/compose.yaml logs --tail=100
docker compose -f infra/compose.yaml exec gateway nginx -t
```

If startup fails, check private file permissions, data-directory ownership, required environment variables, the snapshot path and health results. The API refuses a fork and a database that do not belong together, a saved fork started with another `KREIVO_COMMUNITY`, a snapshot that is not of Kreivo, and a saved fork whose Dao was deployed from other contract bundles than the image's. Such a fork is not migrated: keep the image it was deployed with, or start a new data directory and database together. Preserve that state for investigation rather than regenerating secrets over it.

For a pending operation, inspect its authorized API status. OutcomeUnknown means delivery is being reconciled and later work for that account can be blocked. Do not manually invent another operation or alter nonce/receipt rows.

For a damaged data directory or database, restore both from the same backup with the original secrets. The API owns retry/reconciliation. SSE clients can reconnect using notification cursors once service recovers.

To stop the environment:

```sh
docker compose -f infra/compose.yaml down
```

This leaves local bind mounts intact. Use [disaster recovery](disaster-recovery.md) for preservation limits and [incident response](../security/incident-response.md) if secret compromise is suspected. There is no RabbitMQ runbook because no broker is deployed.
