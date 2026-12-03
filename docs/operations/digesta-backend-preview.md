# Digesta backend preview

Deployed on 2026-10-15 for frontend integration, using the published `v0.2.0`
backend images and a mock provider. On 2026-10-21 the API moved to the requested
`dev.abako.xyz` hostname. Existing accounts, stores and keys were retained.
The frontend remains at `web.dev.abako.xyz`; frontend delivery is managed separately.

- API base: <https://dev.abako.xyz/api/>
- OpenAPI: <https://dev.abako.xyz/api/openapi.json> (80 paths)
- Approved scope: [the dev host note](https://github.com/digesta-project/digesta-backend-v2/blob/af0c1cf1192c93bc6bd4c3b03b62057f35a318ae/specs/0011-backend-dev-host/spec.md)
- Current verification: [DEPLOY-002 handoff](https://github.com/digesta-project/digesta-backend-v2/blob/1964a56d88bc31f652af7151841023c6aa53e896/progress/handoffs/DEPLOY-002.md)
- Initial deployment: [the preview deployment note](https://github.com/digesta-project/digesta-backend-v2/blob/af0c1cf1192c93bc6bd4c3b03b62057f35a318ae/specs/0010-backend-preview-deployment/spec.md)
  and [DEPLOY-001 evidence](https://github.com/digesta-project/digesta-backend-v2/blob/1964a56d88bc31f652af7151841023c6aa53e896/progress/handoffs/DEPLOY-001.md)

## Test accounts

These are shared development fixtures, with at least 1000 mock payment units each at
seeding time. Transactions can change their balances. All assets are simulated.

| Usernames | Password pattern | Example |
| --- | --- | --- |
| `worker1` through `worker10` | `Worker N 1234!` | `worker1`: `Worker 1 1234!` |
| `coordinator1` through `coordinator3` | `Coordinator N 1234!` | `coordinator1`: `Coordinator 1 1234!` |
| `client1` through `client3` | `Client N 1234!` | `client1`: `Client 1 1234!` |

Coordinators have worker profiles and coordinator eligibility. The bootstrap
administrator credential stays in a private server file. Use ordinary fixture
accounts for frontend tests; personal passwords and real assets do not belong
in this preview.

## Authentication and commands

Send `POST /api/auth/login` with JSON `username` and `password`. The response is
a session view containing `accountId` and `csrfToken`; the HTTP response sets
`digesta_session`. Include cookies on subsequent requests and send the session
view's token as `X-CSRF-Token` on authenticated mutations. `GET /api/auth/session`
returns the current session view.

The cookie is `Secure`, `HttpOnly`, `SameSite=Lax`, scoped to `/api`, and has a
24-hour lifetime. The exact allowed origins are `https://dev.abako.xyz` and
`https://web.dev.abako.xyz`, retaining the existing frontend as an allowed client.
A frontend on the web hostname must call the dev API URL with credentials
enabled. The backend is no longer served from the web hostname.
Missing/invalid CSRF and other origins are rejected. API clients such as curl
or Postman should use a cookie jar and this exact `Origin` header.

Provider commands also require `Idempotency-Key`: `0x` followed by 32 hexadecimal
digits. Keep the same key and payload when retrying the same command; create a
new key for a new command. A `202` response gives an `operationId`. Poll
`GET /api/operations/{operationId}` until a terminal state and inspect the
receipt outcome; accepting the command alone does not mean it succeeded.
The [OpenAPI contract](../../contracts/openapi.json) defines which endpoints
are commands and their payloads.

`GET /api/events` streams authenticated SSE. Include credentials and retain the
last event ID for reconnection. An SSE client can send `Last-Event-ID` to replay
later persisted events. Native `EventSource` manages its reconnect cursor;
use `{withCredentials: true}` when appropriate.

## Running the new frontend locally

The deployed cookie and origin rules prevent direct credentialed requests from
a frontend on `http://localhost:5173`. Use a local HTTPS development server that
proxies its own `/api` requests to the deployed API. This keeps browser requests
on the local frontend's origin. The proxy must verify the upstream TLS certificate
and set the upstream `Origin` to the deployed origin. Keep the `/api` prefix.

For a Vite frontend, merge the following into its existing server configuration:

```js
server: {
  host: 'localhost',
  // https must use a certificate trusted by the local browser.
  https: { key: localTlsKey, cert: localTlsCertificate },
  proxy: {
    '/api': {
      target: 'https://dev.abako.xyz',
      changeOrigin: true,
      headers: { Origin: 'https://dev.abako.xyz' },
    },
  },
}
```

`localTlsKey` and `localTlsCertificate` are certificate contents supplied by the
frontend's existing development setup. Call relative `/api/...` URLs with
credentials enabled. This is integration guidance; the new frontend and this
browser setup have not been deployed or tested in this task. Test password login
through the local proxy. Passkey ceremonies require the configured WebAuthn
hostname `dev.abako.xyz`, so a localhost proxy cannot test those ceremonies.

Cookie behavior follows [MDN's Set-Cookie reference](https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Headers/Set-Cookie).
Vite's HTTPS and proxy options are described in its
[server configuration reference](https://vite.dev/config/server-options).

## Server layout and checks

Connect using `ssh -F ~/.ssh/config digesta`; authentication requires the YubiKey touch.
Operate the preview as root on this host:

- Configuration and scripts: `/opt/digesta/preview`
- Private state and secrets: `/srv/digesta/preview`
- Non-login application user: `digesta`, UID 999, GID 987
- Compose project: `digesta-preview`
- PostgreSQL volume: `digesta-preview_adapter-postgres-data`
- Adapter proxy target: `127.0.0.1:4080`; no other container publishes a host
  port.

The running preview is the `v0.2.0` deployment, whose API reaches a separate
signing container and mock-provider container; its images are digest-pinned in
the server's copy of `compose.yaml`. The application containers run as the
dedicated user with read-only root filesystems and bounded logs. PostgreSQL uses its supported entrypoint and
dedicated volume. Actual deployment settings are in root-only `deployment.env`;
the checked-in example's numeric IDs are placeholders.

```bash
docker compose --env-file /opt/digesta/preview/deployment.env \
  -f /opt/digesta/preview/compose.yaml ps
curl --fail --silent http://127.0.0.1:4080/ready
python3 /opt/digesta/preview/verify-api.py \
  --base-url https://dev.abako.xyz \
  --origin https://dev.abako.xyz \
  --identity-file /srv/digesta/preview/secrets/smoke-identity.json
```

The verifier checks authentication, cookie flags, CSRF/origin denial, a fresh
signed mock command, persisted state and SSE replay. It updates the private
smoke account and prints no credentials. Public `/api/internal/...`,
`/api/health` and `/api/ready` are denied; operational probes use loopback.
The dev site's `/health` remains its legacy route. The former
`https://web.dev.abako.xyz/api/` route no longer serves Digesta; update client
base URLs and log in on the new host. Host-scoped session cookies do not move
between hosts. Passkeys registered for the previous RP may need enrollment
on the new RP; password accounts are retained.

The web site's exact `/api/kreivo-rpc` location remains routed to its original upstream.
It now excludes application cookies so the external RPC cannot receive Digesta
session cookies, as described by
[Nginx's proxy header rules](https://nginx.org/en/docs/http/ngx_http_proxy_module.html#proxy_set_header).
During the initial deployment, a read-only `system_chain` probe returned HTTP 403 through the preserved route
and directly from its original upstream, `kreivo.kippu.rocks`. The upstream
refusal remains unresolved.
The deployed mock-backed Digesta API does not depend on this RPC route.

## Backup, restore and rollback

The verified coherent snapshot is
`/srv/digesta/preview/backups/20261015102542`. It contains private `state.tar`
and `postgres.tar`, plus `verification.json`. Adapter, custody and provider
were stopped together for the snapshot and restarted healthy. Restoring into
`digesta-restore-20261015102542` preserved login identity, receipts and SSE
history; a new signed command also succeeded. The clone and its separate stores
remain stopped under `/srv/digesta/preview/restore-check/20261015102542`.
No legacy stores were copied or modified.

To create and verify another snapshot, run:

```bash
python3 /opt/digesta/preview/verify-restore.py
```

This briefly stops only the preview. Backups include secrets and require private
handling. The drill proves recovery of this preview snapshot; scheduled/off-host
backups, continuous recovery and production key management are not configured.

The hostname move has a separate configuration backup at
`/srv/digesta/preview/backups/dev-host-20261021103306`. It contains both original
Nginx sites, the previous deployment settings, candidate files and before/after
hashes. The dev site keeps legacy preflight behavior outside `/api`; the adapter
owns CORS for `/api`. Existing security response headers are retained.

To roll back the hostname move to the previous web-host API:

```bash
python3 /opt/digesta/preview/move-host.py \
  --rollback /srv/digesta/preview/backups/dev-host-20261021103306
```

This verifies that all three active files still match their recorded deployed
hashes, restores the previous settings and sites, recreates only the adapter,
and validates/reloads Nginx. It refuses to overwrite later configuration edits.
No data or secret restoration is performed. After rollback, clients must use
`https://web.dev.abako.xyz/api/` and log in there again.

To stop the preview independently, run:

```bash
docker compose --env-file /opt/digesta/preview/deployment.env \
  -f /opt/digesta/preview/compose.yaml stop
```

Stopping it leaves its public proxy route in place and returns upstream errors;
remove the added dev-site API block with a validated configuration change when
withdrawing the preview. Preserve all data, secrets and legacy services.

## The preview on a fork of Kreivo

The files in [infra/preview](../../infra/preview/compose.yaml) run the API on
a fork of Kreivo with PostgreSQL, as the local stack does: a reviewed
`API_IMAGE` digest, a snapshot of Kreivo on the host (`KREIVO_SNAPSHOT`,
outside the state directory), the fork's data under `data/chain`, and the
derivation secret and bootstrap password, which `provision.py` generates.

Every start brings the fork's clock to today, at 16 to 24 seconds per day it
is behind, and must finish within the health check's start period, 600
seconds. Shortly before the first start, catch a copy of the pinned snapshot
up on a machine with the repository and Rust, then copy it to the server
([verification](../../ci/README.md#on-a-fork-of-kreivo) names the release):

```bash
gh release download kreivo-snapshot-41144847 --pattern kreivo-41144847.snap
cargo run -p kreivo --all-features --release --locked --example catch_up -- \
  kreivo-41144847.snap kreivo.snap
scp kreivo.snap digesta:/srv/digesta/kreivo/kreivo.snap   # then make it readable by `digesta`
```

On the server:

```bash
python3 /opt/digesta/preview/provision.py --host dev.abako.xyz \
  --api-image ghcr.io/<repository-owner>/digesta-api@sha256:... \
  --kreivo-snapshot /srv/digesta/kreivo/kreivo.snap
```

Later starts resume the fork in `data/chain` and catch up only since its last
save, which follows commands, account transactions and the end of sessions:
a preview stopped, or running with nothing saved, for about three weeks or
more can exceed the start period. The snapshot file must stay at
`KREIVO_SNAPSHOT` for the API container to start, even though a resumed fork
does not read it; keep it with the deployment, or download and catch up the
pinned release again if it is lost. `KREIVO_COMMUNITY` defaults to 4242, as
locally. The running preview's state
and secrets cannot be reused: `provision.py` refuses existing state without
matching secrets and a changed `deployment.env`, so the new deployment needs a
fresh state directory and PostgreSQL volume. Sessions last 15 minutes, not
the 24 hours described above. Deploying it needs a published image and
separate owner approval.
