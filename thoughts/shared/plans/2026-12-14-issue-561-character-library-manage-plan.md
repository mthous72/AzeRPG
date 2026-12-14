---
date: 2026-12-14
issue: "#561 feat: manage the character library: delete a character, export one as a card"
branch: feat/issue-561-character-library
research: thoughts/shared/research/2026-12-14-issue-561-character-library-manage-research.md
status: ready
---

# Manage the character library (#561) Implementation Plan

Issue: https://github.com/mthous72/AzeRPG/issues/561 (GitHub issue, not Linear). Paths are under `client/` (`lib/`, `test/`).

## Overview
Add a **Characters** page under Tools (both modes) that lists the device's saved characters with search, deletes one that no campaign uses, and exports any one as a JSON or PNG card. The Add NPC picker gets search so a long candidate list is usable. Done when a deleted character no longer appears in the pickers, and an exported card imports back unchanged.

## Current state
- Characters are rows of the `characters` table. Nothing deletes one and no per-row delete method exists (only `LocalChanges.deletedRows`). Campaigns store ids; `CampaignCards.cardIn` reads a campaign's copy else the library row (see the research doc).
- "Keep both" imports give every character a new id, so same-name rows pile up.
- The only list is `CampaignCastPage._add`, a plain `SimpleDialog` with no search, Advanced only.
- `LocalCardParser.parseJson` reads a flat card and files unknown top-level keys under `extensions`; `PngCardReader` reads `chara`/`ccv3` text chunks; there is no PNG writer.

## Phase 1: Library service and card export
New `lib/services/characters/character_library_service.dart`, `CharacterLibraryService(LocalDatabaseApi)`:
- `Future<List<LibraryCharacter>> list()`: every `characters` row sorted by lower-case name then id, each with `usedBy` (titles of campaigns that reference it through `user_character_id`, `primary_npc_id` or `additionalNpcIds`). Unnamed rows stay listed, shown as "Unnamed character".
- `Future<void> delete(String id)`: re-reads the campaigns inside the call; throws `CharacterInUse(titles)` (message-bearing, like `CastException`) when any references it; else `applyChanges(LocalChanges(deletedRows: [(table: 'characters', id: id)]))`. A missing row is a no-op.
- `static Map<String, dynamic> cardJson(Map<String, dynamic> character)` (pure): `name, role, description, aliases, goals, personality, mechanical` (when present) and every `extensions` entry spread at the top level; `id` and `provenance` left out; an extension key that is a known importer key or `data` is skipped. Plus `cardJsonBytes` (pretty-printed UTF-8).
- New `lib/services/characters/character_card_png.dart`: `Uint8List cardPng(Map<String, dynamic> cardJson)` builds a small PNG (flat parchment-colour 320x480 RGB image, `package:archive` `ZLibEncoder` and `getCrc32`, as `test/support/png_fixtures.dart` does) with a `tEXt` chunk `chara` holding Base64 of the JSON.
- Export file name: `fileNameFor(name, extension: '.json' | '.png', fallback: 'character')` (add the optional `fallback`, default `campaign`, to `lib/screens/widgets/save_file.dart`).
- `AppServices.characterLibrary` getter in `lib/services/app_services.dart`.

## Phase 2: Characters page and Tools entry
- New `lib/screens/character_library_page.dart` on `OpenBook.pages` (title "Characters"): a search field, then tiles (name, role label, one-line description, "In use: <campaign titles>" when used), each with an Export menu ("Export as JSON", "Export as PNG card") and a Delete icon button. Delete is disabled, with the in-use sentence as tooltip, when the character is used. Empty state: "No saved characters yet."
- Delete asks with the shared `confirm` (#581): title "Delete <name>?", message "This removes the character from this device. A full backup made earlier still has it." On confirm call `delete`; on `CharacterInUse` show its message; reload.
- Export uses `saveFile(..., dialogTitle: 'Export character', save: widget.saveFile)` and shows "Exported <name>." with `context.showMessage`; a cancelled save shows nothing; a failure shows `describeFailure`.
- `lib/main.dart`: add ("Characters", opens the page) after Providers in the shared entries, so it is in both the advanced and simple lists; pass `saveBundle` through as the other Tools actions do.
- Update `test/main_menu_test.dart` for the new Tools entry.

## Phase 3: Search in the Add NPC picker
- `lib/screens/widgets/picker_dialog.dart`: add optional `searchLabel` (default `Search models`) and `noMatchesText` (default `No models match the search.`) to `PickerDialogFrame` and `SearchablePickerDialog`; the model pickers are unchanged.
- `CampaignCastPage._add`: replace the `SimpleDialog` with `SearchablePickerDialog<SavedCharacter>` (case-insensitive name match) with a leading "Create a new NPC" row (key `cast-new`); tiles keep key `cast-candidate-<id>`; note "Saved NPCs not already in this campaign."
- The picker reads the library fresh in `CampaignCastService.load`, so a deleted row never appears; there is no cache to clear.

## Phase 4: Tests
- `test/character_library_service_test.dart`: list order and `usedBy`; delete removes an unused row; delete refuses a character used as player, primary NPC or other NPC (row kept, message names the campaign); a campaign with its own copy still blocks; an NPC removed from the campaign does not block; delete of a missing id is a no-op; `CampaignCastService.load` candidates no longer include the deleted character (done-when 1).
- `test/character_card_export_test.dart` (round trip, done-when 2), for a rich character (description, aliases, goals, personality, `mechanical` with ability scores, `extensions.character_sheet`, `extensions.character_book`, an unknown extension, a non-ASCII name):
  - JSON: `cardJson` -> `jsonEncode` -> `LocalCardParser.parseJson` gives the original character apart from `id` and `provenance`, with no diagnostics and `repair_status` `original`.
  - PNG: `cardPng` -> `PngCardReader().read` (keyword `chara`) -> `parsePng` gives the same.
  - Through `LocalCampaignStore.previewCharacter` with `format: json` and `png`.
  - An extension key `data` or `name` is dropped and the other fields are unchanged.
  - A narrative card with no `mechanical` round-trips.
- `test/character_library_page_test.dart` (widget): list and search; Delete asks, Keep cancels, Delete removes the tile; in-use Delete is disabled with its reason; Export as JSON and PNG call the injected `save` with a `.json`/`.png` name and bytes that parse back; a cancelled save shows no message.
- Extend `test/campaign_cast_test.dart`: Add NPC search filters; tapping a result adds it; "Create a new NPC" still opens setup. Add a `fileNameFor` fallback case.

## Verification (run in `client/`)
### Automated
- `dart format --set-exit-if-changed lib test`
- `flutter analyze`
- `flutter test test/character_library_service_test.dart test/character_card_export_test.dart test/character_library_page_test.dart test/campaign_cast_test.dart test/main_menu_test.dart test/model_picker_test.dart test/provider_model_picker_test.dart test/png_card_reader_test.dart test/local_card_parser_test.dart test/full_backup_test.dart`
- then the full `flutter test`.

### Manual
- Tools › Characters (simple and advanced mode) lists the library; search narrows it.
- Import a campaign with Keep both twice: the duplicates show; unused ones delete; one used by a campaign shows "In use" and cannot be deleted.
- Add an NPC in a campaign: the picker has search and no longer lists a deleted NPC.
- Export a character as JSON and as PNG, then import each through a campaign's character step: same name, description, lists, sheet and lore, no diagnostics.
- Open the exported PNG in an image viewer; it shows a plain card.

## Decisions Made Autonomously
1. **Delete vs in use.** Delete is refused for any character a campaign references (player, primary NPC or other NPC), and the page names the campaigns using it. Why: a campaign without its own copy reads the library row, and the porter refuses to export a campaign whose character row is missing (so backups would break too); "delete with a warning" would corrupt a campaign. Revisit if you want delete to first snapshot the card into the campaign's copy (#515 `character_copies`) and then allow it.
2. **A removed NPC does not block.** Only live references (the three campaign id fields) count. Why: such a character is only kept for a possible rejoin, and the issue is about clutter. Revisit if rejoin-after-delete should be protected.
3. **No safety copy on delete.** Why: #562 safety copies are for campaigns; an unused character is cheap to re-import from its card and a full backup holds it. Revisit if accidental deletes worry you (add an undo message).
4. **Where the UI lives.** A new Characters page under Tools in both modes, plus search in the Add NPC picker. Why: there is no library screen, the only existing list is the advanced-only Add NPC dialog, and simple-mode players also pile up Keep both duplicates. Revisit if you would rather put delete inside the Add NPC picker.
5. **JSON and PNG both in scope.** Why: the issue asks for either, the reader already handles both, and the PNG writer is small (`archive` is already a dependency). The PNG has a flat generated background because characters have no portrait. Revisit to drop PNG if the plain image looks poor, or to add a portrait later.
6. **One flat card format for both.** Export the importer's own fields with extensions spread at the top level, and no `id`, `provenance` or v2 `spec`/`data` wrapper. Why: this is exactly what `parseJson` reads back unchanged; a wrapper would add `spec` keys to `extensions`, and an `extensions` object would nest. Other card tools may treat it as a loose card. Revisit if v2 compatibility with other apps matters more than exact round trip (needs a parser change).
7. **"Unchanged" means the same card with a new id and provenance.** Why: the importer always makes a new id and records the file as the source, and a reused id would collide with the original. The tests compare everything else.
8. **Mechanics limits.** The importer keeps only `level, armor_class, hit_points_*, speed, ability_scores` of `mechanical`, so the tests cover those; the D&D sheet travels in `extensions.character_sheet` and is covered. Why: changing the importer is out of scope. Revisit if the rich-card test shows a lost field.
9. **Unnamed rows are listed and deletable.** Why: failed imports leave them, they are part of the clutter, and the pickers already hide them.
10. **Picker reuse.** Extend `SearchablePickerDialog` with `searchLabel` and `noMatchesText` (defaults unchanged) rather than add another list dialog. Why: #581/#706 made it the shared searchable picker and its model-only strings were the one obstacle. Revisit if the model-picker tests resist.
11. **No share sheet.** Export saves a file with the existing `saveFile` helper (save dialog, or the document picker on mobile). Why: no share package is a dependency, and backup and story export work the same way.
12. **Per-campaign settings keys (#583).** Not touched: library characters have no per-campaign keys.
