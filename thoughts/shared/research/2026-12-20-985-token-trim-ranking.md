# Token use and memory on long campaigns (#985)

A measurement ticket: nothing the app sends changed, except a memory breakdown on the Last prompt screen (#987). Evidence: a free replay to 200 turns (`thoughts/shared/playtests/2026-12-20-985-token-usage.md`, from `client/tool/measure/token_usage_test.dart`), and 300-turn real runs with a simulated player on Haiku 5.5, Qwen4 35B-A3B and DeepSeek Pro latest (`2026-12-19-long-run-985-long-*.md`).

## Summary

- The prompt stops growing after about turn 25 (about 6.7k tokens by the engine's estimate, flat to turn 300). Every layer is capped.
- A turn is 93% prompt, so savings come from the prompt or from how often it is sent.
- **Biggest saving: extra requests.** Haiku sends 1.26 story requests per turn and Qwen 1.38; DeepSeek sends 1.0. That adds 21% and 28% to their story prompt tokens (about 2.5-3k per turn). Cause not yet traced.
- **Memory is lost early, not wasted.** Memory (facts plus recap) is about 30% of the prompt, and 4 of 13 visible planted details left the prompt between turns 15 and 36, mostly pushed out of full 8-entry lists. At turn 300, 3-4 of 6 probes were missing on every model. Do not trim memory.
- The cache already reads 28-34% of prompt tokens; the identical prefix is 36% of the prompt.
- The engine's 4-characters-per-token estimate matches DeepSeek, and undercounts Qwen by 18% and Haiku by 39%.

## Totals (300 turns)

| Model | Sent | Received | Requests (resent) | Cost | Prompt per story request |
|---|---|---|---|---|---|
| Haiku 5.5 | 3,742,023 | 147,929 | 417 (3) | $0.33 | 9,342 |
| Qwen4 35B-A3B | 3,470,748 | 294,370 | 452 (20) | $0.23 | 7,936 |
| DeepSeek Pro latest | 2,159,731 | 117,304 | 337 (0) | $1.92 | 6,745 |

The 40-turn runs cost $0.03-$0.25 each (Haiku 463k tokens, Qwen 495k, DeepSeek 272k). Simulator calls are not counted. DeepSeek sent fewer tokens only because it made fewer requests; it costs about 5.7x Haiku per run because of its price.

## Where the prompt goes (turn 200, engine estimate)

Engine instructions 2,191 (33%), recent turns 1,710 (26%), recap 1,083 (16%), scene facts and places 910 (14%), `this turn` 444 (7%), other system layers 220 (3%), campaign/character/text 109 (2%). Memory is about 1,993 tokens: pinned 58, memories 138, relationships 73, world facts 117, recap 1,083.

Replies (3%) and story summaries (5%) are not worth work. Settings the player turns on add tokens (D&D style +302, NPC rules +158, Explicit +76 to +170, content limits +65) and are left alone.

## Memory loss (replay, every turn to turn 200)

Each planted detail is looked for in the next prompt after every turn. From turn 41 each turn adds a memory, and every other turn a world fact, so the caps have to choose.

| Detail | Left the prompt | Why |
|---|---|---|
| clerk-name (world fact, turn 1) | after turn 14 | World-facts list full (8 of 8) |
| maren-debt, hidden-key (memories, turn 5) | after turns 18 and 21 | Memories list full (8 of 8) |
| silver-gate, cora-route (places) | after turns 24 and 36 | Places list held 12 of 40, so not the cap; cause not traced |
| first-storm, maren-arrives (events) | recent turns, then recap, then gone | Not facts; each recap rewrite can drop one |
| gate-password, edrin-trust | never | Kept to turn 200 |
| ari-promise, edrin-secret (pinned) | never | 6 pin slots, always sent |

- Capped lists forget fast: a detail 14-21 turns old is gone after about 10 new facts.
- Nothing is deleted. Every detail was still stored at turn 200; the prompt builder stops sending it.
- Details return only when the story names them again (brann-oath and lighthouse-fire come and go).
- Real runs: at turn 300 no probe answer was in the prompt on any model. Correct answers were "recalled without the prompt" (guessable). Context misses: Haiku 3 of 6, Qwen 4, DeepSeek 4. Two details never became facts on Qwen and DeepSeek.

## Ranked candidates

Ranked by tokens saved per turn, then memory risk. Prompt wording and message order are reviewed by the player, never merged on test results alone.

| # | Candidate | Saves per turn | Memory risk | Issue |
|---|---|---|---|---|
| 1 | Remove avoidable extra requests (Haiku, Qwen) | about 2.5-3k | None | #988 |
| 2 | Order layers for a longer cacheable prefix (36% to about 55%) | Cost, about 1.2k more cached | None | #989 |
| 3 | History budget 3000 to 1500 | about 1.3k (19%); replay shows no probe loss, continuity untested | Low | #990 |
| 4 | Trim the 2,191-token engine instructions | up to a few hundred, unmeasured | None | #991 |
| 5 | Lower the places cap | about 100-150 | Low-medium | #993 |

Memory changes are not trims and cost tokens: larger lists (about 20 tokens a slot), ranking by importance, an overflow note, a recap that keeps named details (#992). Longer probes (100/200/300 turns) are #994 and should exist before any memory change is judged.

## Caveats

- One run per model; requests per turn vary, so 1.26-1.38 is a mean.
- Replay narration and recap are scripted, and the filler facts share one importance, so the replay says when a detail leaves, not which ranking rule chose it.
- Probe verdicts use keyword matching, so recall figures are soft.
- Qwen's run was the least clean (20 resends, one unreadable reply). The simulator fell back to a scripted action on 38-63 turns per run.
- Raw token totals are not comparable across models (different tokenizers, different request counts).
