# #1004: tell the recap model which stored facts and names to keep

What was built: each story summary request now lists up to 12 stored player-visible facts (pinned first, then those sharing most words with the current recap and the turns being folded in; never director-only), and the instructions add "Keep names, numbers and objects exactly as the story gives them." Code: `storySummaryFactsText` in `client/lib/engine/src/story_summary.dart`, wired in `story_summarizer.dart`.

Reports: `thoughts/shared/playtests/2026-12-20-long-run-1004-recap-*.md` (real models via OpenRouter: Haiku 5.5, Qwen4 35B-A3B, DeepSeek Pro; one run each, 300 turns, depth probes).

## Result: no clear gain on top of the search tier (#998)

Recalled / planted, asked at turn 100, 200, 300 (one run per model, so read gaps of 1-2 as noise):

| Model | #1001 before search | #998 search | #1004 search + recap facts |
|---|---|---|---|
| Haiku 5.5 | 8/10, 7/12, 9/12 | 10/10, 10/12, 10/12 | 10/10, 11/12, 12/12 |
| Qwen4 35B-A3B | 6/10, 1/12, 0/12 | 9/10, 8/12, 9/12 | 7/10, 7/12, 10/12 |
| DeepSeek Pro | 3/10, 3/12, 0/12 | 6/10, 7/12, 10/12 | 5/10, 8/12, 8/12 |

Detail present in the prompt: all three models 10/10, 12/12, 12/12 (DeepSeek was 8/10, 11/12, 11/12 under #998). Nearly every remaining miss now has the detail in the prompt (the model ignored it), not a retrieval gap.

Whether the recap itself holds more details could not be measured directly: the report names only the first prompt part where a detail was found, and the search block usually wins that. `[Story so far]` was the first match for 2, 1 and 0 details (Haiku, Qwen, DeepSeek).

## Cost

- Summary request: about 255 more tokens each (long-campaign fixture: 2522 to 2779). Over 29 summary calls: DeepSeek prompt 79,793 to 93,327, Qwen 113,097 to 135,334, Haiku 118,448 to 143,615.
- Summary length: completion tokens 16,290 to 17,774 (DeepSeek, +9%), 24,809 to 26,566 (Qwen, +7%), 30,591 to 33,645 (Haiku, +10%).
- Summary cost: $0.127 to $0.136, $0.015 to $0.016, $0.027 to $0.031.
- Run cost: Haiku $0.37, Qwen $0.27, DeepSeek $2.07.

## Reading

With the search tier in, the details are already reaching the prompt, so the recap change has nothing measurable left to fix at 300 turns, and costs about 10% more summary output. It may still help campaigns where a fact is stored but the action never names it; this probe set cannot show that. Recommendation: the owner decides whether the extra wording is worth merging; the evidence here is neutral.
