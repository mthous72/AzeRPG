# Security

Do not commit API keys, tokens, production data, private character cards, or user-uploaded files.

Users supply their own OpenRouter keys. Keys must remain on the user's device, stored with platform secure storage, and used only in memory for direct OpenRouter requests. Keys must never be sent anywhere but OpenRouter, stored in the campaign database, included in campaign exports, logs, crash reports, analytics, or screenshots.

Use Android Keystore-backed storage on Android, Keychain on iOS, and native credential vaults where available on desktop. Browser storage is lower security and must be disclosed clearly.

Provide explicit test-connection, replace-key, and delete-key actions. Redact authorization headers and key-shaped values. Report suspected vulnerabilities privately to the repository owner rather than opening a public issue.

Security-sensitive changes require tests covering key storage boundaries, request routing, input validation, secret redaction, and data isolation.
