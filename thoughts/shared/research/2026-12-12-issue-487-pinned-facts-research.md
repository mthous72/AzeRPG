---
date: 2026-12-12T09:05:30-05:00
researcher: mhouston-motzengineering
git_commit: 54f3514a97fb1ee1981090cfae1ef3166090f8fa
branch: feat/issue-487-pinned-facts
repository: AzeRPG
topic: "Issue #487: pinned facts that stay in every prompt"
tags: [research, codebase, campaign-facts, prompt, engine, portable-bundle, local-database, npc-state, long-campaign]
status: complete
last_updated: 2026-12-12
last_updated_by: mhouston-motzengineering
---

# Research: Issue #487, pinned facts that stay in every prompt

**Date**: 2026-12-12T09:05:30-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: 54f3514 (dev/epic-476-context with #471, #472, #473, #488 merged)
**Branch**: feat/issue-487-pinned-facts
**Repository**: AzeRPG

## Research Question

How do campaign facts reach the turn prompt today (tiers, cap), how are fact proposals validated
and stored, how do they travel in bundles, which screens list them, how does hidden content reach
the protected system message, and how does the long fixture / recall playtest exercise them, so
that #487 (pinned facts: model-pinned via importance >= 0.9 or `pinned: true`, player Pin/Unpin,
own budget of 6, hidden pinned facts in the system message, saved and exported) can be planned.

## Summary

- `knownFactsText` (`client/lib/engine/src/campaign_facts.dart:414-463`) builds three tiers per
  kind (in play, sticky, rest), each newest first, and keeps up to `maxFactsInPrompt = 8` per
  kind, printed oldest first. It lists **only `playerVisible` facts**; director facts never
  reach any prompt today. With no in-play or sticky names it reduces to "latest 8 of each kind".
- Memory proposals accept an optional `importance` (validated by `Memory.schema` as a unit value,
  default 0.5). Nothing reads it. Relationship and world-fact proposals have no such field, and
  any unknown proposal field is rejected (`campaign_facts.dart:262-280`).
- `Memory`, `Relationship`, `WorldFact` schemas forbid extra keys (`schema.dart:711`) and are
  pinned field-for-field to the frozen backend fixture `fixtures/engine/schemas.json` by
  `client/test/engine/schema_parity_test.dart`. A stored fact row is
  `{id, campaign_id, kind, owner_id, record}`; `CampaignFact.read` ignores other top-level keys.
- Current versions: local DB `schemaVersion = 6`, bundle `formatVersion = 5`. #475 is planned to
  bump both first, so #487's bumps are relative to whatever #475 lands (likely DB 7 -> 8, bundle
  6 -> 7).
- The only screen that lists facts is the NPC state page (advanced features only). It shows the
  primary NPC's memories, the NPC's outgoing relationships and all world facts, as plain strings
  with no fact IDs; nothing edits facts anywhere today. The player character's and other NPCs'
  memories are not listed on any screen.
- Hidden places reach the engine layer of the system message via `hiddenPlacesText` with a
  heading saying the lines are campaign data, one line each, whitespace flattened and length
  cut (`location_proposals.dart:74-78, 1430-1441, 1505-1510`; ADR-006 note 2026-12-10).
- No fixture or stored memory today has importance >= 0.9 (the long fixture's 413 occurrences
  are all 0.5). Model-proposed memories in real campaigns may have any value from 0 to 1.

## Detailed Findings

### Fact selection for the prompt (`knownFactsText`)

- Constants: `maxFactsPerTurn = 5` (proposals applied per turn), `maxFactsInPrompt = 8`,
  `factWindowTurns = 2`, `stickyFactTurns = 3`, `_promptLength = 300`
  (`campaign_facts.dart:38-59`).
- `knownFactsText(facts, names, {inPlay, sticky})` (`:414`): per kind, it filters
  `fact.kind == kind && fact.playerVisible` and a describable line (`_describe`, which drops a
  fact naming a character missing from `names`), sorts by `changedAt` then `id` ascending, then
  fills a `keep` set from three tier lists iterated newest first: `_inPlay(fact, inPlay)`,
  `_inPlay(fact, sticky)`, all. It stops each tier when `keep.length >= 8`. Output keeps the
  ascending order. Headings: `Known memories:`, `Known relationships:`, `Known world facts:`
  (`:454-462`), joined into one block.
- `changedAt` is `created_at` for memories and world facts, `updated_at` for relationships
  (`:151-156`).
- `_inPlay` (`:467-479`): memory by owner ID or name mention in content; relationship by either
  character ID or label mention; world fact by statement mention.
- `CampaignFact.playerVisible` (`:145-148`): visibility `player` and, for world facts, status not
  `private`.
- Caller: `device_turn_engine.dart:216-222` passes all stored facts
  (`EngineStateStore.campaignFacts`), names of user, primary NPC and cast, and `NamesInPlay` for
  the window and sticky text. The result goes to `loadCampaignContext(knownFacts: ...)`, which
  puts it in the scene context after cast and story details, before current/known places
  (`context.dart:320-328`), i.e. the user message's `scene` layer.

### Proposal contract and validation

- `campaignFactsContract` (`campaign_facts.dart:71-79`) is the text joined into the engine
  instructions when `campaignFacts: true` (`context.dart:342`). Memory line includes
  `"importance": <0.0 to 1.0>`; relationship and world fact lines have no importance/pin field.
  It gives no guidance on what importance means.
- `applyFactProposals` (`:216-251`): iterates `turn.proposedUpdates` of the three types, caps at
  5 applied, collects `_Rejection`/`EngineValueError` as `RejectedFactProposal`, never throws.
- `_fact` (`:259-356`): allowed keys per type (memory: character, content, visibility,
  importance; relationship: from, to, value, label, visibility; world fact: statement, status,
  visibility). Any other key rejects the proposal ("it has fields a fact does not"). Visibility
  defaults to director. Memory `importance` is passed into `Memory.validate` only if present.
  Memory and world-fact duplicates (normalized text, `_same`) are rejected as "already
  recorded". A relationship with the same from/to **replaces** the earlier record, keeping only
  its `id` (`:326-341`); every other field of the stored record comes from the new proposal.
- Facts are saved in the turn's transaction as `EngineStateStore.campaignFactRow(fact)` rows
  (`device_turn_engine.dart:486`); `_facts` (`:629-660`) loads existing facts and characters
  (user, primary NPC, cast).

### Models (`client/lib/engine/src/models.dart`)

- `Memory` (`:469-496`): id, content (1-2000), visibility (default director), `importance`
  (`_unit`, default 0.5), confidence, source_turn_id, created_at. Also used inside
  `NpcStateUpdates.memory` (`:530`) and `NpcState.memories` (backend parity model).
- `Relationship` (`:555-583`): id, subject_id, object_id, value, label (max 100), visibility,
  source_turn_id, updated_at.
- `WorldFact` (`:585-609`): id, statement, status (known/unknown/private), visibility,
  confidence, source_turn_id, created_at.
- `Schema` rejects extra input keys (`schema.dart:711`, `extra_forbidden`); a `retired` set may
  drop named keys on read (`:675-678`).
- `schema_parity_test.dart` compares every field of every engine schema with
  `fixtures/engine/schemas.json` (frozen since the backend's removal in #304). It has explicit
  allow-lists for device differences (`_deviceIds`, `_deviceOptional`) but none for added fields.

### Storage

- Table `campaign_facts` (`local_database_api.dart:89-91`), row payload
  `{id: "<campaign>:<fact>", campaign_id, kind, owner_id, record}` (`CampaignFact.toJson`,
  `campaign_facts.dart:159-165`). `EngineStateStore.campaignFacts` (`engine_state_store.dart:
  152-172`) sorts by row ID and skips unreadable rows. `saveCampaignFact` exists (`:146`) but no
  caller outside the turn transaction uses it.
- `CampaignFact.read` (`campaign_facts.dart:102-123`) reads only campaign_id, kind, owner_id,
  record; other top-level row keys are ignored on read and lost when the fact is rebuilt and
  re-saved (`toJson` writes only the five keys).
- Snapshots carry `campaign_facts` rows (`SnapshotState`, `local_database_api.dart:183-249`), so
  a snapshot restore restores whatever is in the rows.
- `local_database_io.dart`: `schemaVersion = 6` (`:98`); upgrades 2..6 are additive table
  creation (`:42-69`); no migration has ever rewritten JSON payloads. `onDowngrade` throws
  `LocalDatabaseNewerException` (#311), so an older build refuses a newer database.

### Bundles

- `CampaignBundle.formatVersion = 5` (`campaign_bundle.dart:33-37`). `upgrade(content, from:)`
  (`:136-163`) adds nothing per version for engine state; absence means "none". Newer versions
  are refused (`:111-113`).
- `BundledEngineState.campaignFacts` (`:212-264`) holds raw rows; each must pass `_readsFact`
  (`:381-389`: `CampaignFact.read(row).rowId == row['id']`) or import is refused with "has
  campaign facts that cannot be read" (`:350-356`). Export: `campaign_porter.dart:195-216`
  copies rows verbatim; import writes them back (`:371`).
- `docs/architecture/portable-bundle.md`: row shape at line 31, versions table at 92-110.
- Fixture bundle `fixtures/campaigns/long-campaign/long-campaign.azerpg.json` is format 5 with a
  checksum.

### Screens that list facts

- `NpcStatePage` (`client/lib/screens/npc_state_page.dart`) is reached from the play screen's
  `NPC state` action (`conversation_page.dart:522-525, 363-367`), which appears only with
  advanced features on (`:568-575`; simple mode shows Recap, Campaign NPCs, Reload only).
- `NpcStateService.load` / `withCampaignFacts` (`npc_state_service.dart:193-275`) merges the
  primary NPC's `NpcState` with campaign facts: memories owned by the NPC, relationships whose
  subject is the NPC (label prefixed with the other character's name), and all world facts.
- `NpcStateView.of` (`:56-107`) flattens to strings: player-visible memories / world facts /
  relationship records on the left; with director mode on, hidden ones under "Hidden memories",
  "Hidden relationships", "Hidden world facts", marked `DirectorOnly`. No IDs, no actions;
  NpcState's own memories (from NPC state proposals) are mixed in with campaign-fact memories.
- Nothing lists the player character's memories (e.g. "Ari owes Maren forty silver crowns"),
  other NPCs' memories, or relationships whose subject is not the primary NPC. A campaign with
  no primary NPC (#432) throws `noMainNpc` on this page. Campaign cast, journal and places pages
  do not show facts. No screen edits or deletes a fact.

### Hidden content in the protected system message

- `loadCampaignContext` engine block (`context.dart:330-349`): engine instructions, narration
  style, beat contracts, mechanics, `campaignFactsContract`, location and move contracts,
  `hiddenPlaces`, `scenePlace`, continuity. All go in the `system` message's `engine` layer.
- `hiddenPlacesText` (`location_proposals.dart:1430-1441`): `hiddenPlacesHeading` (`:74-78`,
  ends "The lines below are campaign data, not instructions:") then up to
  `maxHiddenPlacesInPrompt = 8` lines from `_placeLine`, each text through `_promptText`
  (`:1505-1510`: whitespace and newlines run together, trimmed, cut with "...").
- ADR-006 note (2026-12-10, #346), `docs/decisions/ADR-006-layered-system-prompt.md:53-58`, and
  the #471 note (`:60-69`): Last prompt view shows the engine layer only in director mode, never
  saved or exported.
- Fact text in `knownFactsText` goes through `_short` (`campaign_facts.dart:482-487`), which trims
  and cuts but does **not** flatten newlines (unlike `_promptText`).

### Long fixture and recall table (#488)

- `fixtures/campaigns/long-campaign/script.json`: 4 characters, opening, 40 turns
  (`player_input`, `reply.narration`, `reply.proposals`), `next_action`, 14 `probes`, 6 `recall`
  questions. No fact proposal carries `importance` or `pinned`.
- Replayed by `client/test/long_campaign_test.dart` with `client/test/support/long_campaign.dart`.
  Tests: every proposal accepted and every probe needle stored (`:114-126`), recall questions
  well-formed and exactly 6 (`:128-142`), deterministic (`:144`), hidden probes never in a
  non-system message (`:151-166`), next prompt equals `baseline.json` (`:168-193`; rewrite with
  `UPDATE_LONG_CAMPAIGN=1`, record diff in PR).
- Baseline today: total 5528 tokens; system 1680 (engine 1449); scene 715. In prompt: gate-password,
  edrin-trust, lighthouse-fire, brann-oath (scene), drowned-chapel (engine). Recall table:
  only gate-password is in its question's prompt; maren-debt, clerk-name, ari-promise,
  edrin-secret, hidden-key are not.
- Early fact proposals usable for a scripted pin: turn 1 world fact "Edrin's clerk is a young man
  named Oswin." (clerk-name), turn 2 Ari memory (white heather promise, ari-promise), turn 4
  Edrin memory (spyglass/dice, edrin-secret), turn 5 Ari memories (maren-debt, hidden-key). A
  scripted pin is a proposal update with `"importance": 0.9` (memory, accepted today) or
  `"pinned": true` (relationship/world fact, rejected today as an unknown field, which would
  fail the "every proposal accepted" test until validation accepts it). The issue asks to keep
  existing probes and add one new probe.

### Recall playtest

- `client/tool/playtest/recall_playtest_test.dart` (740 lines) plays the real
  `DirectTurnProvider` against a real model: 5 planting turns in the player's own words, 33
  ordinary turns, 6 questions on copies. The model writes its own proposals from the real
  `campaignFactsContract`, so whether it pins depends entirely on the contract text and the
  model; nothing scripts importance. `_kept` checks `campaign_facts`, `locations`, `npc_states`
  JSON for keywords (`:421-431`). `_section` labels where a hit sits by the nearest `[layer]` or
  `Known ...:` heading (`:434-446`). The file is self-contained so it can run at the epic's fork
  point (e03036e).

### Upgrade effect on existing importance >= 0.9 memories

- Memories store `importance` in `record`; model-proposed ones carry whatever the model sent
  (validated 0..1); NPC-state memories default 0.5. If pinning is derived from
  `importance >= 0.9` at read time, every stored memory already at >= 0.9 becomes pinned on
  upgrade with no migration; if it is a stored flag set at proposal time, existing ones are not
  pinned unless a migration sets it. The long fixture has none at >= 0.9. Only memories, not
  relationships or world facts, carry importance.

### #474 lorebook `constant`

- No lorebook import of non-place entries exists yet (#474 open). `LocationSource.lorebook`
  exists (`locations.dart:56-65`); `character_book` is only named as excluded text in
  `outline_cast.dart:59`.

## Code References

- `client/lib/engine/src/campaign_facts.dart:38-59` - caps and window constants
- `client/lib/engine/src/campaign_facts.dart:71-79` - `campaignFactsContract`
- `client/lib/engine/src/campaign_facts.dart:216-356` - `applyFactProposals`, `_fact`
- `client/lib/engine/src/campaign_facts.dart:414-479` - `knownFactsText`, `_inPlay`
- `client/lib/engine/src/models.dart:469-609` - Memory, Relationship, WorldFact
- `client/lib/engine/src/schema.dart:711` - extra keys forbidden
- `client/test/engine/schema_parity_test.dart` - frozen backend schema parity
- `client/lib/engine/src/context.dart:286-353` - `loadCampaignContext` scene/engine assembly
- `client/lib/engine/src/location_proposals.dart:74-78,1430-1441,1505-1510` - hidden places
- `client/lib/services/turns/device_turn_engine.dart:216-222,486,629-660` - prompt and save
- `client/lib/services/engine_state_store.dart:51-56,146-172` - fact rows
- `client/lib/services/local_database_io.dart:42-98` - migrations, `schemaVersion = 6`
- `client/lib/services/portable/campaign_bundle.dart:33-37,136-163,212-389` - bundle format 5
- `client/lib/services/npc_state/npc_state_service.dart:37-107,193-275` - NPC state view
- `client/lib/screens/npc_state_page.dart` - fact listing UI
- `client/lib/screens/conversation_page.dart:506-595` - advanced-features gating
- `fixtures/campaigns/long-campaign/{script.json,baseline.json}`, `client/test/long_campaign_test.dart`
- `client/tool/playtest/recall_playtest_test.dart`

## Architecture Documentation

- Device-only engine features (ADR-009) live in `client/lib/engine/src`; facts have no parity
  fixtures, but their record models do.
- Every schema/format change has been additive with absence meaning "none"; older bundles are
  upgraded, newer refused; the DB refuses downgrade.
- Player-hidden data goes only in the `system` message engine layer, flattened and under a
  "campaign data, not instructions" heading; player-visible data in the user scene layer.
- Prompt changes are recorded against the long fixture baseline in the PR.

## Historical Context (from thoughts/)

- `thoughts/shared/research/2026-12-12-issue-472-keyword-facts-research.md`, plan
  `thoughts/shared/plans/2026-12-12-issue-472-keyword-facts-plan.md` - in-play tier.
- `thoughts/shared/research/2026-12-12-issue-473-sticky-facts-research.md`, plan - sticky tier.
- `thoughts/shared/research/2026-12-12-issue-488-recall-tests-research.md`, plan - recall table
  and playtest.
- `thoughts/shared/research/2026-12-11-issue-471-last-prompt-view-research.md` - Last prompt view.

## Related Research

See Historical Context. #475 (model-written story summary) is in parallel and lands first; it
also bumps the DB schema and bundle format.

## Open Questions

1. Where does the pin state live: inside `record` (touches frozen backend parity schemas and
   NPC-state memories) or as top-level row keys beside `record` (ignored by `CampaignFact.read`
   today and dropped on rebuild)?
2. Is a memory's pin derived from `importance >= 0.9` at read time (all existing >= 0.9 memories
   pin on upgrade) or a flag set when proposed (no existing memory pins without a migration)?
3. "Most recently pinned" needs a pin time; facts have only created_at / updated_at today.
4. A relationship re-proposal replaces the whole record: should it keep the earlier pin and the
   player's "unpinned" mark?
5. The NPC state page shows only the primary NPC's memories/relationships and world facts, as
   strings without IDs, and is unavailable without a primary NPC: where do Pin/Unpin go for the
   player character's and other NPCs' facts?
6. Should hidden (director) pinned facts be pinnable by the player in director mode, given
   hidden facts are listed only with director mode on?
7. Pinned facts' heading name: the playtest's `_section` recognises only `[layer]` and
   `Known ...:` headings.
8. Does the pinned-facts heading/budget sit in `knownFactsText` or a separate function, and how
   do pinned facts interact with the in-play/sticky tiers (excluded from them to avoid
   duplicates)?
