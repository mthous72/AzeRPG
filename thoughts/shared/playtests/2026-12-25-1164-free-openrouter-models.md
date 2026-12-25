# Can a free OpenRouter model play the first turn? (#1164)

Measured on 2026-12-25 with small direct requests to OpenRouter, **not story turns through the app**. Cost: nothing.

**Main result: none of them could be relied on that day.** So a "Free" choice on OpenRouter cannot honestly promise a working first turn, and the owner decided on 2026-12-25 not to add one: a player who wants to play for free is sent to Google AI Studio.

OpenRouter listed 11 free entries. Five could tell a story:

| Model | Result |
| --- | --- |
| `z-ai/glm-5.3:free` | 429 "temporarily rate-limited upstream", 3 of 3 tries |
| `google/gemma-4-26b-a4b-it:free` | the same, 3 of 3 |
| `google/gemma-4-31b-it:free` | the same, 3 of 3 |
| `recursive/flint-v1.1:free` | answers, but its reasoning cannot be turned off; see below |
| `openrouter/free` (picks a free model) | picked Flint each time; 1 of 3 gave text |

The three tries were 18 seconds apart. `recursive/flint-v1.1:free` in detail:

| Setting | Result |
| --- | --- |
| Reasoning off | 400, not allowed |
| 600 output tokens | no text, 3 of 3 |
| 16,000 output tokens, minimal or low reasoning | no answer in 100 seconds, 4 of 4 |
| 8,000 output tokens, reasoning capped at 1,000 | 1 of 2 replied, in 59 seconds; the other had no answer in 100 seconds |

## Limits of this check

- One afternoon, a few tries each. Free models were busy then; they may not be at another hour.
- Not tried with an account that has no credit.

## Suggested providers' default models

#1164 asks for a real story turn on each.

- **Google AI Studio** (`gemini-3-flash-preview`): done, see below.
- **OpenRouter** (`deepseek/deepseek-v4.1-flash-1214`, the owner's new default): done, in the [#1141 playtest](2026-12-25-1141-relationship-deepseek.md). Four full runs finished on a copy with a trial fix for the speaker-tag fault. Played again on this branch with main's own fix (#1182): the opening and the first five turns of that script, no turn failed, $0.0022. Turn 2 opened with a speaker tag, which used to fail.

### Google AI Studio

The [#1141 script](2026-12-24-1141-relationship.md) with a real key. That key also answered on Gemini 3.1 Pro, which is paid only, so its project probably has billing on. **These runs do not show that the free tier works, or how many turns it allows.**

| | Before | After |
| --- | --- | --- |
| Asked for | nothing | `reasoning_effort: minimal`, 4,096 tokens |
| Replies (with the opening) | 6 | 13 |
| Cut off in mid-sentence | 2 | 0 |
| Whole run, with start-up | 59 seconds | 47 seconds |

**Cause:** the model thinks before it writes, and that counts toward the output limit. The app never asked Google for light reasoning, as it does OpenRouter and the paid providers.

The lightest setting each listed model accepts, one request each: `minimal` stops the thinking on Gemini 3 Flash Preview, 3.1 and 3.5 Flash-Lite, 3.6 Flash and both Gemma 4 models. Gemini 3.8 Flash and Gemini 4 Hydrogen refuse `minimal` and take `low`. Gemma refuses `low`.

### A wrong Google key

Google was asked for its model list with a made-up key. It answers 400 "Please pass a valid API key", not 401, so the app now reads that as a rejected key.
