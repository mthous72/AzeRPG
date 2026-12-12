---
date: 2026-12-12T18:00:31-05:00
researcher: mhouston-motzengineering
git_commit: 3f2f7ef8b9ed34397c84457253b4b42c4a1f6da4
branch: feat/issue-514-play-sheets
repository: AzeRPG
topic: "#514 — see my character's and NPCs' sheets from the play screen"
tags: [research, codebase, play-screen, conversation-page, character-sheet, sheet-derivation, mechanical-state, campaign-cast, recap-flyout]
status: complete
last_updated: 2026-12-12
last_updated_by: mhouston-motzengineering
---

# Research: #514 — see my character's and NPCs' sheets from the play screen

**Date**: 2026-12-12T18:00:31-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: 3f2f7ef
**Branch**: feat/issue-514-play-sheets
**Repository**: AzeRPG

## Research Question
GitHub issue #514: a read-only **Characters** play-screen action showing the campaign's cards (player character, primary NPC, other NPCs) with class/level/species, abilities, AC/HP/speed/proficiency, skills, saves, spells (prepared marked), features, equipment, conditions and resources; story values (MechanicalState) where tracked, else sheet values; text card when no sheet; opens over the story like the recap (side panel on wide); works while a turn plays and offline; closing keeps the typed text. Editing is #515.

## Summary
- The play screen (`client/lib/screens/conversation_page.dart`) builds its app-bar actions in `_appBarActions` (:602-693) from optional services; each is a `_PlayAction` (:833) shown as an icon (wide) or a `MenuItemButton` under `_MoreActions` (:855, compact < 720 px). All actions except Recap and Last prompt are wrapped in `unlessBusy` (:604), which disables them while a turn plays. Simple mode (:663) shows Recap plus a More menu with Campaign NPCs and Reload.
- The recap fly-out (`widgets/recap_flyout.dart`) is a `showModalBottomSheet` with a title row, close button (`Key('close-recap')`) and a scrolling body; the button is always enabled while busy because reading changes nothing.
- The typed text lives in `_input` (a `TextEditingController` owned by `_ConversationPageState`, :169); routes and sheets pushed on top do not rebuild or clear it.
- A sheet is stored as JSON at `character['extensions']['character_sheet']` and holds only choices/keys. Numbers (skills, saves, AC, HP, prof. bonus, features) come from `deriveSheet(sheet, SrdRules)` (`sheet_derivation.dart:124`), which needs the SRD rules loaded asynchronously from a bundled asset (offline). Story values live in `MechanicalState`, per `campaignId:characterId`, via `EngineStateStore.mechanicalState`.
- No existing service returns player + primary NPC + other NPC cards together. `CampaignCastService.load` (:153) reads the campaign row and the `characters` table but keeps only the primary NPC's name and the player's name. No reusable read-only sheet widget exists; the closest is the private `_review` column in `CharacterSheetBuilderPage` (:635-699).

## Detailed Findings

### Play screen actions
- Constructor optional services (`conversation_page.dart:47-67`): `outlines`, `npcState`, `journal`, `places`, `cast`, `playStyle`, `contentLimits`, `modelSettings`, `models`, `providers`, `keyStore`, `textSize`, `directorMode`, `defaultModels`; null hides the action. `advancedFeatures` (:137) switches simple mode.
- Wiring: `main.dart:~288-300` (`ConversationPage(... cast: services.campaignCastService, npcState: services.npcStateService ...)`), also `:338` for the resume path; services built in `services/app_services.dart` (`campaignCastService` at :254). `ResumeCampaignPage` also declares `cast` (`resume_campaign_page.dart:85`).
- `_appBarActions` (:602): wide order = outline, NPC state, Campaign NPCs, Play style, Content limits, Model, Last prompt, **Recap**, Journal, Places, Map, Reload (:672-681). Compact (:683-692): Recap, Journal, Map icons + More with groups `[Places, Reload]`, `[outline, NPC state, Campaign NPCs]`, `[style, limits, model, Last prompt]`. Simple (:663-670): Recap + More `[Campaign NPCs, Reload]`.
- Busy rule: `unlessBusy` returns null while `controller.busy` (:604-605). Last prompt is exempt with the comment "It only reads what the controller holds, so a turn playing is fine" (:656-661). `RecapButton` is exempt (recap_flyout.dart:20-21). `_MoreActions` stays enabled while busy (:851-854).
- Other screens open via `Navigator.push(MaterialPageRoute)` (e.g. `_openCast` :448, `_openNpcState` :440); `_openCast` reloads the controller afterwards if not busy.
- Body layout: `compact = constraints.maxWidth < _compactWidth (720)` (:146, :701), same value as `OpenBook.spreadWidth` (`theme/open_book.dart:156`). Body is a `Column` of capped rows / `Expanded` story list / `_Composer` (:707-823). There is no side panel today. `controller.characterStatus` (status lines with a heart icon, advanced only, :739-750) comes from `_client.loadStatus` in `ConversationController.reload` (conversation_controller.dart:222-235).
- Typed text: `_input` (:169) passed to `_Composer` (:812); cleared only on successful send (:583) or set by `_dismissError` (:588-594).

### Recap fly-out pattern
- `RecapButton` (recap_flyout.dart:9-33) is a self-contained `ListenableBuilder` `IconButton` with `Key('open-recap')`, tooltip 'Recap'.
- `showRecap` (:36-41) = `showModalBottomSheet(useSafeArea: true)`; `_RecapSheet` (:45-108) is a Column: header row (title `titleLarge`, close `IconButton` `Key('close-recap')`), then `Flexible(SingleChildScrollView(Key('recap-scroll')))`, spacing from `StorybookSpacing` (`theme/storybook_theme.dart`); look from `bottomSheetTheme`.
- Plan history: `thoughts/shared/plans/2026-12-11-issue-419-recap-flyout-plan.md`.

### Character sheet data (engine)
- `CharacterSheet` (`engine/src/character_sheet.dart:135-237`, schema :141-191): `class`, `subclass?`, `level`, `species`, `species_detail`, `background`, `ability_method`, `base_scores`, `background_bonuses`, `improvements`, `skill_proficiencies`, `saving_throw_proficiencies`, `class_equipment`, `background_equipment`, `equipment` (`SheetItem` :73-90: item key, name, quantity, equipped), `gold`, `spells` (`SheetSpell` :93-106: spell key, `prepared` default true), `other_proficiencies`, `overrides`, `override_history`.
- `characterSheetKey = 'character_sheet'` (:21); `characterSheetOf(Map? character)` (:243-254) returns the sheet or null without throwing. `sheetIdentity` (:299) is rules-free.
- `deriveSheet(CharacterSheet, SrdRules) -> SheetStats` (`sheet_derivation.dart:124`); throws `InvalidInputError` for an unknown class/species/background. `SheetStats` (:45-108): level, abilityScores, modifiers, proficiencyBonus, savingThrows, skills, armorClass, hitPointsMaximum, hitDice, speed, initiative, spellSaveDc, spellAttackBonus, spellSlots, proficiencies, inventory, features, levelFeatures. Overrides applied via `pick` (:144-147). `finalScores`/`abilityModifier` in `ability_generation.dart:54,69` are pure. Spell slot resources use prefix `spell_slots_N` (:276). `sheetMechanical` (:283) writes stats into a card's `mechanical`.
- SRD rules: `SrdRules` (`engine/src/srd_rules.dart:333`) with `classNamed`, `speciesNamed`, `backgroundNamed`, `item`, `spell`, `skill` (:392-397); features/traits are plain name strings (`cls.level(n).features`, `species.traits`). Loader `SrdRulesLoader.shared.load()` (`services/srd_rules_loader.dart:14-23`) reads bundled asset `assets/srd/srd-5.2.1.json` via `rootBundle`, cached; screens inject it as `rulesLoader` (e.g. `character_setup_page.dart:87-88, :153`).
- Card model: `Character` (`engine/src/models.dart:429-467`) — name, role, `description`, `aliases`, `goals`, `personality`, `mechanical` (MechanicalState?), `extensions`. App-side wrappers `CharacterCard` (`services/characters/character_card.dart:99`) and `SavedCharacter` (:143).

### MechanicalState (story values)
- `models.dart:369-427`: ability_scores, armor_class, hit_points_current/maximum, level, proficiency_bonus, hit_dice, speed, saving_throws, skills (Map<String,int>), languages, proficiencies, inventory (List<String>), resources (Map<String,int>), conditions, audit_history.
- Stored per row id `'$campaignId:$characterId'` in `EngineTables.mechanicalStates`; read with `EngineStateStore(db).mechanicalState(campaignId, characterId)` (`services/engine_state_store.dart:196`). Engine fallback order (`services/turns/device_turn_engine.dart:908-922`): campaign copy, then card `mechanical`, then empty. `CampaignCastService._status` (:302-320) uses the same fallback to build an HP/conditions line via `DeviceTurnEngine.statusLine`.

### Campaign → cards
- Campaign row fields `user_character_id`, `primary_npc_id` (may be empty in simple mode, #432), `additional_npc_ids` (keys in `services/engine_campaign.dart:22,30,40`; `additionalNpcIds()` exported from `campaign_cast_service.dart:16`).
- `CampaignCastService.load` (:153) uses `_database.get('campaigns', id)` and `_database.list('characters')`; `CampaignCast` (:55) has `primaryNpcName`, `members` (`CastNpc(character: SavedCharacter, status)` :41), `candidates`, `narrative`, `hasPrimaryNpc`. `_userName` (:273) reads only the player's name. All reads are local DB, so offline.

### Existing displays
- `CharacterCardEditorView` (`screens/character_card_editor_view.dart:17`): editable `.form` / `.details`; `_CardDetails` (:420) lists sheet-written mechanics as raw pairs (:473-490); `_sheetSummary` (:118) gives "Level 3 Elf Wizard".
- `CharacterSheetBuilderPage` (`screens/character_sheet_builder_page.dart:27`): `_review(sheet, SheetStats?)` (:635-699) shows AC/HP/speed, saves, skills, spell slots, features (:682-683), proficiencies, inventory; private to the builder state.
- `CardImportReview` (`screens/widgets/card_import_review.dart:10`): read-only; name, description (4 lines), portrait, lorebook note.
- `NpcStatePage` (`screens/npc_state_page.dart:24`): NPC goals/knowledge/emotions etc.; no mechanics.

### Tests
- `client/test/conversation_page_test.dart`: pumps `ConversationPage` with no services (`open` :499, `openPage` :568); draft-kept test at :666; recap group :498 via `test/support/recap.dart:8`.
- `client/test/play_screen_layout_test.dart`: `_pumpPlay` (:621) sets view size and builds every service on one `MemoryDatabase` after `saveCampaignRows(db, 'c')`; `_labels` (:46, wide order), `_phoneIcons` (:62), `_menuLabels` (:488), `_wide`/`_phones` sizes (:71-73), `_openMore` (:519, `Key('play-more')`), `_target` (:494, label → page), "every action opens" (:239), busy test (:136: every item null while busy except Recap and Last prompt), simple mode (:273).
- Fakes: `test/support/fakes.dart` (`MemoryCampaignRepository` :40, `FakeCharacterStore` :463), `test/support/memory_database.dart:8`, `test/support/campaign_rows.dart:9` (creates Ari `user-<id>` and primary NPC Edrin `npc-<id>`). Real `NpcStateService(db)` / `CampaignCastService(db, characters: LocalCampaignStore(...))` used with `MemoryDatabase` (layout test :650). `test/recap_flyout_test.dart:26`.

### Docs
- `docs/platform-support.md`: simple-mode play-screen bullet (:630-638), advanced-features list (:536-544), "NPC state on the device" (:759), "Campaign NPCs" (:793), "Journal on the device" (:817).
- `docs/product/user-journeys.md:14, :52-53`; `docs/decisions/ADR-013-simple-mode.md:43, :113-114, :128`.

## Code References
- `client/lib/screens/conversation_page.dart:602-693` - `_appBarActions`, `unlessBusy`
- `client/lib/screens/conversation_page.dart:833-882` - `_PlayAction`, `_MoreActions`
- `client/lib/screens/widgets/recap_flyout.dart:36-108` - bottom-sheet fly-out
- `client/lib/engine/src/character_sheet.dart:243-254` - `characterSheetOf`
- `client/lib/engine/src/sheet_derivation.dart:124` - `deriveSheet`
- `client/lib/services/srd_rules_loader.dart:14-23` - offline asset loader
- `client/lib/services/engine_state_store.dart:196` - `mechanicalState`
- `client/lib/services/campaigns/campaign_cast_service.dart:153, :273, :302` - cast load, user name, status fallback
- `client/lib/screens/character_sheet_builder_page.dart:635-699` - `_review`
- `client/test/play_screen_layout_test.dart:46-73, :136, :239, :488-519, :621` - action-list tests

## Architecture Documentation
- Optional-service injection: each play action exists only when its service is passed; tests pass every service on a `MemoryDatabase`.
- Action labels double as tooltips/menu text, so tests find them by tooltip or `MenuItemButton` text.
- Read-only actions (Recap, Last prompt) are exempt from `unlessBusy`; actions that may change state are disabled while busy.
- Async rules data is injected via a nullable loader parameter with `SrdRulesLoader.shared` as default.
- Story state wins over card state: campaign `MechanicalState` → card `mechanical` → empty.

## Historical Context (from thoughts/)
- `thoughts/shared/plans/2026-12-11-issue-419-recap-flyout-plan.md` - recap fly-out design.
- `thoughts/shared/plans/2026-12-11-issue-424-play-screen-phone-overflow-plan.md` - compact app bar and More menu.
- `thoughts/shared/research/2026-12-10-issue-335-open-book-frame-research.md` - open-book frame / 720 px spread.
- `thoughts/shared/research/2026-12-10-issue-406-dnd5e-character-sheets-research.md` - sheet model origins.
- `thoughts/shared/research/2026-12-11-issue-431-simple-play-screen-research.md`, `2026-12-11-issue-436-add-npc-cards-research.md`, `2026-12-11-issue-433-import-only-character-research.md`.

## Related Research
See Historical Context.

## Open Questions
1. Placement: which action group (wide order, compact More group or a phone icon) and is Characters shown in simple mode? The issue asks for one or two taps on phone; More + item is two.
2. Wide screen: a modal bottom sheet (like recap) or a persistent side panel beside the story? No side-panel layout exists in the body today.
3. Data source: extend `CampaignCastService` to return full player/primary/other cards, or a new service (passed as a new optional `ConversationPage` param, wired in `main.dart` and `ResumeCampaignPage`)?
4. When `deriveSheet` throws (unknown key) or SRD fails to load: fall back to text card, raw `mechanical`, or an error line?
5. Which MechanicalState fields override sheet values beyond HP/conditions/resources (e.g. story inventory vs. sheet equipment, story skills)?
6. Should the view refresh live when a turn ends while it is open (recap sheet follows its controller)?
7. Show NPC sheet numbers fully in simple/Narrative play style, or hide HP/conditions as the play screen does when advanced is off?
