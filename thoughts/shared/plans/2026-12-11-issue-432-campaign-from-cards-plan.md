# Issue #432: Create a Campaign from Cards Implementation Plan

## Overview

With Advanced features off, **New campaign** becomes three things:
- **Your character**: one required import.
- **NPCs**: a list that may stay empty. The first NPC is the main NPC, and the others join the
  cast.
- **Play**: creates the campaign and opens it.

A simple-mode campaign is an adventure played in the narrative style. Its title comes from the
card names, and it has no premise, no content limits and the first greeting.

A campaign with no NPC must save, open and play. Today a primary NPC is required, so this plan
makes it optional end to end. A campaign that has one, which is every existing campaign, behaves
exactly as before.

GitHub issue #432, epic #440. Research:
`thoughts/shared/research/2026-12-11-issue-432-campaign-from-cards-research.md`.

## Current State Analysis

- **The creation page** (`client/lib/screens/campaign_creation_page.dart`) has one layout. It has
  a title, a premise, the type and style choices, content limits, two required character slots,
  a greeting choice and **Create and play**. It defaults to adventure and rules (:64-65).
  `advancedFeatures` only reaches `CharacterSetupPage` (:93).
- **A primary NPC is required** in all of these:
  - `CampaignStore.createCampaign` (`required String primaryNpcId`, `campaign_store.dart:64-73`)
  - the engine `Campaign` schema (`models.dart:1023`, `String` getter :1042), frozen in
    `fixtures/engine/schemas.json:1182-1185` and the `models.json` case "campaign missing
    fields"
  - `loadCampaignContext` (`context.dart:303-306`) and `DeviceTurnEngine.openingContext`
    (`device_turn_engine.dart:88-92`)
  - `applyTurn` (`turn_resolution.dart:122-125`)
  - the opening texts (`campaign_opening.dart:27-51`)
  - bundle validation and export (`campaign_bundle.dart:461-473`, `campaign_porter.dart:134-148`)
  - `NpcStateService.load` (`npc_state_service.dart:195-196`)
- **These already tolerate a missing NPC:**
  - the stored row (JSON payload)
  - `CampaignSummary`
  - the resume list
  - outlines
  - delete
  - `CampaignCastService.load`
  - several turn-engine helpers that return null when `npc == null`
- **The cast:** other NPCs live in the device-only row key `additional_npc_ids`.
  `maxCampaignNpcs = 6` counts only the others. `CampaignCastService.add` checks the role, the
  limit and name clashes.

## Desired End State

- **Advanced off:**
  - The creation page shows only the character slot, the NPC list (**Add an NPC** / **Add another
    NPC**, up to 6, each removable) and **Play**, in the open-book layout.
  - **Play** is enabled once the character is set.
  - The saved campaign is an adventure in the narrative style. Its title follows the default
    rules. Other NPCs are in `additional_npc_ids`. With no NPC it has no `primary_npc_id`.
- **Advanced on:** the page, its tests and the saved payload are as today.
- **A campaign with no NPC:**
  - It loads and plays its opening: generated in direct mode, the template offline.
  - It plays turns and exports and imports.
  - The cast and NPC state screens show a plain sentence.
- **Old campaigns and bundles** load and play unchanged.
- **Verify:** `pwsh -NoProfile -File tools/check.ps1` passes.

### Key Discoveries:
- Deliberate parity deviations are listed explicitly in `schema_parity_test.dart:24-45`
  (`_deviceIds`). Copy that pattern.
- The frozen `context.json` cases "load: no npc" and "npc has the user role" *name* an NPC ID
  and expect `context_character_missing`. Keep throwing whenever an ID is named but unusable.
- An unset `opening_greeting` already means "first non-blank greeting"
  (`card_greetings.dart:31-42`).
- `CharacterSetupPage(advancedFeatures: false)` returns `SavedCharacter?` and already takes a
  `pickFile` test seam (`character_setup_page.dart:37,50`).
- `DeviceTurnEngine._cast` silently drops an NPC whose name clashes (:765-781), so creation must
  refuse clashes up front.

## What We're NOT Doing

- Renaming a campaign after creation.
- Making the first NPC added during play the main NPC (#436).
- The simple home (#435) and the key-first flow (#434).
- A bundle format version bump.
- Any change to the Advanced creation page: it still requires a primary NPC.
- Rewording `relationshipInstructions` for a relationship campaign with no NPC. Such a campaign
  cannot be created, only imported.

## Implementation Approach

1. Make the model optional bottom-up first (store, engine, bundles), with no UI change.
2. Teach the turn engine and the opening to play without an NPC.
3. Add the simple creation page on top.
4. Update the docs.

Every no-NPC branch sits behind `primaryNpcId == null`, so existing data takes the existing code
path.

## Phase 1: Optional Primary NPC in the Model, Store and Bundles

### Overview
`primary_npc_id` may be absent. Everything that reads it accepts that.

### Changes Required:

#### 1. Engine model and parity
**File**: `client/lib/engine/src/models.dart`: change `_required('primary_npc_id', _ref)` to
`_nullable('primary_npc_id', _ref)`, in the same position. Change the getter to
`String? get primaryNpcId => json['primary_npc_id'] as String?;`.

**File**: `client/test/engine/schema_parity_test.dart`: add the deliberate deviation.
```dart
/// Fields the device makes optional where the backend required them:
/// a simple-mode campaign may have no primary NPC (#432).
const _deviceOptional = {'Campaign.primary_npc_id'};
```
- In the field map, for a name in `_deviceOptional`, assert `!field.isRequired` and that
  `field.orElse!(env)` is null. Then emit `'required': true`, so the frozen `schemas.json`
  still matches.
- Collect the names and `expect(optional, _deviceOptional)`.

**File**: `fixtures/engine/models.json`: in the case "campaign missing fields", remove only the
`{"loc": ["primary_npc_id"], ...}` error by hand.

**File**: `fixtures/engine/README.md`: add a "Changed by hand" line: #432 made
`Campaign.primary_npc_id` optional, and the case "campaign missing fields" was updated.

#### 2. Store contract
**Files**:
- `client/lib/services/campaigns/campaign_store.dart`
- `local_campaign_store.dart`
- `client/test/support/fakes.dart:347`
- `client/test/character_onboarding_test.dart:32`
- `client/test/opening_greeting_choice_test.dart:33`

**Changes**:
- The signature becomes `String? primaryNpcId, List<String> additionalNpcIds = const []`.
- `LocalCampaignStore` writes `if (primaryNpcId != null) 'primary_npc_id': ...` and
  `if (additionalNpcIds.isNotEmpty) additionalNpcIdsKey: [...]`, in the same single save.
- It throws `CampaignApiException` when others are given without a primary NPC, or when there
  are more than `maxCampaignNpcs - 1` of them.
- The Advanced caller's payload is unchanged.
- Update the doc comment.

#### 3. Engine view of the row
**File**: `client/lib/services/engine_campaign.dart:13-33`: pass `'primary_npc_id'` only when it
is a non-empty string. Otherwise omit it, so the field is null.

#### 4. Bundles
**File**: `campaign_bundle.dart:461-473`
- Check the user character as today.
- Check `primary_npc_id` only when the key is present and not null, with the same messages.

**File**: `campaign_porter.dart`
- Export: leave a null primary out of `characterIds` (:134-138).
- Import (:301): write `primary_npc_id` only when the source has a String.

#### 5. Advanced screens' services
**File**: `npc_state_service.dart:195`:
- An absent or null ID throws `NpcStateException('This campaign has no main NPC.', code:
  campaignInvalid)`.
- A malformed ID keeps `_invalid`.

**File**: `campaign_cast_service.dart`:
- `add` skips a null ID in the name-clash loop (:146-157).
- `CampaignCast` gains `hasPrimaryNpc` (default true). `load` sets it from the row.

**File**: `campaign_cast_page.dart:194-203`: with no main NPC, the intro reads "This campaign has
no main NPC. Other NPCs join the story when it calls for them; …".

### Success Criteria:

#### Automated Verification:
- [x] `pwsh -NoProfile -File tools/check.ps1` passes (format, analyze, every test, including
      `parity_test.dart` and `schema_parity_test.dart`).
- [x] New tests:
  - `Campaign.validate` without `primary_npc_id` gives null, and with it gives the same JSON as
    before.
  - `LocalCampaignStore` writes no `primary_npc_id` / `additional_npc_ids` keys when none are
    given, and both when given.
  - A no-NPC bundle round-trips. A bundle naming a missing primary NPC is still refused.
  - The NPC state service gives the no-main-NPC message.
  - The cast service adds an NPC to a no-primary campaign.

#### Manual Verification:
- [ ] None. There is no visible change yet.

**Implementation Note**: pause for confirmation after the automated checks pass.

---

## Phase 2: Play Without a Primary NPC

### Overview
The prompt, the turn resolution and the opening handle `primaryNpcId == null`.

### Changes Required:

#### 1. Prompt context
**File**: `client/lib/engine/src/context.dart`
- `loadCampaignContext` throws for the NPC only when `campaign.primaryNpcId != null` and the NPC
  is null or has the wrong role. That keeps the frozen cases.
- `assemble` and `_characterLayer` take `Character?`. With null, the layer is just the user
  character's lines. There are no NPC state lines, because the state is null.

#### 2. Turn resolution
**File**: `client/lib/engine/src/turn_resolution.dart:115-146`: with no primary NPC, report each
NPC proposal through `onSkipped`, apply none, and return the campaign unchanged.

#### 3. Mechanics
**File**: `client/lib/engine/src/turn_mechanics.dart:87-99`
- `npc` becomes nullable, and its "(the NPC)" line is left out.
- The wording is "either" when exactly two characters are listed, and "any" otherwise. The
  output is unchanged when an NPC is present.

#### 4. Cast text
**File**: `client/lib/engine/src/campaign_cast.dart` (~:101-110): add `castText(...,
{bool primaryNpc = true})`.
- When false, the header is "Other NPCs in this campaign:".
- The "npc_state … only the primary NPC" sentence is dropped.

#### 5. Turn engine
**File**: `client/lib/services/turns/device_turn_engine.dart`
- `_character(String? id)` returns null for null.
- `openingContext` checks the NPC only when an ID is named. The greeting comes only from an NPC
  card. `OpeningContext.npcName` becomes `String?`.
- `prompt`:
  - Mechanics are skipped only for `narrative || user == null || (campaign.primaryNpcId != null
    && npc == null)`. Otherwise call `mechanicsInstructions(npc: npc == null ? null : …)`.
  - `storyDetails` skips a null ID.
  - `castText(..., primaryNpc: npc != null)`.
  - `openingInstruction(userName: user!.name, npcName: npc?.name)`.
- `_facts` and `_mechanicsStatus` skip a null ID.
- `_mechanics` leaves the `MechanicalTarget.npc` entry out when there is no NPC. It still returns
  null when a named NPC is missing.

#### 6. Opening texts
**File**: `client/lib/services/turns/campaign_opening.dart`
- `npcName` becomes `String?`. The text with an NPC is unchanged.
- With none, the instruction reads "Set the opening scene: where $userName is, who or what they
  find there, and the hook from the premise."
- With none, the template ends with "$userName's story begins." instead of "$userName meets
  $npcName.".

**File**: `offline_turn_provider.dart:62-80`: no logic change beyond the type.

### Success Criteria:

#### Automated Verification:
- [x] `pwsh -NoProfile -File tools/check.ps1` passes.
- [x] New tests in `campaign_opening_test.dart`, `device_turn_engine_test.dart` and
      `engine_test.dart`:
  - The no-NPC instruction and template. The NPC strings are unchanged.
  - A no-NPC campaign offline plays the template opening and then a turn.
  - The direct opening prompt has no "Primary NPC" line.
  - NPC proposals are skipped and no NPC state row is written.
  - A campaign naming a missing NPC still fails with `context_character_missing`.
  - With several NPCs, the opening uses the main NPC's first greeting and the prompt lists the
    others.

#### Manual Verification:
- [ ] None yet. Covered after Phase 3.

**Implementation Note**: pause for confirmation after the automated checks pass.

---

## Phase 3: Simple Creation Page

### Overview
`CampaignCreationPage` builds the simple layout when `advancedFeatures` is false.

### Changes Required:

#### 1. Default title
**File**: `client/lib/services/campaigns/campaign_title.dart` (new):
```dart
/// A simple-mode campaign's title from its cards' names (#432): "Aria's
/// story", "Aria & Brann", "Aria, Brann & Cora", "Aria, Brann & 2 more".
String defaultCampaignTitle(String player, List<String> npcs) {
  final p = player.trim();
  final n = [for (final name in npcs) name.trim()];
  final title = switch (n.length) {
    0 => "$p's story",
    1 => '$p & ${n[0]}',
    2 => '$p, ${n[0]} & ${n[1]}',
    _ => '$p, ${n[0]} & ${n.length - 1} more',
  };
  return engineTitle(title, 'New campaign');
}
```

#### 2. The page
**File**: `client/lib/screens/campaign_creation_page.dart`
- **The switch:** add an optional `pickFile` (forwarded to `CharacterSetupPage`, for tests). Add
  `List<SavedCharacter> _npcs`. `build` returns `widget.advancedFeatures ? _advanced() :
  _simple()`. `_advanced()` is today's body, unchanged.
- **`_simple()`**: `OpenBook.pages(title: 'New campaign', left: […], right: […])`.
  - **Left page:**
    - One line: "Import your character card, add NPC cards if you like, and play."
    - A `ListTile` titled 'Your character', with the name or 'Import a character card'.
    - An `OutlinedButton` 'Import'/'Change', `Key('simple-character')`.
  - **Right page:**
    - The heading 'NPCs'.
    - With none: "None yet. The story can start without one."
    - Each NPC is a `ListTile` (`Key('simple-npc-$i')`) with its name. The subtitle is 'Main
      NPC' for the first and 'Joins the cast' for the others. A `TextButton('Remove')` carries
      `Key('simple-npc-remove-$i')`.
    - An `OutlinedButton` (`Key('simple-add-npc')`) reads 'Add an NPC' or 'Add another NPC'. It
      is disabled at `maxCampaignNpcs` NPCs, with the line "A new campaign can start with up to
      6 NPCs."
    - Then `ErrorText` and `FilledButton` (`Key('simple-play')`) reading 'Play' or 'Starting…'.
      The button is enabled when the character is set and nothing is saving.
- **Import:** each import pushes `CharacterSetupPage(role, narrative: true, advancedFeatures:
  false, pickFile: widget.pickFile, …)`.
  - An NPC whose name (trimmed, any case) matches the character or another NPC is not added. The
    page shows "Another character is already called X. Choose a different card."
  - A new character card whose name matches one of the NPCs is refused the same way.
- **`_play()`** calls `createCampaign` with:
  - `title: defaultCampaignTitle(...)` and `premise: ''`
  - `primaryNpcId: _npcs.firstOrNull?.id`
  - `additionalNpcIds: [the rest]`
  - `playStyle: PlayStyle.narrative` and `campaignType: CampaignType.adventure`
  - no content limits and no greeting
  - Errors are shown as `describeFailure('Could not create the campaign', …)`.

#### 3. Tests
- **New** `client/test/campaign_title_test.dart`: 0, 1, 2, 3 and 5 NPCs, trimming, and a long
  name cut to 200 characters.
- **New** `client/test/campaign_from_cards_test.dart`: the page with `advancedFeatures: false`, a
  recording fake store and a `pickFile` queue of `charaCardV2` cards.
  - Only the slot, the list and Play are shown. There is no title, premise, type, style, limits
    or greeting.
  - Play is disabled until the character is set.
  - **0 NPCs:** null primary, no others, narrative, adventure, "Aria's story".
  - **1 NPC:** primary set, "Aria & Brann".
  - **3 NPCs:** primary first, the others in order, "Aria, Brann & 2 more".
  - Add is disabled at 6. Remove works. A name clash is refused.
  - With a real `LocalCampaignStore` on a `MemoryDatabase` and the offline provider, each of 0,
    1 and 3 NPCs creates a campaign that plays its opening.
- **Update** `character_onboarding_test.dart:227-249`: tap `Key('simple-character')`, then
  assert the pushed `CharacterSetupPage` has `advancedFeatures` false and `narrative` true. The
  other creation tests stay Advanced on, untouched.
- **Old campaigns:** existing upgrade-fixture tests still pass. Add one test: a row in the old
  shape (with `primary_npc_id`, without `additional_npc_ids`) loads with its primary NPC and plays
  a turn whose prompt still has "Primary NPC".

### Success Criteria:

#### Automated Verification:
- [x] `pwsh -NoProfile -File tools/check.ps1` passes.

#### Manual Verification:
- [ ] Advanced off on Windows:
  - Import a character, then Play. The opening is generated and the title is "<name>'s story".
  - With 1 and with 3 NPC cards, the main NPC's greeting opens. The other NPCs show under
    Campaign NPCs.
  - The storybook look is unchanged on a phone-size window.
- [ ] Advanced on: **New campaign** works exactly as before.

**Implementation Note**: pause for manual confirmation.

---

## Phase 4: Docs

### Changes Required:
- **`docs/decisions/ADR-013-simple-mode.md`:**
  - Decision 3: the creation sets adventure and narrative.
  - Add to Decision 2 / Consequences: a simple-mode campaign may have no primary NPC.
    `primary_npc_id` is optional on the device (a deliberate parity deviation). Other NPCs are
    saved with the campaign, at most 6 NPCs at creation. The title comes from the card names.
  - Mark #432 done in Follow-up.
- **`docs/product/user-journeys.md:3-7`:** add the simple path.
- **`docs/android-device-smoke.md:24-27`:** "New campaign → Import".
- **`docs/platform-support.md:815`:** same as the smoke checklist.
- **`docs/architecture/domain-contracts.md:32`:** "an optional primary NPC".
- **`docs/architecture/data-model.md`** and **`docs/architecture/portable-bundle.md:21`:**
  `primary_npc_id` may be absent.
- **`README.md:36`:** check the wording.

### Success Criteria:
#### Automated Verification:
- [x] `pwsh -NoProfile -File tools/check.ps1` passes.
#### Manual Verification:
- [ ] The docs read correctly for both modes.

---

## Testing Strategy

### Unit Tests:
- Title rules.
- Store payloads.
- The engine schema and parity deviation.
- Context with no NPC, and context with a named but missing NPC.
- `applyTurn` with no NPC.
- Mechanics wording.
- Cast text.
- Opening texts.
- Bundle validation and round trip.
- NPC state and cast services.

### Widget Tests:
- The simple page with 0, 1 and several NPCs.
- The cap, remove and clash cases.
- Narrative and adventure defaults.
- The Advanced page is unchanged (the existing suite).
- Opening played for each NPC count.

### Manual Testing Steps:
1. With Advanced off, create with 0, 1 and 3 NPCs and play an opening and one turn each.
2. Turn Advanced on. Open Campaign NPCs and the NPC state for the no-NPC campaign: each shows a
   plain sentence.
3. Export and import the no-NPC campaign.

## Performance Considerations

None. The changes add the same single save and a few null checks.

## Migration Notes

No migration is needed. Old rows always have `primary_npc_id` and take today's path. An older
app refuses a bundle with no primary NPC with its existing "missing its primary NPC" message.

## Decisions Made Autonomously

1. **How is "no NPC" stored?**
   - **Choice:** the row leaves out `primary_npc_id`, and the engine field becomes nullable. An
     empty string also counts as none.
   - **Why:** the issue asks for it to be optional. A sentinel ID or a hidden "narrator"
     character would leak into the prompt, the cast and the library.
   - **Revisit if:** #436 wants a different model.
2. **Parity fixtures?**
   - **Choice:** `schemas.json` stays frozen. `schema_parity_test` gets an explicit
     `_deviceOptional` list. The one `models.json` case "campaign missing fields" is edited by
     hand and noted in the README.
   - **Why:** the deviation is deliberate and visible, and every other case is unchanged.
   - **Revisit if:** a second field needs the same treatment.
3. **NPC limit at creation?**
   - **Choice:** 6 in total (the main NPC plus up to 5).
   - **Why:** it matches the player-facing "up to 6", and #436 can still add one.
   - **Revisit if:** players want 1+6.
4. **How do the other NPCs join?**
   - **Choice:** `createCampaign(additionalNpcIds:)`, in the same save.
   - **Why:** it is atomic, with no half-made campaign.
   - **Revisit if:** the cast rules move into the store.
5. **Name clash or the same card twice?**
   - **Choice:** the page refuses it with one plain sentence. The card stays in the library.
   - **Why:** the turn engine would silently drop a clashing NPC.
   - **Revisit if:** players want duplicates renamed for them.
6. **Title wording?**
   - **Choice:** "Aria's story"; "Aria & Brann"; "Aria, Brann & Cora"; "Aria, Brann & N more"
     from 3 NPCs on. Always "'s". Cut to 200 characters.
   - **Why:** this extends the issue's examples, and "& 1 more" reads oddly.
   - **Revisit if:** players dislike it.
7. **Prompt and opening with no NPC?**
   - **Choice:** leave out the "Primary NPC" lines, skip NPC state proposals, and use a
     no-NPC instruction and template line. The cast header drops "besides the primary NPC".
   - **Why:** this is the smallest truthful change, and the strings with an NPC stay
     byte-identical.
   - **Revisit if:** openings read poorly.
8. **Mechanics with no NPC?**
   - **Choice:** `mechanicsInstructions` takes a nullable NPC, and the NPC target is left out.
   - **Why:** a Rules campaign with no NPC (imported or changed) keeps its mechanics.
   - **Revisit if:** never.
9. **Bundle format version?**
   - **Choice:** no bump.
   - **Why:** the field just becomes optional, and older apps refuse such a file cleanly.
   - **Revisit if:** older apps must read it.
10. **Advanced screens for a campaign with no NPC?**
    - **Choice:** NPC state shows "This campaign has no main NPC." The cast intro says so too.
      An NPC added later is not promoted to main NPC.
    - **Why:** these are plain sentences, and promotion belongs to #436.
    - **Revisit if:** #436 decides otherwise.
11. **Simple page controls?**
    - **Choice:** no title field. Each NPC can be removed. **Add an NPC** / **Add another NPC**
      and **Play**, with the keys listed above. The first greeting is used by storing no
      `opening_greeting`. `pickFile` is forwarded for tests.
    - **Why:** this follows the issue's three parts. Renaming is out of scope.
    - **Revisit if:** #435 restyles the home flow.

## References

- Issues: #432, #440, #433, #436, #246
- Research: `thoughts/shared/research/2026-12-11-issue-432-campaign-from-cards-research.md`
- `docs/decisions/ADR-013-simple-mode.md`
- `client/test/engine/schema_parity_test.dart:24-45` (deviation pattern)
- `client/test/character_import_only_test.dart:138-196` (pickFile pattern)
