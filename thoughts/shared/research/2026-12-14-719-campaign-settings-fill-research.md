# Research: #719 campaign settings page, Expand, Clear and Regenerate from cards

Date: 2026-12-14. Branch base: dev/epic-714 (has #715 to #718 and #729). All paths are under `client/`.

## The issue and epic

#719 (part of epic #714): use the same field widget on the settings page for Story and tone, World rules and Custom system instructions, plus a **Regenerate from cards** button. Decide the fate of **Randomize settings**. Content boundaries, house rules and engine rules get Clear only where it makes sense, and no Expand. Epic rules that bind this work: the generator never touches content boundaries, Explicit mode, Heat level or engine rules; never edits character cards; runs only on a tap; player-filled fields are never overwritten silently; uses the default provider and model; Simple mode unchanged. #720 (failure cases) and #721 (docs, playtest) come after, so this issue needs only the basic error path.

## Key finding: the settings page has no campaign and no cards

`lib/screens/campaign_settings_page.dart` edits the **default** prompt settings that new campaigns copy (`DefaultPromptSettingsStore`, plus `DefaultHouseRulesStore`, `DefaultEngineRulesStore`). It is opened from `lib/main.dart:_openCampaignSettings` (~line 244) with `defaults`, `houseRules`, `engineRules`, `models`, `providers`. There is no campaign id and no character cards. "Regenerate from cards" therefore needs a card source chosen on the page. The device already has one: `CharacterLibraryService.list()` (`lib/services/characters/character_library_service.dart`) returns `LibraryCharacter` with `.character.json` (the card JSON the creation page sends) and `.name`; exposed as `services.characterLibrary` (`app_services.dart:353`). Before a campaign exists the generator uses the device defaults: `services.campaignFillGenerator()` (`app_services.dart:245`) returns null in offline mode and is built without a campaign id.

## The generator (`lib/services/campaigns/campaign_fill_generator.dart`)

- `enum CampaignField`: title, premise, storyTone, worldRules, campaignType, relationshipStart, playStyle. **No custom-instructions field.**
- `suggest(field, cards:, fields:)` for one field; `fillEmpty(cards:, fields:)` targets every `CampaignField.values` entry that is blank (`campaignFieldHasPlayerText`); private `_generate` builds JSON context (`fields_to_write`, `cards`, `fields` cut at 4000 characters with `truncated_fields`), uses `_models.storyGenerator(campaignId)`, maps `InferenceException` through `task.explain`, parses with `readReplyObject`, and drops invalid, blank or out-of-`options` values. Empty `cards` is legal.
- The system prompt forbids content boundaries, explicit mode, heat and engine rules. Custom instructions are not mentioned.
- Adding an enum member naively would make `fillEmpty` on the new-campaign page request it, and `_hasFillTargets` there (`campaign_creation_page.dart:463`) iterates `CampaignField.values`; both must be scoped.

## The widgets

- `lib/screens/widgets/campaign_expandable_field.dart`: `CampaignExpandableField(controller, label, expand, id, enabled, minLines, maxLines)`. Keys `campaign-field-<id>`, `campaign-expand-<id>`, `campaign-clear-<id>`, `campaign-undo-<id>`. One undo step; late replies dropped via a request counter; text edited during Expand is kept with an error. No hint text, and Expand always shown (disabled when `expand == null`), so it needs `hintText` and `showExpand`.
- `lib/screens/widgets/campaign_fill_review.dart`: `CampaignFillReview` with `FillTextSuggestion` rows (keys `fill-suggestion-<id>`, `fill-regenerate-<id>`, `fill-clear-<id>`, `fill-accept`, `fill-discard`). Its intro says "Your own text is never replaced", wrong for a regenerate, and its type callbacks are `required`.
- `lib/screens/widgets/house_rules_field.dart`: `HouseRulesField` (key `house-rules`), also used by the creation page and a dialog. `engine_rules_editor.dart` already has `engine-rules-reset` ("Use the 5e rules") when rules are non-standard.

## How #718 wired the new-campaign page

`campaign_creation_page.dart`: nullable `fillGenerator`; `_expander(field)` returns null without a generator, else `(text) => generator.suggest(field, cards:, fields: _fillFields(override: {field: text}))`; `_expandable()` builds the widget; `_canFill` gates the button; `_fill()` captures `_fillGeneration`, awaits `fillEmpty`, drops the reply if the generation changed; suggestions live in separate controllers shown by `CampaignFillReview`; per-suggestion regenerate/clear use token maps; `_accept` copies a suggestion only into a still-empty field; failures use `_fillFailure`; `_disposeLater` disposes controllers. Button `FilledButton.tonal` key `campaign-fill-rest`, hidden with no generator. Tests (`test/campaign_creation_fill_test.dart`) use a real `CampaignFillGenerator` over `testRouter(keys, defaults:, httpClient: MockClient(...))` (`test/support/model_router.dart`, `fakes.dart`, `memory_database.dart`), decode `messages.last.content` (`fields_to_write`, `fields`, `cards`), and use `ensureVisible` + `pumpAndSettle` helpers. `test/campaign_fill_generator_test.dart` tests the generator alone.

## Settings tests that must keep passing

`test/campaign_settings_page_test.dart`, `campaign_settings_randomizer_test.dart` (taps `Randomize settings`, `Apply`, `Undo randomize`; uses `find.widgetWithText(TextField, 'Story and tone')`), `default_engine_rules_test.dart`, `campaign_settings_form_test.dart`. Labels must stay `Story and tone`, `World rules`, `Custom system instructions`, `Content boundaries`. `CampaignSettingsForm` owns the controllers, `isDirty`, `applyRandomized`/`undoRandomize` (story and world only), and the `edits` listenable used by `PopScope`.

## Randomize settings

Local, offline, seeded, deterministic (`CampaignSettingsRandomizer`, `RandomizeSettingsDialog`), reviewed in a dialog, needs no key or cards, respects content boundaries. A different tool from model fill and the only story/world suggestion offline builds get.

## Checks

`tools/check.ps1` at the repo root (run from `client/` as `pwsh -File ..\tools\check.ps1`) runs pub get, `dart format`, `flutter analyze` and `flutter test` with APPDATA/XDG_DATA_HOME stand-ins, under a machine-wide lock (`-NoWait` fails instead of waiting).
