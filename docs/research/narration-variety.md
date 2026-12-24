# Repetitive, derivative narration

Research, 2026-12-24. The goal, from the owner: story replies that read more like a fantasy campaign
and are less repetitive or derivative. No code was changed and no model was called: the counts are
from saved play-test replies.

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

## Test

Same premise, 15 openings, then 20-turn runs over three different fantasy premises, on the default
model and one other. Arms: current, draw, overused list, both. Compare the counts above, phrases
shared between replies, delay and cost, and have a person read them blind.
