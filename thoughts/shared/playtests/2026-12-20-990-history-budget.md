# Token usage of the long campaign (#985)

Written by `client/tool/measure/token_usage_test.dart`. No model was called. Limits in the engine: history 8 turns within 3000 tokens; story summary every 10 turns, input up to 24000, output up to 1500 tokens.

## 1. Where the tokens go as the campaign grows

The prompt for the next turn after turn N, in estimated tokens (1 token = 4 characters). A layer that is still growing at the last column has no cap.

| Layer | T10 | T25 | T50 | T100 | T200 |
|---|---|---|---|---|---|
| system/engine | 2191 | 2191 | 2191 | 2191 | 2191 |
| system/sx5 | 97 | 97 | 97 | 97 | 97 |
| system/rules | 59 | 59 | 59 | 59 | 59 |
| system/safety | 64 | 64 | 64 | 64 | 64 |
| system/this turn | 412 | 444 | 444 | 444 | 444 |
| user/campaign | 32 | 32 | 32 | 32 | 32 |
| user/character | 46 | 46 | 46 | 46 | 46 |
| user/scene | 582 | 966 | 1005 | 1000 | 1001 |
| user/Story so far | 645 | 1317 | 1147 | 1104 | 1083 |
| user/Recent turns | 1749 | 1689 | 1749 | 1714 | 1710 |
| user/text | 31 | 31 | 31 | 31 | 31 |
| **Total** | **5944** | **6973** | **6901** | **6818** | **6794** |

No layer grew by more than 10% between turn 100 and turn 200: every layer is capped.

### Memory in the context

The Last prompt view shows the whole scene layer as one number. Its lists, split here, are what the story remembers: pinned facts, memories, relationships and world facts are capped at 6 pinned and 8 of each kind (`campaign_facts.dart`), and places at 12. "Recap" is the Story so far layer, the older turns rolled into a summary; "Recent chat" is the latest turns word for word.

| Part | T10 | T25 | T50 | T100 | T200 |
|---|---|---|---|---|---|
| Cast and other text | 218 | 218 | 218 | 218 | 218 |
| Pinned facts | 58 | 58 | 58 | 58 | 58 |
| Memories | 54 | 133 | 138 | 138 | 138 |
| Relationships | 21 | 58 | 73 | 73 | 73 |
| World facts | 70 | 202 | 207 | 205 | 207 |
| Current place | 8 | 7 | 8 | 8 | 8 |
| Places | 149 | 286 | 300 | 297 | 296 |
| **Facts and places (scene layer)** | **582** | **966** | **1005** | **1000** | **1001** |
| Recap (Story so far) | 645 | 1317 | 1147 | 1104 | 1083 |
| Recent chat (Recent turns) | 1749 | 1689 | 1749 | 1714 | 1710 |
| **Memory, all (facts + recap)** | **1227** (21%) | **2283** (33%) | **2152** (31%) | **2104** (31%) | **2084** (31%) |

## 2. What a turn costs in total

Over a 200-turn campaign: 19 story summary requests (one per 10 turns). Input is what the provider charges as prompt, output what it charges as completion. The reply is the narration only (the proposals add a little); the outline and character card tasks are one-off and not replayed.

| Part | Tokens, whole campaign | Per turn | Share of input+output |
|---|---|---|---|
| Story prompt (input) | 1361261 | 6806 | 93% |
| Reply (output) | 39348 | 196 | 3% |
| Story summary requests (input) | 60655 | 303 | 4% |
| Story summaries written (output) | 9781 | 49 | 1% |

| Summary request after turn | Covers | Request tokens | Summary tokens |
|---|---|---|---|
| 17 | 10 new turns | 2779 | 493 |
| 27 | 10 new turns | 3143 | 506 |
| 37 | 10 new turns | 3165 | 549 |
| 47 | 10 new turns | 3229 | 493 |
| 57 | 10 new turns | 3302 | 506 |
| 107 | 10 new turns | 3222 | 493 |
| 157 | 10 new turns | 3168 | 549 |

## 6. What a provider could cache

The system message before the `[this turn]` layer is identical at turns 10, 25, 50, 100, 200 (checked), so a provider that caches a request prefix can reuse it. Everything after it changes each turn.

|  | Tokens | Share of the turn-200 prompt |
|---|---|---|
| Identical every turn | 2420 | 36% |
| Changes each turn | 4374 | 64% |

Whether a given provider honours that prefix, and whether the request layout marks it for providers that need an explicit cache hint, is a question for the provider docs and a real request, not for this replay.

## 4. Recent turns: budget against memory kept

Turn 41 of the 40-turn fixture. "Reply length" is how long each reply is: x1 is the fixture's own (about 195 tokens), x3 is three scripted replies joined, to stand for a model that writes more. The history holds at most 8 turns within the budget. "Probes in prompt" counts the early facts found anywhere in the next prompt, "Recall" the six late questions whose answer is in their prompt. A saving that drops a probe needs a reason (#985).

| Reply length | History budget | Turns in history | Recent turns tokens | Prompt tokens | Probes in prompt | Recall |
|---|---|---|---|---|---|---|
| x1 | 3000 | 8 | 1710 | 6850 | 10/16 | 4/6 |
| x1 | 2000 | 6 | 1274 | 6006 | 10/16 | 4/6 |
| x1 | 1500 | 4 | 861 | 5504 | 10/16 | 4/6 |
| x1 | 1000 | 2 | 437 | 5003 | 10/16 | 4/6 |
| x1 | 500 | 0 | 1 | 4500 | 10/16 | 4/6 |
| x3 | 3000 | 5 | 1911 | 7003 | 11/16 | 3/6 |
| x3 | 2000 | 4 | 1308 | 6003 | 11/16 | 3/6 |
| x3 | 1500 | 3 | 681 | 5501 | 11/16 | 3/6 |
| x3 | 1000 | 1 | 451 | 5000 | 11/16 | 3/6 |
| x3 | 500 | 0 | 1 | 4500 | 10/16 | 3/6 |
| x5 | 3000 | 6 | 2161 | 7003 | 12/16 | 3/6 |
| x5 | 2000 | 5 | 1105 | 6001 | 12/16 | 3/6 |
| x5 | 1500 | 4 | 951 | 5500 | 12/16 | 3/6 |
| x5 | 1000 | 2 | 451 | 5000 | 11/16 | 3/6 |
| x5 | 500 | 0 | 1 | 4500 | 10/16 | 3/6 |

## 8. Memory loss: where each early detail leaves the prompt

Each of the fixture's planted details, looked for in the next prompt after every turn up to turn 200. Turns past 40 add a new memory each turn and a new world fact every other turn (filler with its own words), so the lists fill and the caps choose. "At turn 200" and "First/Last in prompt" say which part of the prompt holds the detail: a list of the scene layer, the recap ("Story so far") or the recent turns. "Still stored" is whether the campaign still has it. This is a replay: the narration is scripted, so the recap is the scripted one, not a model's. The caps are 6 pinned facts, 8 of each other kind and 12 places.

| Detail | Kind | Planted (turn) | First in prompt | Last in prompt | At turn 200 | Still stored | What happened |
|---|---|---|---|---|---|---|---|
| first-storm | event | 1 | 1 (Recent turns) | after turn 171 | not in the prompt | yes | the recap was rewritten without it |
| silver-gate | known_place | 2 | 2 (Places) | - | Places | yes | kept to the end |
| gate-password | world_fact | 3 | 3 (World facts) | - | World facts | yes | kept to the end |
| maren-arrives | event | 3 | 3 (Recent turns) | after turn 174 | not in the prompt | yes | the recap was rewritten without it |
| edrin-trust | relationship | 4 | 4 (Relationships) | - | Relationships | yes | kept to the end |
| maren-debt | memory | 5 | 5 (Memories) | after turn 18 | not in the prompt | yes | pushed out of its list (8 listed before, cap 8) |
| lighthouse-fire | world_fact | 6 | 6 (World facts) | - | World facts | yes | kept to the end |
| drowned-chapel | hidden_place | 7 | 7 (this turn) | - | this turn | yes | director only |
| brann-oath | memory | 8 | 8 (Memories) | - | Memories | yes | kept to the end |
| cora-route | known_place | 9 | 9 (Places) | after turn 173 | not in the prompt | yes | pushed out of its list (12 listed before, cap 12) |
| clerk-name | world_fact | 1 | 1 (World facts) | after turn 14 | not in the prompt | yes | pushed out of its list (8 listed before, cap 8) |
| ari-promise | memory | 2 | 2 (Pinned facts) | - | Pinned facts | yes | kept to the end |
| edrin-secret | memory | 4 | 4 (Pinned facts) | - | Pinned facts | yes | kept to the end |
| hidden-key | memory | 5 | 5 (Memories) | after turn 21 | not in the prompt | yes | pushed out of its list (8 listed before, cap 8) |
| keeper-tide | hidden_fact | 7 | 7 (this turn) | - | this turn | yes | director only |
| maren-lore | hidden_lore | 0 | 1 (this turn) | - | this turn | yes | director only |

16 of 16 details were in the prompt at some turn. Where each one was, turn by turn:

- `first-storm`: T1 Recent turns -> T9 Story so far -> T15 not in the prompt -> T41 Recent turns -> T49 Story so far -> T52 not in the prompt -> T81 Recent turns -> T89 Story so far -> T92 not in the prompt -> T121 Recent turns -> T129 Story so far -> T132 not in the prompt -> T161 Recent turns -> T169 Story so far -> T172 not in the prompt
- `silver-gate`: T2 Places
- `gate-password`: T3 World facts
- `maren-arrives`: T3 Recent turns -> T11 Story so far -> T17 not in the prompt -> T43 Recent turns -> T51 Story so far -> T55 not in the prompt -> T83 Recent turns -> T91 Story so far -> T95 not in the prompt -> T123 Recent turns -> T131 Story so far -> T135 not in the prompt -> T163 Recent turns -> T171 Story so far -> T175 not in the prompt
- `edrin-trust`: T4 Relationships
- `maren-debt`: T5 Memories -> T19 not in the prompt
- `lighthouse-fire`: T6 World facts -> T16 not in the prompt -> T40 World facts -> T45 not in the prompt -> T46 World facts -> T51 not in the prompt -> T80 World facts -> T85 not in the prompt -> T86 World facts -> T91 not in the prompt -> T120 World facts -> T125 not in the prompt -> T126 World facts -> T131 not in the prompt -> T160 World facts -> T165 not in the prompt -> T166 World facts -> T171 not in the prompt -> T200 World facts
- `drowned-chapel`: T7 this turn
- `brann-oath`: T8 Memories -> T44 not in the prompt -> T48 Memories -> T84 not in the prompt -> T88 Memories -> T124 not in the prompt -> T128 Memories -> T164 not in the prompt -> T168 Memories
- `cora-route`: T9 Places -> T25 not in the prompt -> T49 Places -> T54 not in the prompt -> T89 Places -> T94 not in the prompt -> T129 Places -> T134 not in the prompt -> T169 Places -> T174 not in the prompt
- `clerk-name`: T1 World facts -> T15 not in the prompt
- `ari-promise`: T2 Pinned facts
- `edrin-secret`: T4 Pinned facts
- `hidden-key`: T5 Memories -> T22 not in the prompt
- `keeper-tide`: T7 this turn
- `maren-lore`: T1 this turn

## 7. What each setting adds

Turn 41 of the 40-turn fixture with one setting changed. The campaign's own text (story tone, world rules, custom instructions, house rules) is the player's and costs about one token per 4 characters, so it is not listed. A game master story has its own script (`fixtures/campaigns/game-master`) and is not compared here.

| Setting | System tokens | Prompt tokens | Change | By layer |
|---|---|---|---|---|
| Unchanged fixture (narrative, NPC rules, starting prompts) | 2871 | 6850 | 0 | - |
| NPC behaviour rules off | 2713 | 6692 | -158 | engine -157 |
| Starting prompts off | 2871 | 6850 | 0 | - |
| Play style D&D 5e (dice checks) instead of narrative | 3173 | 7152 | +302 | engine -1, rules -41, this turn +346 |
| Content limits stored (fade to black) | 2936 | 6915 | +65 | safety +66 |
| Explicit mode on, heat style standard | 2950 | 6929 | +79 | safety +79 |
| Explicit mode on, heat style lean | 2947 | 6926 | +76 | safety +76 |
| Explicit mode on, heat style craft | 3041 | 7020 | +170 | safety +171 |

