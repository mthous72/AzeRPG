# Memory search prototype (#996)

Written by `client/tool/measure/memory_search_test.dart`. No model was called and nothing in the engine changed.

Visible stored facts: turn 100: 131, turn 200: 281, turn 300: 431.

| Turn | Recall question | In the prompt today | Recency rank (newest = 1) | Search rank, action only | Search rank, action + last 2 turns | Tokens, top 3 / top 5 |
|---|---|---|---|---|---|---|
| 100 | gate-password | yes | 50 of 52 | 1 | 12 | 3: 34, 5: 64 |
| 100 | maren-debt | no | 73 of 75 | 1 | 18 | 3: 34, 5: 64 |
| 100 | clerk-name | no | 51 of 52 | 1 | 4 | 3: 34, 5: 64 |
| 100 | ari-promise | yes | 75 of 75 | 1 | 2 | 3: 49, 5: 76 |
| 100 | edrin-secret | yes | 74 of 75 | 2 | 28 | 3: 34, 5: 64 |
| 100 | hidden-key | no | 72 of 75 | 1 | 7 | 3: 34, 5: 66 |
| 200 | gate-password | yes | 100 of 102 | 1 | 7 | 3: 39, 5: 78 |
| 200 | maren-debt | no | 173 of 175 | 1 | 2 | 3: 39, 5: 78 |
| 200 | clerk-name | no | 101 of 102 | 1 | 3 | 3: 39, 5: 65 |
| 200 | ari-promise | yes | 175 of 175 | 1 | 2 | 3: 51, 5: 77 |
| 200 | edrin-secret | yes | 174 of 175 | 2 | 5 | 3: 39, 5: 78 |
| 200 | hidden-key | no | 172 of 175 | 1 | 5 | 3: 39, 5: 70 |
| 300 | gate-password | yes | 150 of 152 | 1 | 8 | 3: 53, 5: 94 |
| 300 | maren-debt | no | 273 of 275 | 1 | 7 | 3: 53, 5: 94 |
| 300 | clerk-name | no | 151 of 152 | 1 | 6 | 3: 53, 5: 94 |
| 300 | ari-promise | yes | 275 of 275 | 1 | 2 | 3: 53, 5: 94 |
| 300 | edrin-secret | yes | 274 of 275 | 2 | 5 | 3: 53, 5: 94 |
| 300 | hidden-key | no | 272 of 275 | 1 | 7 | 3: 53, 5: 94 |

Search time over the stored facts, one query each (microseconds): median 2079, max 8653.
