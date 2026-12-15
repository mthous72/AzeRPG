# Research: #720 campaign fill failure cases (2026-12-14)

Issue #720 (epic #714, depends on #715): handle no key or provider, refusals, timeouts and network errors, and replies that are not JSON, for the generator and the Expand, Fill in the rest and Regenerate buttons. The player's text must survive every failure. Branch is based on `dev/epic-714` (#715 to #719 merged). All paths below are under `client/`.

## What the code does today

### Generator: `lib/services/campaigns/campaign_fill_generator.dart`
- `_generate` resolves `task = await _models.storyGenerator(campaignId)` OUTSIDE its try. A missing key is thrown later by `client.generate` as `InferenceException(code: provider_key_missing, message: '<Name> key is not configured')` (inference_client.dart ~L874). Unknown provider (`provider_unknown`) and missing setup value (`provider_setup_missing`) can throw from the router before sending. Nothing points to Tools > Providers.
- `client.generate` failures are wrapped: `on InferenceException -> throw await task.explain(error)` (adds free limits, context-too-long wording).
- Hard refusals (Anthropic, OpenAI, xAI only, `reportsRefusals`) arrive as `InferenceException(code: provider_refused)` with the turn wording "`<Provider> declined to write this reply. Try rewording your action, or choose another model.`" (`ProviderRequests.refused`, inference_client.dart ~L923). "Action" is wrong for a campaign field.
- Soft refusals (prose such as "I can't continue with this") fail `readReplyObject` with `FormatException`, so they read as bad JSON. `looksLikeRefusal` (lib/engine/src/refusal_check.dart, exported by engine.dart) exists, is used for turns only (direct_turn_provider.dart L424), and is deliberately narrow.
- Bad JSON: `readReplyObject` already recovers a fenced object or one surrounded by prose (`surrounding_text_removed`). It does not repair syntax (trailing commas). Not JSON at all throws `FormatException`. Valid object with invalid fields: invalid fields are dropped silently; `suggest` throws `FormatException('Invalid campaign suggestion ...')` when its one field is bad; `fillEmpty`/`regenerate` return a possibly empty map.
- Retry in the generator: none. `InferenceException.isTransient` exists (provider_unavailable, provider_timeout, provider_network, provider_disconnected) and is used by turns (#530), not here. Timeout messages: "`<Name> request timed out`", "`Unable to reach <Name>`".

### Expand field: `lib/screens/widgets/campaign_expandable_field.dart`
- `_expand` snapshots `before`, awaits the generator, and only writes on success. On any exception it never touches the controller (test 'errors preserve text' proves it). Error shown as `InputDecoration.errorText`: `InferenceException.message` raw, or the generic "Could not expand this field. Try again." for anything else (a `FormatException` included, so bad JSON and a soft refusal read the same). The Expand button is re-enabled in `finally`, so tapping again is the retry. A change made during the wait gives "The field changed while expanding. Try again." and keeps the text. Late replies are dropped by `_request`.
- Gap: raw provider text for key, refusal and transient errors; no Tools > Providers pointer; no distinction of bad reply vs refusal.

### New campaign page: `lib/screens/campaign_creation_page.dart`
- `_fillFailure(error)`: `FormatException` -> "The model sent a suggestion that could not be used. Try again."; else `describeFailure('Could not fill in the rest', error)` (user_messages.dart: `"<action>: <InferenceException.message>"`). Used by Fill (L494), Regenerate (L577), type regenerate (L624, L649). Shown through `_fillMessage` -> `ErrorText` (L1196). Suggestions and the form are untouched on failure (tests 'a provider failure shows a message and keeps the form', 'a failed regenerate keeps the suggestions'). Expand fields use `_expander` -> `generator.suggest` and the field widget's message.
- Gap: same wording gaps; no retry control (the button re-enables but the message does not say so).

### Settings page: `lib/screens/campaign_settings_page.dart`
- `_fillFailure` (L199): same pattern with 'Could not regenerate from cards'. `_fillMessage` shown at L514 (key `settings-fill-message`). `_regenerateFromCards` and `_regenerateSuggestion` keep fields.

### Other features' error surfacing (patterns to reuse)
- `playerMessage(error)` / `describeFailure(action, error, {hint})` in lib/services/user_messages.dart: only InferenceException, CampaignApiException and TurnStreamException messages are shown; other errors get `hint`.
- providers_controller.dart L447 turns `keyMissing` into "No key is saved. Paste a key, then test it." (the Providers screen itself).
- #699 turn refusals: direct_turn_provider.dart `_switchForRefusal`; wording to reuse: "declined to write this ... Try rewording ..., or choose another model."
- #694 (story replies with no JSON) asks to tell the player or recover with an object-only follow-up. For fill, one small object the player can regenerate, so recover-if-possible plus flag is enough.
- Tools > Providers: `_ToolsMenu` in lib/main.dart (Providers entry in both modes, #449).

### Tests
- Generator: test/campaign_fill_generator_test.dart uses `testRouter(keys, defaults:, campaigns:, httpClient: MockClient(...))` from test/support/model_router.dart, `InMemorySecureKeyStore`, a mutable `reply`. Existing: 'missing provider key fails before sending cards' (`throwsA(isA<InferenceException>())`), 'rejects unusable reply' (`throwsFormatException`).
- Page tests: campaign_creation_fill_test.dart and campaign_settings_fill_test.dart drive a MockClient with `status`/`rawReply`/`answer` variables; helpers `open`, `attach`, `fill`, `regenerate`, `field`, `textOf`, `suggestion`. Field widget: campaign_expandable_field_test.dart with Completer.
- Checks: `tools/check.ps1` runs (client/) `flutter pub get`, `dart format`, `flutter analyze`, `flutter test`, under a shared lock.

## Summary of gaps (the only things planned)
1. No key / provider: no pointer to Tools > Providers.
2. Refusal: hard refusal wording says "action"; soft refusal reported as unusable JSON; Expand shows generic text.
3. Timeout/network: message shown but no "text is kept, try again", no retry.
4. Bad JSON: surrounded-object recovery exists; message split in three places; nothing says text was kept.
5. Player text: already safe by construction; needs regression tests per failure kind.
