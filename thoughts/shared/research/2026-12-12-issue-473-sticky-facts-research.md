---
date: 2026-12-12T07:14:32-05:00
researcher: mhouston-motzengineering
git_commit: edfb2530626d6635c4d13f83264648ac92dfbe64
branch: feat/issue-473-sticky-facts
repository: AzeRPG
topic: "Issue #473: keep a matched fact in the prompt for 3 more turns (sticky facts)"
tags: [research, codebase, campaign-facts, device-turn-engine, long-campaign, epic-476]
status: complete
last_updated: 2026-12-12
last_updated_by: mhouston-motzengineering
---

# Research: Issue #473 – sticky facts

**Date**: 2026-12-12T07:14:32-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: edfb2530626d6635c4d13f83264648ac92dfbe64 (dev/epic-476-context, with #471)
**Branch**: feat/issue-473-sticky-facts
**Repository**: AzeRPG

Paths are relative to `client/` unless they start with `docs/`, `fixtures/` or `thoughts/`.

## Research Question

Issue #473 (depends on #472, not merged): a fact put in the prompt because it matched a name
in play stays for the next 3 turns with no new match; sticky facts rank after facts matched
this turn and before recent filler; a new match restarts the count; nothing is saved (worked
out from the last few turns, so restart/reload gives the same result); cap 8 per kind holds;
long fixture comparison in the PR. The agent notes suggest running the same name scan over
each of the last 3 turns' windows, with the 3 as a named constant next to `maxFactsInPrompt`.

How does `DeviceTurnEngine.prompt` get the stored turns, how could the stateless scan be
computed there, how does `knownFactsText` pick and cap, what does the long fixture show, and
how do restart, restore and the offline path behave?

## Summary

- `DeviceTurnEngine.prompt` receives `existing` (raw turn rows from `LocalTurnStore.listTurns`)
  on every call; `_history` sorts them by `sequence` and turns them into `Turn`s, mapping the
  opening row's empty input to `openingAction`. The engine is built fresh per turn and holds no
  state, so anything derived from `existing` is the same after a restart.
- #472 (planned) scans the action plus the last 2 entries of `_history` into one
  `NamesInPlay` and passes it to `knownFactsText(..., inPlay:)`, which keeps matched facts
  first, then the most recent, capped at 8, printed oldest first. #473 needs a second tier
  between those two.
- A "window" of a past turn K, rebuilt from `_history`, is turn K's input plus turns K-2 and
  K-1 in full. The windows of the last 3 turns, joined, can be given to `NamesInPlay.find`
  like the current window.
- Because #472 already looks back 2 turns, a name said only in turn N's action counts as
  matched this turn on N, N+1 and N+2. Read literally, the windows union then keeps the fact
  sticky through N+5. The issue's "gone on N+4" assumes the name only matches on N. This is
  open question 1.
- Long fixture (simulated): the sticky tier adds world facts 11 and 14 (Cinder Road, named in
  turn 36) in place of 25 and 27. Memories and relationships do not change, and no probe
  changes compared with #472's predicted result.

## Detailed Findings

### How the prompt gets the turns

- Callers: `DirectTurnProvider` loads `existing = await store.listTurns(campaignId)`
  (`lib/services/turns/direct_turn_provider.dart:82`), creates `DeviceTurnEngine(store)` per
  stream (`:91`) and calls `engine.prompt(existing: existing, ...)` (`:205-214`). The long
  fixture calls it the same way (`test/support/long_campaign.dart:126-145`).
- `listTurns` → `LocalTurnRepository.listForCampaign` → `database.listCampaignItems('turns', …)`
  (`lib/services/turns/local_turn_store.dart:35-36`, `lib/services/local_repositories.dart:101-102`).
  The rows are in no promised order. Each row has `id`, `campaign_id`, `sequence`,
  `player_input`, `narration`, and the engine's turn fields.
- `sequence` is `existing.length + 1` when saved (`local_turn_store.dart:87`). The opening is
  sequence 1, with `player_input: ''` and `openingKey` set.
- `_history(campaign, existing)` (`lib/services/turns/device_turn_engine.dart:1056-1082`)
  sorts a copy by `sequence`, keeps rows with a String `id` that have player input or are the
  opening, and builds `Turn`s with `playerInput`/`narration`. The opening's input becomes
  `openingAction` ("The story begins.", `campaign_opening.dart:23`). The function is called once
  today, inside `TurnHistory.fromTurns` (`:237`). #472's plan computes `history` once at the
  top of `prompt` and adds `_namesInPlay(action, history, cast, places)`, which scans
  `history.skip(len-2)` (plan, Phase 3).
- In `prompt`, `opening` makes the action `openingAction` for the turn prompt (`:235`). #472
  scans `''` as the action for the opening prompt.
- Inputs available in `prompt` for a stateless scan: `history` (all readable turns), `cast`
  (`:162`, `CastMember` with `aliases`), `places` (`LocationMap?`, `:163`). Both cast and places
  are the **current** ones. A past window would be scanned against today's cast and places,
  not those that existed at the time.

### A past turn's window, rebuilt

With `h = history` (oldest first, length L) and the prompt for turn L+1:
- Current window (#472): action + `h[L-2]`, `h[L-1]` (input and narration).
- Window of past turn K (its own prompt): `h[K].playerInput` + `h[K-2]`, `h[K-1]` in full.
  For K = L-1, L-2, L-3 (the last 3 turns, 0-based `h[L-1]` being the latest), the union is the
  inputs of the last 3 turns plus turns L-5..L-2 in full. The latest turn's narration
  (`h[L-1].narration`) is only in the current window.
- For the opening turn as K, its action was `''` (#472 decision 6), and `h[0].playerInput` is
  `openingAction`, which names nothing.
- Short histories: windows with K < 0 do not exist; `skip(max(0, …))` style clamping as in
  #472's helper.
- One `NamesInPlay.find(text, candidates)` over the joined windows (`'\n'` keeps word
  boundaries for `namePattern`'s `(?<![\p{L}\p{N}])…(?![\p{L}\p{N}])`) gives the same name set
  as the union of 3 separate finds. #472's `NamesInPlay` has no union or merge method in the
  plan; `find` over joined text avoids one.

### Effect of #472's 2-turn lookback on the count

Name X said only in turn N's input (no narration repeats it), prompts numbered by the turn
they are for:

| Prompt | Current window (#472) | Sticky windows (turns N-1..N-3 of that prompt) | Tier |
|---|---|---|---|
| N | action N has X | – | matched |
| N+1 | turn N input | window N | matched |
| N+2 | turn N input | windows N, N+1 | matched |
| N+3 | no | windows N (action N), N+1, N+2 (contain turn N) | sticky |
| N+4 | no | windows N+1, N+2 (contain turn N) | sticky |
| N+5 | no | windows N+2..N+4: N+2 contains turn N | sticky |
| N+6 | no | none | out |

(The table counts window K as including turns K-2 and K-1; for prompt N+5 the windows are
N+4, N+3, N+2, and window N+2 holds turn N.) So the literal union keeps X through N+5. If
"matched on turn N" in the issue means "last matched by the current window on turn N", then
it is matched on N+2 and sticky through N+5, which fits the issue's wording ("still in on
N+1..N+3 after the last match"). The issue's example ("I ask him about it") is about the turn
after the name. See Open Questions 1.

### `knownFactsText` today and as #472 plans it

- Today (`lib/engine/src/campaign_facts.dart:387-419`): per kind, visible facts
  (`playerVisible` and `_describe` gives a line) sorted by `changedAt` then `id`, keep the last
  `maxFactsInPrompt` (8, `:35-36`), print `- line` oldest first, titled "Known memories:",
  "Known relationships:", "Known world facts:". `lines(kind)` is computed twice per kind (in the
  `if case`).
- #472 plan: `knownFactsText(facts, names, {NamesInPlay inPlay = NamesInPlay.none})`;
  `_inPlay(fact, inPlay)` matches memory `ownerId`, relationship `subjectId`/`objectId` against
  `characterIds`, and full `Memory.content`, `Relationship.label`, `WorldFact.statement`
  against `mentionedIn`. Keep = last 8 matched, then fill from `visible.reversed`, print in
  `visible` order. With nothing matched the text is today's.
- #473 would add a middle tier: the facts that `_inPlay(fact, sticky)` and not
  `_inPlay(fact, inPlay)`, most recent first, then filler. The cap of 8 applies to the total.
  The constant would sit next to `maxFactsInPrompt` (`:35-36`).
- Only caller: `device_turn_engine.dart:213-215`. Tests: `test/engine/campaign_facts_test.dart`
  group `'the prompt'` (`:337+`, e.g. `:364`, `:376-389`, `:402-403`).

### Restart, reload, restore, offline

- No state: `DeviceTurnEngine` is built per turn (`direct_turn_provider.dart:91`); the sticky
  set derived from `existing` is recomputed from the database. A "restart" in tests = a new
  `DirectTurnProvider`/engine over the same `MemoryDatabase` (pattern:
  `test/campaign_facts_turns_test.dart:95-145`; `test/recap_storage_test.dart:106` "recaps
  persist across a restart").
- `ConversationCache` (`lib/services/conversation/conversation_cache.dart:55-120`) keeps the
  displayed history and the pending turn in settings for the play screen. No code under
  `lib/services/turns` or `lib/engine` reads it.
- Restore: `restoreCampaignTo` (`lib/services/local_database_io.dart:464-500`) deletes turns
  and snapshots with a higher `sequence` and resets facts to the snapshot. The sticky set then
  follows the kept turns.
- Retry of a finished turn replays the saved narration without building a prompt
  (`local_turn_store.dart:55-68`, `direct_turn_provider.dart:85-88`).
- Offline: `OfflineTurnProvider` (`lib/services/turns/offline_turn_provider.dart:55-95`) only
  calls `engine.save`. It never calls `prompt` or `knownFactsText`, so sticky facts do not
  apply there.

### Long fixture campaign

- Files: `fixtures/campaigns/long-campaign/{script.json, baseline.json, next-prompt.txt,
  long-campaign.azerpg.json}`; `fixtures/campaigns/README.md` ("every PR in epic #476 rewrites
  the baseline", with the probe table and total tokens in the PR). Test:
  `test/long_campaign_test.dart` (tests at `:85`, `:99`, `:106`, `:123`; rewrite with
  `UPDATE_LONG_CAMPAIGN=1`). Loader: `test/support/long_campaign.dart` (`playInto` `:65`,
  `nextPrompt` `:126`).
- Current baseline: `total_tokens` 5528; scene layer 716; probes in: `edrin-trust` (message 1,
  scene), `drowned-chapel` (message 0, engine).
- Cast: Brann, Cora (no aliases). Visible places (no aliases): Saltmere, The Harbour Office,
  The Silver Gate, Gull Point, Brann's Forge, The Eelback Channel, The Cinder Road,
  Hollowmere, The Tarred Rope Inn, Fenwatch Tower, The Reedmarsh, Kelda's Mill, Thornby,
  The Old Toll Bridge, Greywater Abbey, The Copper Market, The Lantern Steps. Hidden: The
  Drowned Chapel, The Sunken Vault.
- Names per turn (input + narration, simulated with a regex like `namePattern`):
  36 Brann, Cora, Saltmere, Cinder Road; 37 Brann, Saltmere, Harbour Office ("harbour office",
  lowercase); 38 Brann, Cora, Brann's Forge; 39 Brann, Cora, Saltmere, Silver Gate;
  40 Harbour Office, Silver Gate, Gull Point; next action: Silver Gate.
- Next prompt (turn 41), #472 current window (action + 39, 40): Brann, Cora, Saltmere, Silver
  Gate, Harbour Office, Gull Point. Sticky windows (inputs 38-40 + turns 36-39 in full) add
  **The Cinder Road** and **Brann's Forge**.
- Facts the sticky tier adds: world facts turn 11 "The Cinder Road is paved with black ash…"
  and turn 14 "Bandits watch the Cinder Road after dark." No fact text names Brann's Forge;
  Brann/Cora memories are already matched by ID.
- Predicted world facts: #472 → 3, 6, 10, 13 (matched) + 25, 27, 28, 30. #473 → 3, 6, 10, 13
  (matched) + 11, 14 (sticky) + 28, 30. Memories (8, 13, 15, 18, 22, 28 matched + 24, 26) and
  relationships (all 4) unchanged. No probe has its needle in facts 11, 14, 25 or 27, so the
  probe table equals #472's (`gate-password`, `brann-oath`, `lighthouse-fire` in; `maren-debt`
  out). Token totals change by the length difference of the swapped lines only.
- The fixture's next prompt does not show the N+1..N+3 / N+4 timing. The issue's "done when"
  timing needs a unit or integration test.

### Docs that describe fact selection

- `docs/platform-support.md:99-102` ("the latest eight memories, eight relationships and eight
  world facts"); #472 Phase 5 rewrites it.
- `docs/architecture/llm-orchestration.md:28` (campaign facts paragraph); #472 adds a sentence.
- Doc comments: `campaign_facts.dart:1-8` (library), `:385-390` (`knownFactsText`), `:35`
  ("the latest ones"); `lib/engine/src/context.dart:243`.

## Code References

- `lib/services/turns/device_turn_engine.dart:145-256` – `prompt`; `:162-163` cast/places;
  `:213-215` `knownFactsText` call; `:235-238` action and `TurnHistory`; `:1056-1082` `_history`.
- `lib/services/turns/direct_turn_provider.dart:82-91, 205-214` – loads turns, builds engine,
  calls `prompt`.
- `lib/services/turns/offline_turn_provider.dart:55-95` – no prompt offline.
- `lib/services/turns/local_turn_store.dart:35-36, 55-68, 79-104` – list, replay, save with
  `sequence`.
- `lib/services/local_database_io.dart:464-500` – restore deletes later turns.
- `lib/services/conversation/conversation_cache.dart:55-120` – UI cache only.
- `lib/engine/src/campaign_facts.dart:35-36, 385-419` – cap constant and pick.
- `test/engine/campaign_facts_test.dart:337-403`, `test/campaign_facts_turns_test.dart:95-300`,
  `test/long_campaign_test.dart`, `test/support/long_campaign.dart:65-145`.

## Architecture Documentation

Prompt building is pure engine code (`lib/engine/src/…`) fed by the service
(`DeviceTurnEngine`), which reads all stored turns each time. Campaign facts are device-only
(ADR-009, no parity fixtures). Fact order is deterministic (`changedAt`, then `id`). The long
fixture replays through `DeviceTurnEngine.save` with `FixtureEnv` (fixed clock/IDs).

## Historical Context (from thoughts/)

- `thoughts/shared/research/2026-12-11-issue-471-last-prompt-view-research.md` – Last prompt
  view and long fixture background.
- #472 plan and research (in the #472 worktree, not merged):
  `AzeRPG.worktrees/feat-issue-472-keyword-facts/thoughts/shared/plans/2026-12-12-issue-472-keyword-facts-plan.md`
  and `.../research/2026-12-12-issue-472-keyword-facts-research.md`. #472 lists sticky facts
  as #473 under "What We're NOT Doing"; its decisions 1, 5, 6 and 7 (trigger names, hidden
  places, window, matching) carry over.

## Related Research

- `thoughts/shared/research/2026-12-11-issue-471-last-prompt-view-research.md`

## Open Questions

1. Counting: with #472's 2-turn lookback, does "matched on N … gone on N+4" count from the
   last turn the current window matched (literal windows union, a name said once in an action
   stays through N+5), or should the sticky scan be shaped so a once-named fact leaves on N+4
   (e.g. scanning only the inputs or only turns not already in the current window)?
2. "Put in because it matched": must a sticky fact have actually made the cap on that past
   turn, or is "matched a past window" enough (the stateless union cannot see past caps
   without recomputing each past prompt with its facts)?
3. Facts created after the window's turn: should a fact proposed on turn N-1 become sticky
   because a name in turn N-3's window matches it (the stateless scan uses today's facts,
   cast and places)?
4. Within the sticky tier, order by recency (most recent first, like the other tiers)?
   And may sticky facts take all leftover room, or only part of it?
5. API shape: a second `NamesInPlay` parameter (e.g. `sticky:`) on `knownFactsText`, or one
   value holding both tiers; and does #472's `NamesInPlay` need a union method, or is one
   `find` over the joined windows enough?
6. Constant name for the 3 (e.g. `stickyFactTurns`) and whether #472's 2-turn lookback
   should become a named constant at the same time.
7. The long fixture's next prompt cannot show the timing; should the PR add a probe (e.g. the
   Cinder Road fact) or only record the facts-block diff?
