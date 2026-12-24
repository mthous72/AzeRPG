# #1162: a profile for Qwen4 35B A3B

All runs on 2026-12-24 through OpenRouter, light reasoning and temperature 0.7 unless said. Player: simulated. Reports: `thoughts/shared/playtests/2026-12-24-long-run-1162-*.md`.

## The cause

The baseline confirms the hypothesis: the reply format, asked for in words only, causes both the failed turns and the extra requests. Of the baseline's 36 failed attempts, 33 were JSON that does not decode (mostly an unescaped quote mark in dialogue) and 2 never closed. Its 19 follow-up requests were for replies that came as prose. The failures were spread over seven hosts, so no one host is to blame.

## 300 turns, before and after

One run each, with the same script and max output 4096.

| | Before | With the profile |
|---|---|---|
| Attempts that failed | 36 of 371 (9.7%) | 0 of 335 |
| Story and follow-up requests | 390 for 335 turns and questions (1.16) | 345 for 335 (1.03) |
| Stories cut at a quote mark and asked for again | - | 10 of 345 (2.9%) |
| Recalled at turn 100 / 200 / 300 | 9/10, 6/12, 6/12 | 9/10, 9/12, 7/12 |
| Prompt read from cache | 22% | 26% |
| Quoted lines with a speaker tag | 88% | 80% |
| Replies with a stray Chinese word | 0 | 2 |
| Cost | $0.151 | $0.182 or a little more (10 requests reported none) |

The profile's run cost about 20% more although it sent fewer requests: the session ID kept it on hosts that charge more. It is still about $0.0006 a turn.

## The same prompts, with and without

Whole games drift: a habit in the history, such as leaving a second line untagged, feeds itself. So 110 story prompts taken from the playtests were each sent once with every setting.

| Setting | Not a whole JSON reply | Quoted lines tagged | 5-word phrases repeated from the prompt | Proposals |
|---|---|---|---|---|
| As before | 31 of 110 (prose included) | 90% | 0.52% | 2.6 |
| Schema | 0 | 88% | 0.32% | 2.6 |
| Schema, top_p 0.8, top_k 20 | 0 | 91% | 0.60% | 2.6 |
| ... and presence penalty 0.5 | 1 | 90% | 0.35% | 2.8 |
| ... and presence penalty 1.5 | 0 | 90% | 0.44% | 2.3 |

- **Schema: kept.** Speaker tags are no worse on the same prompts; the lower share in the long run looks like drift, but one run cannot prove it.
- **top_p and top_k: left out.** They gained nothing, and repeated slightly more (+0.29 points, 95% interval 0.02 to 0.56).
- **Presence penalty: left out.** Neither value showed a gain, and 1.5 wrote fewer proposals. These counts cannot judge prose: read [the samples](../../thoughts/shared/playtests/2026-12-24-1162-sampler-samples.md).
- Text still streams: the first arrives after 0.4 s with or without the schema (24 prompts each), in about 30 pieces.
- 16 hosts were tried with the schema, and none refused it.

## What the schema costs

An unescaped quote mark used to make the reply unreadable. With a schema it legally ends the narration instead, just as a character is about to speak, and the model may then send blanks up to the output limit. The first schema runs hid this: no reply "failed", but about 2.5% were cut. The app now sees a narration that ends on a speaker tag with no line, stops reading, discards the text and asks again, at most twice. The player sees the text restart. The long run above allowed one more try, not two; no turn in it needed a second. A cut before a quote with no tag is not detected.

Once in about 770 replies the proposals ran on inside the narration. That reply is now unreadable (`proposals_in_narration`).

## When the model reasons

40 prompts for each of the first three rows, 80 for the last two.

| Setting | Cut off at the limit |
|---|---|
| As before: the model's own effort, 2048 | 37 of 40 |
| The model's own effort, 4096 | 15 of 40 |
| `low`, schema, 4096 | 2 of 40 |
| `low`, schema, 4096 | 3 of 80 |
| `low`, schema, 8192 | 0 of 80 |

So the default is 8192 when the campaign lets the model reason. In a 60-turn game with it, no attempt failed, but 7 stories were cut at a quote mark, and 2 turns were cut twice and kept short; the second extra try was added after that game and has not been played in one.

## History budget: stays at 1500

100 turns each.

| Budget, most turns | Recalled at turn 100 | Prompt at turn 100 |
|---|---|---|
| 1500, 8 | 8 of 10 | 6332 |
| 3000, 16 | 10 of 10 | 7752 |
| 6000, 24 | 6 of 10 | 10806 |

Sending the 1500 and 3000 games' question prompts eight times each gave 73 of 88 and 70 of 88, so the difference between those two is chance. At 1500 every detail was already in the prompt: the misses are the model's. This measures recall only, not how well a scene holds together.

## Limits

One long run for each side, one simulated player and one campaign. Hosts and their prices change.
