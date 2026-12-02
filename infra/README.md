# Local development deployment

This Compose stack is a local POC, not a production deployment. Nginx publishes only `127.0.0.1:8088`: `/api/` goes to the API and `/` to an independently built frontend. The API runs the contracts on a fork of Kreivo in its own process and keeps its data in PostgreSQL. There is no Docker socket mount or automatic proxy discovery.

## Start

An existing environment keeps its database, data directory and secrets together; see [environment compatibility](../docs/project/digesta-rename.md).

Run from the workspace root on Linux with Docker Compose 2.24.4 or newer and a running Docker daemon accessible to your user. Container builds install their own toolchain and wasm-bindgen-cli 0.2.128. Getting the snapshot also needs `gh`, Python 3 and Rust 1.96.1 on the host.

The API needs a snapshot of Kreivo, about 25 MB. Download the pinned one
([verification](../ci/README.md#on-a-fork-of-kreivo) names its release) and,
shortly before the first start, bring its clock to today with the `catch_up`
example of `kreivo`. It also needs two secrets:

```sh
export LOCAL_UID="$(id -u)" LOCAL_GID="$(id -g)"
export DIGESTA_LOCAL_DIR="$(mktemp -d /tmp/digesta-local.XXXXXX)"
gh release download kreivo-snapshot-41144847 --pattern kreivo-41144847.snap --dir "$DIGESTA_LOCAL_DIR"
cargo run -p kreivo --all-features --release --locked --example catch_up -- \
  "$DIGESTA_LOCAL_DIR/kreivo-41144847.snap" "$DIGESTA_LOCAL_DIR/kreivo.snap"
export KREIVO_SNAPSHOT="$DIGESTA_LOCAL_DIR/kreivo.snap"
install -d -m 700 "$DIGESTA_LOCAL_DIR/secrets" "$DIGESTA_LOCAL_DIR/data/chain"
(umask 077
 python3 -c 'import secrets; print(secrets.token_urlsafe(24))' > "$DIGESTA_LOCAL_DIR/secrets/bootstrap-admin-password"
 python3 -c 'import secrets; print(secrets.token_hex(32))' > "$DIGESTA_LOCAL_DIR/secrets/derivation-secret")
docker compose -f infra/compose.yaml config --quiet
docker compose -f infra/compose.yaml up --build -d --wait
```

Keep the directory and its environment variables for later commands. Never place these files in this repository or in a Docker build context. Do not run the backend as root: `LOCAL_UID` and `LOCAL_GID` must identify the owner of these private files and of `data/chain`.

Each start brings the fork's clock to today, at 16 to 24 seconds per day it
is behind; `catch_up` prints how long it took. The first start forks
`KREIVO_SNAPSHOT` and sets the contracts up; later starts resume the fork
saved under `data/chain` and catch up only since its last save. A start must
finish within the API's health check start period, 600 seconds, or Compose
reports the API unhealthy: make a new caught-up copy when the one you have
is more than about three weeks behind. The fork is saved after commands,
account transactions and the end of sessions, so one that was stopped, or
running with nothing saved, for weeks catches up as long. The snapshot file must stay at `KREIVO_SNAPSHOT` for the container
to start, even when the API resumes from `data/chain`.

Open <http://localhost:8088>. The initial administrator username is `admin`; its password is in the private `bootstrap-admin-password` file. Enter it locally into the login form; do not paste it into logs, issues, or chat. No private key is available to browsers.

The two Docker networks are `edge` (gateway, frontend, API) and `backend`
(API, PostgreSQL). The latter is internal; PostgreSQL has no published host
port. Credentials, sessions, profiles, operations and notifications use the
`adapter-postgres-data` named volume. Backend processes see only required
secret files and storage, run without root privileges and use read-only root
filesystems where the image supports them.

- **Keep the three together.** The PostgreSQL volume, `data/chain` and the
  derivation secret describe one marketplace. Losing the secret locks every
  account; resetting one of the stores without the others leaves an API that
  refuses to start or accounts that cannot log in. `KREIVO_COMMUNITY` belongs
  to them too: `data/chain` starts again only with the value it was first
  started with. The Compose project is `digesta-kreivo-local`, with its own
  PostgreSQL volume. For a fresh environment, use a new private directory
  **and** remove that volume or choose another project name with `-p`.
- **Sessions last 15 minutes** and end when the API restarts.
- **A passkey belongs to one host.** Set `WEBAUTHN_RP_ID` to the host of the
  page that uses passkeys and `WEBAUTHN_ORIGIN` to its origin. The API does
  not start if the two disagree.
- **This stack always has a community.** `KREIVO_COMMUNITY` is 4242 unless
  set to another ID; the API alone runs without one when it is unset.

`docker compose down` stops the stack without deleting the named volume or
bind-mounted files. Do not delete active data while the stack runs.

The Compose defaults use local-only PostgreSQL credentials. Set
`ADAPTER_DATABASE_URL` for any external database. If you override
`ADAPTER_POSTGRES_PASSWORD` for Compose PostgreSQL, also set
`ADAPTER_DATABASE_URL` with that same password; the API's default URL
retains the local-only default. Use a secure, private connection string outside
this local setup.

The example uses `/tmp`, which the operating system may clear between host reboots.
Save the value of `DIGESTA_LOCAL_DIR` and export it again, along with your UID/GID
and `KREIVO_SNAPSHOT`, to resume the same environment. Use a private directory
outside the repository on a persistent filesystem if you need longer-lived local
data. Never generate new secrets over an existing environment.

## Another frontend

Both frontends consume the same `/api` REST and authenticated SSE contract. Leptos does not run inside the adapter and has no server-function dependency. Its runtime API URL is supplied by `/config.js`, which defaults to `window.DIGESTA_API_BASE = "/api"`; changing the URL requires no backend rebuild. A different public config can be mounted read-only at `/etc/digesta/config.js` in the frontend container. Never put secrets in that file.

To replace only the frontend with an existing team image that listens on port 8080:

```sh
export EXTERNAL_FRONTEND_IMAGE=your-team/frontend:local
docker compose -f infra/compose.yaml -f infra/compose.external-frontend.yaml \
  up -d --no-build frontend
```

The replacement inherits the read-only filesystem, non-root user, and temporary-directory contract; build it accordingly, or adapt the override to its documented runtime requirements. The gateway resolves the frontend service through Docker DNS, so recreating that service requires no backend rebuild. The replacement must serve its own SPA/static content on `/` and use the documented API.

For a separately hosted development frontend, add its **exact** origin to `ALLOWED_ORIGINS` and recreate the adapter:

```sh
export ALLOWED_ORIGINS=http://localhost:8088,http://127.0.0.1:8088,http://localhost:5173
docker compose -f infra/compose.yaml up -d --no-deps api
```

Use credentialed browser requests and the session-bound CSRF token. Do not use wildcard credentialed CORS. Prefer the same hostname for local frontend/API URLs; unrelated sites require a separate TLS/cookie policy. HTTP and `COOKIE_SECURE=false` are local-only choices. Nginx does not add permissive CORS headers or alter cookies.

## Build and inspect

```sh
# Backend-only builds do not install browser tooling or compile browser WASM.
docker compose -f infra/compose.yaml build api
docker compose -f infra/compose.yaml build frontend
docker compose -f infra/compose.yaml exec gateway nginx -t
docker compose -f infra/compose.yaml ps
python3 infra/verify.py
```

`verify.py` checks the rendered Compose security boundaries and both actual Nginx configurations, then performs an HTTP routing/SSE-format smoke against a disposable test upstream. It requires Docker and Python 3; it reads no application secrets and starts no application services. Add `--config-only` to check Compose without accessing the Docker daemon. The end-to-end scenarios (`scripts/poc-e2e.py`) separately verify business calls, authentication and incremental notification replay. Health checks use service-local `/health` endpoints; the gateway blocks `/health`, `/ready`, and `/internal` rather than exposing them publicly. SSE uses HTTP/1.1, no proxy buffering/cache, and a one-hour read timeout; the adapter must send heartbeats within that interval. Access logs omit query strings and request bodies.

The image versions are fixed local-development tags, not release digests. A production release requires digest pinning, current image vulnerability/SBOM evidence, TLS, hardened secret management and the corresponding deployment approval. Backend build/runtime images are both Debian Bookworm (glibc); do not export these binaries into Alpine/musl runtimes.

## Primary references

- [Compose networking](https://docs.docker.com/compose/how-tos/networking/)
- [Compose service configuration](https://docs.docker.com/reference/compose-file/services/)
- [Dockerfile-specific ignore files](https://docs.docker.com/build/building/context/#filename-and-location)
- [Nginx proxy buffering and URI forwarding](https://nginx.org/en/docs/http/ngx_http_proxy_module.html)
- [wasm-bindgen browser deployment](https://wasm-bindgen.github.io/wasm-bindgen/examples/without-a-bundler.html)
