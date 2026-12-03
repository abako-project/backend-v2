# Dependencies

The root [manifest](../Cargo.toml) and [lockfile](../Cargo.lock) define the
application graph. Use locked builds and minimal features.

| Component | Selected tools and reason |
|---|---|
| HTTP and async | Axum and Tokio; bounded asynchronous service work |
| Persistence | SQLx with PostgreSQL for API data; the fork's state in files |
| Wire data | Serde/JSON for public transport; SCALE for contract calls |
| Chain access | virto-sdk's sube, pass and libwallet (sr25519), and sube-fork for the in-process fork; GPL-3.0-or-later, see `crates/kreivo` |
| Evidence | Standard `url` parsing for structural HTTPS validation; no URL fetching and no parser in contracts |
| Diagnostics | `tracing` and `tracing-subscriber` with formatting only |
| Contract execution | ink! 5.1.1 bundles on a fork of Kreivo, in Kreivo's own runtime |
| Bloque | Standalone unofficial client; not a backend service integration |

The Bloque client's accepted TLS feature uses reqwest/rustls and aws-lc-rs,
including native C code. Cargo feature unification also compiles TLS into workspace
services. Switching to a no-provider TLS feature requires explicit initialization;
it previously broke clients. Bloque quote floats are display data only; application
money remains checked integer units. The client's wire shapes remain unconfirmed
against the external provider, and its transfer methods are not a simulation.

Security and license findings are recorded in [supply-chain status](security/supply-chain.md). Existing maintenance/license exceptions do not waive new
vulnerability findings. Build tools and container packages need separate review.
Package metadata does not settle the repository's outstanding license decision.

Before adding or upgrading a dependency, record its purpose, alternatives,
features, exact source/version, maintenance, MSRV, license and unsafe/native/crypto
implications in the PR. Use primary package metadata. Follow the approval boundaries
in [Contributing](../CONTRIBUTING.md) and run applicable native/WASM and policy checks.

Historical selection evidence remains in [Git](https://github.com/digesta-project/digesta-backend-v2/tree/1964a56d88bc31f652af7151841023c6aa53e896/docs/dependencies),
including the accepted URL/tracing and Bloque TLS reviews. Current pinned versions
come from lockfiles, not old version inventories.
