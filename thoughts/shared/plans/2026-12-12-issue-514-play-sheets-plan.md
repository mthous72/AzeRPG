---
date: 2026-12-12
issue: "#514 feat: see my character's and NPCs' sheets from the play screen"
branch: feat/issue-514-play-sheets
research: thoughts/shared/research/2026-12-12-issue-514-play-sheets-research.md
status: ready
---

# Characters view on the play screen (#514) Implementation Plan

## Overview

Add a read-only **Characters** view to the play screen. It lists the campaign's player character,
then the primary NPC, then the other campaign NPCs. Each one is shown as a sheet with the numbers
that matter in a fight. The view reads only local rows and the bundled SRD rules, so it works
offline and while a turn plays. It is available in simple and advanced mode and takes one tap on
phones and desktop. On narrow and medium windows it opens as a bottom sheet over the story, like
the recap. On wide windows it docks beside the story. Each character's header has a slot for an
action, and the view can be refreshed, so #515 can add **Edit** without reworking it.

All paths are relative to the worktree root; `client/lib/` = `lib/`, `client/test/` = `test/`.

## Current State Analysis

- Play actions are built in `_appBarActions` (`lib/screens/conversation_page.dart:602-693`). Each
  action exists only when its optional service is passed, and is a `_PlayAction` (:833). It shows
  as an icon, or as a `MenuItemButton` under `_MoreActions` (:855). `unlessBusy` (:604) disables
  every action except Recap and Last prompt while a turn plays.
  - Wide layout (≥ 720 px): outline, NPC state, Campaign NPCs, style, limits, model, Last prompt,
    Recap, Journal, Places, Map, Reload.
  - Compact layout (< 720): Recap, Journal and Map icons, plus More with
    `[Places, Reload] | [outline, NPC state, NPCs] | [style, limits, model, Last prompt]`.
  - Simple mode: Recap, plus More with `[Campaign NPCs, Reload]`.
- #424 measured the phone app bar. Four 48 px buttons (three icons plus More) leave "Play" 88 px at
  320 px (`thoughts/shared/plans/2026-12-11-issue-424-play-screen-phone-overflow-plan.md:37,262`).
  A fifth button would leave it 40 px.
- The recap fly-out (`lib/screens/widgets/recap_flyout.dart`) is a self-contained
  `ListenableBuilder` button. It opens a `showModalBottomSheet(useSafeArea: true)` with a title row,
  a close button and a scrolling body.
- The body (`conversation_page.dart:707-823`) is a single `Column`: capped rows, the story list in
  an `Expanded`, more capped rows, then `_Composer`. Nothing sits beside the story today. The story
  list is "always wrapped, so the tree keeps its shape and the list its scroll position" (:767).
- `_input` (:169) is owned by the page state. Routes and sheets pushed over the page do not clear
  it. It is cleared only by a successful send.
- Campaigns point to rows in the device's shared `characters` table: `user_character_id`,
  `primary_npc_id` (which may be empty, #432) and `additional_npc_ids`
  (`lib/services/campaigns/local_campaign_store.dart:94-104`). There is no per-campaign copy of a
  card yet. Story values live in `mechanical_states` rows keyed `campaignId:characterId`. A row
  exists only after the story first changes that character
  (`lib/services/turns/device_turn_engine.dart:901-922`). The engine changes only current hit
  points and conditions (`lib/engine/src/mechanics.dart:46-53`). Inventory, resources, AC and the
  other fields in a story row are copies of the card's `mechanical`.
- A sheet is at `extensions.character_sheet`. `characterSheetOf` (`lib/engine/src/character_sheet.dart:243`)
  never throws. Its numbers come from `deriveSheet(sheet, rules)`
  (`lib/engine/src/sheet_derivation.dart:124`), which throws `InvalidInputError` when the sheet
  names a class, species or background the rules do not have. The rules come from the bundled
  asset through `SrdRulesLoader.shared.load()` (`lib/services/srd_rules_loader.dart`), so they
  work offline. `SrdRules` provides skill names, spell names and levels, and weapon damage
  (`lib/engine/src/srd_rules.dart:35,276-330`). `deriveSheet` does not model weapon attack
  bonuses.
- `CampaignCastService.load` (`lib/services/campaigns/campaign_cast_service.dart:153`) reads the
  campaign and the characters, but returns only the other NPCs and the primary NPC's name. It
  also does mutations and is busy-gated.
- `ResumeCampaignPage` builds its own `ConversationPage` (`lib/screens/resume_campaign_page.dart:417-434`).
  It already omits `directorMode` and `defaultModels`, which is a gap that existed before this
  plan and is left alone.
- Tests: `test/play_screen_layout_test.dart` lists every action (`_labels` :46, `_phoneIcons` :62,
  `_simpleIcons`, `_simpleMenu`, `_target` :494, busy test :136, "every action opens" :239,
  simple mode :273, `_pumpPlay` :621). `test/engine/srd_support.dart` has `loadSrdRules()` and
  `sheetJson(...)`. `test/support/sheet_builder_driver.dart:29` has `fileRulesLoader()`.
  `test/support/campaign_rows.dart` saves Ari (`user-<id>`) and Edrin (`npc-<id>`).

## Desired End State

1. A **Characters** button (tooltip `Characters`, key `open-characters`, icon
   `Icons.assignment_ind_outlined`) appears on the play screen whenever the new service is passed:
   - in simple mode as an icon next to Recap, at every width;
   - in the compact layout as an icon (Recap, Characters, Journal, then More; Map moves into More
     beside Places);
   - in the wide layout right after Recap.

   It is never disabled while a turn plays.
2. Below 1120 px it opens a modal bottom sheet (key `characters-view`) up to 90% of the height,
   titled **Characters**, with a close button (`close-characters`). At 1120 px and wider it toggles
   a 360 px panel (same key) docked at the right of the story, with the same header. The panel
   stays open across turns until it is closed. Opening or closing it keeps the typed text, the
   focus and the story's scroll position.
3. The view lists the player character, then the primary NPC, then each other NPC in campaign order.
   Each has a header with the name, a role label (**Your character** / **Main NPC** / **NPC**) and
   an identity line such as "Level 3 Elf Wizard (Evoker)". The header has an empty trailing slot
   for #515.
4. A character with a sheet shows:
   - vitals: HP, AC, speed, proficiency bonus, initiative and hit dice;
   - conditions;
   - ability scores with modifiers;
   - saving throws, with the proficient ones marked;
   - all skills with bonuses, with the proficient ones marked;
   - spellcasting: save DC, attack bonus, slots, cantrips, and spells by level with
     prepared/not prepared;
   - features: class and subclass features by level, species traits and the origin feat;
   - equipment: equipped first, weapons with damage, gold;
   - proficiencies;
   - other resources;
   - the card's description at the end.

   HP and conditions come from the story's `mechanical_states` row when there is one. Otherwise
   they come from the sheet (HP max/max, no conditions).
5. A character with no usable sheet shows its card text (description, personality, goals). If it
   has story or card mechanics, it also shows them in the same sections, as far as the fields go.
6. When a turn ends, an open (or already loaded) view reloads, so new HP and conditions show
   without reopening it. `CharactersController.refresh()` is public for #515.
7. Works offline, needs no network, and appears in direct and offline modes.

Verify with `pwsh tools/check.ps1` from the worktree root, targeted `flutter test` runs in
`client/`, and the manual steps below.

### Key Discoveries:
- Only current HP and conditions are ever changed by the story (`mechanics.dart:46-53`). Every
  other field of a story row is a copy of the card. So "story values where tracked" means HP and
  conditions. Everything else comes from the sheet, which is fresher after an edit (relevant for
  #515).
- `deriveSheet` can throw, and the rules load can fail (rare, since the asset is bundled). Both
  must fall back per character, not fail the whole view.
- Tests can inject rules with `() async => loadSrdRules()` (`test/engine/srd_support.dart`) or
  `fileRulesLoader()`.
- A modal bottom sheet is a route, so the layout test's `handlePopRoute` closes it like the other
  actions. A docked panel is not a route.
- Keeping the body's first child at the same position and type (a `Row` whose first child is
  always the existing `Column`) keeps the composer and list state when the panel docks.

## What We're NOT Doing

- No editing, Edit button behaviour or campaign copies of cards. Those are #515. Only the header
  slot and `refresh()` are added.
- No change to how the engine tracks HP, conditions, inventory or resources. No writes at all.
- No weapon attack bonus or damage modifier math. `deriveSheet` does not model it; damage dice and
  type are shown.
- No spell text or feature text. The SRD data has names only (#406 decision).
- No persisted "panel open" preference.
- No change to `CampaignCastService`, `CampaignCastPage`, `NpcStatePage` or the status lines.
- ~~No fix for `ResumeCampaignPage` not passing `directorMode`/`defaultModels` (an existing gap).~~
  Amended at approval: this gap is fixed in Phase 3 (see Decision 16).
- No GitHub/Linear posting.

## Implementation Approach

1. Data first. A new read-only `CampaignCharactersService` returns ordered `PlayCharacter`s, with
   sheet, derived stats, story state and card state resolved, and the rules. A pure
   `playSheetOf(...)` turns one character into titled sections of display lines. Both can be
   unit-tested without widgets.
2. The view next: a `CharactersController` (ChangeNotifier: load, refresh, error) and the widgets
   (sheet card, list, bottom sheet, docked panel).
3. Then the play screen: the button in every layout, the docking, the refresh after a turn ends,
   the wiring and the docs.

Each phase leaves `tools/check.ps1` green.

---

## Phase 1: Read-only characters service and sheet model

### Overview
Load a campaign's characters in play order, with everything the view needs, and build display
sections from each one. No UI.

### Changes Required:

#### 1. Service
**File**: `lib/services/campaigns/campaign_characters_service.dart` (new)
**Changes**:

```dart
/// Where a character stands in the campaign (#514).
enum PlayCharacterRole { player, primaryNpc, npc }

/// One of a campaign's characters as the play screen's Characters view
/// shows it (#514). Read-only.
class PlayCharacter {
  const PlayCharacter({required this.id, required this.role, required this.card,
      this.sheet, this.stats, this.sheetNote, this.story, this.cardState});
  final String id;
  final PlayCharacterRole role;
  /// The card's JSON as stored.
  final Map<String, dynamic> card;
  /// The D&D sheet, or null when the card has none (or an unreadable one).
  final CharacterSheet? sheet;
  /// The sheet's numbers; null without a sheet or when they cannot be worked out.
  final SheetStats? stats;
  /// Why [stats] is null although [sheet] is not, shown to the player.
  final String? sheetNote;
  /// What the campaign's turns left (`mechanical_states`), or null when the
  /// story has not changed this character yet.
  final MechanicalState? story;
  /// The card's own `mechanical`, or null when absent or unreadable.
  final MechanicalState? cardState;
  String get name => jsonText(card['name']);
}

class CampaignCharacters {
  const CampaignCharacters({required this.characters, this.narrative = false, this.rules});
  /// Player character, primary NPC, then the other NPCs in campaign order.
  final List<PlayCharacter> characters;
  /// Narrative play style: no hit points or conditions are tracked.
  final bool narrative;
  /// The SRD rules, or null when they could not be loaded.
  final SrdRules? rules;
}

class CampaignCharactersService {
  CampaignCharactersService(this._database, {Future<SrdRules> Function()? rules})
      : _rules = rules ?? SrdRulesLoader.shared.load;

  /// Throws a [CastException] when the campaign is not on this device.
  Future<CampaignCharacters> load(String campaignId);

  /// The card [campaignId] plays [characterId] with. Today this is the
  /// device's saved character. #515 may make it the campaign's own copy;
  /// every read in this service goes through here.
  Future<Map<String, dynamic>?> cardOf(String campaignId, String characterId);
}
```

Rules for `load`:
- Read the campaign row. If it is missing, throw `CastException('This campaign is not on this device.')`.
- Order: `user_character_id`; then `primary_npc_id` when it is a non-empty string; then
  `additionalNpcIds(campaign)`, keeping only rows whose `role` is `npc` and skipping ids already
  listed. A missing row is skipped.
- The rules are loaded once per `load`, only when at least one card has a sheet. On failure the
  rules are null, and each sheet character gets `sheetNote` "The rules data could not be loaded,
  so this sheet's numbers are not shown."
- `deriveSheet` throwing `InvalidInputError` gives `stats` null and `sheetNote` "This sheet names a
  class, species or background this app does not know, so its numbers are not shown."
- `story` = `EngineStateStore(db).mechanicalState(campaignId, id)`. `EngineValueError` or
  `TypeError` gives null.
- `cardState` = `MechanicalState.validate(card['mechanical'])` when it is a Map. Errors give null.
- `narrative` = `campaignPlayStyle(campaign) == PlayStyle.narrative`.
- Never writes.

#### 2. Display model
**File**: `lib/services/campaigns/play_sheet.dart` (new)
**Changes**: pure functions, no Flutter imports.

```dart
class PlaySheetSection {
  const PlaySheetSection(this.id, this.heading, this.lines);
  /// Stable id for keys and tests: vitals, conditions, abilities, saves,
  /// skills, spells, features, equipment, proficiencies, resources, about.
  final String id;
  final String heading;
  final List<String> lines;
}

class PlaySheet {
  const PlaySheet({required this.roleLabel, this.identity, this.note,
      required this.sections});
  final String roleLabel;          // Your character / Main NPC / NPC
  final String? identity;          // "Level 3 Elf Wizard (Evoker)"
  final String? note;              // sheetNote, or the narrative note
  final List<PlaySheetSection> sections; // empty sections left out
}

PlaySheet playSheetOf(PlayCharacter character, {SrdRules? rules, bool narrative = false});
```

Content rules:
- **identity**: with a sheet, "Level N <Species> <Class> (<Subclass>)" using SRD names when the
  rules are loaded, else title-cased keys (the same logic as `_sheetSummary` in
  `character_card_editor_view.dart:118`, without the background). Without a sheet: "Level N" from
  the story or card state's `level` when set, else null.
- **vitals** (one line each):
  - `Hit points: C/M`. HP = story current/max when `story` has `hitPointsCurrent` and the campaign
    is not narrative. Otherwise the sheet max as `M/M`. Without a sheet, cardState's.
  - `Armor class`, `Speed: N ft.`, `Proficiency bonus +N`, `Initiative +N`, `Hit dice 3d6`. These
    come from stats, else from story ?? cardState, as far as they exist.
- **conditions**: story conditions, joined with commas. Not narrative. Left out when empty.
- **abilities**: `Strength 15 (+2)` × 6, from stats, else from the state's ability scores.
- **saves**: `Dexterity +5 (proficient)`, from stats with the sheet's proficiencies, else the
  state's `savingThrows`.
- **skills**: every skill in rules order, `Stealth +5 (proficient)`, from stats. Otherwise the
  state's `skills`, with keys title-cased.
- **spells** (casters only): `Spell save DC 13`, `Spell attack +5`, `Slots: 1st 4, 2nd 2`
  (stats.spellSlots), `Cantrips: Fire Bolt, Light`, then `Level 1: Magic Missile, Shield (not
  prepared)`. Names come from `rules.spell(key)`, falling back to the title-cased key.
- **features**: `Level 1: Spellcasting` … from `stats.levelFeatures`, then `stats.features`.
- **equipment**: from the sheet. Equipped items first with " (equipped)", quantity as "(x20)".
  Weapons get " — 1d8 slashing; Versatile, ..." from `rules.item(key)?.weapon`. Then `N GP`.
  Without a sheet, the state's inventory.
- **proficiencies**: `stats.proficiencies` joined with "; ", else the state's proficiencies and
  languages.
- **resources**: story ?? cardState resources, leaving out `spell_slots_*` when there is a sheet
  (the slots are shown under spells). Shown as `Rage: 2`.
- **about**: description, then `Personality: ...` and `Goals: ...` lines when present. With a sheet
  it comes last. Without a sheet it comes first ("card text first").
- **note**: `sheetNote`. In narrative campaigns, "This campaign is played without game mechanics,
  so hit points and conditions are not tracked."

#### 3. App wiring
**File**: `lib/services/app_services.dart`
**Changes**: `late final CampaignCharactersService campaignCharactersService =
CampaignCharactersService(database);`, with a doc comment (#514, read-only, offline).

### Success Criteria:

#### Automated Verification:
- [x] New `test/campaign_characters_test.dart`, group `service (#514)`, using `MemoryDatabase`,
      `saveCampaignRows` and `rules: () async => loadSrdRules()`:
  - order is player, primary, others;
  - an empty `primary_npc_id` is skipped;
  - a missing row, a non-NPC id in `additional_npc_ids` and a duplicate id are skipped;
  - a missing campaign throws `CastException`;
  - a sheet card gets `stats`;
  - an unknown class gives a `sheetNote` and null `stats`;
  - a rules loader that throws gives the rules note for sheet cards, and text cards are
    unaffected;
  - a story row's HP and conditions are returned as `story`;
  - the narrative flag is set;
  - the rules loader is not called when no card has a sheet;
  - nothing is written (the row count of every table is unchanged).
- [x] Group `play sheet (#514)` in the same file:
  - a level 3 wizard sheet gives the identity line with SRD names;
  - all 18 skills with proficient ones marked;
  - prepared and unprepared spells, and cantrips;
  - slots;
  - a weapon line with damage;
  - story HP `4/12` and `poisoned` override the sheet's `12/12`;
  - with no story row, `12/12` and no conditions section;
  - narrative hides conditions and story HP and sets the note;
  - a text card gives `about` first plus the mechanics sections from `cardState`;
  - empty sections are left out;
  - a bad sheet with a story row still shows the story vitals.
- [x] `pwsh tools/check.ps1` passes.

#### Manual Verification:
- [ ] None for this phase. It has no UI.

**Implementation Note**: pause after automated verification before Phase 2.

---

## Phase 2: Characters view widgets

### Overview
The controller and the read-only view, usable as a bottom sheet or a docked panel, with room for
#515's Edit action.

### Changes Required:

#### 1. Controller
**File**: `lib/screens/widgets/characters_view.dart` (new)
**Changes**:

```dart
/// Loads and holds a campaign's characters for the Characters view (#514).
class CharactersController extends ChangeNotifier {
  CharactersController({required this.campaignId, required this.service});
  CampaignCharacters? get characters;  // last good load
  bool get loading;
  String? get error;                   // "The characters could not be read."
  bool get hasLoaded;
  /// Loads, or reloads after a turn or an edit (#515). A reload keeps the
  /// last good list on screen while it runs, and keeps it on failure
  /// (error only when nothing was ever loaded). Concurrent calls coalesce
  /// (a call during a load schedules one more load after it).
  Future<void> refresh();
}
```

Notifies only while not disposed. The disposed state is guarded the way `ConversationController`
guards it.

#### 2. Widgets
**File**: same file.
**Changes**:
- `CharacterSheetCard({required PlayCharacter character, required PlaySheet sheet, Widget? action})`.
  It is a `Card` (key `character-sheet-<id>`). The header row (key `character-header-<id>`) holds
  the name (`titleMedium`), the role label and identity (`bodySmall`), and `action` at the end
  (#515 puts Edit there). Below it are the note (info icon, `bodySmall`) and each section (heading
  `titleSmall`, key `sheet-<id>-<section.id>`, lines as `Text`). Spacing uses `StorybookSpacing`.
  The colours and type come from the theme only (no literals), matching the recap sheet.
- `CharactersView({required CharactersController controller, required VoidCallback onClose, Widget? Function(PlayCharacter)? actionFor})`.
  It is a `ListenableBuilder`. The header row has the title **Characters** (`titleLarge`) and the
  close `IconButton` (`close-characters`, tooltip `Close`), matching the recap's header. The body
  is a scrolling list (key `characters-scroll`) of `CharacterSheetCard`s, built with
  `playSheetOf(c, rules: data.rules, narrative: data.narrative)`.
  - Before the first load: a `LinearProgressIndicator` (key `characters-loading`).
  - On error with nothing loaded: the message and **Try again** (`characters-retry`), which calls
    `refresh`.
  - With an empty list: "This campaign has no characters on this device."
  - `actionFor` is unused in #514 (null) and documented for #515.
- `Future<void> showCharacters(BuildContext context, CharactersController controller)`:
  `showModalBottomSheet(useSafeArea: true, isScrollControlled: true)` with the view inside
  `FractionallySizedBox(heightFactor: 0.9)`, key `characters-view`, and `onClose` popping. It calls
  `controller.refresh()` when opened if the controller has not loaded yet.
- `CharactersPanel({controller, onClose})`: the same `CharactersView` in a `SizedBox(width: 360)`
  with a leading `VerticalDivider`, and key `characters-view`. For the docked layout.

### Success Criteria:

#### Automated Verification:
- [x] New `test/characters_view_test.dart`, group `view (#514)`, pumping `CharactersView` in
      `MaterialApp(theme: storybookTheme())` with a real service on `MemoryDatabase` and file
      rules:
  - the cards appear in order Ari, Edrin, then an added NPC, with role labels;
  - a sheet card shows `sheet-<id>-skills` with "Stealth";
  - a text card shows its description;
  - the loading indicator shows before the first load;
  - the error and Try again show when the campaign is missing, and Try again reloads after the
    rows are saved;
  - `refresh()` after writing a story HP row shows the new HP without losing the list in between;
  - `actionFor` returning a button puts it in the header (a #515 seam test);
  - at 320×568 with system text 2.0 there are no overflow exceptions.
- [x] `pwsh tools/check.ps1` passes.

#### Manual Verification:
- [ ] None yet. The view is reachable only from Phase 3.

**Implementation Note**: pause after automated verification before Phase 3.

---

## Phase 3: Play-screen button, docking, refresh after a turn, wiring and docs

### Overview
Put the view on the play screen in every mode and width, dock it on wide windows, keep it
current, and wire the service through the app.

### Changes Required:

#### 1. Play screen
**File**: `lib/screens/conversation_page.dart`
**Changes**:
- New optional param `characters` (`CampaignCharactersService?`). Doc: "Opens the campaign's
  characters' sheets, read-only (#514). Null hides Characters."
- State:
  - `late final CharactersController? _characters` is created when the service is non-null and
    disposed in `dispose`;
  - `bool _charactersDocked = false`;
  - `bool _wasBusy = false`.
- `static const double _dockWidth = 1120;` with a doc comment saying the docked panel leaves the
  story at least 760 px.
- `_openCharacters({required bool dock})`:
  - when `dock`, toggle `_charactersDocked` and call `refresh()` if it has not loaded yet;
  - otherwise call `showCharacters(context, controller)`.
- Action: `final characters = _characters == null ? null : _PlayAction('Characters', Icons.assignment_ind_outlined, () => _openCharacters(dock: wide), key: const Key('open-characters'));`.
  It is **not** wrapped in `unlessBusy`. Comment: "It only reads, so a turn playing is fine." Here
  `wide = constraints.maxWidth >= _dockWidth`, passed into `_appBarActions` alongside `compact`.
- Order:
  - simple mode: `[recap, characters?.asIcon(), _MoreActions([[npcs, reload]])]`;
  - wide: `..., lastPrompt, recap, characters, journal, places, map, reload` (Characters right
    after Recap);
  - compact: `recap, characters, journal` icons, then More with
    `[placesAction, map, reload] | [outline, npc, npcs] | [style, limits, model, lastPrompt]`.

    Map moves into More so the bar keeps four buttons (#424's budget). When `characters` is null,
    the compact bar is exactly as today (Recap, Journal, Map). Map stays an icon in that case, so
    nothing changes for screens without the service.
- Update the `_appBarActions` doc comment and the `advancedFeatures` doc comment to mention
  Characters.
- Body: wrap the existing body `Column` as `Row(crossAxisAlignment: stretch, children: [Expanded(child: <existing Column>), if (_charactersDocked && wide && _characters != null) CharactersPanel(controller: _characters!, onClose: () => setState(() => _charactersDocked = false))])`.
  The `Row` is always present, so the composer, focus and list keep their state. When the window
  shrinks below `_dockWidth` while docked, the panel is just not shown (the flag is kept, and it
  comes back on widening).
- Refresh after a turn: in the existing controller listener (next to `_recheckAfterFailure`), when
  `_wasBusy && !_controller.busy && (_characters?.hasLoaded ?? false)`, call
  `unawaited(_characters!.refresh())`. Then update `_wasBusy`. Also refresh after `_openCast`
  returns (NPCs may have been added or edited).

#### 2. Wiring
**Files**: `lib/main.dart` (`ConversationPage(...)` at ~288 and `ResumeCampaignPage(...)` at ~328),
`lib/screens/resume_campaign_page.dart` (new optional `characters` param, passed to its
`ConversationPage` at ~417).
**Changes**: pass `services.campaignCharactersService`.

**Added at approval (amends Decision 16)**: `ResumeCampaignPage` also gains optional
`directorMode` (`DirectorModeStore?`) and `defaultModels` (`DefaultModelsService?`) params and
forwards them to its `ConversationPage`, and `main.dart`'s `_openResume` passes
`DirectorModeStore(services.database)` and `services.defaultModels`, as `_openConversation`
already does. So a campaign opened from Resume campaign shows the #510 default-models notice and
Last prompt (#471) like one opened after creation. Tested in
`test/resume_campaign_page_test.dart`, group `play screen services (#514)`: the #510 notice shows
when the campaign's models differ from the defaults, and the page passes the same director mode,
default models and characters service to `ConversationPage` (Last prompt and Characters show).

#### 3. Tests
**File**: `test/play_screen_layout_test.dart`
**Changes**:
- `_labels` gains `'Characters'` after `'Recap'`.
- `_phoneIcons = ['Recap', 'Characters', 'Journal']`.
- `_simpleIcons = ['Recap', 'Characters']`.
- `_target('Characters') => find.byKey(const Key('characters-view'))`.
- `_pumpPlay` passes `characters: CampaignCharactersService(db, rules: () async => loadSrdRules())`.
- The busy test also skips `'Characters'` among menu items (it is an icon on phones) and asserts
  the `open-characters` icon is enabled while busy.
- The wide-icon test covers Characters through `_labels`. The "every action opens" test covers it
  on phones through the bottom sheet (a route, so `handlePopRoute` closes it).

**File**: `test/characters_view_test.dart`, new group `play screen (#514)`:
- at 412×915, typing "my draft", tapping Characters and then `close-characters` leaves "my draft"
  in the field;
- at 1280×800 Characters docks the panel (no `BottomSheet`), the field keeps its text and focus,
  and a second tap or close removes it;
- at 1000×700 (wide but below the dock width) it opens a bottom sheet;
- while a hanging turn plays, Characters is enabled and opens;
- after the turn ends (`provider.never.close()`), with a story HP row written meanwhile via
  `EngineStateStore(db).saveMechanicalState`, the open panel shows the new HP;
- simple mode shows the Characters icon at 320×568 within the window;
- without the service there is no `open-characters`, and the compact bar still shows a Map icon.

**File**: `test/conversation_page_test.dart`: no change expected (no service, so no button).
Re-run it.

#### 4. Docs
**File**: `docs/platform-support.md`
**Changes**:
- New section `### Characters on the play screen` after "Other NPCs on the device" (~790). It
  covers:
  - the order of the characters;
  - what a sheet shows;
  - story HP and conditions versus sheet values (and that the engine tracks only those two);
  - text cards;
  - bottom sheet versus docked panel (1120 px);
  - enabled while a turn plays;
  - offline;
  - refresh after a turn;
  - narrative note;
  - read-only, with editing coming in #515.
- In the simple-mode play-screen bullet (~630), add **Characters** next to **Recap** as shown at
  every width.
- Note that on phones Map moved under More actions.

**File**: `docs/product/user-journeys.md`: if the play-screen journey (:52-53) lists the play
actions, add Characters.

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/play_screen_layout_test.dart test/characters_view_test.dart test/campaign_characters_test.dart test/conversation_page_test.dart test/recap_flyout_test.dart`
      passes.
- [x] `cd client; flutter test test/resume_campaign_page_test.dart test/simple_mode_memory_test.dart test/narrative_play_test.dart`
      passes.
- [x] `pwsh tools/check.ps1` passes (dart format, flutter analyze, the full flutter test suite).

#### Manual Verification:
- [ ] Desktop (≥ 1120 px), a campaign with a sheet character and an NPC card without a sheet:
  - one click on Characters docks the panel;
  - skills, saves, spells (prepared marked), features and equipment show with numbers;
  - the NPC shows its card text.
- [ ] Play a turn in which the character takes damage. The docked panel updates HP and
      conditions when the turn ends. The typed text in the input row is untouched throughout.
- [ ] Phone (Android or a narrow window): one tap on the Characters icon opens the bottom sheet;
      it scrolls; Close returns to the story with typed text intact; Map is under More.
- [ ] Simple mode (Advanced off): the Characters icon is next to Recap at every width and shows
      HP.
- [ ] Offline build (`-ProviderMode offline`) with airplane mode: Characters opens and shows
      sheets.
- [ ] While a turn is streaming, Characters opens and reads fine.

---

## Testing Strategy

### Unit Tests:
- Service ordering and filtering, missing campaign, sheet/stats/note resolution, rules-load
  failure, story vs card state, narrative flag, no writes (`test/campaign_characters_test.dart`).
- `playSheetOf` sections and lines: identity, vitals precedence (story HP over sheet), skills and
  saves marking, spells and prepared, slots, weapons, features, resources without spell slots,
  text card, narrative note, empty sections left out.

### Integration / widget Tests:
- View states (loading, error/retry, empty, list), refresh, the header action seam, small-screen
  overflow (`test/characters_view_test.dart`).
- Play screen:
  - button placement in wide, compact and simple layouts;
  - enabled while busy;
  - bottom sheet vs docked panel by width;
  - draft and focus kept;
  - refresh after a turn ends;
  - the layout suite's every-action-opens and in-window checks
    (`test/play_screen_layout_test.dart`).

### Manual Testing Steps:
1. Create a campaign with a level 3 wizard sheet as the player, a main NPC with a sheet and an
   imported NPC card without one. Open the play screen and then Characters.
2. Check the order, the identity lines, the numbers against the character editor's review, the
   prepared markers and the text card.
3. Take damage in a turn and watch HP and conditions update.
4. Repeat on a phone-width window and in simple mode, then offline.

## Performance Considerations

A load reads the campaign row, the `characters` table (as `CampaignCastService.load` already
does), at most 8 story rows and the cached SRD rules. The asset is decoded at most once per run.
`deriveSheet` is pure and cheap. A refresh runs only after a turn ends and only once the view has
been opened. It is async and unawaited, so it never delays play.

## Migration Notes

None. No schema, settings or bundle changes. Rollback removes the button and the service only.

## Decisions Made Autonomously

1. **Placement and simple mode (research Q1).** Choice: Characters is shown in simple mode as an
   icon next to Recap at every width. In the compact (< 720 px) advanced layout it is an icon:
   Recap, Characters, Journal, then More. Map moves into More next to Places. In the wide layout it
   comes right after Recap. Rationale: the user directs battles from this view, so it must be one
   tap on phones in both modes. #424 measured that four 48 px buttons leave "Play" 88 px at
   320 px, and a fifth would leave 40 px. Map is the least play-critical of the compact icons, and
   it sits naturally with Places. Revisit if: the player wants Map back as a phone icon. Then drop
   Journal to More instead, or accept a fifth icon and a truncated title.
2. **Wide screens: panel vs sheet (Q2).** Choice: at ≥ 1120 px the button toggles a 360 px panel
   docked at the right of the story, open until closed. Below 1120 px (phones, and medium windows
   such as 800–1119 px) it opens a modal bottom sheet up to 90% of the height, like the recap. The
   body is always wrapped in a `Row` so docking keeps the composer and list state. "Open" is not
   saved between visits. Rationale: the issue asks to glance and close, and allows "beside the
   story" on wide screens. Docking only where the story keeps ≥ 760 px avoids squeezing the story
   below the 720 px compact threshold. Revisit if: the player wants the panel remembered between
   visits, a different threshold, or the panel on the left.
3. **Data source (Q3).** Choice: a new read-only `CampaignCharactersService` (new optional
   `ConversationPage.characters` param, wired in `main.dart` and `ResumeCampaignPage`). It does not
   extend `CampaignCastService`. Every card read goes through `cardOf(campaignId, characterId)` so
   #515 can switch to campaign copies in one place. Rationale: the cast service is NPC management
   with mutations and is busy-gated. A separate read-only service keeps the "safe while a turn
   plays" contract clear and gives #515 a clean seam. Revisit if: #515 puts campaign-copy reads in
   `CampaignCastService`. Then have this service delegate to it.
4. **When numbers cannot be derived (Q4).** Choice: per character, never for the whole view. If
   `deriveSheet` throws, or the rules fail to load, the character shows the identity line from the
   sheet's keys, a one-line note saying why the numbers are missing, and whatever the story or card
   mechanics provide (HP, AC, abilities, skills, saves, inventory), plus the card text. A missing
   campaign shows an error with Try again. A missing character row is skipped. Rationale: during a
   fight partial information beats an error, and the card's own `mechanical` usually holds the
   numbers the sheet wrote. Revisit if: players find the fallback numbers confusing next to the
   note.
5. **Which story values override the sheet (Q5).** Choice: only current/maximum HP and conditions
   come from the campaign's `mechanical_states` row. Everything else (abilities, AC, speed,
   proficiency, saves, skills, spells, slots, features, equipment, proficiencies) comes from the
   sheet's derived stats. Other resources come from story ?? card state. Cards without a sheet use
   story ?? card state for everything. Rationale: the engine changes only current HP and
   conditions (`mechanics.dart:46-53`). Every other field of a story row is a stale copy of the
   card, and the sheet is fresher after an edit (#515). Revisit if: the engine starts tracking
   inventory, resources or spell-slot spending. Then show those from the story too.
6. **Live refresh (Q6).** Choice: yes. When a turn ends (busy goes true → false) and the view has
   loaded once, `CharactersController.refresh()` runs, so an open bottom sheet or docked panel
   updates in place and keeps showing the last list while loading. It also refreshes after
   Campaign NPCs closes. `refresh()` is public for #515's after-edit reload. Rationale: the docked
   panel stays open across turns, and stale HP mid-battle would mislead. Revisit if: refreshes
   cause visible flicker or cost on slow devices.
7. **Simple mode and narrative play style (Q7).** Choice: the full sheet, HP and conditions
   included, in both simple and advanced mode (`advancedFeatures` is not consulted). In a
   narrative-style campaign the sheet's numbers still show, but story HP and conditions are not.
   HP shows the sheet's maximum, with the note "This campaign is played without game mechanics, so
   hit points and conditions are not tracked." Rationale: the user directs battles from this view
   in simple mode, and the issue asks for HP. Narrative campaigns track no mechanics, so story
   values there would be stale. Revisit if: simple-mode players find the full sheet too much. A
   "key numbers only" collapse could be added.
8. **Busy rule.** Choice: Characters is never disabled while a turn plays, like Recap and Last
   prompt. Rationale: it only reads local rows. #515's Edit will be gated separately in its header
   slot. Revisit if: reads during a turn's write ever show a half-written state. The local DB
   writes a turn in one transaction, so this is not expected.
9. **Skills and saves listing.** Choice: all 18 skills and all 6 saves with bonuses, the
   proficient ones marked "(proficient)", in rules order. This matches the builder's review.
   Rationale: the issue asks for skills "with their bonuses". Unproficient bonuses matter for
   checks too. Revisit if: the player wants only proficient skills, or proficient ones first.
10. **Weapons.** Choice: show damage dice, damage type and properties from the SRD item. No attack
    bonus. Rationale: `deriveSheet` explicitly does not model weapon attacks or damage, and the
    weapon-proficiency data is free text, so a to-hit number could be wrong. Revisit if: the player
    wants to-hit bonuses. That needs an engine change in `sheet_derivation.dart` with tests.
11. **Card text for sheet characters.** Choice: a character with a sheet shows the description,
    personality and goals in an "About" section at the end. A card without a sheet shows them
    first, followed by any mechanics sections. Rationale: fight information first when there is a
    sheet. The text card is the main content when there is not. Revisit if: long descriptions push
    the sheets apart too much. Then truncate them to a few lines.
12. **Header slot for #515.** Choice: `CharacterSheetCard.action` and `CharactersView.actionFor`
    exist but are unused (null) in #514, with a widget test proving a supplied action renders in
    the header. Rationale: the user asked for a design that lets #515 add Edit cleanly, without
    implementing editing. Revisit if: #515 prefers a per-card overflow menu. The slot accepts any
    widget.
13. **Characters included.** Choice: the player character, the primary NPC (when set) and the
    `additional_npc_ids` rows whose role is NPC, in campaign order. Other characters the story
    merely mentions are not included. Rationale: the issue's scope is "the cards in this campaign",
    and it matches `CampaignCastService` filtering. Revisit if: story-created NPCs get cards later.
14. **Test placement.** Choice: two new test files (`test/campaign_characters_test.dart` for
    service and model, `test/characters_view_test.dart` for widgets and play-screen behaviour),
    plus updates to `test/play_screen_layout_test.dart`. Rationale: a new feature with its own
    service, where the layout suite already owns the action lists. Revisit if: reviewers prefer the
    play-screen cases inside `conversation_page_test.dart`.
15. **Motz SOPs.** Choice: the network-share SOPs (.NET/WPF) were not applied. This is the Flutter
    AzeRPG repo, which follows its own ADRs and docs and the storybook theme
    (`lib/theme/storybook_theme.dart`). Revisit if: the implementer is required to read them anyway
    before code changes.
16. **Existing Resume gap.** Original choice: pass the new service through `ResumeCampaignPage`, but
    do not fix its missing `directorMode`/`defaultModels` pass-through. **Amended at approval:** the
    user approved the plan with this gap fixed in #514. `ResumeCampaignPage` takes and forwards
    `directorMode` and `defaultModels`, `main.dart` passes them, and tests cover the #510 notice
    and the pass-through (see Phase 3, Wiring).

## References

- Issue: mthous72/AzeRPG#514; follow-up #515 (edit from play).
- Research: `thoughts/shared/research/2026-12-12-issue-514-play-sheets-research.md`
- Related plans: `thoughts/shared/plans/2026-12-11-issue-419-recap-flyout-plan.md`,
  `2026-12-11-issue-424-play-screen-phone-overflow-plan.md`,
  `2026-12-11-issue-471-last-prompt-view-plan.md`
- Patterns:
  - `lib/screens/widgets/recap_flyout.dart` (fly-out);
  - `lib/screens/character_sheet_builder_page.dart:635-699` (sheet review);
  - `lib/screens/character_card_editor_view.dart:118` (identity line);
  - `lib/services/campaigns/campaign_cast_service.dart:153,302` (cast reads, story fallback);
  - `lib/engine/src/sheet_derivation.dart:124` (`deriveSheet`).
