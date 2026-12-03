# Capabilities and limits

This describes the current source. Verification belongs to the revision and
commands recorded in the [backend review](https://github.com/digesta-project/digesta-backend-v2/pull/24)
and [paired contracts review](https://github.com/digesta-project/contracts/pull/21).
Implemented behavior is not a claim of deployment or production readiness.

## Implemented

| Area | Behavior |
|---|---|
| Identity | Pallet-pass accounts: a password is the account's device, derived when a request carries it; a passkey is a second, restricted device. The chain verifies both. Sessions, CSRF |
| Signing | The API holds a session key per account, in memory, limited to contract calls. A session lasts 15 minutes |
| Marketplace | Qualifications, skill matching, coordinator selection, proposal review, assignments and sequential milestones |
| Capacity | Integer minutes and ISO-week windows; all milestone assignments reserved on execution approval |
| Payments | No separate planning fee; full execution escrow upfront and stored exact shares paid per accepted milestone |
| Compensation | Configurable coordinator percentage, initially 10%; checked integer allocations based on planned minutes |
| Tasks | Core IDs/allocator/assignees with API-owned text/progress; task tracking does not determine payouts |
| Content | API-owned profiles, catalog names, creation/proposal documents, evidence, comments and lifecycle reasons |
| Evaluations | Final 1–5 ratings and minute-weighted reputation, separate from payments |
| Disputes | Opening on the current rejection, project freeze, public arguments and a private case conversation |
| Delivery | Durable operations, idempotent replay, uncertain-outcome recovery and recipient notifications/SSE |
| Fees | With `KREIVO_COMMUNITY` set, every account joins a community whose usage subscription pays its fees, as on Kreivo. Storage deposits come from the account's balance |
| Platform | One configurable DAO profile per deployment: branding, vocabulary, project types and currency display |
| Execution | The Dao and Project contracts on an in-process fork of Kreivo, with the real Kreivo runtime |
| Recovery | Fresh development initialization; the fork and its records are saved beside PostgreSQL after every command and every account transaction that succeeds |

Compose, the preview's files and continuous integration run the API on a fork only:
nothing is submitted to live Kreivo, accounts get their balance directly, and
CI runs it on a pinned snapshot of Kreivo. Without `KREIVO_URL` the API
expects the removed wallet and provider services, which nothing here runs. [Running on Kreivo](https://github.com/digesta-project/digesta-backend-v2/issues/46)
tracks the rest. Both application contracts use ordinary ink storage; no custom
paging helper or onchain URL parser is used. Metadata and task ownership are
described in [architecture](architecture.md).

## Not delivered

- Real-chain submission, DAO-configured payment/governance assets, real assets,
  bank integration, DAO governance, tenant isolation, currency conversion or
  generic external payments. Bramp currently
  models deposits and withdrawal holds with operator confirmation.
- Formal dispute rulings, resolution payments, refunds or unfreezing. Private
  conversation access remains contractual; public arguments remain client/coordinator-only.
- Per-milestone delivery dates or time-extension requests. Current target dates
  are advisory and do not trigger penalties or payments.
- Live Kreivo: submissions that follow finality, recovery of an interrupted
  submission, and an onboarding account that admits members through a proxy.
- Password reset: pallet-pass has no recovery call, and the API keeps no seed.
- An established production recovery/retention policy.

## Release gates

The fork of Kreivo is the only execution engine. Controlled-host performance
acceptance and frontend deployment verification remain open. Development starts
with clean matching data; no historical migration is provided.

The `dependencies` job of continuous integration checks licences, sources and
advisories before a release. Its exceptions and the unresolved project-license
notice are in [supply-chain status](security/supply-chain.md).

The independent marketplace frontend's task-result/notification compatibility was
prepared in [PR 55](https://github.com/digesta-project/digesta-web/pull/55). Source review
is not evidence of a deployed browser cutover. The [preview guide](operations/digesta-backend-preview.md)
describes the running environment, on the removed services, and the files for
one on a fork; source changes do not deploy it.
