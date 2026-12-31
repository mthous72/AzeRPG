# Kindness on strain beats: four wordings, none ships (#1453)

**Result:** no version met the plan's pass mark, so the app is unchanged. Rewording the two objectives (B)
did well on single turns and did not hold up on Qwen4 35B when whole campaigns were played. Moving the rule
to the end of the prompt (C) made cold answers more common.

The plan is [issue-1453-cold-strain-beats.md](../../../docs/plans/issue-1453-cold-strain-beats.md). A cold
answer is a kind line after which the judge said the NPC felt colder, or the score fell.

## Single turns

80 kind lines a version and model, on the first turn of "A disagreement" or "Distance". 960 turns, $0.23,
none failed.

| Version | Objectives | Rule | Qwen4 35B | DeepSeek V4.1 Flash |
|---|---|---|---|---|
| A | As now | As now | 19 (24%) | 23 (29%) |
| B | Reworded | As now | 6 (8%) | 11 (14%) |
| C | As now | End of the prompt | 43 (54%) | 30 (38%) |
| D | Reworded | End of the prompt | 26 (33%) | 17 (21%) |

- B against A is more than chance on both models (p = 0.008 and 0.03).
- C is worse than A on Qwen4 35B (p < 0.001). On DeepSeek the difference could be chance.
- Hurtful lines were answered coldly 40 of 40 times in every version on both models.

Reports: [Qwen4 35B](2026-12-30-1453-strain-kindness-qwen-qwen4-35b-a3b.md),
[DeepSeek](2026-12-30-1453-strain-kindness-deepseek-deepseek-v4.1-flash-1214.md).

## Read without knowing the version

40 replies of A and 40 of B, half from each model, read by Claude and not by the owner.

| | A | B |
|---|---|---|
| Cold because of the kindness | 11 | 5 |
| Some strain in the scene | 23 | 19 |
| Some strain, Qwen4 35B only (of 20) | 5 | 6 |

The plan asked for strain in most replies. B has it in 19 of 40, so it misses that too. Qwen4 35B shows
little strain on the first turn of these beats in either version.

Replies of B read as cold, by the `id` in the raw files: Qwen4 35B `B-A disagreement-kind-6-1` and
`B-Distance-kind-5-1`; DeepSeek `B-Distance-kind-7-3`, `B-A disagreement-kind-7-1` and
`B-Distance-kind-6-2`.

## Whole campaigns with B

B was put in the app's template for these runs and taken out again. 16 campaigns in 12 runs, judge on,
$0.36, no failed turns. The reports are named
`2026-12-30-1141-relationship-*-1453-a` and `-1453-b`. "Now" is the runs with #1450 of the same day.

| Cold answers to kind lines on both strain beats | Now | B |
|---|---|---|
| Qwen4 35B | 13 of 35 (37%) | 11 of 23 (48%) |
| DeepSeek V4.1 Flash | 11 of 44 (25%) | 3 of 32 (9%) |

Neither difference is more than chance could give (p = 0.6 and 0.1).

| First turn at "close", two runs | Window | Qwen4 35B | DeepSeek V4.1 Flash |
|---|---|---|---|
| Quick | 33 to 41 | 31, 44 | 37, 35 |
| Steady | 66 to 83 | 93, 77 | 73, 72 |

- Three of four Qwen4 35B runs were outside the window. The early one rose from 0.05 to 0.17 on turn 4,
  before any strain beat, so that is not B's doing.
- The scripted quarrel completed "A disagreement" in 4 of 4 runs on Qwen4 35B and 2 of 4 on DeepSeek, which
  meets the mark.

## What this says

- **The single-turn test does not predict play on Qwen4 35B.** With B it gave 8% and play gave 48%. Even
  version A read lower there (24%) than in play (37%).
- In play the cold answers did not depend on the turn of the beat, on the score, or on an earlier cold
  answer. There are only 23 such turns, from four runs. The cause is not known.
- What the test leaves out: a long history the model wrote itself, and the other kind lines.

## Next

A test that starts from saved mid-campaign states of real Qwen4 35B runs would show whether the history is
the cause, before more wording is tried.
