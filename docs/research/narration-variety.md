# Repetitive, derivative narration

Research, 2026-12-24. The goal, from the owner: story replies that read more like a fantasy campaign
and are less repetitive or derivative. The first part was written before any code, from saved
play-test replies. Option 1 has since been built and played: see [Results](#results).

## Recommendation

Fix this in the app first, not with a small model of our own. Have the engine **choose something less
obvious before the narration, and tell the model what it has just overused**. Then compare with the
transcripts below.

## Measured

`thoughts/shared/playtests/2026-12-17-npc-agency-*-raw.md`: 15 openings and 30 replies per model,
all from one premise. Three prompt setups are pooled. Counts are keyword matches.

| | Haiku 5.5 (the default) | Qwen4 35B |
| --- | --- | --- |
| Opening starts "The wind off the ..." | **14 of 15** | 6 of 15 |
| Opening has "smells of salt and coal smoke" | 8 of 15 | 0 |
| Reply mentions eyes or gaze | 20 of 30 | 16 of 30 |
| Reply mentions a hand, finger, thumb or knuckle | 26 of 30 | 21 of 30 |
| Reply has a low voice or "quietly" | 11 of 30 | 10 of 30 |

The contract already says "Avoid stock bodily tags" and "Do not repeat details already described".
One premise and short runs: this shows sameness between playthroughs, not over a long campaign.

## Causes

| Possible cause | Why, and why that | Verdict |
| --- | --- | --- |
| **The model takes its likeliest idea** | Tuning favours typical text, and **nothing in the default turn makes it consider another** | **Root cause.** Two different models do it |
| It copies its own recent replies | Up to 8 recent turns are quoted, and nothing marks what is overused | Likely adds to it in long play; not measured |
| Rules only say what to avoid, in general terms | The engine does not check whether they were followed | Contributes: the counts above are with such rules |
| Temperature 0.7 | A safe default from the old backend; the native Anthropic client sends none | Minor: it varies words more than ideas |
| Thin premise and cards | The model fills gaps with stock fantasy | Contributes; players control it |
| Model too small | - | Not the cause: a 2B model would be weaker |

## Options

1. **A variety step in the engine (chosen).** Works with every provider.
   - *Draw, then narrate.* Ask for several possible openings or developments with weights, and let
     the engine draw one. #835 does this for NPC actions, but it is off by default and never had a
     full play-test. Asking for several answers with probabilities raised creative-writing diversity
     1.6 to 2.1 times in [Verbalized Sampling](https://arxiv.org/abs/2510.01171).
   - *Overused list.* Count repeated phrases, first words, gestures and endings in recent replies,
     in code, and put a short list in `[this turn]`. Risk: naming a phrase can also prompt it.
2. **A different narrator model.** Cheap to test with the same harness.
3. **Fine-tune.** Only if 1 and 2 fall short, and on a larger open model (roughly 27B and up), not a
   2 GB one. [Antislop](https://arxiv.org/abs/2510.15061) reports tuning away over 90% of a model's
   overused phrases.

#834 dealt random starting points from a fixed list and **found no benefit**, so option 1 must draw
from ideas made for the scene, not from another fixed list.

FIREBALL and CRD3 do not help much here: short combat chat and transcribed table talk, not prose.

## Built

- **NPC actions (#835)** was on by default for the playtest, and has been removed because of what it
  found.
- **Narration variety** is new and on by default, with or without Advanced features. The switch is
  shown only with Advanced features.
  - *Opening draw.* One extra request asks for five openings and the engine draws one, each equally
    likely. It is skipped when a card greeting or the player's own opening hook is used. If it
    fails, the story opens as before.
  - *Wording note.* Code counts what the last replies overused. The note goes last in the prompt.
    It makes no request.

## Results

2026-12-24, `client/tool/playtest/narration_variety_playtest_test.dart`. A judge from another vendor
(Gemini 3.8 Flash) read pairs blind, in both orders; a "win" is a pair where both orders lean the
same way. It is one model's taste, not a person's. Pairs to read yourself:
`thoughts/shared/playtests/2026-12-24-narration-variety-samples.md`.

### Openings: far less alike, but a looser fit to the premise

One premise opened 20 times.

| | Haiku 5.5 off | Haiku on | Qwen4 35B off | Qwen on |
| --- | --- | --- | --- | --- |
| Starts "The wind off ..." | **18** | **0** | **12** | **0** |
| First sentence has weather or a smell | 20 | 4 | 17 | 5 |
| Three-word runs shared by two openings | 10.2% | 1.1% | 3.2% | 0.8% |

Judged one against one, on against off: hooks more, Haiku 13-4 and Qwen 6-10; **fits the premise
better, 2-11 and 4-9**; overall 10-8 and 4-11. Some drawn openings bend a stated fact, such as a
sealed letter whose seal is broken. Tying the request to the premise helped only slightly. A judge
of single openings cannot see that the old ones are all the same.

### Later replies: the named habit goes, overall sameness stays

12 player lines, three premises, 12 to 15 stories an arm. Played with narration variety's earlier
opening request, before it was tied more closely to the premise.

| When a habit was due to be named, the next reply still had it | Haiku off | Haiku on | Qwen off | Qwen on |
| --- | --- | --- | --- | --- |
| Stock gesture | 64% | 19% | 70% | 5% |
| Same first word | 72% | 58% | 33% | 7% |
| Ends on a spoken line | 46% | 25% | 58% | 33% |

- Placed in `[this turn]`, the note did nothing on Haiku (65% for gestures). Moved to the end of the
  prompt, it worked.
- **Overall sameness barely moved**: stock gesture words 1.9 to 1.8 per 100 on Haiku, reused
  four-word runs 2.4% to 2.3%. One habit is swapped for another. Replies got about 10% shorter.
- Judged on against off, whole stories: repeats less, Haiku 4-3 and Qwen 7-4; overall 3-8 and 4-3.
  None of these is a clear difference.

### The NPC action draw made stories worse

| Judged against both switches off | Follows the player better | Overall |
| --- | --- | --- |
| Haiku, NPC actions alone | **1-10** | **1-9** |
| Haiku, both | 3-5 | 3-4 |
| Qwen, both | **1-10** | **1-8** |

The candidate actions are partly made to ignore the player (at least two of them must), and the
winner is drawn without regard to what the player just said. So an NPC who was asked a question may
walk off or repeat it. It also adds about 3 seconds to each turn and raises its cost by about 60%.

**The fix.** An NPC the player named, or spoke to when alone with them, got no draw and just
responded. Replayed the same day, 20 pairs a model, NPC actions alone against off:

| | Repeats less | Follows the player better | Overall |
| --- | --- | --- | --- |
| Haiku | 11-4 | 5-9 | 5-10 |
| Qwen | 6-8 | 8-9 | 8-10 |

That looked as if the clear harm was gone. The next replay says otherwise for Haiku. Half the turns
made no extra request.

**Dropping the rule that two candidates ignore the player.** Tried the same day on top of the fix,
20 or 21 pairs a comparison, and **not kept**:

| | Repeats less | Follows the player better | Overall |
| --- | --- | --- | --- |
| Haiku, no rule against off | 4-8 | **1-10** | 3-10 |
| Qwen, no rule against off | **3-12** | 5-8 | 4-8 |
| Haiku, no rule against with rule | 7-5 | 8-5 | 9-6 |
| Qwen, no rule against with rule | 6-10 | 6-7 | 6-7 |

Without the rule the draw is no better than with it, and still loses to no draw. So that rule was
not the cause. Over both replays Haiku with the draw follows the player worse, 6-19. What the
versions share is that the action is fixed before the reply is written, which may be the cause; that
is not tested.

### Refrains, full names and the player's words said back (#1241)

A real story on DeepSeek flash kept returning to two-word refrains and quoting the player; the
check then counted only runs of four words or more and named nothing in it. #1241 adds refrains of
two or three words, a full name said aloud, and the player's words said back.

Played 2026-12-26 on `~deepseek/deepseek-flash-latest` with
`client/tool/playtest/refrain_playtest_test.dart`: three stories in which the player speaks, an
opening and 12 lines each, 6 runs a story, from `main` and from the #1241 branch (216 replies to a
player line each; about $0.10 a version). Counted by `refrain_report.py`.

| | main | #1241 |
| --- | --- | --- |
| Replies that say the player's words back | 65% | 51% |
| The same, on turns where the note about it was due | 71% (104 of 146) | 43% (58 of 135) |
| A refrain that was due to be named is still in the next reply | 23% (78 of 344) | 7% (21 of 298) |
| The premise's own span of years, when due to be named | 29% (23 of 80) | 2% (1 of 62) |
| Refrains a story (in 3 or more of its 13 replies) | 8.7 | 6.3 |
| Words a reply | 170 | 170 |

- **A named refrain goes.** It comes back once it has left the last eight replies: a story still
  says its premise's span of years in about as many replies overall (67 against 57).
- **Saying the player's words back falls by about a third where the note is sent, and stays
  common.** Nearly all of it is a short spoken line made of the player's words.
- The player's full name was not said aloud in either version (0 and 1 reply), so that part is
  untested.
- No reply mentioned the note. Reply length did not change.
- One model, one run of each version, scripted lines: the size of each difference is rough.

**A standing rule after the player's action.** 43% was not good enough for the owner, who asked for
a cleaner directive. `echoDirective` (`narration_style.dart`) is now sent on every turn of a story
with a player, straight after "Player action: …" and before the wording note; about 60 tokens.
Played the same day, same stories and model:

| Replies that say the player's words back | All 216 | Lines 5 to 12 |
| --- | --- | --- |
| main | 65% (141) | 69% |
| The note alone (above) | 51% (111) | 47% |
| The rule and the note | **13% (28)** | 13% |
| The rule alone | 19% (41) | 20% |

- The rule does most of it. With the note as well it was a little lower (28 against 41 replies),
  which one run of each cannot tell from chance; both are kept.
- Reply length (171 words) and spoken lines a reply (3.9 against 3.8) did not change, and no reply
  mentioned the rule. Refrains a story: 6.9.
- Not tried: other wordings of the rule, other models, and a player who asks about a named thing,
  where a character has to use the player's word to answer.

### Stock names (#1442)

2026-12-30, `client/tool/playtest/stock_names_playtest_test.dart`. Models give new people the same
few names. `stock_names.dart` lists 34 of them. Drafts are asked for without them, and any that
comes back is swapped in code. Narration gets a note after the player's action, about 200 tokens.
Results that hold a listed name their request did not:

| | Qwen4 35B before | after | DeepSeek V4.1 Flash before | after |
| --- | --- | --- | --- | --- |
| Outlines | 9 of 10 | 0 of 10 | 9 of 10 | 0 of 10 |
| Characters | 26 of 60 | 0 of 60 | 31 of 58 | 0 of 59 |
| Narration that needs a new name | 33 of 120 | 2 of 120 | 18 of 120 | 0 of 119 |
| Openings | not played | 0 of 30 | not played | 0 of 30 |
| Campaign fill | 0 of 20 | 0 of 20 | 0 of 20 | 0 of 20 |

- Naming the names did not prompt them. Two earlier runs of the finished note gave 1 of 120 and 1
  of 120 on Qwen, and 0 of 119 and 1 of 119 on DeepSeek.
- Near copies, such as "Vael", did not become more common. Reply length did not change, and no
  reply mentioned the note.
- The speaker tag instructions had used "Mara" as their example on every turn. They name nobody now.
- Not tried: other models, and long play, where a name that slips through stays in the story.

## Next

1. Done: NPC actions was removed, as three versions were played and none beat having no draw.
2. Read the samples. If the opening's fit bothers a reader, have the engine drop ideas that bend the
   premise.
3. If later replies still feel stock, try a different narrator model before any fine-tuning: wording
   notes have reached their limit here.
