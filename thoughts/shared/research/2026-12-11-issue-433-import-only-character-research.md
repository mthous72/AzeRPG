---
date: 2026-12-11T10:26:12-05:00
researcher: mhouston-motzengineering
git_commit: 016b3aca4183ea265874201bbd7f134d07954808
branch: feat/issue-433-import-only-character
repository: AzeRPG
topic: "Issue #433: import-only character step with a short review (simple mode)"
tags: [research, codebase, character-setup, card-import, file-picker, simple-mode, advanced-features]
status: complete
last_updated: 2026-12-11
last_updated_by: mhouston-motzengineering
---

# Research: Issue #433, import-only character step with a short review

**Date**: 2026-12-11T10:26:12-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: 016b3aca4183ea265874201bbd7f134d07954808
**Branch**: feat/issue-433-import-only-character (worktree, not pushed; local paths below)
**Repository**: AzeRPG (mthous72/AzeRPG)

## Research Question

How does the character setup step work today (`CharacterSetupPage`, the card import pipeline,
attach checks, the editor and its panels, the file picker and how tests fake it), and what do
#430/#431 already provide, so that with Advanced features off the page can become an import-only
step (picker opens directly, short review with portrait, name and description start, "Use this
character" / "Choose another", plain errors) that #432 (campaign from cards, 0..6 NPCs) and #436
(add an NPC card during play) can reuse?

Issues read: #433, epic #440, #432, #436 (via `gh api`).

## Summary

- `CharacterSetupPage` (`client/lib/screens/character_setup_page.dart`) is one stateful page
  around a `CharacterCardEditor`. It already takes `advancedFeatures` (default `true`, :37, :71-74)
  but nothing reads it. It pops a `SavedCharacter` when attached (:305), which is what both callers
  (`campaign_creation_page.dart:84-104`, `campaign_cast_page.dart:103-133`) consume.
- Import is `_pickFile` (:251-259) then `_import` (:261-288): size check against
  `CharacterImportService.maxCardFileBytes` (20 MB), `CharacterImportService.encode`, then
  `campaignStore.previewCharacter`, then `_editor.replace(card)`. Exceptions become one generic
  error string; card-content problems do **not** throw, they come back as error diagnostics on a
  placeholder card named `Unnamed character`.
- Attach is `_attach` (:291-308): editor `save()` if dirty/invalid, then
  `CharacterImportService.checkAttach` (`character_import_service.dart:67-89`), then
  `saveCharacter` and pop.
- **No card portrait exists anywhere in the model.** The PNG parser extracts only the JSON text;
  no image bytes, data URI or avatar key is kept (`local_card_parser.dart:359-379`), and
  `CharacterCardEditorView` has no image widget. The only portrait source is the picked PNG file's
  own bytes, which `_import` has in hand.
- Tests fake the picker through the `pickFile` constructor parameter (a closure returning a
  `PlatformFile`). Without it, `_pickFile` calls `FilePicker.platform.pickFiles`; in widget tests
  `FilePicker.platform` is a never-initialised `static late` field (file_picker 10.3.10), so the
  call throws instead of opening a dialog, and `_import`'s `catch (_)` turns it into the generic
  import error.
- Two existing tests push `CharacterSetupPage(advancedFeatures: false)` through a parent page
  without a `pickFile` (`character_onboarding_test.dart:227-248`,
  `campaign_cast_test.dart:584-604`); they assert only the forwarded flag.

## Detailed Findings

### CharacterSetupPage today

- Constructor (:25-38): `campaignStore`, `role`, `pickFile`, `generator`, `initial`, `title`,
  `attachLabel = 'Attach character'`, `repairer`, `narrative = false`, `roleLabel`,
  `rulesLoader`, `advancedFeatures = true`.
- State (:79-112): `_editor` is built from `initial` or `CharacterCardEditor.blank(role,
  narrative:)` (:80-86). `initState` loads SRD rules only when not narrative (:96-99); a load
  failure sets `_rulesError` (:107-111).
- Generators: `_generateWithLlm` (:191-204), `_suggestFixes` (:208-227), `_randomize`
  (:230-243), with `_confirmReplace` (:151-170).
- `_busyWhile` (:174-189) sets `_busy`, clears `_error`, and on exception sets
  `_error = describeFailure(failure, error, hint:)`.
- `_pickFile` (:251-259): `widget.pickFile` if given, else
  `FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['json', 'md',
  'markdown', 'png'], withData: true)` and `result?.files.single`.
- `_import` (:261-288):
  - picker null (cancel) returns silently;
  - `file.size > maxCardFileBytes` sets `'This file is too large to be a character card (limit
    20 MB).'` (:268-271);
  - null bytes throw `FormatException`; any exception up to `encode` sets
    `'Could not import this file. Check the file and try again.'` (:262, :277-279);
  - preview runs in `_busyWhile` with failure `'Could not import this file'`, hint
    `'Check the file and try again.'`; success calls `_editor.replace(card)` (:281-287).
- `_attach` (:291-308): if `(isDirty || !isValid) && !save()` sets
  `'Correct the highlighted fields before attaching.'`; `AttachBlocked(message)` sets `_error`;
  `AttachReady(character)` runs `saveCharacter(character:, expectedRole:)` in `_busyWhile`
  (failure `'Could not save this character'`) and pops the `SavedCharacter`.
- `_confirmLeave` (:311-332) and `PopScope(canPop: !_editor.isDirty)` (:339-343).
- `build` (:335-424): `OpenBook.pages(title: widget.title ?? widget.role.label, left: [intro
  text, Wrap of Import character card / Randomize / Generate with LLM / Suggest fixes, rules
  error, CharacterCardEditorView.form(...)], right: [CharacterCardEditorView.details(...)],
  footer: [progress bar 'Working on the character', ErrorText, FilledButton(attachLabel or
  'Working…'), TextButton('Cancel')])`.

### Card import pipeline

- `CharacterImportService` (`client/lib/services/characters/character_import_service.dart`):
  `CardUpload` record (:8); `maxCardFileBytes = 20*1024*1024` (:32), checked by the page, not the
  service; `formatFor` (:36) returns `png`, `json`, else `markdown`; `encode` (:44) base64 for PNG,
  `utf8.decode` otherwise (can throw `FormatException`).
- `previewCharacter`: interface `campaigns/campaign_store.dart:77`; local implementation
  `local_campaign_store.dart:94-104` picks `parsePng(base64Decode(content))`, `parseJson` or
  `parseMarkdown` and wraps the map in `CharacterCard.fromJson`.
- `LocalCardParser` (`client/lib/services/card_import/local_card_parser.dart`):
  - `parsePng` (:92-108) catches `PngCardException` and returns `_invalid(...)` with code
    `missing_required_field` (no metadata) or `unsupported_field` (other PNG faults). Messages come
    from `png_card_reader.dart` ('File is not a PNG image.' :75, 'PNG has no embedded JSON
    character metadata' :88, 'PNG is truncated (no IEND chunk).' :108, CRC/compression/size
    messages :117-222).
  - `_parseJson` (:110-131): bad JSON gives `invalid_json` 'Invalid JSON character card: …';
    non-object gives `unsupported_field` 'JSON character card must contain an object'.
  - `_invalid` (:381-407): placeholder card, name `unnamedCharacter`, role `npc`, empty
    description, one error diagnostic **with no `field_path`**, `requires_review: true`.
  - `_name` (:410-416): a card without a name gets an error diagnostic
    `missing_required_field` 'Missing character name' with `field_path: character.name` and the
    placeholder name. Markdown uses the same path (:226 area).
  - Field-level errors (`invalid_numeric_value`, `incomplete_ability_scores`,
    `out_of_range_ability_score`, `conflicting_field`, `unsupported_field`) carry `field_path`s
    (:311-510).
  - Provenance `{source_format, source_name, imported_at, repair_status}` (:370-375); unknown keys
    go to `character['extensions']` (preserved data).
- `CharacterCard` (`client/lib/services/characters/character_card.dart`): `unnamedCharacter` and
  `isUnnamedCharacter` (:1-9); `CharacterRole { user('Player character'), npc('Primary NPC') }`
  (:12-23); `DiagnosticCode` (:27-51); `CardDiagnostic` with `severity` as a raw string, `isError`,
  `isMechanical` (field path under `character.mechanical`), `isMissingName`, `blocksAttach =
  isError && !isMissingName` (:54-94); `CharacterCard` getters `name`, `description`, `role`,
  `provenance`, `mechanical` (:124-129). No image field.

### Attach checks

`CharacterImportService.checkAttach(card:, role:, narrative:)` (:67-89), in order:

1. `isUnnamedCharacter(card.name)` → `'Enter a character name.'`
2. `card.hasAmbiguousRole` → `'Confirm the character role before attaching.'`
3. `card.role != role.wire` → `'This slot needs a … Change the role or choose another card.'`
4. any `d.blocksAttach && !(narrative && d.isMechanical)` →
   `'Correct the errors in the source card and import it again.'`

The editor's constructor runs cards through `_forSlot`, which forces the role to the slot and drops
`ambiguous_role` diagnostics (`character_card_editor.dart:148`), so checks 2 and 3 do not fire for
`_editor.card`. In a narrative campaign, mechanical errors do not block.

### CharacterCardEditor

`client/lib/services/characters/character_card_editor.dart`: `replace(card)` (:514) resets the
original and reloads; `card` is the saved card (:310); `isDirty` (:374) is false right after an
import; `errors` (:393) requires a real name ≤ 200 chars and, in a rules campaign, range-checks
numeric fields (:411-446); `sheetErrors` (:285) is empty without a sheet or without loaded `rules`
(:205-214); `isValid = errors.isEmpty && sheetErrors.isEmpty` (:464); `save()` (:468) returns false
when invalid. `narrative` (:191) hides mechanics fields and mechanical diagnostics.

### Editor panels (`client/lib/screens/character_card_editor_view.dart`)

`CharacterCardEditorView.form` / `.details` (constructor :27, details at :52). Details panels:
diagnostics :517-535, Source/provenance :536-549 (`Text('$label: $value')`, e.g. `Format: png`),
"From the character sheet" :550-561, Preserved data :562-574. No portrait widget.

### Callers and the advancedFeatures thread

- Home: `main.dart:176-192` `_openNewCampaign` builds `CampaignCreationPage(advancedFeatures:
  services.advancedFeatures.isOn, playStyles: true, contentLimits: true)`; the store is
  `AppServices.advancedFeatures` (`services/app_services.dart:83`), off by default.
- `campaign_creation_page.dart`: `advancedFeatures = true` (:31, :54); `_setup(role)` (:84-104)
  pushes `CharacterSetupPage(campaignStore, role, generator, repairer, narrative: _playStyle ==
  PlayStyle.narrative, advancedFeatures)` and stores the popped `SavedCharacter` in
  `_characters[role]`; `_playStyle` defaults to rules (:65); slot tiles (:233-242) show
  "Set up"/"Change"; "Create and play" needs both slots (:245).
- `campaign_cast_page.dart`: "Create a new NPC" (:104-116) pushes the page with `roleLabel: 'NPC'`,
  `title: 'New NPC'`, `attachLabel: 'Add to campaign'`, `narrative: _view?.narrative ?? false`,
  `advancedFeatures`, then `cast.add(...)`; `_edit` (:122-133) pushes it with `initial:` the
  member's JSON, `attachLabel: 'Save character'`, also forwarding `advancedFeatures`.
- No caller passes `pickFile`; `AppServices` has no picker. `resume_campaign_page.dart:186,197`
  calls `FilePicker.platform` directly.

### File picker in tests

- `pickFile` closures returning `PlatformFile(name:, size:, bytes:)`:
  `character_card_import_test.dart:51-61` (`pumpSetup`, real `LocalDatabase` +
  `LocalCampaignStore`, `useIsolatedAppStorage()`), `character_onboarding_test.dart:106`,
  `character_card_editor_test.dart:266,352,600`, `narrative_characters_test.dart:275`.
- Oversize is simulated with `size: 21 * 1024 * 1024, bytes: Uint8List(1)`
  (`character_card_import_test.dart:111-122`).
- PNG cards are built in code: `PngBuilder()..image()..tEXt('chara', charaPayload(charaCardV2(
  name:, data:)))` (`test/support/png_fixtures.dart`; `character_card_import_test.dart:19-23`);
  the damaged PNG is `(PngBuilder()..tEXt('chara', 'not base64 !!!')).build()` (:84).
- `FakeCharacterStore({card, preview})` (`test/support/fakes.dart:385-410`): `preview` closure
  (can throw) or `card` JSON; `saveCharacter` records into `saved` and returns an ID.
- File fixtures: `fixtures/character_cards/` (JSON incl. `json_missing_name.json`,
  `json_invalid.json`; PNG incl. `png_no_metadata.png`, `png_unreadable_chara.png`; Markdown),
  loaded via `Directory('../fixtures/character_cards')` (`card_fixtures_test.dart:63`).
- file_picker 10.3.10: `FilePicker.platform` is `static late FilePicker _instance`
  (`lib/src/file_picker.dart` in the pub cache). Widget tests do not register Dart plugins, so the
  getter throws `LateInitializationError`. Integration tests (`client/integration_test/`) do not
  open the setup page.
- No test captures the page's pop value; they assert `store.saved`.

### Advanced features test support

`withAdvancedFeatures([MemoryDatabase?])` (`test/support/advanced_features.dart:8`) turns the
setting on for home-driven full-app tests (used by `standalone_smoke_test.dart`,
`main_menu_test.dart`, etc.). Pages built directly default to `advancedFeatures: true`. #431's
tests loop `for (final advanced in const [false, true])` (`play_screen_layout_test.dart:324`).

### Docs that describe this behavior

- `docs/decisions/ADR-013-simple-mode.md`: decision 2 (simple path, :29-30), 3 (narrative default,
  #432 changes the creation default, :31-34), 4 (hiding not removing, :35-38), consequences
  (:52-53), follow-up list with #431 marked done (:61-66).
- `docs/platform-support.md:462-485` "Advanced features" section, including the play-screen bullet
  (#431) and "the others follow in #432–#436" (:476-477); manual picker check "New campaign →
  Import character card" (:800-802) and its results table row (:812).
- `docs/android-device-smoke.md:24-25`: steps 2-3 "New campaign → Import character card … displays
  import diagnostics".
- Gate: `tools/check.ps1` (:147-196) runs `flutter pub get`, `dart format --set-exit-if-changed`,
  `flutter analyze`, `flutter test` with an APPDATA decoy check; no doc checks.

## Code References

- `client/lib/screens/character_setup_page.dart:24-77` - constructor and `advancedFeatures`
- `client/lib/screens/character_setup_page.dart:251-288` - `_pickFile`, `_import`
- `client/lib/screens/character_setup_page.dart:291-308` - `_attach`
- `client/lib/screens/character_setup_page.dart:335-424` - `build`
- `client/lib/services/characters/character_import_service.dart:32,44,67-89` - size limit, encode, checkAttach
- `client/lib/services/characters/character_card.dart:1-9,54-94,124-129` - placeholder name, diagnostics, getters
- `client/lib/services/card_import/local_card_parser.dart:92-131,381-416` - parse failures as diagnostics
- `client/lib/services/campaigns/local_campaign_store.dart:94-104` - `previewCharacter`
- `client/lib/services/characters/character_card_editor.dart:148,285,374,393,464,468,514` - editor
- `client/lib/screens/character_card_editor_view.dart:517-574` - details panels
- `client/lib/screens/campaign_creation_page.dart:84-104` - slot setup push
- `client/lib/screens/campaign_cast_page.dart:104-133` - new NPC and edit pushes
- `client/test/character_card_import_test.dart:48-123` - setup page import tests
- `client/test/support/fakes.dart:385-410` - `FakeCharacterStore`
- `client/test/support/png_fixtures.dart` - PNG card builder

## Architecture Documentation

- Screens hide features by flag or by a null service (`generator`, `repairer`), per ADR-013 (4).
- Card problems are data (diagnostics), not exceptions; only I/O and decoding failures throw.
- The page is the reusable unit callers push today; its contract is "pop a `SavedCharacter` or
  null".
- The storybook look comes from `OpenBook.pages` with a `footer` for actions and `ErrorText` for
  errors (`theme/open_book.dart:166-219`, `screens/widgets/messages.dart`).

## Historical Context (from thoughts/)

- `thoughts/shared/research/2026-12-11-issue-430-advanced-features-switch-research.md` and plan:
  the switch, `advancedFeatures = true` defaults on the setup and creation pages.
- `thoughts/shared/research/2026-12-11-issue-431-simple-play-screen-research.md` and plan: the
  first simple screen, tests looping over both modes.
- `thoughts/shared/research/2026-12-11-issue-427-damaged-png-test-save-tap-research.md`: damaged
  PNG import test.
- `thoughts/shared/research/2026-12-10-issue-340-setup-flow-into-book-research.md`: the setup
  page moved into `OpenBook`.

## Related Research

- `thoughts/shared/research/2026-12-11-issue-430-advanced-features-switch-research.md`
- `thoughts/shared/research/2026-12-11-issue-431-simple-play-screen-research.md`

## Open Questions

1. Where does the portrait come from, given cards keep no image? Should it be saved?
2. What happens when the player cancels the picker on the first open, and on Choose another?
3. Which import outcomes map to which plain error (unreadable, too large, no name, blocking error),
   given parse failures arrive as diagnostics on an "Unnamed character" card?
4. Should errors be detected at import time (before the review) or only on Use this character?
5. Does simple mode use the caller's `narrative` flag, or force narrative (the epic's default)?
6. Should the import-only step also replace the editor when `initial` is given (cast page Edit)?
7. What is the reusable unit for #432/#436: the page route, a widget, or a service function?
8. Does `attachLabel` apply in simple mode, or is the button always "Use this character"?
9. Should SRD rules still load in simple mode, given the sheet builder is hidden?
10. How much of the description is "the start"?
11. How do the two existing forwarding tests behave once the page opens the picker on its own?
