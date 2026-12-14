# Research: #718 new campaign page, Expand, Clear and Fill in the rest

Branch `feat/718-new-campaign-fill`, based on `dev/epic-714` (head includes #715, #716, #717, #728, #730). All paths below are under `client/`.

## Issue and epic

- #718: wire the generator and field widget into the new campaign page. Expand and Clear on title, premise, story and tone, world rules. Page-level "Fill in the rest" fills only empty fields, shows editable suggestions (edit, regenerate, clear), saves nothing until accepted. Campaign type and relationship start shown together; adventure shows "relationship start does not apply"; a player-selected type survives a different model suggestion. Runs only on a button tap, never on Create. Widget tests for both type cases.
- Epic #714 decisions: never touch content boundaries, Explicit mode, Heat level, engine rules; never edit cards; fields the player filled are never overwritten by Fill in the rest; Expand builds on the player's text; uses the campaign's default provider and model; Simple mode unchanged.

## Existing pieces

- `lib/services/campaigns/campaign_fill_generator.dart`: `CampaignField` enum (title, premise, storyTone, worldRules, campaignType, relationshipStart, playStyle) with `key` and `options`. `CampaignFillGenerator(ModelRouter, {campaignId})`.
  - `suggest(field, {cards, fields})` returns one string, throws `FormatException` when invalid; wraps `InferenceException` via `task.explain`.
  - `fillEmpty({cards, fields})` targets every field whose text is blank (via `campaignFieldHasPlayerText`), except relationshipStart when the supplied campaignType is `adventure`; drops relationshipStart when the model picks adventure; skips invalid/missing values, so partial results are returned. Returns `{}` with no request when nothing is empty.
  - Only targets are read from the reply, so a model-proposed type for a non-empty (player-set) type field is ignored by the generator already.
  - `cards` are plain maps; a card with `role == 'user'` is the player, others are NPCs.
  - Uses `ModelRouter.storyGenerator(campaignId)`; null campaignId means device defaults.
- `lib/services/app_services.dart:245`: `AppServices.campaignFillGenerator({campaignId})`, null in offline mode (`directModels == null`). Not yet used anywhere in `lib/` outside tests.
- `lib/screens/widgets/campaign_expandable_field.dart`: `CampaignExpandableField(controller, label, expand: Future<String> Function(String)?, id, enabled, minLines, maxLines)`. Owns busy state, one undo step, error text. Keys: `campaign-field-<id>`, `campaign-expand-<id>`, `campaign-clear-<id>`, `campaign-undo-<id>`. Caller owns controller and persistence.
- `lib/screens/campaign_creation_page.dart` (803 lines): `_advanced()` builds the left page with plain `TextField`s for title and premise, then `CampaignTypeChoice` (only with `playStyles`; `allowRelationship: _characters.length == 2`), `RelationshipStartChoice` (only when type is relationship and two characters), `PlayStyleChoice`, `HouseRulesField`, engine rules and content limits tiles. Right page: character slots, greeting choice, Create. `_simple()` is the Advanced-off flow and must stay unchanged.
  - State: `_title`, `_premise`, `_houseRules` controllers; `_campaignType` defaults `adventure`, `_relationshipStart` defaults `uncertain`, `_playStyle` defaults `rules`. Defaults and player choices are indistinguishable today.
  - `_create` forces type adventure unless both user and npc characters are set; a lone NPC card is promoted to the sole (user) character (#717).
  - `_typed = Listenable.merge([_title, _premise, _houseRules])` and `_isDirty` drive the leave confirmation.
  - There are no story/tone or world rules fields on this page, and `CampaignStore.createCampaign` has no parameters for them.
- Story tone and world rules live in `CampaignPromptSettings` (`story_tone`, `world_rules` in the campaign row's `prompt_settings`; `lib/services/campaign_prompt_settings.dart`, engine schema at `lib/engine/src/models.dart:276`). The settings page (`campaign_settings_page.dart:291-300`) labels them "Story and tone" and "World rules" (maxLines 3 and 4). `LocalCampaignStore.createCampaign` seeds `prompt_settings` from `_defaults?.forNewCampaign()` (`local_campaign_store.dart:152-`), so creation is where new campaign text can be written without a second save.
- `CampaignStore.createCampaign` is implemented/overridden in 11 places: `lib/services/campaigns/local_campaign_store.dart`, `campaign_cards.dart` (`CampaignCopyStore`), `test/support/fakes.dart` (`FakeCampaignStore`), and test classes in `campaign_from_cards_test.dart`, `character_onboarding_test.dart`, `default_engine_rules_test.dart`, `engine_rules_test.dart`, `house_rules_test.dart`, `opening_greeting_choice_test.dart`, `relationship_start_test.dart`. Dart requires an override to accept every optional named parameter of the interface, so a new parameter means touching each.
- Wiring: `lib/main.dart:322` `_creationRoute` builds the page and already passes `services.directModels`-gated hooks (e.g. `storyModel`).

## Test patterns

- Page tests build `CampaignCreationPage` in a `MaterialApp`, set a tall view (`Size(1400, 2400)`), use `pumpAndSettle`, `ensureVisible` before taps (`test/campaign_from_cards_test.dart`). Characters come from `FakeCharacterStore` (`test/support/fakes.dart:586`) or a `LocalCampaignStore` over `MemoryDatabase` with a recording subclass, with `pickFile` for imports; Advanced-on tests set characters via `CharacterSetupPage` (see `character_onboarding_test.dart`, `one_character_campaign_test.dart`).
- Generator tests (`test/campaign_fill_generator_test.dart`) build a real `CampaignFillGenerator` with `testRouter(keys, defaults: ..., httpClient: MockClient(...))` from `test/support/model_router.dart`, `InMemorySecureKeyStore` and a mutable `reply` string; requests are captured to assert body content. The same technique works in page tests with no new fake class.
- Widget field tests: `test/campaign_expandable_field_test.dart`.

## Repo rules

- Quality gate `tools/check.ps1`: `flutter pub get`, `dart format --output=none --set-exit-if-changed .`, `flutter analyze`, `flutter test` (run with decoy APPDATA/XDG_DATA_HOME). Only one gate at a time per machine (lock). Never touch the main checkout; do not commit in this task.
- Narration prompts, keys, and real app data must not be touched by tests; page tests use `MemoryDatabase` and in-memory key stores.

## Gaps the plan must close

1. No story/tone and world rules inputs or persistence on the new campaign page.
2. Type, relationship start and play style carry defaults, so "player chose" needs explicit flags.
3. Single-character campaigns store adventure only, so a suggested relationship type must not be offered with fewer than two characters.
4. The suggestion review UI does not exist.
