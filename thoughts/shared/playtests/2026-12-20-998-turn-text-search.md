# Turn text search prototype (#998)

Written by `client/tool/measure/memory_turn_search_test.dart`. No model was called and nothing in the engine changed. Eight details (a hidden tin and a ferry toll, planted at turns 1, 50, 100 and 200) live only in the text of the planting turn: the player's input names one and the narration the other, and no fact is proposed, as when a model does not store a detail. The campaign is the fixture's 40 turns repeated to 300, so its narration repeats too. A search covers the player-visible text of turns older than the last 8, split into sentences.

Passages searched (sentences / 2-sentence windows): turn 100: 807 / 715, turn 200: 1666 / 1474, turn 300: 2536 / 2244.

| Asked at turn | Detail | In the prompt today | Rank, sentences | Rank, 2-sentence windows | Tokens of top 3: sentences / windows |
|---|---|---|---|---|---|
| 100 | loft@1 | no | 5 | 1 | 50 / 88 |
| 100 | toll@1 | no | 1 | 1 | 52 / 154 |
| 100 | loft@50 | no | 3 | 1 | 52 / 90 |
| 100 | toll@50 | no | 1 | 1 | 43 / 109 |
| 100 | loft@100 | yes | in the last 8 turns | - | 52 / 88 |
| 100 | toll@100 | yes | in the last 8 turns | - | 60 / 131 |
| 200 | loft@1 | no | 6 | 1 | 42 / 84 |
| 200 | toll@1 | no | 1 | 1 | 43 / 100 |
| 200 | loft@50 | no | 5 | 1 | 43 / 84 |
| 200 | toll@50 | no | 1 | 1 | 41 / 82 |
| 200 | loft@100 | no | 3 | 1 | 43 / 84 |
| 200 | toll@100 | no | 1 | 1 | 43 / 83 |
| 200 | loft@200 | yes | in the last 8 turns | - | 43 / 84 |
| 200 | toll@200 | yes | in the last 8 turns | - | 43 / 100 |
| 300 | loft@1 | no | 8 | 1 | 40 / 83 |
| 300 | toll@1 | no | 1 | 1 | 42 / 124 |
| 300 | loft@50 | no | 7 | 1 | 41 / 91 |
| 300 | toll@50 | no | 1 | 1 | 42 / 122 |
| 300 | loft@100 | no | 5 | 1 | 42 / 76 |
| 300 | toll@100 | no | 1 | 1 | 43 / 107 |
| 300 | loft@200 | no | 3 | 1 | 42 / 116 |
| 300 | toll@200 | no | 1 | 1 | 40 / 106 |

Summary: 100: in the prompt today 2 of 6; of the 4 not in it, found in the top 3 by sentence 3, by window 4; in the top 5 by sentence 4, by window 4; 200: in the prompt today 2 of 8; of the 6 not in it, found in the top 3 by sentence 4, by window 6; in the top 5 by sentence 5, by window 6; 300: in the prompt today 0 of 8; of the 8 not in it, found in the top 3 by sentence 5, by window 8; in the top 5 by sentence 6, by window 8.

Search time over the passages, one query each (microseconds): median 805, max 1794.
