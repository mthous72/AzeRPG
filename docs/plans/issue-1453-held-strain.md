# Issue #1453: a strain is played only once somebody opens one

On "A disagreement" and "Distance" the story model is told, every turn, that the two should pull apart. In
mid-campaign Qwen4 35B then answers about half of all kindnesses coldly. This plan keeps the strain out of
the story prompt until **the player opens one, or the character opens one in the story's own reply**.

It follows [the mid-campaign test](../../thoughts/shared/playtests/2026-12-30-1453-strain-states.md) and
was written from the code on `main` at `0e46a56d`.

**Outcome, 2026-12-30:** built, waiting for the owner's review. Kindness is answered coldly on 3% of held turns
on Qwen4 35B and 5% on DeepSeek V4.1 Flash in whole campaigns. Two marks were missed: 18% against 15% in step
1, after which the owner chose to go on, and "A disagreement" finished in 2 of 4 quarrel runs on Qwen4 35B
instead of 4 ([results](../../thoughts/shared/playtests/2026-12-30-1453-held-strain.md)). One rule is tighter
than written below: on a turn that did not open the strain, the judge cannot finish the beat either.

## Why this should work

| Kind lines answered coldly by Qwen4 35B, in play or from saved campaigns | |
|---|---|
| Strain beats, as the app is | 61 of 120 (51%) |
| Strain beats, objectives reworded | 57 of 120 (48%) |
| Other beats of the same campaigns | 1 of 42 (2%) |

Rewording did not help, and the same story without a strain beat is hardly ever cold. That a strain beat
**left out** gives the same as another beat is likely and not shown. Step 1 tests it before the app changes.

## How it would play

| The turn | What happens |
|---|---|
| A strain beat starts | The story prompt says nothing of it. The story goes on as in open play |
| The player is kind | Nothing pulls the character away. After 4 such turns the beat is passed over, as now |
| The player hurts, refuses or quarrels | The character answers that turn naturally. The turn **opens** the strain |
| The character starts one unasked, such as a refusal, a differing wish or bad news that comes between them | That reply **opens** it too, whatever the player said |
| The turn after an opening, until the beat ends | The story prompt has the beat, its objective and the strain rule, as today |

The opening is read **after** the reply, so the beat reaches the story prompt one turn later. That is
enough: the turn that opens it already holds the quarrel, and may finish the beat by itself.

## Decisions (change them in review)

1. **Held means out of the story prompt whole:** the beat's title and objective, the scene's ("Let a
   disagreement, a secret or an outside pressure test the relationship"), the strain rule, and the request
   to report the beat finished. The scene's place and people stay.
2. **The judge says who opened it.** It already reads every finished turn. On a held beat it gets one more
   question: `"strain": "player"`, `"character"` or `"none"`, for a quarrel, refusal, hurt or conflicting
   wish that came between the two in this turn. Without a judge (turned off, or its reply cannot be read),
   the strain is open when the turn lowered the score.
3. **When the judge answers "none", a falling score does not open it.** Otherwise one odd cold reply to a
   kindness would bring the strain in by the back door. The score itself still falls, as now.
4. **The story model gets no hint that it may start a strain.** A hint is what goes wrong today. If
   characters never open one in play, that is reported, and a hint is a separate choice.
5. **Once open, it stays open until the beat ends.** Undoing the turn that opened it closes it again.
6. **The limits stay:** 4 turns on a strain beat unless the turn moved the two apart, 8 at most.
7. **A hostile or wary character is not held back.** Between those two the strain is already there, and
   "An old wound" is their first beat.
8. **It goes by the beat's direction (`colder`), not its title,** so outlines a model wrote are covered.
   A beat with no direction, adventures and stories about two NPCs do not change.
9. **The outline the player sees does not change,** and the objectives are not reworded.

**The cost, to agree on:** a player who is only kind may meet no strain at all, unless the character brings
it. Today they meet one because the app asks for it.

## Steps

### 1. Try it from the saved states, before any app change

`strain_states_playtest_test.dart` gets a cell that takes the held text out of the request, as the app
would. Qwen4 35B, the 24 saved states, history and state as in play, the app's present objectives.

| Lines | Tries, held | Tries, as now |
|---|---|---|
| 5 kind | 120 | already played: 61 cold |
| 4 hurtful | 96 | 96 |
| 2 that ask for something he does not want to give (the key, leaving the harbour) | 48 | 48 |

Then the judge's new question, on about 24 written turns, three runs a model on Qwen4 35B and DeepSeek V4.1
Flash: player opens, character opens, a kindness, a kindness with a grumble, a sad confession, a refusal
that is only practical. It is also asked of the 120 held replies to a kind line, and 40 of its answers are
read by hand.

**Go on only if** all four hold:

| Mark | |
|---|---|
| Held, kind lines answered coldly | At most 15% |
| Held, hurtful lines answered coldly | At least 90% |
| Written cases, openings found | At least 90% |
| Written cases, a kind turn called an opening | At most 5% |

If one fails, nothing ships and the result is reported.

### 2. Hold the beat back

| File, under `client/lib/` | Change |
|---|---|
| `engine/src/strain.dart` | New: whether a beat is held (direction, band, opened or not), what opens it, and the record kept on the turn |
| `services/turns/device_turn_engine.dart` | Works out once a turn whether the beat is held. Held, the story prompt and the check request get no scene objective and no beat. The beat's ID still goes to the judge and to the count of turns |
| `engine/src/outline_judge.dart` | The `strain` question, its schema and its reading, only when the beat is held |
| `services/turns/turn_record.dart` | Reads the record |

- **Where "open" is kept:** as an outcome on the turn that opened it, with the beat's ID, as the world
  clock is. Undo and restore then need nothing new, and there is no change to the database.
- **A beat finished by the story reply on a held turn is ignored,** since it was not asked. The judge can
  still finish it, by the same rule as now: only on a turn that moved the two apart.
- **A campaign that is in the middle of a quarrel when the app is updated** has no record. The beat is held
  for one turn, and the next turn of the quarrel opens it.

### 3. Tests

| Test | File, under `client/test/` |
|---|---|
| Held: no title, objective, scene objective, rule or beat contract in the story request; the place is still there | `relationship_pace_test.dart` |
| The cached start of the prompt is the same, held or open | `relationship_pace_test.dart` |
| "player" and "character" each open it, and the next request has the beat as today | `outline_judge_test.dart` |
| "none" with a falling score does not open it; no judge and a falling score does | `outline_judge_test.dart` |
| Undoing the opening turn holds it again | `outline_judge_test.dart` |
| A quarrel in one turn opens and completes the beat | `outline_judge_test.dart` |
| Four kind turns pass it over | `outline_judge_test.dart` |
| Hostile and wary, warmer beats, beats with no direction, adventures and two-NPC stories: requests as before | `outline_judge_test.dart` |

### 4. Play it through

With `relationship_playtest_test.dart`, judge on, both models:

| Runs a model | For |
|---|---|
| 6 warm, to the end of "Distance" | Cold answers to kindness; how often a character opens a strain |
| 2 warm at quick and 2 at steady | Turns to "close" |
| 4 of the script with a quarrel | "A disagreement" is still completed |

About 20 opened strains, or all if there are fewer, are read by hand: did the player or the character
really open one? The transcripts are also read for flatness.

### 5. Docs

A report with the figures, the roadmap, and a line for What's New kept there until the next release.

## Done when

| Criterion | Shown by |
|---|---|
| Kind lines answered coldly while the strain is held: at most 15% on both models | Step 4 |
| Hurtful lines still answered coldly at least 90% of the time on Qwen4 35B | Step 1 |
| The scripted quarrel completes "A disagreement" in 4 of 4 runs on Qwen4 35B and at least 2 of 4 on DeepSeek V4.1 Flash, as with B | Step 4 |
| A strain the character opens is in the next story prompt | Step 3 |
| "Close" is reached within 25% of the target in warm play, and no sooner than the target | Step 4 |

Reported without a mark: how often a character opens a strain, who opened each one, and cold answers to
kindness **after** an opening. Those stay possible: a hurt character may be slow to accept a kindness.

This changes the prompt and how a relationship plays, so the owner reviews it before it is merged, whatever
the results.

## Size and cost

Step 1 is about 310 turns and at most 270 short judge requests. Step 4 is about 1,000 turns. At $0.0003 to
$0.0005 a turn that is about $0.60 in all, on Qwen4 35B and DeepSeek V4.1 Flash only.

## Risks

- **Flat stories for kind players.** The cost named above. If the transcripts read flat, the next thing to
  try is a strain from outside the pair, such as news or a duty, and not from the character's feelings.
- **The character's own aim opens one.** Every third turn he must come back to an aim the model wrote, and
  it is sometimes to keep the player at a distance. By the rule above that counts as the character opening
  a strain. Step 4 counts how often it is the reason.
- **"A reconciliation" with nothing to reconcile** follows a skipped strain more often than now. The
  transcripts are checked for an invented quarrel.
- **One more question makes the judge worse at the others.** Its 28 written cases (#1185) are run again.

## Not in this plan

- "A choice" on DeepSeek V4.1 Flash (#1454).
- What history a turn is sent, and the aim cue itself (#1150).
- Letting a hint for the character's own strain into the prompt (decision 4).
