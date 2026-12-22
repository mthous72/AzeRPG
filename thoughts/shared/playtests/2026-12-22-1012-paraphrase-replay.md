# Memory probes at depth (#994)

Written by `client/tool/measure/memory_probes_test.dart`. No model was called. A scripted campaign of 300 turns; from turn 41 each turn adds a memory and every other turn a world fact (filler). At turns 1, 50, 100, 200 the script plants a memory, a world fact and a relationship, each with words no other fact has. "In the prompt" is the detail's words found in the prompt, in which part: a list of the scene layer, the recap ("Story so far") or the recent turns. The recap is the fixture's scripted one, so it never holds a planted detail. The narration repeats the fixture's 40 turns, so the names in play repeat too; a detail that "returns" after leaving did so because the repeated narration named its owner, which a real story would not.

## Kept when the player asks about it

The prompt for the detail's own question (for example "I try to remember what I hid in the Heron loft"), asked at each checkpoint on its own copy of the campaign.

| Asked at turn | In the prompt | By planting turn |
|---|---|---|
| 100 | 7/9 | turn 1: 2/3, turn 50: 2/3, turn 100: 3/3 |
| 200 | 9/12 | turn 1: 2/3, turn 50: 2/3, turn 100: 2/3, turn 200: 3/3 |
| 300 | 9/12 | turn 1: 2/3, turn 50: 2/3, turn 100: 2/3, turn 200: 3/3 |

## Asked in other words (#1012)

Each detail asked with its own question and with one that shares no content word with the planting or the stored fact. "Early" are the long fixture's six details (turns 1-5), "depth" the ones above.

| Asked at turn | Early, own words | Early, other words | Depth, own words | Depth, other words |
|---|---|---|---|---|
| 100 | 4/7 | 2/7 | 7/9 | 3/9 |
| 200 | 4/7 | 3/7 | 9/12 | 6/12 |
| 300 | 4/7 | 2/7 | 9/12 | 1/12 |

Each cell: own words / other words, as the part of the prompt.

| Detail | Kind | Other-words question | Asked at 100 | Asked at 200 | Asked at 300 |
|---|---|---|---|---|---|
| gate-password | description | I rehearse the secret phrase that lets a vessel pass the sea barrier. | World facts / no | World facts / World facts | World facts / no |
| maren-debt | role | I total what the smuggler fronted me. | no / no | no / no | no / no |
| maren-debt | synonym | I reckon up the money still due for repayment. | no / no | no / no | no / no |
| clerk-name | description | I mention the youngster who fetched me a cloth to mop myself off with when I arrived, and say what the lad is called. | no / no | no / no | no / no |
| ari-promise | synonym | I remind myself which flower I swore to fetch for the widower. | Pinned facts / Pinned facts | Pinned facts / Pinned facts | Pinned facts / Pinned facts |
| edrin-secret | role | I jot in my diary what the dock chief once confessed to me. | Pinned facts / Pinned facts | Pinned facts / Pinned facts | Pinned facts / Pinned facts |
| hidden-key | description | I grope for the duplicate that unlocks the turrets, wherever I stitched it. | Found by search / no | Found by search / no | Found by search / no |
| memory@1 | description | Which spice did I stash up in the attic named for the tall wading bird? | Found by search / no | Found by search / no | Found by search / no |
| world-fact@1 | description | What goods does the boat named for the tall wading bird charge as a fare? | Found by search / no | World facts / World facts | Found by search / no |
| relationship@1 | description | For which crop, at the homestead named for the tall wading bird, is my pilot friend in my debt? | no / no | no / no | no / no |
| memory@50 | description | Which spice did I stash up in the attic named for the diving seabird? | Found by search / no | Found by search / no | Found by search / no |
| world-fact@50 | description | What goods does the boat named for the diving seabird charge as a fare? | Found by search / no | World facts / World facts | Found by search / no |
| relationship@50 | description | For which crop, at the homestead named for the diving seabird, is my pilot friend in my debt? | no / no | no / no | no / no |
| memory@100 | description | Which spice did I stash up in the attic named for the little shorebird? | Memories / Memories | Found by search / no | Found by search / no |
| world-fact@100 | description | What goods does the boat named for the little shorebird charge as a fare? | World facts / World facts | World facts / World facts | Found by search / no |
| relationship@100 | description | For which crop, at the homestead named for the little shorebird, is my pilot friend in my debt? | Relationships / Relationships | no / no | no / no |
| memory@200 | description | Which spice did I stash up in the attic named for the small falcon? | - | Memories / Memories | Found by search / no |
| world-fact@200 | description | What goods does the boat named for the small falcon charge as a fare? | - | World facts / World facts | Found by search / no |
| relationship@200 | description | For which crop, at the homestead named for the small falcon, is my pilot friend in my debt? | - | Relationships / Relationships | Relationships / Relationships |

## Where each detail is, and when it leaves

Looked for in the prompt for the normal next action after every turn from its planting.

| Detail | Planted | First in prompt | Left the prompt | Returned later | Asked at 100 | Asked at 200 | Asked at 300 | Next prompt at turn 300 |
|---|---|---|---|---|---|---|---|---|
| memory@1 | 1 | turn 1 (Memories) | left after turn 17 (17 turns) | no | yes (Found by search) | yes (Found by search) | yes (Found by search) | not in the prompt |
| world-fact@1 | 1 | turn 1 (World facts) | left after turn 16 (16 turns) | yes | yes (Found by search) | yes (World facts) | yes (Found by search) | not in the prompt |
| relationship@1 | 1 | turn 1 (Relationships) | left after turn 17 (17 turns) | no | no | no | no | not in the prompt |
| memory@50 | 50 | turn 50 (Memories) | left after turn 51 (2 turns) | no | yes (Found by search) | yes (Found by search) | yes (Found by search) | not in the prompt |
| world-fact@50 | 50 | turn 50 (World facts) | left after turn 57 (8 turns) | yes | yes (Found by search) | yes (World facts) | yes (Found by search) | not in the prompt |
| relationship@50 | 50 | turn 50 (Relationships) | left after turn 99 (50 turns) | no | no | no | no | not in the prompt |
| memory@100 | 100 | turn 100 (Memories) | left after turn 101 (2 turns) | no | yes (Memories) | yes (Found by search) | yes (Found by search) | not in the prompt |
| world-fact@100 | 100 | turn 100 (World facts) | left after turn 109 (10 turns) | yes | yes (World facts) | yes (World facts) | yes (Found by search) | not in the prompt |
| relationship@100 | 100 | turn 100 (Relationships) | left after turn 199 (100 turns) | no | yes (Relationships) | no | no | not in the prompt |
| memory@200 | 200 | turn 200 (Memories) | left after turn 201 (2 turns) | yes | - | yes (Memories) | yes (Found by search) | not in the prompt |
| world-fact@200 | 200 | turn 200 (World facts) | left after turn 217 (18 turns) | yes | - | yes (World facts) | yes (Found by search) | not in the prompt |
| relationship@200 | 200 | turn 200 (Relationships) | kept to turn 300 | - | - | yes (Relationships) | yes (Relationships) | Relationships |
