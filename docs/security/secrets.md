# Secrets Policy

The API's private runtime inputs are the derivation secret, which every password's device key is derived with (see the [API](../../services/api/README.md)), and the bootstrap administrator password. It keeps the key that registers and funds accounts on the fork beside its data (see the [chain provider](../../crates/chain-provider/README.md)). It stores no password hash and no seed: a device key exists in memory while a request carries the password, and a session key, limited to contract calls, for the session's 15 minutes. Browsers receive none of these values.

Generate the secrets as [infra/README.md](../../infra/README.md) shows, without printing their contents. Keep them outside the repository/build context. Compose mounts only the files the API needs.

Do not replace the derivation secret of an existing environment: no password would derive its account's device again, and pallet-pass has no recovery call. The secret cannot be rotated. A reviewed key-management and recovery design is required before real value is held; this POC does not satisfy that production requirement.

Never put secrets in logs, issues, commits, browser configuration or chat. Full process/host compromise can expose or use POC keys. No real assets are allowed; see [incident response](incident-response.md).
