# Architecture

The backend is one process, the API, with PostgreSQL. It runs the Dao and
Project contracts on an in-process fork of Kreivo and saves the fork beside its
database. Frontends use the public REST/JSON and SSE API.

| Owner | Authoritative data | Storage |
|---|---|---|
| Adapter (API) | Identity/sessions, profiles, immutable content, catalog names/uniqueness, task text/progress, accepted dispute snapshots, operations and notifications | PostgreSQL |
| Contracts on the fork | Pass accounts and their devices, catalog IDs/qualification facts, calendars, commercial terms, task IDs/allocator/assignees, lifecycle, exact funds and reputation | The fork's state, saved in the data directory |
| Chain provider | Nonces, receipts and core events of commands, the Dao's address, open sessions (not their keys) | `state.json` in the same data directory |
| Frontend | Presentation and local UI state | No authoritative business store |

The adapter reaches the contracts through the provider interface of
[chain-provider](../crates/chain-provider/README.md), in its own process. Public
DTOs live in `crates/protocol`; storage models remain private. The accepted
[architecture decision](architecture/adr/0001-rest-and-independent-frontends.md)
records the REST/frontend boundary.

## Execution

[chain-provider](../crates/chain-provider/README.md) routes each command to
its contract message, dry-runs it and, if the contracts accept it, submits it in
a Kreivo transaction signed with the account's session key. It records nonces,
receipts and events and saves the fork after every command. Browser-safe values
and wire messages live in `protocol`; chain access goes through `crates/kreivo`
on one thread behind a bounded queue.

For a core mutation, the adapter records the original request and immutable
content, submits the call and reconciles its receipt. Work is ordered per
account. An uncertain outcome retains its original intent, blocks
conflicting work and sends the same call again; it cannot invent a
replacement operation. A chain provider that may hold a write it did not
save [stops](../crates/chain-provider/README.md#what-it-keeps), so a call
sent again runs at most once.

Contracts use ordinary ink fields and keyed collections; Project history scans
still have finite gas/memory costs. The fork produces a block per transaction;
no node runs.

## Content and tasks

The adapter owns names, descriptions, proposal documents, catalog/request text,
lifecycle reasons and evidence. Core retains contextual commitments and independently
enforces numeric terms, captured compensation, revisions, permissions and lifecycle.
Public reads check visibility, then verify the selected content. Missing/tampered
content fails explicitly; there is no predecessor text fallback or invented data.
Raw core authorization and financial operations use core facts.

Catalog name admission uses the existing operation queue. Skill uniqueness follows
Rust whitespace-collapse/lowercase and full normalized-byte comparison. Pending
uncertain submissions retain reservations. Actual IDs and skill origin are confirmed
in core; the API does not predict them from a stale snapshot. Details and signed
encodings are in the [ownership note](https://github.com/digesta-project/digesta-backend-v2/blob/af0c1cf1192c93bc6bd4c3b03b62057f35a318ae/specs/0015-adapter-core-boundary/spec.md).

Task creation/deletion and membership changes are core transactions, including
empty tasks. Core owns the actual global allocator; the API keeps an integrity
mirror. Core confirmation and durable API materialization are both required before
completion. Unchanged-assignee content edits and progress edits commit in the API
with their task result and notifications, without provider signatures/receipts/cursors.
A finalized operation contains exactly one known result source.

Milestone dispute/cancellation admission captures immutable confirmed task content
and an edit hold. Unresolved membership changes block snapshot admission. Uncertainty
retains the hold; a failed dispute releases it; a confirmed freeze rejects later
edits under the lifecycle guard. Planning disputes preserve task editing. Frozen
reads require verified case context and never reconstruct an invented historical
snapshot from current tasks.

## Notifications and visibility

Core Project events select recipients using membership at core execution, including
direct core calls. Task-only visibility is distinct from contractual participant,
private-channel and evaluation access. API content and ingestion timestamps cannot
change a core event's audience.

Provider event ingestion and its recipient notifications/cursor commit together.
API task notifications share the same notification-ID sequencing lock and commit
with their task changes. Notification IDs, not provider/task cursors, drive public
SSE resume and deduplication. Receipt reconciliation remains authoritative when an
operation response is lost. Reading or receiving a notification does not mark it read.

SSE uses the authenticated session, rechecks expiry/revocation, and sends keepalives
every 15 seconds. Delivery reads pages of 100 through a 32-item channel and closes
a stream after a five-second blocked send. Nginx disables buffering/cache. These
are transport bounds, not a measured production connection-capacity guarantee.
There is no broker, webhook consumer or separate ingestion service.

## Recovery

Backups preserve PostgreSQL and the fork's data directory together, plus the
derivation secret. The fork's state alone omits API-owned content. Stop admission and reconcile
uncertain operations before backup or replacement. The development installation
uses clean data; no historical import or rollback converter is shipped. Existing
incompatible stores fail startup rather than being silently reset. See
[disaster recovery](operations/disaster-recovery.md).

## Assets

The platform profile's `currency` describes payment display metadata, configured
through `PLATFORM_CONFIG_PATH`. Its bundled `UNIT` value is a development placeholder.
The current providers still use one local payment asset (fixture ID 1); changing
the profile does not select another asset. DAO-configured payment and governance
assets are separate future concerns, and neither is assumed to be the native token.

Bloque stays available as one future on/off-ramp provider. It is not yet wired into
the account top-up API.

## Signing

A user is a pallet-pass account. A password is the account's device: the API
derives its key from the password, a salt per user and the derivation secret
when a request carries it, and stores no seed. A passkey is a second device,
limited to contract calls and opening sessions. Either opens a session whose
key, limited to `Contracts.call`, the API keeps in memory for 15 minutes and
signs the user's commands with. The administrator's pass account is the Dao's
operator. A browser-held session key is the target for live Kreivo.
