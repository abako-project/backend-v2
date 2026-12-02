# Database schemas

The API owns PostgreSQL tables initialized by `services/api/schema.sql`.
The fork of Kreivo and the chain provider's records are files in the API's
data directory (see [chain-provider](../crates/chain-provider/README.md)).

Fresh development installations initialize matching PostgreSQL and fork
state. Existing incompatible stores fail startup; no historical converter or
silent reset is provided. Backups must preserve both stores and the derivation
secret; see [recovery](../docs/operations/disaster-recovery.md).
