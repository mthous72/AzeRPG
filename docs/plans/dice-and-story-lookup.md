# One lookup for the dice and the story

Status: agreed by the owner on 2026-12-28, with the recommendations below. Steps 1 to 5 are built. Step 6 has begun: the plan is
compared on all three models, the story is not. Step 7 is built: its last roll was concentration.

## Outcome
Before the story is written, the app looks up what the turn needs: who and what is involved, where they are, what they
wear and what state they are in. **Every D&D roll and the story prompt read the same records.** What a roll or the story
changes is written back to them, so the next turn starts from the truth.

## Why
Evidence from the 30-turn Opus 5.6 playtest on pull request #1307 (2026-12-27; 21 checks, no fights). It is one run.

| What went wrong | Turns | Why |
| --- | --- | --- |
| A Stealth roll took disadvantage for chain mail Ari had taken off | 11, 14 | The roll reads `equipped` on the character sheet. No turn can change it |
| The strongbox moved from the barracks to behind the talking door | 4, 19 | Its place was a fact among 41. The summary had dropped it by turn 14 |
| "The woman upstairs" (Hedda) became "Aldous's wife" in the summary | 23 | Hedda has no character card, so no record. Neither did 11 others |
| The strongbox was opened, and the engine still had it locked at turn 30 | 25 | The lock was tied to the barracks. The story had moved the box |
| Water ran off the mail Ari was not wearing | 18 | The summary had it right. The sheet still said it was worn |

### Causes considered
1. Turns left out of the prompt. Real, and fixed by #1307.
2. Summaries lose detail. Why: each one rewrites everything in about 600 tokens.
3. **Nothing records how things stand now.** Why: state belongs to character cards, and most people and things have none.
4. **The dice and the story read different sources.** Why: rolls read the sheet, and the story changes only the text.
5. The memory search uses only the player's words. Why: nobody says what the turn is about.
6. The story model ignores what it is told. Possible in turn 18, but the prompt also gave it a sheet that disagreed.

**Chosen: 3 and 4 together.** They explain all five rows, and they are why 2 and 5 do harm: with no record, a detail lives
only in prose.

### Would a lookup alone be enough? No
The app's own search was run over this story (its facts as shown to the player, and older turns), at no cost:

| Asked at turn 19 | Found |
| --- | --- |
| The player's action, as today | nothing |
| "strongbox" | nothing: one word that more than three entries hold is treated as noise |
| "Aldous strongbox place" | what is in the box, not where it is |

So a better question is not enough. The answer has to be kept under a name.

### Solutions considered
- **A. More text:** a longer summary, or more history. Simple, but it costs tokens every turn and does not reach the dice.
- **B. A model chooses searches over today's facts.** The table above shows why it falls short.
- **C. Records kept by name, one lookup that rolls and story share, and a planning request that names what to fetch.
  Recommended.** Most of the work, and the only one that corrects a roll.

## How a turn works
1. **Due rolls.** The app starts those no model is asked about, such as a death save.
2. **The plan.** Today's check request (one short request before the story) also names up to 4 people or things the turn is
   about: `"about": ["strongbox", "Hedda"]`. It still never states a number.
3. **Lookup.** The app fetches the records for every roll and every name. A name with no record falls back to the memory search.
4. **Rolls.** The engine rolls from those records and writes the results back.
5. **The story** gets the results, how things stand here, and the records looked up.
6. **The next turn's rules check** reads that story and says what moved or changed. The app checks that and saves it. With no
   check (a no-dice campaign, or checks off), the story's own reply says it.

No request is added in a D&D campaign. ADR-003 stands: the model judges and the engine rolls.

## What is recorded
**Standing**, one record for each person or thing that matters, with or without a card:

| Field | Example |
| --- | --- |
| `name` | Hedda; the strongbox |
| `kind` | `person` or `thing` |
| `where` | a known place, or who has it |
| `state` | "left leg splinted, bad cough", at most 120 characters |

- Kept on the turn as an outcome, as traps and locks are (#1128). Undo, restore and export then need nothing new, and there is
  no database upgrade.
- Only what the player has been told goes in. Hidden traps and secrets stay where they are (ADR-006).
- **Sent every turn:** up to about 250 tokens, those the turn is about first, then those here or with the player character, then
  the latest. The plan was to send those elsewhere only when looked up; step 4 kept sending what fits, as `where` is free text
  and often cannot be matched to the current place. On Opus 5.6 that is about $0.03 in 30 turns, by estimate.
- NPCs with a card keep their `current_activity` and `pursuit` lines. Standing adds where they are.

**Worn and held gear:** the rules check before the story reads what the player's action puts on or takes off. The story's
reply may report other changes. It is kept with the character's state in play, so the sheet is not edited and Undo works.
Armor class, Stealth, shield and weapon all read it. Asking the story alone was tried first and is not enough: Qwen4 35B and
DeepSeek V4.1 Flash reported 16 of 64 changes, and never one that did not happen. Asked in the rules check, which adds no
request, they reported 32 of 32, with none wrong in 32 other turns. Step 2 should ask in the same place.

**Kept difficulty:** an obstacle keeps the difficulty of its first roll until something about it changes. In the run, passing
the stone man went from 15 to 20 between turns 14 and 15 with no reason given. This is AzeRPG's own rule: in the SRD the
GM sets the number (`playing-the-game.md`, Difficulty Class).

## Every roll as a lookup
Each kind of roll says who starts it, what it looks up and what it writes back. A new kind is a new row, not a new path.

**Rolled today**

| Roll | Started by | Looks up | Writes back |
| --- | --- | --- | --- |
| Ability or skill check, saving throw | plan | ability, proficiency, **gear worn**, conditions, held dice, **kept difficulty** | the attempt |
| Search for, disarm or set off a trap | plan | the trap here, its save and state | trap state, hit points |
| Open a lock, find a secret | plan | the lock or secret here, and its key | its state |
| Attack, damage, spell damage | plan | **weapon held**, spell slots, target's armor class and conditions | hit points, slots |
| Healing | plan | spell, slot, use or potion | hit points, what was spent |
| Bardic Inspiration | plan | who holds a die | the die |
| Death save | app | hit points, saves so far | saves, state |
| Initiative | app | Dexterity, who is present | the order |
| Monster morale, and powers that recharge | app | the foe's state | fled, surrendered, ready |
| Random encounter, drawn hazard | app | danger, terrain, party | the encounter |
| Hit dice on a rest | app | hit dice left, Constitution | hit points, dice |

**Added since:** none of these was rolled when the plan was written. Each was built under its own issue, and the last,
concentration, in [step 7](#what-step-7-found).

| Roll | Started by | Looks up | Issue |
| --- | --- | --- | --- |
| Hide, against who might notice | plan | who is present, passive Perception | #1127 |
| Passive Perception on arrival (a score, no die) | app | what is hidden here | #1127 |
| Contested, group and tool checks | plan | the opponent, the party, tools | #1127 |
| Save against a condition, and its repeat save | plan, then app | source, duration, clock | #1123 |
| Concentration, when damaged | app | the spell being held, damage taken | #1134 |
| Stabilise the dying (Medicine, DC 10) | plan | who is down, healer's kit | #1126 |
| Influence an NPC | plan | the NPC's attitude | #1131 |
| Opportunity attacks | app | who leaves whom | #1121 |

Not covered: dice that are not play, such as rolling ability scores or choosing starting prompts.

Rules read for this plan, in the owner's SRD 5.2.1 text: `playing-the-game.md` (D20 Tests, Exploration, Dropping to 0 Hit
Points) and `rules-glossary.md` (Hide, Influence, Passive Perception, Concentration). Armor takes 1 to 10 minutes to put on or
take off (`equipment.md`, Armor). The story decides whether there was time; the app only records it.

## Which model does what
The owner asked whether a high-end model at low reasoning should plan, with a cheaper one writing. The app sends every request
of a turn to one model today, so either order needs a new setting.

- **Start with one model for both**, so that this work is measured by itself.
- **Then compare** the plan on Opus 5.6, Qwen4 35B and DeepSeek V4.1 Flash, on turns saved from this run: did it name the right
  things and ask for the right roll? The plan averaged 273 output tokens a turn, against 1,839 for the story. So most of the
  output cost is in the story, and a cheaper story model saves more money, but the story is also what the player reads.
- Test both orders. Choose on contradictions and wrong rolls for each dollar.

## Steps
Each is its own pull request and leaves the app working.

1. **Gear the dice can trust.** Worn and held gear changes in play, and rolls and the prompt read it. The smallest step, and it
   fixes a wrong roll.
2. **Standing.** The record, its update, and "how things stand" in the prompt. Built: see [What step 2 found](#what-step-2-found).
3. **One lookup for every roll in the first table.** No change in play: the same turn gives the same dice before and after.
   Built: see [What step 3 found](#what-step-3-found).
4. **The plan names what to look up**, and those records are sent. Built: see [What step 4 found](#what-step-4-found).
5. **Kept difficulty.** A lock also follows its box when Standing says the box moved. Built: see
   [What step 5 found](#what-step-5-found).
6. **Compare models** for the plan and for the story. Begun: see [What step 6 found so far](#what-step-6-found-so-far).
7. **New rolls**, one issue at a time, in the order the owner sets. Built: see [What step 7 found](#what-step-7-found).

## What step 2 found
- **Asked in the rules check, not the story reply.** The check already reads the last narration, so it sees exactly what the
  player was told. Its request grows by the question and the records so far. No request is added.
- **Everyone whose place it shows is asked for**, not only changes. Asked for changes alone, both cheap models returned nothing on
  most turns of the saved run and missed the strongbox, Hedda and Corin in turn 4.
- **DeepSeek V4.1 Flash** kept nearly every move and change of a 30-turn game, and none was found that did not happen.
  **Qwen4 35B did not reach the bar below:** it missed several, and a few were wrong, such as an injury given to the wrong person.
- **The question goes first in the request.** Asked last, it made DeepSeek misread worn gear in 3 of 120 requests, against none
  without it; asked first, none. Qwen4 35B misread 4 without it and 5 with it first. DeepSeek kept "failing stops the attack"
  right in 31 of 36 with it first, and 58 of 72 without it.
- **The player's line before is quoted for "he" and "she"**, but not where there is a lock: a key a player only claims is
  believed wherever it is read.
- **Not done:** taking repeated facts out of the known-facts list. Matching a fact to a record needs more than shared words.

## What step 3 found
- **One place reads them.** `client/lib/services/turns/turn_lookup.dart` gives every roll and the story prompt a character's
  numbers (`CharacterLookup`), and the fight, traps, locks, secrets and Standing (`StoryLookup`). The reading code was moved, not
  rewritten.
- **The dice are recorded.** `client/test/same_dice_test.dart` plays 47 turns in a player's story and in a game master story,
  covering every row of the first table, and compares each result with what was recorded before the move. The prompts of those
  turns were compared once, and were the same too.
- **Found, and put right on its own after it:** a character who woke on a natural 20 death save made that turn's check as if still
  unconscious, so a Dexterity save failed with no roll. In a game master story they got no check at all. The check now reads them
  as the death save left them, as attacks already did.

## What step 4 found
- **What is asked.** The rules check also names up to 4 people or things the action is about (`aboutRequest` in
  `client/lib/engine/src/standing.dart`), right after the Standing question. No request is added.
- **What it does.** Records of those names come first in "How things stand". For up to 2 names with no record that the quoted
  story does not say, the memory search finds one line each, however common the word is. Facts and places that name them
  count as in play. A reply without `about` works as before.
- **It helps once the records no longer fit, not before.** Six replays of the saved 30-turn story (three on Qwen4 35B, three on
  DeepSeek V4.1 Flash) kept 18 to 33 records. Those the check named were sent on every turn with or without this step. With 20
  made-up records added after them, 370 of 614 were sent without it and 614 of 614 with it.
- **The search fallback found nothing in those replays.** The few names it was asked for were new to the story. Only tests with
  simulated replies show it working.
- **Side effects on the check.** Gear: 70 of 70 real changes recorded on each model with and without it; wrong changes 8 and 8
  on DeepSeek, 10 and 13 on Qwen, out of 120 requests. Check-then-attack stayed within the spread of earlier runs.
- **30 turns played on each model, read by hand.** DeepSeek had two wrong records: a prisoner "freed" who was only out of his
  collar, and one iron ring taken for another. It also never recorded the chest. Qwen recorded no wrong place but skipped
  several, and its check took the mace from Ari's hand in turns 12 and 24 when the story had not. Its games before this step
  have false gear changes too. There was no paired game without the step, so "fewer contradictions" is not shown.

## What step 5 found
- **What is asked.** A check also says what it is `against`, by the ID of an obstacle rolled against before or by a short name.
  For one listed it also says what has `changed` about it. With no change, the engine rolls at the kept difficulty, whatever the
  reply asks (`client/lib/engine/src/kept_difficulty.dart`). No request is added.
- **Without it the number drifts.** Asked again about an unchanged obstacle, Qwen4 35B and DeepSeek V4.1 Flash gave another
  difficulty in 17 of 58 checks. With the question it was 2 of 70, and the engine put both back.
- **Same, changed or new**, on 25 written cases, 5 times each. DeepSeek: 35 of 35, 27 of 35 and 47 of 47 right. Qwen: 35 of 35,
  35 of 35 and 51 of 54. DeepSeek misses some changes, and the old difficulty then stays. Qwen twice took a palisade for the
  cliff below it. The wording was tuned on these cases, so play may be worse.
- **It must be told never to leave the name out.** With softer wording DeepSeek named 1 of 7 obstacles over the saved story.
  Now both models name all.
- **Not asked in a fight.** There it cost a little of the check before an attack: "failing stops the attack" was right in 128 of
  180 with it and 143 of 180 without on DeepSeek, and 53 and 71 of 180 on Qwen, wherever in the request it was asked.
- **Worn gear:** Qwen recorded 44 of 48 changes with it and 31 of 32 without, one false change each: too few to tell apart.
  DeepSeek recorded 16 of 16 with it.
- **Locks.** A lock keeps its own place, and is also offered wherever its box is: by the record's place, with the player, or named
  by the last narration (`client/lib/engine/src/moved_locks.dart`). This is shown by tests with simulated replies only.
- **30 turns played on each model:** no obstacle was tried twice in those games, so they show no harm but not the gain.

## What step 6 found so far
Two things changed in the app: the wording of when a check is needed, and a setting for a separate model for
it, **Rules and dice** ([providers](../features/providers.md#a-model-for-rules-and-dice)), off by default. Each run on Opus 5.6 needs the owner's go-ahead.

- **The plan**, over the saved 30-turn story, 4 runs on each cheap model and one on Opus 5.6, against a key written from the story
  (`client/tool/playtest/plan_compare_playtest_test.dart`). The key was corrected once, after a first set of runs showed names
  and gear it had wrong; these are from fresh runs. All were held to the same key. A Claude model wrote the story and the key,
  which may favor Opus.

| | DeepSeek | Qwen | Opus 5.6 |
| --- | --- | --- | --- |
| Check asked where one is plainly needed | 11 of 32 | 17 of 32 | 8 of 8 |
| Check asked where none is | 0 of 28 | 0 of 28 | 4 of 7 |
| People and things named | 182 of 232 | 152 of 232 | 56 of 58 |
| Things on record | 58 of 68 | 42 of 68 | 16 of 17 |
| Real gear changes said, and wrong ones | 9 of 12, 0 wrong | 11 of 12, 8 wrong | 3 of 3, 0 wrong |
| Cost of the plan for 30 turns | under $0.01 | under $0.01 | $0.99 |
| Wait before the story, in the middle | 1.1 to 1.3 s | 1.1 to 1.6 s | 9.9 s |

- **Opus plans far better, and asks for a roll too readily.** It asked in 22 of 29 turns, among them four that only talk. A second
  run, stopped by its budget at turn 20, agreed: 8 of 8 needed, 2 of 3 not needed. It cannot turn thinking off, and about two
  thirds of what it writes is thinking, by estimate. That is the cost and the wait.
- **The cheap models ask for too few rolls.** Neither ever asked for one where it was plainly not needed. DeepSeek is better at remembering,
  Qwen at asking for a roll.
- **One model can plan and another write**, tried only in the playtest (`AZERPG_PLAYTEST_CHECK_MODEL`): 8 games of 30 turns, two
  of each pairing, no failed turn. The planner sets how much is rolled: 33 rolls in 120 turns with Qwen planning, 8 with DeepSeek,
  whoever wrote. Which writes better is not settled: two games of each are too few.

## What step 7 found
All the issues in the second table but #1134 were already built and closed. This step is the concentration part of #1134, by the SRD 5.2.1
(`rules-glossary.md`, Concentration; durations as in `spells.md`). Nothing from that text is bundled.

- **What is asked.** The rules check also says which concentration spell the action casts or lets go of (`castRequest` in
  `client/lib/engine/src/concentration.dart`). Only when someone able to act knows such a spell or holds one. No request is added.
- **What the engine does.** It spends the slot before anything else that turn, ends the spell held before, and refuses a cast with
  no slot left. Each time the caster is hurt it rolls a Constitution save against 10 or half the damage, at most 30. Falling,
  dying or being incapacitated ends the spell with no roll. The conditions that came with a spell end with it.
- **AzeRPG's own:** a spell of a minute lasts ten turns, until the clock moves, or until the fight ends, as a condition does.
- **In a fight it is asked only of an action that speaks of magic** or names a spell the caster has. Asked of every action,
  "failing stops the attack" fell from 68 to 57 of 96 on DeepSeek, 78 to 66 on Haiku 5.5 and 35 to 29 on Qwen. Moving or
  shortening the question did not settle it. Now those requests are what they were.
- **It must say that a spell that hurts is an attack too.** Without that sentence DeepSeek and Qwen left out the attack in 11 of
  16 casts of Moonbeam.
- **With the final wording**, 16 written actions, 8 runs on each model: 143 of 143 casts, 24 of 24 let go, and none reported in 216 where there was
  none. The other answers were as without the question (`client/tool/playtest/cast_playtest_test.dart`). The wording was tuned
  on these actions, so play may be worse.
- **The target's save still came from the story**, until [the next part](#the-targets-saving-throw). Both cheap models told of a bandit held fast and recorded nothing. One line,
  sent when a spell takes hold, got 5 of 8 on DeepSeek, 4 of 9 on Qwen and 1 of 8 on Haiku; some of those casts had nobody to hit.
- **Models at times paralyze the companion**, or the caster, instead of the foe. While foes stand the engine now refuses what a
  character's own held spell does to hinder their side. With no fight on record it does not: Haiku once paralyzed the
  companion that way in the last six short games.
- **Not done, and left in #1134:** what a spell does (Bless's die, an armor class), higher slots, only prepared spells, rituals,
  and foes who concentrate. Holding a beam on a foe for another turn is mostly not
  read as an attack, with or without this step.

## The target's saving throw
The next part of #1134, after step 7. The story recorded the condition of a spell like Hold Person in 10 of 25 casts, and at times put
it on the companion. Now the engine rolls the save before the story, by the SRD 5.2.1 (`spells.md`, each spell's own entry).

- **What is asked.** Each entry of `casts` also says whom the spell is on. No request is added.
- **Twelve spells** (`holdingSpells` in `client/lib/engine/src/concentration.dart`): Compulsion, Dominate Beast, Dominate Monster,
  Dominate Person, Entangle, Fear, Hideous Laughter, Hold Monster, Hold Person, Hypnotic Pattern, Suggestion and Web. The condition
  is on, or not, before anyone attacks that turn. The story is told the roll, and what it says of that condition is passed over.
- **Who.** One target, and one more for each higher slot level where the spell says so; an area catches everyone named. Hold Person
  does nothing to a foe the rules list as no humanoid. While foes stand it is never the caster's own side.
- **When it ends.** On a repeated save, on damage where the spell says so, and when it holds nobody any more. Casting it again on
  someone else frees the first.
- **AzeRPG's own:** Fear has no new save when out of sight, Web is saved against once, when cast, any damage ends Suggestion, and
  breaking out of Entangle or Web with an action is left to the story.
- **Measured** with 23 written actions, 8 runs on each model: the right target in 168 of 168 casts, 288 of 288 casts read, 47 of 48 let
  go, and a spell wrongly let go in 2 of 216. The other answers were as without the question. Qwen names the spell instead of
  giving null when it is let go, so the engine also reads the player's words then (`lettingGo`).
- **In the last short game on each model** the save was rolled in 5 of the 6 casts made with a foe on record. In the sixth, on Haiku,
  the story went on about a foe the engine had killed while another stood; whom the check named was not kept. When nobody it names
  stands on record nothing is rolled, the slot is spent, and the story decides as before.
- **Beside the class-power question (#1132)**, 26 actions, 4 runs on each model: casts, targets, letting go and Divine Smite were all
  right. Haiku then left out the attack of one Moonbeam cast, in 4 of 4 runs. The class-power question alone went with 81 of 144
  "failing stops the attack" against 89 without it, lower on each model, which may be chance.
- **Still in #1134:** Sleep, Flesh to Stone, Banishment, Eyebite and others that need more than one save or condition; spells without concentration
  such as Blindness/Deafness and Charm Person; Bless's die and armor class spells; higher slots for longer spells; prepared
  spells, rituals, and foes who concentrate.

## How it is checked
Tests written from this run:
- [x] Mail off in turn 11: the turn 14 Stealth roll has no disadvantage from it, and Undo puts the mail back on.
- [x] Strongbox in the barracks in turn 4: a plan that names it in turn 19 sends that place to the story.
- [x] Hedda, with no card, is still upstairs with a splinted leg at turn 30.
- [x] The box is moved, then opened: the engine's lock is open.
- [x] The stone man stays at 15 until something about it changes, and Undo forgets the change.
- [x] The same turn gives the same dice in step 3 as before it.
- [x] And in step 4.
- [x] A plan reply in today's format still works.
- [x] A spell is cast, the caster is hurt until the save fails, and Undo brings the spell and what it did back.

Playtests of 30 turns on Qwen4 35B and DeepSeek V4.1 Flash after steps 2 and 4. Read by hand against the transcript:
- No roll uses gear or a condition the story had removed.
- At least 9 in 10 changes of place or state are recorded, and none is recorded that did not happen.
- Fewer contradictions than the same number of turns without the step.

An Opus 5.6 run is about $3.50 and needs the owner's go-ahead each time.

## Risks
- **The story model may not report every change.** A stale record is worse than none, as the dice believe it. So the prompt
  gives how many turns old a record is, and the newer story text wins for the story.
- **The prompt grows** for small models. The 250 tokens are a limit, and the facts it repeats should leave the known-facts list.
- **The story may record its own mistake.** The app can refuse a move that no narration supports, but not a wrong one told well.
- **Summaries still lose detail.** This makes that matter less. It does not stop it.

## Decisions for the owner
Agreed on 2026-12-28: the recommendation in 1 and 2, and the order in 4.

1. **Story (no dice) campaigns** make no plan request. Recommended: they get Standing, and the app looks up names found in the
   player's action. The alternative adds a request to every turn.
2. **Kept difficulty:** the first roll's number stays until the obstacle changes. Recommended: yes.
3. **Prompt wording** for steps 1, 2 and 4 is to be shown to the owner before merging, as for #1128.
4. **Place in the roadmap:** steps 1 to 4 before the open D&D issues in the second table, so those are built once.

### Haiku 5.5, and another wording
The owner approved the new wording, and the rules check now uses it, but not in a fight (see below). The wordings are in `client/tool/playtest/rules_wording.dart`. Two more saved 30-turn stories were added,
scored on checks only: turns that plainly need one and turns that plainly do not, labelled from the story. The wording was
settled on stories 1 and 2. Story 3 was labelled before any run on it, but has only 3 turns that need a check. Four runs each.

The new wording lists the risks that call for a check, and says to look at each part of an action:

| Asked where needed / where not needed | Story 1 | Story 2 | Story 3 |
| --- | --- | --- | --- |
| Haiku 5.5, as now | 31 of 32 / 4 of 28 | 13 of 24 / 17 of 32 | 12 of 12 / 12 of 56 |
| Haiku 5.5, new | 32 of 32 / 2 of 28 | 17 of 24 / 13 of 32 | 11 of 12 / 6 of 56 |
| Qwen, as now | 14 of 32 / 1 of 28 | 5 of 24 / 1 of 32 | 1 of 12 / 0 of 56 |
| Qwen, new | 21 of 32 / 0 of 28 | 9 of 24 / 0 of 32 | 7 of 12 / 0 of 56 |
| DeepSeek, as now | 13 of 32 / 0 of 28 | 0 of 24 / 0 of 32 | 0 of 12 / 0 of 56 |
| DeepSeek, new | 22 of 32 / 0 of 28 | 0 of 24 / 0 of 32 | 0 of 12 / 0 of 56 |

- **Haiku 5.5 is the best cheap planner tried.** Over story 1 with today's wording it named 187 of 232, had 57 of 68 on record, and
  caught 10 of 12 gear changes with 4 wrong. It costs about $0.02 for 30 turns and about 2.4 s before the story, against
  under $0.01 and 1.2 to 1.3 s. It asks for a check in about half of all turns or more, which may be too many for some players.
- **DeepSeek asks for almost nothing in stories 2 and 3**, whatever the wording. Only making it state the risk before deciding
  (`first`) moved it, to 15 of 24, with 10 of 32 not needed and more replies that could not be read. That was not taken further.
- **In a fight**, 2 runs each over 35 written actions. "Failing stops the attack", as now and new: Haiku 13 and 15 of 24, Qwen 10 and
  14, DeepSeek 19 and 17. An attack that happens either way: 2 and 3 of 10, 1 and 0, 5 and 1. The last may be a loss on
  DeepSeek, so it was run again.
- **In a fight the old wording stays** (`checkNeededRuleInFight`). Twelve more runs each on DeepSeek showed a real loss with the new one:
  an attack that happens either way kept its check in 29 of 60 with the old wording and 2 of 60 with the new, and "failing stops
  the attack" was right in 115 and 94 of 144. With the old wording kept, a fight's request is what it was. The blow that starts a fight
  is asked for before any foe is in it, so it gets the new wording.
- **The same rule is used in a game master story**, where it was not measured.
- **30 turns played twice with Haiku planning**, told by DeepSeek and by Qwen: no failed turn, $0.05 and $0.03. It rolled in 12 and
  19 turns. Read by hand, most rolls fit, such as squeezing through a gap or levering a slab. Some do not: a healing prayer had to
  pass a Wisdom check, a player who walked in with a torch and spoke was made to sneak, and four checks said themselves that
  nothing was at stake. Haiku also once took the mace from Ari's hand when the player only looked for a tool. Neither game had a fight.
- **Measured again with the tool, group and sneaking questions of #1127 in the request**, four runs of each wording. Asked where needed on stories 1,
  2 and 3, old and new: DeepSeek 14 and 25 of 32, 0 and 4 of 24, 0 and 0 of 12; Qwen 15 and 22 of 32, 11 and 11 of 24, 5 and 8 of 12.
  Asked where not needed: at most 1 in any story. The #1127 marks were as good with either wording.
- **Qwen could not be read a little more often** over the ten written actions of #1127: 15 of 400 replies with the new wording, 2 of 400
  with the old. The eight that were kept all lack one closing bracket and are all for "I climb the wall on my own". Such a turn has no
  check. Over the 30-turn stories it was 1 and 2 of 348.
