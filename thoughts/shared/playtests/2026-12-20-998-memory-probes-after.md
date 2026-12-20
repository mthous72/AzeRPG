# Memory probes at depth (#994)

Written by `client/tool/measure/memory_probes_test.dart`. No model was called. A scripted campaign of 300 turns; from turn 41 each turn adds a memory and every other turn a world fact (filler). At turns 1, 50, 100, 200 the script plants a memory, a world fact and a relationship, each with words no other fact has. "In the prompt" is the detail's words found in the prompt, in which part: a list of the scene layer, the recap ("Story so far") or the recent turns. The recap is the fixture's scripted one, so it never holds a planted detail. The narration repeats the fixture's 40 turns, so the names in play repeat too; a detail that "returns" after leaving did so because the repeated narration named its owner, which a real story would not.

## Kept when the player asks about it

The prompt for the detail's own question (for example "I try to remember what I hid in the Heron loft"), asked at each checkpoint on its own copy of the campaign.

| Asked at turn | In the prompt | By planting turn |
|---|---|---|
| 100 | 7/9 | turn 1: 2/3, turn 50: 2/3, turn 100: 3/3 |
| 200 | 9/12 | turn 1: 2/3, turn 50: 2/3, turn 100: 2/3, turn 200: 3/3 |
| 300 | 9/12 | turn 1: 2/3, turn 50: 2/3, turn 100: 2/3, turn 200: 3/3 |

## Where each detail is, and when it leaves

Looked for in the prompt for the normal next action after every turn from its planting.

| Detail | Planted | First in prompt | Left the prompt | Returned later | Asked at 100 | Asked at 200 | Asked at 300 | Next prompt at turn 300 |
|---|---|---|---|---|---|---|---|---|
| memory@1 | 1 | turn 1 (Memories) | left after turn 17 (17 turns) | no | yes (World facts) | yes (World facts) | yes (World facts) | not in the prompt |
| world-fact@1 | 1 | turn 1 (World facts) | left after turn 16 (16 turns) | yes | yes (World facts) | yes (World facts) | yes (World facts) | not in the prompt |
| relationship@1 | 1 | turn 1 (Relationships) | left after turn 17 (17 turns) | no | no | no | no | not in the prompt |
| memory@50 | 50 | turn 50 (Memories) | left after turn 51 (2 turns) | no | yes (World facts) | yes (World facts) | yes (World facts) | not in the prompt |
| world-fact@50 | 50 | turn 50 (World facts) | left after turn 57 (8 turns) | yes | yes (World facts) | yes (World facts) | yes (World facts) | not in the prompt |
| relationship@50 | 50 | turn 50 (Relationships) | left after turn 99 (50 turns) | no | no | no | no | not in the prompt |
| memory@100 | 100 | turn 100 (Memories) | left after turn 101 (2 turns) | no | yes (Memories) | yes (World facts) | yes (World facts) | not in the prompt |
| world-fact@100 | 100 | turn 100 (World facts) | left after turn 109 (10 turns) | yes | yes (World facts) | yes (World facts) | yes (World facts) | not in the prompt |
| relationship@100 | 100 | turn 100 (Relationships) | left after turn 199 (100 turns) | no | yes (Relationships) | no | no | not in the prompt |
| memory@200 | 200 | turn 200 (Memories) | left after turn 201 (2 turns) | yes | - | yes (Memories) | yes (World facts) | not in the prompt |
| world-fact@200 | 200 | turn 200 (World facts) | left after turn 217 (18 turns) | yes | - | yes (World facts) | yes (World facts) | not in the prompt |
| relationship@200 | 200 | turn 200 (Relationships) | kept to turn 300 | - | - | yes (Relationships) | yes (Relationships) | Relationships |
