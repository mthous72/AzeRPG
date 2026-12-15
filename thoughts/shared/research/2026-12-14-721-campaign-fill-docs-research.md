# Research: #721 docs and real-model playtest for campaign fill (2026-12-14)

Branch: feat-721-campaign-fill-docs, based on dev/epic-714 (head c858be7, with #715-#720 merged). Issue #721 is a child of epic #714 and depends on the others.

## What shipped (the things to document)
- Generator: `client/lib/services/campaigns/campaign_fill_generator.dart`. `suggest` (Expand, one field), `fillEmpty` (Fill in the rest), `regenerate` (Regenerate from cards, ignores the targets' current text). Uses `ModelRouter.storyGenerator(campaignId)`: the campaign's (or device default) story provider and model. One automatic retry of a transient failure after 2 s.
- Fields: new campaign page = title, premise, story and tone, world rules, campaign type, relationship start, play style (`CampaignField.newCampaignFields`). Settings page = story and tone, world rules, custom instructions (`settingsFields`). Never touches content boundaries, Explicit mode, heat level, engine rules or cards.
- UI: `client/lib/screens/widgets/campaign_expandable_field.dart` (Expand, Clear, one-step Undo); `campaign_creation_page.dart` (`Fill in the rest`, review list with per-field Regenerate, `_canFill`); `campaign_settings_page.dart` (`Regenerate from cards`, Expand with showExpand false on custom instructions, "Regenerated settings applied. Save to keep them."); `widgets/campaign_fill_review.dart`.
- Failures (#720): `campaign_fill_failure.dart` builds one message; `CampaignFillException` kinds noProvider ("... is not set up for this campaign. Add a key under Tools > Providers, or choose another provider in the campaign settings."), refused ("... declined to write this. Try rewording your text, or choose another model."), unreadable ("The model's reply could not be read. Your text is kept. Try again, or choose another model."); transient: "<action>: <message>. Your text is kept. Tap again to retry."; 401/403 adds "Check the key under Tools > Providers." Offline mode: no generator, Expand disabled, Regenerate hidden.

## Where docs and help live
- README.md: `## Features` has bold group headings (Story and memory, Characters, Play styles and campaign types, Content limits, Providers and models, Your data, Look and accessibility) with bullets, issue numbers in parentheses, ADR links. Nothing mentions campaign setup, Randomize settings or the fill. A new group "Starting a campaign" (or bullets under Characters) fits.
- In-app help: there is no help page or help-text file. Help is inline: `hintText` (campaign_settings_page.dart L546-573), `helperText` on fields, `ErrorText`, Semantics labels, and per-feature constants such as `RelationshipStartChoice.playHelp`. So "in-app help" = short helper lines beside the controls. Expand's field has only a hint and Semantics label; Fill in the rest and Regenerate from cards have no explanatory text; Clear/Undo behaviour (one undo step, Clear after Expand) is only in a code comment (L149).
- `docs/operations/testing-strategy.md`: has "## Recall playtest" (env table, PowerShell run steps, free-model-with-backup example). The features playtest (2026-12-13) has only its file header. A short "Campaign fill playtest" section belongs here.
- `docs/product/user-journeys.md` may describe starting a campaign; check and add one line only if it lists the steps.

## Playtest harness facts
- `client/tool/playtest/features_playtest_test.dart` header: describes scenarios, request estimate (`_expectedRequests`, a pre-flight test asserting the scenario table adds up), env vars `AZERPG_PLAYTEST_KEY/MODEL/CONFIRM/OUT/BASE_URL/ONLY`, runs only by explicit path from `client/`, lives outside `test/` so `flutter test`, tools/check.ps1 and the pre-push hook skip it. Without CONFIRM=yes it prints the estimate and `markTestSkipped`.
- Pieces to reuse: `_Recorder` (http.BaseClient keeping each chat request's messages and reply text, never headers; it can rewrite a request body, as REASONING_FIELD does), `InMemorySecureKeyStore.writeProviderKey`, `buildInferenceClient(InferenceProvider.openRouter, ...)`, `redact(key)`, report written under `../thoughts/shared/playtests`, a `-raw.md` sibling for raw replies.
- The harness is OpenRouter-only. `recall_playtest_test.dart` supports `AZERPG_PLAYTEST_PROVIDER` (openrouter, anthropic/openai/xai, catalog IDs) and a backup provider, built with a full `ModelRouter` (L1015+). The documented backup key file `.azerpg-playtest-backup-key` is paired in docs with google-ai-studio, not confirmed as Agnes. So a second provider is out of scope for this harness; free vs paid is chosen by `AZERPG_PLAYTEST_MODEL` on OpenRouter (for example a `:free` model against the paid default).
- `CampaignFillGenerator` needs a `ModelRouter`, not `TaskModels`/`SingleClientModels` (SingleClientModels has no `storyGenerator`). `client/test/support/model_router.dart` has `testRouter(keys, defaults:, campaigns:, httpClient:)`, importable from tool/playtest as the existing playtests import `../../test/support/...`. Use it with the recorder as `httpClient` and default settings naming the OpenRouter model (`CampaignModelSettings(model: ...)`). Verify its signature when implementing.

## Context-limit question (PR #723)
- The generator sends each card through `relationshipSuggestMessage` (`characters/relationship_suggester.dart`): name, Description, Personality, Scenario and the first message only, each folded to one line and cut at `maxRelationshipSuggestFieldLength` = 1500 characters. Lorebook entries, alternate greetings, example dialogue, and everything past 1500 characters of a field never reach the model. The prompt's own `fields` are cut at 4000 with a `truncated_fields` note; the cards have no such note.
- So the expected misses: anything in a description past 1500 characters, all lorebook entries, all alternate greetings (the first is used). The playtest measures this with planted facts and a variant request that adds the missing text.

## Cost and key handling
- Key file: `C:\Users\Matthew Houston\.azerpg-playtest-key` (OpenRouter). Load into env for the run only, never print, Remove-Item Env:AZERPG_PLAYTEST_* afterwards. Memory notes: builds/agents may use playtest keys via env only.
- Request count is small (about 7, at most 10 with retries): a fill-in-the-rest call is one request regardless of field count.

## Verified gaps and risks
- GitHub: `gh issue view` fails on projects-classic GraphQL; use `gh api repos/mthous72/AzeRPG/issues/N`.
- No existing test covers a card with lorebook/alternate greetings through the generator.
- Reasoning models (every `:free` OpenRouter model) may need a larger output limit; the generator calls `client.generate` with the client's configured max output, so the playtest sets `maxOutputTokens` via an optional `AZERPG_PLAYTEST_MAX_OUTPUT`.
