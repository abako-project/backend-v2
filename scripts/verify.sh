#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

usage() {
  echo "Usage: bash scripts/verify.sh [app|fork|contract-provider|contract-provider-dependencies|containers|dependencies]"
}
[[ $# -le 1 ]] || { usage >&2; exit 2; }
case "${1:-app}" in
  app)
    for tool in cargo python3 initdb pg_ctl psql; do
      command -v "$tool" >/dev/null || { echo "Required command missing: $tool (see ci/README.md)" >&2; exit 1; }
    done
    cargo fmt --all -- --check
    cargo check --workspace --all-targets --all-features --locked
    cargo clippy --workspace --all-targets --all-features --locked -- -D warnings
    python3 scripts/test_postgres.py cargo test --workspace --all-targets --all-features --locked
    cargo test --workspace --all-features --doc --locked
    cargo build --workspace --all-targets --all-features --locked
    cargo check -p example-web --target wasm32-unknown-unknown --locked
    target_dir="$(cargo metadata --no-deps --format-version 1 --locked | python3 -c 'import json, sys; print(json.load(sys.stdin)["target_directory"])')"
    bash scripts/verify.sh contract-provider
    provider_target="$(cargo metadata --manifest-path services/contract-provider/Cargo.toml --no-deps --format-version 1 --locked | python3 -c 'import json, sys; print(json.load(sys.stdin)["target_directory"])')"
    python3 scripts/poc-e2e.py --binaries "$target_dir/debug" --provider-binary "$provider_target/debug/contract-provider"
    ;;
  fork)
    # The API on a fork of Kreivo, from the snapshot KREIVO_FORK_SNAPSHOT names.
    [[ -f "${KREIVO_FORK_SNAPSHOT:-}" ]] || { echo "KREIVO_FORK_SNAPSHOT must name a Kreivo snapshot (see ci/README.md)" >&2; exit 1; }
    for tool in cargo python3 initdb pg_ctl psql; do
      command -v "$tool" >/dev/null || { echo "Required command missing: $tool (see ci/README.md)" >&2; exit 1; }
    done
    # Every start of a fork brings its clock to today. Do it once, on a copy.
    caught_up="$(mktemp -d)"
    trap 'rm -r "$caught_up"' EXIT
    cargo run -p kreivo --all-features --release --locked --example catch_up -- "$(realpath "$KREIVO_FORK_SNAPSHOT")" "$caught_up/kreivo.snap"
    export KREIVO_FORK_SNAPSHOT="$caught_up/kreivo.snap"
    cargo test -p kreivo --all-features --release --locked -- --include-ignored
    cargo test -p chain-provider --features fork --release --locked -- --include-ignored
    python3 scripts/test_postgres.py cargo test -p api --release --locked -- --ignored on_a_fork
    cargo build -p api --release --locked
    target_dir="$(cargo metadata --no-deps --format-version 1 --locked | python3 -c 'import json, sys; print(json.load(sys.stdin)["target_directory"])')"
    env -u KREIVO_COMMUNITY python3 scripts/poc-e2e.py --binaries "$target_dir/release" --kreivo-snapshot "$KREIVO_FORK_SNAPSHOT"
    KREIVO_COMMUNITY=4242 python3 scripts/poc-e2e.py --binaries "$target_dir/release" --kreivo-snapshot "$KREIVO_FORK_SNAPSHOT"
    ;;
  contract-provider)
    manifest=services/contract-provider/Cargo.toml
    cargo fmt --manifest-path "$manifest" -- --check
    cargo check --manifest-path "$manifest" --all-targets --all-features --locked
    cargo clippy --manifest-path "$manifest" --all-targets --all-features --locked -- -D warnings
    cargo test --manifest-path "$manifest" --all-features --locked
    cargo build --manifest-path "$manifest" --all-targets --all-features --locked
    ;;
  contract-provider-dependencies)
    python3 services/contract-provider/policy/check.py
    ;;
  containers)
    # Rendering uses synthetic values; no application secret is read.
    python3 infra/verify.py
    for service in api wallet contract-provider; do
      docker build -f infra/backend.Dockerfile --target "$service" -t "digesta-$service:verification" .
    done
    ;;
  dependencies)
    # Run both tools, preserving a failing result from either.
    result=0
    cargo deny --locked check || result=1
    cargo audit || result=1
    exit "$result"
    ;;
  -h|--help) usage ;;
  *) usage >&2; exit 2 ;;
esac
