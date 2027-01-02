# Issue #1481: a memory note beside the player's action

When the player calls on something from earlier, the app looks up the stored detail and puts it in a note right
after the action, such as "Ari owes Maren forty silver crowns". The owner's idea, tested by hand in #1478: the debt
question went from 0 to 10 right answers of 10. This plan has the app do it, at no added request.

Written from the branch of #1480 (main at `77855c92`) on 2027-01-01. Nothing is built yet. The figures under "What
a free check shows" come from a throwaway script on two 100-turn Qwen4 35B adventures, both saved with its output as
`thoughts/shared/playtests/2027-01-01-1481-*`.

**Status: stopped. Step 1 missed its bars ([results](#step-1-results)), and so did asking the model
([results](#1b-ask-the-model-what-the-player-is-after-added-2027-01-01-cap-010)). Steps 2 to 4 are not built, and
the playtest was not run. #1481 is closed as not planned; a wider search without a note is #1483.**

## What a free check shows

**1. Why the debt is missed.** The fact "Ari owes Maren forty silver crowns for harbour dues" is stored. The search
trims word endings so that forms of a word match, but leaves four-letter words alone: "owes" stays "owes" and never
meets "owe". That leaves one shared word, "Maren", and one common word is not enough. Trimming it put the fact first
in adventure 1. In adventure 2 the fact says "Maren *lent* Ari", which shares no word but the name, so it is still
missed.

**2. What the app would pick.** The best match for each of the six questions, in both adventures, with that fix:

| | Right detail first |
|---|---|
| Facts and older turns | 8 of 12 |
| Facts only | 7 of 12 |

The four misses: the debt and the gate password in adventure 2, each with a wrong line first, and Edrin's secret in
both, with no match. Edrin's secret is stored, but in other words than the question's.

**3. Other words still fail.** Of 14 tries with a question in other words, the search found the detail in none, though
some were in the prompt anyway. That is the known limit (#1012). The optional Memory enhancement download finds lines by meaning; it was not tried here.

**4. A note on every match would do harm.** On the adventures' ordinary turns (172), the search matched 2. But the
simulated player writes long actions. Cut to their first clause, 117 of the 172 matched something, such as an old
passage about a wrist for "I grab her wrist". So a match is not a reason for a note. The action must call on the past.

**5. Calling on the past can be told from the words.** A first list ("remember", "what I promised", "told me", "where
I hid") caught all six questions and 9 of the 172 ordinary turns. Some of those 9 are false, such as "Forget the
lantern question". The list was written with the questions in view, so its real score will be lower.

## The change

1. **Match short words.** "owes" and "owe", "dues" and "due". It helps the search as a whole, with or without a note.
2. **`callsOnPast(action)`**: true when the action remembers, or asks after something said, promised, owed, hidden or
   named earlier. Plain code. The player's own notes in parentheses are left out.
3. **Pick one line**: the best match among visible facts and older turns. Unlike the search's own list, it may be a
   fact the prompt already lists: without a note, at least 12 of the 27 answers that missed had the detail in the
   prompt.
4. **The note**, after the player's action and before the existing ones, for the owner to approve:

   > (Ari is calling on something from earlier. The story holds this: "Ari owes Maren forty silver crowns for harbour
   > dues." If that is what Ari means, state it exactly in the reply. If it is not, leave it out.)

   About 60 tokens, only on these turns. The last sentence is there for a wrong pick; it has not been tested.
5. **Show it** in the Last prompt view, as "Memory note".

## Decisions (change them in review)

1. **No match, no note.** Asking for the detail without giving it made the model invent an amount in 8 of 10.
2. **No new question to a model.** The check decision already names what an action is about, and could also say what
   it tries to recall. That costs output on every turn, and only some campaigns make that request. Kept in reserve if
   step 1 fails.
3. **One line, not three.** The search's list still carries up to three.
4. **A thought may stay unsaid.** "I go over in my head the word that opens the gate" got a reply that kept the word
   private in 10 of 10, even with the detail in the note. That is a fair reading of the action, so it is not a target.
5. **Not in a game master story, nor on an opening.** There is no player character who remembers.
6. **On for every model,** once Qwen4 35B passes and DeepSeek V4.1 Flash is no worse. No setting.

## Safety

- Visible facts and shown text only, by the search's existing filter. A hidden fact is never a candidate.
- Stored text may come from an imported card, and here it stands inside an instruction. It is cut to one line, at most
  300 characters, its brackets and double quotes are replaced, and it goes in the user message, never the system one.
- The search runs on the device. A failure in it gives no note and never fails the turn.

## Steps

### 1. Measure the pick (free)

Add `client/tool/measure/memory_note_test.dart`, which replays the two saved adventures. Write 24 new questions
about other details in them **before** looking at the word list again: 12 in the story's words, 12 in other words.

| On the saved adventures | Needed to go on |
|---|---|
| Right detail first, story's words | at least 9 of 12 |
| A wrong line in the note, all 24 | at most 3 |
| Notes on ordinary turns, as written | at most 5 of 172 |
| Notes on ordinary turns, first clause only | at most 10 of 172 |

Other words are reported, with and without the Memory enhancement model, and are not a bar. If a bar is missed, I
change the list or the cut-off once and measure on 12 further questions. If it still fails, I stop and report, with the
check decision as the other way.

#### Step 1 results

Run on 2027-01-01, no model requests. A separate agent that had seen neither the code nor the word list wrote 36 questions
from the stories alone: 24, and 12 kept unopened for a retry. I ran the first word list as it stood, changed it once, committed that,
and then opened the 12. Code: commit `85bdf650` (since taken out of the app). Files:
`thoughts/shared/playtests/2027-01-01-1481-*`.

The one change: a note is also due when the best line shares at least 5 words with the action and 40% of its weight.
It was fitted to the 24, so only the 12 test it.

| | Needed | First list, 24 questions | Changed, same 24 | Changed, 12 new |
|---|---|---|---|---|
| Right line first, story's words | 9 of 12 (5 of 6) | 8 of 12 | 8 of 12 | **3 of 6** |
| Right line in a note, story's words | - | 1 of 12 | 8 of 12 | 2 of 6 |
| Wrong line in a note, all | 3 of 24 (1 of 12) | 2 | 2 | **2** |
| Notes on ordinary turns | 5 of 172 | 0 | 0 | same turns |
| Notes on their first clause | 10 of 172 | 0 | 6 | same turns |

**Two causes.**

- **People do not say that they are remembering.** The list noticed 6 of the 24 questions and 1 of the 12. They ask
  outright, or simply act on the detail ("Time to get my tally-stick back").
- **They use other words.** The word search found the right line for none of the 18 questions in other words.

**Finding by meaning helps with the second.** The Memory enhancement model's exact file, run outside the app with the
app's candidates and a tokenizer written for this check, on all 36:

| Right line | Story's words (18) | Other words (18) |
|---|---|---|
| Words: first / in the 3 the prompt gets | 11 / 12 | 0 / 0 |
| Meaning: first / in the 2 the prompt gets | 12 / 13 | 9 / 10 |
| Either, in what the prompt would get | 15 | 10 |

So turning on the existing download would take these 36 from 12 to 25 in the prompt. The app's token limits were not
applied to the meaning lines, so the real figure may be a little lower. A line in the prompt is also not
always used in the reply.

It cannot say when a note is due: at a likeness of 0.65 it finds 11 right lines and 1 wrong, but 85 of the 172 ordinary
turns reach that too.

What was tried next is step 1b.

### 1b. Ask the model what the player is after (added 2027-01-01, cap $0.10)

**Result: missed its marks too. Nothing was built.** Qwen4 35B, $0.069 on the key's meter.

The model is asked whether the action needs a detail from earlier and, if so, what to look up. Two forms: one more
question in the check decision, the request a campaign with dice makes before each turn, and a small request of its
own, as a Story campaign makes none. The saved adventures are Story campaigns, so they were switched to dice to get the
first form. The wording was tuned twice on the 36 questions already seen. The marks and the wording were then
fixed, and 24 new questions and 24 ordinary actions by a separate agent were opened, with 42 ordinary turns not used before.

| On the unseen set | Needed | In the check decision | Its own request |
|---|---|---|---|
| Saw that a detail was needed | - | 10 of 24 | 21 of 24 |
| Right line first, story's words, no download | 9 of 12 | **2** | **4** |
| Right line first, other words, with the download | 7 of 12 | **0** | **2** |
| Wrong line in a note, without / with the download | 4 of 24 | **6 / 8** | **12 / 15** |
| Fired on ordinary actions | 4 of 66 | 2 | **18** |

- The first form is careful and misses most needs. On the 36 tuning questions it had seen 31, so those flattered it.
- The second sees the need but also fires on ordinary turns. Both often put a wrong line first.
- The added question changed whether a check was called for in 8 of 90 decisions, which may be ordinary variation: no
  decision was asked twice unchanged.

> **Corrected on 2027-01-02:** the table below counts only the lines a search found. Reading the whole prompt, the
> three rows are 13, 17 and 20 of 24, and over all 60 questions the download takes it from 31 to 47. See the
> [plan for #1483](issue-1483-wider-search.md).

**The download helps less than step 1 said.** On these 24 questions, details that would reach the prompt:

| | Story's words (12) | Other words (12) | All |
|---|---|---|---|
| Word search, as now | 9 | 1 | 10 |
| With the Memory enhancement download | 9 | 4 | 13 |
| Download, and a search for the small request's phrase too | 11 | 7 | 18 |

Over all 60 questions the download takes it from 22 to 38. The last row was not planned and was looked at after the
fact, so it is a lead and not a result. It gives no note: it only adds lines to what the prompt already lists, where a
wrong line is not presented as the answer. It would cost about $0.002 in 100 turns on Qwen4 35B, and one more short wait a turn.

Files: `thoughts/shared/playtests/2027-01-01-1481-step1b-*`.

### 2. Build it

`memory_search.dart` (word endings, the pick), a new `memory_note.dart` (when it is due, its text),
`device_turn_engine.dart` and `context.dart` (placing it), `last_prompt.dart` (showing it).

### 3. Playtest (paid, with the owner's approval)

From the same two saved adventures, the app's own note against none:

| Run | Replies |
|---|---|
| Qwen4 35B, the six questions of #1478 and six from step 1, 5 tries each, with and without | 240 |
| Qwen4 35B, a wrong line put in the note on purpose | 30 |
| Qwen4 35B, one new 100-turn adventure with the note on | 100 turns |
| DeepSeek V4.1 Flash, the six questions, 5 tries, with and without | 120 |

**Passes when, on Qwen4 35B:** at least 15 more of 120 replies name the detail; no more replies make one up; at most
3 of 30 state the wrong line as true; and no note in the new adventure pulls the story off course, read by hand.

**Budget: a cap of $0.50.** I expect about $0.25: 60 Qwen replies cost $0.03 in #1478 and a 100-turn adventure up to
$0.035; DeepSeek is the unsure part. The run stops at the cap.

### 4. Finish

Full test suite and both store variants, the research note, the roadmap, and a pull request for review.

## Tests for each criterion

| Criterion | Test |
|---|---|
| A stored detail gets a note | `memory_note_test`: the debt, promise and key; "owe" finds "owes" |
| No call on the past, or no match: no note | `memory_note_test`: "I grab her wrist", "Forget the lantern", an unknown topic |
| Hidden facts, hostile text | A director-only fact that matches best; a fact with line breaks, brackets, quotes or a heading |
| No added request, same cached start | Engine test: request count and first part equal with and without the note |
| Openings and game master stories | Engine test: no note |
| Last prompt view | `last_prompt_test`: shown as its own part |
| Search failure | Engine test: the turn completes without a note |

## Risks

- **A wrong detail stated as fact** is worse than none. Hence one line, the words "if that is what Ari means", and the
  test with a wrong line.
- **Stale details.** A debt since paid may still be stored as owed. Newer lines win only on a tie, so step 1 includes two
  details that changed during the story.
- **English only,** like the search's word endings and stop words. Other languages get no note, as today.
- **Small sample:** two adventures of one story, and one new one.
