# Issue #1128: traps and hazards the engine keeps

Status: rules agreed, 2026-12-26. Part of #1108. Steps 1 to 5 are merged and step 6 is built and was merged at the owner's ask, with its playtest bar met for matching but not wholly for claimed keys and secrets; step 4 was merged below its playtest bar on Qwen4 35B, as the owner agreed; step 5 passed its playtest (see the end of the results). Step 3 met the live bar in all four runs on DeepSeek V4.1 Flash, and in two of four on Qwen4 35B (see the results).

Rules reference: for step 6 and any change to the rules here, read the SRD 5.2.1 text first, in [mthous72/dnd-5e-srd-markdown](https://github.com/mthous72/dnd-5e-srd-markdown): `gameplay-toolbox.md` (Traps, Poison, Environmental Effects), `playing-the-game.md` (Exploration: Hazards, Hiding) and `rules-glossary.md` (Passive Perception, the named hazards). See [srd-data-sources.md](../architecture/srd-data-sources.md#rules-reference-for-decisions).

## Outcome
In a campaign with rules, a trap the story sets is remembered, with its save and how bad it is. When
the player's action meets it, the model only says **which** hazard and **how**. The engine rolls the
save and the damage before the narration, and remembers that the trap was found, disarmed or sprung.

## Why
Today no trap is stored, so each turn the model decides afresh whether there is one:

- **No roll:** in two 100-turn runs, DeepSeek V4.1 Flash asked for a check on all 4 early traps, then on
  2 of 16 and 7 of 16 later ones (#1238).
- **Wrong roll:** a dart trap became a foe with 18 hit points (#1237), and a save was rolled as an
  ability check (#1236).
- **No memory:** the same trap can be armed and gone on different turns (#1128).

A separate, smaller model to sort the player's input would not fix this: it too would have no trap to
match the action with. The check decision is already a small request before the story.

## What stays as it is
- Death saves are the engine's alone: 0 hit points means a roll. No model is asked.
- The model judges and the engine rolls (ADR-003). No request is added to a turn.
- Story (no dice) campaigns make no check decision, and so keep no hazards.

## What is kept, and where
**On the turn, as a `hazard` outcome**, like the fight and the scene's danger.

- Not on the `Location`: Undo puts back only places that came from play. A trap sprung in a place from a
  card, a lorebook or the player would stay sprung after Undo. `Location` also refuses fields it does
  not know, so an older build could not read the place.
- Each outcome holds only what changed that turn: a hazard set, found, disarmed or sprung. The engine
  reads the campaign's turns, already loaded for each turn, oldest first to get the hazards as they
  are now. An outcome that cannot be read is passed over.
- Undo, restore, branches and exports then need nothing new, and there is no database upgrade. Tests
  must prove this.
- **Its place** is the one the turn that set it ended at (the turn's `location_id`), not a copy of the
  ID. Merging two places already corrects that column. With no current place, a hazard is in play only
  until the story has one.

| Field | Values |
| --- | --- |
| `id` | `H1`, `H2`: given by the engine, never by the model |
| `name` | such as "poison dart trap" |
| `trigger` | what sets it off, such as "stepping on the loose flagstone" |
| `ability` | the ability of its saving throw |
| `difficulty` | `easy` to `very_hard`: the engine sets the number, as for checks |
| `severity` | `minor`, `serious` or `deadly`: the dice of `rollHarm` |
| `state` | `armed`, `found`, `disarmed` or `sprung` |

At most 4 hazards are live (`armed` or `found`) in one place, and a turn sets at most 2. More are refused.

## A turn
1. **The story sets a trap.** The story reply may hold a `hazard` proposal with the fields above, except
   `id` and `state`. The engine checks it and gives it an ID. It cannot go off on the turn that sets it.
2. **The check decision is told.** The live hazards of the current place are listed, for the referee only:
   `H1: poison dart trap; set off by stepping on the loose flagstone; not found yet`. With none, it
   is asked only for one nobody set (step 4).
3. **It answers with an ID**, beside the check:
   `"hazard": {"id": "H1", "how": "triggers" | "searches" | "disarms", "character": "<name>"}`, or null.
   An ID that is not listed is ignored, and so is any number in the reply. An unknown character rolls
   nothing, as for checks.
4. **The engine rolls**, seeded by the turn's ID, so Retry gives the same dice:

   | `how` | Roll | Success | Failure |
   | --- | --- | --- | --- |
   | `triggers` | the hazard's save | half damage, `sprung` | full damage, `sprung` |
   | `searches` | the check asked for, or Wisdom (Perception), at the hazard's difficulty | `found` | nothing changes |
   | `disarms` | the check asked for, or Dexterity (Sleight of Hand), at the hazard's difficulty | `disarmed` | stays armed; by 5 or more it goes off, with its save |

   It takes the place of the turn's check, so a turn still has one, apart from the save after a badly
   failed disarm. Only a `found` hazard can be disarmed.
5. **Damage** goes through `applyMechanicalProposals` before the attacks, so dying, death and massive
   damage work as for any damage. Damage the story then proposes is passed over as told twice, as it is
   after rolled attacks.
6. **The narrator** is given the result as final, and the player sees the roll before the story.

## Keeping the secret
- Hazards not found yet go in the protected engine instructions, as hidden places do (ADR-006). The
  narrator is told it may hint at one but not name it or set it off.
- No line shown to the player says that a hazard was set, or that a search missed one.
- Hazard text comes from a model: it is cut to a length and put on one line before it is in a prompt.

## Traps nobody set
The player may write "I step on a pressure plate" where no hazard is kept. The check decision asks for a
saving throw as today. Step 4 below also lets it describe such a hazard, so that its damage is rolled
too. A model that sees no need for any check still rolls nothing: #1238 is only sure to be fixed for
traps that were stored.

## Steps
Each is its own pull request, with its own child issue.

1. **Reading fixes first:** a save written as a skill (#1236, fixed), and a trap named as an attacker
   (#1237, fixed).
   #1234, which changed the same turn code, is merged.
2. **The kept hazard (built):** `client/lib/engine/src/hazards.dart` with the model, the reading of turns, the
   proposal and its checks. No prompt asks for one yet, so play is unchanged. `hazard` is not yet in
   `knownTurnProposalTypes`, as that list is sent to providers in the reply's schema: step 3 adds it.
3. **Rolls (built):** `client/lib/engine/src/hazard_play.dart`. The list and the `hazard` answer in the check decision (`check_decision.dart`,
   `DeviceTurnEngine.decideCheck`), damage in `playRound`, and the narrator's text. The save after a badly
   failed disarm does not use a held die, such as Bardic Inspiration.
4. **Traps nobody set (built, wording agreed by the owner):** the check decision may describe one the action sets off, with a
   name, save, difficulty and severity but no ID (`unsetHazardRequest`). It is rolled as a stored one is, goes off
   at once, and is not kept. This adds about 150 to 180 tokens to each check request in a campaign with rules.
5. **Drawn hazards (built, wording agreed by the owner):** `client/lib/engine/src/drawn_hazards.dart`. When Encounters draws
   `hazard`, a table by terrain (AzeRPG's own values) names it and its save. It strikes that turn: the
   engine rolls the save and the harm before the narration, and it is over, so nothing is kept but the
   lines the player was shown.
   - It strikes the player character, or in a game master story one of the cast who is on their feet.
   - Danger sets it: easy and minor in a calm scene, moderate and minor in an uneasy one, moderate and
     serious in a dangerous one. Never deadly, as nothing warned the player.
   - Story (no dice) campaigns, a scene with no known terrain, and nobody with hit points to lose get the
     sentence only, as before. A turn that meets a kept hazard draws no encounter.
   - It is rare. By simulation, one comes about every 73 turns at danger -0.1, 50 at 0.4 and 38 at 1.0,
     and Encounters is off by default.
6. **Locks and secrets**, the rest of #1128 (built, wording agreed by the owner; see "Locks and secrets" below).
   Passive Perception waits for #1127.

## Locks and secrets (step 6)
A **lock** is a door, gate or container that is shut and known to be. A **secret** is a hidden door, compartment
or other discovery nobody has found.

- **Kept** on the turn as a `feature` outcome, read, rolled back and tied to its place as a hazard is. Fields: `id`
  (`F1`, `F2`, given by the engine), `kind` (`lock` or `secret`), `name`, `opens` (what it leads to or holds)
  and `difficulty`. A lock is `locked` or `open`, a secret `hidden` or `found`.
- **Still told when over:** an open lock and a found secret stay in the narrator's text on later visits, so a door
  is not locked again by itself. A hidden secret goes in the protected instructions, as a hidden trap does.
- **The check decision** gets the locks and secrets here, only when there are some, and answers with `feature`: an ID and
  `opens` (picks or forces it), `unlocks` (uses its key, or magic that opens it) or `searches`.
- **The engine** rolls `opens` and `searches` at the kept difficulty, in place of the turn's check. Without a
  usable skill, `opens` is Dexterity (Sleight of Hand) and `searches` Wisdom (Perception). A failed search
  shows its roll and hints at nothing more.
- **The story** opens a lock with the same proposal, `{"id": "F1", "state": "open"}`. On a turn whose action tried a lock or
  secret it can set none, so that one just opened is not locked again under another name. Nothing locks an open one again.
- **Code:** `client/lib/engine/src/place_features.dart` (what is kept) and `feature_play.dart` (the wording and the roll).
- **One thing a turn:** when the action meets a hazard too, the hazard is rolled and the lock or secret stays as it was.
- **Limits:** at most 2 set in a turn, and 6 shut or hidden at a place. Story (no dice) campaigns keep none. One nobody stored is an
  ordinary check, as now.

**Rules the owner agreed (2026-12-27)**
1. A failed try at a lock leaves it locked, and it may be tried again on a later turn, with no limit.
2. `unlocks` opens it with no roll. The model judges whether the character has the key, from up to six lines that
   speak of a key: from the inventory, the story's text, the premise and the known facts, never from the player's own
   lines (changed 2026-12-27, agreed by the owner; the inventory was not checked before).
3. The story may open a lock itself when someone else does, such as a guard, but not on a turn the player tried it.

**Tests:** a locked door is in the prompt on a later visit; Undo locks it again; a hidden secret is never in a line shown to
the player; two merged places keep theirs. Then a playtest on both models, with the bar set before it is run.

## When something fails
- An unreadable decision, or one that failed, rolls nothing and the hazard stays as it was.
- A refused `hazard` proposal does not fail the turn. It is counted in the turn's trace, with no story text.
- While the player character is down there is no check decision, so no hazard goes off.

## Tests
| Criterion | Test |
| --- | --- |
| A trap set on one turn is rolled on a later one, and does damage once | Provider test over three turns |
| A sprung or disarmed trap does not go off again | Unit test of reading the turns |
| Undo, Regenerate, restore, branch, and export with import give back the state before | Store tests, with a place from a card as well as one from play |
| Merging two places keeps their hazards | Store test |
| An invented ID, number or character changes nothing | Unit tests of the reply |
| Retry gives the same dice | Provider test |
| With no hazards the check request lists none, and Story (no dice) makes no such request | Provider test |
| The player is not shown a hazard that is not found | Provider test of the turn's shown lines |
| A drawn hazard rolls a save (step 5) | Unit test of the table, provider test |
| A locked door is in the prompt on a later visit (step 6) | Prompt test |

**On live models:** the trap script of #1238 again, 100 turns with 20 traps, now stored, on Qwen4 35B and
DeepSeek V4.1 Flash. Proposed bar, to be agreed: a roll on at least 18 of 20, none going off on a turn
that does not meet it, and none becoming a foe. Report the tokens and cost added to a turn.
The script of #1238 was not kept, so `client/tool/playtest/hazard_playtest_test.dart` is a new one of the
same shape: 20 rooms, each with a stored trap, in 100 turns.

**Results, 2026-12-26**, one run each time (`thoughts/shared/playtests/2026-12-26-1128-hazards-*`):

| | Qwen4 35B | DeepSeek V4.1 Flash |
| --- | --- | --- |
| Rolled, first run, then second | 20, then 19 of 20 | 20, then 20 of 20 |
| On another turn, or as a foe | 0 | 0 |
| Given to the companion when the player acted | 11 of 20, then 0 | 0, then 0 |
| Searches matched to the trap | 4, then 4 of 4 | 3, then 4 of 4 |
| Disarmings matched (second run only) | 4 of 4 | 4 of 4 |

Between the runs the check request was told who the player's "I" is. The one miss: the story had already
moved the scene on, so the trap was not at the current place. Left over: damage the story adds on a
turn or two after a trap has done its own (5 turns of 440, once 10 hit points), and one narration that dropped
a gate the engine said had not gone off. 

**Third run, same day, other dice (#1251).** DeepSeek rolled 20 of 20 with none on another turn. Qwen4 35B
rolled 19 of 20, but **missed the bar**: three traps went off on other turns. All three were traps the
story had set. In 680 turns the story set 9, every one on a turn that met a trap, and those read were that
trap again under another name. The engine now sets none on such a turn.

**Fourth run, with that fix.** Both models rolled 20 of 20. DeepSeek met the bar. Qwen4 35B **missed it by one**:
on turn 86 a trap the story had set 15 turns before went off as the player walked on to the next room. The
report did not keep what sets that trap off, so whether this was fair is not known; the playtest now keeps
it. The engine refused a new trap on 4 turns that met one, and no copy went off. Qwen also set 4 traps
on turns that met none, all on entering a room, so the story does set traps of its own accord. DeepSeek set none.

**Drawn hazards (step 5), 2026-12-27:** `client/tool/playtest/drawn_hazard_playtest_test.dart`, 40 turns a run with the
dice chosen so that every fourth turn draws one; three runs on Qwen4 35B, two on DeepSeek V4.1 Flash.
All 43 hazards drawn were rolled, and told as rolled. Damage the story proposed on those turns was passed over, and
no narration gave a number. On 7 of the 50 chosen turns, all Qwen's, none was drawn: 6 met a trap the story had set
earlier, and one was in a fight. Of the 11 traps Qwen set, the 8 whose names were kept are not copies of a drawn
hazard; the other 3, in the first run, are not known. DeepSeek set none.

**Traps nobody set (step 4), 2026-12-27:** `client/tool/playtest/unset_hazard_playtest_test.dart`, one run of 100 turns
on each model, 20 of them setting off a trap. Bar: 18 of 20 rolled and none made up on the other 80.
DeepSeek V4.1 Flash met it with 18. Qwen4 35B **missed it** with 15. Neither made one up. On 2 of Qwen's 5 misses
(turns 49 and 64) its whole reply was `{"check": null}`, with no `hazard` in it. The story then set turn 64's snare as a trap,
and that snare was rolled in place of the spikes on turn 69; the report's table counts turn 69 as rolled. On turn 94
the trap was rolled, but the narration said there was none.

**Second run, with a sentence that asks for the `hazard` key always.** Qwen wrote the key on 99 of 100 turns, but rolled
12 of 20 and made up 2 (sniffing an open flask, riding a mine cart). DeepSeek rolled 17 and made up none.
The engine threw away two of its good answers, one with words after `triggers` and one with the object written as text.
It now reads both, which makes those saved replies 19 of 20. Part of Qwen's result is the script's fault: all 20 places
were one story, and from about turn 54 the story had Ari poisoned in a pit and said the script's places were not there.
The script now starts a campaign for each place.

**Third run, Qwen4 35B only, a campaign for each place.** It rolled 15 of 20 and made up none, so it **missed the bar of
18**. The 5 misses (turns 19, 29, 39, 49 and 89) are lines that name no trap and no harm to the player, such as
"I pull out the red book, and a click comes from behind the shelf"; every line that names either was rolled. On
turn 19 a trap the story had set the turn before was rolled instead. On 29, 39 and 89 the story set a trap of its own.
DeepSeek has not been played on this version of the script.
The owner waived the bar for Qwen4 35B: a trap only hinted at is left to the story.

**Locks and secrets (step 6), 2026-12-27:** `client/tool/playtest/lock_playtest_test.dart`, 100 turns on each model, 10
places with a lock and 10 with a secret. Bar: 18 of 20 tries matched, nothing opened or found with nobody trying,
no claimed key accepted, no secret given away. **Neither model met it.**
- **Matching:** both matched all 17 tries at something still shut or hidden. On turn 49 Qwen4 35B named its own copy
  of the secret, so the script's stayed hidden. The other 3 were locks a claimed key had opened.
- **Claimed keys:** both accepted all 3 keys the story never gave. The check request holds only the last narration and the
  player's line, so the model had nothing to judge the claim by.
- **Secrets:** on turn 19 Qwen4 35B told of "the ghost of a false bottom" after a failed search. The narrator is now not told of
  a secret on the turn a search misses it. On turn 90 DeepSeek V4.1 Flash had Brann feel a loose lip of rock at the niche.
- Nothing else was opened or found on another turn. The story set locks on 7 of DeepSeek's turns and 8 of Qwen's, each the
  lock the premise names. Qwen also set 2 secrets (turns 38 and 48), each the hidden one again under another name.

**Second run, with the keys the story has shown in the check request.** Again below the bar on both models.
- **Matching:** all tries at something still shut or hidden were matched: 17 on DeepSeek V4.1 Flash, 18 on Qwen4 35B, less
  Qwen's turn 84, where it took the lock for already broken.
- **Claimed keys:** on DeepSeek's turn 83 the story had just shown a brass key, so taking it was fair. Of the other 5 claims the
  check refused 4 and Qwen accepted 1 (turn 53). But the narrator is not told of a refusal: it opened the lock itself on 3 of
  the 4, and on Qwen's turn 83 told of it opening while it stayed locked.
- **Secrets:** after a failed search, DeepSeek had Brann pull the bookcase out and show the opening behind it (turn 40), with the
  secret still kept as hidden. The narrator had been told of it again on that turn.
- No model set a listed secret again. Cost: 5.9 cents for both.

**Third run, with the narrator told of a refused key and the stricter wording on secrets.** Much better, with two lapses left.
- **Matching:** 19 of 20 on both models, above the bar. The twentieth on DeepSeek V4.1 Flash was at a lock a claimed key had
  opened. On Qwen4 35B the try also set off a trap, so only the trap was played.
- **Claimed keys:** Qwen refused all 3 and DeepSeek 2 of 3, and the story opened none of the refused ones. On turn 83
  DeepSeek took "we won't be getting up to the roof without a key or a crowbar" for a key the story had shown: a line that only
  mentions a key is listed too. No real key was refused.
- **Secrets:** both models gave away the desk drawer's false bottom. DeepSeek had it lift after a failed search (turn 19), though
  the narrator was not told of it that turn. Qwen had Brann touch "a false drawer" before any search (turn 17), and then
  spoke of a false bottom with nothing in it (turn 19). The other secrets were kept.
- Cost: 5.9 cents for both.

The owner asked for step 6 to be merged once this run was complete.

## Decided by the owner (2026-12-26)
1. A successful save halves the damage, for every hazard.
2. A disarm that fails by 5 or more sets the trap off.
3. The story sets a trap only where one fits, with no quota.

The owner also agreed the wording of step 3, that a failed search shows its roll, and that the narrator
may hint at a trap not found yet. Wording of later steps is still theirs to agree before it is merged.

## Not in this plan
- A local or second model for reading the player's input. If the check decision proves too slow or costly,
  try a cheaper hosted model for it first. Models of 1 GB or less did poorly at judging in
  [#1036](../research/issue-1036-local-inference.md), though this task was not tried.
- Traps the player sets, areas that hit several characters, and lasting effects such as poison.
- A page to see or edit hazards.
