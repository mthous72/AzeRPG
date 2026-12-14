# Plan: #719 campaign settings page, Expand, Clear and Regenerate from cards

Research: `thoughts/shared/research/2026-12-14-719-campaign-settings-fill-research.md`. Branch from `dev/epic-714`; PR base `dev/epic-714`. Paths are under `client/`.

## Behaviour

On the settings page (defaults for new campaigns):
- Story and tone, World rules and Custom system instructions use `CampaignExpandableField` (Expand, Clear, Undo).
- Content boundaries and House rules get Clear only, no Expand. Engine rules are unchanged (they already have "Use the 5e rules").
- A **Regenerate from cards** button: the player picks cards from the device character library, the generator suggests all three fields from them (ignoring current text), suggestions show in `CampaignFillReview`, and nothing changes until Accept. Accept replaces those fields, with a one-step Undo. Runs only on a tap.
- No generator (offline): Expand disabled, no Regenerate button.
- **Randomize settings** stays unchanged.

## Phase 1: generator supports custom instructions and scopes

Files: `lib/services/campaigns/campaign_fill_generator.dart`, `lib/screens/campaign_creation_page.dart`.
1. Append `customInstructions('custom_instructions')` to `CampaignField`.
2. Add `CampaignField.newCampaignFields` (title, premise, storyTone, worldRules, campaignType, relationshipStart, playStyle) and `CampaignField.settingsFields` (storyTone, worldRules, customInstructions).
3. `fillEmpty` gains `Iterable<CampaignField> scope = CampaignField.newCampaignFields` and iterates it instead of `CampaignField.values`; creation-page behaviour is unchanged.
4. New `regenerate({required targets, required cards, required fields})`: copies `fields`, removes the targets (the model writes from the cards, not old text), calls `_generate`; returns valid suggestions only.
5. System prompt: add "Custom instructions are short style and behaviour guidance for the narrator. They never override safety, content boundaries, explicit mode, heat level or engine rules." Keep the existing prohibitions.
6. `campaign_creation_page.dart`: `_hasFillTargets` iterates `CampaignField.newCampaignFields`; `_addSuggestions` switch gets a `customInstructions` case that does nothing.

## Phase 2: widgets

Files: `lib/screens/widgets/campaign_expandable_field.dart`, `campaign_fill_review.dart`, `house_rules_field.dart`.
1. `CampaignExpandableField`: add `String? hintText` and `bool showExpand = true` (false hides Expand; Clear and Undo stay). Existing keys unchanged.
2. `CampaignFillReview`: add `String intro` (default the current text); make the type-related callbacks optional with no-op defaults so the settings page passes only texts.
3. `HouseRulesField`: add `bool clearable = false`; when true show a `TextButton` key `house-rules-clear`, "Clear", that clears the controller.

## Phase 3: form support

File: `lib/services/settings/campaign_settings_form.dart`.
- `applyFill({storyTone, worldRules, customInstructions})` stores `_beforeFill` (all three current texts), writes the non-null values, clears `_beforeRandomize`, notifies. Add `canUndoFill` and `undoFill()`. `applyRandomized` clears `_beforeFill` so a stale undo cannot apply.

## Phase 4: settings page and wiring

Files: `lib/screens/campaign_settings_page.dart`, new `lib/screens/widgets/fill_cards_dialog.dart`, `lib/main.dart`.
1. Constructor: `CampaignFillGenerator? fillGenerator` and `CharacterLibraryService? library`; `main.dart` passes `services.campaignFillGenerator()` and `services.characterLibrary`.
2. Replace the three `TextField`s with `CampaignExpandableField` (ids `story-tone`, `world-rules`, `custom-instructions`; same labels and hints; maxLines 3, 4, 5). Content boundaries: `CampaignExpandableField(id: 'content-boundaries', showExpand: false)`. House rules: `HouseRulesField(clearable: true)`. Engine rules untouched.
3. `_expander(field)` is null without a generator, else `generator.suggest(field, cards: _cards, fields: _fields(override: {field: text}))`. `_fields()` sends only story tone, world rules and custom instructions. Content boundaries are never sent or written.
4. State: `_cards` (last picked; roles `user` / `npc`; a lone NPC is sent as `user`, as in #717), `_suggestions` (field to controller), `_filling`, `_fillMessage`, `_fillGeneration`, regenerate tokens (as #718).
5. Button **Regenerate from cards** (`FilledButton.tonal`, key `settings-regenerate`) in the same `Wrap` as Randomize settings; only with a generator and a library; disabled while running. Tap opens `FillCardsDialog` (lists `library.list()`; dropdowns "Player character" and "NPC (optional)"; empty library shows "No saved characters. Create one first." and confirm is disabled). On confirm, call `generator.regenerate(targets: settingsFields, ...)` under `_fillGeneration`; a reply after Discard, Accept or dispose is dropped. Empty result: "The model sent nothing that could be used. Try again." Errors reuse the #718 `_fillFailure` mapping ("Could not regenerate from cards").
6. Review: `CampaignFillReview` with intro "Nothing is applied until you press Accept. Accepting replaces the text in these fields. Clear a suggestion to keep what you have." Per-suggestion Regenerate uses `generator.suggest` with that field removed from `fields`; Clear drops the suggestion; Discard ends the review; Accept calls `_form.applyFill` with the remaining suggestions, ends the review and shows "Regenerated settings applied. Save to keep them." with Undo (`_form.undoFill`).
7. Dispose suggestion controllers with the page (post-frame where the widget still shows them).
8. Randomize settings button and its Undo are unchanged.

## Automated verification (from `client/`)

- `dart format --set-exit-if-changed lib test`
- `flutter analyze`
- `flutter test test/campaign_fill_generator_test.dart test/campaign_creation_fill_test.dart test/campaign_expandable_field_test.dart test/campaign_settings_page_test.dart test/campaign_settings_randomizer_test.dart test/campaign_settings_form_test.dart test/default_engine_rules_test.dart test/campaign_settings_fill_test.dart`
- Full gate: `pwsh -File ..\tools\check.ps1`

## Test list

New `test/campaign_settings_fill_test.dart` (real generator over `testRouter` + `MockClient`, library on `MemoryDatabase`, like `campaign_creation_fill_test.dart`), plus additions to existing files:
1. Expand on Story and tone, World rules and Custom system instructions sends that field's text, `fields_to_write` is that one key, the field is replaced, Undo restores, Clear empties.
2. Custom instructions reply key `custom_instructions` is used; keys for other fields in the reply are ignored.
3. Content boundaries: no Expand, Clear works, and the text never appears in any request or is written; House rules Clear empties; engine rules section unchanged.
4. No generator: Expand disabled, no Regenerate button.
5. Regenerate runs only after the dialog confirm (nothing on open or Save); the request carries the chosen cards (player `user`, NPC `npc`, lone NPC sent as `user`), `fields_to_write` is the three keys, and existing text is not sent.
6. Review: fields unchanged until Accept; Discard changes nothing; clearing one suggestion keeps that field; Accept replaces and Undo restores; a late reply after Discard is dropped.
7. Failures: provider error and bad JSON show a message, fields intact; empty library disables confirm.
8. Randomize settings unchanged (existing tests); applying fill clears the Randomize undo and the reverse.
9. Generator tests: `fillEmpty` default scope never requests `custom_instructions`; `fillEmpty(scope: settingsFields)` requests only the blank ones; `regenerate` omits targets from `fields` and still flags truncated fields; `suggest(customInstructions)`; prompt mentions custom instructions.
10. Widget tests: `showExpand: false` hides Expand; `hintText` shown; `HouseRulesField(clearable: true)` Clear; `CampaignFillReview` custom intro and no type block.
11. Form tests: `applyFill`, `undoFill`, `isDirty` after each.

## Decisions Made Autonomously

- Question: What happens to Randomize settings? Choice: keep it as is, next to the new Regenerate from cards button. Rationale: it is offline, seeded and deterministic, needs no key or cards, is already reviewed in a dialog and well tested; the model button is a different tool, and merging would drop offline support. Revisit: if two buttons confuse players, hide Randomize when a generator exists.
- Question: Where do cards come from on a page that has no campaign? Choice: a dialog picking a player and an optional NPC from the device character library. Rationale: the library is the only card source before a campaign exists and needs no new storage. Revisit: remember the last pick across sessions, or allow import from that dialog.
- Question: Does Regenerate keep or discard current text? Choice: it ignores current text when generating, and replaces fields only after an explicit Accept in the review, with Clear per suggestion and Undo after Accept. Rationale: "regenerate" means a new draft, and the review keeps any overwrite explicit, never silent. Revisit: default to filling only empty fields if replacing proves too risky.
- Question: How is custom instructions supported by the generator? Choice: append `customInstructions` to `CampaignField`, scope fills with `newCampaignFields` / `settingsFields`, add `regenerate` and one prompt sentence. Rationale: smallest change that leaves new-campaign page behaviour identical. Revisit: whether the new-campaign page should also offer custom instructions.
- Question: Which fields get Clear? Choice: content boundaries (with Undo) and house rules (plain Clear); engine rules keep their existing "Use the 5e rules" reset. Rationale: free text can be cleared, engine rules are structured toggles. Revisit: add Undo to house rules, or drop Clear on content boundaries if judged a safety risk.
- Question: Are content boundaries given to the model as context? Choice: no. Rationale: the epic says the generator never touches them, and it keeps the change small. Revisit: send them read-only so suggestions avoid conflicts, as the randomizer does.
- Question: Which cards does Expand use? Choice: the cards from the last Regenerate pick, else none. Rationale: Expand works from the text alone and must not force a picker. Revisit: show the chosen cards next to the buttons.
- Question: Offline behaviour? Choice: no generator means Expand disabled and Regenerate hidden. Rationale: matches the #718 pattern. Revisit: add an explanatory hint in #720.
