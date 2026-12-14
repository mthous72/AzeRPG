---
date: 2026-12-14
topic: "Issue #561: manage the character library (delete, export a card)"
repository: mthous72/AzeRPG
branch: feat/issue-561-character-library
status: complete
---

# Research: Issue #561, manage the character library

Issue: https://github.com/mthous72/AzeRPG/issues/561 (GitHub issue, not Linear). Paths are under `client/`.

## Research question
Nothing deletes a library character and nothing exports one. Where do characters live, who references them, which lists show them, what is the import format (so an export can round-trip), and which save/share and confirm helpers exist?

## Where characters live
- The `characters` table of the local database (`LocalDatabaseApi`, `lib/services/local_database_api.dart`): `put/get/list` only, no per-row delete method. Rows are deleted only through `LocalChanges.deletedRows` in `applyChanges` (`:116-140`, used by `CampaignDeleter.changesFor`, `lib/services/campaigns/campaign_deleter.dart`).
- `CharacterRepository` (`lib/services/local_repositories.dart:3-27`) has `save` and `list` only. `LocalCampaignStore.saveCharacter` (`local_campaign_store.dart:259-278`) writes the row; a new id is `newLocalId()`.
- A stored character is a JSON map: `id, name, role (user|npc), description, aliases, goals, personality, mechanical?, extensions, provenance {source_format, source_name, imported_at, repair_status}`. `SavedCharacter` (`lib/services/characters/character_card.dart:143-162`) wraps it. A D&D sheet is `extensions.character_sheet` (`characterSheetOf`, `lib/engine/src/character_sheet.dart:243`); the lorebook is `extensions.character_book` or `extensions.markdown_locations` (`lorebookOf`).
- There is no "character library" screen. Library rows appear only through the pickers below.

## Who references a library character
- A campaign row stores ids only: `user_character_id`, `primary_npc_id`, `additional_npc_ids` (`additionalNpcIds`, `lib/services/engine_campaign.dart`).
- `CampaignCards.cardIn` (`lib/services/campaigns/campaign_cards.dart:60-64`) returns the campaign's own copy (`character_copies[<id>]`, #515) else the library row. A copy exists only after the player edited that character in that campaign, so most campaigns still read the library row.
- Readers that fail without the row: the turn engine, `CampaignCharactersService`, `CampaignCastService`, `NpcStateService`, `OutlineService`, `CardPlacesCopier.rowsFor` (`:63`), `LocalCampaignStore.createCampaign` (`:228`) and the porter. `CampaignPorter._bundle` throws "one of its characters is missing" when a used character has no library row, so a campaign using a deleted character could not be exported or backed up.
- A removed NPC keeps its engine state and any copy "in case they join again" (`CampaignCastService.remove`); it can only rejoin through the picker, which lists library rows.
- Engine state rows (`npc_states`, `mechanical_states`) are keyed by character id; nothing else points at the library row.
- Full backup adds library characters that no bundled campaign uses and restores each whose id is absent (`campaign_porter.dart` near `:340` and `:688-693`), so a backup is a recovery path for a deleted unused character.

## Why the list grows ("Keep both")
`ImportChoice.newCopy` ("Keep both", `campaign_porter.dart:18`) imports a bundled campaign as a new campaign and gives every character a new id (`:512-540`, `if (copy) newId = _newId()`). Each Keep both adds one library row per character, with the same name. Nothing removes them. Replace and Merge reuse or skip rows.

## Lists and pickers that show library characters
1. `CampaignCastPage._add` (`lib/screens/campaign_cast_page.dart:93-120`): a `SimpleDialog` of `CampaignCast.candidates`, built in `CampaignCastService.load` (`campaign_cast_service.dart:166-190`): library NPCs that are named, not already in the campaign, sorted by name. Advanced features only (simple mode imports a card instead, #436). This is the "NPC candidate list" in the issue. It has no search.
2. `LocalCampaignStore.listCampaigns` (`:84-100`) reads library names only to title campaigns (#547). Deleting an unused row cannot change that.
3. The campaign creation page and the setup page do not list the library: they import or create a character and save it.
4. No other caller shows library names (porter and `CardPlacesCopier` are internal).

## Import path and round-trip format
- `CharacterSetupPage` (`lib/screens/character_setup_page.dart:316-330, 456-470`) picks a file, `CharacterImportService.encode` (Base64 for PNG, text otherwise), then `CampaignStore.previewCharacter` -> `LocalCardParser.parseJson/parsePng/parseMarkdown` (`lib/services/card_import/local_card_parser.dart:89-180`), the editor, then `saveCharacter`.
- `parseJson` reads a flat object: `name|character_name|char_name`, `role|type|character_type`, `description|bio|backstory`, `aliases|nicknames`, `goals|motivations`, `personality|traits`, `mechanical|stats|system` (only `level, armor_class, hit_points_current, hit_points_maximum, speed, ability_scores` are kept, `:466-503`), and `data` (chara v2/v3 nesting). Every other top-level key becomes `extensions[key]` (`_knownKeys`, `:36-53`).
- Consequences for export: (a) write `extensions` flattened to the top level, or it re-imports as `extensions.extensions`; (b) leave out `id` and `provenance` (the importer makes both; a stray `id` would land in `extensions`); (c) an `extensions` key named `data` or a known key would be misread; imports never produce one, so the exporter drops such keys; (d) `character_sheet` and `character_book` survive because they are plain extension keys.
- PNG: `PngCardReader.read` (`lib/services/card_import/png_card_reader.dart:85-107`) looks for text chunks `ccv3` then `chara` (then any chunk), and `_cardJson` (`:283`) accepts raw JSON starting with `{` or Base64 of it. There is no PNG writer in `lib/`. `test/support/png_fixtures.dart` has a test-only `PngBuilder` (signature, chunks, `getCrc32`, `ZLibEncoder` from `package:archive`, already a dependency). Card tools expect `chara` = Base64 JSON.
- Name clash rules on attach: `CharacterImportService.nameTaken`, `CastNameClash`.

## File save and share helpers
- `saveFile(fileName, bytes, dialogTitle:, save:)` and `fileNameFor(title, extension:)` in `lib/screens/widgets/save_file.dart` (platform save dialog via `FilePicker.platform.saveFile`, injectable `SaveBundle` for tests; false when cancelled). `fileNameFor` falls back to the word "campaign" for an empty slug and defaults to the campaign extension.
- Callers to mirror: `exportStory` (same file; returns the message to show, or null on cancel), `backUpEverything` (`lib/screens/widgets/backup_restore.dart`), `ResumeCampaignPage` export and delete (`resume_campaign_page.dart:353-380`); `main.dart` passes `saveBundle`/`pickBundle` down for tests.
- Messages: `context.showMessage` (`lib/screens/widgets/messages.dart`), `describeFailure` (`lib/services/user_messages.dart`).
- No share-sheet package (`share_plus`) is in `pubspec.yaml`; save-to-file is the one helper.

## Shared UI pieces
- `confirm(context, title:, message:, confirmLabel:, cancelLabel:, confirmKey:, filledConfirm:)` in `lib/screens/widgets/confirm_dialog.dart` (#581). Used by `CampaignCastPage._remove`.
- `SearchablePickerDialog<T>` / `PickerDialogFrame` in `lib/screens/widgets/picker_dialog.dart` (#581, #706): search field, lazy list, Cancel. Strings are model-specific: the field label is hard-coded `Search models` and the empty text `No models match the search.` (`:68, :84`). Used by `ModelPickerDialog` and `ProviderModelPicker`. Reusing it for characters needs those two strings parameterised (defaults keep the model wording).
- `OpenBook.pages(title:, left:, right:, actions:)` is the page shell (`campaign_cast_page.dart:236`).
- The Tools menu (`lib/main.dart:515-531`, `_ToolsMenu`) holds Providers, Back up, Restore, Crash reports (advanced), Turn events (advanced), Credits.

## Safety copies and settings keys
- `SafetyCopies` (#562) covers campaigns (delete, restore, replace) only. Character rows are not campaign data.
- `lib/services/campaign_setting_keys.dart` is not relevant: library characters have no per-campaign setting keys.

## Existing tests to extend or model on
- `test/campaign_cast_test.dart` (campaigns and NPC rows via `support/campaign_rows.dart`, `support/memory_database.dart`; candidate tap near `:916`; keys `cast-candidate-<id>`).
- `test/character_card_import_test.dart`, `test/local_card_parser_test.dart`, `test/png_card_reader_test.dart`, `test/support/png_fixtures.dart`.
- `test/full_backup_test.dart` (backup characters), `test/main_menu_test.dart` (Tools entries), `test/story_export_test.dart` (save helper with injected `SaveBundle`), `test/model_picker_test.dart` and `test/provider_model_picker_test.dart` (picker wording must not change), `test/campaign_cards_test.dart`.

## Facts that shape the plan
- Delete must refuse a character any campaign still references: the porter fails without the row, and a campaign without a copy reads the row.
- A new library screen is needed: the only existing list is the advanced-only Add NPC dialog.
