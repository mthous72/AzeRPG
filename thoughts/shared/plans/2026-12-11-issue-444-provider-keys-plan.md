# A saved key for each provider (#444) Plan

Third child of epic #449 (play with free inference providers). Builds on #442 (ADR-014,
`InferenceClient` with a `ProviderKeyReader`) and #443 (bundled catalog, provider IDs, setup
placeholders such as Cloudflare's `{account_id}`).

## Research

- `client/lib/services/secure_key_store.dart` had one key: `FlutterSecureKeyStore` stored the
  OpenRouter key at `openrouter_api_key` (`writeOpenRouterKey` / `readOpenRouterKey` /
  `deleteOpenRouterKey`, plus the `hasOpenRouterKey` extension from #434).
- Callers: `OpenRouterClient` (reader `keyStore.readOpenRouterKey`),
  `OpenRouterConnectionController` (settings page), `conversation_page.dart`, `main.dart`
  (`hasOpenRouterKey`), `AppServices.keyStore`.
- Test doubles: `FakeKeyStore` and `InMemorySecureKeyStore` in `test/support/fakes.dart`
  (`implements SecureKeyStore`), `_GatedKeyStore extends InMemorySecureKeyStore` overriding
  `readOpenRouterKey`.
- #389: on Windows `flutter_secure_storage` keeps every key in one DPAPI-encrypted
  `flutter_secure_storage.dat` in the app-support folder. `local_database_io.dart` moves that
  whole file with the database (`migrateLegacyKeys`) and refuses non-temp folders under
  `flutter test`. Adding more entries to the same storage does not change that file's handling.
- Under `flutter test` no platform plugin is registered; tests use
  `FlutterSecureStorage.setMockInitialValues` (in memory) or the fakes.

## Decisions

1. **The OpenRouter key keeps its storage name.** `openrouter` maps to `openrouter_api_key`,
   exactly as before, so an upgrade reads the saved key as it is. No copy-then-delete migration:
   nothing is moved, so nothing can be lost (#389).
2. **Storage names** (must never change): other providers' keys at `provider_api_key_<id>`,
   setup values as JSON at `provider_setup_<id>`. IDs must match
   `InferenceProvider.idPattern` (`^[a-z0-9][a-z0-9-]{0,63}$`, the catalog's ID rule, moved
   there from `provider_catalog.dart`), so an ID cannot reach another entry's name.
3. **Interface.** `SecureKeyStore` is now an abstract class with `writeProviderKey`,
   `readProviderKey`, `deleteProviderKey`, `providersWithKeys(ids)`, `writeProviderSetup`,
   `readProviderSetup`, and concrete `keyReaderFor(id)` and OpenRouter methods that call the
   provider methods with `openrouter`. The OpenRouter methods stay overridable, so existing
   callers, the settings page and the tests' gated store are unchanged. Test doubles now
   `extend` it.
4. **Listing without reading keys.** `providersWithKeys(ids)` uses `containsKey` for the IDs
   the caller names (the catalog's, later custom providers'), not `readAll`, so listing never
   brings key values into Dart. The caller knows which IDs it shows.
5. **Delete.** `deleteProviderKey(id)` removes that provider's key and its setup values (they
   belong to the key); other providers are untouched. Replacing a key is a plain write and keeps
   setup values.
6. **Setup values** are checked as `CatalogProvider.toInferenceProvider` checks them: names
   match `CatalogProvider.setupFieldPattern`, values (trimmed) match
   `CatalogProvider.setupValuePattern` (`[A-Za-z0-9_-]{1,128}`); both patterns are now public
   statics on `CatalogProvider` and the catalog uses them too. An empty map deletes them. A
   damaged stored entry reads as empty, so the provider asks for it again instead of trusting it.
7. **Keys never in errors.** A blank key throws `ArgumentError('An API key cannot be empty')`
   without the value (the old message included the blank value). The settings page still shows
   its own "Enter a non-empty OpenRouter key".
8. **A client reads only its provider's key.** `SecureKeyStore.keyReaderFor(id)` returns a
   reader bound to one ID. `AppServices.clientFor(provider)` builds an `InferenceClient` with
   `keyReaderFor(provider.id)`, the shared HTTP client and timeouts; OpenRouter returns the
   existing `openRouterClient` (configured base URL). `AppServices.clientForCatalog(provider)`
   reads the saved setup values only when the provider has setup fields, then calls
   `clientFor`. Nothing in the app calls them yet: #445/#446 will.
9. **ADR-014** gets decision 7 describing the above.

## Changes

- `client/lib/services/secure_key_store.dart`: per-provider store, storage names, validation.
- `client/lib/services/inference_provider.dart`: `InferenceProvider.idPattern`.
- `client/lib/services/provider_catalog.dart`: shared ID and setup patterns.
- `client/lib/services/app_services.dart`: `clientFor`, `clientForCatalog`.
- `client/test/support/fakes.dart`: `FakeKeyStore` and `InMemorySecureKeyStore` per provider;
  `InMemorySecureKeyStore.readIds` records which provider's key was read.
- New `client/test/provider_keys_test.dart`.
- `docs/decisions/ADR-014-multiple-inference-providers.md`: decision 7.

## Tests (`provider_keys_test.dart`)

- Two providers' keys side by side (storage names checked through the plugin mock), listing.
- Upgrade: storage seeded with only `openrouter_api_key` as an older version left it; it reads
  back, `hasOpenRouterKey` is true, and adding/removing another provider leaves it byte-equal.
- Replace; delete one leaves the others (and removes that provider's setup values).
- Setup values: trimmed, bad values/names refused, empty map deletes, damaged entries dropped.
- Bad provider IDs refused for write, read and `keyReaderFor`; nothing written.
- `clientFor(groq)` reads only `groq`'s key, only at request time, sends it only to Groq's
  base URL; OpenRouter gets `openRouterClient` and its key; no saved key sends nothing;
  `clientForCatalog(cloudflare)` needs the account ID and then sends to the account's URL.
- Logs: a direct turn through a Groq client, first rejected with a body quoting both keys, then
  answered; neither key appears in the error, the diagnostic records (turn events) or the
  database bytes.

No test touches real secure storage or `%APPDATA%`: the plugin mock or fakes only, and the
database through `useIsolatedAppStorage`.

## Deferred

- #445 Providers page (key entry per provider, Cloudflare account ID, `providersWithKeys`).
- #446 per-campaign/task provider choice (the first caller of `clientFor`).
- #447 custom providers (their IDs must match `idPattern`); #448 fallback.
- The OpenRouter settings page and `OpenRouterConnectionController` are unchanged.

## Verification

`pwsh -NoProfile -File tools/check.ps1` from the worktree root.

## Manual test

1. With a build from before this change, save an OpenRouter key and play a turn.
2. Install this build over it; open OpenRouter settings: the key shows as saved; play a turn.
3. Delete and re-save the key on the settings page; play a turn.
