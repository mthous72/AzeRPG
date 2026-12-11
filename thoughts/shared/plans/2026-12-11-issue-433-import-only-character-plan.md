# Import-Only Character Step Implementation Plan

Issue [#433](https://github.com/mthous72/AzeRPG/issues/433), epic
[#440](https://github.com/mthous72/AzeRPG/issues/440). Research:
`thoughts/shared/research/2026-12-11-issue-433-import-only-character-research.md`.

## Overview

With Advanced features off, `CharacterSetupPage` becomes an import-only step: it opens the file
picker as soon as it appears, shows a short review of a usable card (portrait if the file is a
PNG, name, start of the description) with **Use this character** and **Choose another**, and
shows one plain sentence plus **Choose another** for a card that cannot be used. The page keeps
its contract (push it, get a `SavedCharacter` or null back), so #432 (campaign from cards) and
#436 (add an NPC card during play) reuse it by pushing it with `advancedFeatures: false`.

## Current State Analysis

- `CharacterSetupPage` (`client/lib/screens/character_setup_page.dart`) takes
  `advancedFeatures = true` (:37, :71-74) and reads it nowhere. It shows Import / Randomize /
  Generate with LLM / Suggest fixes (:352-372), the full form and the details panels (:378-388),
  and Attach / Cancel (:406-418).
- `_import` (:261-288) handles the picker, the 20 MB limit, encoding and `previewCharacter`;
  card problems arrive as error diagnostics, not exceptions. Parse failures come back as a
  placeholder card named `Unnamed character` with one error diagnostic **without a `field_path`**
  (`local_card_parser.dart:381-407`); every other parser error has a `field_path`.
- `_attach` (:291-308) validates via the editor, runs `CharacterImportService.checkAttach`
  (`character_import_service.dart:67-89`; mechanical errors do not block in narrative
  campaigns), saves with `saveCharacter`, and pops the `SavedCharacter`.
- Cards keep no image (`local_card_parser.dart:359-379`); the picked PNG's bytes are the only
  portrait source.
- Tests fake the picker with the `pickFile` parameter; without it, widget tests hit an
  uninitialised `FilePicker.platform` (`static late`, file_picker 10.3.10), which throws rather
  than opening a dialog.

## Desired End State

- `CharacterSetupPage(advancedFeatures: false)` with no `initial`:
  1. On its first frame it calls the picker. Cancelling that first pick pops the page with null.
  2. While a file is read it shows a progress bar and no buttons.
  3. A usable card shows the review: portrait (PNG files only), the name, the description's first
     four lines, and exactly two buttons, **Use this character** and **Choose another**.
  4. A card that cannot be used shows exactly one sentence and **Choose another**:
     - too large: `This file is too large to be a character card (limit 20 MB).`
     - unreadable: `This file cannot be read as a character card.`
     - no name: `This card has no name, so it cannot be used.`
     - blocking error: `This card has errors that stop it from being used.`
  5. **Use this character** saves exactly what the import produced (provenance and preserved data
     included) and pops the `SavedCharacter`. **Choose another** re-opens the picker; cancelling
     it keeps whatever was shown.
  6. Randomize, Generate with LLM, Suggest fixes, the sheet builder, the field editor and the
     diagnostics, provenance and preserved-data panels are not built.
- With Advanced on (the default), or with `initial` given, the page is exactly as today.
- Verify: `pwsh -NoProfile -File tools/check.ps1` passes; the new widget tests cover success
  (JSON, PNG, Markdown), Choose another, first-pick cancel and each error.

### Key Discoveries:
- Parse failure marker: error + no `field_path` (`local_card_parser.dart:381-407`, `_error`
  helpers always set one; `markdown_full.md` has a *warning* without a path, so `isError` matters).
- `_forSlot` in the editor forces the slot's role and drops `ambiguous_role`
  (`character_card_editor.dart:148`), so `checkAttach`'s role checks never fire for
  `_editor.card`; only the name and blocking-diagnostic checks matter.
- A fresh import is not dirty (`character_card_editor.dart:374`), so `_attach` saves the card
  untouched: provenance `repair_status` stays as imported and `extensions` are kept.
- Fixtures: `fixtures/character_cards/json_missing_name.json` (no name), `json_conflicts.json`
  (blocks in any campaign), `json_bad_mechanics.json` (blocks only in rules),
  `markdown_full.md`, `json_invalid.json`, `png_no_metadata.png`; PNGs can also be built with
  `test/support/png_fixtures.dart`.
- `FakeCharacterStore(preview: () => throw …)` (`test/support/fakes.dart:385-410`) simulates a
  preview that throws.

## What We're NOT Doing

- No saved portrait: the card model, parser, store and database do not change.
- No change to `CampaignCreationPage` or `CampaignCastPage` (their simple modes and the
  narrative creation default are #432 and #436).
- No change with Advanced on, and no change to editing a saved character (`initial`).
- No theme, colour or `OpenBook` changes.
- No app-level picker service; `pickFile` stays a page parameter.

## Implementation Approach

Add a pure classifier to `CharacterImportService` (unit-testable, reusable by #432/#436), a small
stateless review widget, and an import-only branch in `CharacterSetupPage` that reuses `_attach`,
`_pickFile` and the existing editor. Two phases: code with tests, then docs.

## Phase 1: Import-Only Step

### Overview
Classifier, review widget, page branch, tests.

### Changes Required:

#### 1. Classifier
**File**: `client/lib/services/characters/character_import_service.dart`
**Changes**: add `ImportProblem` and `CharacterImportService.problemWith`.

```dart
/// Why an imported card cannot be used, in the words simple mode shows (#433).
enum ImportProblem {
  tooLarge('This file is too large to be a character card (limit 20 MB).'),
  unreadable('This file cannot be read as a character card.'),
  noName('This card has no name, so it cannot be used.'),
  blocked('This card has errors that stop it from being used.');

  const ImportProblem(this.message);
  final String message;
}

/// The problem that stops [card] being attached as it was imported, or
/// null when it can be used. [valid] is the editor's verdict on the
/// unedited card (`CharacterCardEditor.isValid`).
static ImportProblem? problemWith(
    {required CharacterCard card,
    required CharacterRole role,
    required bool narrative,
    required bool valid}) {
  // The parser reports a file it could not read as one error with no field.
  if (card.diagnostics.any((d) => d.isError && d.fieldPath == null)) {
    return ImportProblem.unreadable;
  }
  if (isUnnamedCharacter(card.name)) return ImportProblem.noName;
  if (!valid) return ImportProblem.blocked;
  return switch (checkAttach(card: card, role: role, narrative: narrative)) {
    AttachBlocked() => ImportProblem.blocked,
    AttachReady() => null,
  };
}
```

Also replace the literal in `_import` (:269-270) with `ImportProblem.tooLarge.message` so both modes
share the string.

#### 2. Review widget
**File**: `client/lib/screens/widgets/card_import_review.dart` (new)
**Changes**: `CardImportReview({required String name, required String description,
Uint8List? portrait})`, a `Column` using theme text styles and `StorybookSpacing` only:
- portrait: `Image.memory(portrait, key: Key('import-review-portrait'), height: 240,
  fit: BoxFit.contain, semanticLabel: 'Portrait of $name', errorBuilder: (context, error, stack)
  => const SizedBox.shrink())` when non-null;
- name: `Text(name, key: Key('import-review-name'), style: textTheme.titleLarge)`;
- description: when not blank, `Text(description.trim(), key:
  Key('import-review-description'), maxLines: 4, overflow: TextOverflow.ellipsis)`.

#### 3. Page branch
**File**: `client/lib/screens/character_setup_page.dart`
**Changes**:
- Doc comment on the class and on `advancedFeatures`: off, a new character is import-only (#433).
- `bool get _importOnly => !widget.advancedFeatures && widget.initial == null;`
- State: `ImportProblem? _problem; Uint8List? _portrait; bool _reviewing = false;`
- `initState`: load rules only `if (!widget.narrative && !_importOnly)`; when `_importOnly`,
  `WidgetsBinding.instance.addPostFrameCallback((_) => _chooseCard(first: true));`
- `_chooseCard({bool first = false})`:
  1. `file = await _pickFile()` inside try; an exception → `_showProblem(unreadable)`.
  2. `file == null`: if `first`, `Navigator.of(context).maybePop()`; otherwise return (state kept).
  3. `file.size > maxCardFileBytes` → `tooLarge`; null bytes or `encode` throwing →
     `unreadable`.
  4. `setState(_busy = true, _error = null)`; `previewCharacter(...)`; an exception →
     `unreadable`; `finally` busy false.
  5. `_editor.replace(card)`; `problem = CharacterImportService.problemWith(card: _editor.card,
     role: widget.role, narrative: widget.narrative, valid: _editor.isValid)`.
  6. `setState`: `_problem = problem; _reviewing = problem == null; _portrait = problem == null
     && CharacterImportService.formatFor(file.extension) == 'png' ? bytes : null;`
  `_showProblem` sets `_problem`, clears `_reviewing`, `_portrait` and `_error`. All steps check
  `mounted` after awaits.
- `build`: `if (_importOnly) return _buildImportOnly(context);` before the current tree.
- `_buildImportOnly`: `OpenBook.pages(title: widget.title ?? widget.role.label, left: [...],
  footer: ...)`:
  - left: reviewing → `CardImportReview(name: _editor.card.name, description:
    _editor.card.description, portrait: _portrait)`; problem → `ErrorText(_problem!.message)`
    (key `import-problem`); neither → `Text('Choose a JSON, PNG or Markdown character card.')`.
  - footer: `LinearProgressIndicator(semanticsLabel: 'Reading the character card')` while busy;
    `ErrorText(_error)` when set (save failures from `_attach`); then a `Wrap` with
    reviewing: `FilledButton('Use this character', onPressed: _busy ? null : _attach)` and
    `OutlinedButton('Choose another', onPressed: _busy ? null : _chooseCard)`; problem: only
    **Choose another**; neither: no buttons.
  - No `PopScope` (nothing is ever dirty here); the book's ribbon is the way back.
- `_attach` is reused unchanged; `attachLabel` is not used in this branch.

#### 4. Tests
**File**: `client/test/character_import_only_test.dart` (new). `useIsolatedAppStorage()`; real
`LocalDatabase` + `LocalCampaignStore` via `tester.runAsync` (as in
`character_card_import_test.dart:51-63`) so real parsing runs; `FakeCharacterStore` only for the
throwing preview. Helper `pumpImportOnly(tester, {required List<PlatformFile?> picks, bool
narrative = false, CampaignStore? store})` pumps a host `Builder` button that pushes
`CharacterSetupPage(advancedFeatures: false, role: CharacterRole.npc, narrative:, pickFile:
queue)` and records the popped value and the number of picks. Files: PNG from `PngBuilder()
..image()..tEXt('chara', charaPayload(charaCardV2(name:)))`, JSON from
`utf8.encode(jsonEncode(charaCardV2(name:)))`, fixtures read from
`../fixtures/character_cards/`.

Cases:
1. The picker opens without a tap (one pick after `pumpAndSettle`).
2. For each of PNG, JSON and `markdown_full.md`: review shows the name and description
   start; `import-review-portrait` only for PNG; `Use this character` and `Choose another` are
   the only buttons; `Randomize`, `Import character card`, `Generate with LLM`, `Suggest fixes`,
   any `TextField`, `Format:` and `Preserved data` find nothing. Tapping **Use this character**
   pops a `SavedCharacter` with that name; reloading it from `LocalCharacterRepository` keeps
   `provenance.source_format` and `extensions.first_mes`.
3. Choose another: pick A, tap Choose another, pick B → review shows B; use → B saved. Then a
   cancelled Choose another keeps the review.
4. First pick cancelled → page gone, popped value null, nothing saved.
5. Errors, each asserting the exact sentence, **Choose another** present, **Use this character**
   absent and the raw diagnostic text absent:
   - too large (`size: 21 * 1024 * 1024`);
   - unreadable: `png_no_metadata.png` (or the damaged `tEXt` PNG), `json_invalid.json`,
     invalid UTF-8 bytes named `.json`, `bytes: null`, and `FakeCharacterStore` whose preview
     throws;
   - no name: `json_missing_name.json`;
   - blocking: `json_conflicts.json` (narrative true and false) and `json_bad_mechanics.json`
     with `narrative: false`;
   - one error case then **Choose another** with a good card reaches the review.
6. `json_bad_mechanics.json` with `narrative: true` reaches the review (mechanics don't block).
7. With `advancedFeatures: false` and `initial` set, the full editor shows (`Randomize` found) and
   no pick happens.

**File**: `client/test/narrative_characters_test.dart` (or a new group in
`character_import_only_test.dart`): unit tests for `problemWith` covering each enum value and
null.

Existing tests are not edited: pages default to `advancedFeatures: true`. The two forwarding
tests (`character_onboarding_test.dart:227-248`, `campaign_cast_test.dart:584-604`) push the
simple page without `pickFile`; the first pick throws in the test binding and shows the
unreadable sentence, and they still only assert the forwarded flag. If either fails, give it a
note-commented expectation update, not a behaviour change.

### Success Criteria:

#### Automated Verification:
- [x] `pwsh -NoProfile -File tools/check.ps1` passes (format, analyze, all tests, APPDATA decoys)
- [x] `flutter test test/character_import_only_test.dart` passes (from `client/`)
- [x] Existing setup-page tests pass unedited: `character_card_import_test.dart`,
      `character_card_editor_test.dart`, `character_onboarding_test.dart`,
      `campaign_cast_test.dart`, `narrative_characters_test.dart`, `app_services_test.dart`

#### Manual Verification:
- [ ] Advanced off: New campaign → Set up opens the native picker at once; a SillyTavern PNG shows
      its portrait, name and description; Use this character fills the slot (one pick, one tap)
- [ ] JSON and Markdown cards work the same, without a portrait
- [ ] A text file renamed `.json` and a card with no name each show one sentence and Choose another
- [ ] Advanced on: the setup page and editor look and behave as before
- [ ] Phone width: the review and buttons fit without overflow

**Implementation Note**: After automated verification passes, pause for manual confirmation before
Phase 2.

---

## Phase 2: Docs

### Overview
Describe the behaviour where simple mode is described.

### Changes Required:

#### 1. ADR-013
**File**: `docs/decisions/ADR-013-simple-mode.md`
**Changes**: follow-up line for #433 becomes: "an import-only character step: the picker opens at
once, a short review (portrait from a PNG file, name, description start) with Use this character
and Choose another, and one plain sentence for a card that cannot be used; #432 and #436 push the
same page with Advanced off (done)." Add under Consequences: the review's portrait is the picked
PNG shown for review only; cards still store no image.

#### 2. Platform support
**File**: `docs/platform-support.md`
**Changes**: in "Advanced features" (:462-485) add a **The character step** bullet listing the
review, the two buttons, the four error sentences, what is hidden, that saving is unchanged, and
that editing a saved character keeps the full editor; change "the others follow in #432–#436" to
"#432, #434–#436". In the manual picker check (:800-802) say: with Advanced off, **New campaign →
Set up** opens the dialog directly; with it on, **Import character card**.

#### 3. Android smoke
**File**: `docs/android-device-smoke.md:24-25`
**Changes**: step 2 "**New campaign → Set up** opens the Android document picker (Advanced off),
or **Import character card** does (Advanced on)"; step 3 "shows the card's review (Advanced off) or
import diagnostics (Advanced on)".

### Success Criteria:

#### Automated Verification:
- [x] `pwsh -NoProfile -File tools/check.ps1` passes
- [x] `git diff --stat` touches only the three docs in this phase

#### Manual Verification:
- [ ] The docs match the behaviour seen in Phase 1's manual checks

---

## Testing Strategy

### Unit Tests:
- `CharacterImportService.problemWith`: unreadable (error without field), warning without field
  does not count, no name, invalid editor verdict, blocking diagnostic, mechanical error in
  narrative (null), clean card (null).

### Widget Tests:
- As listed in Phase 1 §4: auto-open, three formats, Choose another, first cancel, every error,
  narrative mechanics, `initial` keeps the editor.

### Manual Testing Steps:
1. Turn Advanced features off; New campaign; Set up the player character; pick a PNG card.
2. Use this character; confirm the slot shows the name.
3. Set up again; pick a broken file; read the sentence; Choose another; pick a good card.
4. Turn Advanced on; repeat Set up; confirm the full editor.

## Performance Considerations

The PNG bytes are already in memory (`withData: true`); the review keeps one reference until the
page closes. `Image.memory` decodes once at a bounded height.

## Migration Notes

None: no stored data changes.

## Decisions Made Autonomously

1. **Portrait source?** Show the picked PNG's bytes (`Image.memory`); none for JSON/Markdown; not
   saved. *Why:* cards store no image; "saved exactly as today". *Revisit if:* other screens want
   portraits.
2. **Picker cancelled?** First open: pop with null. Choose another: keep current state. *Why:* a
   cancelled pick means "never mind". *Revisit if:* players get lost.
3. **Error mapping?** Exception or error without `field_path` → unreadable; placeholder name → no
   name; editor invalid or `checkAttach` blocked → blocking; >20 MB → too large. *Why:* how the
   parser marks whole-file failures. *Revisit if:* that changes.
4. **When to check?** On import, before the review. *Why:* only usable cards get "Use".
   *Revisit if:* never.
5. **Force narrative?** No; use the caller's `narrative`. *Why:* #432 owns the narrative default.
   *Revisit if:* #432 slips and pilot cards are blocked.
6. **Import-only with `initial` (Edit)?** No; full editor. *Why:* this step adds characters; #436
   hides editing. *Revisit if:* #436 wants simple edit.
7. **Reusable unit?** The page route (`advancedFeatures: false` → `SavedCharacter?`), plus
   `problemWith` and `CardImportReview`. *Why:* #432/#436 already push this page. *Revisit if:*
   #432 needs inline import.
8. **`attachLabel` / extra buttons?** Always "Use this character" + "Choose another"; errors show
   only "Choose another"; the ribbon goes back. *Why:* issue names exactly these. *Revisit if:* a
   phone has no visible way back.
9. **SRD rules in simple mode?** Not loaded. *Why:* sheet builder hidden; avoids an async race.
   *Revisit if:* simple rules campaigns appear.
10. **Description length?** Four lines, ellipsis. *Why:* width-adaptive. *Revisit if:* pilot asks.
11. **Forwarding tests without `pickFile`?** Unchanged: the uninitialised `FilePicker.platform`
    throws in tests, so no dialog opens. *Revisit if:* file_picker self-registers in tests.
12. **Motz WPF SOPs vs Flutter?** Read them; follow repo conventions where they differ; flag in PR.

## References

- Issues: #433, #440, #432, #436
- Research: `thoughts/shared/research/2026-12-11-issue-433-import-only-character-research.md`
- Prior plans: `thoughts/shared/plans/2026-12-11-issue-430-advanced-features-switch-plan.md`,
  `thoughts/shared/plans/2026-12-11-issue-431-simple-play-screen-plan.md`
- Code: `client/lib/screens/character_setup_page.dart:251-308`,
  `client/lib/services/characters/character_import_service.dart:67-89`,
  `client/lib/services/card_import/local_card_parser.dart:381-416`,
  `client/test/character_card_import_test.dart:48-123`, `client/test/support/fakes.dart:385-410`
