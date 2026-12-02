# Disaster Recovery

There is no verified production disaster-recovery procedure, RPO or RTO for this POC. Do not use its keys for real assets.

A recoverable environment is the API's PostgreSQL database, the fork's data
directory (`KREIVO_DATA_DIR`: the fork, the chain provider's records and the
onboarding key) and the derivation secret, together. Losing the derivation
secret locks every account: no password derives its device key again.

A backup must include PostgreSQL as well as the data directory and the
secrets. The API container also needs the Kreivo snapshot file at
`KREIVO_SNAPSHOT` to start, though a resumed fork does not read it: keep it
with the deployment, or download the pinned release again (see
[verification](../../ci/README.md#on-a-fork-of-kreivo)). Copying `DIGESTA_LOCAL_DIR` alone omits the Compose PostgreSQL
named volume. Follow the coherent backup/restore procedure in the
[preview operations guide](digesta-backend-preview.md) for that deployment.

For local preservation, stop application writes, preserve PostgreSQL with its
dump/restore or stopped-volume procedure, and copy the stopped API's data
directory and secrets together to protected storage. Do not treat files copied
from a running API or only the bind-mounted directory as a complete backup. Restore the matching
stores and original configuration before restarting.

Restoring only the fork or only PostgreSQL leaves an API that refuses to start or accounts that cannot log in. A fresh demo should use a fresh complete environment instead of mixing generations.

The preview guide records a verified isolated restore for that deployment.
Automated encrypted backups, retention, production restore drills and regional
failover remain undefined. The derivation secret cannot be rotated.

Directory names, project text, proposal documents and task content live in
PostgreSQL. The fork's state cannot reconstruct them. Preserve both stores
together. This development deployment may start with a clean matching
environment; there are no owner metadata exchange or historical migration commands.
An incompatible existing store fails startup and must be explicitly replaced.
