# Issues #1142 and #1306: a disagreement is offered, not required

A player who is only kind should not be held on "A disagreement", and should not see the NPC turn
cold for it. This plan was written from the code on `main` at `f1f95c45` and the playtests of
2026-12-30.

## Is the arc meant to move away from the disagreement?

No. "A test" (the beats "A disagreement" and "Distance") stays in the arc: a relationship with no
strain is a flat story. What is wrong is that the strain is **required**. The player can only leave
it by hurting the NPC, or when the model makes the NPC pull away from kindness.

After this change the story still offers a disagreement. The player's answer decides whether it
becomes one, and if it does not, the story goes on.

## What happens today

- **The engine refuses to leave the beat.** Both beats have the direction `colder`. `applyJudge`
  (`client/lib/engine/src/outline_judge.dart`) lets such a beat be completed *or skipped* only on a
  turn whose score falls. On a warm turn it refuses both. This was made for #1185, so that a warm
  turn could not finish an argument.
- **The judge's "skipped" is never used** (#1303), because it said so of beats still being played.
- **Nothing limits the stay.** `stalledTurnCount` (4, `stall.dart`) only shows the player a
  suggestion.
- **The model is told the objective every turn** ("The characters disagree about something that
  matters to them"), so it keeps trying, and the NPC cools toward a kind player.

Measured in the eight warm runs of 2026-12-30:

| Run | Turns on "A disagreement" | Turns the judge called it completed or skipped, and it stayed |
|---|---|---|
| Qwen4 35B, quick 1 / quick 2 | 4 / 7 | 2 / 3 |
| Qwen4 35B, steady / slow | 18 / 13 | 10 / 4 |
| DeepSeek V4.1 Flash, quick 1 / quick 2 | 41 / 39 | 4 / 8 |
| DeepSeek V4.1 Flash, steady / slow | 10 / 32 | 1 / 1 |

Average change in the score a turn on warm lines, as a share of the most the pace lets it climb:

| Run | During the two strain beats | After the outline ended |
|---|---|---|
| Qwen4 35B, quick 1 / quick 2 | -82% / -33% | 101% / 96% |
| Qwen4 35B, steady / slow | -173% / -36% | 82% / 82% |
| DeepSeek V4.1 Flash, quick 1 / quick 2 | 35% / 51% | not reached |
| DeepSeek V4.1 Flash, steady / slow | -19% / -35% | 80% / not reached |

These come from the reports' scores, which are rounded to two places.

Two more things show in the same runs:

- **"A choice" can stall too** (63 and 21 turns on DeepSeek). It may finish either way, so the
  direction is not the cause: the judge kept answering `in_play`. In #1306, "A small kindness"
  stalled for 15 and 16 turns when the script turned hostile. So a limit is needed on every beat.
- **A score the judge fills in is worth half.** When the reply leaves the score out, a "small" move
  adds half a turn's climb. The models' own scores nearly always ask for more than the limit and get
  the whole climb. DeepSeek leaves out about 4 scores in 10.

## Decisions (change them in review)

1. **The 33, 66 and 85 turn targets stay.** In code they are the *fewest* turns to "close"
   (`RelationshipPace.turnsToClose`), and past the strain beats play came near them. The arc changes.
2. **A strain beat passes after 4 turns** when the current turn did not move the two apart. If it
   did, a disagreement is under way, and it goes on until it is finished or decision 3 applies.
3. **No beat lasts more than 8 turns.** On the 8th it is passed over, whatever its direction. This is
   the limit #1306 asks for, and it answers its open question: a warm beat in a story that has turned
   hostile waits, then is skipped.
4. **Passed over means `skipped`, never `completed`,** so the outline does not say a quarrel took
   place. The player sees the message there is today: "Beat skipped: A disagreement. Next: Distance."
5. **The engine counts; the judge is not asked.** Its `skipped` stays unused (#1303). The rule
   also works with the judge turned off.
6. **"Distance" gets its own 4 turns.** So a player who stays kind meets about 8 turns of strain in
   all, unless a turn moves the two apart. Skipping both at once is simpler for the player but loses
   the second chance for drama.
7. **Same limits at every pace,** and only in campaigns about the player and an NPC. Adventures and
   game master pairs do not change.

## Not in this plan

- Whether the judge replaces the story reply's beat proposal, or overrules a score that falls on a
  warm turn (#1185).
- An arc for each kind of relationship (#1154), or new beats in the template.
- What happens after the arc ends (#1436). It will end sooner in warm play, so that playtest matters
  more after this.

## Steps

### 1. Pass over a beat that has had its turns

In `client/lib/engine/src/stall.dart`:

```dart
/// A beat that needs the two to move apart is passed over after this many turns.
const strainTurnLimit = 4;

/// Any beat of a relationship is passed over after this many turns.
const beatTurnLimit = 8;

/// Whether the engine passes over a beat on its [turns]th turn, this one included.
bool passesOver({
  required String? direction,
  required int turns,
  required bool movedColder,
}) =>
    turns >= beatTurnLimit ||
    (direction == BeatDirection.colder &&
        turns >= strainTurnLimit &&
        !movedColder);
```

In `DeviceTurnEngine.save`, after `applyJudge` and before `applyTurn`:

- Only when a beat was offered and the campaign is a relationship of the player and an NPC.
- `turns` is `turnsOnBeat(beat, times of the saved turns) + 1`. It comes from saved history, so undo
  and restore need no stored counter. A regenerated turn must not be counted twice.
- `movedColder` is read from the score in the proposals that are left. With no score there, it is
  the judge's `move`. With neither, it is false.
- If no `beat_transition` is left and `passesOver` is true, add one with the status `skipped`, the
  source `engine` and the reason "The story moved on without it." `advanceOutline` does the rest.
- A completion that is accepted on the same turn wins over the skip.
- If the outline cannot be read, nothing is added and the turn is saved as today.
- `TurnTrace` gets `beatPassedOver`, a yes or no with no story text.

`applyJudge` keeps its direction rule: a warm turn still cannot *complete* an argument.

### 2. Tell the model a strain is an offer

New text in `campaign_type.dart`, sent after `relationshipBeatContract` only while the active beat's
direction is `colder`:

> This beat is a strain between them, and it is an offer, not a requirement. Bring in a reason for
> it from the story, such as a duty, a differing wish or news from outside, and let the player's
> action decide what comes of it. Never make {npc} colder in answer to a kindness.

- It goes in the per-turn part of the prompt (`context.dart`), so the cached part does not change.
- Prompts for other beats and other campaign types stay the same, byte for byte.

### 3. A filled-in warm turn counts in full

In `applyJudge`, when the judge fills in a missing score, the move is `warmer` and the score is at or
above neutral, use the whole climb (`rise`) for a small move too. Falls, and climbs from below
neutral, stay as they are. `rise` is still the most an ordinary turn can add.

### 4. Tests

Paths are under `client/`.

| Test | File |
|---|---|
| A strain beat: 3 warm turns stay, the 4th passes over; a colder 4th stays; the 8th always passes | `test/engine/stall_test.dart` |
| A `warmer`, `either` or undirected beat stays 7 turns and passes on the 8th | `test/engine/stall_test.dart` |
| Through the real engine: the beat is `skipped` with source `engine`, the next is active, the player sees "Beat skipped" | `test/outline_judge_test.dart` |
| A completion on the limit turn is `completed`, not `skipped` | `test/outline_judge_test.dart` |
| The judge off, a failed judge and an unreadable outline: the turn is saved | `test/outline_judge_test.dart` |
| Undo and regenerate on the limit turn count correctly | `test/outline_judge_test.dart` |
| An adventure and a game master pair never pass over a beat | `test/outline_judge_test.dart` |
| The new line is sent only on a `colder` beat | `test/relationship_pace_test.dart` |
| A small filled warm move is a whole `rise` above neutral, and half a step below it | `test/outline_judge_test.dart` |
| A hurtful turn still lowers the score at once | `test/relationship_pace_test.dart` |
| "Close" comes no sooner than the pace's turns | already in `test/relationship_pace_test.dart` |
| A campaign saved before the change loads with its score and outline unchanged | `test/outline_judge_test.dart` |

### 5. Playtests

Qwen4 35B and DeepSeek V4.1 Flash only, judge on, with
`client/tool/playtest/relationship_playtest_test.dart`. The report gains the longest stay on a beat
and the number of beats passed over.

| Run | Setting | Runs a model | Compared with |
|---|---|---|---|
| Warm, quick / steady / slow | `AZERPG_PLAYTEST_WARM` = 50 / 95 / 120 | 2 each | 2026-12-30 |
| The script with a quarrel, steady | 32 turns | 4 | 2026-12-27 (#1303) |

The eight warm runs of 2026-12-30 cost $0.29, so this should cost about $1 or less.

A reader also checks the transcripts of the strain beats: is there still some tension, and does the
NPC stop answering kindness with coldness?

### 6. Docs

Update `docs/roadmap.md`, add a note with the before and after figures in
`thoughts/shared/playtests/`, and add a line to What's New for the next release.

## Done when

| Issue | Criterion | Shown by |
|---|---|---|
| #1306 | No run spends more than 8 turns on one beat, on either model | Step 5, all runs |
| #1306 | No more beats *completed* on a turn that goes against them | Script runs, against 2026-12-27 |
| #1142 | Turns to "close" at each pace, before and after, on two models | Step 5 |
| #1142 | No steady run reaches "close" before turn 66 | Step 5 and the unit test |
| #1142 | Warm runs reach "close" within 25% of the target: about 41, 83 and 106 turns (**new, to agree**) | Step 5 |
| #1142 | A hurtful turn still lowers the score at once | Unit test, script runs |
| #1142 | A saved campaign keeps its score | Unit test |
| Both | The scripted quarrel still finishes "A disagreement" as `completed` in most runs | Script runs |

This changes a prompt and how a relationship plays, so the owner reviews before it is merged,
whatever the results.

## Risks

- **Less drama for kind players.** If the transcripts read flat, raise `strainTurnLimit` to 5 or 6.
- **"A reconciliation" with nothing to reconcile.** After a skipped quarrel the model may invent one.
  The playtest looks for this; if it happens, the objective is reworded.
- **The arc ends early.** In warm play every beat may be done long before "close" at steady and slow.
  Qwen4 35B already finished by turns 24 to 35. The score keeps climbing after the outline ends.
- **Small samples.** Two runs a cell show examples, not rates.

## Order of work

One pull request, with steps 1 to 3 as separate commits so each can be taken back alone. No database
or schema change: the `skipped` status and the `engine` source already exist.
