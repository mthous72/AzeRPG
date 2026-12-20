# Where to trim token use on long campaigns (#985): measurements and ranked candidates

Issue: #985, "Find where to trim token use on long campaigns without losing memory". This is a measurement ticket. Nothing in the app's behaviour changed except a new memory breakdown on the Last prompt screen (PR #987, merged). Memory probes are untouched.

## 1. Summary

- Prompts do not grow past turn 25. Every layer is capped. The prompt is about 6.7k tokens (engine estimate) from turn 50 to turn 300.
- A turn is 93% prompt by the engine's count, so the only places worth trimming are in the prompt, or in how often it is sent.
- **The biggest saving is not a trim.** Haiku and Qwen send 1.26 and 1.38 story requests per turn. DeepSeek sends 1.0. The extra requests add about 21% (Haiku) and 28% (Qwen) to their story prompt tokens, roughly 2.5-3k tokens per turn. The cause is not traced yet.
- Memory (facts plus recap) is about 30% of the prompt (about 2.0k tokens). **Do not trim it.** By turn 300, 3-4 of 6 planted details were missing from the prompt in every run. Memory is already too thin at that point, not too fat.
- **Memory is lost early, by the list caps, not late.** A per-turn replay (section 4.12) shows 4 of the 13 player-visible planted details leave the prompt between turn 15 and turn 36. Three of them are pushed out of a capped list (8 memories or 8 world facts) after about 10 new facts, and one place falls out of the places list at turn 24. Pinned facts and the relationships list kept theirs. Details come back only when the story names them again.
- The provider cache covered 28-34% of prompt tokens, which is about what the layout allows (the identical prefix is 36% of the prompt).
- The engine's 4-characters-per-token estimate is accurate for DeepSeek and low for Haiku (+39%) and Qwen (+18%) in the real runs.

## 2. What was measured, and how

| Measurement | Where | Cost |
|---|---|---|
| Deterministic replay of the 40-turn fixture, extended to 200 turns: layer sizes, history budget sweep, setting costs, cacheable prefix | `thoughts/shared/playtests/2026-12-20-985-token-usage.md` (written by `client/tool/measure/token_usage_test.dart`) | Free, no model |
| 40-turn real-model runs, scripted inputs, six recall questions | `2026-12-19-recall-985-tokens-*.md` | $0.03-$0.25 each |
| 300-turn real-model runs with a simulated player (Haiku 5.5 writes each action from the story so far), six recall questions at the end | `2026-12-19-long-run-985-long-*.md` | $0.23-$1.92 each |

Models, as OpenRouter ids: `anthropic/claude-haiku-5.5`, `qwen/qwen4-35b-a3b` (the 35B-A3B the earlier playtests used; the request said "Qwen4 32B"), `~deepseek/deepseek-pro-latest`.

The first 200-turn attempt repeated the same inputs, which gives unrealistic results, so those reports were stopped and moved to `thoughts/shared/playtests/old/`. The 300-turn runs use the simulator. The simulator's own calls (Haiku, small) are not in the totals. It wrote 248 (Haiku run), 232 (Qwen run) and 257 (DeepSeek run) actions from the story; the rest used a scripted input after it failed (mostly "reply cut off at the output token limit").

Token figures in sections 3-5 are the providers' own usage reports unless marked "engine estimate" (4 characters per token).

## 3. Totals: tokens sent and received

"Sent" is prompt tokens, "received" is completion tokens. Both include story summary calls and the six questions.

**300-turn runs**

| Model | Sent | Received | Total | Requests (resent) | Cost |
|---|---|---|---|---|---|
| Haiku 5.5 | 3,742,023 | 147,929 | 3,889,952 | 417 (3) | $0.3347 |
| Qwen4 35B-A3B | 3,470,748 | 294,370 | 3,765,118 | 452 (20) | $0.2349 |
| DeepSeek Pro latest | 2,159,731 | 117,304 | 2,277,035 | 337 (0) | $1.9193 |

**40-turn runs**

| Model | Sent | Received | Total | Requests | Cost |
|---|---|---|---|---|---|
| Haiku 5.5 | 444,262 | 18,797 | 463,059 | 59 | $0.0379 |
| Qwen4 35B-A3B | 455,502 | 39,846 | 495,348 | 65 (2 retried) | $0.0324 |
| DeepSeek Pro latest | 255,735 | 16,370 | 272,105 | 48 | $0.2541 |

**Per turn, 300-turn runs (totals divided by 300)**

| Model | Sent per turn | Received per turn | Cost per turn | Story requests (turns + opening) | Story requests per turn | Mean prompt per story request |
|---|---|---|---|---|---|---|
| Haiku 5.5 | 12,473 | 493 | $0.0011 | 379 | 1.26 | 9,342 |
| Qwen4 35B-A3B | 11,569 | 981 | $0.0008 | 414 | 1.38 | 7,936 |
| DeepSeek Pro latest | 7,199 | 391 | $0.0064 | 301 | 1.00 | 6,745 |

Story summary requests: 29 per run (one every 10 turns). Their share is small: Haiku 120,810 sent and 32,020 received ($0.0278); Qwen 115,607 and 23,476 ($0.0134); DeepSeek 84,120 and 12,390 ($0.1109).

## 4. Findings

### 4.1 Prompt size is flat; the caps work
In the replay the engine-estimated prompt is 5.9k at turn 10, 6.9k at turn 25, and 6.7k at turns 50, 100 and 200. No layer grew more than 10% between turn 100 and 200. In the real runs the per-request prompt also stays flat (DeepSeek 6.3k at turn 25, 6.6k at 50, 6.6k at 100, 7.0k at 200, 6.9k at 300). The growth in tokens over a campaign is therefore linear in turns, not worse.

### 4.2 Where the engine-estimated tokens go (turn 200)

| Layer | Tokens | Share |
|---|---|---|
| System: engine instructions | 2,191 | 33% |
| User: Recent turns (history) | 1,710 | 26% |
| User: Story so far (recap) | 1,083 | 16% |
| User: scene (cast, facts, places) | 910 | 14% |
| System: this turn | 444 | 7% |
| System: sx5, rules, safety | 220 | 3% |
| User: campaign, character, text | 109 | 2% |
| **Total** | **6,703** | |

### 4.3 Memory is about 30% of the prompt

| Part | Tokens at T200 |
|---|---|
| Pinned facts | 58 |
| Memories | 138 |
| Relationships | 73 |
| World facts | 117 |
| Recap (Story so far) | 1,083 |
| **Memory total** | **about 1,993 (30%)** |

Facts level off at about 400 tokens by turn 25 and the recap at about 1.1k by turn 25. Places (295 tokens) and the cast (218) sit in the scene layer but are not counted as memory. The Last prompt screen now shows this split.

### 4.4 Memory is lost, not wasted
All three 300-turn runs show "In prompt: no" for all six planted details when the question was asked. Some were still answered because the model guessed or inferred them.

| Detail | Haiku | Qwen | DeepSeek |
|---|---|---|---|
| gate-password | context miss | context miss | recalled without the prompt |
| maren-debt | recalled without the prompt | recalled without the prompt | context miss |
| clerk-name | recalled without the prompt | context miss | context miss |
| ari-promise | recalled without the prompt | recalled without the prompt | context miss |
| edrin-secret | context miss | context miss | context miss |
| hidden-key | context miss | context miss | recalled without the prompt |

Context misses: Haiku 3 of 6, Qwen 4 of 6, DeepSeek 4 of 6. Not one detail was a "recalled" (in the prompt and in the answer). Details that were kept as facts were still absent from the prompt at question time, so the selection of what goes in (caps of 6 pinned and 8 per kind, relevance to the current scene) is what drops them. Qwen's edrin-secret question also had to be retried because the reply could not be read.

The keyword check is soft: many "recalled without the prompt" answers may be guessable words, so these verdicts show the failure more reliably than they show success.

### 4.12 Where memory is lost (replay, every turn to turn 200)
The memory-loss check looks for each planted detail in the next prompt after every turn, to turn 200 (`client/tool/measure/token_usage_test.dart`, section 8 of the replay report). From turn 41 each turn adds a new memory, and every other turn a new world fact, so the lists fill as they do when a model keeps proposing facts. Narration is scripted, so the recap and the recent turns are the scripted ones.

| Detail | Kind | Planted | Left the prompt | Why |
|---|---|---|---|---|
| clerk-name | world fact | turn 1 | after turn 14 | The world-facts list was full (8 of 8) |
| maren-debt | memory | turn 5 | after turn 18 | The memories list was full (8 of 8) |
| hidden-key | memory | turn 5 | after turn 21 | The memories list was full (8 of 8) |
| silver-gate | place | turn 2 | after turn 24 | Places list held 12 of 40, so it is not the cap; it is the engine's choice of places |
| cora-route | place | turn 9 | after turn 36 | Same as silver-gate |
| first-storm | event | turn 1 | after turn 171 (and earlier gaps) | Not a fact: it is in the recent turns, then the recap, then gone |
| maren-arrives | event | turn 3 | after turn 174 (and earlier gaps) | Same as first-storm |
| gate-password, edrin-trust | world fact, relationship | turns 3 and 4 | never | Kept to turn 200 |
| ari-promise, edrin-secret | memory (pinned) | turns 2 and 4 | never | Pinned facts (6 slots) are always sent |
| brann-oath, lighthouse-fire | memory, world fact | turns 8 and 6 | in and out | Back only when the scripted story names them again |
| 3 director-only details | hidden | turns 0 and 7 | never | Always in the director's layer |

What this shows:
- **A capped list forgets fast.** Memories and world facts hold 8 each. The three details lost to a full list were 14-21 turns old, after only about 10 new facts. Every detail in those lists is equal until the list is full, and then the oldest or lowest-ranked is dropped.
- **Pinning works.** Both pinned details were never lost. Only 6 pin slots exist, so it cannot be the fix for everything.
- **Selection is partly by relevance.** Brann's oath and the lighthouse fire leave and return in cycles, when the scripted story mentions them again. This is the replay's scripted turns repeating; in play it means a detail is found again only when the story names it, which is how the real runs lost details nobody mentioned for 300 turns.
- **The recap is the weak safety net.** Events live in the recent turns, then the recap, then nowhere. Each ten-turn rewrite can drop one. In the replay the recap is scripted, so the real recap will keep different things; the real runs found no planted detail in the prompt at turn 300.
- **Places are lost with room to spare.** The places list held 12 of 40 when `silver-gate` and `cora-route` left, so something other than the cap decides which places are sent. Not yet traced.
- **Never lost from the store.** Every detail was still stored at turn 200. Nothing is deleted; the prompt builder just stops sending it.

Limits of this check: the filler facts are mine and every one has the same importance, so a real campaign's ranking would differ; the replay cannot say how good a model's recap is; and it can say when a detail leaves, but not yet which ranking rule chose between two facts. The real-model long run can only report the state at turn 300.

### 4.5 Haiku and Qwen send extra requests per turn
Mean story requests per turn: Haiku 1.26, Qwen 1.38, DeepSeek 1.00. In individual rows the mean of five turns reaches 1.4 (Haiku turn 100) and 1.6 (Qwen turns 10 and 300). Extra requests add about 79 requests (Haiku) and 114 (Qwen) over 300 turns, which is about 0.74M tokens (21% of Haiku's story prompt) and 0.91M (28% of Qwen's). Only 3 (Haiku) and 20 (Qwen) requests were resent after a failure, so most extra requests are re-asks by the engine. I have not traced which code path asks again and why; it needs a per-purpose request log. This is where the largest saving sits, and it needs no prompt text change.

### 4.6 The engine's token estimate is off for two of three models

| Model | Engine estimate per request | Real per request (mean) | Difference |
|---|---|---|---|
| DeepSeek | about 6.7k | 6.7k | about 0% |
| Qwen | about 6.7k | 7.9k | +18% |
| Haiku | about 6.7k | 9.3k | +39% |

The 4-characters-per-token rule is a fair proxy for DeepSeek and undercounts for Haiku and Qwen. Budgets and caps in the engine (history 3000, summaries) are therefore tighter in real tokens for those two than they look. If the history budget is ever tuned by tokens, tune it per provider or measure it by characters.

### 4.7 Cost is set by the model's price, not the token count
DeepSeek sent 42% fewer tokens than Haiku but cost about 5.7x more ($1.92 against $0.33). Per turn it costs about $0.0064 against $0.0011 (Haiku) and $0.0008 (Qwen). DeepSeek's cost per turn also drifted upward, from $0.0038 at turn 10 to about $0.0063-0.0075 from turn 50 on, as the prompt filled to its cap. Qwen received about twice as many tokens as the others (294k) because its replies are longer (about 700-1,200 completion tokens per turn against Haiku's 230-630).

### 4.8 The provider cache already gets what the layout allows
Cached share of story prompt tokens over 300 turns: Haiku 34% (1,194,987 of 3,540,635), Qwen 29% (955,520 of 3,285,638), DeepSeek 28% (564,608 of 2,030,114). The identical-every-turn prefix is 2,420 tokens, 36% of the prompt. DeepSeek's cached share swung between 19% and 40%, and Qwen's between 7% and 31%, so caching is not steady on every provider.

### 4.9 Recent turns: where a smaller history budget helps
Replay at turn 41, with replies the fixture's own length (x1) or three times longer (x3):

| Reply length | History budget | Turns in history | Prompt tokens | Probes in prompt | Recall |
|---|---|---|---|---|---|
| x1 | 3000 | 8 | 6,759 | 9/16 | 3/6 |
| x1 | 2000 | 6 | 5,915 | 9/16 | 3/6 |
| x1 | 1500 | 4 | 5,413 | 9/16 | 3/6 |
| x1 | 1000 | 2 | 4,912 | 9/16 | 3/6 |
| x1 | 500 | 0 | 4,409 | 9/16 | 3/6 |
| x3 | 3000 | 5 | 6,912 | 10/16 | 3/6 |
| x3 | 1500 | 3 | 5,410 | 10/16 | 3/6 |

The recent-turn limit of 8 binds first at normal reply length, so the 3000 budget only does anything for models with long replies. Probe results do not change, because the facts and recap carry them. The replay cannot tell whether the narration loses continuity with fewer turns; that needs a real run.

### 4.10 Settings that add tokens (replay, turn 41)

| Setting | Change in prompt |
|---|---|
| NPC behaviour rules off | -158 |
| Starting prompts off | 0 |
| Play style D&D 5e instead of narrative | +302 |
| Stored content limits (fade to black) | +65 |
| Explicit mode, heat style standard | +79 |
| Explicit mode, heat style lean | +76 |
| Explicit mode, heat style craft | +170 |

These are features the player chooses. They are not trim targets.

### 4.11 Small items
- The story summary requests cost about 278 sent and 49 received tokens per turn (4-5% of a turn). Not worth work.
- Replies are about 196 tokens by the engine's count (3%). Not worth work.
- The system prefix before `[this turn]` is byte-identical across checkpoints (checked in the replay), so the cacheable prefix is stable.

## 5. Ranked candidates

Ranked by tokens saved per turn, then by risk to memory. "Prompt text" means wording the player reviews; it is never merged on test results alone.

| # | Candidate | Saves per turn | Memory risk | Notes |
|---|---|---|---|---|
| 1 | Find why Haiku and Qwen send more than one request per turn, and remove avoidable re-asks | about 2.5k (Haiku) and 3k (Qwen) on average; nothing for DeepSeek | None if the extra requests are redundant | Biggest real saving. Cause not traced. Needs a request log by purpose. No prompt text change expected. |
| 2 | Grow the cacheable prefix: put the unchanging layers (campaign, character) and the recap, which changes only every 10 turns, ahead of the layers that change each turn | No tokens; about 1.2k more cached (prefix 36% to about 55%) | None (same content, new order) | Cuts cost, not tokens, on providers that cache a prefix. Needs a layout change; user reviews any message-order change. Cache hit rates were uneven in the real runs, so measure again after. |
| 3 | History budget 3000 down to 1500 | about 1.3k (19%) at normal reply length; about 0.5k at long replies | Low in the replay; real narration continuity untested | Needs a real-model run comparing continuity, then user review. Consider the provider token gap in 4.6. |
| 4 | Trim the 2,191-token engine instructions | up to a few hundred, unmeasured by section | None for memory | Largest single layer and also cacheable, so it saves tokens but little money. Prompt text: user reviews. Needs per-section sizes first. |
| 5 | Lower the places cap (40 now, 295 tokens) | about 100-150 at a cap of 20 | Low to medium: old places drop out | Check against place probes first. |

Not worth trimming: replies, story summaries, the fact lists (about 400 tokens, capped), the recap (1.1k, capped), user-chosen settings.

## 6. What I would not do

Cut memory. It is about 30% of the prompt and the real runs already lose planted details by turn 300. The replay (4.12) shows the loss starts within 15-25 turns, at the 8-entry caps. A better selection would raise the prompt a little and fix probe misses. A probe set for 100, 200 and 300 turns should exist before any memory change is judged.

A memory change is not a trim, so it is not in the ranking. Candidates for it, to be measured with the new check: more list slots for memories and world facts (each slot is about 20 tokens); ranking by importance or by mention instead of by age; an overflow line that names the facts left out; and a recap that is asked to keep named details. These are prompt-selection changes, so the player reviews them.

## 7. Caveats

- In the growth replay, turns past 40 have no new proposals, so facts plateau sooner than in a real campaign. The real 300-turn runs show the same plateau. The memory-loss check (4.12) adds filler facts past turn 40 for that reason.
- One run per model. Requests per turn vary from turn to turn, so treat 1.26-1.38 as a mean, not a constant.
- Probe verdicts use keyword matching. Many correct answers were "recalled without the prompt", so recall figures are soft.
- The Qwen run is the least clean: 20 resent requests and an unreadable reply on one question.
- The simulator's own cost is not in the totals, and its actions can lean towards the same story beats; 38-63 turns per run fell back to a scripted input.
- DeepSeek's single-request-per-turn and different tokenizer mean raw token totals are not comparable across models; compare per-request prompts and cost instead.

## 8. Suggested follow-up issues

1. Trace and remove avoidable extra requests per turn (candidate 1): #988.
2. Reorder prompt layers for a longer cacheable prefix (candidate 2): #989.
3. Try a smaller history budget with a real-model continuity check (candidate 3): #990.
4. Measure the engine instructions by section, then trim (candidate 4): #991.
5. Add 100/200/300-turn memory probes and look at why planted details drop out by turn 300. The replay check (4.12) is the starting point: it already times each loss: #994.
6. Memories and world facts are pushed out of their 8-entry lists within about 10 new facts. Try a larger cap, a ranking by importance, or an overflow note, and rerun the memory-loss check (4.12): #992.
7. Find out why places leave the prompt when the places list holds 12 of 40 (4.12): #993.
