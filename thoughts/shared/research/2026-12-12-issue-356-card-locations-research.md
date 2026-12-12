---
date: 2026-12-12T00:00:00-06:00
researcher: mhouston-motzengineering
git_commit: bb145a00c00ab8c66f2fe89aa8ab7b12a1e92eaa
branch: feat/issue-356-card-locations
repository: AzeRPG
topic: "Issue #356: locations from imported character cards (embedded lorebook reader, review, storage, campaign copy)"
tags: [research, codebase, card-import, lorebook, character_book, locations, places, bundle, schema]
status: complete
last_updated: 2026-12-12
last_updated_by: mhouston-motzengineering
---

# Research: Issue #356, locations from imported character cards

**Date**: 2026-12-12
**Researcher**: mhouston-motzengineering
**Git Commit**: bb145a00 (worktree based on `dev/epic-476-context`, local DB schema v8, bundle format 7)
**Branch**: feat/issue-356-card-locations
**Repository**: AzeRPG

## Research Question

How the codebase works today in every area #356 touches: card import (JSON, PNG, Markdown) and where `character_book` ends up; the import review UI; character storage; campaign creation from characters; the locations model, storage, Places page, story map review, hidden places and reveal; direct-mode model requests; diagnostics; bundle and DB versions; docs. Also what #474 (lorebook entries as Lore facts) and #357 (standalone World Info files) will need from #356's reader and review screen.

## Summary

- The card parser keeps every unmapped v2/v3 `data` key in `character.extensions`, so an embedded lorebook sits at `extensions['character_book']`, unread. Wrapper keys such as `spec` sit there too. Markdown cards keep unknown sections in `extensions.markdown_sections`, so a `# Locations` section ends up at `extensions.markdown_sections['Locations']` with a "Unsupported section" warning. No fixture has a `character_book` today.
- Characters are stored as one JSON payload row (`characters(id, payload, updated_at)`), so `extensions.character_book` is already persisted for earlier imports. Nothing stores per-character places today.
- `createCampaign` stores only character ids. It copies no character data into a campaign. Places are per-campaign rows in the `locations` engine table.
- `LocationSource` already has `card` and `lorebook`. `Location.visibility` defaults to `director`. Unconnected places are legal. Dedupe is by `locationKey`, and only `play` places roll back on restore.
- The story map (#355) has the nearest existing pattern: a one-shot model request with a JSON contract, a lenient parser, a dry run, a `CheckboxListTile` review dialog that pops the ticked indexes, then a bulk write via `applyStoryPlaces`. No wizard/stepper exists. Sub-pages are pushed `MaterialPageRoute`s that pop a result.

## Detailed Findings

### 1. Card parsing and where `character_book` lives

- `LocalCardParser` (`client/lib/services/card_import/local_card_parser.dart`).
  - `parseJson` (:88) and `parsePng` (:92) both go through `_parseJson` (:110). `PngCardReader` (`png_card_reader.dart:48,66`) reads base64 text chunks: `ccv3` first, then `chara`, then any other JSON chunk. JSON and PNG cards therefore give the same shape.
  - v2/v3 cards nest the character under `data` (:132-134). Known keys (`_knownKeys`, :38-52: name/role aliases, description/bio/backstory, aliases/nicknames, goals/motivations, personality/traits, mechanical/stats/system, data) are mapped. Every other key of `data` goes into `extensions` (:144-147), and wrapper keys (`spec`, `spec_version`) are added with `putIfAbsent` (:148-154). So `data.character_book` becomes `character.extensions.character_book`, and `data.extensions` becomes `character.extensions.extensions`.
  - `parseMarkdown` (:177) splits `#` heading sections (`_sections`, :253). Known headings: name, role, description/appearance/backstory, list sections, stats (:194-214). Anything else goes into `unknown[heading]` with an `unsupported_field` warning, `requires_review: false` (:215-223), and ends up in `extensions.markdown_sections` (:238-240). A `# Locations` heading is not recognised today. `_items` (:280) and `_statFields` (:288) are existing helpers for list bodies and `label: value` lines.
  - Output shape: `{'character': {..., 'provenance': {source_format, source_name, imported_at, repair_status}}, 'diagnostics': [...]}` (`_card`, :359-379). `repair_status` is `needs_review` whenever any diagnostic exists (:374).
  - Diagnostics are maps `{code, severity, message, field_path, source_section?, requires_review}` (:533-541). `DiagnosticCode` (`client/lib/services/characters/character_card.dart:27-36`) has `invalid_json, missing_required_field, ambiguous_role, invalid_numeric_value, incomplete_ability_scores, out_of_range_ability_score, conflicting_field, unsupported_field, inferred_value`. No code exists for skipped or trimmed lorebook entries.
- Lorebook entry shapes (from the Chara Card v2/v3 specs; the repo has no sample): embedded `character_book` = `{name?, description?, scan_depth?, token_budget?, recursive_scanning?, extensions, entries: [...]}`. A v2 entry has `keys` (list), `content`, `extensions`, `enabled`, `insertion_order`, optional `name`, `comment`, `id`, `priority`, `case_sensitive`, `selective`, `secondary_keys`, `constant`, `position`. v3 adds `use_regex` and `@@decorators` inside `content`. The standalone World Info file (#357) has `entries` as an object keyed by number, with `key` (not `keys`), `comment` (no `name`), `content`, `disable` and `constant`.
- `client/lib/engine/src/outline_cast.dart:52-72` lists `character_book` in `_deniedExtensions`, stripped from cards sent to the outline prompt (`outlineCardJson`, :106, cap 3000 characters). #474 says to leave this as it is. `docs/platform-support.md:362-364` says the prompt excludes lorebooks.

### 2. Fixtures and parser tests

- `fixtures/character_cards/` holds 18 cards (json, md, png) with `.expected.json` files. `README.md` there describes the format: expected `character` fields include `extensions`, and diagnostics are compared in order. `json_chara_v2.json` is the only v2 JSON card. It has `data.extensions.depth_prompt` but no `character_book`. `png_chara_v2.png` and `png_ccv3_over_chara.png` are the PNG v2/v3 cases.
- `client/test/card_fixtures_test.dart:9-27` compares name, role, description, aliases, goals, personality, mechanical, `extensions`, provenance keys and diagnostics. Empty values are pruned (`normalize`, :47). It expects at least 18 fixtures (:76). So a new fixture with a `character_book` must also list it under `extensions` in its expected file.
- `client/test/card_parser_parity_test.dart:101` asserts `extensions` has no `stats`.

### 3. Import UI

- `client/lib/screens/character_setup_page.dart`: `_pickFile` (:280-288, json/md/markdown/png), size check `maxCardFileBytes` and `CharacterImportService.encode` (:297-303, :334-346), then `campaignStore.previewCharacter` (:310, :353), which calls `LocalCampaignStore.previewCharacter` (`client/lib/services/campaigns/local_campaign_store.dart:106-116`) and then `CharacterCard.fromJson` (`character_card.dart:106`).
- Blocking: `_attach` (:389-406) calls `CharacterImportService.checkAttach` (`client/lib/services/characters/character_import_service.dart:86-108`): no name, ambiguous role, role mismatch, or any `blocksAttach` diagnostic (`character_card.dart:93`, `isError && !isMissingName`). It then calls `campaignStore.saveCharacter` (`local_campaign_store.dart:119-137`) and pops a `SavedCharacter`.
- Advanced view: `character_card_editor_view.dart:517-534` lists diagnostics under "Diagnostics". The editor touches only `extensions.story` and `character_sheet` and keeps other extensions (`client/lib/services/characters/character_card_editor.dart:640-680`).
- Simple-mode import-only step (#433): `_importOnly` (:106). `_chooseCard` (:321-376) is opened from `initState` (:121-124). `_buildImportOnly` (:435-483) shows `CardImportReview` (`client/lib/screens/widgets/card_import_review.dart`: portrait, name, 4-line description) with "Use this character" and "Choose another". It shows no diagnostics and no lorebook content. `CharacterImportService.problemWith` (:113-130) gives an `ImportProblem`.
- Sub-step pattern: no stepper. Pushed routes that pop a result: `campaign_creation_page.dart:205-212` (`_import` pushes `CharacterSetupPage`), `campaign_cast_page.dart:137-152` (`_addCard`), and `CharacterSheetBuilderPage` pushed from the setup page (`character_setup_page.dart:154-158`).
- Character page: there is no character list or detail page. The nearest are the "Add an NPC" candidate dialog (`campaign_cast_page.dart:96-114`) and editing an existing card via `initial:` (:154-168).

### 4. Character storage

- `CharacterCard` (`character_card.dart:97`) and `SavedCharacter` (:141). `LocalCharacterRepository.save` = `database.put('characters', id, map)` (`client/lib/services/local_repositories.dart:18-27`).
- Table `characters (id, payload TEXT, updated_at)` (`client/lib/services/local_database_io.dart:27`). The whole character map, `extensions` included, is one JSON payload. Cards imported before #356 therefore still hold `extensions.character_book`.
- Only `local_database_io.dart` exists (no separate web DB file). `local_database.dart:1-2` re-exports.

### 5. Campaign creation from characters

- Both modes call `LocalCampaignStore.createCampaign` (`local_campaign_store.dart:61-103`). It stores ids only: `user_character_id`, `primary_npc_id`, `additionalNpcIdsKey`. It saves via `_campaigns.save` (:101). No character data is copied.
- Simple mode: `_play` (`client/lib/screens/campaign_creation_page.dart:250-277`, `_characters`/`_npcs`). Advanced: `_create` (:134-163). NPCs added later: `cast.add(campaignId, id)` (`campaign_cast_page.dart:131, :149`).
- Places for a campaign are written through `PlaceEditor` (`client/lib/services/places/place_editor.dart`: `add` :53 single place, `_save` :88 one transaction) or `LocationRows.of` (`client/lib/services/local_database_api.dart:121`) via `applyChanges`, as `StoryMapBuilder.keep` does. A campaign id is required, so a copy step would run after `createCampaign` has an id, or inside it before `_campaigns.save`.

### 6. Locations model

- `client/lib/engine/src/locations.dart`:
  - `LocationSource` (:49-65): `play, card, lorebook, player, story`. Doc comments: `card` "imported with a character card", `lorebook` "imported from a lorebook". Neither is produced anywhere yet. `story` is produced by the story map.
  - `Location.schema` (:183): `name` 1-200 chars (:112), `aliases` list, `description` and `director_notes` max 2000 (:113), `visibility` default `director` (:197), `discovery` default `heard_of`, `source` required (:206). `playerVisible` is `visibility == player` (:262). Only `play` places roll back with snapshots (:283).
  - `locationKey` (:303): trim, lowercase, collapse spaces, drop a leading the/a/an. `locationProblems` (:381) rejects a name or alias that another place owns (`nameTaken`). `LocationMap.find` (:522) looks up by name or alias key.
  - Parent and links are optional, so unconnected places are valid. `_loose` (`client/lib/engine/src/location_edits.dart:504`) describes such a place.
  - No overall place limit. Caps exist per proposal: `maxLocationsPerTurn = 3` (`location_proposals.dart:23`), `maxStoryPlaces = 40` (`story_map.dart:21`).
- `client/lib/engine/src/location_proposals.dart`:
  - `_Origin` (:1060) carries `source`, `sourceTurnId`, `changesPlayFields`, `holdsLinksOnPlay`, `usable`, `newVisibility`. `_change` (:1109) matches by `_find` (:1128) or creates a place with `origin.source` (:1144). It drops an alias that another place owns (:1163).
  - `applyStoryPlaces` (:490) is the existing bulk-add path. It leaves out proposals that match a hidden place (:524).
  - Reveal (#346): model-driven. A proposal with `visibility: player` on a hidden place flips it, one way only (:1302-1311). `revealedIds` (:302, :346) and the "Place revealed:" text (:237). `move_proposals.dart:177-180` reveals a place a move makes current. No code matches place names in play text. `NamesInPlay.mentionedIn` (`names_in_play.dart:82`) does name matching for facts only.
  - `hiddenPlacesText` (:1430, heading :74, at most `maxHiddenPlacesInPrompt = 8`, :29) is passed to the turn as `hiddenPlaces` (`client/lib/services/turns/device_turn_engine.dart:232`), next to `knownPlacesText` (:1413).
- `addLocation` (`location_edits.dart:124`) makes one player-visible, `heard_of`, source `player` place and checks name 200 / description 2000 (:516-547).

### 7. Places page and the story map review

- `client/lib/screens/places_page.dart`: `_buildFromStory` (:121), app-bar button (:193), add button (:200). Flow at :142-175: propose, dialog, keep.
- `PlacesService` (`client/lib/services/places/places_service.dart:188`) reads places. It shows only `playerVisible` ones unless director mode (:361).
- `StoryMapBuilder` (`client/lib/services/places/story_map_builder.dart`): `propose` (:148/:166) gets a client from `_models.forCampaign(id, ModelTask.turns)`, streams a system and a user message (:218-235), parses with `parseStoryMapReply` (`client/lib/engine/src/story_map.dart:203`, lenient), dry-runs `applyStoryPlaces` (:248) into `StoryMapItem`s (:268), and returns a `StoryMapDraft`. `keep` (:301) writes all ticked places in one `applyChanges`, source `story`, visibility `player`.
- `story_map.dart`: output contract (:44), `storyMapSystemPrompt` (:82), `storyMapUserMessage` (:112).
- `StoryMapReviewDialog` (`client/lib/screens/widgets/story_map_review_dialog.dart`): a `CheckboxListTile` per item (:77), all ticked at the start (:22). "Add" pops the `Set<int>` of ticked indexes (:60).

### 8. Model routing and offline

- `enum ModelTask { turns, outline, characters }` (`client/lib/services/campaign_prompt_settings.dart:62`). `characters` is used by `character_generator.dart:41` and `card_repair.dart:238`.
- `TaskModels` (`client/lib/services/model_router.dart:114`): `forCampaign(campaignId, task)` and `forDefaults(task)`. `ModelRouter` is at :227. At import time no campaign exists yet, so `forDefaults(ModelTask.characters)` is the call that applies there (as card repair does).
- Direct or offline: `ProviderMode` in `client/lib/services/app_services.dart`. `directModels` (:187) is null offline. The story map (:246) and the character generator (:272) are gated with `mode == ProviderMode.direct ? ... : null`.
- Logging uses `DiagnosticLogger`, with counts only.

### 9. DB schema and portable bundle

- `schemaVersion = 8` (`local_database_io.dart:112`). `onCreate` (:25-41) makes `characters`, `campaigns`, `turns`, `snapshots`, `recaps` (:187), `settings`, `schema_meta` and the engine tables (`_createEngineTables`, :176-183; `EngineTables.all` in `local_database_api.dart:76-105`: `campaign_facts` :94, `locations` :97, `story_summaries` :103). `onUpgrade` (:42-81) stacks `if (oldVersion < N)` blocks. v4-v7 re-run the idempotent `_createEngineTables`. v8 (#487, :75-81) rewrites data (`_pinImportantMemories`, :118-165). `onDowngrade` (:82) throws `LocalDatabaseNewerException`.
- Since the character payload is free JSON, places kept "with the character" can live inside the payload (for example under `extensions`) with no new table or schema bump. A separate table would need v9. Campaign places use the existing `locations` table.
- Bundle `formatVersion = 7` (`client/lib/services/portable/campaign_bundle.dart:38`, history :33-37). Characters are exported as raw rows, only the campaign's main characters and additional NPCs (:437, :454; validation :484-545). Locations are exported in `engine_state.locations` whatever their source (:249, :274, :371). Bump steps: constant, `upgrade()` doc step (:136-168), doc table row, `campaign_portability_test.dart:313`, upgrade fixture. `docs/architecture/portable-bundle.md:96-107` still says "currently 6", while the code says 7. `docs/operations/release-and-rollback.md:46`: never cherry-pick a change that raises either version.
- `LocationSource` values are already in the schema enum, so using `card` adds no enum value. Per `2026-12-10-issue-352-outline-scene-locations-research.md`, adding a new value would affect older apps.

### 10. Docs

- ADR-005 :9: SillyTavern is a "compatibility target for character cards, lorebooks…". :34 says to preserve unknown fields. :36 calls for sanitized fixtures.
- ADR-011 decision 6 (:43-45): `source` is `play|card|lorebook|player|story`, required, and restores roll back only `play`. :62-64: a place from another source keeps its own details.
- `docs/architecture/data-model.md:160` repeats the source list. :119-125 covers `extensions.character_sheet`. :94: snapshots keep only `play` places. :39 and :42/:143 describe `mechanical_states` and location row ids `<campaign>:<loc>`.
- `docs/platform-support.md:139`: "card, a lorebook or the player keeps its own details". :362-364: prompts exclude lorebooks. There is no text about lorebook import.

### 11. What #474 and #357 need from #356

- #474: the review screen offers **Place / Lore / Skip** per entry, with non-places defaulting to Lore. The direct-mode request that pre-ticks places also suggests Lore or Skip. Each entry's trigger keywords are kept (as fact trigger names), along with the `constant` flag (constant → pinned fact per the #487 note) and the `enabled` flag (disabled entries are skipped). Lore from a card is "kept with the character and copied into a campaign when it starts", like places. Re-import updates by entry name. Text is third-party: normalize it like `hiddenPlacesText` (ADR-006 2026-12-10 note).
- #357: the same reader has to accept the standalone World Info shape (entries keyed by number, `key`, `comment`, `disable`) as well as the embedded one (`keys`, `name`, `enabled`). It has file size and entry count limits. It is reached from the Places list with source `lorebook`, and re-import updates places by name.
- So the reader's entry model has to carry name (from `name` or `comment`), keys, content, enabled, constant, and the raw entry or extensions. The review result has to allow a per-entry choice beyond a single tick, plus a campaign-wide "Show all from the start" flag.

## Code References

- `client/lib/services/card_import/local_card_parser.dart:38-52,132-154,177-246` - known keys, extensions passthrough, Markdown sections
- `client/lib/services/card_import/png_card_reader.dart:48,66` - ccv3/chara chunk order
- `client/lib/services/characters/character_card.dart:27-36,93,97,141` - diagnostic codes, blocking rule, models
- `client/lib/screens/character_setup_page.dart:106,121-124,280-406,435-483` - import flow, simple import-only step
- `client/lib/screens/widgets/card_import_review.dart` - simple review card
- `client/lib/services/campaigns/local_campaign_store.dart:61-137` - createCampaign, previewCharacter, saveCharacter
- `client/lib/screens/campaign_creation_page.dart:134-163,205-212,250-277` - Advanced/simple creation
- `client/lib/engine/src/locations.dart:49-65,112-113,183-206,262,283,303,381,522` - location model
- `client/lib/engine/src/location_proposals.dart:29,490,524,1060,1109-1163,1302-1311,1430` - origins, bulk add, reveal, hidden text
- `client/lib/services/places/story_map_builder.dart:148-301` and `client/lib/screens/widgets/story_map_review_dialog.dart:22,60,77` - review pattern
- `client/lib/services/model_router.dart:114,227`, `client/lib/services/campaign_prompt_settings.dart:62`, `client/lib/services/app_services.dart:187,246,272` - routing and gating
- `client/lib/services/local_database_io.dart:25-41,42-82,112` - schema v8
- `client/lib/services/portable/campaign_bundle.dart:33-38,437,454` - bundle v7
- `client/lib/engine/src/outline_cast.dart:52-72,106` - character_book excluded from outline
- `client/test/card_fixtures_test.dart:9-27,47,76` - fixture comparison

## Architecture Documentation

- Card import is on-device only. The parser reports problems as diagnostics rather than exceptions, and the UI blocks saving on error diagnostics. Unknown card data is preserved in `extensions` (ADR-005).
- Characters are reusable across campaigns. Campaigns reference them by id. Per-campaign state (places, facts, mechanical state) lives in engine tables keyed by campaign.
- Place writes go through engine functions (`applyStoryPlaces`, `_change` with an `_Origin`) that enforce name/alias uniqueness by `locationKey`, then one `applyChanges` transaction.
- Model-assisted features are gated on `ProviderMode.direct` and degrade to manual paths offline.

## Historical Context (from thoughts/)

- `thoughts/shared/research/2026-12-10-issue-346-location-proposals-research.md:327-335` - source kept so restores do not roll back card places. Hidden places from #356 would enter the protected system message (ADR-006).
- `thoughts/shared/research/2026-12-10-issue-349-places-pages-research.md:291` - #356/#357 imports not built.
- `thoughts/shared/research/2026-12-10-issue-351-edit-places-research.md:44,230` - non-play places fail with `name_taken` on a rename merge.
- `thoughts/shared/research/2026-12-10-issue-352-outline-scene-locations-research.md:121,200` - a new `LocationSource` value changes the schema enum.
- `thoughts/shared/research/2026-12-10-issue-355-map-from-history-research.md:38` - story map origin.
- `thoughts/shared/research/2026-12-11-411-outline-cast-cards-research.md:54,150,170,250` - `character_book` stored in extensions, large, never sent in prompts.
- `thoughts/shared/research/2026-12-12-issue-487-pinned-facts-research.md:219-222` - #474 constant entries open.
- `thoughts/shared/research/2026-12-12-issue-488-recall-tests-research.md:70` - #474 as recall fixture extension.

## Related Research

- `thoughts/shared/research/2026-12-11-issue-432-campaign-from-cards-research.md`
- `thoughts/shared/research/2026-12-11-issue-433-import-only-character-research.md`
- `thoughts/shared/research/2026-12-12-issue-472-keyword-facts-research.md`

## Open Questions

1. Where to keep the chosen places with the character: inside the character payload (for example `extensions.azerpg_places` or a top-level `places` key; no schema bump, travels with the character row in bundles) or a new table (schema v9)? Existing pattern favours the payload.
2. #346 "reveal when play first mentions it": today reveal is model-driven (proposal flips visibility), not name matching. Is that enough, or does #356 need text matching of hidden place names/aliases (as `NamesInPlay` does for facts)?
3. Which campaign characters contribute places: only the player character and primary NPC, or additional NPCs too, and also NPCs added later via the cast page (#436)?
4. Where the review step goes in simple mode (#433 import-only shows no diagnostics): a pushed review page after "Use this character", or skip review in simple mode and pre-tick by model?
5. Should the direct-mode pre-tick use `ModelTask.characters` with `forDefaults` (no campaign exists at import time)?
6. Is there a "character page" to host "review earlier imports"? None exists. Candidates: the editor (`character_card_editor_view.dart`) or the cast page.
7. Markdown `# Locations` section format: list items `Name: description`, or sub-headings per place? Aliases syntax?
8. Limits for entry count and content length (descriptions cap at 2000; trimmed entries need a new `DiagnosticCode`, or `unsupported_field`/`inferred_value` reuse?).
9. Name collisions on copy into a campaign (an existing place or alias with the same `locationKey`, or two cards with the same place): merge, skip, or report?
10. Should the reader's review result already model Place/Lore/Skip (for #474) even though #356 only acts on Place?
11. `docs/architecture/portable-bundle.md` says format 6 while code is 7: fix within this issue or separately?
