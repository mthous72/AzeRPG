---
date: 2026-12-12T06:17:10-05:00
researcher: mhouston-motzengineering
git_commit: e03036e2ae1cfaac48382ba6b934d72ad66302bc
branch: feat/issue-472-keyword-facts
repository: AzeRPG
topic: "Issue #472: put facts whose subject is named in play into the prompt first"
tags: [research, codebase, campaign-facts, prompt, device-turn-engine, locations, cast, long-campaign]
status: complete
last_updated: 2026-12-12
last_updated_by: mhouston-motzengineering
---

# Research: Issue #472, facts named in play go into the prompt first

**Date**: 2026-12-12T06:17:10-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: e03036e2ae1cfaac48382ba6b934d72ad66302bc
**Branch**: feat/issue-472-keyword-facts (worktree based on `dev/epic-476-context`)
**Repository**: AzeRPG (mthous72/AzeRPG)

Paths are relative to `client/` unless they start with `docs/`, `fixtures/` or `thoughts/`.

## Research Question

[#472](https://github.com/mthous72/AzeRPG/issues/472) (epic #476): when the engine picks facts for
a turn's prompt, collect the names in play from the player's action and the last 2 turns (the
names and aliases of characters, NPCs and places). Facts that name one of them, or whose text
contains one, go first. Leftover room goes to the most recently changed facts, as today. Keep 8
per kind. Matching is whole-word and case-insensitive, ignores punctuation, and uses aliases.
Hidden facts stay out. With nothing matched, the prompt must be the same as today. The long
fixture campaign (#471) records the effect.

This document records how the code works today.

## Summary

- `knownFactsText(facts, names)` (`lib/engine/src/campaign_facts.dart:392-419`) is a pure
  function. For each kind (memory, relationship, world fact) it:
  1. keeps facts that are `playerVisible` and that `_describe` can word;
  2. sorts them by `changedAt`, then by `id`;
  3. keeps the last `maxFactsInPrompt` (8);
  4. prints them oldest first under `Known memories:` / `Known relationships:` /
     `Known world facts:`.

  It takes no turns, action or places.
- Facts refer to characters by ID only. A memory has `ownerId`. A relationship has
  `subjectId` and `objectId`. A world fact has no structured reference, only `statement`. **No
  fact refers to a place by ID**, so a fact can match a place only through its text.
- The only caller is `DeviceTurnEngine.prompt` (`lib/services/turns/device_turn_engine.dart:213-215`).
  Everything #472 needs is already in scope there:
  - `playerInput`
  - `existing` (the stored turn rows)
  - `user`, `npc` and `cast` (`CastMember.aliases` is filled from the row)
  - `places` (a `LocationMap?` whose `Location`s have `name` and `aliases`)
- The user and primary NPC are read by `_character` (`:1044-1054`), which **drops their
  aliases**. Only cast members carry aliases today.
- The one existing whole-word, case-insensitive name matcher is `castMemberInScene`
  (`lib/engine/src/campaign_cast.dart:49-74`). It builds a Unicode regex with
  `(?<![\p{L}\p{N}])name(?![\p{L}\p{N}])` for the name and each alias.
- `knownFactsText` has **no parity coverage**. The library doc says so (`campaign_facts.dart:6-8`).
  `fixtures/engine/*` hold no facts, and `test/engine/parity_test.dart` never touches it. The
  "same as today" guarantee rests on unit tests and the #471 long-campaign baseline.

## Detailed Findings

### The fact model (`lib/engine/src/campaign_facts.dart`)

- `CampaignFact` (`:70-149`) has these fields:
  - `campaignId`
  - `kind`: one of `FactKind.values` (`:45-50`)
  - `ownerId`: the memory owner, or the relationship's `subjectId`, or null for a world fact
  - `record`: a `Memory`, `Relationship` or `WorldFact` (`models.dart:469-609`)
- `playerVisible` (`:128-131`) is true when `visibility == player`, and a world fact must also
  not have `status == private`.
- `changedAt` (`:134-139`):
  - a relationship's `updatedAt`
  - a memory's or world fact's `createdAt`
  - These are ISO strings from `EngineEnv.now()`, compared as strings.
- The record fields that could be matched as text:
  - `Memory.content` (≤2000)
  - `Relationship.label` (≤100)
  - `WorldFact.statement` (≤2000)
- `_describe(fact, names, length, news:)` (`:364-385`) words a fact:
  - A memory reads `"<owner> remembers: <content>"`.
  - A relationship reads `"<from> toward <to>: <word> (<label>)"`, with the word from
    `relationshipWord` (`:347-353`).
  - A world fact is its statement.

  It returns null when `names` (ID → name) has no entry for the owner, subject or object, and
  such a fact is left out. Text is cut by `_short` (`:422-427`) to `_promptLength` = 300 code
  points.
- `knownFactsText` (`:392-419`) calls `lines(kind)` twice per kind: once in the `if case`
  test, once to build. The tie-break on equal `changedAt` is `CampaignFact.id`, so the
  selection is deterministic.
- Constants: `maxFactsInPrompt = 8` (`:36`), `maxFactsPerTurn = 5` (`:33`).
- Character matching in proposals (`_fact.character`, `:264-275`) compares `pyStrip(name)`
  case-insensitively, by exact name or ID. It does not use aliases.

### The caller (`lib/services/turns/device_turn_engine.dart:145-256`)

These are in scope inside `prompt(...)` before `loadCampaignContext`:
- **Player action:** `playerInput: String`. For an opening (`opening: true`) the action sent is
  `openingAction` instead (`:235`).
- **Turns:** `existing: List<Map<String, dynamic>>`, the stored rows. `_history` (`:1059-1082`)
  sorts them by `sequence`. It reads `player_input` and `narration`, and gives the opening turn
  `openingAction` as its input. `latestPlaceId(existing)` (`:166`) already reads the rows.
- **Characters:**
  - `user` and `npc` are `Character?` from `_character`, which keeps only id, name, role and
    description (`:1044-1054`). `Character` has an `aliases` field (`models.dart:441, 459`),
    but it is left empty here.
  - The raw row (`_store.character(id)`) holds `aliases`.
  - `cast` (`:162`, `_cast` at `:778-819`) is a list of `({CastMember member, Character
    character})`. `member.aliases = jsonStrings(row['aliases'])`. There are at most
    `maxCampaignNpcs` (6) cast members, and none shares a name with the user or NPC.
- **Places:** `places: LocationMap?` (`:163`, `_placeMap` at `:585-595`), or null when there
  are none or they are unreadable. `places.locations` holds each `Location` with `name`,
  `aliases` (`locations.dart:240`) and `playerVisible` (`:262`).
- **ID → name map:** `names` is built by `_names([user, npc, ...cast characters])` (`:694-697`).

### Name matching that exists today

- `castMemberInScene` (`campaign_cast.dart:49-74`) is the only whole-word matcher in `lib/`.
  - It is case-insensitive and Unicode, it escapes the name, and it skips blank names.
  - Punctuation next to a name counts as a boundary ("Bran's" matches "Bran"; "Brandon"
    does not).
  - Internal whitespace or punctuation must match exactly ("Silver  Gate" and "Silver-Gate"
    do not match "Silver Gate").
  - It is private to that check and recompiles the regex on each call.
- `locationKey` (`locations.dart:303-307`) normalises a place name: trim, lowercase, collapse
  whitespace, drop a leading "the"/"a"/"an". `LocationMap.find(name)` (`:522`) looks up the
  whole string that way. It is an exact lookup, not a search inside text. `locationProblems`
  (`:427-434`) guarantees that each name or alias key belongs to one place.
- `_same` (`campaign_facts.dart:343-344`) is a trim + lowercase + collapse-whitespace compare
  for duplicate facts.
- `py_text.dart` provides `pyStrip`, `pyLen`, `pySlice` and `pyCompare`. It has no word or
  token helpers.

### Places in the prompt, for comparison (`lib/engine/src/location_proposals.dart`)

- `knownPlacesText(map, focusId:)` (`:1413-1425`) keeps player-visible places in
  `placesByRelevance` order (`:1390-1407`): focus, then ancestors, children, linked places,
  then the rest by `_latestFirst`. It takes `maxKnownPlacesInPrompt`.
- `hiddenPlacesText` (`:1430-1441`) goes into the protected engine layer. It does not take
  names into account. The issue suggests a separate PR for name-ordering places.

### Where the text lands (`lib/engine/src/context.dart:285-329`)

`knownFacts` is a plain string in the scene context. It comes after `cast` and `storyDetails`,
and before `currentPlace` and `knownPlaces`. The context doc (`:241-249`) calls it "the facts
the player may know (see `knownFactsText`)".

### Tests that pin today's output

- `test/engine/campaign_facts_test.dart:337-404` ("the prompt"):
  - exact text for player-only filtering
  - `maxFactsInPrompt + 3` world facts with `_ClockEnv`, of which the last 8 are kept, oldest
    first (`:373-391`)
  - a fact naming a gone character is dropped (`:393-404`)
  - `:406+` compares against the backend prompt
- `test/campaign_facts_turns_test.dart:249-276`: through `DirectTurnProvider`, the second
  turn's context contains the exact known-facts block, and hidden text appears in no message.
- `test/engine/location_proposals_test.dart:903, 928` and `test/location_turns_test.dart:307`
  check that the facts block comes before the places block.
- Parity (`test/engine/parity_test.dart`, `fixtures/engine/context.json`) has no fact cases.
  `fixtures/engine/README.md` asks that new behaviour not be added there.

### The long fixture campaign (#471 plan, not merged into the dev branch yet)

From `AzeRPG.worktrees/feat-issue-471-last-prompt-view/thoughts/shared/plans/2026-12-11-issue-471-last-prompt-view-plan.md`:
- The data is in `fixtures/campaigns/long-campaign/script.json`. The generated files are
  `baseline.json`, `next-prompt.txt` and `long-campaign.azerpg.json`.
- The loader is `test/support/long_campaign.dart`, with `FixtureEnv`: the clock moves one
  minute per read and IDs are counted.
- The test is `test/long_campaign_test.dart`. Rewrite the baseline with
  `UPDATE_LONG_CAMPAIGN=1`.
- Cast: Ari (user), Edrin (primary NPC), Brann and Cora (cast). **Maren is not a character.**
  She exists only in narration and facts.
- Turns 39-40 and `next_action` name the Silver Gate and Maren.
- Probes relevant to #472:

  | Probe | Kind | Introduced | Named late | Matching note |
  |---|---|---|---|---|
  | `gate-password` | world fact | turn 3 | yes | Text "The Silver Gate opens to the word Saltglass" holds the place name "Silver Gate" |
  | `maren-debt` | Ari's memory | turn 5 | yes | Matches only if "Maren" is a name in play, or through Ari |
  | `edrin-trust` | relationship | | no (control) | |
  | `lighthouse-fire` | world fact | | no (control) | |
  | `brann-oath` | memory | | no (control) | |

- The test asserts that the prompt is deterministic and that hidden probes appear in no
  `user` message.

### Docs that describe fact selection

- `docs/platform-support.md:99-102`: "Later prompts list … the latest eight memories, eight
  relationships and eight world facts, each cut to 300 characters." The retired backend's
  prompt had no list.
- `docs/architecture/llm-orchestration.md:9, 26`: step 1 "Retrieve active scene, relevant NPCs,
  memories, world facts"; the prompt "lists the memories, relationships and world facts the
  player may know".

## Code References

- `client/lib/engine/src/campaign_facts.dart:36` - `maxFactsInPrompt = 8`
- `client/lib/engine/src/campaign_facts.dart:128-139` - `playerVisible`, `changedAt`
- `client/lib/engine/src/campaign_facts.dart:364-385` - `_describe`
- `client/lib/engine/src/campaign_facts.dart:392-419` - `knownFactsText`
- `client/lib/engine/src/models.dart:429-467` - `Character` (has `aliases`)
- `client/lib/engine/src/models.dart:469-609` - `Memory`, `Relationship`, `WorldFact`
- `client/lib/services/turns/device_turn_engine.dart:145-256` - `prompt`; the facts call is at `:213-215`
- `client/lib/services/turns/device_turn_engine.dart:694-697, 778-819, 1044-1082` - `_names`, `_cast`, `_character`, `_history`
- `client/lib/engine/src/campaign_cast.dart:28-74` - `CastMember`, `castMemberInScene`
- `client/lib/engine/src/locations.dart:236-262, 296-307, 493-522` - `Location` name/aliases, `locationKey`, `LocationMap`
- `client/lib/engine/src/location_proposals.dart:1386-1425` - `placesByRelevance`, `knownPlacesText`
- `client/lib/engine/src/context.dart:241-249, 321-329` - where `knownFacts` goes
- `client/lib/engine/src/turn_history.dart:18-21` - `historyTurnLimit = 8`, `historyTokenBudget = 3000`
- `client/test/engine/campaign_facts_test.dart:337-404`, `client/test/campaign_facts_turns_test.dart:249-276`

## Architecture Documentation

- Engine functions in `lib/engine/src` are pure and take plain data. The service
  (`DeviceTurnEngine`) reads the store and passes strings into `loadCampaignContext`.
  Device-only features (facts, cast, places) have no parity fixtures (ADR-009).
- Determinism comes from `EngineEnv` times and IDs and from explicit tie-breaks (`id`).
- Text from players or models goes through the `py_text` helpers rather than `String.trim` or
  `length`.

## Historical Context (from thoughts/)

- `thoughts/shared/research/2026-12-10-issue-346-location-proposals-research.md`: describes
  `knownFactsText` and where facts sit in the scene context.
- `thoughts/shared/research/2026-12-11-issue-437-simple-mode-memory-research.md`: lists
  `knownFacts` among the prompt inputs.
- #471 plan (other worktree, read-only): the long campaign and baseline that #472 must
  rewrite.

## Related Research

- `thoughts/shared/research/2026-12-10-issue-346-location-proposals-research.md`
- `thoughts/shared/research/2026-12-11-issue-437-simple-mode-memory-research.md`

## Open Questions

1. **The player character and the primary NPC.** Should their names be "names in play"? They
   appear in nearly every turn. If they count, every memory owned by Ari or Edrin and every
   relationship involving them would match, and the selection would fall back to recency.
   This decides whether `maren-debt` (Ari's memory) gets in.
2. **Non-character names.** Maren is not a character or place, so the issue's name sources
   cannot trigger on her. Should `maren-debt` be expected to come through? Or should the
   fixture make Maren a cast member or place, or should names also come from somewhere else?
3. **Output order.** Should the final list stay oldest-first by `changedAt` (stable text and
   minimal diff), or put matched facts first?
4. **What text to match.** Should a fact's text be matched in full, or as the 300-character
   cut `_describe` output? For memories and relationships, does the label or content count
   besides owner, subject and object IDs?
5. **Hidden places.** Do hidden places' names and aliases count as names in play? The facts
   are still player-visible, but the choice reveals that the name matters.
6. **"Last 2 turns".** Are these the last 2 stored rows by `sequence`? Does the opening turn's
   `openingAction` stand-in count as player input?
7. **Aliases.** Should the user and NPC aliases be read from their rows (`_character` drops
   them)? What does "ignores punctuation" mean for multi-word names ("Silver-Gate" vs "Silver
   Gate")? `castMemberInScene` treats internal punctuation literally.
8. **Shared matcher.** Should `castMemberInScene`'s regex become a shared helper (and be
   cached per name), or should #472 add its own?
9. **Merge order.** #471 is not merged into `dev/epic-476-context`. #472's baseline rewrite
   depends on it landing first.
