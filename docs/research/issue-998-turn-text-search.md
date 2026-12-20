# Issue #998: searching the stored turn text as well as the facts

Question: the real runs of #1001 left 5 of 12 planted details unstored by every model, and the recap and the capped fact lists dropped much of the rest. The database holds the text of every turn. Can a keyword search of that text bring a detail back, with no model call?

Raw numbers: `thoughts/shared/playtests/2026-12-20-998-turn-text-search.md`. Harness: `client/tool/measure/memory_turn_search_test.dart` (by path, from `client/`; no model; nothing in the engine changes). It follows the fact-search prototype of #996 (`docs/research/issue-996-memory-search.md`).

## Method

Eight details (a hidden tin and a ferry toll, planted at turns 1, 50, 100 and 200) live only in the planting turn's text: the player's input names one, the narration repeats it, and no fact is proposed, as when a model does not store a detail. The campaign is the long fixture's 40 turns repeated to 300, so its narration repeats too, with filler facts from turn 41. At turns 100, 200 and 300 each detail's question is asked as the next action.

The search covers the player-visible text of every stored turn older than the last 8 (the engine already sends those word for word), with hidden speaker tags removed. Terms of the player's action only, stop words dropped, light stemming, rare words weighted higher, identical passages counted once, ties to the newest. Two passage sizes: one sentence, and two neighbouring sentences of one turn.

## Results

"Not in it" is the details today's prompt does not hold; the search is judged on those. Details planted in the last 8 turns are already in the recent turns, so they are not searched.

| Asked at turn | In the prompt today | Not in it | Found in the top 3, sentences | Found in the top 3, 2-sentence windows |
|---|---|---|---|---|
| 100 | 2 of 6 | 4 | 3 | 4 (all at rank 1) |
| 200 | 2 of 8 | 6 | 4 | 6 (all at rank 1) |
| 300 | 0 of 8 | 8 | 5 | 8 (all at rank 1) |

- **One sentence is not enough.** The "toll" details ranked 1st, but the "tin" details ranked 3rd to 8th, because the cue ("the Heron loft") and the detail ("a tin of quince") are in different sentences.
- **Two neighbouring sentences fixed it:** the right passage ranked 1st in all 18 searchable asks.
- **Cost:** the top 3 two-sentence passages are about 75 to 155 tokens (a single top passage about 30 to 50). Search time over 715 to 2,244 passages: median 0.8 ms, max 1.8 ms.
- **Facts and turn text together would cover what the models showed in #1001:** the facts (#996, 18 of 18 in the replay) for what was stored, the turn text for what was not.

## Limits

- I planted the cue and the detail in neighbouring sentences, which favours the two-sentence window. A real story spreads them over more of the turn. Test with real turn text before trusting the rank-1 result.
- The fixture's narration is repeated and short; real narration is longer and has more common words.
- The questions share their cue word with the planting ("Heron loft"). A paraphrase ("the thing I stashed at the loft") would miss on a keyword search.
- Hidden text: the search must use the player-visible turn text only. Narration is player-visible by construction, but a test must assert that no director-only text reaches the snippet.
- Snippets from the last 8 turns are left out because the prompt already holds them; the cutoff must follow `historyTurnLimit` and the history token budget, which can send fewer than 8 turns.

## Recommendation

Widen #998 to one search over two sources, with one ceiling:

1. **Facts** (visible only), top matches as in #996.
2. **Old turn text**, two-sentence windows of turns outside the history window, top 1 to 2 passages.
3. Together at most 3 results and about 100 tokens, in a heading of their own, outside the fact caps. Deterministic order: score, then newest, then ID.

Measure it with the playtests: `memory_probes_test.dart` before and after, then the real-model depth run of #1001 on Haiku, Qwen and DeepSeek. Since it changes what the model is told, you review it before it merges. Do not use SQLite FTS yet: Dart matching over 2,244 passages took under 2 ms.
