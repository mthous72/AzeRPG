---
date: 2026-12-12
issue: "#515 feat: edit a campaign's characters from the play screen and Resume campaign"
branch: feat/issue-515-edit-characters
research: thoughts/shared/research/2026-12-12-issue-515-edit-characters-research.md
status: ready
---

# Edit a campaign's characters (#515) Implementation Plan

## Overview

Let the player open the character editor (card text and D&D sheet) for any of a campaign's
characters (the player character, the primary NPC and each other NPC) from two places. The first
is the play screen, through an **Edit** button in the #514 Characters view. The second is
**Resume campaign**, through an **Edit characters** action on each campaign. Saving changes only
**this campaign's copy** of the character. The device's saved character (the library row) is never
written. The next turn uses the new card and sheet values. Current hit points, conditions and the
other values the story tracks are kept. Cancel changes nothing. Edit is disabled while a turn
plays. Closing the editor returns to the story with the typed text intact. The copies travel in
exported bundles. The existing **Campaign NPCs → Edit** follows the same rule, so the app has one
rule: an edit changes only the campaign it was made in.

All paths are relative to the worktree root. `lib/` means `client/lib/` and `test/` means
`client/test/`.

## Current State Analysis

- A campaign row holds only character IDs: `user_character_id`, `primary_npc_id` and
  `additional_npc_ids` (`lib/services/campaigns/local_campaign_store.dart:94-104`). Every card read
  goes to the device-wide `characters` table by ID. That table is the saved-characters library.
- Editing today writes the library row in place. `CharacterSetupPage(initial:)` calls
  `CampaignStore.saveCharacter`, which `put`s `characters/<same id>`
  (`lib/screens/character_setup_page.dart:29-30, :514-531`;
  `lib/services/campaigns/local_campaign_store.dart:155-173`). The only existing edit entry point
  is `CampaignCastPage._edit` (`lib/screens/campaign_cast_page.dart:164-187`). It shows only with
  Advanced features on (`:274-286`). Its service documents "editing one changes it in every
  campaign" (`lib/services/campaigns/campaign_cast_service.dart:94-96`).
- Card readers, all of which have a campaign in hand:
  - the turn engine, through `LocalTurnStore.character(id)` (`lib/services/turns/local_turn_store.dart:48-50`):
    `device_turn_engine.dart:104, :106, :240, :351, :860, :892, :913, :1109`;
  - `story_summarizer.dart:152`;
  - `CampaignCharactersService.cardOf` (`campaign_characters_service.dart:167-171`, the #514 seam);
  - `CampaignCastService` (`:156, :210, :236, :276`);
  - `NpcStateService` (`npc_state_service.dart:268, :358`);
  - `OutlineService._readCast` (`outline_service.dart:632`);
  - `CardPlacesCopier.rowsFor` (`card_places_copier.dart:55`).

  Campaign creation (`local_campaign_store.dart:126`) and the porter (`campaign_porter.dart:128, :262`)
  read library rows on purpose.
- Mechanical state:
  - Story rows (`mechanical_states`, keyed `<campaign>:<character>`) are written on a character's
    first story change, as a full copy of the card's `mechanical` block
    (`device_turn_engine.dart:525`).
  - From then on `_mechanicalState` (`:901-922`) returns that row. So max HP, ability scores, AC,
    level, proficiency and so on are frozen in the row. A sheet edit would not reach the next turn.
  - The story only changes `hit_points_current`, `conditions` and `audit_history`
    (`lib/engine/src/mechanics.dart:46-53`).
  - `MechanicalState.validate` rejects current HP above max (`lib/engine/src/models.dart:396-401`).
  - Story rows are engine state, so every snapshot keeps them and a restore puts them back.
- The editor exposes **Current hit points** as an editable number field
  (`lib/services/characters/character_card_editor.dart:39`). `applySheet` (`:260-284`) and
  `_writeSheet` (`:645-668`) clamp it to the new max. Conditions are not editable.
- Play screen:
  - `unlessBusy` (`conversation_page.dart:666-669`) disables every action but Recap, Characters
    and Last prompt while `controller.busy`.
  - `_openCast` (`:506-516`) is the push-then-refresh pattern.
  - `CharactersView`/`CharacterSheetCard` have an unused `actionFor`/`action` header slot
    (`lib/screens/widgets/characters_view.dart:90-98, :166-178`), and `CharactersController.refresh()`
    is public.
  - `showCharacters` and `CharactersPanel` pass no `actionFor` (`:264-301`).
  - `CharactersView` listens only to `CharactersController`, not to the conversation's busy state.
- Resume campaign row actions are in `_tile` (`resume_campaign_page.dart:389-433`). Simple mode
  shows only Delete. The test `resume_campaign_page_test.dart:622` asserts "Delete only".
- Bundles:
  - format 8 (`campaign_bundle.dart:39`), with validation at `:490-560`;
  - the import builds the campaign row explicitly (`campaign_porter.dart:322-336`) and renames IDs
    with `_withIds`;
  - DB `schemaVersion = 9` (`local_database_io.dart:117`).

  Every campaign-row writer spreads the existing payload (`play_style_service.dart:42`,
  `campaign_cast_service.dart:249, :286`, `content_limits_service.dart:38`,
  `campaign_model_settings_service.dart:58`). So a new payload key survives them.
- `CampaignDeleter` deletes the campaign row (`campaign_deleter.dart:17-28`).

## Desired End State

1. A campaign may hold its own copy of any of its characters in its row, under `character_copies`:
   `{<characterId>: <card JSON whose id is characterId>}`. A copy is made the first time that
   character is saved from a campaign editor. Every campaign-scoped card read returns the copy when
   there is one, else the library row, through one seam: `CampaignCards`.
2. Each turn's mechanical state for a character is the **campaign state**. Values come from the
   campaign card's `mechanical`, except the story-tracked keys (`hit_points_current`,
   `conditions`, `audit_history`, `inventory`, `resources`). Those come from the story row when
   one exists. Current HP is clamped to the max. So a level-up or a new max HP, AC, ability score or
   proficiency is in the very next turn's prompt and checks. HP and conditions are untouched.
3. Saving from a campaign editor:
   - writes only the campaign row (and, when the player changed current HP on purpose, the story
     row) in one transaction;
   - refuses a name another of the campaign's characters already has;
   - never writes `characters`.
4. Play screen: each character in the Characters view (bottom sheet or docked panel) has an
   **Edit** icon button (key `edit-character-<id>`, tooltip `Edit <name>`):
   - it is disabled while a turn plays, and enabled again when the turn ends;
   - it opens `CharacterSetupPage` over the view, titled `Edit <name>` with **Save character**;
   - Save or Cancel returns to the open view, which refreshes;
   - the typed text and focus are kept.
5. Resume campaign: each campaign row has **Edit characters** (tooltip `Edit characters of
   <title>`, key `edit-characters-<campaignId>`) in simple and advanced mode. It opens a page
   (`CampaignCharactersPage`, key `campaign-characters-page`) listing that campaign's characters
   with their sheets and an Edit button each. Play is not started.
6. Campaign NPCs:
   - **Edit** edits only this campaign's copy;
   - it shows with Advanced features on and off (Remove stays advanced-only);
   - the docs no longer say an edit changes every campaign.
7. Export writes bundle **format 9** with each campaign's copies. Import keeps them under renamed IDs.
   Format 8 and older files still import, with no copies.
8. Docs and ADRs describe campaign copies and the campaign-state rule.

Verify with `pwsh tools/check.ps1` from the worktree root, targeted `flutter test` in `client/`,
and the manual steps below.

### Key Discoveries:
- All card readers already have the campaign ID or row in hand. Changing
  `LocalTurnStore.character` to take the campaign ID makes the compiler find every turn-engine
  read (`local_turn_store.dart:48-50`).
- The engine changes only current HP and conditions (`mechanics.dart:46-53`). Every other story-row
  field is a stale copy, so taking it from the campaign card at read time loses no story data. It
  also keeps snapshot restore consistent: a restore reverts HP and conditions, and the card edit
  stays.
- Campaign-row writers all spread the payload, so `character_copies` needs no SQL migration and
  survives other services' writes (see the writer list above).
- `CharacterSetupPage` talks to storage only through `CampaignStore.saveCharacter` and
  `previewCharacter` (`character_setup_page.dart:332, :477, :526`). A decorating `CampaignStore`
  bound to (campaign, character) redirects the save without changing the page's API. It can also
  force the ID, so Import, Randomize and Generate (which replace the draft, possibly without an
  `id`, `:183-190, :325-343`) still save over the same campaign character.
- `CampaignApiException` messages reach the editor's error line through `describeFailure`
  (`character_setup_page.dart:224-239`; the existing "Character name is required" path).

## What We're NOT Doing

- No change to the library itself: no library screen, no "also update my saved character" option
  (binding decision 1), and no change to how campaign creation makes rows.
- No re-keying of character IDs, no new SQL table, no DB schema bump.
- No lorebook re-review prompt after an edit. An edit whose review changed re-copies places and lore,
  as the NPC edit does today, and nothing else.
- No change to the import's existing **Replace** behaviour, which still overwrites the device's
  library rows for the campaign's characters (pre-existing).
- No engine tracking of inventory, resources or spell slots. No audit-history entry for an edit.
- No change to snapshots. They keep engine state only, so a restore does not revert card edits.
- No busy rule on Resume campaign beyond its existing `idle` (export/import) gate.
- No GitHub/Linear posting.

## Implementation Approach

Data first, with no visible change: the copy storage and the campaign-aware read seam, with every
reader switched (Phase 1). Then the save path and the campaign-state rule that makes edits reach the
next turn without touching story values (Phase 2). Then the bundle (Phase 3). Then the entry
points, Campaign NPCs and the docs (Phase 4). Each phase leaves `tools/check.ps1` green.

---

## Phase 1: Campaign copies and one campaign-aware card read

### Overview
Add `character_copies` on the campaign row and route every campaign-scoped card read through
`CampaignCards`. No copies exist yet, so behaviour is unchanged.

### Changes Required:

#### 1. The seam
**File**: `lib/services/campaigns/campaign_cards.dart` (new)
**Changes**:

```dart
/// The campaign row key holding the campaign's own copies of its
/// characters (#515): `{<characterId>: <card JSON>}`.
const characterCopiesKey = 'character_copies';

/// [campaign]'s own copy of [characterId], with `id` set to it, or null
/// when it has none or the entry is not a JSON object. Pure.
Map<String, dynamic>? campaignCardCopy(
    Map<String, dynamic>? campaign, String characterId);

/// The cards a campaign plays its characters with (#515): its own copy when
/// it has one, else the device's saved character. Every campaign-scoped
/// card read goes through here. The saved character is never written.
class CampaignCards {
  CampaignCards(this._database, {DiagnosticLogger logger = const DiagnosticLogger()});

  /// The card [campaignId] plays [characterId] with, or null when [characterId]
  /// is not a String or neither a copy nor a saved row exists.
  Future<Map<String, dynamic>?> card(String campaignId, Object? characterId);

  /// As [card], with the campaign row already read (null: no copies).
  Future<Map<String, dynamic>?> cardIn(
      Map<String, dynamic>? campaign, Object? characterId);
}
```

Doc comment: the class is the one place a campaign's card is read (ADR-016).

#### 2. Turn engine and summarizer
**Files**: `lib/services/turns/local_turn_store.dart`, `device_turn_engine.dart`,
`story_summarizer.dart`
**Changes**:
- `LocalTurnStore.character(String campaignId, Object? id)` delegates to
  `CampaignCards(_database).card(campaignId, id)`. Update its doc.
- `DeviceTurnEngine._character(String campaignId, String? id)`. Pass `campaign.id` at every call
  site listed above (`:87-106`, `:240`, `:351`, `:860-862`, `:892`, `:913`, `:1109`).
- `story_summarizer.dart:152`: `_store.character(campaign.id, campaign.userCharacterId)`.

#### 3. Other readers
- `campaign_characters_service.dart:170`: `cardOf` returns `CampaignCards(_database).card(...)`.
  Update its doc and remove "#515 may make it".
- `campaign_cast_service.dart`:
  - `load` uses `cardIn(campaign, id)` for members and the primary NPC name;
  - candidates stay library rows (excluding taken IDs);
  - `add` checks role and name with the campaign card of `characterId` and of the other characters;
  - `_userName` uses the campaign card;
  - expose `final CampaignCards cards`, built in the constructor from `_database` and `logger`.
- `npc_state_service.dart:268, :358` and `outline_service.dart:632`: read through
  `CampaignCards.cardIn(campaign, id)`.
- `card_places_copier.dart:55`: read the campaign row once per `rowsFor` (null for a new campaign,
  whose row is not written yet), then `campaignCardCopy(campaign, id) ?? library row`.

### Success Criteria:

#### Automated Verification:
- [x] New `test/campaign_cards_test.dart`, group `read (#515)`:
  - `campaignCardCopy` returns null without the key, for a non-map entry and for another ID;
  - it sets `id` on the copy;
  - `card` prefers the copy, falls back to the library row, returns null for a missing row or a
    non-String ID, and works for a campaign that is not stored (library row).
- [x] Existing suites unchanged and green, especially `test/device_turn_engine_test.dart`,
      `test/hit_points_test.dart`, `test/campaign_cast_test.dart`,
      `test/campaign_characters_test.dart`, `test/npc_state_page_test.dart`,
      `test/outline_service_test.dart`, `test/card_places_copier_test.dart` and
      `test/card_places_campaign_test.dart`.
- [x] A turn-engine test (in `test/device_turn_engine_test.dart`): with a copy on the campaign row
      that renames the player character, the next direct turn's prompt uses the copy's name and
      description, and the library row is unchanged.
- [x] `pwsh tools/check.ps1` passes.

#### Manual Verification:
- [ ] None. No visible change.

**Implementation Note**: pause after automated verification before Phase 2.

---

## Phase 2: Saving a campaign copy, and sheet edits reaching the next turn

### Overview
The save path the editor will use, and the campaign-state rule so an edit takes effect next turn
while story values are kept.

### Changes Required:

#### 1. Campaign state rule (engine, pure)
**File**: `lib/engine/src/mechanics.dart` (exported through `engine.dart`)
**Changes**:

```dart
/// The keys of a character's mechanical state the story keeps (#515): the
/// engine changes hit points and conditions and records them, and inventory
/// and resources are kept as the story left them.
const storyTrackedMechanicalKeys = {
  'hit_points_current', 'conditions', 'audit_history', 'inventory', 'resources',
};

/// A character's state in a campaign (#515): [card] (the campaign card's
/// `mechanical`) with the [storyTrackedMechanicalKeys] the [story] row has.
/// Current hit points are lowered to the maximum when above it. With no
/// [story] it is [card]; with no [card] it is [story]; with neither, empty.
MechanicalState campaignMechanicalState(
    {MechanicalState? card, MechanicalState? story, EngineEnv env = const EngineEnv()});
```

#### 2. Use it wherever story state is read
- `device_turn_engine.dart:901-922` `_mechanicalState`: read the story row, plus the campaign
  card's `mechanical` (an unreadable card counts as none). Return `campaignMechanicalState(...)`.
  Replace the doc's "a later edit of the card does not reach..." with the new rule. Rows written by
  a turn (`:525`) are the full campaign state, as today.
- `campaign_cast_service.dart:301-320` `_status`: same rule.
- `campaign_characters_service.dart` `load`: when a story row exists, `PlayCharacter.story` is
  `campaignMechanicalState(card: cardState, story: row)`. `play_sheet.dart` is unchanged and now
  shows the edited max HP.

#### 3. Save path
**File**: `lib/services/campaigns/campaign_cards.dart`
**Changes** (on `CampaignCards`):

```dart
/// [characterId]'s card in [campaignId] for the editor: the campaign card,
/// with `mechanical.hit_points_current` set to the campaign state's current
/// hit points when the story has a row and the campaign is not narrative, so
/// the editor shows the hit points the story has. Throws a [CastException]
/// when the campaign is not stored or [characterId] is not one of its characters.
Future<Map<String, dynamic>> editable(String campaignId, String characterId);

/// Saves [character] as [campaignId]'s copy of [characterId] (#515).
/// The saved character is never written.
Future<SavedCharacter> save(String campaignId, String characterId,
    Map<String, dynamic> character, {required String expectedRole});

/// Copies the places and lore of the campaign card of [characterId] into
/// [campaignId] (after a changed lorebook review), as
/// `CampaignCastService.copyCardLorebook` did; that method now delegates here.
Future<void> copyLorebook(String campaignId, String characterId);
```

`save` rules:
- The campaign must be stored. Otherwise throw `CampaignApiException('This campaign is not on this device.')`.
- `characterId` must be the campaign's `user_character_id` (role `user`), its `primary_npc_id`
  or in `additionalNpcIds` (role `npc`). Otherwise throw `CampaignApiException('This character is
  not in this campaign.')`. `character['role']` must equal both `expectedRole` and that slot's
  role. Otherwise throw "Character role does not match the selected slot", as `saveCharacter`
  does.
- The name must be set, as `saveCharacter` checks. A name equal, case-insensitively and trimmed,
  to another of the campaign's characters' campaign-card names throws
  `CampaignApiException('Another character in this campaign is already called <name>. Rename one so the story can tell them apart.')`.
- The copy is `{...character, 'id': characterId}` (the ID is forced).
- **Story row**: when the campaign is not narrative, a story row exists and the copy's
  `mechanical.hit_points_current` is an int different from the row's current HP, write the row as
  `campaignMechanicalState(card: copy state, story: row).copyWith({'hit_points_current': clamp(new)})`
  through `EngineStateStore.mechanicalStateRow`. Otherwise do not touch the row.
- One `applyChanges`: the campaign row `{...campaign, characterCopiesKey: {...copies, characterId: copy}}`,
  plus the story row when written. Return `SavedCharacter(copy)`.

**Same file**, a decorator:

```dart
/// A [CampaignStore] whose saveCharacter saves [characterId]'s copy in
/// [campaignId] through [cards] (#515); everything else is [inner]'s. Given
/// to CharacterSetupPage when editing a campaign's character.
class CampaignCopyStore implements CampaignStore { ... }
```

#### 4. Editor doc
**File**: `lib/screens/character_setup_page.dart:29-30`
**Changes**: the class doc says that with `initial`, saving goes to `campaignStore`. A campaign's
editor passes a `CampaignCopyStore`, so it changes only that campaign. Code is unchanged.

### Success Criteria:

#### Automated Verification:
- [x] `test/hit_points_test.dart`, group `campaign state (#515)`:
  - `campaignMechanicalState`: without a story it returns the card; without a card, the story;
  - story HP, conditions, audit, inventory and resources win over the card;
  - max HP, AC, abilities, level and proficiency come from the card;
  - current HP above a lowered max is clamped and the result validates.
- [x] `test/hit_points_test.dart`, `a direct turn`: after a turn that hurt Ari (7/12, poisoned),
      changing the campaign copy's max HP to 18 and level to 4 makes the next prompt say `7 of 18`
      and `poisoned`. A copy with max 5 makes it say `5 of 5`. The library row is unchanged
      throughout. A snapshot restore after the edit puts HP back and keeps the copy's max.
- [x] `test/campaign_cards_test.dart`, group `save (#515)`:
  - a save writes only `campaigns` (and no `characters` row);
  - the ID is forced;
  - a wrong slot or role and an unknown character are refused;
  - a name clash with the primary NPC or the player character is refused, case-insensitively;
  - renaming to the character's own name is allowed;
  - `editable` seeds current HP from the story row, and leaves it alone in narrative campaigns and
    without a row;
  - a changed current HP writes the story row with conditions and audit kept;
  - an unchanged current HP writes no story row;
  - a lower max with current above it writes the clamped current;
  - `copyLorebook` reads the copy's review.
- [x] `test/campaign_characters_test.dart`: with a story row and an edited copy, `story` has the
      row's current HP and the copy's max.
- [x] `pwsh tools/check.ps1` passes.

#### Manual Verification:
- [ ] None. No UI yet.

**Implementation Note**: pause after automated verification before Phase 3.

---

## Phase 3: Export and import carry the copies (bundle format 9)

### Overview
Copies travel inside the campaign row, which bundles already carry. The format bump makes older
builds refuse files whose copies they would mis-key on import.

### Changes Required:

#### 1. Format
**File**: `lib/services/portable/campaign_bundle.dart`
**Changes**:
- `formatVersion = 9`. Add an `upgrade` step from 8 to 9 that changes nothing (older files have no
  copies).
- Validation (`:490-560`): when a campaign has `character_copies`, it must be a JSON object. Each
  key must be one of that campaign's bundled characters (player, primary NPC or listed other NPC).
  Each value must be an object whose `id` equals the key and whose `role` equals that character's
  role. Otherwise refuse with `"<title>" has character copies that cannot be read.`

#### 2. Export and import
**File**: `lib/services/portable/campaign_porter.dart`
**Changes**:
- Export (`:126-189`): keep only the copies whose IDs are in `characterIds`. Drop the key when none
  are left.
- Import (`:322-336`): when building the campaign row (not on merge), rename copies with
  `characterIds`: the key becomes `characterIds[key] ?? key`, and the value is `{...value, 'id': newKey}`.
  A merge keeps the device's row and so the device's copies.
- `databaseSchema` stays 9 (no DB change).

#### 3. Docs
**File**: `docs/architecture/portable-bundle.md`
**Changes**: add `character_copies` to the example campaign. Bump the "currently 8" text. Add a
row `| 9 | Adds each campaign's own copies of its characters, `character_copies` on the campaign row (#515). |`.
Add a paragraph: a format 8 or older file imports with no copies, and a build that writes format 8
refuses a format 9 file, so copies are never mis-keyed. Copies must name the campaign's characters
with the same role. A new copy or renamed character renames the copy too.

### Success Criteria:

#### Automated Verification:
- [x] `test/campaign_portability_test.dart`, group `character copies (#515)`:
  - export then import (absent locally) keeps the copy, and the next card read returns it;
  - **Import as new copy** renames the copy's key and `id` to the new character ID;
  - a character imported under a new ID because it differs gets its copy renamed;
  - a merge keeps the device's copies;
  - a copy of a removed other NPC is not exported;
  - a format 8 file imports (no copies);
  - a copy with an unknown ID, a wrong role or a mismatched `id` is refused;
  - an export with no copies has no `character_copies` key;
  - the written `format_version` is 9.
- [x] Existing bundle tests (`test/campaign_portability_test.dart`,
      `test/campaign_portability_page_test.dart`, `test/campaign_cast_test.dart` bundles `:649+`)
      pass, with any hard-coded version expectations updated.
- [x] `pwsh tools/check.ps1` passes.

#### Manual Verification:
- [ ] Export a campaign with an edited character from one device or profile, import it on another,
      and see the edited sheet in Characters and in the first turn.

**Implementation Note**: pause after automated verification before Phase 4.

---

## Phase 4: Edit from the play screen, Resume campaign and Campaign NPCs, and docs

### Overview
One shared launcher opens the editor for a campaign character. The play screen, a new Resume
campaign page and Campaign NPCs use it.

### Changes Required:

#### 1. Shared launcher
**File**: `lib/screens/campaign_character_editing.dart` (new)

```dart
/// Opens the character editor for [characterId] in [campaignId] (#515)
/// and saves only the campaign's copy. Returns true when saved. A changed
/// lorebook review copies its places and lore into the campaign.
Future<bool> editCampaignCharacter(BuildContext context,
    {required String campaignId,
    required String characterId,
    required CharacterRole role,
    required String roleLabel,   // Your character / Main NPC / NPC
    required bool narrative,
    required CampaignCastService cast,
    bool advancedFeatures = true});
```

- It reads `cast.cards.editable(campaignId, characterId)`. On a `CastException`, it shows a
  `SnackBar` with the message and returns false.
- It pushes `CharacterSetupPage` with:
  - `campaignStore: CampaignCopyStore(cast.characters, cast.cards, campaignId, characterId)`;
  - `role`, `roleLabel`, `initial`, `narrative`, `title: 'Edit <name>'` and
    `attachLabel: 'Save character'`;
  - `generator`, `repairer` and `lorebookSuggester` from `cast.*For(campaignId)`;
  - `advancedFeatures`.
- When the page pops a `SavedCharacter` whose `StoredLorebookReview` JSON differs from the
  initial's, it awaits `cast.cards.copyLorebook(...)`.

#### 2. Characters view
**File**: `lib/screens/widgets/characters_view.dart`
**Changes**:
- `CharactersView` gains `String title = 'Characters'`.
- `showCharacters(context, controller, {actionFor})` and `CharactersPanel({..., actionFor})` pass
  `actionFor` through.
- Replace the "#515 puts Edit here" comments with the real use.

#### 3. Play screen
**File**: `lib/screens/conversation_page.dart`
**Changes**:
- `Widget? _editAction(PlayCharacter character)`:
  - returns null when `widget.cast` is null;
  - otherwise a `ListenableBuilder(listenable: _controller)` around an `IconButton`
    (key `edit-character-<id>`, tooltip `Edit <name>`, `Icons.edit_outlined`);
  - `onPressed` is null while `_controller.busy`, else `_editCharacter(character)`. Comment: "It
    changes what the next turn sends, so not while one plays."
- `_editCharacter`:
  - calls `editCampaignCharacter` with role and label from `PlayCharacterRole` (player → user/'Your
    character', primaryNpc → npc/'Main NPC', npc → npc/'NPC'), `narrative` from
    `_characters!.characters!.narrative`, and `widget.advancedFeatures`;
  - after return (saved or not), when mounted, runs `unawaited(_characters!.refresh())`;
  - if saved and `!_controller.busy`, runs `await _controller.reload()` (as `_openCast`).
- Pass `actionFor: _editAction` to `showCharacters` (`_openCharacters`) and to `CharactersPanel`
  (`:929-934`).
- The editor is pushed over the open bottom sheet or docked panel, which stays open. `_input` lives
  on the page state, so the typed text survives.
- Update the `advancedFeatures` and `_appBarActions` docs to mention Edit in Characters.

#### 4. Resume campaign
**Files**: `lib/screens/campaign_characters_page.dart` (new), `lib/screens/resume_campaign_page.dart`
**Changes**:
- `CampaignCharactersPage({required campaignId, required title, required CampaignCharactersService characters, required CampaignCastService cast, bool advancedFeatures = true})`
  is a `StatefulWidget`:
  - it owns a `CharactersController` (refreshed in `initState`, disposed in `dispose`);
  - it builds `Scaffold(key: Key('campaign-characters-page'), body: SafeArea(child: CharactersView(title: 'Edit characters', controller, onClose: pop, actionFor: Edit button)))`;
  - the Edit button has the same key and tooltip as on the play screen and calls
    `editCampaignCharacter`, then `refresh()`;
  - nothing plays here, so there is no busy gate.
- `_tile`: when `widget.characters != null && widget.cast != null`, add an `IconButton` in both
  modes, before Delete:
  - tooltip `Edit characters of <title>`, key `edit-characters-<id>`, `Icons.manage_accounts_outlined`;
  - `onPressed: idle ? push(CampaignCharactersPage(...)) : null`.
- Update the `advancedFeatures` doc (simple mode keeps tap to play, Edit characters and Delete).

#### 5. Campaign NPCs
**File**: `lib/screens/campaign_cast_page.dart`, `lib/services/campaigns/campaign_cast_service.dart`
**Changes**:
- `_edit(member)` calls `editCampaignCharacter(campaignId, member.id, role: npc, roleLabel: 'NPC', narrative: _view?.narrative ?? false, cast: widget.cast, advancedFeatures: widget.advancedFeatures)`,
  then `_load()`.
- The Edit button shows in both modes. Remove stays advanced-only. Update the comment at `:278`.
- `CampaignCastService`: change the class doc to say that editing an NPC changes only this
  campaign's copy, and adding one uses the saved character (or this campaign's copy if it had one
  before it was removed). `copyCardLorebook` delegates to `cards.copyLorebook`.

#### 6. Docs
- `docs/platform-support.md`:
  - `:289-293`: the campaign state rule (sheet values follow the campaign's card; current HP,
    conditions, audit, inventory and resources follow the story; HP clamped when the max drops);
  - `:796-801`: an NPC edit changes only this campaign;
  - `:857`: replace with a new subsection **Editing a campaign's characters**, covering:
    - the entry points (play screen Edit, Resume campaign **Edit characters**, Campaign NPCs);
    - this campaign only;
    - next turn;
    - story values kept;
    - current HP edits;
    - name clash;
    - disabled while a turn plays;
    - same in simple mode;
    - export/import;
    - snapshot restore does not revert edits;
  - the simple-mode Resume campaign and Campaign NPCs bullets.
- `docs/architecture/data-model.md:34`: `character_copies` on campaign rows (device only, #515), and
  `:58` (deleting a campaign deletes its copies; saved characters stay).
- `docs/decisions/ADR-016-campaign-character-copies.md` (new):
  - context (shared library rows, frozen story rows);
  - decision (same-ID copies on the campaign row, the `CampaignCards` seam, the campaign state
    rule);
  - alternatives rejected (new IDs with re-keying, a new table, edit in place when unshared);
  - consequences (bundle format 9, no schema bump, library rows written only by creation and
    import).
- `docs/decisions/ADR-012-srd-character-sheets.md:74-76`: amend. A sheet change now reaches a
  campaign's turns. Its state keeps only the story-tracked values (see ADR-016).
- `docs/product/user-journeys.md`: the Resume campaign journey (~:42-53) lists each campaign's
  row actions and play-screen actions. Add **Edit characters** there and **Edit** in Characters.

#### 7. Tests
- New `test/campaign_character_editing_test.dart`:
  - play screen at 412×915: type "my draft", open Characters, tap `edit-character-<user>`, change
    the description, Save; the sheet shows the new description, `characters/<user>` is unchanged,
    the campaign row has the copy, and "my draft" is still in the field;
  - the same on the docked panel at 1280×800 (focus kept);
  - Cancel (back, then Discard) writes nothing;
  - while a hanging turn plays the Edit button is disabled, and after `never.close()` it is
    enabled;
  - edit primary NPC and an other NPC; with a sheet character, raising the level via the number
    field path (or a sheet with level 4) shows in the view, and the next direct turn's prompt
    includes the new identity;
  - a name clash shows the error line and saves nothing;
  - simple mode (Advanced off) shows Edit and the full editor;
  - no `cast` passed means no Edit button.
- `test/resume_campaign_page_test.dart`:
  - `each campaign has Delete only` becomes `each campaign has Edit characters and Delete`;
  - Edit characters opens `campaign-characters-page` with the three characters, editing one saves
    the copy, back returns to the list without opening play;
  - disabled while an import runs (`idle`), if the existing tests make that easy.
- `test/campaign_cast_test.dart`:
  - the edit tests (`:840-898`) also assert that the library row is unchanged and the copy is
    written;
  - the places copy still happens (now from the copy);
  - simple mode (`:1058`) expects `Edit Cora` and no `Remove Cora`.
- `test/characters_view_test.dart`: `actionFor` through `showCharacters`/`CharactersPanel`; the
  `title` param.
- `test/play_screen_layout_test.dart`: unchanged expectations. Re-run it.

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/campaign_character_editing_test.dart test/characters_view_test.dart test/campaign_cast_test.dart test/resume_campaign_page_test.dart test/play_screen_layout_test.dart test/conversation_page_test.dart`
      passes.
- [x] `cd client; flutter test test/campaign_cards_test.dart test/hit_points_test.dart test/campaign_characters_test.dart test/campaign_portability_test.dart test/device_turn_engine_test.dart test/advanced_features_test.dart`
      passes.
- [x] `pwsh tools/check.ps1` passes (dart format, flutter analyze, the full flutter test suite).

#### Manual Verification:
- [ ] Desktop:
  - in a rules campaign where Ari has been hurt (e.g. 7/12, poisoned), open Characters (docked),
    Edit Ari, use the sheet builder to go to level 4 and Save;
  - the panel shows level 4, the new max HP and still 7 current and poisoned;
  - the next turn's Last prompt shows the new identity and `7 of <new max>`.
- [ ] Phone width: open Characters (bottom sheet), Edit the main NPC, change the description, Save;
      the sheet is still open and updated, and the typed text is intact.
- [ ] While a turn streams, the Edit buttons are disabled. They enable when it ends.
- [ ] Resume campaign (simple and advanced): **Edit characters** opens the list, editing works,
      and back returns to the campaign list without starting play.
- [ ] A campaign NPC shared by two campaigns: editing it in one leaves the other unchanged (both
      in Characters and in the next turn).
- [ ] Cancel with unsaved edits asks "Discard unsaved changes?". Discarding leaves everything as it
      was.
- [ ] Export, then import the campaign as a new copy: the edits are there.

---

## Testing Strategy

### Unit Tests:
- `campaignCardCopy`, `CampaignCards.card/cardIn/editable/save/copyLorebook`, the `CampaignCopyStore` delegation.
- `campaignMechanicalState`: key ownership, clamping, null cases.
- Bundle validation and porter renaming of copies. Format 8 still imports.

### Integration / widget Tests:
- The turn engine reads the copy (prompt names, identity, HP of edited max).
- Restore after an edit.
- Play screen Edit (both layouts, busy gating, typed text), Resume campaign page, Campaign NPCs
  campaign-only edit and simple-mode Edit.

### Manual Testing Steps:
1. Create a rules campaign with a sheet character and a main NPC. Play until Ari is hurt.
2. Edit Ari from the docked Characters panel (level up) and check HP and conditions are kept and
   the max follows.
3. Play a turn and check Last prompt.
4. Edit the main NPC from Resume campaign → Edit characters in simple mode.
5. Add an NPC to two campaigns and edit it in one.
6. Export and import as a new copy, then check the edits.

## Performance Considerations

`LocalTurnStore.character` now reads the campaign row before the card. A turn makes about 10–20
card reads, each a single-row primary-key read. That is negligible next to a model call. Copies
make a campaign row larger only for characters actually edited. Cards hold text, not images, so
`listCampaigns` stays cheap.

## Migration Notes

- No SQL migration and no DB schema bump. Existing campaigns have no `character_copies` and read
  the library rows exactly as before.
- **Behaviour change for existing story rows:** sheet-derived values (max HP, AC, abilities,
  level, proficiency and others) now come from the campaign's card, not the frozen row. A campaign
  whose shared NPC card was edited after the NPC was first hurt will now see that edit. This is the
  intended new rule (ADR-016).
- An older build opening the database ignores copies and plays the library cards. It keeps the
  copies, because every campaign-row writer spreads the payload. Bundles are format 9, which older
  builds refuse.
- Rollback: remove the entry points. Copies left in campaign rows are ignored by older code.

## Decisions Made Autonomously

1. **How a campaign gets its own copy (research Q1).** Choice: option (b). The copy is stored on
   the campaign row under `character_copies` and keeps the character's ID. It is made on the first
   save from a campaign editor. Every campaign-scoped read goes through one seam, `CampaignCards`.
   The turn engine reaches it through `LocalTurnStore.character(campaignId, id)`. Rationale:
   - (a), a new row with a new ID, would have to re-key `mechanical_states`, `npc_states`, fact
     owners, `lore.character_id`, places and every snapshot and turn of the campaign. It would also
     put the copy in other campaigns' "Add an NPC" candidates with a duplicate name.
   - (c), editing in place when unshared, breaks binding decision 1, because the row *is* the
     library.
   - (b) needs no SQL migration: campaign rows are JSON, and every writer spreads the payload. Copies
     are deleted with the campaign and travel inside the campaign row. The turn engine's reads all
     have the campaign ID, so the signature change lets the compiler find every one.

   Revisit if: copies make campaign rows heavy (large lorebooks). Then move them to a
   campaign-scoped table (schema v10) behind the same `CampaignCards` seam.
2. **Frozen story-row copies of sheet stats (Q2, binding decision 2).** Choice: decide at read
   time. A character's campaign state is the campaign card's `mechanical`, with
   `hit_points_current`, `conditions`, `audit_history`, `inventory` and `resources` taken from the
   story row when one exists (`campaignMechanicalState`). Saving an edit does not rewrite story
   rows, except for a deliberate current-HP change (decision 4). Rationale:
   - the story only ever changes HP, conditions and the audit, so every other row field is a stale
     copy;
   - reading it from the card makes a level-up, a new max HP, AC, ability scores or proficiency
     count in the very next turn;
   - it keeps snapshot restores consistent: a restore reverts HP and conditions, and the edit stays.

   Revisit if: the engine starts changing other fields. Add them to `storyTrackedMechanicalKeys`.
3. **Inventory and resources.** Choice: treated as story-tracked. When a story row exists, they come
   from the row and an edit does not change them. They come from the card only before the story has
   a row. Rationale: binding decision 2 lists inventory and resources among the values the sheet
   edit must not change. Nothing in the prompt or checks reads them today. The #514 view shows
   equipment and spell slots from the sheet, so a level-up still shows there. Revisit if: the player
   expects new equipment or more spell slots to replace the story's copy. Then move those keys to
   the card side, or add an explicit "reset from sheet" action.
4. **Current hit points in the editor.** Choice: the editor's **Current hit points** field is
   seeded with the campaign's current HP (from the story row) in rules campaigns. If the player
   saves a different value, that is a change on purpose. It is written to the story row in the
   same transaction, with conditions and audit kept and no audit entry. An unchanged value writes
   nothing. Rationale: the acceptance criterion says story state is "kept unless I change it on
   purpose". Without the seed, the editor would show a stale card value that is silently ignored.
   Revisit if: an audit entry ("edited by the player") is wanted in the story's record.
5. **Max HP lowered below current HP.** Choice: current HP is clamped to the new max. The editor
   already does this visibly in its Current hit points field before saving (`applySheet`,
   `_writeSheet`), so the save writes the clamped value to the story row. `campaignMechanicalState`
   also clamps at read time for any other path, such as an import. Rationale:
   `MechanicalState.validate` rejects current above max, and the clamp shows in the field before
   Save, so it is not silent. Revisit if: the player wants current HP kept above the max
   (temporary HP), which needs a model change.
6. **Campaign NPCs' existing Edit (Q3).** Choice: it edits only this campaign's copy through the
   same launcher. It shows with Advanced features on and off. Remove stays advanced-only. The class
   doc and `docs/platform-support.md` no longer say an edit changes every campaign. Rationale: one
   consistent rule in the app (orchestrator guidance), and binding decision 3. Removing a character
   is not editing. Revisit if: simple mode should hide Campaign NPCs' Edit and rely on the
   Characters view only.
7. **Name clashes on edit (Q4).** Choice: saving refuses a name that another of the campaign's
   characters has, using their campaign cards, case-insensitive and trimmed. It uses the cast's
   wording: "Another character in this campaign is already called X. Rename one so the story can
   tell them apart." Keeping the character's own name is fine. Rationale: the turn engine
   identifies and targets characters by name (`_cast` skips duplicate names), so a clash would
   silently drop an NPC from the story. Revisit if: duplicate names become supported.
8. **Resume campaign entry (Q5).** Choice: an **Edit characters** icon on every campaign row, in
   simple and advanced mode, gated by the existing `idle` flag like Export and Delete. It opens a
   new `CampaignCharactersPage`, which reuses `CharactersView` (titled "Edit characters") with an
   Edit button per character. Play is not started. The simple-mode test changes from "Delete only"
   to "Edit characters and Delete". Rationale: the issue's acceptance requires it without starting
   play, and binding decision 3 requires simple mode too. Reusing the sheet view shows what will be
   edited and adds no new list UI. Revisit if: the player wants a compact name-only list or the
   action under an overflow menu.
9. **Play-screen busy rule and routing (Q6).** Choice: the Edit button in each Characters header
   is wrapped in a `ListenableBuilder` on the conversation controller, so it is disabled while a
   turn plays and enables when it ends, even inside an open bottom sheet or docked panel. The
   editor is pushed over the open sheet or panel, which stays open. On return the view refreshes,
   and after a save the conversation reloads when not busy (the `_openCast` pattern). Rationale:
   this is the issue's busy rule ("same as the other play-screen edits"). Staying in the view keeps
   context. The typed text is on the page state, so it survives a push. While the editor route is
   on top, the composer cannot start a turn. Revisit if: the sheet should close before the editor
   opens.
10. **Lorebook after an edit (Q7).** Choice: no new review step. As the NPC edit does today, if the
    lorebook review changed during the edit (via the card details' Lorebook section or an import),
    its places and lore are re-copied into this campaign from the campaign copy
    (`CampaignCards.copyLorebook`). This applies to all three roles, and nothing is removed.
    Rationale: it keeps the existing NPC behaviour and applies it consistently. Orchestrator
    guidance says no re-review unless the code requires it. Revisit if: removing places or lore
    after a review change is wanted.
11. **Import, Randomize and Generate in the campaign editor (Q8).** Choice: kept, unchanged. The
    `CampaignCopyStore` forces the saved ID to the campaign character's ID, and the slot fixes the
    role, so a replaced draft still saves as this campaign's copy and never creates a library row.
    The name-clash check applies. Rationale: the issue asks for "the same editor and checks as
    character creation". Keeping them needs no editor change, and forcing the ID removes the only
    risk (an `id`-less draft creating a new row). Revisit if: players replace characters by
    accident. Then add an `allowReplace` flag to `CharacterSetupPage` for campaign edits.
12. **Advanced features off (binding decision 3).** Choice: the same full editor in both modes.
    `CharacterSetupPage` with `initial` already ignores `advancedFeatures`. Edit shows on the play
    screen, on Resume campaign and in Campaign NPCs in both modes. Revisit if: never. This is
    binding.
13. **Bundle format.** Choice: bump to format 9. An 8→9 upgrade step changes nothing, so format 8
    and older import with no copies. Export keeps only the copies of bundled characters (a removed
    NPC's copy stays on the device). Validation refuses copies that name a non-member, a different
    role or a mismatched `id`. Import renames keys and `id` with the character ID map. A merge keeps
    the device's copies. `databaseSchema` stays 9. Rationale: this follows the repo's rule that a
    build which would import data wrongly must refuse the file (format 4 and 5 precedent). An older
    build would keep copies under stale IDs after a rename. Revisit if: one-way compatibility with
    older builds matters more. Then write format 9 only when a bundle has copies.
14. **No DB schema bump.** Choice: none. Rationale: no SQL change, and older builds keep the key
    (every writer spreads). They only ignore it, playing the library card, which loses nothing.
    The v9 precedent bumped only to stop data being stripped. Revisit if: a downgraded build
    silently playing unedited cards is judged unacceptable. Then bump to v10 with a no-op upgrade.
15. **Wiring.** Choice: no new constructor params on `ConversationPage` or `ResumeCampaignPage`, and
    no `main.dart` change. Edit appears when both `characters` (#514) and `cast` are passed.
    `CampaignCastService` exposes `cards` and already carries the editor's `CampaignStore`,
    generators and suggesters. Rationale: the smallest wiring, using services both pages already
    get. Revisit if: a screen needs Edit without Campaign NPCs. Then add an explicit `cards` param.
16. **Removed and re-added NPCs, and candidates.** Choice: removing an other NPC keeps its copy, as
    it keeps the story state. Re-adding uses the copy. `add` checks role and name against the
    campaign card. "Add an NPC" candidates still list library rows and names. Deleting a campaign
    deletes its copies with the row. Rationale: this is consistent with "kept in case they join
    again", and candidates are the library by definition. Revisit if: players want removed NPCs'
    copies offered elsewhere.
17. **Existing campaigns' behaviour change.** Choice: accept it. Sheet values now follow the card
    for campaigns whose story rows were frozen before #515. Amend ADR-012 and
    `docs/platform-support.md:289-293`, and add ADR-016. Rationale: it is the only way an edit takes
    effect next turn (the issue's core ask), and no story value is lost. Revisit if: a player
    reports a changed max HP in an old campaign. Then a one-time freeze could be offered.
18. **Snapshot restore.** Choice: a restore does not revert card edits. Snapshots keep engine state
    only, as today. Rationale: copies live on the campaign row, not in engine tables. Putting card
    copies in every per-turn snapshot would multiply storage. Revisit if: players expect "restore"
    to undo edits.
19. **Resume campaign while a turn might finish in the background.** Choice: no extra busy gate on
    Resume campaign, like its existing Restore snapshot and Delete. Rationale: the play screen's
    controller cancels its stream on dispose (`conversation_controller.dart:468-473`), and no play
    screen is open there. Revisit if: background turns are added.
20. **Saved-character library writes.** Choice: after this change only campaign creation and an
    import write `characters` rows. The import's Replace still overwrites the device's rows for the
    campaign's characters, which is pre-existing and out of scope. Rationale: binding decision 1
    covers edits. Changing import semantics is a separate decision. Revisit if: Replace should
    write copies instead.
21. **Test placement.** Choice: new `test/campaign_cards_test.dart` (seam and save) and
    `test/campaign_character_editing_test.dart` (UI flows). Campaign-state cases go in
    `test/hit_points_test.dart` and bundle cases in `test/campaign_portability_test.dart`.
    Rationale: this follows #514's split by service vs. widgets and existing suite ownership.
    Revisit if: reviewers prefer fewer files.
22. **Motz SOPs.** Choice: the network-share SOPs (.NET/WPF) are not applied. This Flutter repo
    follows its own ADRs and docs and the storybook theme. This is the same decision as #514
    Decision 15. Revisit if: the implementer must read them anyway.

## References

- Issue: mthous72/AzeRPG#515; related #514 (Characters view).
- Research: `thoughts/shared/research/2026-12-12-issue-515-edit-characters-research.md`
- Related plans: `thoughts/shared/plans/2026-12-12-issue-514-play-sheets-plan.md` (Q3 seam, Q5,
  Q6, Q8, Q12), `thoughts/shared/plans/2026-12-10-issue-406-dnd5e-character-sheets-plan.md:664`.
- Patterns:
  - `lib/screens/conversation_page.dart:506-516` (`_openCast`);
  - `lib/screens/campaign_cast_page.dart:164-187` (edit and lorebook re-copy);
  - `lib/services/portable/campaign_porter.dart:440+` (`_withIds`);
  - `lib/engine/src/sheet_derivation.dart:283-318` (`sheetMechanical` keeps or clamps HP).
