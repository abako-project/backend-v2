# System Threat Model

This page summarizes the current system boundary.

Assets are the derivation secret, session keys and passwords' device keys in the API's memory, passkeys, login/session credentials, business state, simulated escrow, operation receipts and notification privacy.

The browser crosses the API's session/CSRF/CORS boundary. The API signs each command with the account's session key, which the chain limits to `Contracts.call`; the chain verifies every device's credential, and the contracts check permissions before committing state and events. The fork runs in the API's process, with no network interface.

Current controls include passwords derived into devices rather than stored, session keys limited to contract calls and ended after 15 minutes or a restart, per-account ordering, idempotency, session revocation, recipient filtering and private Compose networking. These controls do not make a compromised host or API harmless: the API holds every live session key and, while a request carries it, a password's device key.

The POC accepts host-memory exposure and has no live-chain execution, production TLS/workload identity, verified backup regime or key-management design. It must not hold real assets.

TASK-005 is independently verified for the local mock-backed POC. The end-to-end scenarios check the API's log, API responses and SSE for known secret markers. A key-management design is a prerequisite for real value, not for POC acceptance; see [secrets](secrets.md). These checks are evidence for their named scenarios, not a completed production assessment.
