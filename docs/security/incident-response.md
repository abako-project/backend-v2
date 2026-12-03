# Incident Response

This POC has no production incident organisation or automated response system. The local operator owns containment and evidence preservation.

If the derivation secret, the onboarding key or the API's host may be compromised, stop the affected local environment, restrict access to its secret/data directory and preserve relevant state and redacted diagnostics. Do not distribute raw logs or databases as incident reports.

Record the affected environment, revision, operation IDs, suspected exposure and containment actions. Investigate the source before restarting or creating a fresh coherent demo environment.

The derivation secret cannot be rotated: replacing it locks every account. With a stolen secret, a password together with it gives the account's device key; account migration is a separate future procedure.

Recovery and root-cause review must cover credentials, databases, build inputs and host access. Production severity levels, on-call ownership, notification duties and recovery exercises require a separate deployment decision.
