# Plan: #718 new campaign page, Expand, Clear and Fill in the rest

Research: `thoughts/shared/research/2026-12-14-718-new-campaign-fill-research.md`. Paths are under `client/` unless noted. Base: `dev/epic-714`; PR targets `dev/epic-714`. Simple mode (`_simple()`) is not changed.

## Phase 1: Carry story and tone and world rules through creation

Files:
- `lib/services/campaigns/campaign_store.dart`: add `String storyTone = ''` and `String worldRules = ''` to `createCampaign`, documented as the opening prompt-settings text.
- `lib/services/campaigns/local_campaign_store.dart`: after `_defaults?.forNewCampaign()`, when either value is non-blank, write `prompt_settings = {...(promptSettings ?? const CampaignPromptSettings().toJson()), 'story_tone': trimmed, 'world_rules': trimmed}` (only non-blank keys override; blank keeps the default's value). Import `campaign_prompt_settings.dart` if not present.
- `lib/services/campaigns/campaign_cards.dart` (`CampaignCopyStore`): forward both params.
- Every override gets the two new optional params (forwarded where it records or calls super): `test/support/fakes.dart`, `test/campaign_from_cards_test.dart`, `test/character_onboarding_test.dart`, `test/default_engine_rules_test.dart`, `test/engine_rules_test.dart`, `test/house_rules_test.dart`, `test/opening_greeting_choice_test.dart`, `test/relationship_start_test.dart`. Find any missed with `flutter analyze`.

Verification: `flutter analyze` clean; `flutter test test/campaign_stores_test.dart test/campaign_from_cards_test.dart` (run from `client/`).

## Phase 2: Fields, Expand and Clear on the page

File: `lib/screens/campaign_creation_page.dart` (`_advanced()` only).
- New optional param `final CampaignFillGenerator? fillGenerator;` (null in offline mode: no Expand, no Fill button; Clear still shows).
- New controllers `_storyTone`, `_worldRules`; add to `_typed`, `_isDirty` and `dispose`.
- Replace the title and premise `TextField`s with `CampaignExpandableField` (ids `title`, `premise`, `story-tone`, `world-rules`; labels "Campaign title", "Premise", "Story and tone", "World rules"; story tone and world rules shown only when `widget.playStyles`, matching the other advanced fields). Existing label text stays so label-based finders still work.
- `expand` callback: `fillGenerator == null ? null : (text) => generator.suggest(field, cards: _fillCards(), fields: _fillFields(override: {field: text}))`.
- Helpers:
  - `_fillCards()`: user card as `role: 'user'`, npc card as `role: 'npc'`; a lone NPC is sent as `role: 'user'` (it is promoted on Create, #717). Uses each `SavedCharacter.json`.
  - `_fillFields()`: current text of the four text fields; `campaignType` is included only when `_typeChosen`, otherwise forced to `adventure` when fewer than two characters are set or `!widget.playStyles` (so relationship and its start are never requested), else omitted; `relationshipStart` included only when `_startChosen`; `playStyle` always included with the current value (play style is outside #718's list, so the generator never asks for it).
- New flags `_typeChosen`, `_startChosen`, set in the existing `onChanged` callbacks of `CampaignTypeChoice` and `RelationshipStartChoice`.
- `_create` additionally passes `storyTone: _storyTone.text.trim()`, `worldRules: _worldRules.text.trim()`. `_create` never calls the generator.
- `lib/main.dart` `_creationRoute`: pass `fillGenerator: services.campaignFillGenerator()`.

Verification: `dart format .`; `flutter analyze`; `flutter test test/campaign_creation_page_fill_test.dart` after Phase 4 lands; existing creation-page tests run in Phase 5.

## Phase 3: Fill in the rest and the suggestion review

File: `lib/screens/campaign_creation_page.dart` (new private widget `_FillReview` may live in `lib/screens/widgets/campaign_fill_review.dart`).
- Button `FilledButton.tonal` key `campaign-fill-rest`, label "Fill in the rest", under the type/title block on the left page. Enabled when `fillGenerator != null`, not `_saving`, not `_filling`, and at least one character is set. Shows a progress indicator while running. Tapping it is the only trigger; `_create` does not call it.
- `_fill()`: snapshot `_fillFields()`; call `fillGenerator.fillEmpty(cards, fields)`; on return, if the page is unmounted or the review was cleared, drop. Errors show through the existing `_error`/`ErrorText` style as an inline message above the review (`describeFailure`-style text; `InferenceException.message` when available); no partial state is lost. Empty result: message "Nothing to fill in. Every field has text."
- Suggestions live in `Map<CampaignField, TextEditingController> _suggestions` plus `String? _suggestedType`, `String? _suggestedStart`; nothing touches the form controllers, `_campaignType` or `_relationshipStart` until Accept. Nothing is persisted at any point before Create.
- Review panel key `campaign-fill-review`, only when any suggestion exists:
  - For each text field (title, premise, story tone, world rules) with a suggestion: an editable `TextField` (key `fill-suggestion-<id>`), a Regenerate button (`fill-regenerate-<id>`, calls `suggest` for that field with the current `_fillFields()` and replaces the text) and a Clear button (`fill-clear-<id>`, removes that suggestion).
  - A single "Campaign type and relationship start" block (key `fill-type-start`) shows the suggested type and start together: relationship shows "Relationship, starting: <band label>" with `RelationshipStartChoice`-style edit via a `CampaignTypeChoice` and `RelationshipStartChoice` bound to the suggestion; adventure shows the type and the text "Relationship start does not apply to an adventure." (key `fill-start-na`). Regenerate (`fill-regenerate-type`) calls `suggest(campaignType)` then, for relationship, `suggest(relationshipStart)`; a failed or invalid start keeps the previous start. Clear (`fill-clear-type`) removes both. Editing the type to adventure drops the start suggestion; to relationship with none, defaults to `uncertain`.
  - The type block is only suggested when `!_typeChosen`; if the player chose a type, the model's suggestion is never shown or applied (generator ignores it; the page also filters it). A relationship suggestion is dropped when fewer than two characters are set.
  - Buttons: Accept (`fill-accept`) and Discard (`fill-discard`).
- Accept: for each remaining suggestion, write it only if the target is still empty (text field blank, or type/start not chosen); otherwise skip it. Accepting a type sets `_campaignType`, sets `_playStyle = narrative` for relationship (same coupling as the existing type `onChanged`), and sets `_relationshipStart`; it does not set `_typeChosen`/`_startChosen` (accepted values are still model output, but they are now filled, so a later Fill in the rest treats the type as text-present: see Decisions). Then clear the review. Create after Accept saves them like typed values.
- Discard clears all suggestions. Disposing the page disposes suggestion controllers.
- A stale response (field edited, review discarded, page rebuilt) uses a request counter like `CampaignExpandableField`.
- Accessibility: buttons get `Semantics` labels via visible text; use `StorybookSpacing` for padding.

Verification: `dart format .`; `flutter analyze`.

## Phase 4: Widget tests

New file `test/campaign_creation_fill_test.dart` using the real `CampaignFillGenerator` with `testRouter` plus `MockClient` (as in `test/campaign_fill_generator_test.dart`), a `LocalCampaignStore`/recording store on `MemoryDatabase` with saved characters (pattern in `test/one_character_campaign_test.dart` and `campaign_from_cards_test.dart`), tall view, `pumpAndSettle`. Tests:
1. Expand on title, premise, story and tone, and world rules calls the generator with that field's text and writes the result; Clear empties each; Undo restores.
2. Fill in the rest with one character fills only empty fields; request body contains the player's text and omits nothing the player typed; fields the player filled are untouched.
3. Suggestions are not applied before Accept: form controllers unchanged, store has no created campaign; Accept applies; Discard leaves the form unchanged.
4. Edit, regenerate and clear on a text suggestion (request count, replaced text, removed suggestion).
5. Adventure case: model suggests adventure; review shows type and the "does not apply" text together, no start choice, Accept leaves `_relationshipStart` at default, Create stores `adventure` and `uncertain`.
6. Relationship case: two characters, model suggests relationship and `wary`; review shows both together; Accept sets type, start and Narrative; Create passes `relationship` and `wary` plus the filled story tone and world rules.
7. Player-selected type preserved: player taps Adventure explicitly (or Relationship with two characters), the model replies with the other type; the review has no type block, `_campaignType` unchanged after Accept, and the request lists no `campaign_type` field to write.
8. Single character: a relationship suggestion is never shown; the generator is asked with campaign type fixed to adventure (no `relationship_start` in `fields_to_write`).
9. Create never calls the generator (request count zero after Create with empty fields).
10. Offline (`fillGenerator == null`): no Fill button, no Expand; Clear works.
11. Provider failure: shows an error, the form and any existing suggestions stay; partial reply (one invalid field) shows the valid ones.
12. Store test (`test/campaign_stores_test.dart`): `createCampaign(storyTone, worldRules)` stores them in `prompt_settings`, keeps default model settings, and blank values store the defaults only.
13. Leave check: typing in story tone or world rules makes the page dirty (back asks to discard).

Verification: `flutter test test/campaign_creation_fill_test.dart test/campaign_stores_test.dart`.

## Phase 5: Regression and the gate

- Run the creation-page suites that may be affected by the new TextFields and widget swap: `flutter test test/campaign_from_cards_test.dart test/character_onboarding_test.dart test/one_character_campaign_test.dart test/house_rules_test.dart test/engine_rules_test.dart test/content_limits_test.dart test/default_engine_rules_test.dart test/explicit_mode_test.dart test/cards_context_note_test.dart test/relationship_start_test.dart test/opening_greeting_choice_test.dart`. Fix finders that relied on `find.byType(TextField)` indexes by key or label; do not change production behaviour to satisfy a test.
- Full gate from the repo root: `pwsh tools/check.ps1` (runs `flutter pub get`, `dart format --output=none --set-exit-if-changed .`, `flutter analyze`, `flutter test` in `client/`). Or from `client/`: `dart format --output=none --set-exit-if-changed .`, `flutter analyze`, `flutter test`.
- No commit in this task; leave the tree for review. PR base `dev/epic-714`.

## Decisions Made Autonomously

- Question: Where do story and tone and world rules get stored when the page has no such fields today? Choice: add two optional named parameters `storyTone` and `worldRules` to `CampaignStore.createCampaign`, written into `prompt_settings` over the default settings; update all 11 implementations and test overrides. Rationale: one atomic write at Create, no second save path, and they land where the settings page and turns already read them. Revisit: if the interface change is judged too wide, a post-create settings write through a small service could replace it.
- Question: How is "player-selected type" told apart from the default, which is adventure? Choice: `_typeChosen` and `_startChosen` flags set only in the existing choice `onChanged`; untouched values count as empty. Rationale: the generator treats any non-empty field as the player's, and the default must not block a suggestion. Revisit: if a pre-chosen default type should ever block suggestions.
- Question: What does a model suggestion of relationship do with fewer than two characters? Choice: the page passes `campaignType: adventure` to the generator (so no type or start is requested) and also filters any relationship suggestion. Rationale: `_create` stores adventure unless both characters exist (#717/#729), so a relationship suggestion would mislead. Revisit: if single-character relationships are later supported.
- Question: Does Fill in the rest suggest play style? Choice: no; the page sends the current play style as filled so the generator never targets it. Rationale: #718 lists title, premise, story and tone, world rules, type and start; play style stays the player's. Revisit: if the epic wants play style filled too (generator already supports it).
- Question: What does Accept mean for "saves nothing until accepted"? Choice: Accept copies suggestions into the form only; nothing is persisted until the normal Create, and a field the player filled while the review was open is not overwritten. Rationale: matches epic decision that player text is never overwritten and Create remains the single save. Revisit: if Accept should create a draft campaign.
- Question: After Accept, is an accepted type treated as player-chosen? Choice: no; accepted values fill the form but flags stay false, so Expand/Fill treat them as editable content and the player's later tap on the type control sets the flag. Rationale: avoids hiding that a value came from the model while still never overwriting non-empty text fields. Revisit: if later Fill runs should freeze an accepted type.
- Question: Enable Fill in the rest with no characters? Choice: require at least one character; Expand needs only a generator. Rationale: the epic is about filling from cards; an empty request would invent unrelated content. Revisit: if players want a blank-slate fill.
- Question: Offline mode and Simple mode? Choice: with no generator the page shows no Expand or Fill; Simple mode is untouched. Rationale: epic decision and `directModels` gating. Revisit: with the #720 failure-case work for missing keys.
- Question: Test strategy for model replies? Choice: real `CampaignFillGenerator` over `testRouter` and `MockClient`, not a fake class. Rationale: exercises the prompt's `fields_to_write` and the generator's filtering, so type-preservation tests are meaningful. Revisit: if the page later takes an interface for easier faking.
