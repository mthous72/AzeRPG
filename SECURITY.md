# Security

Do not commit API keys, tokens, production data, private character cards, or user-uploaded files. Never put a player's key in build configuration.

Players bring their own keys ([ADR-007](docs/decisions/ADR-007-user-owned-openrouter-keys.md), [ADR-014](docs/decisions/ADR-014-multiple-inference-providers.md), [ADR-015](docs/decisions/ADR-015-built-in-paid-providers.md)). A player can save one key for each provider: OpenRouter, the free providers from the catalog, Anthropic, OpenAI and xAI, and custom OpenAI-compatible servers (a custom server may have no key). Read aloud adds two more: an ElevenLabs key, and an optional key for the player's own speech server (the Gemini voice uses the Google AI Studio key). Each key must:

- stay on the player's device, in the platform's encrypted secure storage, one entry per provider;
- be read only when a request is sent, and sent only to its own provider. There is no AzeRPG server to receive it;
- never go into the campaign database, campaign exports, backups, logs, crash reports, analytics or screenshots.

A custom server reached over plain http on another machine is allowed, with a warning that the key and the story then travel unencrypted.

The **Providers** page has save, replace, test and remove actions for each provider's key; ElevenLabs has no test there, and the speech server's key is entered in the read-aloud settings. Redact authorization headers and key-shaped values in anything logged or reported.

Report suspected vulnerabilities privately to the repository owner rather than opening a public issue.

Security-sensitive changes require tests covering key storage boundaries, request routing, input validation, secret redaction, and data isolation.
