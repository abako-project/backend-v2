# Digesta rename

The product is Digesta. Current branding, API metadata, frontend configuration,
local defaults, tests and release package names use that name.

## Published images

Version-tag releases publish `digesta-api` under `ghcr.io/<repository-owner>/`.
The release workflow derives the namespace from the repository's owner,
lowercased; it does not create or rename an organization. The repository is
`digesta-project/digesta-backend-v2`, so the destination is
`ghcr.io/digesta-project/digesta-api`. Existing registry packages are not
renamed or deleted.

## Local environments

Environments use `DIGESTA_LOCAL_DIR`, Compose project `digesta-kreivo-local`,
PostgreSQL user `digesta` and database `digesta_adapter`, the session cookie
`digesta_session` and the frontend setting `window.DIGESTA_API_BASE`, mounted
at `/etc/digesta/config.js`. Only an environment with a PostgreSQL database,
a fork data directory and a derivation secret that belong together can be
reused; start any other fresh with [infra/README.md](../../infra/README.md).

Development uses simulated payment units. No money or pricing rule changes.

## Stable identifiers

The signing domain `KUNVENO-MOCK-V1!` of `protocol` retains its bytes.
Historical rename inventory remains in Git.

Current content/evidence commitment hash prefixes also retain their original
bytes. The owner confirmed on 2026-10-27 that this branding cleanup preserves
working repository/registry URLs, deployed hostnames and protocol identifiers.
Those technical references are not product display names.
Pinned contract bundles retain their recorded contributor metadata and complete
verified bytes: editing those labels changes the code hash a saved fork's
contracts were deployed from.
