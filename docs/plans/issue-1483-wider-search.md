# Issue #1483: a wider search of the story's memory

More of the details a player calls on should reach the prompt, whatever words they use. The issue proposes a small
request before each turn that says what to look up. A free check made for this plan (2027-01-02) shows that **giving more lines
to the search the app already has gets nearly the same, with no request and no wait**. So this plan tests that first,
and the request only as a rival that has to earn its wait.

Written from `main` at `9afc388a`.

**Status: stopped after step 1, which missed its marks ([results](#step-1-results)). Only the short word fix is in; steps 2
to 4 were not run.**

## What a free check shows

The 60 questions of #1481 (36 used to tune the request's wording, 24 not), on two saved 100-turn Qwen4 35B
adventures. Each prompt is the app's own, read whole, and the added lines are kept to token limits like the app's. The
Memory enhancement model was run outside the app, without its likeness floor (2 of 60 eighth lines fell under it). Files: `thoughts/shared/playtests/2027-01-02-1483-*`.

| The detail is in the prompt for | 24 questions | All 60 | Tokens a turn |
|---|---|---|---|
| No search | 6 | 14 | 0 |
| **Without the download:** as now | 13 | 31 | 35 |
| Twice the lines | 14 | 33 | 64 |
| The request's phrase searched too | 15 | 37 | 76 |
| **With the download:** as now, 2 lines by meaning | 17 | 47 | 103 |
| 4 lines by meaning | 17 | 47 | 202 |
| 6 lines by meaning | 19 | 50 | 294 |
| **8 lines by meaning** | **20** | **51** | 389 |
| 2 lines, and the request's phrase | 20 | 51 | 207 |
| 6 lines, and the request's phrase | 21 | 52 | 396 |

**What this says**

1. **The download is the largest step by far:** from 31 to 47 of 60. Without it, nothing tried adds more than 6.
2. **The request adds 3 of 24 with the download,** and eight lines by meaning add the same 3. Differences this small
   may be chance.
3. **The earlier figures were too low.** #1481 reported 10, 13 and 18 of 24. It counted only the lines a search found,
   not the rest of the prompt. The right ones are 13, 17 and 20.
4. **Matching "owe" with "owes" changed none of these 60.** It did bring back Maren's debt in one adventure of #1478.

**What nobody has measured:** whether the replies get better. In #1478, 33 of 60 replies named the detail, with most of the
details in the prompt. More lines could help, do nothing, or distract.

## Three ways

| | Adds | Cost on Qwen4 35B, 100 turns | Wait | Works without the download |
|---|---|---|---|---|
| **A. More lines by meaning** (first choice) | 8 in place of 2, up to 400 tokens | about $0.0006 | none | no |
| B. The request | up to 200 tokens, and one request a turn | about $0.003 | one more reply, not measured | a little |
| C. Leave it | - | - | - | - |

On a dearer model A costs more, and its tokens change each turn, so they are never cached: 300 more tokens at $3 a
million is $0.09 in 100 turns.

## Decisions (change them in review)

1. **A before B.** B is built only if it beats A by the margin in step 1.
2. **The short word fix goes in either way.** It is small, free, and mends a case we have seen.
3. **Still no note, and no claim that a line is the answer.** The heading stays as it is. No new wording is sent to the story
   model, unless B is chosen, whose wording the owner then approves.
4. **New stories, one of them a relationship.** Two adventures of one premise have been used for everything so far, and
   Relationship is the default for new campaigns.
5. **No setting.**

## Steps

### 1. Does it hold on new stories? (about $0.08)

Play two new 100-turn campaigns on Qwen4 35B: a relationship story, and an adventure with another premise. A separate
agent that has not seen this plan or the code writes 36 questions, 18 in the story's words and 18 in others. The marks
below are fixed now, and the 8 lines and B's wording (`2027-01-01-1481-step1b-wording.json`, "own") do not change.

| Of 36 questions, detail in the prompt | To go on |
|---|---|
| A, against the app with the download as now | at least 4 more |
| B, against A | at least 4 more, and a wait of at most 1.5 s in half of the turns |
| B, against the app without the download | at least 6 more, and the same wait |

B's wait is timed on 40 requests. If neither passes, I stop, put in the short word fix alone and report.

#### Step 1 results

Run on 2027-01-02: $0.085 of the $0.60 cap. Two new 100-turn stories on Qwen4 35B, a relationship story ("The Room Above the
Clocks") and an adventure ("The Long Haul of the Marigold"), 36 questions by a separate agent, each prompt built by the app itself
with the version's change in it.

| Of 36 questions, detail in the prompt | Story's words (18) | Other words (18) | All | Search tokens a turn |
|---|---|---|---|---|
| Without the download, as now | 15 | 3 | 18 | 32 |
| The same, and the request (B) | 16 | 4 | 20 | 69 |
| With the download, as now | 15 | 8 | 23 | 95 |
| **Eight lines by meaning (A)** | 16 | 10 | **26** | 368 |
| With the download, and the request (B) | 17 | 8 | 25 | 185 |

| Mark | Needed | Got |
|---|---|---|
| A, against the app with the download as now | 4 more | **3 more** |
| B, against A | 4 more | **1 fewer** |
| B, against the app without the download | 6 more | **2 more** |
| B's wait, half of the turns | at most 1.5 s | 0.4 s |

- **A missed by one question.** I read all 36 against the prompts, and the scoring was right. The mark was set to rule out a
  gain that could be chance, and 3 of 36 for four times the search tokens is such a gain. Together with the
  24 questions of #1481 it is 6 of 60, in the same direction both times, so it may be real but is small.
- **B is fast and sure of itself** (it stayed silent on all 20 ordinary actions, and spoke on 30 of 36 questions) but finds
  little that the other searches miss.
- **The download helps again:** 18 to 23 of 36. Over all 96 questions, 49 to 70.
- **In 9 of 36 cases no version brought the detail back.** Each is stated in the story. Why they stay out was not
  looked into.
- Each story had its own share: in the relationship story A added nothing, in the adventure 3.

#### Why 9 details were never found

Looked into on 2027-01-02 from the saved stories, at no cost. What matters most is whether the storyteller saved the detail as a
fact when it came up:

| The detail was | Questions | In the prompt now | Found by no version |
|---|---|---|---|
| saved as a player-visible fact | 27 | 21 | 4 |
| never saved | 9 | 2 | 5 |

- **Five were never saved** (q7, q21, q25, q26, q36). They are only in the text of an old turn, where the searches rank them far
  down or below the floor. On those turns the model did save facts, but other ones: in turn 26 two facts about what the frost is,
  nearly the same, and not the missing friend's last words. In turn 90 it saved that Kit took the gauge pin back, and not where
  it went. The instructions already ask for small details (`smallDetailsContract`, #1007); the model does not always follow them.
- **Four were saved but not found** (q2, q16, q23, q30). The questions use other words, and other lines of the story are
  closer in meaning. For q2 the right line is 29th. The fact behind q23 names neither Dorin nor a lamp.

**Better saving alone would not help.** I added the 9 unsaved details to the saved stories as facts and built the prompts again: still
23 of 36 (one gained, one lost). The table above compares questions, not causes: details that get saved also come up again more
often. What holds them back is that the prompt lists at most 8 facts of each kind (`maxFactsInPrompt`), and these stories hold
about 145 that the player may know. Counting every such fact as sent, by lookup and not yet with built prompts:

| Of 36, detail in the prompt | Now | With every saved fact | And the 9 unsaved ones saved |
|---|---|---|---|
| Without the download | 18 | 28 | not counted |
| With the download | 23 | 29 | 36 |

All of them are about 6,600 to 7,700 tokens at turn 100. Whether the model uses a detail in so long a list is not known.

Files: `thoughts/shared/playtests/2027-01-02-1483-step1-*`; the stories are played by
`client/tool/playtest/story_states_playtest_test.dart`.

### 2. Do the replies get better? (about $0.18)

Whole replies from Qwen4 35B on the same 36 questions, 3 tries each (108 a version):

- without the download, as now;
- with the download, as now;
- with the download, the version that passed step 1.

If B passed only without the download, the third is B without it. And 20 ordinary actions, twice each, with and without the change (80 replies),
read with the version hidden.

| | To go on |
|---|---|
| Replies that name the right detail, against the same app without the change | at least 9 more of 108 |
| Replies that make a detail up | at most 2 more |
| Ordinary replies that drag in something old for no reason | at most 1 more of 40 |

This also gives the first figure for what the download does for the replies, which helps decide how strongly to
offer it.

### 3. Build it

**A:** `maxMeaningResults` to 8 and a limit of its own for those lines (400 tokens) in `memory_search.dart`, and the short
word fix. ADR-025 records the 2 lines, so it gets a note. How long a turn takes on a phone does not change: the same lines are
compared today.

**B, only if chosen:** a request of its own in `direct_turn_provider.dart`, next to the check decision and at the same time as it
where there is one, with a limit of 3 seconds. Late, failed or unreadable: the turn goes on with today's search, and
nothing is shown. Its usage is counted with the turn's.

### 4. Play it once, and finish (about $0.10)

One 100-turn campaign on Qwen4 35B with the change on, read by hand. The 36 questions once each on DeepSeek V4.1 Flash with
and without (72 replies), where it must name no fewer details, give or take 2. Then the full test suite for both builds, the
research note, the roadmap, and a pull request.

## Budget

| Step | What | Expected |
|---|---|---|
| 1 | 200 turns on Qwen4 35B, 76 small requests | $0.08 |
| 2 | 404 replies on Qwen4 35B | $0.18 |
| 4 | 100 turns on Qwen4 35B, 72 replies on DeepSeek V4.1 Flash | $0.10 |
| | Retries and a simulated player that writes more than before | $0.09 |
| | **Expected / cap** | **$0.45 / $0.60** |

From #1478: a 100-turn adventure cost $0.030 to $0.035 on Qwen4 35B and $0.078 on DeepSeek V4.1 Flash, and 60 Qwen
replies $0.026. I check the key's meter after each step, and stop at the cap. If step 1 fails, about $0.10 is spent.
DeepSeek runs outside its dear hours (weekdays 01:00 to 04:00 and 06:00 to 10:00 UTC).

## Tests for each criterion

| Criterion | Test |
|---|---|
| More details reach the prompt | Step 1; `memory_search_test`: up to 8 lines by meaning, within their own limit, none under the likeness floor |
| Better replies, none made up | Step 2 |
| Ordinary turns stay on course | Steps 2 and 4, read by hand |
| Cost and wait accepted | Steps 1 and 4, reported to the owner before merging |
| A failure changes nothing | No model on the device: today's prompt, apart from the short word fix. B: failed, late and unreadable replies |
| Hidden facts stay hidden | `memory_search_test`: a director-only fact that fits best is not a candidate |
| Wording approved | Only for B |

## Risks

- **Most players get nothing from A,** if most have not downloaded Memory enhancement. The download is offered on the home
  screen and under Tools already.
- **More old lines may tempt the model** to bring up the past. Step 2's ordinary turns are there for that.
- **Small models with a short context:** 300 more tokens may push out recent turns. The prompt's own fitting is tested with
  the added lines.
- **Small samples:** 36 questions on two stories. The marks are set above what one or two lucky hits would give.
