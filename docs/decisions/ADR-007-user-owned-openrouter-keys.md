# ADR-007: User-Owned OpenRouter Keys

## Status

Accepted

## Decision

AzeRPG uses a bring-your-own-key model. Every user supplies their own OpenRouter API key. The key is stored locally using platform secure storage and is used for direct OpenRouter requests from the client.

The key is never transmitted to or stored by the AzeRPG backend.

## Storage

- Android: Android Keystore-backed secure storage.
- iOS: Keychain-backed secure storage.
- Desktop: native credential vault where available.
- Web: encrypted browser storage with an explicit lower-security warning.

Flutter implementation should use a secure-storage abstraction rather than direct platform calls throughout the UI.

## Request behavior

The client retrieves the key only at request time, constructs the authorization header in memory, sends the request to OpenRouter, and avoids retaining or logging the plaintext value.

The backend receives campaign state, generation results, and non-secret usage metadata, but never the key or authorization header.

## Consequences

- The app must provide key entry, validation, test connection, replacement, and deletion.
- Offline saved campaigns remain usable for reading without a key.
- Generation is unavailable when no valid key is configured.
- Browser clients cannot claim the same protection as hardware-backed native storage.
- Provider integrations must be mockable without real credentials.

## Amendment: the engine runs on the device (2026-12-09)

The web build's `backend` mode sends the stored key with each turn request, used for that request only and never stored. It is the only path that does, and the Android and desktop apps drop that mode. See [ADR-009](ADR-009-engine-on-device.md).
