# Custom OpenAI-compatible provider (local Ollama, LM Studio) (#447) Plan

Sixth child of epic #449 (play with free inference providers). Builds on #442 (ADR-014,
`InferenceClient`), #444 (per-provider keys in `SecureKeyStore`), #445 (Providers page) and #446
(provider and model per campaign and task, `ModelRouter`, the play screen's check before a turn).
Records ADR-014 decision 9.

## Research

- `InferenceProvider` is a plain description (id, name, base URL, key check, usage request,
  headers); `InferenceClient` always sent `Authorization: Bearer <key>` and threw `keyMissing` for
  an empty key, so a keyless local server could not be used.
- `ModelRouter._client` resolved OpenRouter, then the catalog; anything else was
  `unknownProvider`. `hasKey` / `providerName` fed the play screen's banner; `providerOptions`
  listed only providers with a key.
- Settings live in the database's settings table (`SettingsRepository`). Exports carry only the
  settings in `CampaignBundle.portableSettings`; an import drops any other key, so an older app
  ignores a new one without a format bump.
- `CatalogProvider.fromJson` and `tools/providers/refresh_catalog.py` accept any ID matching
  `^[a-z0-9][a-z0-9-]{0,63}$`; the source's local runtimes (`local-ollama`, ...) are filtered out.
- Android: the Flutter SDK's `dart:io` HTTP client (Flutter 3.50.2) has no cleartext check (the
  Flutter 2.0 "Insecure HTTP is not allowed by platform" check was removed); Android's network
  security config applies only to the platform's Java/Kotlin network stack. The app sends through
  `package:http`'s `IOClient` on `dart:io`.

## Decisions

1. **Definition.** `CustomProvider` (`lib/services/custom_providers.dart`): `id`, `name`,
   `baseUrl`, `needsKey`, `models` (model IDs, first = default). It becomes an
   `InferenceProvider` with `keyCheck: modelListOrTinyRequest`, `stream_options` usage, no cost,
   and `needsKey`.
2. **IDs.** `custom-` + the name slugged (`custom-ollama`), `-2`, `-3`... when taken by a custom,
   catalog or OpenRouter ID; at most 64 characters, matching `InferenceProvider.idPattern`. The
   catalog may not hold a `custom-` ID (`CatalogProvider.fromJson` and the refresh tool refuse
   it), so a future catalog refresh cannot collide. Edits keep the ID (campaigns point at it).
3. **Storage.** User data, not secrets: the settings table, key `custom_inference_providers`,
   value `{"providers": [...]}` (`CustomProviderStore`). No schema migration (a new settings key).
   A damaged entry (bad ID, URL, model ID, types) is dropped on read, never trusted. The key, when
   there is one, is in secure storage under `provider_api_key_<id>` (#444).
4. **Needs a key, tracked explicitly.** A "Needs a key" switch, off by default (local servers
   need none). Off: no key is kept (a saved one is deleted on save), the client reads no key and
   sends **no `Authorization` header**, and `ModelRouter.readiness` reports it ready, so #446's
   check does not block it. On: a key must be typed unless one is saved; a blank field keeps the
   saved key. The client never sends an empty `Bearer`.
5. **Base URL.** http or https, a host, no user info (key goes in the key field), no query or
   fragment, trailing slashes removed. Plain `http` to anything other than this device
   (`localhost`, `*.localhost`, `127.x.x.x`, `::1`) is **allowed with a warning** in the dialog
   and on the provider's tile ("Unencrypted http"): the key and the story travel unencrypted.
6. **Models.** Typed (one per line or comma-separated; printable ASCII, no spaces, as the
   catalog's model IDs) or read with **Get models from the server** (`GET /models`, with the
   typed key, else the saved one, else none), merged into the field. At least one is required to
   save, so a choice with no model always has a default. The picker lists saved models, then
   the live list's extra ones ("Your provider", no "Free" label).
7. **Key test.** `KeyCheck.modelListOrTinyRequest`: authenticated `GET /models`; 401/403 =
   rejected; any other non-success falls back to a one-token chat request with the first saved
   model. A keyless provider's test says "Server answered".
8. **Routing.** `ModelRouter` takes `customProviders` and `clientForCustom` (both optional, so
   older tests are unchanged); only `custom-` IDs are looked up there. `AppServices` wires
   `customProviders` and `clientForCustom` / `clientForDescription` (the shared HTTP client and
   timeouts).
9. **Removed provider.** Removing deletes the key first, then the definition (a key never
   outlives its provider). A campaign still naming it: `ModelRouter.readiness` returns
   `unknown`; the play screen shows "This campaign plays through a provider that is not on this
   device (custom-...)" with Providers / Choose another provider, and Send is disabled; the
   picker lists it as "(not on this device)". The turn itself throws `unknownProvider` before
   anything is sent (same for a needed-but-missing key: `keyMissing`).
10. **Export / backup.** `custom_inference_providers` joins `portableSettings`; it is written
    only when the device has custom providers, so other exports are byte-for-byte as before.
    **Format version unchanged (5)**: older apps ignore unknown settings. Import **adds** the
    providers whose IDs are not on the device and keeps the device's own unchanged (a LAN URL
    from another device must not overwrite this one's); damaged entries are skipped. The result
    lists the added names and the import message says keys are not exported. Keys are never
    exported.
11. **Android cleartext.** No network security config and no manifest change: release builds
    keep the platform default. The app's HTTP goes through `dart:io`, which does not apply
    Android's cleartext rule, so plain `http` to a LAN address works on Android with the same
    in-app warning. Allowing "private LAN" in a network security config is not possible anyway
    (it matches domains, not address ranges, so it would mean allowing all cleartext). On
    Android, a `localhost` URL shows a note: localhost is the phone; use the PC's network address
    and let the server listen on the network.
12. **Desktop** needs no change for http.
13. **Simple mode** unchanged (#446): no Providers page, so no custom providers UI; a campaign
    set to a custom provider in advanced mode gets the same banner when it cannot play.
14. **Not built:** #448 (rate-limit messages and a backup provider).

## Changes

- New: `lib/services/custom_providers.dart`, `lib/screens/widgets/custom_provider_widgets.dart`,
  `test/custom_providers_test.dart`, `test/custom_providers_page_test.dart`.
- `inference_provider.dart` (`needsKey`, `KeyCheck.modelListOrTinyRequest`),
  `inference_client.dart` (no key read / header when not needed, key-test fallback),
  `provider_catalog.dart` (`customIdPrefix` refused), `model_router.dart` (custom lookup,
  `readiness`, options, models), `app_services.dart` (`customProviders`, `clientForCustom`,
  `clientForDescription`), `providers_controller.dart` (save / remove / fetch / test custom),
  `providers_page.dart` (section), `conversation_page.dart` (unknown-provider banner),
  `provider_model_picker.dart` (labels), `campaign_bundle.dart` / `campaign_porter.dart`
  (export / merge on import), `resume_campaign_page.dart` (import message), `main.dart` (wiring).
- `tools/providers/refresh_catalog.py`: `custom-` IDs refused.
- Tests support: `test/support/model_router.dart` (`customProviders:`).
- Docs: ADR-014 decision 9, `portable-bundle.md`, `llm-orchestration.md`.

## Tests

- URL check (schemes, user info, query, blank, trailing slash), warning for LAN / remote http,
  none for localhost / 127.0.0.1 / [::1] / https.
- IDs: slug, numbering, length; catalog refuses `custom-`; bundled catalog has none.
- Store: round trip; damaged entries and repeated IDs dropped.
- Controller: add keyless, edit to keyed (key saved), turn key off (key deleted), remove (key
  deleted, other keys kept); refusals save nothing; same name gets distinct IDs; fetch models
  with no `Authorization` header, with a typed key, and nothing sent when a needed key is
  missing; keyless test.
- Key test: `/models` first; fallback to a one-token chat with the first model; 401/403
  rejected; missing needed key sends nothing.
- Play (real `AppServices`, fake HTTP): `http://localhost:11434/v1` plays a turn with no
  `Authorization` header, no key read, `stream_options` and no OpenRouter fields; default model
  is the first saved; a keyed custom provider sends only its key to its URL; needed-but-missing
  key and removed provider fail before anything is sent and save no turn.
- Picker lists: keyless custom offered, keyed only with a key; saved then live models.
- Export / import: providers carried (no keys); device's same-ID provider kept; export without
  custom providers has no such setting and leaves the device's alone; damaged entry skipped.
- Widgets (missed taps fatal): add Ollama (LAN warning then localhost, Get models, save), edit to
  need a key (refused until typed), Keep / Remove; saved LAN provider keeps its warning and
  tests "Server answered"; Android localhost note; play screen: keyless custom plays, removed
  custom shows the banner, Send disabled, Choose another provider fixes it.
- No test touches real secure storage or `%APPDATA%` (in-memory stores, `MemoryDatabase`).

## Deferred

- Longer timeouts for local models: the first request while Ollama loads a model can exceed the
  30 s response / 45 s turn-silence timeouts on a slow PC; retrying works once it is loaded.
- Per-provider usage-field quirks: a server that rejects `stream_options` would need a switch.
- Web build: CORS to local servers (out of scope, as for the epic).
- Sharing one key between custom providers, or importing keys.

## Manual test

1. Windows: install Ollama, `ollama pull llama3.2`; Ollama listens on `http://localhost:11434`.
2. AzeRPG: Tools > Advanced features on > Tools > Providers > **Add a custom provider**. Name
   `Ollama`, Base URL `http://localhost:11434/v1` (no warning), "Needs a key" off, **Get models
   from the server** (llama3.2 appears), Save. Open its tile > **Test connection**: "Server
   answered".
3. Campaign settings (or a campaign's Model button): Story turns provider = Ollama, model
   llama3.2. Save; play a turn. (The first turn may be slow while Ollama loads the model.)
4. Type `http://192.168.1.20:11434/v1` in the dialog: the plain-http warning shows.
5. Export the campaign; on a second profile/device import it: Ollama is added ("Custom
   providers added: Ollama").
6. Remove Ollama on the Providers page; reopen the campaign: the banner says its provider is not
   on this device and Send is disabled; Choose another provider > OpenRouter > Save: play works.
7. LM Studio: start its server (`http://localhost:1234/v1`), repeat step 2.
8. Android: use the PC's LAN address (`OLLAMA_HOST=0.0.0.0` on the PC); `localhost` shows the
   note that it means the phone.

## Verification

`pwsh -NoProfile -File tools/check.ps1` from the worktree root.
