# Verification and CI

Run the same application checks locally and in GitHub Actions:

```sh
bash scripts/install-dev-tools.sh
bash scripts/verify.sh app
```

## Prerequisites

- The pinned Rust 1.96.1 toolchain, rustfmt, Clippy and the
  `wasm32-unknown-unknown` target. The installer sets up those components.
- Python 3 and PostgreSQL server tools `initdb`, `pg_ctl` and `psql` on `PATH`.
  On Debian/Ubuntu, install `postgresql` and add its versioned server bin
  directory (for example `/usr/lib/postgresql/17/bin`) to `PATH`.
- A non-root user able to start local processes and bind loopback test ports.
  Tests use temporary directories; no existing application database or secret
  directory is needed.

Application verification runs formatting, workspace check, strict Clippy,
workspace tests, doctests, workspace build, frontend WASM check, the contract
provider functional gate and real-service E2E against SQLite persistence.
It uses Cargo's built-in test runner; Nextest is not a prerequisite.

`scripts/test_postgres.py` starts disposable PostgreSQL for workspace tests and
stops it after the command. An explicit `TEST_ADAPTER_DATABASE_URL` can select an
existing **test** database instead; tests create isolated schemas there. E2E
always starts its own disposable PostgreSQL and real services. Both helpers
remove their temporary data and require local socket access. `CARGO_TARGET_DIR`
is respected when selecting the E2E binaries.

To run only backend E2E after building:

```sh
cargo build -p api -p wallet --all-features --locked
cargo build --manifest-path services/contract-provider/Cargo.toml --locked
python3 scripts/poc-e2e.py --provider-binary services/contract-provider/target/debug/contract-provider
```

These are API checks. Browser behavior and the external frontend require a
separate walkthrough.

## On a fork of Kreivo

The checks of the API on a fork need a snapshot of Kreivo, about 25 MB,
which is not in the repository. Without one their tests are ignored, so
`scripts/verify.sh app` does not run them. Continuous integration runs them in
the `fork` job, on the snapshot attached to the release that `verify.yml`
names, after checking its SHA-256. To run them locally, give the snapshot's
path:

```sh
gh release download kreivo-snapshot-41144847 --pattern kreivo-41144847.snap
export KREIVO_FORK_SNAPSHOT=$PWD/kreivo-41144847.snap
bash scripts/verify.sh fork
```

`scripts/verify.sh fork` brings a copy of the snapshot's clock to today with
the `catch_up` example of `kreivo`, so that each fork it starts does not.
Then it runs the fork tests of `kreivo`, `chain-provider` and `api`, and the
end-to-end scenarios twice: as they are, and with `KREIVO_COMMUNITY=4242`,
where every account is in a community whose usage subscription pays its fees.
The checks build in release mode: the fork runs Kreivo's runtime in an
interpreter.

Catching up takes 16 to 24 seconds per day of the snapshot's age, measured on
a laptop; the example prints how long it took. Replace the pinned snapshot
after a runtime upgrade of Kreivo, and when catching up gets slow: about every
month. Make one with the
`fork_snapshot` example of
[sube](https://github.com/virto-network/virto-sdk/tree/main/crates/sube),
attach it to a release with a new tag that does not match `v*.*.*`, and
change the tag, file name and digest in `verify.yml` and the tag and file name
above.

## Embedded contract provider

The SDK is a separate workspace. Its functional gate and dependency-policy gate
are explicit:

```sh
bash scripts/verify.sh contract-provider
bash scripts/verify.sh contract-provider-dependencies
```

The first checks formatting, all targets/features, strict Clippy, tests, doctests
and build. The second enforces the exact-lock/expiring policy, including the
owner-approved development exception recorded in the policy guide. See the [runtime guide](../services/contract-provider/README.md)
for artifact reproduction and real-service tests. Performance acceptance needs
a controlled idle host; functional tests do not establish latency acceptance. Keep build output and temporary databases on disk if
`/tmp` is RAM-backed. Record current results in the PR.

## Container and gateway checks

With a running Docker daemon accessible to your user:

```sh
bash scripts/verify.sh containers
```

This checks Compose isolation, the independent frontend override, Nginx routing
and SSE transport, then builds all three backend image targets as local
`:verification` tags. It publishes nothing and reads no application secrets.
To check Compose rendering alone without a daemon:

```sh
python3 infra/verify.py --config-only
```

See the [Compose guide](../infra/README.md) for the full stack and browser image.

## Dependency policy and optional tools

```sh
bash scripts/install-dev-tools.sh --security
bash scripts/verify.sh dependencies
```

The dependency command runs both cargo-deny and cargo-audit and fails if either
fails or is unavailable. These checks remain separate from the application gate:
existing license/advisory-policy findings are documented in
[supply-chain status](../docs/security/supply-chain.md). Application verification
passing does not mean the dependency policy passes.

Coverage (`--coverage`) and nightly/Miri (`--miri`) are opt-in installer choices.
Their installation does not run those checks or establish coverage evidence.

## GitHub Actions and delivery

[Verify](../.github/workflows/verify.yml) runs `scripts/verify.sh app` and, in
its `fork` job, `scripts/verify.sh fork` for pull requests and pushes to
`master`. It is also the reusable verification job called by [Release](../.github/workflows/release.yml). CI installs native PostgreSQL
server tools and the same pinned Rust toolchain/target; it requires no agent
bootstrap or model credentials. Third-party actions remain SHA-pinned, checkout
credentials are not persisted, and verification has read-only repository access.

Version tags still require the tagged commit to belong to `master`. Only after
shared verification succeeds does Release publish the three backend images.
The provider image is now `digesta-contract-provider`; see [release policy](../docs/operations/release.md).
The container/gateway and dependency-policy commands are explicit separate checks,
not silently included in the PR application gate.

Record the tested commit, commands, results and limitations when reporting
verification. Signed images, SBOMs and production promotion are not established
by these workflows.

SDK integration has a separate owner-approved, exact-lock dependency check:

```sh
bash scripts/verify.sh contract-provider-dependencies
```

The SDK policy expires on 2026-12-01 and accepts only its recorded package/version
licenses and advisory IDs. A changed SDK lock requires a new review. The root
application policy and its existing findings remain unchanged.

The application workflow checks both workspaces and the exact-lock SDK policy.
It installs the reviewed cargo-deny 0.20.2 with locked tool dependencies. The same
workflow gates image publication; a changed lock, expired review or unaccepted
finding blocks release.
