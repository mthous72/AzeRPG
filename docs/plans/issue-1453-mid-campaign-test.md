# Issue #1453: why Qwen4 35B answers kindness coldly in play and not in the test

With reworded objectives (version B), Qwen4 35B answered a kind line coldly in 6 of 80 single turns and in
11 of 23 turns of whole campaigns. This plan finds what a campaign adds that causes it. It is a playtest
only: nothing in the app changes, and any fix gets its own plan.

**Outcome (2026-12-30): the campaign's own history carries it.** History alone brought back the whole gap, the
saved state alone about half, and B was no better than the app's present objectives. See
[the results](../../thoughts/shared/playtests/2026-12-30-1453-strain-states.md). One change from the plan:
states are taken on a beat's first turn, so there are no earlier turns of the same beat to leave out. The
split used the latest 8 turns, what is older, and the last two turns instead.

It follows [the first plan](issue-1453-cold-strain-beats.md) and
[its results](../../thoughts/shared/playtests/2026-12-30-1453-strain-kindness.md), and was written from
`main` at `8aeeb82f`.

## What is known

Checked on 2026-12-30 in the saved runs, at no cost:

| Question | Answer |
|---|---|
| Is the gap more than chance? | For B, very likely (p < 0.001). But the 23 turns come from 4 campaigns, so they are not independent. For the app as it is, 13 of 35 against 19 of 80 could be chance (p = 0.18). |
| Is it the kind lines? | Probably not. In play with B, lines that are also in the single-turn test went cold 3 of 7 times, other lines 8 of 16. |
| Is it the cue to return to the NPC's own aim, due every third turn? | It does not show. Qwen4 35B, app as it is and B together: 9 of 18 on turns when it is due, 15 of 40 on others. |

**The saved runs cannot be continued.** They hold the narration, the score and the judge's reply, and not
the NPC's emotions, goals, reasons, facts or places. So new campaigns are needed, with their state saved.

A campaign gives the model two things the single-turn test did not:

- **History:** up to 8 earlier turns in the model's own words, the recap and the story summary.
- **Saved state:** the NPC's emotions, goals, activity and aim, the reasons for recent changes in feeling,
  campaign facts and places.

## Decisions (change them in review)

1. **Qwen4 35B only.** On DeepSeek V4.1 Flash, B went cold in 3 of 32 turns in play, so there is no gap to
   explain.
2. **Version B's objectives,** because that is where the gap is. The app's present objectives (A) are played
   in one cell, to see whether B helps at all in mid-campaign.
3. **Stop early if the gap does not come back.** Step 2 decides that before the larger step 3.
4. **No wording is tried here.**

## Steps

### 1. Play 12 campaigns and save their states

- The cast, template outline and kind lines of `relationship_playtest_test.dart`, steady pace, judge on,
  B's objectives. Each campaign stops when "Distance" ends, after about 16 turns.
- The whole database is saved as JSON before the first turn of "A disagreement" and of "Distance": up to
  24 states.
- **This also counts play again:** about 70 more kind lines on strain beats, from 12 campaigns instead of 4.

**Check before going on:** a state is loaded again and the same line is sent to a client that calls no
model. The story request must be the same, byte for byte, as the one sent in play. If it is not, the test
is not replaying the campaign, and that is fixed first.

### 2. Does the gap come back?

Each try loads a fresh copy of one state and plays one turn. Every state gets the same 5 kind lines from
the single-turn test, so 24 states give 120 tries a cell.

| Cell | Objectives | History | Saved state |
|---|---|---|---|
| Full | B | The campaign's own | The campaign's own |
| Neither | B | Fixed | Cleared |

- **Fixed history** is neutral turns written for the test, ending with the two the single-turn test used,
  and no summary. It has **as many turns as the campaign had**, so that the every-third-turn cue falls on
  the same turns.
- **Cleared state** keeps the score and removes the rest of the saved state listed above.

The gap is back if "Full" is cold in at least 25% of tries and at least twice as often as "Neither".

**If it is not back,** the same states are played with the line each campaign had next, 5 tries each. If
that is not cold either, step 3 is skipped, and the count from step 1 says whether the 11 of 23 was a few
unlucky campaigns.

### 3. Which part carries it?

| Cell | Objectives | History | Saved state |
|---|---|---|---|
| History only | B | The campaign's own | Cleared |
| State only | B | Fixed | The campaign's own |
| Full, as now | A | The campaign's own | The campaign's own |

A part carries the coldness if it alone brings back at least half of the gap between "Neither" and "Full",
by more than chance (p < 0.05).

Then that part is split, one piece at a time and at most four cells:

| If it is | Pieces left out in turn |
|---|---|
| History | The recap and summary; the earlier turns of the same beat; all but the last two turns |
| Saved state | The reasons for recent changes; the aim and activity; the emotions; facts and places |

### 4. Read some of the replies

The judge is the same model as the storyteller. 20 replies of "Full" and 20 of "Neither" are mixed,
stripped of their cell and read by Claude: is Edrin cold *because of* the kindness? If the reading does not
show the gap that the judge shows, the cause is in the judge and not in the story.

### 5. Report

A note in `thoughts/shared/playtests/`, the roadmap entry, and a comment on #1453 with the figures.

## How it is counted

- A **cold answer** is as before: the judge said colder, or the score fell.
- Tries from one campaign are alike, so cells are compared **within a campaign**, with a permutation test
  over the 12 campaigns. Counting 120 tries as independent would make chance look like a finding.
- With 12 campaigns a gap like 8% against 48% should show clearly. A difference of 10 points may not, and
  is then reported as not settled.

## Size and cost

| Step | Turns |
|---|---|
| 1. Campaigns | about 190 |
| 2. Two cells | 240, and 120 more if the gap is not back |
| 3. Three cells, then up to four | 360, then up to 480 |
| **Most in all** | **about 1,300** |

At the $0.0003 a turn that Qwen4 35B cost on 2026-12-30, that is about $0.40.

## Files

| File, under `client/tool/playtest/` | Change |
|---|---|
| `strain_states_playtest_test.dart` | New: plays and saves the campaigns, then plays the cells. Runs only with a key and `AZERPG_PLAYTEST_CONFIRM=yes`; goes on where it stopped |
| `strain_setup.dart` | New: the cast, campaign, lines and objectives, moved out of the two playtests that hold copies |
| `strain_kindness_playtest_test.dart`, `relationship_playtest_test.dart` | Use the shared file; what they play does not change |

The states are kept beside the report without their undo snapshots, which a turn should not need (the check
in step 1 would show it if one did). They are searched for the key before they are committed.

## What each result would lead to

| Result | Next |
|---|---|
| History carries it | The model copies its own earlier coldness or tone. A fix would be in what history is sent on a strain beat |
| Saved state carries it | A fix would be in the piece found, such as how a reason for growing distant is stated |
| Both are needed, or neither alone | Reported as such; no fix is guessed at |
| B is no colder than in single turns, in play and in replay | The 11 of 23 was chance. Shipping B is put to the owner again |
| Only the judge shows it | The judge's request is looked at, which belongs with #1185 |

## Done when

- The replayed request is shown to match play.
- The cold rate of every cell played is reported with its count, by campaign.
- The report names the part that carries the gap, or says plainly that none was found.

## Limits

- One character (Edrin), one story, one model, kind lines only.
- States are taken at the first turn of a strain beat. Later turns are counted only in step 1.
- Clearing or fixing a part makes a prompt no real campaign would send. It finds a cause, and does not by
  itself show that a fix works; that needs whole campaigns again.
