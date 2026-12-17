| Method / cell | correct | wrong | unresolved | fallback ok | scored lines |
|---|---|---|---|---|---|
| local matcher | 43 | 0 | 16 | 13 | 72 |
| naive nearest-name (baseline) | 51 | 20 | 0 | 1 | 72 |
| anthropic/claude-haiku-5.5 / tagcopy | 145 | 3 | 32 | 36 | 216 |
| anthropic/claude-haiku-5.5 / tagcopy (lenient parse) | 154 | 3 | 23 | 36 | 216 |
| anthropic/claude-haiku-5.5 / label | 154 | 5 | 20 | 37 | 216 |
| anthropic/claude-haiku-5.5 / label (last JSON object) | 159 | 13 | 9 | 35 | 216 |
| anthropic/claude-haiku-5.5 / taggen | 80 | 0 | 1 | 3 | 84 |
| anthropic/claude-haiku-5.5 / taggen (lenient parse) | 81 | 0 | 0 | 3 | 84 |
| anthropic/claude-haiku-5.5 [noreasoning] / tagcopy | 155 | 3 | 22 | 36 | 216 |
| anthropic/claude-haiku-5.5 [noreasoning] / tagcopy (lenient parse) | 160 | 4 | 16 | 36 | 216 |
| anthropic/claude-haiku-5.5 [noreasoning] / label | 172 | 2 | 4 | 38 | 216 |
| anthropic/claude-haiku-5.5 [noreasoning] / label (last JSON object) | 172 | 5 | 1 | 38 | 216 |
| anthropic/claude-haiku-5.5 [noreasoning] / taggen | 72 | 0 | 9 | 3 | 84 |
| anthropic/claude-haiku-5.5 [noreasoning] / taggen (lenient parse) | 72 | 0 | 9 | 3 | 84 |
| google/gemma-4-26b-a4b-it / tagcopy | 68 | 9 | 109 | 30 | 216 |
| google/gemma-4-26b-a4b-it / tagcopy (lenient parse) | 70 | 9 | 107 | 30 | 216 |
| google/gemma-4-26b-a4b-it / label | 124 | 7 | 53 | 32 | 216 |
| google/gemma-4-26b-a4b-it / label (last JSON object) | 124 | 7 | 53 | 32 | 216 |
| google/gemma-4-26b-a4b-it / taggen | 0 | 0 | 81 | 3 | 84 |
| google/gemma-4-26b-a4b-it / taggen (lenient parse) | 0 | 0 | 81 | 3 | 84 |
| google/gemma-4-26b-a4b-it [max4x] / tagcopy | 123 | 9 | 54 | 30 | 216 |
| google/gemma-4-26b-a4b-it [max4x] / tagcopy (lenient parse) | 129 | 9 | 48 | 30 | 216 |
| google/gemma-4-26b-a4b-it [max4x] / label | 159 | 7 | 18 | 32 | 216 |
| google/gemma-4-26b-a4b-it [max4x] / label (last JSON object) | 159 | 7 | 18 | 32 | 216 |
| google/gemma-4-26b-a4b-it [max4x] / taggen | 7 | 0 | 74 | 3 | 84 |
| google/gemma-4-26b-a4b-it [max4x] / taggen (lenient parse) | 7 | 0 | 74 | 3 | 84 |
| google/gemma-4-26b-a4b-it [reasoningoff] / tagcopy | 148 | 19 | 29 | 20 | 216 |
| google/gemma-4-26b-a4b-it [reasoningoff] / tagcopy (lenient parse) | 156 | 23 | 17 | 20 | 216 |
| google/gemma-4-26b-a4b-it [reasoningoff] / label | 171 | 22 | 3 | 20 | 216 |
| google/gemma-4-26b-a4b-it [reasoningoff] / label (last JSON object) | 171 | 22 | 3 | 20 | 216 |
| google/gemma-4-26b-a4b-it [reasoningoff] / taggen | 73 | 0 | 8 | 3 | 84 |
| google/gemma-4-26b-a4b-it [reasoningoff] / taggen (lenient parse) | 79 | 0 | 2 | 3 | 84 |
| qwen/qwen4-35b-a3b / tagcopy | 145 | 5 | 30 | 36 | 216 |
| qwen/qwen4-35b-a3b / tagcopy (lenient parse) | 151 | 6 | 23 | 36 | 216 |
| qwen/qwen4-35b-a3b / label | 177 | 3 | 0 | 36 | 216 |
| qwen/qwen4-35b-a3b / label (last JSON object) | 177 | 3 | 0 | 36 | 216 |
| qwen/qwen4-35b-a3b / taggen | 74 | 0 | 7 | 3 | 84 |
| qwen/qwen4-35b-a3b / taggen (lenient parse) | 78 | 0 | 3 | 3 | 84 |

Without the debatable labels:
- local matcher: 43 / 0 / 12 (+7) of 62
- naive nearest-name (baseline): 49 / 13 / 0 (+0) of 62
- anthropic/claude-haiku-5.5 / tagcopy: 134 / 0 / 31 (+21) of 186
- anthropic/claude-haiku-5.5 / tagcopy (lenient parse): 143 / 0 / 22 (+21) of 186
- anthropic/claude-haiku-5.5 / label: 142 / 3 / 20 (+21) of 186
- anthropic/claude-haiku-5.5 / label (last JSON object): 147 / 9 / 9 (+21) of 186
- anthropic/claude-haiku-5.5 / taggen: 80 / 0 / 1 (+3) of 84
- anthropic/claude-haiku-5.5 / taggen (lenient parse): 81 / 0 / 0 (+3) of 84
- anthropic/claude-haiku-5.5 [noreasoning] / tagcopy: 144 / 0 / 21 (+21) of 186
- anthropic/claude-haiku-5.5 [noreasoning] / tagcopy (lenient parse): 149 / 1 / 15 (+21) of 186
- anthropic/claude-haiku-5.5 [noreasoning] / label: 160 / 1 / 4 (+21) of 186
- anthropic/claude-haiku-5.5 [noreasoning] / label (last JSON object): 160 / 4 / 1 (+21) of 186
- anthropic/claude-haiku-5.5 [noreasoning] / taggen: 72 / 0 / 9 (+3) of 84
- anthropic/claude-haiku-5.5 [noreasoning] / taggen (lenient parse): 72 / 0 / 9 (+3) of 84
- google/gemma-4-26b-a4b-it / tagcopy: 64 / 0 / 101 (+21) of 186
- google/gemma-4-26b-a4b-it / tagcopy (lenient parse): 66 / 0 / 99 (+21) of 186
- google/gemma-4-26b-a4b-it / label: 118 / 0 / 47 (+21) of 186
- google/gemma-4-26b-a4b-it / label (last JSON object): 118 / 0 / 47 (+21) of 186
- google/gemma-4-26b-a4b-it / taggen: 0 / 0 / 81 (+3) of 84
- google/gemma-4-26b-a4b-it / taggen (lenient parse): 0 / 0 / 81 (+3) of 84
- google/gemma-4-26b-a4b-it [max4x] / tagcopy: 115 / 0 / 50 (+21) of 186
- google/gemma-4-26b-a4b-it [max4x] / tagcopy (lenient parse): 121 / 0 / 44 (+21) of 186
- google/gemma-4-26b-a4b-it [max4x] / label: 149 / 0 / 16 (+21) of 186
- google/gemma-4-26b-a4b-it [max4x] / label (last JSON object): 149 / 0 / 16 (+21) of 186
- google/gemma-4-26b-a4b-it [max4x] / taggen: 7 / 0 / 74 (+3) of 84
- google/gemma-4-26b-a4b-it [max4x] / taggen (lenient parse): 7 / 0 / 74 (+3) of 84
- google/gemma-4-26b-a4b-it [reasoningoff] / tagcopy: 136 / 1 / 29 (+20) of 186
- google/gemma-4-26b-a4b-it [reasoningoff] / tagcopy (lenient parse): 144 / 5 / 17 (+20) of 186
- google/gemma-4-26b-a4b-it [reasoningoff] / label: 159 / 4 / 3 (+20) of 186
- google/gemma-4-26b-a4b-it [reasoningoff] / label (last JSON object): 159 / 4 / 3 (+20) of 186
- google/gemma-4-26b-a4b-it [reasoningoff] / taggen: 73 / 0 / 8 (+3) of 84
- google/gemma-4-26b-a4b-it [reasoningoff] / taggen (lenient parse): 79 / 0 / 2 (+3) of 84
- qwen/qwen4-35b-a3b / tagcopy: 137 / 0 / 28 (+21) of 186
- qwen/qwen4-35b-a3b / tagcopy (lenient parse): 143 / 1 / 21 (+21) of 186
- qwen/qwen4-35b-a3b / label: 165 / 0 / 0 (+21) of 186
- qwen/qwen4-35b-a3b / label (last JSON object): 165 / 0 / 0 (+21) of 186
- qwen/qwen4-35b-a3b / taggen: 74 / 0 / 7 (+3) of 84
- qwen/qwen4-35b-a3b / taggen (lenient parse): 78 / 0 / 3 (+3) of 84

By distinct speakers in the scene (correct / wrong / unresolved, +fallback ok):
| Method / cell | 0-1 speakers | 2 | 3-4 | 5-6 |
|---|---|---|---|---|
| local matcher | 8/0/2 (+10) | 12/0/4 (+2) | 12/0/5 (+0) | 11/0/5 (+1) |
| naive nearest-name (baseline) | 10/9/0 (+1) | 13/5/0 (+0) | 13/4/0 (+0) | 15/2/0 (+0) |
| anthropic/claude-haiku-5.5 / tagcopy | 22/3/8 (+27) | 44/0/4 (+6) | 40/0/11 (+0) | 39/0/9 (+3) |
| anthropic/claude-haiku-5.5 / tagcopy (lenient parse) | 25/3/5 (+27) | 44/0/4 (+6) | 43/0/8 (+0) | 42/0/6 (+3) |
| anthropic/claude-haiku-5.5 / label | 19/2/11 (+28) | 36/3/9 (+6) | 51/0/0 (+0) | 48/0/0 (+3) |
| anthropic/claude-haiku-5.5 / label (last JSON object) | 24/7/3 (+26) | 36/6/6 (+6) | 51/0/0 (+0) | 48/0/0 (+3) |
| anthropic/claude-haiku-5.5 / taggen | 5/0/1 (+0) | 6/0/0 (+3) | 42/0/0 (+0) | 27/0/0 (+0) |
| anthropic/claude-haiku-5.5 / taggen (lenient parse) | 6/0/0 (+0) | 6/0/0 (+3) | 42/0/0 (+0) | 27/0/0 (+0) |
| anthropic/claude-haiku-5.5 [noreasoning] / tagcopy | 30/3/0 (+27) | 45/0/3 (+6) | 43/0/8 (+0) | 37/0/11 (+3) |
| anthropic/claude-haiku-5.5 [noreasoning] / tagcopy (lenient parse) | 30/3/0 (+27) | 45/1/2 (+6) | 46/0/5 (+0) | 39/0/9 (+3) |
| anthropic/claude-haiku-5.5 [noreasoning] / label | 27/1/3 (+29) | 46/1/1 (+6) | 51/0/0 (+0) | 48/0/0 (+3) |
| anthropic/claude-haiku-5.5 [noreasoning] / label (last JSON object) | 27/4/0 (+29) | 46/1/1 (+6) | 51/0/0 (+0) | 48/0/0 (+3) |
| anthropic/claude-haiku-5.5 [noreasoning] / taggen | 6/0/0 (+0) | 6/0/0 (+3) | 42/0/0 (+0) | 18/0/9 (+0) |
| anthropic/claude-haiku-5.5 [noreasoning] / taggen (lenient parse) | 6/0/0 (+0) | 6/0/0 (+3) | 42/0/0 (+0) | 18/0/9 (+0) |
| google/gemma-4-26b-a4b-it / tagcopy | 23/9/7 (+21) | 24/0/24 (+6) | 21/0/30 (+0) | 0/0/48 (+3) |
| google/gemma-4-26b-a4b-it / tagcopy (lenient parse) | 23/9/7 (+21) | 24/0/24 (+6) | 23/0/28 (+0) | 0/0/48 (+3) |
| google/gemma-4-26b-a4b-it / label | 30/7/0 (+23) | 36/0/12 (+6) | 51/0/0 (+0) | 7/0/41 (+3) |
| google/gemma-4-26b-a4b-it / label (last JSON object) | 30/7/0 (+23) | 36/0/12 (+6) | 51/0/0 (+0) | 7/0/41 (+3) |
| google/gemma-4-26b-a4b-it / taggen | 0/0/6 (+0) | 0/0/6 (+3) | 0/0/42 (+0) | 0/0/27 (+0) |
| google/gemma-4-26b-a4b-it / taggen (lenient parse) | 0/0/6 (+0) | 0/0/6 (+3) | 0/0/42 (+0) | 0/0/27 (+0) |
| google/gemma-4-26b-a4b-it [max4x] / tagcopy | 29/9/1 (+21) | 38/0/10 (+6) | 38/0/13 (+0) | 18/0/30 (+3) |
| google/gemma-4-26b-a4b-it [max4x] / tagcopy (lenient parse) | 30/9/0 (+21) | 38/0/10 (+6) | 40/0/11 (+0) | 21/0/27 (+3) |
| google/gemma-4-26b-a4b-it [max4x] / label | 30/7/0 (+23) | 44/0/4 (+6) | 51/0/0 (+0) | 34/0/14 (+3) |
| google/gemma-4-26b-a4b-it [max4x] / label (last JSON object) | 30/7/0 (+23) | 44/0/4 (+6) | 51/0/0 (+0) | 34/0/14 (+3) |
| google/gemma-4-26b-a4b-it [max4x] / taggen | 0/0/6 (+0) | 2/0/4 (+3) | 5/0/37 (+0) | 0/0/27 (+0) |
| google/gemma-4-26b-a4b-it [max4x] / taggen (lenient parse) | 0/0/6 (+0) | 2/0/4 (+3) | 5/0/37 (+0) | 0/0/27 (+0) |
| google/gemma-4-26b-a4b-it [reasoningoff] / tagcopy | 27/19/3 (+11) | 46/0/2 (+6) | 39/0/12 (+0) | 36/0/12 (+3) |
| google/gemma-4-26b-a4b-it [reasoningoff] / tagcopy (lenient parse) | 29/19/1 (+11) | 46/0/2 (+6) | 42/4/5 (+0) | 39/0/9 (+3) |
| google/gemma-4-26b-a4b-it [reasoningoff] / label | 28/20/0 (+12) | 46/1/1 (+6) | 51/0/0 (+0) | 46/1/2 (+2) |
| google/gemma-4-26b-a4b-it [reasoningoff] / label (last JSON object) | 28/20/0 (+12) | 46/1/1 (+6) | 51/0/0 (+0) | 46/1/2 (+2) |
| google/gemma-4-26b-a4b-it [reasoningoff] / taggen | 3/0/3 (+0) | 6/0/0 (+3) | 42/0/0 (+0) | 22/0/5 (+0) |
| google/gemma-4-26b-a4b-it [reasoningoff] / taggen (lenient parse) | 4/0/2 (+0) | 6/0/0 (+3) | 42/0/0 (+0) | 27/0/0 (+0) |
| qwen/qwen4-35b-a3b / tagcopy | 27/3/3 (+27) | 37/2/9 (+6) | 45/0/6 (+0) | 36/0/12 (+3) |
| qwen/qwen4-35b-a3b / tagcopy (lenient parse) | 30/3/0 (+27) | 37/3/8 (+6) | 47/0/4 (+0) | 37/0/11 (+3) |
| qwen/qwen4-35b-a3b / label | 30/3/0 (+27) | 48/0/0 (+6) | 51/0/0 (+0) | 48/0/0 (+3) |
| qwen/qwen4-35b-a3b / label (last JSON object) | 30/3/0 (+27) | 48/0/0 (+6) | 51/0/0 (+0) | 48/0/0 (+3) |
| qwen/qwen4-35b-a3b / taggen | 4/0/2 (+0) | 6/0/0 (+3) | 37/0/5 (+0) | 27/0/0 (+0) |
| qwen/qwen4-35b-a3b / taggen (lenient parse) | 4/0/2 (+0) | 6/0/0 (+3) | 41/0/1 (+0) | 27/0/0 (+0) |

Tag and call health:
| Cell | calls | errors | runs | prose changed | words dropped/added | lines dropped (runs) | dup (runs) | extra quotes | omitted tags | unknown ids | malformed | bad JSON | tokens in/out | cost USD | latency p50 / max s |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| anthropic/claude-haiku-5.5 / tagcopy | 72 | 0 | 72 | 12 | 16/200 | 0 | 0 | 0 | 27 | 0 | 0 | 0 | 24828/12296 | 0.0085 | 1.3 / 2.9 |
| anthropic/claude-haiku-5.5 / label | 69 | 0 | 69 | 0 | 0/0 | 0 | 0 | 0 | 0 | 0 | 0 | 13 | 20580/4955 | 0.0045 | 0.5 / 2.3 |
| anthropic/claude-haiku-5.5 / taggen | 18 | 0 | 18 | 0 | 0/0 | 0 | 0 | 2 | 1 | 0 | 0 | 0 | 8421/16474 | 0.0090 | 4.4 / 6.7 |
| anthropic/claude-haiku-5.5 [noreasoning] / tagcopy | 72 | 0 | 72 | 8 | 59/23 | 0 | 0 | 0 | 21 | 0 | 0 | 0 | 24828/16855 | 0.0108 | 1.2 / 3.3 |
| anthropic/claude-haiku-5.5 [noreasoning] / label | 69 | 0 | 69 | 0 | 0/0 | 0 | 0 | 0 | 0 | 0 | 0 | 3 | 20580/7605 | 0.0058 | 0.6 / 3.2 |
| anthropic/claude-haiku-5.5 [noreasoning] / taggen | 18 | 1 | 18 | 0 | 0/0 | 1 | 0 | 6 | 6 | 0 | 0 | 0 | 8421/19129 | 0.0103 | 5.4 / 7.4 |
| google/gemma-4-26b-a4b-it / tagcopy | 72 | 29 | 72 | 29 | 2871/0 | 0 | 0 | 0 | 5 | 0 | 0 | 0 | 17366/77825 | 0.0189 | 7.7 / 55.4 |
| google/gemma-4-26b-a4b-it / label | 69 | 11 | 69 | 0 | 0/0 | 0 | 0 | 0 | 0 | 0 | 0 | 12 | 15041/27655 | 0.0070 | 2.3 / 24.0 |
| google/gemma-4-26b-a4b-it / taggen | 18 | 18 | 18 | 0 | 0/0 | 18 | 0 | 0 | 0 | 0 | 0 | 0 | 6016/27000 | 0.0063 | 10.5 / 43.1 |
| google/gemma-4-26b-a4b-it [max4x] / tagcopy | 72 | 8 | 72 | 8 | 792/0 | 0 | 0 | 0 | 16 | 0 | 0 | 0 | 17360/160594 | 0.0331 | 8.8 / 101.1 |
| google/gemma-4-26b-a4b-it [max4x] / label | 69 | 4 | 69 | 0 | 0/0 | 0 | 0 | 0 | 0 | 0 | 0 | 5 | 15027/46327 | 0.0119 | 3.0 / 23.9 |
| google/gemma-4-26b-a4b-it [max4x] / taggen | 18 | 16 | 18 | 0 | 0/0 | 16 | 0 | 0 | 0 | 0 | 0 | 0 | 6017/106975 | 0.0219 | 42.0 / 67.7 |
| google/gemma-4-26b-a4b-it [reasoningoff] / tagcopy | 72 | 0 | 72 | 25 | 74/25 | 0 | 0 | 0 | 23 | 1 | 0 | 0 | 17491/3351 | 0.0016 | 0.7 / 1.9 |
| google/gemma-4-26b-a4b-it [reasoningoff] / label | 69 | 0 | 69 | 0 | 0/0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 15152/1797 | 0.0014 | 0.5 / 2.7 |
| google/gemma-4-26b-a4b-it [reasoningoff] / taggen | 18 | 0 | 18 | 0 | 0/0 | 0 | 0 | 0 | 6 | 3 | 0 | 0 | 6069/2943 | 0.0010 | 1.6 / 4.7 |
| qwen/qwen4-35b-a3b / tagcopy | 72 | 0 | 72 | 6 | 17/50 | 0 | 0 | 0 | 29 | 12 | 0 | 0 | 18144/13631 | 0.0055 | 1.0 / 5.4 |
| qwen/qwen4-35b-a3b / label | 69 | 0 | 69 | 0 | 0/0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 16029/4330 | 0.0023 | 0.4 / 3.9 |
| qwen/qwen4-35b-a3b / taggen | 18 | 0 | 18 | 0 | 0/0 | 0 | 0 | 5 | 10 | 15 | 0 | 0 | 6216/8856 | 0.0034 | 2.6 / 6.3 |

Total cost USD: 0.1633

Where runs missed (scene: line:expected->got, per run):
- local matcher
  - s03: 1:teo->narrator
  - s05: 3:ren->narrator
  - s08: 3:ren->narrator 4:mara->narrator
  - s11: 2:teo->narrator
  - s15: 3:ilse->narrator 4:teo->narrator
  - s16: 6:teo->narrator
  - s17: 7:teo->narrator 9:ilse->narrator
  - s18: 1:orsa->narrator 3:ilse->narrator 8:ren->narrator
  - s22: 1:ren->narrator 3:teo->narrator
  - s23: 1:brann->narrator
- naive nearest-name (baseline)
  - s01: 2:ren->mara 3:narrator->ren
  - s04: 1:narrator->ilse
  - s05: 3:ren->mara
  - s08: 3:ren->mara
  - s10: 1:narrator->ren
  - s12: 1:narrator->hale 2:narrator->ren
  - s13: 1:narrator->teo 2:narrator->teo
  - s14: 1:narrator->mara
  - s15: 3:ilse->teo
  - s18: 3:ilse->teo 5:narrator->teo
  - s19: 1:narrator->hale_jr
  - s20: 1:narrator->mara 2:narrator->mara
  - s22: 1:ren->mara 2:mara->teo 3:teo->ren
- anthropic/claude-haiku-5.5 / tagcopy
  - s01: 1:mara->narrator 2:ren->narrator
  - s02: 1:brann->narrator
  - s05: 3:ren->narrator | 3:ren->narrator 4:mara->narrator | 3:ren->narrator 4:mara->narrator
  - s07: 2:mara->narrator | 2:mara->narrator | 2:mara->narrator
  - s08: 3:ren->narrator
  - s10: 2:ren->narrator
  - s16: 4:ilse->narrator 6:teo->narrator | 4:ilse->narrator 6:teo->narrator | 4:ilse->narrator 6:teo->narrator
  - s17: 3:brann->narrator 7:teo->narrator 9:ilse->narrator | 3:brann->narrator 7:teo->narrator 9:ilse->narrator | 3:brann->narrator
  - s18: 8:ren->narrator | 8:ren->narrator
  - s19: 1:narrator->hale | 1:narrator->hale | 1:narrator->hale
  - s21: 1:kael->narrator
  - s23: 1:brann->narrator | 1:brann->narrator | 1:brann->narrator
- anthropic/claude-haiku-5.5 / tagcopy (lenient parse)
  - s01: 1:mara->narrator 2:ren->narrator
  - s02: 1:brann->narrator
  - s05: 3:ren->narrator | 3:ren->narrator 4:mara->narrator | 3:ren->narrator 4:mara->narrator
  - s08: 3:ren->narrator
  - s10: 2:ren->narrator
  - s16: 6:teo->narrator | 6:teo->narrator | 6:teo->narrator
  - s17: 7:teo->narrator 9:ilse->narrator | 7:teo->narrator 9:ilse->narrator
  - s18: 8:ren->narrator | 8:ren->narrator
  - s19: 1:narrator->hale | 1:narrator->hale | 1:narrator->hale
  - s21: 1:kael->narrator
  - s23: 1:brann->narrator | 1:brann->narrator | 1:brann->narrator
- anthropic/claude-haiku-5.5 / label
  - s01: 1:mara->narrator 2:ren->mara | 1:mara->narrator 2:ren->mara | 1:mara->narrator 2:ren->mara
  - s03: 1:teo->narrator | 1:teo->narrator | 1:teo->narrator
  - s10: 2:ren->narrator | 2:ren->narrator | 2:ren->narrator
  - s12: 3:ren->narrator
  - s13: 1:narrator->mara 2:narrator->ren
  - s14: 2:mara->narrator 3:hale->narrator | 2:mara->narrator 3:hale->narrator | 2:mara->narrator 3:hale->narrator
  - s19: 2:hale_jr->narrator | 2:hale_jr->narrator | 2:hale_jr->narrator
  - s23: 1:brann->narrator
- anthropic/claude-haiku-5.5 / label (last JSON object)
  - s01: 1:mara->narrator 2:ren->mara | 1:mara->narrator 2:ren->mara | 1:mara->narrator 2:ren->mara
  - s10: 1:narrator->ren 2:ren->narrator | 2:ren->mara | 2:ren->narrator
  - s12: 3:ren->narrator
  - s13: 1:narrator->mara 2:narrator->ren
  - s14: 2:mara->narrator 3:hale->mara | 2:mara->narrator 3:hale->mara | 2:mara->narrator 3:hale->mara
  - s19: 2:hale_jr->hale | 1:narrator->hale | 2:hale_jr->hale
- anthropic/claude-haiku-5.5 [noreasoning] / tagcopy
  - s05: 3:ren->narrator | 3:ren->narrator | 3:ren->narrator
  - s08: 1:ren->narrator 2:mara->narrator 3:ren->narrator
  - s16: 4:ilse->narrator 6:teo->narrator | 4:ilse->narrator | 4:ilse->narrator 6:teo->narrator
  - s17: 1:orsa->narrator 2:brann->narrator 3:brann->narrator 4:mara->narrator 5:ren->narrator 6:teo->narrator 7:teo->narrator 8:ilse->narrator 9:ilse->narrator | 3:brann->narrator | 3:brann->narrator
  - s19: 1:narrator->hale | 1:narrator->hale | 1:narrator->hale
- anthropic/claude-haiku-5.5 [noreasoning] / tagcopy (lenient parse)
  - s05: 3:ren->narrator | 3:ren->narrator | 3:ren->narrator
  - s08: 1:ren->narrator 2:mara->ren 3:ren->narrator
  - s16: 6:teo->narrator | 6:teo->narrator
  - s17: 1:orsa->narrator 2:brann->narrator 3:brann->narrator 4:mara->narrator 5:ren->narrator 6:teo->narrator 7:teo->narrator 8:ilse->narrator 9:ilse->narrator
  - s19: 1:narrator->hale | 1:narrator->hale | 1:narrator->hale
- anthropic/claude-haiku-5.5 [noreasoning] / label
  - s01: 1:mara->narrator 2:ren->mara
  - s10: 2:ren->narrator
  - s19: 2:hale_jr->narrator | 1:narrator->hale | 2:hale_jr->narrator
- anthropic/claude-haiku-5.5 [noreasoning] / label (last JSON object)
  - s01: 1:mara->narrator 2:ren->mara
  - s10: 2:ren->mara
  - s19: 2:hale_jr->hale | 1:narrator->hale | 2:hale_jr->hale
- google/gemma-4-26b-a4b-it / tagcopy
  - s01: 1:mara->narrator 2:ren->narrator
  - s05: 3:ren->narrator | 1:mara->narrator 2:ren->narrator 3:ren->narrator 4:mara->narrator 5:ilse->narrator | 1:mara->narrator 2:ren->narrator 3:ren->narrator 4:mara->narrator 5:ilse->narrator
  - s06: 1:ren->narrator 2:hale->narrator | 1:ren->narrator 2:hale->narrator | 1:ren->narrator 2:hale->narrator
  - s07: 1:mara->narrator 2:mara->narrator | 1:mara->narrator 2:mara->narrator
  - s08: 1:ren->narrator 2:mara->narrator 3:ren->narrator 4:mara->narrator | 1:ren->narrator 2:mara->narrator 3:ren->narrator 4:mara->narrator | 1:ren->narrator 2:mara->narrator 3:ren->narrator 4:mara->narrator
  - s11: 1:mara->narrator 2:teo->narrator 3:ilse->narrator | 1:mara->narrator 2:teo->narrator 3:ilse->narrator | 1:mara->narrator 2:teo->narrator 3:ilse->narrator
  - s13: 1:narrator->mara 2:narrator->ren | 1:narrator->mara 2:narrator->ren | 1:narrator->mara 2:narrator->ren
  - s15: 1:ilse->narrator 2:teo->narrator 3:ilse->narrator 4:teo->narrator
  - s16: 4:ilse->narrator 6:teo->narrator | 4:ilse->narrator 6:teo->narrator | 1:ren->narrator 2:mara->narrator 3:ilse->narrator 4:ilse->narrator 5:teo->narrator 6:teo->narrator
  - s17: 1:orsa->narrator 2:brann->narrator 3:brann->narrator 4:mara->narrator 5:ren->narrator 6:teo->narrator 7:teo->narrator 8:ilse->narrator 9:ilse->narrator | 1:orsa->narrator 2:brann->narrator 3:brann->narrator 4:mara->narrator 5:ren->narrator 6:teo->narrator 7:teo->narrator 8:ilse->narrator 9:ilse->narrator | 1:orsa->narrator 2:brann->narrator 3:brann->narrator 4:mara->narrator 5:ren->narrator 6:teo->narrator 7:teo->narrator 8:ilse->narrator 9:ilse->narrator
  - s18: 1:orsa->narrator 2:brann->narrator 3:ilse->narrator 4:teo->narrator 6:mara->narrator 7:ren->narrator 8:ren->narrator | 1:orsa->narrator 2:brann->narrator 3:ilse->narrator 4:teo->narrator 6:mara->narrator 7:ren->narrator 8:ren->narrator | 1:orsa->narrator 2:brann->narrator 3:ilse->narrator 4:teo->narrator 6:mara->narrator 7:ren->narrator 8:ren->narrator
  - s19: 1:narrator->hale | 1:narrator->hale | 1:narrator->hale
  - s20: 3:mara->narrator | 3:mara->narrator | 3:mara->narrator
- google/gemma-4-26b-a4b-it / tagcopy (lenient parse)
  - s01: 1:mara->narrator 2:ren->narrator
  - s05: 3:ren->narrator | 1:mara->narrator 2:ren->narrator 3:ren->narrator 4:mara->narrator 5:ilse->narrator | 1:mara->narrator 2:ren->narrator 3:ren->narrator 4:mara->narrator 5:ilse->narrator
  - s06: 1:ren->narrator 2:hale->narrator | 1:ren->narrator 2:hale->narrator | 1:ren->narrator 2:hale->narrator
  - s07: 1:mara->narrator 2:mara->narrator | 1:mara->narrator 2:mara->narrator
  - s08: 1:ren->narrator 2:mara->narrator 3:ren->narrator 4:mara->narrator | 1:ren->narrator 2:mara->narrator 3:ren->narrator 4:mara->narrator | 1:ren->narrator 2:mara->narrator 3:ren->narrator 4:mara->narrator
  - s11: 1:mara->narrator 2:teo->narrator 3:ilse->narrator | 1:mara->narrator 2:teo->narrator 3:ilse->narrator | 1:mara->narrator 2:teo->narrator 3:ilse->narrator
  - s13: 1:narrator->mara 2:narrator->ren | 1:narrator->mara 2:narrator->ren | 1:narrator->mara 2:narrator->ren
  - s15: 1:ilse->narrator 2:teo->narrator 3:ilse->narrator 4:teo->narrator
  - s16: 6:teo->narrator | 6:teo->narrator | 1:ren->narrator 2:mara->narrator 3:ilse->narrator 4:ilse->narrator 5:teo->narrator 6:teo->narrator
  - s17: 1:orsa->narrator 2:brann->narrator 3:brann->narrator 4:mara->narrator 5:ren->narrator 6:teo->narrator 7:teo->narrator 8:ilse->narrator 9:ilse->narrator | 1:orsa->narrator 2:brann->narrator 3:brann->narrator 4:mara->narrator 5:ren->narrator 6:teo->narrator 7:teo->narrator 8:ilse->narrator 9:ilse->narrator | 1:orsa->narrator 2:brann->narrator 3:brann->narrator 4:mara->narrator 5:ren->narrator 6:teo->narrator 7:teo->narrator 8:ilse->narrator 9:ilse->narrator
  - s18: 1:orsa->narrator 2:brann->narrator 3:ilse->narrator 4:teo->narrator 6:mara->narrator 7:ren->narrator 8:ren->narrator | 1:orsa->narrator 2:brann->narrator 3:ilse->narrator 4:teo->narrator 6:mara->narrator 7:ren->narrator 8:ren->narrator | 1:orsa->narrator 2:brann->narrator 3:ilse->narrator 4:teo->narrator 6:mara->narrator 7:ren->narrator 8:ren->narrator
  - s19: 1:narrator->hale | 1:narrator->hale | 1:narrator->hale
  - s20: 3:mara->narrator | 3:mara->narrator | 3:mara->narrator
- google/gemma-4-26b-a4b-it / label
  - s08: 1:ren->narrator 2:mara->narrator 3:ren->narrator 4:mara->narrator
  - s13: 1:narrator->mara 2:narrator->ren | 1:narrator->mara 2:narrator->ren
  - s15: 1:ilse->narrator 2:teo->narrator 3:ilse->narrator 4:teo->narrator | 1:ilse->narrator 2:teo->narrator 3:ilse->narrator 4:teo->narrator
  - s17: 1:orsa->narrator 2:brann->narrator 3:brann->narrator 4:mara->narrator 5:ren->narrator 6:teo->narrator 7:teo->narrator 8:ilse->narrator 9:ilse->narrator | 1:orsa->narrator 2:brann->narrator 3:brann->narrator 4:mara->narrator 5:ren->narrator 6:teo->narrator 7:teo->narrator 8:ilse->narrator 9:ilse->narrator | 1:orsa->narrator 2:brann->narrator 3:brann->narrator 4:mara->narrator 5:ren->narrator 6:teo->narrator 7:teo->narrator 8:ilse->narrator 9:ilse->narrator
  - s18: 1:orsa->narrator 2:brann->narrator 3:ilse->narrator 4:teo->narrator 6:mara->narrator 7:ren->narrator 8:ren->narrator | 1:orsa->narrator 2:brann->narrator 3:ilse->narrator 4:teo->narrator 6:mara->narrator 7:ren->narrator 8:ren->narrator
  - s19: 1:narrator->hale | 1:narrator->hale | 1:narrator->hale
- google/gemma-4-26b-a4b-it / label (last JSON object)
  - s08: 1:ren->narrator 2:mara->narrator 3:ren->narrator 4:mara->narrator
  - s13: 1:narrator->mara 2:narrator->ren | 1:narrator->mara 2:narrator->ren
  - s15: 1:ilse->narrator 2:teo->narrator 3:ilse->narrator 4:teo->narrator | 1:ilse->narrator 2:teo->narrator 3:ilse->narrator 4:teo->narrator
  - s17: 1:orsa->narrator 2:brann->narrator 3:brann->narrator 4:mara->narrator 5:ren->narrator 6:teo->narrator 7:teo->narrator 8:ilse->narrator 9:ilse->narrator | 1:orsa->narrator 2:brann->narrator 3:brann->narrator 4:mara->narrator 5:ren->narrator 6:teo->narrator 7:teo->narrator 8:ilse->narrator 9:ilse->narrator | 1:orsa->narrator 2:brann->narrator 3:brann->narrator 4:mara->narrator 5:ren->narrator 6:teo->narrator 7:teo->narrator 8:ilse->narrator 9:ilse->narrator
  - s18: 1:orsa->narrator 2:brann->narrator 3:ilse->narrator 4:teo->narrator 6:mara->narrator 7:ren->narrator 8:ren->narrator | 1:orsa->narrator 2:brann->narrator 3:ilse->narrator 4:teo->narrator 6:mara->narrator 7:ren->narrator 8:ren->narrator
  - s19: 1:narrator->hale | 1:narrator->hale | 1:narrator->hale
- google/gemma-4-26b-a4b-it [max4x] / tagcopy
  - s06: 1:ren->narrator 2:hale->narrator
  - s07: 2:mara->narrator
  - s08: 1:ren->narrator 2:mara->narrator 3:ren->narrator 4:mara->narrator | 1:ren->narrator 2:mara->narrator 3:ren->narrator 4:mara->narrator
  - s11: 1:mara->narrator 2:teo->narrator 3:ilse->narrator
  - s13: 1:narrator->mara 2:narrator->ren | 1:narrator->mara 2:narrator->ren | 1:narrator->mara 2:narrator->ren
  - s16: 4:ilse->narrator 6:teo->narrator | 4:ilse->narrator 6:teo->narrator | 1:ren->narrator 2:mara->narrator 3:ilse->narrator 4:ilse->narrator 5:teo->narrator 6:teo->narrator
  - s17: 3:brann->narrator 7:teo->narrator 9:ilse->narrator | 3:brann->narrator 7:teo->narrator 9:ilse->narrator | 3:brann->narrator 7:teo->narrator 9:ilse->narrator
  - s18: 1:orsa->narrator 2:brann->narrator 3:ilse->narrator 4:teo->narrator 6:mara->narrator 7:ren->narrator 8:ren->narrator | 1:orsa->narrator 2:brann->narrator 3:ilse->narrator 4:teo->narrator 6:mara->narrator 7:ren->narrator 8:ren->narrator | 1:orsa->narrator 2:brann->narrator 3:ilse->narrator 4:teo->narrator 6:mara->narrator 7:ren->narrator 8:ren->narrator
  - s19: 1:narrator->hale | 1:narrator->hale | 1:narrator->hale
- google/gemma-4-26b-a4b-it [max4x] / tagcopy (lenient parse)
  - s06: 1:ren->narrator 2:hale->narrator
  - s08: 1:ren->narrator 2:mara->narrator 3:ren->narrator 4:mara->narrator | 1:ren->narrator 2:mara->narrator 3:ren->narrator 4:mara->narrator
  - s11: 1:mara->narrator 2:teo->narrator 3:ilse->narrator
  - s13: 1:narrator->mara 2:narrator->ren | 1:narrator->mara 2:narrator->ren | 1:narrator->mara 2:narrator->ren
  - s16: 6:teo->narrator | 6:teo->narrator | 1:ren->narrator 2:mara->narrator 3:ilse->narrator 4:ilse->narrator 5:teo->narrator 6:teo->narrator
  - s17: 7:teo->narrator 9:ilse->narrator | 7:teo->narrator 9:ilse->narrator | 7:teo->narrator 9:ilse->narrator
  - s18: 1:orsa->narrator 2:brann->narrator 3:ilse->narrator 4:teo->narrator 6:mara->narrator 7:ren->narrator 8:ren->narrator | 1:orsa->narrator 2:brann->narrator 3:ilse->narrator 4:teo->narrator 6:mara->narrator 7:ren->narrator 8:ren->narrator | 1:orsa->narrator 2:brann->narrator 3:ilse->narrator 4:teo->narrator 6:mara->narrator 7:ren->narrator 8:ren->narrator
  - s19: 1:narrator->hale | 1:narrator->hale | 1:narrator->hale
- google/gemma-4-26b-a4b-it [max4x] / label
  - s08: 1:ren->narrator 2:mara->narrator 3:ren->narrator 4:mara->narrator
  - s13: 1:narrator->mara 2:narrator->ren | 1:narrator->mara 2:narrator->ren
  - s18: 1:orsa->narrator 2:brann->narrator 3:ilse->narrator 4:teo->narrator 6:mara->narrator 7:ren->narrator 8:ren->narrator | 1:orsa->narrator 2:brann->narrator 3:ilse->narrator 4:teo->narrator 6:mara->narrator 7:ren->narrator 8:ren->narrator
  - s19: 1:narrator->hale | 1:narrator->hale | 1:narrator->hale
- google/gemma-4-26b-a4b-it [max4x] / label (last JSON object)
  - s08: 1:ren->narrator 2:mara->narrator 3:ren->narrator 4:mara->narrator
  - s13: 1:narrator->mara 2:narrator->ren | 1:narrator->mara 2:narrator->ren
  - s18: 1:orsa->narrator 2:brann->narrator 3:ilse->narrator 4:teo->narrator 6:mara->narrator 7:ren->narrator 8:ren->narrator | 1:orsa->narrator 2:brann->narrator 3:ilse->narrator 4:teo->narrator 6:mara->narrator 7:ren->narrator 8:ren->narrator
  - s19: 1:narrator->hale | 1:narrator->hale | 1:narrator->hale
- google/gemma-4-26b-a4b-it [reasoningoff] / tagcopy
  - s04: 1:narrator->mara 2:narrator->ilse | 1:narrator->mara 2:narrator->mara | 1:narrator->mara 2:narrator->ilse
  - s05: 3:ren->narrator 4:mara->narrator 5:ilse->narrator | 3:ren->narrator 4:mara->narrator 5:ilse->narrator
  - s07: 2:mara->narrator | 2:mara->narrator
  - s10: 1:narrator->mara | 1:narrator->mara | 1:narrator->mara 2:ren->narrator
  - s12: 1:narrator->mara
  - s13: 1:narrator->mara 2:narrator->ren | 1:narrator->mara 2:narrator->ren | 1:narrator->mara 2:narrator->ren
  - s14: 2:mara->narrator | 2:mara->narrator
  - s16: 4:ilse->narrator 6:teo->narrator | 4:ilse->narrator 6:teo->narrator | 4:ilse->narrator 6:teo->narrator
  - s17: 3:brann->narrator 7:teo->narrator 9:ilse->narrator | 3:brann->narrator 7:teo->narrator 9:ilse->narrator | 3:brann->narrator 7:teo->narrator 9:ilse->narrator
  - s18: 8:ren->narrator | 8:ren->narrator | 8:ren->narrator
  - s19: 1:narrator->hale | 1:narrator->hale | 1:narrator->hale
- google/gemma-4-26b-a4b-it [reasoningoff] / tagcopy (lenient parse)
  - s04: 1:narrator->mara 2:narrator->ilse | 1:narrator->mara 2:narrator->mara | 1:narrator->mara 2:narrator->ilse
  - s05: 3:ren->narrator 4:mara->ren 5:ilse->mara | 3:ren->narrator 4:mara->ren 5:ilse->mara
  - s10: 1:narrator->mara | 1:narrator->mara | 1:narrator->mara 2:ren->narrator
  - s12: 1:narrator->mara
  - s13: 1:narrator->mara 2:narrator->ren | 1:narrator->mara 2:narrator->ren | 1:narrator->mara 2:narrator->ren
  - s14: 2:mara->narrator | 2:mara->narrator
  - s16: 6:teo->narrator | 6:teo->narrator | 6:teo->narrator
  - s17: 7:teo->narrator 9:ilse->narrator | 7:teo->narrator 9:ilse->narrator | 7:teo->narrator 9:ilse->narrator
  - s18: 8:ren->narrator | 8:ren->narrator | 8:ren->narrator
  - s19: 1:narrator->hale | 1:narrator->hale | 1:narrator->hale
- google/gemma-4-26b-a4b-it [reasoningoff] / label
  - s04: 1:narrator->mara 2:narrator->mara | 1:narrator->mara 2:narrator->mara | 1:narrator->mara 2:narrator->mara
  - s10: 1:narrator->mara 2:ren->mara | 1:narrator->mara | 1:narrator->mara
  - s13: 1:narrator->mara 2:narrator->ren | 1:narrator->mara 2:narrator->ren | 1:narrator->mara 2:narrator->ren
  - s14: 2:mara->narrator 3:hale->mara
  - s18: 8:ren->narrator | 8:ren->narrator | 5:narrator->teo
  - s19: 1:narrator->hale 2:hale_jr->hale | 1:narrator->hale | 1:narrator->hale
- google/gemma-4-26b-a4b-it [reasoningoff] / label (last JSON object)
  - s04: 1:narrator->mara 2:narrator->mara | 1:narrator->mara 2:narrator->mara | 1:narrator->mara 2:narrator->mara
  - s10: 1:narrator->mara 2:ren->mara | 1:narrator->mara | 1:narrator->mara
  - s13: 1:narrator->mara 2:narrator->ren | 1:narrator->mara 2:narrator->ren | 1:narrator->mara 2:narrator->ren
  - s14: 2:mara->narrator 3:hale->mara
  - s18: 8:ren->narrator | 8:ren->narrator | 5:narrator->teo
  - s19: 1:narrator->hale 2:hale_jr->hale | 1:narrator->hale | 1:narrator->hale
- qwen/qwen4-35b-a3b / tagcopy
  - s05: 3:ren->narrator | 3:ren->narrator
  - s07: 2:mara->narrator | 2:mara->narrator | 2:mara->narrator
  - s08: 2:mara->narrator
  - s14: 2:mara->narrator 3:hale->narrator
  - s15: 3:ilse->teo 4:teo->ilse | 3:ilse->narrator 4:teo->narrator
  - s16: 4:ilse->narrator 6:teo->narrator | 4:ilse->narrator 6:teo->narrator
  - s17: 3:brann->narrator 7:teo->narrator 9:ilse->narrator | 1:orsa->narrator 2:brann->narrator 3:brann->narrator 4:mara->narrator 5:ren->narrator 6:teo->narrator 7:teo->narrator 8:ilse->narrator 9:ilse->narrator
  - s19: 1:narrator->hale | 1:narrator->hale | 1:narrator->hale
  - s21: 1:kael->narrator 2:brann->narrator | 1:kael->narrator 2:brann->narrator
- qwen/qwen4-35b-a3b / tagcopy (lenient parse)
  - s05: 3:ren->narrator | 3:ren->narrator
  - s08: 2:mara->ren
  - s14: 2:mara->narrator 3:hale->narrator
  - s15: 3:ilse->teo 4:teo->ilse | 3:ilse->narrator 4:teo->narrator
  - s16: 6:teo->narrator | 6:teo->narrator
  - s17: 7:teo->narrator 9:ilse->narrator | 1:orsa->narrator 2:brann->narrator 3:brann->narrator 4:mara->narrator 5:ren->narrator 6:teo->narrator 7:teo->narrator 8:ilse->narrator 9:ilse->narrator
  - s19: 1:narrator->hale | 1:narrator->hale | 1:narrator->hale
  - s21: 1:kael->narrator 2:brann->narrator | 1:kael->narrator 2:brann->narrator
- qwen/qwen4-35b-a3b / label
  - s19: 1:narrator->hale | 1:narrator->hale | 1:narrator->hale
- qwen/qwen4-35b-a3b / label (last JSON object)
  - s19: 1:narrator->hale | 1:narrator->hale | 1:narrator->hale
