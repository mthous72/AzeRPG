# Add NPC Cards During Play (Simple Mode) Implementation Plan

## Overview

Issue #436 (epic #440). With Advanced features off, the Campaign NPCs page (opened from the play
screen's **More actions**, #431) shows the campaign's NPCs and one **Add NPC card** button. The
button opens the #433 import-only character step. An imported NPC joins the campaign's cast and is
in the next turn's prompt. At 6 NPCs, counting the main NPC, the button is disabled with a short
reason. Saved-NPC picking, Edit and Remove stay behind Advanced. With Advanced on, the page is
unchanged.

Research: `thoughts/shared/research/2026-12-11-issue-436-add-npc-cards-research.md`.

## Current State Analysis

- `CampaignCastPage` takes `advancedFeatures` (default `true`). It only forwards the flag to
  `CharacterSetupPage` (`client/lib/screens/campaign_cast_page.dart:14-27,104-113`). With the
  flag off, **Add an NPC** still opens the saved-NPC dialog, and **Create a new NPC** reaches the
  import-only step. Rows always show Edit and Remove (`:215-231`).
- `CampaignCastService.add` (`client/lib/services/campaigns/campaign_cast_service.dart:137-171`)
  is the only write path. It refuses a non-NPC, the primary NPC, a full cast and a name clash. A
  full cast is 6 *other* NPCs, so a campaign can hold 7 NPCs with its main NPC. The clash
  sentence ends "Rename one so the story can tell them apart.", which simple mode cannot act on.
- Simple creation (#432) counts the main NPC, so a new campaign has at most 6 NPCs in total
  (`campaign_creation_page.dart:246,288,336-338`). Its private `_clash` (`:216-230`) says "Another
  character is already called $name. Choose a different card."
- The turn prompt re-reads `additional_npc_ids` and the character rows from the database on
  every turn (`device_turn_engine.dart:777-821`). The play screen reloads after the cast page
  closes (`conversation_page.dart:315-322`). An added NPC is in the next prompt, with no engine
  change.
- The page has no `pickFile` hook, so tests cannot fake the picker through it.

## Desired End State

- Advanced off: the right page lists the other NPCs (name and status line, no row buttons), then
  **Add NPC card** (key `cast-add`). Tapping it pushes `CharacterSetupPage` in import-only mode
  at once, with no dialog. **Use this character** saves the card, adds it through
  `CampaignCastService.add`, and the page reloads with the new row.
- When the main NPC plus the other NPCs reach 6, the button is disabled. Below it is the reason
  "A campaign can have at most 6 NPCs." The service enforces the same limit.
- A card whose name matches the player character, the main NPC or another NPC (case-insensitive,
  trimmed), including the same card imported twice, is refused. The page shows the #432
  sentence "Another character is already called <name>. Choose a different card." The cast does
  not change.
- In a campaign with no main NPC, an added NPC joins the cast and is **not** promoted:
  `primary_npc_id` stays absent.
- The next turn's prompt lists the added NPC under "Other NPCs in this campaign".
- Advanced on: the page is unchanged (label "Add an NPC", dialog, Edit, Remove, "at most 6 other
  NPCs").
- `pwsh -NoProfile -File tools/check.ps1` passes. ADR-013, `docs/platform-support.md`,
  `docs/product/user-journeys.md` and `README.md` describe this behavior.

### Key Discoveries:
- The import-only step returns `SavedCharacter?` and saves before returning
  (`character_setup_page.dart:389-406`). A refused card stays in the library, as at #432.
- `CampaignCast.hasPrimaryNpc` already exists (`campaign_cast_service.dart:51-53`).
- `CastException` messages reach the player through `_change` → `context.showMessage`
  (`campaign_cast_page.dart:64-77`).
- The tests' `seeded`, `seededAlone` and `service` helpers, and the "a direct turn" prompt
  harness (`client/test/campaign_cast_test.dart:69-96,336-373`), are all fakes over
  `MemoryDatabase` plus `MockClient`. They are reused, and no real app data is touched.
- The seeded campaign's main NPC is "Edrin", and the player is "Ari"
  (`client/test/support/campaign_rows.dart`).

## What We're NOT Doing

- No promotion of an added NPC to main NPC. No way to change or remove a main NPC.
- No Remove, Edit or saved-NPC picking in simple mode.
- No change to the Advanced page, its wording or its limit of 6 others.
- No change to the turn engine, prompt text, bundle format or schema.
- No cleanup of library rows left by a refused card.
- No visual or theme changes: same `OpenBook.pages`, same widgets and spacing.

## Implementation Approach

Keep `CampaignCastService.add` as the single authority. Give it an opt-in limit that counts the
main NPC, and a typed name-clash exception, so the simple page can show the #432 wording. Do this
without touching the Advanced messages. Share the #432 sentence through one helper. Branch the
page on `advancedFeatures` only where simple mode differs: the add action, the row buttons, the
label and the cap note.

## Phase 1: Simple-mode add, cap and refusals

### Overview
Service, page and tests. The feature is complete at the end of this phase.

### Changes Required:

#### 1. Shared name-clash sentence
**File**: `client/lib/services/characters/character_import_service.dart`
**Changes**: Add a static helper, and use it from `CampaignCreationPage._clash`. The text does
not change.

```dart
/// The sentence that refuses a card whose [name] another of the campaign's
/// characters already has (#432, #436).
static String nameTaken(String name) =>
    'Another character is already called $name. Choose a different card.';
```

**File**: `client/lib/screens/campaign_creation_page.dart:225-226`: return
`CharacterImportService.nameTaken(name)`.

#### 2. Cast service
**File**: `client/lib/services/campaigns/campaign_cast_service.dart`
**Changes**:
- `class CastNameClash extends CastException`, with a `final String name`. Its message is
  today's "Another character in this campaign is already called $name. Rename one so the story
  can tell them apart." `add` throws it in place of the plain `CastException` at `:162-164`.
- `CampaignCast`: add `int get npcCount => members.length + (hasPrimaryNpc ? 1 : 0);` and
  `bool get isFullCountingMainNpc => npcCount >= maxCampaignNpcs;`. `isFull` is unchanged.
- `add(String campaignId, String characterId, {bool countMainNpc = false})`. When
  `countMainNpc` is true, the limit check is
  `ids.length + (hasPrimary ? 1 : 0) >= maxCampaignNpcs`, and it throws
  `CastException('A campaign can have at most $maxCampaignNpcs NPCs.')`. When false, the code
  and the message are as they are today. `hasPrimary` uses the same non-null, non-empty test as
  `load`. Nothing writes `primary_npc_id` (no promotion). Update the doc comment.

#### 3. Campaign NPCs page
**File**: `client/lib/screens/campaign_cast_page.dart`
**Changes**:
- New `final Future<PlatformFile?> Function()? pickFile;` (a test hook, as on
  `CampaignCreationPage`), passed to `CharacterSetupPage`. `ConversationPage` does not pass it.
- `_addCard(CampaignCast view)` (Advanced off): push
  `CharacterSetupPage(campaignStore: widget.cast.characters, role: CharacterRole.npc,
  roleLabel: 'NPC', narrative: view.narrative, title: 'Add NPC card', advancedFeatures: false,
  pickFile: widget.pickFile)`. If it returns a character, run
  `_change(() => widget.cast.add(widget.campaignId, id, countMainNpc: true))`.
- `_describe`: with Advanced off, a `CastNameClash` becomes
  `CharacterImportService.nameTaken(error.name)`. Everything else is unchanged.
- `_cast(view)`: with Advanced off:
  - rows have no `trailing` buttons;
  - the button label is "Add NPC card" (same key `cast-add`, same icon);
  - `onPressed` is `view.isFullCountingMainNpc ? null : () => _addCard(view)`;
  - the note reads "A campaign can have at most $maxCampaignNpcs NPCs." and shows when
    `isFullCountingMainNpc`.
  With Advanced on, the code paths are exactly today's. The intro, empty text, layout and
  spacing are unchanged in both modes.
- Update the class doc comment to describe both modes.

#### 4. Tests
**File**: `client/test/campaign_cast_test.dart`
**Changes**:
- Helpers:
  - `seeded`/`seededAlone` take an optional `narrative` flag that sets `playStyleKey` to
    `PlayStyle.narrative`, as simple campaigns are.
  - `cardFile(name)` builds a JSON `PlatformFile` from `charaCardV2(name:)`
    (`test/support/png_fixtures.dart`).
  - Lift `direct`, `play` and `prompt` out of the "a direct turn" group into file-level helpers
    that take the database and the request list. Their behavior does not change.
- Replace `:698-718` ("a new NPC is set up with Advanced features as given"). With Advanced off,
  tapping `cast-add` pushes `CharacterSetupPage` with `advancedFeatures: false` directly, and no
  `cast-new` is shown.
- New group `simple mode (#436)`. Each test pumps `CampaignCastPage(advancedFeatures: false,
  pickFile: queue)` over a seeded narrative `MemoryDatabase`:
  1. **adds an NPC card**: tap `cast-add`, then **Use this character**. The page shows "Cora",
     and `additional_npc_ids` has one new id whose row is named Cora. The page shows the label
     "Add NPC card", has no `Edit Cora`/`Remove Cora` tooltips, and no `SimpleDialog`.
  2. **the next turn's prompt includes it**: after (1), inside `tester.runAsync`, play one direct
     turn. The prompt contains "Other NPCs in this campaign" and "- Cora:".
  3. **no main NPC: joins, not promoted**: `seededAlone`, then add Cora. The row still has no
     `primary_npc_id`, the ids list holds Cora, the intro still says "This campaign has no main
     NPC", and the prompt lists "- Cora:".
  4. **cap counts the main NPC**:
     - `seeded` with 5 others: `cast-add` is disabled, and "A campaign can have at most 6 NPCs."
       shows.
     - `seededAlone` with 5 others: enabled.
     - `seededAlone` with 6 others: disabled.
  5. **refuses a name clash**: a card named "edrin" (the main NPC) and one named "ARI" (the
     player). Each shows "Another character is already called <name>. Choose a different card."
     The ids do not change.
  6. **refuses the same card twice**: add Cora, then Cora again. The second shows the sentence,
     and the ids hold one Cora.
  7. **cancelling the picker changes nothing**: the queue returns null. The page is back, and
     the ids do not change.
- Service tests (`group('service')` or alongside the existing `add` tests):
  - `add(countMainNpc: true)` throws "at most 6 NPCs" at main + 5, and succeeds at 5 with no
    main NPC.
  - `add` with the default flag still allows a 6th other.
  - A clash throws `CastNameClash` with the old message text.
- The existing Advanced tests (`:575-697`, `:720-830`) stay as they are.

**File**: `client/test/campaign_from_cards_test.dart`: no change. The clash text is identical,
so the test at `:265-285` keeps passing.

### Success Criteria:

#### Automated Verification:
- [x] Quality gate passes from the worktree root: `pwsh -NoProfile -File tools/check.ps1`
      (pub get, dart format, flutter analyze, flutter test with isolated APPDATA)
- [x] New `simple mode (#436)` tests and service tests pass:
      `cd client; flutter test test/campaign_cast_test.dart`
- [x] Existing Advanced cast tests, `campaign_from_cards_test.dart`,
      `character_import_only_test.dart` and `play_screen_layout_test.dart` pass unchanged

#### Manual Verification:
- [ ] Advanced off: play screen → More actions → Campaign NPCs → Add NPC card. The file picker
      opens; the review appears; Use this character returns to the list with the new NPC
- [ ] The next turn's narration can involve the new NPC by name
- [ ] At 6 NPCs, including the main NPC, the button is greyed out with the one-line reason
- [ ] Advanced on: the page looks and works exactly as before

**Implementation Note**: After automated verification passes, pause for the human's manual check
before Phase 2.

---

## Phase 2: Docs

### Overview
Describe the behavior where simple mode and the cast are already documented.

### Changes Required:

#### 1. ADR-013
**File**: `docs/decisions/ADR-013-simple-mode.md`
- Decision 2: add "During play, **Campaign NPCs** under More adds NPC cards with the same
  import-only step, up to 6 NPCs counting the main NPC (#436)."
- Consequences: extend the no-main-NPC bullet. "An NPC added later joins the cast; it is not
  made the main NPC (#436): a main NPC cannot be removed or replaced, it is in every scene, and
  promotion would change the story's framing mid-play." Add a bullet: simple mode counts the
  main NPC toward the limit of 6, as at creation; Advanced keeps 6 *others*, so a campaign may
  show as full in simple mode and not in Advanced. A refused card stays in the device library.
- Follow-up: mark #436 "(done)" with a one-line summary.

#### 2. Platform support
**File**: `docs/platform-support.md`
- `:476-479`: replace "#436 follows" with the cast page being simple too (#436).
- Simple-mode list: add a **Campaign NPCs** bullet. It covers the list without row buttons,
  **Add NPC card** through the import-only step, the limit of 6 counting the main NPC with its
  reason, the name-clash sentence, and no promotion.
- "Other NPCs on the device" (`:535-548`): note that these tools are the Advanced view.

#### 3. User journeys and README
- `docs/product/user-journeys.md`: in the simple journey, add a step after "Enter freeform
  dialogue or action". It says: "To bring in another NPC, open **More** → **Campaign NPCs** →
  **Add NPC card** (up to 6 NPCs in all)."
- `README.md:36`: add that in simple mode NPC cards can be added during play, up to 6 counting
  the main NPC.

### Success Criteria:

#### Automated Verification:
- [x] `pwsh -NoProfile -File tools/check.ps1` still passes

#### Manual Verification:
- [ ] The docs read correctly and match the shipped behavior

---

## Testing Strategy

### Unit / Widget Tests:
- Service: the limit with and without the main NPC, the `countMainNpc` default unchanged, and
  the `CastNameClash` type and message.
- Page (Advanced off): add, the prompt includes the added NPC, no promotion, the cap in three
  shapes, a clash with the main NPC and the player, the same card twice, a cancelled picker, and
  no dialog or row buttons.
- Page (Advanced on): the existing tests are unchanged.
- All tests use `MemoryDatabase`, `pickFile` closures, `FakeKeyStore` and `MockClient`. None
  uses a real picker, the network or app data.

### Integration Tests:
- None new. The play screen → More → Campaign NPCs path is covered by
  `campaign_cast_test.dart:670-696` and `play_screen_layout_test.dart:375-401`.

### Manual Testing Steps:
1. Turn off Advanced features, create a campaign from cards with a main NPC, and play one turn.
2. More → Campaign NPCs → Add NPC card. Import a PNG card and use it. Play a turn that mentions
   the NPC.
3. Add cards until there are 6 NPCs, and check the disabled button and its reason.
4. Import a card with the player's name, and check the refusal sentence.
5. Turn on Advanced features, and check the page has the dialog, Edit, Remove and the old note.

## Performance Considerations

None. One extra row read per add, as today.

## Migration Notes

None. No stored data changes. Campaigns already holding more than 6 NPCs (main plus 6 others,
from Advanced) show as full in simple mode. Nothing is removed.

## References

- Issue #436; epic #440; depends on #430, #433; related #431, #432
- Research: `thoughts/shared/research/2026-12-11-issue-436-add-npc-cards-research.md`
- Prior plans: `thoughts/shared/plans/2026-12-11-issue-432-campaign-from-cards-plan.md`,
  `thoughts/shared/plans/2026-12-11-issue-433-import-only-character-plan.md`
- Similar implementation: `client/lib/screens/campaign_creation_page.dart:204-248`

## Decisions Made Autonomously

1. **Promote a later NPC to main NPC when there is none?** No. It joins the cast, and
   `primary_npc_id` stays absent.
   - **Why:** no screen can remove or replace a main NPC, so promotion would be permanent. A
     main NPC is in every scene, so promotion would reframe the story mid-play. ADR-013 already
     says so.
   - **Revisit if:** players want an added card in every scene, or a "make main NPC" tool.
2. **What counts toward 6 in simple mode?** Every NPC, the main NPC included, as at creation.
   The page and the service (`countMainNpc: true`) enforce it. Advanced keeps 6 others.
   - **Why:** the issue says "at 6 NPCs", and Advanced must not change.
   - **Revisit if:** players want 1+6, or the two modes should share one limit.
3. **Which tools does simple mode keep?** The list and **Add NPC card** only. Edit, Remove and
   picking saved NPCs are hidden.
   - **Why:** the issue keeps the other tools behind Advanced.
   - **Revisit if:** players with a full cast need to make room in simple mode.
4. **Refusal wording?** The #432 sentence: "Another character is already called <name>. Choose
   a different card." It comes from `CharacterImportService.nameTaken` and shows in the
   existing snackbar. Advanced keeps "Rename one…".
   - **Why:** simple mode cannot rename, and both simple flows say the same thing.
   - **Revisit if:** the snackbar is missed on phones.
5. **Duplicate cards?** The name check refuses the same card twice. The library row saved before
   the refusal stays, as at #432.
   - **Why:** each import gets a new id, so the name is the only reliable key.
   - **Revisit if:** these rows clutter the Advanced candidates.
6. **Show the main NPC as a row?** No. The existing intro names it, or says there is none.
   - **Why:** the look stays the same, and the main NPC cannot be changed on this page.
   - **Revisit if:** players are unsure who the main NPC is.
7. **Which play style do the import checks use?** The campaign's own (`view.narrative`).
   - **Why:** simple campaigns are narrative, and a rules campaign still needs valid cards.
   - **Revisit if:** simple-mode players hit stat refusals on campaigns made in Advanced.
