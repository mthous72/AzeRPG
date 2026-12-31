# Issue #1454: "A choice" is asked and never answered

On DeepSeek V4.1 Flash the turning point of the relationship arc is often passed over on its 8th turn. The
saved replies show why: the character **asks the player to choose, and the playtest's fixed lines never
answer**. This plan first tests a player who does answer. It then has the character make their own side of
the choice before the beat runs out, so a player who does not answer still gets a turning point.

Written from the code on `main` at `f0fb0456` and the replies saved up to 2026-12-30. No new playtest was run
for it.

## What the replies show

All runs with the judge and the 8-turn limit, from the playtests of #1142, #1306 and #1453:

| "A choice" | DeepSeek V4.1 Flash | Qwen4 35B |
|---|---|---|
| Finished, script with a quarrel | 3 of 12 | 11 of 12 |
| Finished, only warm lines | 10 of 14 | 18 of 18 |

Runs that ended while the beat was still open are left out (2 a model).

**DeepSeek, the 13 passed over.** The character raises what the two are to each other in all 13. In 11 he
puts it to the player as a question, such as "What are we to each other, after this morning?", in some more
than once. The script's next line is a pot of tea, a card game or an apology. In two runs a later line does
say "I would like to stay the winter"; he answers it with a doubt or a condition, and the judge says the beat
is still in play. The judge answered `in_play` on every one of these turns, and on reading that looks right.

**DeepSeek, the 13 finished.** In 7 he says or shows plainly what *he* wants, such as "I want you at my table this
winter." So the beat can finish without the player's answer, when he commits himself. The other 6 are looser:
an errand, an invitation, or the question itself.

**Qwen4 35B finishes it for less.** 14 of its 29 finishes came from the story reply on a turn its own judge did
not call finished. Several others are turns where nothing is chosen, such as copying tide tables over tea. So
"Qwen4 35B skips none" is not proof that it plays the choice, and is a poor target for DeepSeek.

## What this means

- Much of the measured problem may be the script, which never answers. A real player can.
- A real player may also not answer, or not notice that they were asked. The beat is then dropped with the
  question still open. That part is the app's to fix.
- The judge does not look too strict, and is sometimes too easy. Loosening it would bring DeepSeek closer to
  Qwen4 35B: finished with nothing chosen.

## The change

**A closing cue.** On the 6th, 7th and 8th turn of a beat, the turn's instructions get one more line, worded
like this (the final wording is settled in step 2):

> This beat has been in play for several turns. Bring it to its point in this reply: Edrin does or says his own
> side of it plainly, and does not ask Ari again. Never decide for Ari.

It goes with the per-turn instructions, so the cached start of the prompt does not change.

## Decisions (change them in review)

1. **The character commits, and never the player.** Edrin says what he wants the two to be. What Ari wants stays
   the player's.
2. **From the 6th turn.** That leaves five turns to answer, and three tries before the limit.
3. **For every relationship beat that can run to 8 turns, not only "A choice".** The app does not go by titles,
   and outlines a model wrote have others.
4. **Not on a strain beat.** Telling a character to bring a disagreement to its point is how kindness was
   answered coldly (#1453).
5. **Only between the player and one NPC,** where the limit applies. Adventures, game master stories and
   stories about two NPCs do not change.
6. **The judge, the beat's objective and the limit of 8 stay as they are,** unless step 1 shows that the judge
   misses a plain answer.
7. **Qwen4 35B finishing the beat for nothing is measured here and fixed elsewhere.** It belongs with the open
   question in #1185, whether the judge should overrule the story reply. If the count is high, I open an issue
   for it.

## Steps

### 1. Does it finish when the player answers?

Before any app change. Play 10 campaigns a model up to "A choice" (5 warm, 5 with the quarrel) and save each at
the beat's first turn, as `strain_states_playtest_test.dart` does. Then play on from each saved state, twice:

| Player | DeepSeek V4.1 Flash | Qwen4 35B |
|---|---|---|
| Never answers: today's lines | 20 | 20 |
| Answers on the 3rd turn of the beat | 20 | - |

Half the answers draw closer ("I want to stay in Saltmere, and to be his friend if he will have me"), half do not
("I will always be passing through, and we are better as acquaintances"). Both are choices.

Every finish is read, with the model hidden: **was anything chosen, by either of them?**

| If the player answers and... | Then |
|---|---|
| at least 16 of 20 finish | The script was the main cause. Go on with the cue, for players who do not answer |
| fewer finish, and the replies do hold a choice | The judge's question or the objective is too strict: a wording is tried on the same replies, and shown to the owner before it is built |
| fewer finish, and no choice is made | The cue comes earlier, on the turn after an answer; the plan is changed first |

### 2. The cue, from the same saved states

Up to three wordings, tried on DeepSeek V4.1 Flash with the player who never answers. The best is then played
on 20 tries a model. The replies are also read for the character deciding for Ari, which must not happen.

### 3. Build it

| File, under `client/lib/` | Change |
|---|---|
| `engine/src/stall.dart` | `closingTurnCount` (6) and a function that says whether a beat is due the cue, by its turns and direction |
| `engine/src/campaign_type.dart` | The cue's text, beside `strainBeatInstructions` |
| `engine/src/context.dart` | Adds it to the turn's instructions, after the beat contracts |
| `services/turns/device_turn_engine.dart` | Counts the beat's turns when it builds the prompt, with `turnsOnBeat`, as `_passesOver` does after the reply |

Turns are counted from the saved turns, so Undo and restore need nothing new. If a turn's time cannot be read,
it is not counted, and the cue comes later or not at all. There is no change to the database.

### 4. Tests

| Test | File, under `client/test/` |
|---|---|
| Due on turns 6 to 8, not on 1 to 5; never for `colder` | `engine/stall_test.dart` |
| The 6th request on a beat has the cue, the 5th does not | `relationship_campaign_test.dart` |
| Undoing a turn takes the count back, so the cue is not sent a turn early | `relationship_campaign_test.dart` |
| Held and open strain beats, adventures, game master stories and two-NPC stories never have it | `relationship_campaign_test.dart` |
| The cached start of the prompt is the same with and without it | `relationship_pace_test.dart` |

### 5. Whole campaigns, then docs

Four runs a model of the script with a quarrel, judge on, and four warm. Then a report, the roadmap with a line
for What's New, and the features page. The roadmap entry of #1453 still says "waiting for review", and #1154 is
still listed under "Later" though it was closed as not planned; both are put right in the same change.

## Done when

| Criterion | Shown by |
|---|---|
| The cause is known for the 5 runs in the issue | Above: he asks, or invites the player to find out, and the script does not answer |
| DeepSeek V4.1 Flash, player never answers: "A choice" finishes in at least 16 of 20 tries, and at least 14 hold a real choice on reading | Step 2 |
| Qwen4 35B: finishes that hold a real choice are no fewer than today | Steps 1 and 2 |
| The character never decides for the player: 0 of the replies read | Step 2 |
| The judge calls no beat finished that was not, on the 28 written cases of #1185 | Only if its wording changes |
| In whole campaigns DeepSeek V4.1 Flash finishes the beat in at least 6 of 8 | Step 5 |

This changes the prompt, so the owner reviews it before it is merged, whatever the results.

## Size and cost

About 1,800 turns, on Qwen4 35B and DeepSeek V4.1 Flash only. At $0.0003 to $0.0005 a turn that is **about $0.75**.
I stop and ask before going over $1.00.

## Risks

- **He gives his answer too soon for a player who likes to linger.** Five turns come first, and the player can
  still answer after him.
- **It rushes other beats.** "The truth" or "A first confidence" may also reach a 6th turn. The whole campaigns
  show how often, and those replies are read.
- **20 tries come from 10 campaigns,** with one character and one story. A difference of a few tries can be
  chance.

## Not in this plan

- Whether the judge overrules the story reply (#1185).
- A different arc for each kind of relationship (#1154, closed as not planned).
