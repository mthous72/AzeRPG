---
date: 2026-12-12T18:30:39-05:00
researcher: mhouston-motzengineering
git_commit: e1a5b110d5908378aaf067dc6458b49872e24f00
branch: feat/issue-515-edit-characters
repository: mthous72/AzeRPG
topic: "Issue #515: edit a campaign's characters from the play screen and Resume campaign"
tags: [research, codebase, characters, character-editor, campaign-cast, play-screen, resume-campaign, mechanical-state, portable-bundle]
status: complete
last_updated: 2026-12-12
last_updated_by: mhouston-motzengineering
---

# Research: Issue #515, edit a campaign's characters (play screen and Resume campaign)

**Date**: 2026-12-12T18:30:39-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: e1a5b110d5908378aaf067dc6458b49872e24f00 (main after #514 merged, PR #516)
**Branch**: feat/issue-515-edit-characters
**Repository**: mthous72/AzeRPG

## Research Question

Issue #515 asks to open the character editor (card text and D&D sheet) for any of a campaign's
characters (the player character, the primary NPC, each other NPC) from (1) the play screen,
for example an **Edit** button in the #514 Characters view, and (2) Resume campaign, before play.
Saving updates *this campaign's copy*; the next turn uses it; Cancel changes nothing; it is
blocked while a turn plays; closing returns to the story with typed text intact; edits survive
export/import.

Binding user decisions: (1) an edit changes only this campaign's copy; the saved character is
never touched and there is no option to update it. (2) Story-tracked values (current HP,
conditions, inventory, resources: the `mechanical_states` rows) do not change when the sheet is
edited. (3) Editing works the same with Advanced features on or off.

The critical question: does a campaign have its own copy of each character today, or does it
reference shared rows?

## Summary

- **A campaign does not have its own copy of any character.** The campaign row holds only IDs
  (`user_character_id`, `primary_npc_id`, `additional_npc_ids`). Every card read (turn engine,
  Characters view, cast, NPC state, outline, places copier, export) goes to the single
  device-wide `characters` table by ID. The `characters` table *is* the "saved characters
  library". There is no separate library screen; the only library surface is the Campaign NPCs
  "Add an NPC" candidate list, which offers every NPC row not already in the campaign.
- **How shared the rows are in practice.** Campaign creation always creates new rows for the
  player character and the primary NPC through `CharacterSetupPage`. There is no "pick a saved
  character" step. So those two rows start out used by one campaign only. Other NPCs are shared
  by design: `CampaignCastService` says "editing one changes it in every campaign that has it",
  and `docs/platform-support.md:799-801` says the same. A primary NPC row can also join another
  campaign as an "other NPC", because candidates are every NPC-role row. An import can also leave
  two campaigns on one character ID (identical JSON keeps the ID).
- **`CampaignCastService`/`CampaignCastPage._edit` edits the shared row in place.**
  `CharacterSetupPage(initial: ...)` calls `campaignStore.saveCharacter`, which `put`s
  `characters/<same id>`. "Saving keeps its ID, so it changes the character wherever it is used"
  (`character_setup_page.dart:29-30`).
- **Mechanical state is already per campaign, once written.** `mechanical_states` rows are keyed
  `<campaign>:<character>` and are created on a character's first story change. From then on, the
  turn engine reads that row, not the card's `mechanical` block. The story currently changes only
  `hit_points_current`, `conditions` and `audit_history` (`engine/src/mechanics.dart:46-53`). The
  row's other fields (max HP, ability scores, AC, level, proficiency, skills, inventory,
  resources) are a frozen copy of the card from that moment. So a sheet edit does not reach a
  campaign's turns for those fields once the character has been hurt, healed or given a
  condition. The card-derived **identity** line and **skill proficiencies** from the card's sheet
  are read fresh each turn.
- **Seams #514 left for #515**: `CampaignCharactersService.cardOf(campaignId, characterId)` (the
  one card read of the view), `CharacterSheetCard.action` / `CharactersView.actionFor` (unused
  header slot), and public `CharactersController.refresh()`. The turn engine's card reads all go
  through `LocalTurnStore.character(id)`, which takes no campaign ID.
- **Schema/bundle**: characters and campaigns are JSON payloads (`id, payload, updated_at`). New
  payload keys need no SQL migration (schema v9). Bundles (format 8) carry each campaign's
  characters by ID plus engine rows. The importer already has an ID-rename mechanism that rewrites
  IDs across engine state and snapshots.

## Detailed Findings

### 1. Where a campaign's characters live (shared rows)

- Tables: `characters`, `campaigns` (and `turns`, `snapshots`, `settings`, engine tables), each
  `id TEXT PRIMARY KEY, payload TEXT, updated_at`
  (`client/lib/services/local_database_io.dart:25-37`), `schemaVersion = 9` (`:117`).
- Campaign row created by `LocalCampaignStore.createCampaign`
  (`client/lib/services/campaigns/local_campaign_store.dart:76-141`). The payload holds
  `user_character_id`, `primary_npc_id` (optional, #432) and `additional_npc_ids`. The places and
  lore kept with those characters are copied into the campaign in the same write
  (`CardPlacesCopier.rowsFor`, `:126-139`).
- Character save: `LocalCampaignStore.saveCharacter` (`:155-173`) checks role and name, keeps
  `character['id']` or makes a new one, and calls `CharacterRepository.save` → `database.put
  ('characters', id, ...)` (`client/lib/services/local_repositories.dart:18-28`).
- Campaign creation always pushes a fresh `CharacterSetupPage` per slot
  (`client/lib/screens/campaign_creation_page.dart:112-131`). There is no existing-character
  picker, so the player character and primary NPC are new rows per campaign.
- `CampaignCastService` (`client/lib/services/campaigns/campaign_cast_service.dart`):
  - Class doc (`:94-96`): "The NPCs themselves are characters of the device's library, so editing
    one changes it in every campaign that has it."
  - `load` (`:152-189`): candidates = every `role == npc` row not the player character, the
    primary NPC or an existing member, and not unnamed. So any campaign's primary NPC row is
    offered to other campaigns.
  - `add` (`:202-258`): name-clash check against the campaign's characters (case-insensitive,
    `CastNameClash`), the NPC limit, and the places/lore copy.
  - `copyCardLorebook` (`:263-269`): re-copies a character's places/lore into a campaign.
  - `remove` (`:281-292`): drops the ID from `additional_npc_ids`, keeping the row and engine state.
  - `_status` (`:301-320`): story row ?? card `mechanical`.
- `CampaignCastPage._edit` (`client/lib/screens/campaign_cast_page.dart:162-187`) pushes
  `CharacterSetupPage(campaignStore: cast.characters, role: npc, initial: member.character.json,
  title: 'Edit <name>', attachLabel: 'Save character', advancedFeatures: ...)`. If the lorebook
  review changed, it calls `copyCardLorebook`. Edit/Remove buttons are shown only with Advanced
  features on (`:274-286`).
- `CampaignDeleter` (`client/lib/services/campaigns/campaign_deleter.dart:7-29`) deletes the
  campaign row, its campaign-scoped rows (`clearedCampaigns`) and per-campaign settings. "Its
  characters stay; other campaigns may use them."
- The only other reader of the whole table is the porter (export/import).

### 2. Every place that reads a campaign's character cards

All read `characters/<id>` with no campaign context:

- Turn engine, through `LocalTurnStore.character(id)`
  (`client/lib/services/turns/local_turn_store.dart:48-50`), used in `device_turn_engine.dart` at
  `:87-106` (greetings), `:178-240` (prompt characters, `storyDetailsOf`), `:351` (sheet for
  checks), `:689-772`, `:813-828`, `:860-892` (cast and mechanics), `:913` (card `mechanical`
  fallback), `:948-985` (status), `_character` `:1107-1117` (name, role, description into
  `Character`). Also `story_summarizer.dart:152`.
- `CampaignCharactersService.cardOf` (`client/lib/services/campaigns/campaign_characters_service.dart:167-171`),
  documented as the #515 seam ("#515 may make it the campaign's own copy").
- `CampaignCastService` (`:156, :210, :236, :276`), `NpcStateService`
  (`client/lib/services/npc_state/npc_state_service.dart:268, :356-358`), `OutlineService`
  (`client/lib/services/outlines/outline_service.dart:632-646`), `CardPlacesCopier`
  (`client/lib/services/places/card_places_copier.dart:55`), `CampaignPorter` (`:128, :262`),
  `LocalCampaignStore.createCampaign` (`:126`).

### 3. Mechanical state vs the card's `mechanical` block

- `MechanicalState` fields (`client/lib/engine/src/models.dart` around `:379-426`):
  `ability_scores, armor_class, hit_points_current, hit_points_maximum, level, proficiency_bonus,
  hit_dice, speed, saving_throws, skills, languages, proficiencies, inventory, resources,
  conditions, audit_history`.
- Story changes are `damage`, `healing`, `condition_added` and `condition_removed` only
  (`client/lib/engine/src/mechanics.dart:46-53`). They touch `hit_points_current`, `conditions`
  and `audit_history`. Nothing in the engine changes inventory or resources today.
- `DeviceTurnEngine._mechanicalState` (`client/lib/services/turns/device_turn_engine.dart:901-922`):
  the `mechanical_states` row if present, else the card's `mechanical`, else empty. Doc: "A
  campaign keeps its own copy from the first change on, so a later edit of the card does not
  reach a campaign whose character has already been hurt or healed."
- The row is written on the first applied change as `EngineStateStore.mechanicalStateRow
  (campaignId, characterId, state)` (`device_turn_engine.dart:525`;
  `client/lib/services/engine_state_store.dart:70-74, :190-200`), ID `<campaign>:<character>`.
- What the prompt shows (`client/lib/engine/src/turn_mechanics.dart:41-111`): per character,
  `identity` (from the **card's** sheet, `sheetIdentity`, fresh each turn, `device_turn_engine.dart:887-899`),
  then current/max HP and conditions from the **state**. Narrative checks
  (`device_turn_engine.dart:326-360`) use the state's `abilityScores` and `proficiencyBonus`, and
  the **card's** sheet for skill/save proficiency.
- Documented as intended: ADR-012 (`docs/decisions/ADR-012-srd-character-sheets.md:74-76`) and
  `docs/platform-support.md:290-292` ("A later edit of the card does not reach a campaign that
  already has a copy").
- Sheet save path: `CharacterCardEditor` (`client/lib/services/characters/character_card_editor.dart`).
  `applySheet` (`:258-284`) fills the number fields, keeping current HP unless it is above the
  new max. Saving with a sheet goes through `_writeSheet` (`~:640-668`) →
  `sheetMechanical(stats, existing)` (`client/lib/engine/src/sheet_derivation.dart:283-318`). That
  keeps conditions, languages, audit history, unknown keys and non-spell-slot resources. It
  **replaces** ability scores, level, proficiency, AC, max HP, hit dice, speed, saves, skills,
  proficiencies, `inventory` (from the sheet's equipment) and `spell_slots_*` resources, and clamps
  current HP. Without a sheet, the number fields are written straight into `mechanical`.
  Narrative editors keep `mechanical` untouched.
- `CharacterSetupPage._buildSheet` (`client/lib/screens/character_setup_page.dart:165-180`) seeds
  the builder's `existing` from the **card's** `mechanical`, not the campaign's story row.
- #514's view (`play_sheet.dart`, plan decision Q5) shows only current/max HP and conditions from
  the story row. Everything else comes from the sheet, so the view already reflects card edits.

### 4. The editor

- `CharacterSetupPage` (`client/lib/screens/character_setup_page.dart`): constructor `:43-57`
  (`campaignStore`, `role`, `initial`, `title`, `attachLabel`, `generator`, `repairer`,
  `narrative`, `roleLabel`, `rulesLoader`, `advancedFeatures`, `lorebookSuggester`). With `initial`
  it edits that card (`:107-113`). "Editing a saved character keeps the full editor either way"
  regardless of `advancedFeatures` (`:90-94, :127`). Save is `_attach` (`:514-531`): validate →
  `CharacterImportService.checkAttach` → `campaignStore.saveCharacter` → pop with the
  `SavedCharacter`. Cancel/back with unsaved edits asks "Discard unsaved changes?" (`:534-555`,
  `PopScope` `:617-621`) and pops `null`. Import/Randomize/Generate/Suggest fixes are also on the
  edit page (`:630-650`). The page does not check name clashes with the campaign's other
  characters.
- Other files: `character_card_editor_view.dart` (form/details), `character_sheet_builder_page.dart`
  (sheet builder, takes `rules`, `initial`, `existing`), `services/characters/character_sheet_builder.dart`.
- Opened from: campaign creation (`campaign_creation_page.dart:112-131, :258-270`) and Campaign
  NPCs (`campaign_cast_page.dart:115-128` new, `:136-150` add card, `:164-178` edit).

### 5. Play screen (`client/lib/screens/conversation_page.dart`)

- Services it receives include `cast` (`CampaignCastService`, carries `.characters` =
  `CampaignStore`, `generatorFor/repairerFor/lorebookSuggesterFor`) and `characters`
  (`CampaignCharactersService`). It has no `campaignStore` parameter of its own.
- Busy rule: `unlessBusy` (`:668-669`) disables every action but Recap, Characters and Last prompt
  while `controller.busy`. Campaign NPCs uses it (`:686-689`).
- `_openCast` (`:506-516`) pushes `CampaignCastPage`, then refreshes `_characters` if loaded and
  reloads the controller if not busy. This is the after-edit pattern.
- Typed text: `_input` is a `TextEditingController` on the page state (`:182`). Pushed routes
  keep the page alive, so the text survives a push. Tests: `characters_view_test.dart:281`
  (bottom sheet) and `:298` (docked panel keeps text and focus).
- Characters view wiring: `_characters` controller (`:214, :234-237`), refresh after a turn
  (`_refreshAfterTurn`, `:453-459`), `_openCharacters` (`:463-474`): a bottom sheet via
  `showCharacters` below 1120 px, otherwise a docked `CharactersPanel` (`:929-934`). Neither
  `showCharacters` nor `CharactersPanel` passes `actionFor` today
  (`client/lib/screens/widgets/characters_view.dart:264-301`). `CharactersView` rebuilds only on
  `CharactersController` changes (`:181-208`), not on `ConversationController.busy`. The bottom
  sheet is a separate route.
- Simple mode app bar: Recap, Characters, More → [Campaign NPCs, Reload] (`:733-743`).

### 6. Resume campaign (`client/lib/screens/resume_campaign_page.dart`)

- Receives `campaignStore`, `cast`, `characters`, `deleter`, `porter`, `outlines`, `journal`, and
  others (`:65-138`).
- Per-campaign row actions in `_tile` (`:389-433`), in a `Wrap` under the title (#483): Export
  (portable + advanced), Outline (advanced), Journal (advanced), Restore snapshot (advanced),
  Delete (deleter). Tap opens `ConversationPage`.
- Simple mode test `resume_campaign_page_test.dart:622` "each campaign has Delete only" asserts
  the simple-mode row.

### 7. Export/import (`client/lib/services/portable/`)

- Export `CampaignPorter.bundle` (`campaign_porter.dart:126-189`): per campaign, the character
  rows for its player character, primary NPC and valid other NPCs, by ID, plus turns, snapshots,
  recap and engine state (incl. `mechanical_states`). `databaseSchema = 9` (`:117`).
- Import `apply` (`:259-...`): per character, a new copy gets a new ID. Otherwise an absent row
  or Replace keeps the ID (**Replace overwrites the device's row**). Identical JSON reuses the ID.
  Merge keeps the device's row. A different row gets a new ID. The campaign row's character IDs
  and all engine rows/snapshots are rewritten with `_withIds` (`:363-364, :440+`), which renames
  IDs as values, keys and halves of `<campaign>:<character>` row IDs.
- Bundle validation (`campaign_bundle.dart:490-560`): player character/primary NPC present with
  the right role, and `additional_npc_ids` entries are NPCs among the campaign's characters.
  `formatVersion = 8` (`:39`). Format doc: `docs/architecture/portable-bundle.md` (characters
  `:46-55`, version table `:108-115`, lore `character_id` `:117-124`).
- Snapshots keep engine state only (`SnapshotState`, `local_database_api.dart:175-200`), not
  character rows, so a snapshot restore does not revert card edits.

## Code References

- `client/lib/services/campaigns/campaign_cast_service.dart:94-96` - "editing one changes it in every campaign"
- `client/lib/screens/campaign_cast_page.dart:162-187` - NPC edit via `CharacterSetupPage(initial:)`
- `client/lib/screens/character_setup_page.dart:29-30, :514-531` - edit keeps ID; save path
- `client/lib/services/campaigns/local_campaign_store.dart:155-173` - `saveCharacter` puts by ID
- `client/lib/services/campaigns/campaign_characters_service.dart:167-171` - `cardOf` seam
- `client/lib/services/turns/local_turn_store.dart:48-50` - turn engine's single card read
- `client/lib/services/turns/device_turn_engine.dart:887-922` - mechanical state: row ?? card
- `client/lib/engine/src/sheet_derivation.dart:283-318` - `sheetMechanical` (replaces inventory/spell slots)
- `client/lib/engine/src/mechanics.dart:46-53` - only HP/conditions change in play
- `client/lib/screens/widgets/characters_view.dart:39-49, :90-98, :166-178, :264-301` - refresh, action slot
- `client/lib/screens/conversation_page.dart:453-516, :666-743` - refresh, `_openCast`, `unlessBusy`, app bar
- `client/lib/screens/resume_campaign_page.dart:389-455` - campaign row actions
- `client/lib/services/portable/campaign_porter.dart:126-189, :259-440` - export, import ID handling
- `client/lib/services/campaigns/campaign_deleter.dart` - characters kept on delete
- `client/lib/services/app_services.dart:254-279` - cast and characters services wiring

## Architecture Documentation

- Campaign → characters is by ID into one device-wide table. Per-campaign state about a character
  lives in engine tables keyed `<campaign>:<character>` (`npc_states`, `mechanical_states`) or
  holding the character ID (`campaign_facts.owner_id`, `lore.character_id`, locations copied from
  cards). A different character ID for a campaign would need these re-keyed. The porter's
  `_withIds` is the existing re-keying mechanism.
- Payload-JSON storage means new fields on campaign or character rows need no SQL migration. The
  porter's `databaseSchema` mirrors `LocalDatabase.schemaVersion`.
- Pattern for an editor launched from play: push a page, then `_characters.refresh()` and
  `controller.reload()` when not busy (`_openCast`).

## Tests to model on

- `client/test/campaign_cast_test.dart`: screens `:763+` (edit NPC `:865-898`), play screen opens
  NPCs `:912`, simple mode `:985+`, "the next turn's prompt includes it" `:1062`, bundles `:649+`,
  direct turn `:546+`.
- `client/test/characters_view_test.dart`: action slot `:205`, typed text `:281`/`:298`, refresh
  after turn `:352`, opens while a turn plays `:337`.
- `client/test/campaign_characters_test.dart`, `narrative_campaign_characters_test.dart` (service).
- `client/test/resume_campaign_page_test.dart` (`:205` passes Characters, `:622` simple row).
- `client/test/character_setup_sheet_test.dart`, `character_sheet_editor_test.dart`,
  `character_card_editor_test.dart` (editor), `device_turn_engine_test.dart` (mechanical state),
  `campaign_portability_test.dart` (bundles), `campaign_deleter_test.dart`, `advanced_features_test.dart`.

## Docs to update

- `docs/platform-support.md`: `:796-801` (NPC edits change every campaign), `:820-857`
  (Characters view; `:857` "Editing ... is #515"), `:290-292` (mechanical copy).
- `docs/decisions/ADR-012-srd-character-sheets.md:74-76`, and maybe a new ADR if campaigns gain
  owned character copies.
- `docs/architecture/portable-bundle.md` if the bundle shape or version changes.
- Code comments citing #515: `characters_view.dart:39, :97, :177`;
  `campaign_characters_service.dart:168`; `campaign_cast_service.dart:94-96`.

## Historical Context (from thoughts/)

- `thoughts/shared/plans/2026-12-12-issue-514-play-sheets-plan.md`: decisions Q3 (the `cardOf` seam
  for campaign copies), Q5 (only HP/conditions from the story row), Q6 (public `refresh()`), Q8
  (Edit gated separately in the header slot), Q12 (`action`/`actionFor` slot).
- `thoughts/shared/research/2026-12-12-issue-514-play-sheets-research.md`: #514 research.
- `thoughts/shared/plans/2026-12-10-issue-406-dnd5e-character-sheets-plan.md:664`: per-campaign
  `mechanical_states` row keeps its own copy; building a sheet does not reset it.

## Related Research

- `thoughts/shared/research/2026-12-12-issue-514-play-sheets-research.md`

## Open Questions

1. **How does a campaign get its own copy?** Options seen in the code: (a) copy-on-edit into a new
   `characters` row with a new ID, re-keying the campaign's engine rows and snapshots as
   `_withIds` does; (b) a per-campaign card stored outside the shared table (for example on the
   campaign row or in a new campaign-scoped table) with the same ID, read through `cardOf` and
   `LocalTurnStore.character`, which would need a `campaignId`; (c) edit in place when no other
   campaign references the row. A new row in `characters` would also appear in other campaigns'
   "Add an NPC" candidates and could duplicate names there.
2. **Sheet edits vs a frozen `mechanical_states` row.** "The next turn uses the new values" and
   "story values are kept" conflict for a character already hurt: max HP, ability scores,
   proficiency and level live in the same row as current HP and conditions. Should the save merge
   sheet-derived fields into the existing row and keep only `hit_points_current` (clamped?),
   `conditions` and `audit_history`? Inventory and resources are not changed by the story today.
   Should a sheet's equipment replace them (as `sheetMechanical` does on the card), or not?
3. Should **Campaign NPCs'** existing Edit also switch to "this campaign only" (it edits the shared
   row today, and docs say so), and should its Edit appear with Advanced features off, given
   decision 3?
4. Should an edited name be checked for clashes with the campaign's other characters, as `add` does?
5. On Resume campaign, should "Edit characters" appear in simple mode? The test at `:622` asserts
   Delete only. Which page does it open (a list of the campaign's characters, or Campaign NPCs
   extended to the player character and primary NPC)?
6. On the play screen, how should the Edit button in the bottom sheet/panel follow `busy`? The
   view does not listen to the conversation controller. Should the editor be pushed over the
   bottom sheet or should the sheet close first?
7. Should a lorebook review change during an edit re-copy places/lore (`copyCardLorebook`), as the
   NPC edit does, for the player character and primary NPC too?
8. Is the editor's import/Randomize/Generate (which replace the whole card) wanted when editing a
   campaign's character?
