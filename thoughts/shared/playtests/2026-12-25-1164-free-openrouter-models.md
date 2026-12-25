# Can a free OpenRouter model play the first turn? (#1164)

Measured on 2026-12-25 with small direct requests to OpenRouter, **not story turns through the app**. Cost: nothing.

**Main result: none of them could be relied on that day.** So a "Free" choice on OpenRouter cannot honestly promise a working first turn, and #1164 does not add one until the owner decides what to offer.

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

#1164 asks for a real story turn on each. Neither has been run:

- **Google AI Studio** (`gemini-3-flash-preview`): needs a Google key.
- **OpenRouter** (Claude Haiku 5.5): the owner does not want Claude Haiku used in tests.

Google was asked for its model list with a made-up key. It answers 400 "Please pass a valid API key", not 401, so the app now reads that as a rejected key.
