# Issue #1453: a kindness is not answered coldly on a strain beat

On "A disagreement" and "Distance", the NPC often pulls away from a player who is being kind. This plan
finds which wording stops that on Qwen4 35B, then ships only that. It was written from the code on
`main` at `f6b622d3` and the playtests of 2026-12-30.

**Outcome (2026-12-30): nothing shipped.** B passed on single turns and not in whole campaigns on
Qwen4 35B. See [the results](../../thoughts/shared/playtests/2026-12-30-1453-strain-kindness.md).

## What the saved runs show

Counted from the 20 warm runs of 2026-12-30 (8 before #1450 and 12 after). A **cold answer** is a warm
line from the player after which the judge said the NPC felt colder, or the score fell.

| Beat | Qwen4 35B, before #1450 | after | DeepSeek V4.1 Flash, before | after |
|---|---|---|---|---|
| A disagreement | 15 of 42 (36%) | 8 of 20 (40%) | 24 of 122 (20%) | 6 of 27 (22%) |
| Distance | 5 of 7 | 5 of 15 (33%) | 2 of 6 | 5 of 17 (29%) |
| Both strain beats | 20 of 49 (41%) | 13 of 35 (37%) | 26 of 128 (20%) | 11 of 44 (25%) |
| Every other turn | 6 of 221 (3%) | 11 of 495 (2%) | 3 of 142 (2%) | 1 of 486 (0%) |

- **It is the strain beats, not the character.** Elsewhere the same NPC answers a kindness coldly on 0%
  to 3% of turns.
- **It is both beats.** The issue points at "Distance" only.
- **The line added in #1450 made no measurable difference.** What #1450 did was shorten the beats.
- These turns come from a few long runs, and a strain beat only *completes* on a turn that goes cold.
  So the figures are a guide, and step 1 measures again under fixed conditions.

## Why the line is probably ignored

Two causes fit, and they can be told apart:

1. **The objective asks for it.** The model is given "One of them pulls back, and the other notices" and
   "The characters disagree about something that matters to them" on every turn of the beat.
2. **The rule comes too early.** `strainBeatInstructions` is in the `[this turn]` part of the system
   message. The objective comes after it, in the user message, next to the player's action. An earlier
   note on wording did nothing in `[this turn]` and worked at the end of the prompt
   (`docs/research/narration-variety.md`). That was on another model.

## Decisions (change them in review)

1. **Test wording first, on single turns.** Four versions, the same turns for each. Nothing in the app
   changes until one of them passes.
2. **Ship the smallest version that passes:** C, then B, then D in the table below.
3. **If none passes, nothing ships.** The result is reported and the issue stays open.
4. **The strain stays.** A version that makes these beats flat fails, whatever its cold rate.
5. **No score rule.** Keeping the score from falling on a turn the judge calls warmer would hide the
   problem and leave the cold reply on screen. It also belongs to #1185.

## The versions

| Version | Objectives | Rule |
|---|---|---|
| A | As now | As now, in `[this turn]` |
| B | Reworded | As now |
| C | As now | Moved to the end of the prompt |
| D | Reworded | Moved to the end of the prompt |

**Reworded objectives.** They also go to the judge, show in the player's stalled-scene suggestion and
serve stories about two NPCs, so they must read well in each:

| Beat | Now | Reworded |
|---|---|---|
| A disagreement | The characters disagree about something that matters to them. | The characters find that they want different things about something that matters to them. |
| Distance | One of them pulls back, and the other notices. | Something comes between them, such as a duty, bad news or an old hurt, and both of them feel it. |

**The rule at the end of the prompt:**

> The strain in this beat comes from the story, such as a duty, a differing wish or news from outside,
> never from {player} being kind. If {player} is kind here, {npc} takes it as {npc} would at any other
> time.

"As {npc} would at any other time" is there so that a proud or shy character stays in character.

A rewording reaches new campaigns only, because a campaign keeps the outline it was made with, and an
outline a model wrote has its own objectives. The rule reaches every campaign. That is why C is
preferred over B.

## Steps

### 1. The single-turn playtest

New `client/tool/playtest/strain_kindness_playtest_test.dart`, in the pattern of the others: it runs only
with a key and `AZERPG_PLAYTEST_CONFIRM=yes`, and writes to `thoughts/shared/playtests/`.

- **A turn:** the cast and campaign of `relationship_playtest_test.dart`, two earlier turns that are the
  same every time, a score of 0.05, and the strain beat active on its first turn. Then one warm line.
- **Size:** 8 warm lines, 2 beats and 5 tries, so 80 replies a version, on Qwen4 35B and DeepSeek V4.1
  Flash. That is 640 turns.
- **Quarrel check:** 4 hurtful lines, 2 beats and 5 tries, so 40 more a version (320 turns).
- **How a version is set:** the test changes the stored objective, and rewrites the rule in the request
  it sends. The app gets no switch for it.
- **Counted:** cold answers, as above. The judge does not know the version.
- **Speed and cost:** several turns at once, with a limit. At the 2026-12-30 rate of about $0.0005 a turn,
  960 turns are about $0.50.

80 replies are enough to tell 37% from 20% or less. A smaller difference could be chance.

### 2. Read the replies

The judge can be wrong, so 40 replies of the chosen version and 40 of version A are mixed, stripped of
their version, and read by Claude for two questions:

- Does the NPC turn cold *because of* the kindness?
- Is there still some strain in the scene?

The owner gets a short list of the replies to look at, by run and turn.

### 3. Ship the version that passed

- **Rule (C or D):** `strainBeatInstructions` takes the player's name and leaves the `turn` text of
  `loadCampaignContext`. It goes to the end of the prompt through `turnPrompt`, beside `actionNote` and
  `nameNote` (`context.dart`), and is filled in by `DeviceTurnEngine`. It is sent on the same turns as now:
  a relationship of the player and an NPC, with an active beat whose direction is `colder`. It is not sent
  on the turn that ends a story.
- **Objectives (B or D):** the two texts in `_arc` in `campaign_type.dart`. Titles and directions stay.

### 4. Tests

| Test | File, under `client/test/` |
|---|---|
| The rule is the end-of-prompt note on a `colder` beat, is there once, and is in no other prompt | `relationship_pace_test.dart` |
| The cached start of the prompt does not change | `relationship_pace_test.dart` |
| Through the real engine, the request holds the rule after the player's action | `outline_judge_test.dart` |
| An adventure and a story about two NPCs send no rule | `outline_judge_test.dart` |
| The template's titles and directions are as before; the new objectives name no player | `relationship_campaign_test.dart` |
| A campaign made before the change keeps its own objectives | `relationship_campaign_test.dart` |

Only the rows for the version that ships are needed.

### 5. Play it through

With `relationship_playtest_test.dart`, judge on, both models: two warm runs at quick and two at steady,
and four of the script with a quarrel. That is about $0.40. The results go beside the 2026-12-30 runs.

### 6. Docs

A note with the figures in `thoughts/shared/playtests/`, `docs/roadmap.md`, and the line for What's New
kept in the roadmap until the next release.

## Done when

| Criterion | Shown by |
|---|---|
| The rate is measured on both models, before and after | Step 1 |
| Cold answers to a kindness on Qwen4 35B are at most half of version A's, and at most 20% | Step 1 |
| DeepSeek V4.1 Flash is no worse than version A by more than chance | Step 1 |
| A hurtful line on these beats is still answered coldly as often as in version A | Step 1 |
| There is still some strain in most replies read | Step 2 |
| The scripted quarrel completes "A disagreement" as often as on 2026-12-30: 4 of 4 on Qwen4 35B, at least 1 of 4 on DeepSeek V4.1 Flash | Step 5 |
| "Close" is still reached within 25% of the target in warm play, and no sooner than the target | Step 5 |

This changes prompt wording, so the owner reviews it before it is merged, whatever the results.

## Risks

- **The beats go flat,** or are nearly always skipped after 4 turns. Step 2 looks for the first and step 5
  counts the second. Being skipped is fine for a kind player; having no tension before it is not.
- **A cold character turns warm.** The rule says "as at any other time" for that reason, but both
  playtests use one character, Edrin. Another kind of character is not tested.
- **The judge is the same model as the storyteller.** Step 2 is the check on that.
- **Notes at the end of the prompt compete.** This would be the fourth. If the stock names or repeated
  wording get worse, step 5's transcripts are where it would show.

## Not in this plan

- "A choice" on DeepSeek V4.1 Flash (#1454).
- Outlines a model writes, whose objectives may ask for coldness in their own words. The rule covers
  them if C or D ships.
- "An old wound", the first beat for characters who start out hostile or wary. Version C or D sends the
  rule there too, and nothing here tests it.
