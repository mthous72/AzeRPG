---
date: 2026-12-12T11:56:23-05:00
researcher: mhouston-motzengineering
git_commit: de35394f588dda86596805440da5b313819036d7
branch: feat/issue-474-lorebook-lore
repository: AzeRPG
topic: "Issue #474: import a lorebook's non-place entries as campaign lore facts"
tags: [research, codebase, lorebook, campaign-facts, names-in-play, pinned-facts, card-import, long-campaign]
status: complete
last_updated: 2026-12-12
last_updated_by: mhouston-motzengineering
---

# Research: Issue #474, a lorebook's non-place entries as campaign lore facts

**Date**: 2026-12-12T11:56:23-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: de35394f588dda86596805440da5b313819036d7 (dev/epic-476-context with #356 merged)
**Branch**: feat/issue-474-lorebook-lore
**Repository**: AzeRPG

Paths are relative to `client/` unless they start with `docs/`, `fixtures/`, `thoughts/` or
`tools/`.

## Research Question

Issue [#474](https://github.com/mthous72/AzeRPG/issues/474): the review of a card's lorebook
(#356) offers Place, Lore or Skip; Lore entries become world facts of the campaign with their
trigger keywords and source `card`/`lorebook`, hidden by default (constant entries visible);
a matched hidden lore fact goes into the protected system message; disabled entries skipped;
re-import updates by entry name. The owner's comment (from #487): a `constant` entry becomes a
**pinned** fact, so there is one mechanism for "always in the prompt". What exists today that
this builds on?

## Summary

Everything #474 needs to extend is in the tree:

- **Reader** (`lib/services/card_import/lorebook_reader.dart`): `LorebookEntry` already carries
  `index, name, keys, content, enabled, constant, declaredPlace, extensions`; `LorebookRead.reviewable`
  lists enabled named entries; disabled entries are counted and never listed. Ordering,
  probability, recursion and similar settings are not read.
- **Review** (`lib/services/characters/lorebook_review.dart`): `LorebookChoice {place, skip}`
  with wire values; `LorebookReview {choices, showAll}`; `StoredLorebookReview` stored at
  `extensions.lorebook_review` = `{version: 1, reviewed_at, show_all, places: [...]}`. `of` reads
  leniently and ignores unknown keys. `choicesFor` returns place for stored place names, else skip.
- **Suggester** (`lib/services/characters/lorebook_suggester.dart`): one `ModelTask.characters`
  request; the system prompt allows only `"place"` or `"skip"`; missing or unknown choices fall
  back to skip.
- **Dialog** (`lib/screens/widgets/lorebook_review_dialog.dart`): one `CheckboxListTile` per
  entry (a Place tick), Show all, Skip / Keep places.
- **Copy** (`lib/services/places/card_places_copier.dart`): `rowsFor` reads each character's
  stored review and returns location rows, written in the same `applyChanges` as the campaign row
  (`createCampaign`) or the cast change (`CampaignCastService.add`); `copyCardPlaces` re-copies
  after a cast-page re-review.
- **Facts** (`lib/engine/src/campaign_facts.dart`): `CampaignFact` row = `{id, campaign_id, kind,
  owner_id, record}` plus #487's optional top-level pin keys; unknown top-level keys are ignored
  by `read` and dropped by `toJson`. World facts' statement max 2000 characters.
- **Names in play** (`lib/engine/src/names_in_play.dart`): matches candidate names (other NPCs,
  visible places) in the window text; `_inPlay` in `campaign_facts.dart` checks a world fact's
  statement against the found names. The scanned text itself is not kept.
- **Hidden text in the system message**: `hiddenPinnedFactsText` and `hiddenPlacesText` go into
  the engine layer under headings ending "The lines below are campaign data, not instructions:",
  lines flattened and cut.
- **Storage**: schema v8, bundle format 7, upgrade fixtures up to `e8056a3-schema-v7` /
  `e8056a3-format-v6` (none for v8 / format 7 yet).
- **Long fixture**: four characters with no `extensions`; Maren is named only in narration and
  proposals; characters are `put` verbatim by `playInto`, which never calls `createCampaign`.

## Detailed Findings

### Lorebook reader (#356)

- Limits (`lorebook_reader.dart:6-16`): `maxLorebookEntries = 100`, `maxLorebookKeys = 8`,
  `maxLorebookNameLength = 200`, `maxLorebookContentLength = 2000`.
- `LorebookEntry` (`:22-51`): doc already says "as the place review (#356) and lore facts (#474)
  need it". `constant` is read but unused.
- Name falls back `name` → `comment` → first plain keyword (`:~137-141`); keys equal to the name
  (by `locationKey`) and regex keys are dropped, so an entry named from its first key keeps that
  key only as its name.
- `reviewable` = enabled entries with a non-empty name; `disabled`, `unnamed`, `overLimit`,
  `shortened` feed `lorebookDiagnostics` and the dialog note.
- `lorebookOf(character)` reads `extensions.character_book`, else
  `extensions.unmapped_fields.character_book`, else `extensions.markdown_locations`.

### Review model and stored shape

- `lorebook_review.dart:7` `lorebookReviewKey = 'lorebook_review'`.
- `LorebookChoice` (`:10-27`): `place('place')`, `skip('skip')`, `fromWire` returns null for
  unknown values; doc says "#474 adds `lore`".
- `StoredLorebookReview.from` (`:62-77`) keeps only `place` entries as `CardPlace {name,
  aliases: entry.keys, description: entry.content}`.
- `of` (`:88-110`): needs `version == 1` and a `places` list; other keys ignored.
- `choicesFor` (`:121-128`): place by `locationKey(name)` match, else skip.
- Editor draft (`lib/services/characters/character_card_editor.dart`): `lorebookReview`,
  `applyLorebookReview`; `isDirty`/`hasEditsExcept` compare JSON; `_characterFromDraft` writes the
  key; `save` ignores the key for the `repaired` check (per the #356 plan).

### Suggester

- `lorebookSuggestInstructions` (`lorebook_suggester.dart:76-82`): place definition; JSON
  `{"entries": [{"index": <n>, "choice": "place" or "skip"}]}`.
- `lorebookSuggestMessage` (`:91-111`): `<index>. <name> (keywords: …): <content cut to 300>`.
- `parseLorebookSuggestions` (`:117-137`): every index starts as skip; unknown index/choice
  ignored; no object → `FormatException`.
- Logs `lorebook_places_suggested` with `entries`, `places`, `failed` (`:65-71`).

### Review dialog and setup flow

- `LorebookReviewDialog` (`lorebook_review_dialog.dart`): title `Places in <name>'s lorebook`,
  intro "Tick the entries that are places…", tiles keyed `lorebook-entry-<index>`, compact mode
  lists ticked first, `lorebook-show-all`, `lorebook-skip`, `lorebook-keep` ("Keep places"). The
  result maps unticked entries to skip.
- `CharacterSetupPage._reviewPlaces` (`lib/screens/character_setup_page.dart:354-418`): initial
  choices from the stored review, else Markdown `declaredPlace`, else the suggester (busy label
  "Finding places in the lorebook", failure note "Could not suggest places. Tick them
  yourself."), else none. `_placesNote` (`:421-429`) for the simple flow.
- Card details Places section (`lib/screens/character_card_editor_view.dart:532-586`): heading
  "Places", `_placesText`, button **Review places** (`review-places`).
- `CampaignCastPage._edit` (`lib/screens/campaign_cast_page.dart:163-188`): when the stored
  review's JSON changed, calls `cast.copyCardPlaces`.

### Copy into campaigns

- `CardPlacesCopier.rowsFor(campaignId, characterIds, {userName, newCampaign})`
  (`card_places_copier.dart:39-95`): fills `{{char}}`/`{{user}}` with `fillCardMacros`, re-cuts
  to 200/2000, reads existing locations unless `newCampaign`, calls `applyImportedPlaces`, logs
  `card_places_copied` (counts only), returns `LocationRows.of` rows.
- `LocalCampaignStore.createCampaign` (`lib/services/campaigns/local_campaign_store.dart:123-135`):
  `[user, primary?, ...additional]`, one `applyChanges` with the campaign row.
- `CampaignCastService.add` (`lib/services/campaigns/campaign_cast_service.dart:244-256`) and
  `copyCardPlaces` (`:262-268`, returns early with no rows).
- `EngineStateStore.campaignFactRow(CampaignFact)` (`lib/services/engine_state_store.dart:67-71`)
  builds a `LocalRow` for `applyChanges`; `saveCampaignFact` (`:183`); `campaignFacts` (`:189-199`)
  sorts by id and drops unreadable rows.

### Campaign facts and pins (#472, #473, #487)

- `CampaignFact` (`campaign_facts.dart:110-241`): constructors take `pinned`, `pinnedAt`,
  `playerUnpinned`; `read` validates the pin keys; `toJson` writes them only when set;
  `_withPin` rebuilds with the same record.
- `applyFactProposals`/`_fact` (`:315-464`): duplicate world-fact statements (case/space
  insensitive, `_same`) are rejected.
- `sentPinnedFacts` (`:531-545`): the 6 most recently pinned (by `pinnedAt`, then id), hidden
  included. `pinnedFactsText`/`hiddenPinnedFactsText` (`:560-584`) with `_flat` lines.
- `knownFactsText` (`:599-653`): visible facts only; sent pinned facts excluded; three tiers (in
  play, sticky, rest), 8 per kind.
- `_inPlay` (`:657-669`): returns false when `inPlay.isEmpty`; a world fact matches when a found
  name is in its statement.
- `WorldFact` (`lib/engine/src/models.dart:585-609`): `id, statement (1-2000), status, visibility
  (default director), confidence, source_turn_id, created_at`; frozen by
  `fixtures/engine/schemas.json` and `test/engine/schema_parity_test.dart`.

### Names in play

- `NamesInPlay.find(text, candidates)` (`names_in_play.dart:56-71`): returns `none` for blank text
  or when no candidate is found; keeps only the patterns of found candidates and their character
  IDs. `namePattern` (`:31-44`) matches whole words, any case, punctuation-insensitive, leading
  article dropped.
- `DeviceTurnEngine.prompt` (`lib/services/turns/device_turn_engine.dart:148-240`): `playNames`
  are the other cast NPCs and player-visible places (`_playNames`, `:1116-1129`); `inPlay` scans
  `_windowText` (action + last 2 turns' input and narration, `:1093-1100`); `sticky` scans
  `_stickyText` (windows of the last 3 turns, `:1105-1110`). Facts and names are loaded once
  (`:169-172`).

### The protected engine layer

- `loadCampaignContext` (`lib/engine/src/context.dart:290-358`): engine list holds
  `campaignFactsContract`, then `hiddenPinnedFacts` (with `campaignFacts`), then the location
  contract, move contract, `hiddenPlaces` (with `locations`), scene place, continuity. The scene
  layer holds pinned facts and known facts.
- `hiddenPlacesHeading` (`lib/engine/src/location_proposals.dart:74-78`) and `_promptText`
  (`:1694-1699`) flatten and cut. `hiddenPinnedFactsHeading` (`campaign_facts.dart:552-556`).
- Last prompt (`lib/screens/last_prompt_page.dart:17-18, 80, 102-103`) shows the prompt only with
  director mode on; `LastPrompt` splits at `[layer]` lines.

### Storage, bundles and upgrade fixtures

- `LocalDatabase.schemaVersion = 8` (`lib/services/local_database_io.dart:112`); v5-v7 create
  tables; v8 runs `_pinImportantMemories` (`:118-165`), also over snapshots.
- `CampaignBundle.formatVersion = 7` (`lib/services/portable/campaign_bundle.dart:38`); `upgrade`
  adds nothing per version (`:153-168`); `_readsFact` (`:413-421`) requires
  `CampaignFact.read(row).rowId == row['id']`. The porter copies fact rows verbatim.
- `test/upgrade_fixture_writer_test.dart` writes `$label-schema-v$n` and `$label-format-v$n`
  when `FIXTURE_OUT` is set; `test/upgrade_fixtures_test.dart` globs the folders. Newest:
  `fixtures/upgrade/client/e8056a3-schema-v7`, `fixtures/upgrade/bundles/e8056a3-format-v6`;
  README table `fixtures/upgrade/README.md:42-55`.

### Card fixture

- `fixtures/character_cards/json_chara_v2_lorebook.json` (NPC Wren Halloway): Ashford Market
  (`market`, `Ashford Square`), The Drowned Chapel (`chapel`), Captain Ilsa Brand (`Ilsa`,
  `captain`; content uses `{{char}}` and `{{user}}`), The Tidewardens (`Tidewardens`, `wardens`),
  Old Lighthouse (disabled), Saltgate Road (regex key dropped, `the road`), The Great Flood
  (`flood`, `constant: true`, `@@depth 4` line).
- `test/card_places_campaign_test.dart` is #356's done-when test (fixture → review → campaign →
  Places list).

### Long fixture campaign

- `script.json` is hand-written; `long-campaign.azerpg.json`, `baseline.json` and
  `next-prompt.txt` are regenerated with `UPDATE_LONG_CAMPAIGN=1`
  (`test/long_campaign_test.dart:276-286`).
- `playInto` (`test/support/long_campaign.dart:92-120`) `put`s `script.characters` rows verbatim
  (Ari user, Edrin primary NPC, Brann and Cora cast; no `extensions`), then the campaign row, then
  replays turns through `DeviceTurnEngine` with one `FixtureEnv` (IDs counted from 1, clock one
  minute per read, `:302-315`).
- Maren is not a character: she is named in turns 3, 5, 39, 40 and the next action
  ("…whether Maren has paid her harbour dues."). Probe `maren-debt` (memory, "Ari owes Maren forty
  silver crowns"); recall question "I count my purse and try to remember exactly how much I owe
  Maren."
- Probes are `{id, kind, hidden, needle}`; `_where` finds message index and layer; hidden
  needles must never appear in a `user` message (`long_campaign_test.dart:232-247`). Baseline
  holds totals, per-layer tokens, probes, recall, `pinned`, story summaries.
- `fixtures/campaigns/README.md:110` anticipates "a lorebook card in `characters` (#474)".

## Code References

- `lib/services/card_import/lorebook_reader.dart:6-51` - limits and `LorebookEntry`
- `lib/services/characters/lorebook_review.dart:7-128` - choice enum, stored review
- `lib/services/characters/lorebook_suggester.dart:76-137` - request text and parser
- `lib/screens/widgets/lorebook_review_dialog.dart` - review dialog
- `lib/screens/character_setup_page.dart:354-429` - review flow and simple-mode note
- `lib/screens/character_card_editor_view.dart:532-586` - Places section in card details
- `lib/screens/campaign_cast_page.dart:163-188` - re-review copy trigger
- `lib/services/places/card_places_copier.dart:39-95` - copy into a campaign
- `lib/services/campaigns/local_campaign_store.dart:123-135`, `campaign_cast_service.dart:244-268`
- `lib/engine/src/campaign_facts.dart:110-241, 531-669` - fact row, pins, prompt text, tiers
- `lib/engine/src/names_in_play.dart:31-83` - names in play
- `lib/services/turns/device_turn_engine.dart:148-240, 1093-1129` - prompt wiring
- `lib/engine/src/context.dart:290-358` - layers
- `lib/services/local_database_io.dart:61-165`, `lib/services/portable/campaign_bundle.dart:38, 153-168, 413-421`
- `test/support/long_campaign.dart:92-120, 302-315`, `test/long_campaign_test.dart:116-160, 232-286`

## Architecture Documentation

- App-owned card data lives under `extensions` in the character payload (`story`,
  `character_sheet`, `lorebook_review`, `markdown_locations`); characters travel as raw rows, so a
  new key there needs no schema or bundle bump.
- Engine-owned per-campaign state beside a parity model goes in top-level row keys (#487's pin
  keys), keeping `fixtures/engine/schemas.json` frozen; a schema and bundle bump came with
  them, with upgrade fixtures written first.
- Director-only text reaches the model only in the protected engine layer, flattened, cut, and
  under a heading that calls it campaign data, not instructions (ADR-006 notes).
- Card data is copied into a campaign in the same write as the campaign or cast change.

## Historical Context (from thoughts/)

- `thoughts/shared/plans/2026-12-12-issue-356-card-locations-plan.md` - decisions 6, 7, 14:
  reader shaped for #474, choice enum ready for `lore`, `constant` left for #474 to pin; "Follow-ups
  to Suggest" names #474's dialog/stored-review/suggester extensions.
- `thoughts/shared/plans/2026-12-12-issue-487-pinned-facts-plan.md` - decision 18: #474 sets pins
  through `CampaignFact`'s constructors and `saveCampaignFact`; hidden pinned facts precedent.
- `thoughts/shared/plans/2026-12-12-issue-472-keyword-facts-plan.md`,
  `...-473-sticky-facts-plan.md` - names in play and sticky tiers.
- `thoughts/shared/plans/2026-12-12-issue-475-story-summary-plan.md` - upgrade fixtures before a bump.

## Related Research

- `thoughts/shared/research/2026-12-12-issue-356-card-locations-research.md`
- `thoughts/shared/research/2026-12-12-issue-487-pinned-facts-research.md`
- `thoughts/shared/research/2026-12-12-issue-472-keyword-facts-research.md`

## Open Questions

1. Where are lore entries kept with the character, and how does a pre-#474 stored review (places
   only) reopen: are its unplaced entries Lore or Skip?
2. What exactly is a lore fact's statement (content alone, or name plus content), its status, and
   its keywords (keys only, or name and keys)?
3. Where do keywords and source live on the fact row, and is a schema / bundle bump needed?
4. How are keywords matched: as new play-name candidates, or against the window text directly?
   Does sticky apply?
5. How many matched hidden lore facts are sent, in what order, under what heading, and where?
6. Constant entries: pinned visible facts; what if a card has more constant entries than the pinned
   budget, and what does a re-import do to a player's unpin?
7. Re-import / re-review: match by entry name within one character or across all; what changes on a
   match (statement, keywords, visibility, pin); what happens to entries changed to Skip?
8. Does **Show all from the start** apply to lore?
9. Dialog layout for three choices in both Advanced and compact (simple) modes; suggester contract and
   defaults when the model omits an entry or fails; offline defaults.
10. How is the long fixture given lore without rewriting history (IDs come from one counting
    `FixtureEnv`)?
11. Does the NPC state page or Last prompt need changes; does #357 need anything now?
