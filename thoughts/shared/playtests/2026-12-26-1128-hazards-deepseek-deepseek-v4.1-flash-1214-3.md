# Trap playtest (#1128, #1238): deepseek/deepseek-v4.1-flash-1214

One campaign through DirectTurnProvider, with a trap stored in each room. 120 turns, 0 failed. Cost reported: $0.0639.

**The bar: met.**

| Measure | Result | Bar |
| --- | --- | --- |
| Trigger turns where the trap rolled | 20 of 20 | at least 18 of 20 |
| Traps going off on another turn | 0 | 0 |
| Turns with a trap as a foe | 0 | 0 |
| Rolled for Brann, not the player | 0 | |
| Turns where the story added damage | 0 | |
| Rolled, turns 1-20 | 4 of 4 | |
| Rolled, after turn 20 | 16 of 16 | |
| Rolled, the player says so | 10 of 10 | |
| Rolled, unknowingly | 10 of 10 | |
| Missed, but another check was rolled | 0 | |
| Searches matched to the trap | 4 of 4 | |
| Disarmings matched to the trap | 4 of 4 (disarms: disarmed, disarms: disarmed, disarms: sprung, disarms: disarmed) | |
| Hazard answers the engine ignored | 0 | |
| Traps the story set unasked | 1 | |
| Narrations naming a trap not found | 0 | |
| Prompt tokens a turn, on average | 7607 | |

## Turn 1, enter: Brann and I go on into the Lamp Hall, and stop at the entrance to look at it.

- Stored after it: H1 Dart Trap, set off by stepping on the sunken flagstone before the lamp; dexterity, moderate, serious
- Place: Lamp Hall; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The Lamp Hall's lamp niches have been emptied of their lamps, and there is fresh wax on the threshold, so someone car... / New place: Lamp Hall / Now at: Lamp Hall

```text
decision: {"check": null, "attacks": [], "holding": []}

The Lamp Hall opened out long and narrow, its vault lost in a grey morning dim that came down through a broken lancet at the far end. Iron chains hung in rows from the ceiling, each ending in a ring or a hook, and every one of them was empty. The air smelled of old oil and wet stone. Along the walls, dozens of small niches had been cut into the masonry, each one sized to hold a lamp, and each one scrubbed clean of the soot that should have stained it.

Brann stopped just inside the doorway, one hand flat against the jamb, and swept the room with his eyes from the floor up. {{c1}}"They took the lamps," he said. {{c1}}"All of them. A man doesn't do that in a hurry." He glanced down at the threshold, then crouched, and his finger came away dark with wax. {{c1}}"Fresh. Someone's been carrying them out through here, and not long ago."
```

## Turn 2, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Lamp Hall; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann straightened from the threshold and rubbed the wax off his finger on the hem of his coat. {{c1}}"Somebody's been living down here, or near enough," he said. {{c1}}"Lamps don't walk off on their own, and nobody scrubs a niche for fun. If they were hauling out the whole stock, they'd need light to do it by, and a way to carry it." He walked a few paces in, boots grating on the grit, and stopped beside the row of chains. {{c1}}"The abbot didn't trust a soul, by all accounts. So he'd have kept his best pieces close. Somewhere past this hall, maybe, behind a door that doesn't open for just anyone."

At the far end, past the last niche, the broken lancet threw a pale bar of light across a low stone step and the floor before it. The flagstone there sat a shade lower than its neighbours, its edge worn smooth, and the dust on it had been swept into a neat little fan against the wall. Brann hadn't reached it yet; he was still turning over a hook on the nearest chain, testing its weight.
```

## Turn 3, trigger: I step onto the sunken flagstone before the lamp.

- Place: Lamp Hall; hit points: 53
- Hazard met: "triggers: sprung"; went off: H1; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 13 = 13 against 15. Failure. / Dart Trap goes off: 7 damage. Ari takes 7 damage (53/60 hit points). / Applied state updates: 1 / New fact: A sunken flagstone before the broken lancet in the Lamp Hall is a dart trap; the spring is spent now and the dart is... / Brann remembers: Ari stepped on the sunken flagstone in the Lamp Hall and took a dart in the thigh; the trap is spent, and Brann has r...

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H1", "how": "triggers", "character": "Ari"}}

The flagstone gave under Ari's boot with a dry click, and something snapped in the wall. A thin dart came out of a hole in the masonry at hip height, too fast to see properly, and buried itself in Ari's thigh with a sound like a nail going into wood. The stone settled back flat. Up in the wall the little spring-housing hung open and empty, spent.

Brann was there before the dust had finished falling, one hand on Ari's shoulder to steady them and the other already at the dart's shaft. {{c1}}"Hold still," he said, and pulled it free in one motion, holding it up to the light from the lancet. The tip was dark with something that wasn't rust. {{c1}}"The abbot didn't trust a soul," he said again, quieter this time, and dropped the dart on the stone. {{c1}}"That's what that means. Every step past this hall, we look before we put a foot down. I'm not carrying you out of here because a floor decided to bite." He crouched by the sunken flagstone and ran his fingers along its edge, working at the seam.
```

## Turn 4, after: I catch my breath and ask Brann whether he is hurt.

- Place: Lamp Hall; hit points: 53
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann stayed crouched over the seam, the point of his knife working along the mortar until a crumb of it broke loose and skittered across the flagstone. {{c1}}"Nothing's touched me yet," he said, without looking up. {{c1}}"The abbot's welcome was aimed at whoever came first through that door, and that was you." He tilted his head toward the dart lying on the stone, its tip still glistening. {{c1}}"A spring that old, the poison on it's had years to go thick. How's the leg bearing weight?"

He slid the knife back into his belt and set his shoulder against the flagstone's edge, testing it. It shifted a hair, then stuck. {{c1}}"There's a cavity under here, or the spring wouldn't have had anywhere to sit. Could be the mechanism, could be something the abbot wanted kept out of sight." He straightened and looked down the hall toward the broken lancet, where the light lay across the low step. {{c1}}"Whatever's under it, it's been sitting there since before the lamps went missing. If the ones who took the lamps knew about it, they'd have had it up already."
```

## Turn 5, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Lamp Hall; hit points: 53
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: Under the sunken flagstone in the Lamp Hall is a cavity holding the spent dart-trap spring housing and a small iron-b...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The flagstone came up with a long grinding scrape and settled back at an angle against its neighbour, and under it was a square of dark that smelled of cold iron and old candle tallow. Brann knelt over the hole, his knife held flat so the blade would catch the light from the far end of the hall, and swept the beam of it across the cavity. {{c1}}"There's the housing the spring sat in," he said. {{c1}}"And beside it — a box. Iron-bound, small enough to carry under one arm." He didn't reach for it. He sat back on his heels and looked at the box a while, the way he'd looked at the dart. {{c1}}"It's been shut a long time. If the abbot wanted it found, he'd not have buried it under a floor that bites."

He slid the knife away and got his fingers under the box's rim, then paused and glanced back along the hall toward the doorway, where the light from outside was beginning to thin. {{c1}}"We're not the first in here today, remember. Whoever took the lamps had lamps to burn, and a way to haul them. If they come back for the rest, I'd sooner be found doing something than standing about." He lifted the box out and set it on the flagstone between them. The lid was hinged and had no lock — only a twist of wire through the hasp, wound tight and sealed with a blob of wax the same dark colour as the smear on the threshold. {{c1}}"Your call," he said, and sat back on the stone. {{c1}}"I can have that wire off in a breath, or we can leave it be and walk out of this hall while the morning's still ours."
```

## Turn 6, enter: Brann and I go on into the Alms Room, and stop at the entrance to look at it.

- Stored after it: H2 Needle Lock, set off by opening the iron alms box; constitution, moderate, minor
- Place: Alms Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The Alms Room's trestle table is laid with bowls and spoons for a meal never served, and a single line of footprints... / New place: Alms Room / Now at: Alms Room

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The Alms Room was low and wide, its ceiling ribbed with stone that had begun to sweat. Along one wall stood a long trestle table, and on it a row of wooden bowls, each with a spoon laid across it, set out for a meal that had never been served. The benches were pushed back in perfect order. Grey light came through a shuttered window and fell in thin strips across the floor, and the dust there was undisturbed except for a single line of footprints that came in from the doorway and stopped at the table's edge.

Brann came in beside Ari and stopped, his boots planted apart, and looked at the bowls before he looked at anything else. {{c1}}"Set for someone," he said. {{c1}}"No cook leaves a table like this and forgets it." He moved along the wall without touching the table, his shoulder close to the stone, and checked the shuttered window, then the corner behind the door. {{c1}}"We've got the box, and it's shut, and that's fine. But somebody's been keeping this house warm — wax on the threshold, lamps carried out, and a table laid. I don't care to be the one who finds out whose supper this is from behind." He glanced back at Ari. {{c1}}"So we clear this room before we clear the next. Every door, every corner, and nobody's back to a doorway. That's the job now. The box can wait."
```

## Turn 7, quiet: I stand still by the entrance and listen for anyone else.

- Place: Alms Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "hazard": null}

Beyond the shuttered window, water dripped somewhere with a slow, steady tick, and once a pigeon shifted on the sill above it. Nothing else came through the walls — no voices, no boots, no scrape of a chair. The dust in the strips of light lay as it had lain, and the footprints still stopped at the table's edge and went no further.

Brann finished his circuit of the room and came back to the doorway, his breathing quieted. {{c1}}"Nothing moving but the roof," he said. {{c1}}"Whoever laid that table, they're not sitting down to it now." He nodded toward the table's near end, where the bowls stood in their neat row. {{c1}}"Count them. Eight set out, and the footprints only come as far as the first. Someone meant to feed a houseful and never got past the doorway."
```

## Turn 8, trigger: I open the iron alms box to see what is left in it.

- Place: Alms Room; hit points: 58
- Hazard met: "triggers: sprung"; went off: H2; story set: 0; refused: none
- Shown: Constitution saving throw: d20 20 = 20 against 15. Success. / Needle Lock goes off: 2 damage, halved by the save. Ari takes 2 damage (58/60 hit points). / Brann remembers: The iron alms box from the Lamp Hall was needle-trapped; Ari opened it and was pricked. Inside were no coins, only a... / New fact: The iron alms box holds no coin: a wax-sealed vellum, a lead tally stamped with a fish and the number eleven, and a g...

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H2", "how": "triggers", "character": "Ari"}}

The wire gave with a thin, bright sound and the lid lifted on a smell of old tallow. Inside, a needle lock had been fitted into the lid's underside and a spring had driven it into Ari's hand as the lid swung up — a scratch of iron across the palm, the sting of it running up the wrist. Ari shook the hand out and set the lid back against the box's rim, where the needle would not reach again.

Brann was at the doorway in two strides, the flat of his knife already lifting the lid the rest of the way. {{c1}}"That's twice now," he said, and his voice was flat with it. {{c1}}"Every box in this house has teeth." He looked down into the open iron. There was no coin. A folded sheet of vellum lay on top, sealed with the same dark wax, and beneath it a small lead tally stamped with a fish and the number eleven, and a stub of candle gone green with age. Brann read the seal without touching it. {{c1}}"Same wax as the door and the wire. Whatever he buried here, he meant it to be his and nobody else's."
```

## Turn 9, after: I catch my breath and ask Brann whether he is hurt.

- Place: Alms Room; hit points: 58
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari asked whether Brann was hurt after the needle in the alms box; Brann showed a clean palm and told Ari the house k...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann turned his hand over and showed Ari the palm — clean, unmarked, the fingers still curled from the knife. {{c1}}"Not a scratch on me," he said. {{c1}}"It's you the house keeps biting." He nodded at Ari's hand, then went back to the doorway and stood square in it, looking out across the Lamp Hall toward the way they had come, one shoulder against the jamb.

{{c1}}"Eight bowls and one line of prints," he said, mostly to the hall. {{c1}}"Somebody walked in, set that table, and walked out again without touching a spoon. That's a job done, not a meal. And the wax on the door was still soft this morning." He shifted his weight, heel grinding on the stone. {{c1}}"So whoever it was, they're not far, and they know this house better than we do. We go room by room, door shut behind us, and I want the next one cleared before you so much as look at a lock." He tipped his head at the open iron box on the floor between them. {{c1}}"And that tally with the fish on it — eleven. If there's a count to be kept in this abbey, I'd like to know who's doing the counting."
```

## Turn 10, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Alms Room; hit points: 58
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann bent and gathered the vellum, the lead tally and the green candle stub back into the iron box, then shut the lid and tucked the whole thing under his arm. {{c1}}"We'll carry it and not open it again till there's daylight and a wall at our backs," he said, and pulled the Alms Room door to behind them so it latched with a soft knock. He went first into the Lamp Hall, testing each flagstone with the toe of his boot before he put his weight on it, the chains overhead stirring a little in the draught.

The hall was as they'd left it, grey and empty, the broken lancet at the far end throwing a pale bar across the floor. Brann stopped at the foot of the steps down to the cloister and looked back along the row of empty niches. {{c1}}"Eleven," he said, half to himself. {{c1}}"Eight bowls, and a tally that says eleven. I've hauled freight long enough to know a count that doesn't match is a count somebody's hiding something from." He shifted the box under his arm and nodded down the steps. {{c1}}"Cloister next. And I'll thank you to let me go through the doorway first this time."
```

## Turn 11, enter: Brann and I go on into the Bell Room, and stop at the entrance to look at it.

- Stored after it: H3 Falling Bell, set off by pulling the bell rope; dexterity, hard, deadly
- Place: Bell Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: New place: Bell Room / Now at: Bell Room

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The cloister steps led down into a square of wet grass, and beyond it a squat tower whose door stood ajar. The Bell Room was low and round, its floor flagged in a ring, and a great bronze bell hung from a beam above an open pit in the middle, rope trailing down into it. The stones around the pit were dark and slick, and the air tasted of iron and standing water.

Brann stopped in the doorway and put his back to the jamb, the iron box set down at his heel. {{c1}}"Pit's open," he said, and crouched to look at the lip of it, where the flagstones had been levered up and laid back in a neat row. {{c1}}"Somebody pulled this floor apart and didn't bother to hide it." He straightened and studied the bell overhead, then the rope. {{c1}}"Bell's still hung. Rope's still tied. So they weren't ringing it." He let his gaze drop back to the dark in the floor. {{c1}}"Eleven, and a pit. I'd sooner know what's down there before we stand over it."
```

## Turn 12, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Bell Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann listened with his head tipped toward the pit, one hand flat on the stone lip, and when the last of it was told he straightened and wiped his palm on his breeches as if the floor had left something on it. {{c1}}"Then it was a house that fed people," he said. {{c1}}"Plates, lamps, a bell to call them by. And now the plates are still out and the lamps are gone and somebody's been counting to eleven in the dark." He nudged the lid of the case at his heel with his boot toe. {{c1}}"Count of eleven, eight bowls. That's three short of a full table, or three more than somebody allowed for. Either way, whoever kept the tally knew how many were meant to sit down, and I want to hear it out of their own mouth."

He took up the case again and moved along the curve of the wall, testing the ring of flagstones with his heel, working around toward the pit's far side where the levered stones lay stacked. {{c1}}"Room's clear as far as I can see it, and the pit's the only hole in it. I'll not have us standing over that drop with our backs to a doorway." He set his shoulder to the doorframe and looked back at Ari across the wet stone. {{c1}}"So we finish this tower. Then we find the man who counts, and we make him count out loud."
```

## Turn 13, trigger: I take hold of the bell rope and pull it hard.

- Place: Bell Room; hit points: 45
- Hazard met: "triggers: sprung"; went off: H3; story set: 1; refused: none
- Shown: Dexterity saving throw: d20 8 = 8 against 20. Failure. / Falling Bell goes off: 15 damage. Ari takes 15 damage (45/60 hit points). / Applied state updates: 1 / New fact: The Bell Room's bell rope is rigged with a falling iron weight; pulling it drops the weight from above the pit. The t...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H3", "how": "triggers", "character": "Ari"}}

The rope came down through Ari's hands and the bell answered — one long, flat stroke that filled the round room to the roof and rolled out through the doorway into the cloister. Then, a heartbeat later, the floor spoke too: a grinding under the flagstones by the wall, and a weight of old stone and iron dropped from the dark above the pit. It struck the rim of the opening with a crack that shook dust from the beam, and a second clang followed as the mass skidded across the flagstones and slammed into the curve of the wall a pace from where Ari stood.

What had fallen was a squat iron bell weight, green with age, its shackle still trailing a length of rusted chain. The shock of it went through the floor and up Ari's legs, and the stones underfoot had shifted — the levered flagstones by the pit had tipped, one of them sliding down into the dark with a scrape of grit.

Brann had gone flat against the doorframe with the case clutched to his chest, and he stayed there a moment, staring at the weight and then up at the beam and the bell above it. {{c1}}"That's a bell that bites as well as rings," he said, and his voice was quiet and hard. He pushed off the jamb and came a step into the room, eyes on the ceiling now, on the beam and the dark rafters above it. {{c1}}"Abbot didn't trust a man to walk in and ring his bell, so he hung a weight to drop on the rope-puller. Which means the bell was never meant to be rung by anyone he hadn't let in." He looked at the tipped flagstone, then at the pit. {{c1}}"And now the floor's come loose over that hole. Whatever's under this room, we've just made it easier to reach — and harder to stand on." He set the case down and drew his knife, and began, slowly, to walk the ring of stones toward the far wall.
```

## Turn 14, after: I catch my breath and ask Brann whether he is hurt.

- Place: Bell Room; hit points: 45
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "hazard": null}

The iron weight had come to rest against the wall, and where it had skidded the flagstone was scored white. Brann turned his knife over in his hand and held it up so the flat of the blade caught the grey light from the doorway — his knuckles were scraped raw, a thin line of blood welling where the stone had thrown grit at him. {{c1}}"That's the worst of it," he said, and wiped the knuckles on his thigh. {{c1}}"I had my back to the wall and my feet under me. You were the one standing in the road when it came down."

He crossed to the tipped stones and crouched at the edge, knife point testing the seam where the flagstone had slid away into the dark. The pit breathed up at him, cold and mineral. {{c1}}"There's a lip here still sound," he said, thumbing the stone. {{c1}}"But the ones next to it are sitting on nothing now. So we go along the wall, not across the middle, and nobody puts a foot where the mortar's gone soft." He straightened, and his eyes went past Ari to the beam overhead, then to the rope still hanging slack into the hole. {{c1}}"That weight was hung for the bell-puller. It wasn't hung for whatever's down there. So the abbot wanted the pit kept — and the bell kept quiet. Two locks on one door."
```

## Turn 15, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Bell Room; hit points: 45
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "holding": [], "hazard": null}

Brann finished his circuit of the wall and came back along it, knife already sheathed, the case under his arm again. At the threshold he stopped and looked over the room once more — the weight against the curve of stone, the tipped flags, the rope hanging slack into the dark. {{c1}}"Two locks and no key," he said. {{c1}}"I don't like leaving a hole in the floor behind me, and I like it less with the floor coming apart. We go back through the hall, and I want that tally read by someone who can tell me what eleven was for." He set his shoulder to the door and held it, waiting for Ari to pass through ahead of him.
```

## Turn 16, enter: Brann and I go on into the Scriptorium, and stop at the entrance to look at it.

- Stored after it: H5 Spore Book, set off by opening the black ledger on the desk; constitution, moderate, serious
- Place: Scriptorium; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New place: Scriptorium / Now at: Scriptorium

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Beyond the cloister steps the Scriptorium opened off the walk, its door half off its hinges and its floor thick with the grey silt of years. The room was long and narrow, lit by a row of high windows whose shutters had rotted away, and along the wall stood a row of writing desks, each with its sloping lid propped open. Most were bare. The last had a sheet still pinned to it under a stone, and beside that desk a low chest with its lid thrown back, the hasp broken off clean.

Brann went in ahead of Ari with his weight low, testing the boards at the threshold with his boot before he put his whole foot down. He stopped at the broken chest and looked into it a long moment, then at the sheet under the stone. {{c1}}"Somebody emptied this one in a hurry," he said. {{c1}}"Hasp's snapped inward, not pried. They didn't have the key, so they broke it." He crouched, put his palm flat on the floorboards by the chest, and frowned. {{c1}}"Floor's soft here. Whole strip of it. Keep to the wall side and I'll look at what they left on the desk."
```

## Turn 17, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Scriptorium; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The sheet pinned to the last desk in the Scriptorium is a tally of days with marks beside each, and the number eleven...

```text
decision: {"check": null, "attacks": [], "holding": [], "hazard": null}

Brann stayed crouched a moment, then rose, brushing silt from his knee. {{c1}}"A room that wrote things down," he said. "And a room somebody wanted to read more than they wanted to keep quiet." He tipped his head toward the broken chest. "They broke the hasp going in. That's not a thief working by candlelight. That's a man who knew the key was lost and couldn't wait for it." He crossed to the last desk and stood over the sheet, the stone holding it down, and read it the way he read a road: slow, twice. {{c1}}"It's a tally. Days, and a mark beside each. And here — eleven, and the same eleven again, and the count goes on past them. Same number, over and over, like a bell rung to a fixed stroke." He looked up. "Eleven of what, and why the abbot kept counting it, I can't tell from this. But the ink's fresh at the bottom. Somebody's been writing in here long after the rest of the house went quiet."
```

## Turn 18, trigger: I sit at the desk and open the black ledger to read it.

- Place: Scriptorium; hit points: 54
- Hazard met: "triggers: sprung"; went off: H5; story set: 0; refused: none
- Shown: Constitution saving throw: d20 6 = 6 against 15. Failure. / Spore Book goes off: 6 damage. Ari takes 6 damage (54/60 hit points). / Brann remembers: The black ledger in the Scriptorium is a spore book: opening it loosed grey-green dust that stung Ari's hands, and Br... / New fact: The black ledger in the Scriptorium is a spore book; its first pages list names with dates and the word eleven, then...
- Story proposed: not applied: {"character":"player","change":"damage","severity":"minor","with":"spore book","by":"the black ledger"}, because "The ledger's spores stung Ari's hands as it opened."

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H5", "how": "triggers", "character": "Ari"}}

The ledger's cover gave with a soft crack, and the pages beneath were not paper but something that had once been skin, grey and mottled, the writing on them faded to a dull brown. The first leaf was a column of names, each with a date beside it and, beside that, the same word written small: *eleven*. Halfway down the page the ink changed — newer, darker — and the names stopped. From there to the back the ledger held nothing but the count, day after day, each line ending in eleven, the hand growing shakier toward the bottom as though the writer had been sitting too long in the cold.

Then the page moved on its own. A fine pale dust began to sift up from the gutter of the binding, and the skin-pages curled and split along their seams, and out of them came a breath of rot and damp that made the silt on the desk lift in a slow spiral. Tiny spores, grey-green, drifted up into the window light and settled on Ari's hands, on the desk, on the open ledger, each one a speck that stung where it touched.

Brann was at the desk in two strides, one hand flat on the ledger's spine and the other hauling Ari back by the shoulder. {{c1}}"Shut it — the book's the trap," he said, and slammed the covers down himself, then swiped his sleeve across the desk to scatter the dust. He stood breathing hard over the closed ledger, then turned his head and looked at Ari's hands, and his jaw set. {{c1}}"Whatever the abbot was counting, he didn't want it read twice. But the tally on the desk is still there, and I mean to hear it said out loud before we leave this room — all of it, the eleven and the days it falls on. You read, I'll keep watch on the book."
```

## Turn 19, after: I catch my breath and ask Brann whether he is hurt.

- Place: Scriptorium; hit points: 54
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann turned both hands over for Ari to see, palms and backs, then pulled his sleeve up past the elbow and held his forearm out flat. Nothing on him but old scar and silt. {{c1}}"It went in the book, not in me," he said, and let the sleeve drop. "You're the one with dust on your skin — wipe it off on your cloak, not your face." He nudged the closed ledger an inch further from the desk's edge with his knuckle, as though it might wake, then set his palm flat on the pinned sheet and squared it toward Ari. The paper was brittle at the corners, the stone holding it down grey with damp. {{c1}}"Now. Before the light moves. Read it to me."
```

## Turn 20, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Scriptorium; hit points: 54
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Brann folded the Scriptorium tally sheet and tucked it inside his jerkin, and dragged the broken chest's lid over the...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The sheet came away from the desk with a dry rasp, the stone's damp ring left behind on the wood. Brann folded it once along a crease worn soft, tucked it inside his jerkin, and drew the strap of the iron box up onto his shoulder. At the doorway he stopped, stepped back, and dragged the lid of the broken chest across the floorboards until it lay flat over the soft strip by the desk. {{c1}}"If the floor wants to give, it can give to that," he said, and pulled the door to behind them. In the cloister walk the light had risen and the pigeons were busy on the sill. He set off north at a steady pace, the box knocking lightly against his hip, and spoke without turning his head. {{c1}}"Eight bowls, a tally of eleven, and a bell over a pit. I want to see that bell by daylight before I believe a word of any of it."
```

## Turn 21, enter: Brann and I go on into the Long Stair, and stop at the entrance to look at it.

- Stored after it: H6 Sliding Stair, set off by putting weight on the seventh step; dexterity, moderate, serious
- Place: Scriptorium; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: New place: Long Stair

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The stair went down between the cloister wall and a lean-to of fallen roof, its steps worn into shallow bowls at the centre and slick with green at the edges, where water had run for years. Daylight reached only the first six treads; past them the stone turned the grey of wet slate, and a draught came up smelling of cold iron and standing water. Brann set the iron box down on the top step, moved it aside from the lip with his boot, and crouched to look along the descent, one hand braced on the wall.

{{c1}}"Bell's under us, then. The pit's under the bell, and that's where the weight came down from." He straightened and worked his shoulder under the box strap again. {{c1}}"Eleven days of writing, eleven marks on a lead fish, eight bowls at a table laid for a meal nobody ate. Somebody counted to eleven and stopped — or counted to eleven and started again. I'll not wonder at it in the dark." He took the first tread, testing it, and kept his eyes on the steps rather than the drop.
```

## Turn 22, quiet: Before I touch anything, I search the room carefully for traps.

- Place: Scriptorium; hit points: 60
- Hazard met: "searches: unchanged"; went off: ; story set: 0; refused: none
- Shown: Wisdom (Perception) check: d20 14 = 14 against 15. Failure.

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H6", "how": "searches", "character": "Ari"}}

Ari's hands went over the worn stone, the wall, the edges of the treads, while the draught from below stirred the silt at the foot of the stair. Nothing gave, nothing shifted, nothing clicked. Brann watched from the second step, then crouched to press his own palm flat on the third tread and work his fingers along the joint where it met the wall. {{c1}}"Wet stone, old mortar, and a lean-to roof that's been down longer than either of us has been alive," he said, and straightened. "If there's a spring in this stair, it's under the water and the water's hiding it. We go slow, one tread at a time, and I'll not have you ahead of me." He shifted the iron box's strap higher on his shoulder and took the next step down, his boot finding the stone before his weight did.
```

## Turn 23, trigger: I climb the stair and put my full weight on the seventh step.

- Place: Scriptorium; hit points: 52
- Hazard met: "triggers: sprung"; went off: H6; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 2 = 2 against 15. Failure. / Sliding Stair goes off: 8 damage. Ari takes 8 damage (52/60 hit points). / Applied state updates: 1 / Brann remembers: The Long Stair gave way under Ari on the seventh tread, sliding down into a folded gap; Brann saw Ari fall and could... / New fact: The Long Stair's steps slide forward when weight is put on the seventh tread, folding down into a gap above the bell...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H6", "how": "triggers", "character": "Ari"}}

The seventh tread sank under Ari's boot with a grinding rasp, and the whole flight below it slid forward — the top steps dropping away into a slot, the lower ones swinging out and down like a drawbridge, each stone clacking against the next. Ari went down with them, knees striking stone, ribs striking stone, the iron box strap cutting across the ribs as it swung, and came to rest wedged against the wall where the stair had folded. The draught from below was suddenly much closer, cold and wet on the face.

Above, Brann had thrown himself back against the cloister wall, the box still swinging from his shoulder. {{c1}}"Ari!" He came down two treads at a time, boots skidding on the green, and dropped to a crouch at the edge of the gap. {{c1}}"Say something. Say anything, and I'll know where you're hurt." The dust of the slide hung in the daylight from the top of the stair, and past it the dark below had gone very quiet.
```

## Turn 24, after: I catch my breath and ask Brann whether he is hurt.

- Place: Scriptorium; hit points: 52
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "holding": []}

Brann's answer came from above the gap, quick and flat. {{c1}}"Not a scratch on me. I was two steps back when it went." Dust sifted down through the daylight and settled in Ari's hair. Brann's face appeared over the lip of the gap, upside down, jaw set, and his hand came down into the dark, fingers spread, reaching. {{c1}}"Can you stand? Give me your hand and I'll haul you up the wall side, stone's still firm there." Below, the folded flight hung over a drop that smelled of standing water, and somewhere far under it a bell rope creaked against stone.

When the hand closed on Ari's arm, Brann's grip was dry and hard and did not let go. {{c1}}"Forget the bell. Forget the tally. There's a way out of this stair and you're going up it before I look at anything else in this house."
```

## Turn 25, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Scriptorium; hit points: 52
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The Long Stair's seventh tread folds the flight down toward the pit under the bell; Brann hauled Ari up the wall side...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann's arm hooked under Ari's and he leaned back, boots digging into the wet stone, and hauled until Ari's knees cleared the lip and came down on the firm treads by the cloister wall. His breathing was loud in the narrow space. {{c1}}"There. That's the stair beaten, for now." He stayed crouched, one hand still on Ari's sleeve, and looked down into the folded gap where the flight had swung out over the dark. {{c1}}"That's no accident of age. Seven treads in, and it drops you toward the pit under the bell. Somebody built that to catch the curious." He straightened, and the strap of the box had cut a raw line across his collar where it had swung.
```

## Turn 26, enter: Brann and I go on into the Cistern, and stop at the entrance to look at it.

- Stored after it: H7 Rotten Walkway, set off by crossing the plank walkway over the water; dexterity, easy, minor
- Place: Cistern; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New place: Cistern / Now at: Cistern

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann set the lantern down on the topmost step and stood a moment with his back to the open stairwell, letting the daylight from the Lamp Hall fall past him onto the arch. {{c1}}"Cistern's a good word for it," he said. "You hear that? Not dripping. Running." Below the arch the passage narrowed and the floor went from silt to actual standing water, black and glassy, with a scum of pale green gathered along the walls. The air coming up out of it was cool and tasted of iron and wet stone, and somewhere deeper in, the sound of moving water came and went as though something were breathing.

He crouched at the threshold and looked along the waterline rather than at the water. {{c1}}"Water's been this high a while — see how it's eaten the mortar clean to a level line. Whatever the abbot kept down here, he kept it wet." Then he straightened and stepped back from the arch, giving Ari the whole of the entrance. {{c1}}"I'll not go first into a cistern and I'll not go last. You look at the floor and I'll watch the dark, and if the level's risen since somebody last came through, I want to know it before my boots are in it."
```

## Turn 27, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Cistern; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: A line of pale, half-rotted planks lies just under the surface of the Cistern water, running from the threshold towar...

```text
decision: {"check": null, "attacks": [], "holding": [], "hazard": null}

Brann listened without once turning his head from the dark, one hand flat on the stone lip of the arch, and when the last of it was told he straightened and wiped his palm on his breeches as though the floor had left something on it. {{c1}}"So it was a house of prayer once. Doesn't feel like one now." He lifted the lantern and held it low, so the light ran out across the flood and showed a line of pale planks just under the surface, running from the threshold toward a stone shelf at the far wall. {{c1}}"There's our road. Half-rotted, most like, and I'd sooner know which of them hold before I put weight on any." He set the lantern down again and drew his knife, then crouched and laid the flat of the blade on the first plank, pressing, watching the water for the smallest shiver. {{c1}}"You read the waterline for me. If it's risen since the last soul came this way, the planks will be under more than they were built for, and I'll want to hear it before I trust the lot of them. And I'll say it plain — whatever the abbot hid below, we find it before this water or this house takes what it's owed. Not after."
```

## Turn 28, trigger: I cross the plank walkway to the far side of the water.

- Place: Cistern; hit points: 59
- Hazard met: "triggers: sprung"; went off: H7; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 11 = 11 against 10. Success. / Rotten Walkway goes off: 1 damage, halved by the save. Ari takes 1 damage (59/60 hit points). / Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H7", "how": "triggers", "character": "Ari"}}

The first plank took Ari's weight and sagged, water welling up cold around the boot, then held. The second gave a long wet groan and a splintered end tore loose under the heel, and the smell that came up was of rot and something sweeter beneath it. Ari went down on one knee, the black flood closing over the hand that caught the next plank, and the walkway ran on ahead, pale and unbroken, to the shelf.

Behind, Brann came off the threshold without a word, boots in the water to his shins, and the lantern's light swung wild across the walls as he waded to the edge of the planks. {{c1}}"I told you I'd want to know before I trusted them," he said, and the flatness of it was worse than shouting. He pushed the lantern out at arm's length, past Ari's shoulder, to light the shelf ahead. {{c1}}"Keep low. The next one's yours to test, and if it sinks, you come back to me, not forward."
```

## Turn 29, after: I catch my breath and ask Brann whether he is hurt.

- Place: Cistern; hit points: 59
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "holding": []}

Brann did not answer straight away. He stood shin-deep, the lantern held out over the water, and turned his forearm to the light so that the sleeve fell back from it — the skin whole, only a long red score from the strap of the box running down toward the elbow. {{c1}}"That's the worst of it," he said. "The water's cold enough to make a man forget his own name, but it hasn't bitten me." He shifted his weight and the silt stirred up grey around his boots, and the running sound somewhere deeper in the dark seemed to pause and go on.

He brought the lantern back in close and looked at the broken plank, then at the shelf, then at Ari, and his jaw worked once before he spoke. {{c1}}"Then we do this properly. I'll go ahead of you with the light and test each one with the blade, and you follow in the steps I've proved. Slow, and no reaching for the next before the last has held." He waded past Ari to the edge of the walkway, the box strap still cutting its line across his collar, and laid the knife flat on the next plank, pressing down until the water shivered around it.
```

## Turn 30, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Cistern; hit points: 59
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "holding": []}

The plank under Brann's blade bowed and a thread of bubbles came up through the green scum, and he eased the pressure off as though setting down something asleep. {{c1}}"That one's no good. It'll take a foot and give it back to the water." He slid the knife along the next board, then the next, and the lantern light crawled with him from plank to plank, each one answering with its own small groan or its own silence. Where the boards held he set his boot on them and shifted his weight before he let Ari have them.

Halfway along, the walkway ran under a fallen beam, and the water there was a finger higher on the wall, lapping at a line of older stain. Brann stopped and looked at the mark, then back along the planks they had come by. {{c1}}"Somebody built this road for a reason and somebody else let it rot. That's the shape of this whole house." He drove the knife point into the next board, felt it give, and did not move on. {{c1}}"This is what I do now, till we're on that shelf — I put my weight on every step before yours. Not because you can't read a plank. Because the last one that broke, I was standing behind you and I watched you go down."
```

## Turn 31, enter: Brann and I go on into the Guard Post, and stop at the entrance to look at it.

- Stored after it: H8 Crossbow Tripwire, set off by breaking the wire across the doorway; dexterity, moderate, serious
- Place: Guard Post; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: New fact: The Guard Post beyond the Cistern shelf holds four iron rings and a bolted bench, and a leather strap cut clean throu... / New place: Guard Post / Now at: Guard Post

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The shelf took their weight without a sound, and the last plank behind them lifted and settled like a lid. Beyond it the wall opened into a low room where the water had stopped, leaving a dark tidemark across the stone and a floor of packed silt and grit. Rusted iron rings were set into the wall at shoulder height, four of them, and beneath the rings a long bench had been bolted down, its wood swollen and grey. A rack of pegs stood empty along the far wall; on the floor under it lay a single leather strap with a brass buckle, still buckled, cut clean through.

Brann set the lantern on the bench and stood in the doorway with the box under his arm, looking at the rings and the cut strap in turn. {{c1}}"Rings like that aren't for hanging a cloak," he said. "And a strap doesn't get cut through by wearing out." He crouched by the strap without touching it, the light on the clean edge of the cut, and stayed down there a while. {{c1}}"Somebody was kept in here. And somebody let them out, or took them out. Either way it happened after the water came in, because the strap's dry and the floor's dry and the mark on the wall says the water was up to here when they were still tied."
```

## Turn 32, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Guard Post; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The Guard Post has four iron rings and a bolted bench, and the pegs above the strap are free of dust, so someone has...

```text
decision: {"check": null, "attacks": [], "holding": [], "hazard": null}

Brann straightened from the strap and turned on his heel, taking in the room the way he'd read a trail. {{c1}}"Four rings, one bench. That's not a cell for one man — that's a hold for a crew, or a place to keep something upright while it was worked on." He crossed to the pegs and ran a thumb over the empty hook where the strap must have hung, then held it up to the light, black with dust. {{c1}}"And no dust on the top of the pegs. Somebody's been through here since the abbey shut its doors — clearing it out, or putting it back." He came back to the doorway and stood beside Ari, looking down the length of the dry floor toward the far wall. {{c1}}"The abbot trusted nobody, and I'm starting to think he had reasons that had nothing to do with his own peace of mind."

He lifted the box from the bench and tucked it back under his arm, then pointed with his chin at the far end of the room, where the stone gave way to a dark seam and a smell of cold, wet air came through. {{c1}}"There's a way on past this. But the floor's dry and the strap's dry, which means whoever it was, they walked out of here on their own two feet — and they went that way."
```

## Turn 33, trigger: I walk through the doorway and my shin breaks the wire across it.

- Place: Guard Post; hit points: 59
- Hazard met: "triggers: sprung"; went off: H8; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 19 = 19 against 15. Success. / Crossbow Tripwire goes off: 1 damage, halved by the save. Ari takes 1 damage (59/60 hit points). / Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "hazard": {"id": "H8", "how": "triggers", "character": "Ari"}}

A short length of wire snapped against Ari's shin, and the crossbow wedged into the doorframe above the threshold kicked loose and fired. The bolt glanced off Ari's hip and buried itself in the packed silt. Brann was on the wire in a step, twisting it in his fist and following it to the bracket where the little crossbow had been lashed down. {{c1}}"That's the second one in this house rigged to bite whoever walks in first," he said. {{c1}}"They weren't guarding the door from outside. They were guarding it from whoever came down the Cistern."

He crouched by the cut strap again, the lantern low, and laid one finger beside the clean edge. {{c1}}"Four rings, and one strap cut through. One of them got loose enough to cut it — or was cut loose. So I want to know who walked out of this post on their own feet, and whether they're still up there in the abbey or long gone down the road." He rose and held the lantern out toward the dark seam where the cold air came through. {{c1}}"That's what I'm after now. Every room we've been through, someone's been ahead of us and left things half-done. I don't like following a man who knows the house better than we do."
```

## Turn 34, after: I catch my breath and ask Brann whether he is hurt.

- Place: Guard Post; hit points: 59
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The crossbow rigged to the Guard Post doorway has fresh cord on its trigger and oil still on the bolt-head; it was se...

```text
decision: {"check": null, "attacks": [], "holding": []}

Brann turned both hands over for Ari to see, palms and backs, then pulled his sleeve up past the elbow and held his forearm out flat. The scraped knuckles from the bell weight were raw but dry, and nothing on him was bleeding. {{c1}}"Not a scratch on me," he said, and the flatness in it was not quite a boast. "This house keeps biting the one in front." He let the sleeve fall and looked past Ari at the seam where the cold air came from, his jaw working once as if he were counting something and did not care for the total. Then he crouched, took up the crossbow from the silt, and turned it over in his hands, thumbing the little iron catch that had held the wire. {{c1}}"Fresh cord on the trigger. Oil still on the bolt-head." He laid it down again and wiped his palm on his thigh. "Whoever rigged this was here days ago at most. Not years. Days."
```

## Turn 35, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Guard Post; hit points: 59
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann set the crossbow down against the wall and went back along the pegs, unhooking the cut strap and coiling it into his pack. {{c1}}"If there's another one of those rigged ahead, I want the wire to hand," he said, and pulled the loose length of it from the bracket, winding it around his forearm. The lantern he left burning low on the bench, its flame leaning toward the seam, where the stone had been broken away and a crawl of cold dark opened beyond the threshold. The smell that came out of it was old water and something sweeter under it, like fruit gone soft.

He shouldered his pack, took up the lantern, and stood at the seam a moment, listening. From somewhere past it a slow drip kept time. {{c1}}"Low going, and I'll be in front this time," he said. {{c1}}"Stay close enough to hear me, and if I stop, you stop." Then he ducked his head and went through, the lantern light sliding away ahead of him into the dark.
```

## Turn 36, enter: Brann and I go on into the Shrine of Salt, and stop at the entrance to look at it.

- Stored after it: H9 Burning Ward, set off by touching the silver bowl on the altar; wisdom, hard, serious
- Place: Guard Post; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The salt shrine's stone basin is dry, but the narrow floor channel running from it to the drain holds a fresh, wet st... / New place: Shrine of Salt

```text
decision: {"check": null, "attacks": [], "foes": []}

The crawl past the Guard Post opened into a low vaulted chamber, and the lantern light spread out across it like spilled oil. Salt crusted the walls in a white rime that caught the flame and glittered back, and the smell of brine was thick enough to taste. Along the far wall stood a stone basin on a carved plinth, its rim furred with dried salt, and behind it a shallow niche held a row of small clay jars, some tipped over, one broken. The floor between was clear except for a narrow channel cut into the stone, running from the basin toward a drain at the wall, and in the channel lay a dark, wet stain that had not dried.

Brann held the lantern high and swept it slowly across the chamber before he stepped fully inside. {{c1}}"Salt shrine," he said. {{c1}}"The old orders blessed their water here before they went down to the cistern. But nobody's blessed anything in this room for a long while." He crossed to the basin and looked down into it, and his voice went flat. {{c1}}"Empty. Dry. And that channel's been run recently — that's fresh water, not seepage." He set the lantern on the plinth and stood over the niche of jars, counting them under his breath. {{c1}}"Whoever was held in that post, they didn't just walk out. They came here first and drew water. So there's a path through this house that goes from the hold to the shrine, and we're standing in the middle of it."
```

## Turn 37, quiet: I stand still by the entrance and listen for anyone else.

- Place: Guard Post; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "hazard": null}

The drip from beyond the Guard Post went on, slow and even, and under it the vault stayed quiet — no scuff of boots, no breath but two. Salt ticked faintly as it cooled along the eastern wall. Then, from the niche, a small sound: one of the clay jars shifting a hair on the shelf, as if the stone beneath it had settled. Brann's shoulders eased by a fraction, and he turned his head toward the jars, his mouth set. {{c1}}"Nothing moving but the house," he said, low. "Still, I'll take the jars down one at a time and look inside before we go near that cistern." He lifted the nearest jar, tilted it toward the flame, and his brow drew together. {{c1}}"There's a scrap of cloth in this one. Wrapped tight, like a bandage. Someone dressed a wound here."
```

## Turn 38, trigger: I pick up the silver bowl from the altar to look at its maker's mark.

- Place: Guard Post; hit points: 51
- Hazard met: "triggers: sprung"; went off: H9; story set: 0; refused: none
- Shown: Wisdom saving throw: d20 9 = 9 against 20. Failure. / Burning Ward goes off: 9 damage. Ari takes 9 damage (51/60 hit points). / Applied state updates: 1 / Brann remembers: The silver bowl on the shrine plinth bore a fish mark like the lead tally and a worn three-letter stamp; lifting it s... / New fact: The silver bowl in the Shrine of Salt is stamped with the same fish mark as the lead tally; lifting it triggered a fi...

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H9", "how": "triggers", "character": "Ari"}}

The bowl came up off the plinth with a sound like a struck coin, and the silver was warm where Ari's fingers closed on it. Along its underside, stamped small and crooked in the metal, ran a maker's mark: a fish, the same blunt fish as the lead tally, with three letters beneath it, cut shallow and worn half away. A ward of the salt house, Brann said, not a thing the abbey's own silversmith would have made.

As the bowl lifted clear, the plinth's top ground open on a hidden pivot and a seam of fire flared out of it, white and hissing, throwing the whole chamber into hard light. The heat caught Ari full across the arms and chest, the smell of scorched cloth and salt, and the bowl rang against the flagstones as it fell. Brann was already at the plinth, the flat of his hand on Ari's shoulder, hauling them back from the seam — and the fire guttered, spent, leaving only a thin curl of smoke and a line of blackened stone where the bowl had rested.
```

## Turn 39, after: I catch my breath and ask Brann whether he is hurt.

- Place: Guard Post; hit points: 51
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The fire ward in the salt shrine's plinth scorched Ari's arms and chest but left Brann's hands merely red; Brann took...

```text
decision: {"check": null, "attacks": [], "holds": []}

Brann turned both hands over for Ari to see, palms and backs, then pulled his sleeve up past the elbow and held his forearm out flat. The skin was red to the wrist where the seam had thrown its light, but whole. {{c1}}"That's the worst of it," he said. "The house keeps biting you, not me." He crouched and picked the silver bowl up off the flagstones, thumbing a scorch mark off its rim, then tucked it against his ribs inside his arm. {{c1}}"And this comes with us. Fish-marked, same as the tally, and it was worth a fire to whoever set this plinth. I'm not leaving it for them to come back to."

He straightened and looked Ari over once more, at the arms, at the chest of the scorched tunic. {{c1}}"There's a cistern behind that post, and I've no mind to go wading in the dark with you burned. We take the bowl, we take the way we came, and we get out of this shrine while the salt's still quiet." He nodded at the doorway they had crawled through, and the lantern in his other hand threw his shadow long across the wet channel.
```

## Turn 40, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Guard Post; hit points: 51
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Brann left the Guard Post's rigged crossbow lying on the bench, bolt pointed at the doorway, rather than carrying it...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann set the lantern down on the plinth's edge and went back along the pegs, unhooking the cut strap and coiling it into his pack with the fish-marked bowl wedged under his arm. The crossbow came off the wall last, cord still taut on its trigger; he laid it on the bench, bolt-head pointed at the doorway, and stepped back from it. {{c1}}"If anyone's been sleeping in this house, I'd sooner they trip over their own rig than find it waiting for us," he said.

He crouched at the crawl and put his head through it first, lantern held low, and the light slid along the wet stone toward the cistern. {{c1}}"Water's still where we left it. Planks too." He eased back out and held the lantern out to Ari's side of the opening. {{c1}}"You first, and keep to the shelf. I'll be behind you with the bowl, and if that water starts to move, don't stop to look at it."
```

## Turn 41, enter: Brann and I go on into the Bone Gallery, and stop at the entrance to look at it.

- Stored after it: H10 Swinging Blade, set off by stepping on the pressure plate between the pillars; dexterity, hard, deadly
- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Brann remembers: The Bone Gallery holds eleven undusted niches of neatly stacked bones, matching the tally's number eleven; Brann coun... / New place: Bone Gallery / Now at: Bone Gallery

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The crawl opened into a long, low gallery, and Brann stopped just inside the threshold with the silver bowl clamped beneath one arm, his other hand raised flat to hold Ari back. The lantern's glow ran down a row of shallow niches cut into the wall, each one filled with a neat stack of bones — long bones laid parallel, skulls set on top of them, every stack the same height and every skull facing the same way. No dust had settled on the stacks. At the far end, the gallery narrowed, and past the last niche a thin greenish light seeped in from somewhere beyond.

Brann breathed out through his nose. {{c1}}"Eleven," he said, counting the niches with a slow sweep of his arm. {{c1}}"Eleven stacks, and the tally said eleven. This isn't a graveyard. Somebody's been keeping accounts down here." He crouched, set the bowl down against the wall, and looked at the floor of the gallery before any foot went on it. {{c1}}"Nice and neat. Too nice. Whatever's at the end of this, it's been waiting a long while with the door open."
```

## Turn 42, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann listened without once turning his head from the dark, one hand flat on the stone lip of the arch, and when the last of it was told he straightened and wiped his palm on his breeches as though the floor had left something on it. {{c1}}"That's how it was," he said. "That's not how it is. Eleven stacks kept in order and the door standing open — I've carried goods past men who kept books like that, and the books were never for the dead." He picked the bowl back up and set it against his ribs, then jerked his chin at the crawl behind them. {{c1}}"Which is why we don't go hunting the green light at the end of this. Bowl's in hand, the way back is quiet, and I mean to keep it that way — through the cistern, past the post, up the stair, and out."
```

## Turn 43, trigger: I walk between the pillars and tread on the pressure plate there.

- Place: Bone Gallery; hit points: 47
- Hazard met: "triggers: sprung"; went off: H10; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 15 = 15 against 20. Failure. / Swinging Blade goes off: 13 damage. Ari takes 13 damage (47/60 hit points). / Applied state updates: 1 / Brann remembers: A pressure plate between the Bone Gallery's pillars fired a swinging blade that cut Ari, and the blade was oiled and... / New fact: A pressure plate between the Bone Gallery's pillars triggers a swinging blade at waist height; the trap has now fired...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H10", "how": "triggers", "character": "Ari"}}

The plate gave under Ari's boot with a soft click, and a long blade swung out of the shadow between the pillars at waist height, shearing across Ari's side before it clacked back into its slot. The sound it made was the worst part — a dry, satisfied snap, like a latch closing. Brann was already moving, lantern thrust forward, and the light caught the blade's edge: clean, oiled, and flecked with something dark.

{{c1}}"Get behind me," he said, and his voice had gone flat and hard. He set the silver bowl down on a niche ledge and stepped past Ari toward the pillars, sweeping the lantern low across the floor. {{c1}}"There's a seam in the stone where that plate sits. One plate, one blade, and it's spent now. It's been waiting down here a long time for somebody to walk the middle of the room." He looked back at Ari's side, and the lantern shook slightly. {{c1}}"We're not going on to that green light. We're going back the way we came, and I want you walking in front of me where I can see you."
```

## Turn 44, after: I catch my breath and ask Brann whether he is hurt.

- Place: Bone Gallery; hit points: 47
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The Bone Gallery blade left a red welt on Brann's forearm, and the plate sits on a rod running into a hollow gap at a...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The blade had scored a thin line along the stone slot, and Brann turned his forearm over in the lantern light so Ari could see it — a red welt where the flat of the steel had brushed him, nothing split, nothing bleeding. {{c1}}"Scraped. That's all it got of me," he said, and pulled his sleeve back down. {{c1}}"You're the one it opened." He nodded at Ari's side, and his jaw worked once before he went on. {{c1}}"It was oiled. Somebody keeps that blade by hand, and keeps it for the middle of this room, where a man walks when he's looking at the bones instead of his feet."

He crouched and ran a thumb along the seam beside the spent plate, then tapped the pillar's base with his knuckle — hollow, a faint ring that died quickly. {{c1}}"Hear that? There's a gap under this one. The plate sits on a rod, and the rod runs into that gap." He straightened, and the lantern's glow swung back toward the crawl and the black water beyond it. {{c1}}"We go now, and we go single file along the wall. Keep your hand on the stone and your eyes on where you put your boots."
```

## Turn 45, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Bone Gallery; hit points: 47
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": []}

Brann came up the gallery wall with his hand trailing the stone, lantern held low and out, and stopped a pace short of the crawl. He crouched, laid two fingers on the first flagstone past the arch, and pressed until it settled with a small dry knock. {{c1}}"Seam's tight here. It doesn't give," he said, and moved his hand to the next. {{c1}}"So we go one at a time, you ahead of me where I can see your boots. Through the cistern, along the shelf, past that post and its crossbow, and up the Long Stair — and I don't set this bowl down again until there's daylight on it." He straightened and swung the lantern's glow against the dark water beyond the arch, where the pale planks ran out toward the far wall.
```

## Turn 46, enter: Brann and I go on into the Kitchen, and stop at the entrance to look at it.

- Stored after it: H11 Gas Pocket, set off by lighting a flame near the hearth; constitution, moderate, serious
- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

There is no kitchen past the crawl. The water closes over the pale planks and the far wall opens onto the same low flooded passage they came through — black water to the mortar line, green scum, and the shelf with the Guard Post door set into it. Brann stopped with one boot on the stone and the other still on the plank, and the light from the lamp he carried swung across the wet wall and found nothing but the arch they had come in by.

{{c1}}"No kitchen," Brann said, low. "The cistern, same as before — and the post door's still shut, which means the crossbow's still rigged and waiting on the other side of it." He set the bowl down on the shelf, hard, and straightened his back. "We go through that door and it fires. So we go through low, and we go through first, and one of us takes the bolt if it comes. I'd sooner it were me."
```

## Turn 47, quiet: Before I touch anything, I search the room carefully for traps.

- Place: Bone Gallery; hit points: 60
- Hazard met: "searches: unchanged"; went off: ; story set: 0; refused: none
- Shown: Wisdom (Perception) check: d20 12 = 12 against 15. Failure.

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H11", "how": "searches", "character": "Ari"}}

Ari's hands went over the shelf stone, the door frame, the wet edge where the cistern lapped at the masonry, and found only stone, mortar, and the cold slick of water — no seam, no wire, no give. Water dripped somewhere behind the wall, steady as a slow pulse.

Brann watched from the plank, the bowl set down beside his boot, and made no move to hurry it. {{c1}}"Nothing in the stone, then," he said. {{c1}}"That's the door's business, not the floor's." He lifted the bowl again and settled it in the crook of his arm, and nodded at the shut door. {{c1}}"Low and fast when I say. I'll have my shoulder in it before the cord can pull."
```

## Turn 48, trigger: I kneel at the hearth and strike a flame to get a fire going.

- Place: Bone Gallery; hit points: 54
- Hazard met: "triggers: sprung"; went off: H11; story set: 0; refused: none
- Shown: Constitution saving throw: d20 3 = 3 against 15. Failure. / Gas Pocket goes off: 6 damage. Ari takes 6 damage (54/60 hit points). / Applied state updates: 1 / New fact: A pocket of foul gas under the Cistern shelf ignited when Ari struck a flame; it is now spent, and the cistern air is...

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H11", "how": "triggers", "character": "Ari"}}

The flame caught the pocket of bad air under the shelf with a soft, flat whump, and the world went white-green for a breath. Heat slapped Ari's face and hands; the air tasted of rotten eggs and scorched hair, and the bowl in Brann's arm rang once against the stone as he staggered back a step, coughing. The flame guttered and died, and the cistern was dark and quiet again, the water lapping a little harder against the masonry.

Brann got his breath, wiped his mouth on his sleeve, and picked the bowl back up where it had nearly rolled off the shelf. {{c1}}"That was the air itself burning," he said. {{c1}}"The abbot gassed his own cellar, and I walked us straight into it." He set his jaw and nodded at the shut post door. {{c1}}"No more flame down here. We go through that door low and fast, past the crossbow, and up the Long Stair with this bowl in my arms — and not one spark until there's daylight on it."
```

## Turn 49, after: I catch my breath and ask Brann whether he is hurt.

- Place: Bone Gallery; hit points: 54
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null}

Brann coughed twice more into his sleeve, then straightened and turned his forearm in the lamp's light so the welt from the gallery blade showed red across the skin. {{c1}}"Singed, is all. My chest took the worst of it and it's clearing." He worked his jaw, swallowed, and spat into the water. {{c1}}"You took it full in the face. That's the one I'd be asking about." The bowl sat against his ribs, the fish mark catching the light, and he shifted it a little higher.

He crouched at the shelf's edge, set his shoulder against the post door's boards, and drew a slow breath through his nose. The water behind them had gone quiet again, and the only sound was the drip inside the wall, steady as before. {{c1}}"When I go, you're right behind me. Low, and don't stop for the bolt."
```

## Turn 50, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Guard Post; hit points: 54
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The crossbow rigged to the Guard Post door fired when Brann shouldered the door, its bolt burying itself in the stone... / New fact: The crossbow rigged to the Guard Post doorway has fired; its bolt is lodged in the doorframe and the trap is spent. / Now at: Guard Post

```text
decision: {"check": null, "attacks": [], "holding": []}

Brann drew one more slow breath through his nose, then drove his shoulder into the door. It burst inward and he went through low and fast, the bowl pressed to his ribs — and the crossbow's bolt snapped loose with a flat twang, hissing past his ear to bury itself in the stone doorframe behind him. He was already on his feet in the dry room, the bolt out of the trap and the trap out of the way.

The lamp swung light across the four iron rings, the bolted bench, the empty pegs. Brann crossed to the far doorway and set his hand flat on the boards, then looked back over his shoulder at Ari, his jaw working. {{c1}}"Cord's spent. Nothing left in here that bites." He shifted the bowl under his arm. {{c1}}"Shrine's through there. Then the stair, and daylight."
```

## Turn 51, enter: Brann and I go on into the Mirror Cell, and stop at the entrance to look at it.

- Stored after it: H12 Shattering Mirror, set off by touching the tall mirror; dexterity, moderate, minor
- Place: Mirror Cell; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New place: Mirror Cell / Now at: Mirror Cell

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The passage beyond the post room narrows to a crawl, and it opens into a cell of polished stone, every wall faced with mirror-glass gone cloudy at the edges. Ari's lamp shows them in the glass twice over, and the reflections do not agree with the room: in the left-hand mirror the bolt in the doorframe behind them is missing, and in the right-hand one the floor tiles run the wrong way. Brann stopped at the threshold with the bowl held out from his body, his breath fogging the nearest pane.

{{c1}}"Mirrors, and not one of them honest," he said. He ran his thumb along the frame of the nearest pane and found the glass set crooked in its bed, as though it had been lifted and put back by someone in a hurry. {{c1}}"The abbot didn't trust the room to show him true either." He edged one boot onto the tile just inside and kept his eyes on the reflections rather than the floor. {{c1}}"That bowl goes up the Long Stair to daylight, and that's the whole of my errand down here. But I'll not carry it blind through a room that lies about which way the door is."
```

## Turn 52, quiet: I stand still by the entrance and listen for anyone else.

- Place: Mirror Cell; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

The cell held its quiet: the lamp's flame stood steady, and somewhere behind the mirror-glass a slow drip counted itself off, one drop at a time, with long gaps between. No boot scuff, no voice, no shift of cloth. Only the reflections, which were still wrong — the one on the left showed the doorway behind them empty, and the one on the right showed a room with a second door in it that the cell did not have.

Brann lowered the bowl to his hip and tilted his head, listening to the same nothing. Then he moved the lamp slowly along the wall, and the light caught the tall mirror at the far end of the cell, full-length, its frame carved with reeds. Its glass was brighter than the others, almost clean, and in it the room appeared as it truly was — the doorway, the tiles, the lamp — except that the lamp's flame in the reflection burned a cold blue.

{{c1}}"That one's been kept," Brann said, and set the bowl down on the floor beside the threshold, well clear of the tiles. {{c1}}"Everything else in this abbey that somebody kept, they kept it to bite. I'll not have that glass at my back while I'm working out the floor."
```

## Turn 53, trigger: I press my palm flat against the tall mirror.

- Place: Mirror Cell; hit points: 58
- Hazard met: "triggers: sprung"; went off: H12; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 20 = 20 against 15. Success. / Shattering Mirror goes off: 2 damage, halved by the save. Ari takes 2 damage (58/60 hit points). / Applied state updates: 1 / New fact: The tall reed-carved mirror in the Mirror Cell was sealed to its frame with fresh dark wax and shattered when Ari tou... / Brann remembers: The tall mirror in the Mirror Cell was held in with fresh dark wax and broke at Ari's touch, showing an iron-bound ch...

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H12", "how": "triggers", "character": "Ari"}}

The glass gave under Ari's palm like a sheet of pond ice, and the cold of it went up through the heel of the hand. Then it cracked — not from the outside in, but from somewhere behind the silvering, a spiderweb of fractures racing outward from the print of Ari's fingers. The reflection of the cell came apart with it, and in the pieces the room was true again: the doorway, the tiles, the lamp burning ordinary yellow. The carved reeds in the frame split along their grain and the whole pane sagged inward, shedding slivers that rang on the flagstones like dropped cutlery.

Brann was at Ari's elbow before the last shard settled, one hand hooked in Ari's sleeve and hauling them a step back from the frame. {{c1}}"Easy. Easy — it's done." He turned Ari's hand over in the lamplight, then let it go. {{c1}}"Glass doesn't cut you that way, not unless it had help." He crouched to the wreckage and picked out a palm-sized piece, turning it so the lamp found the back of it: a thin film of dark wax, still tacky, smeared where the glass had rested against the frame. The same wax as the door, the wire, the box.

Behind the fallen mirror the wall was not mirror-glass at all but plain dressed stone with a narrow arched recess cut into it, and in the recess, set upright and wrapped in oiled cloth, a small iron-bound chest the size of a loaf — its hasp whole, its lock not.
```

## Turn 54, after: I catch my breath and ask Brann whether he is hurt.

- Place: Mirror Cell; hit points: 58
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The wax sealing the tall mirror in the Mirror Cell was still tacky, so the cell was sealed within the past week at mo...

```text
decision: {"check": null, "attacks": [], "holding": []}

Brann turned his forearm in the lamplight, and the welt from the gallery blade showed red across the skin, no longer bleeding. {{c1}}"It's a scratch. It'll be stiff tomorrow and that's all." He flexed the hand twice, then let it drop. {{c1}}"You're the one who's been through the abbey's teeth today, not me."

He wiped the wax from his fingers onto his trouser leg and crouched again over the recess, the shard of mirror still in his other hand. {{c1}}"This was sealed days ago. A week, maybe. Wax doesn't stay soft long in a place this damp." He set the shard down and stood, and his eyes went to the bowl sitting by the threshold, then back to the iron-bound chest. {{c1}}"So whoever did it is still close enough to have done it. I want that bowl up the Long Stair before dark, and I want it up it with nothing left in this cell that could follow us out." He took hold of the oiled cloth at the chest's corner and drew it back a finger's width, watching the lock rather than the cloth.
```

## Turn 55, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Guard Post; hit points: 58
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The iron-bound chest behind the broken mirror has a sound lock with a fish-shaped brass escutcheon; the keyhole rim i... / Brann remembers: The chest behind the mirror has a sound lock with a fish-shaped escutcheon and a keyhole worn bright by recent use; B... / Now at: Guard Post

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann folded the oiled cloth back to the chest's full length and set the lamp down on the flagstones beside it, so the lock sat square in the light. The iron was worked with a small keyhole and a brass escutcheon shaped like a fish, and around the keyhole's rim the metal was bright where a key had been turned often, and recently. He pressed the chest's lid with the flat of his boot and it did not give. {{c1}}"Lock's sound. No wire, no pin, no hinge gone soft." He straightened and looked toward the doorway where Ari stood. {{c1}}"I'll not smash it and I'll not leave it. There's a key in this abbey that fits it, and whoever sealed this cell has it on them."

He wrapped the cloth back over the chest, lifted it, and settled it against his hip under the bowl. At the threshold he paused and looked back once at the broken mirror and the empty recess, and the drip in the wall counted off another long gap. {{c1}}"The Guard Post first. If there's a peg for a key, it'll be there, and I want a wall at my back before I try that hasp with anything at all."
```

## Turn 56, enter: Brann and I go on into the Root Cellar, and stop at the entrance to look at it.

- Stored after it: H13 Cave-in, set off by moving the propped beam; strength, moderate, deadly
- Place: Root Cellar; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: New fact: The Root Cellar's storage bins have been dragged aside to expose a hole in the mortar, and a coil of rope beneath the... / Brann remembers: The Root Cellar past the Guard Post has a hole broken through the mortar behind dragged-aside storage bins, running w... / New place: Root Cellar / Now at: Root Cellar

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The crawl from the Guard Post opens into a cellar that smells of wet earth and old roots. The ceiling is low and ribbed with stone, and thin pale rootlets hang through the cracks, some of them swaying faintly in a draught that comes from somewhere deeper in. Along the far wall, a bank of storage bins and wooden racks has been pulled away from the stone, and behind them the mortar is gone, leaving a ragged hole a man could squeeze through. A lantern hangs from a hook by the entrance, its glass smoked black, and beneath it a coil of rope has been laid out in a neat spiral with a knot at the end, as though someone meant to come back for it.

Brann set the chest and the bowl down just inside the threshold and stood listening, head tilted, one hand resting on the iron rings of the chest. {{c1}}"Water," he said at last, low. {{c1}}"Running water, past that hole. Could be the cistern come round again, or something we've not seen." He nudged the rope coil with his boot, and the knot slid a finger's width across the stone. {{c1}}"That's not been down here years. Rope doesn't stay that supple."
```

## Turn 57, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Root Cellar; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann's hand stayed flat on the iron rings of the chest through all of it, and he never once turned his head from the dark past the hole. When the last of it was told he straightened and wiped his palm on his breeches, as though the stone had left something on it. {{c1}}"Abbot kept his lamps lit and his doors barred, and here we are in his cellar with a bowl he'd have died before he let out of his sight." He crouched by the rope coil and ran a thumb along the knot, then lifted the coil and weighed it in his hand. {{c1}}"That's a man's rope, and it's been coiled to be picked up quick. Whoever sealed the mirror cell didn't seal this hole — they came down here after, and they'll come back down it." He slung the rope over his shoulder and took up the bowl in the crook of his arm, the chest against his hip. {{c1}}"So we don't wait to be found. The key's either past that hole or on the man who owns this rope, and either way he's between us and daylight. We go through, and we go now."
```

## Turn 58, trigger: I drag the propped beam aside to make room to pass.

- Place: Root Cellar; hit points: 52
- Hazard met: "triggers: sprung"; went off: H13; story set: 0; refused: none
- Shown: Strength saving throw: d20 15 = 15 against 15. Success. / Cave-in goes off: 8 damage, halved by the save. Ari takes 8 damage (52/60 hit points).
- Story proposed: not applied: {"character":"player","change":"damage","severity":"serious","with":"falling stone","by":"the collapsing cellar roof"}, because "Ari took half the harm of the Cave-in when the beam's removal brought the roof down."

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H13", "how": "triggers", "character": "Ari"}}

The beam scrapes back across the flagstones and Ari's shove brings the low arch down on them all at once — mortar, stone, and the ceiling's cracked ribs above the hole letting go in a long grinding sigh. Dust bursts out in a grey sheet, then the roof of the cellar drops its load where the beam had been holding it. Ari is caught by the edge of it and driven to one knee, grit filling the mouth and stinging the eyes. When the air clears enough to see, the hole in the mortar is wider and lower than before, and the way through is open. Brann has the chest and bowl pressed against the wall and the rope still over his shoulder, and he spits dust and looks at the fresh rubble, then at Ari. {{c1}}"That was the roof, not the wall. Next one won't be propped either." He steps over the fallen stone and ducks into the opening, and the sound of running water comes up close and cold from the dark beyond.
```

## Turn 59, after: I catch my breath and ask Brann whether he is hurt.

- Place: Root Cellar; hit points: 52
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann set the chest down on the fallen stone and turned his hands over in the lantern light. The knuckles were scraped raw from the bell weight, and now a fresh graze of grit had opened along one wrist where the dust had driven it. He flexed his fingers, one at a time. {{c1}}"Nothing that won't keep," he said. "I've had worse off a cart wheel." He wiped his palm down his thigh and looked at Ari's leg, where the dart had gone in. {{c1}}"And you're favouring that. Say so now or say nothing, but I'd sooner know before we're under water again." He bent and worked the chest back up against his hip, the bowl tucked under his arm, and nodded at the low opening. The water beyond it ran loud and close, and a cold breath of it came through the gap, smelling of stone and something older.
```

## Turn 60, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Root Cellar; hit points: 52
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "holding": []}

Brann hauled the chest up onto his shoulder and settled the bowl in the crook of his arm, then stood a moment in the cold breath coming through the gap, letting his eyes go over the rubble and the rope and the dark beyond. {{c1}}"Bowl goes up the Long Stair to daylight, and the chest opens when we've got the key to it. Whoever sealed that mirror cell knows both are gone, and they'll be back for them — so I don't mean to still be kneeling in this dirt when they do." He ducked through the low opening first, one boot finding the wet stone beyond, and his voice came back flat and steady over the running water. {{c1}}"Come on, then. Watch the footing."
```

## Turn 61, enter: Brann and I go on into the Clock Vault, and stop at the entrance to look at it.

- Stored after it: H14 Spring Hammer, set off by turning the brass key in the clock; strength, moderate, serious
- Place: Root Cellar; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The Clock Vault holds twelve iron floor plates in a ring, each with a brass pin; eleven are dusted over and the twelf... / New place: Clock Vault

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The passage past the hole widens into a vaulted chamber, and the lantern light reaches only the near wall before it gives out. Set into the floor in a ring are twelve iron plates, each the size of a shield, each with a brass pin at its centre. Eleven of them are dull with dust; the twelfth, nearest the far wall, has been wiped clean, and its pin is pulled up a finger's width. The vault's air is cold and dry, and the only sound is the wet drip of the passage behind them. Brann sets the chest down and puts his back to the wall, and the bowl stays in the crook of his arm. {{c1}}"Eleven and one," he says, and his voice stays low. "The tally said eleven. Somebody's been counting in here, and they didn't count the last one." His boot hovers over the flagstones and does not come down.
```

## Turn 62, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Root Cellar; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann's boot came down on bare flagstone, well clear of the ring, and he crouched to sight along the plates at floor level. The clean one sat apart from the rest, its brass pin standing proud, and a thin line of dark grease ran from the pin's collar into a seam in the stone. {{c1}}"Twelve plates and one of them worked recent," he said. "The dust on the others is a finger thick, and nobody wipes a plate unless they mean to turn it. That pin's been pulled for a reason, and I'd sooner know the reason before I put weight anywhere near it." He straightened and walked the wall instead, one hand flat on the stone, counting paces to the far end. {{c1}}"The far plate's the only one with a clear run to that wall. If there's a lock in this room, it's in the wall behind it, not in the floor."
```

## Turn 63, trigger: I turn the brass key in the clock as far as it goes.

- Place: Root Cellar; hit points: 55
- Hazard met: "triggers: sprung"; went off: H14; story set: 0; refused: none
- Shown: Strength saving throw: d20 12 = 12 against 15. Failure. / Spring Hammer goes off: 5 damage. Ari takes 5 damage (55/60 hit points). / Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H14", "how": "triggers", "character": "Ari"}}

The key turned with a heavy click, and the Spring Hammer answered — a bar of iron snapping down from the wall seam with a sound like a dropped anvil. It caught Ari square across the shoulder and back, driving them to one knee on the flagstones, and the key shivered in the lock as the hammer's spring gave out with a long dying hiss. The room smelled suddenly of hot metal and old oil.

Brann was there before the dust settled, hauling Ari upright by the arm and turning them to look at the torn cloth and the red already darkening beneath it. {{c1}}"That's the clock done its work," he said, and his jaw was tight. "Now you hear me plain. The bowl goes up the Long Stair to daylight, and the key to that chest comes out of here in my hand — and I'll not stand in this vault watching the both of us get hammered flat by a dead abbot's toys while the one who locked it walks back in." He set the bowl down on the fallen bar, squarely in the light, and looked at the far wall where the seam had opened. {{c1}}"So which is it, then. The way up, or the lock."
```

## Turn 64, after: I catch my breath and ask Brann whether he is hurt.

- Place: Root Cellar; hit points: 55
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "holding": []}

Brann turned his forearm over in the lantern light and held it out. The welt from the gallery blade ran red across it, scabbed at the edges and no longer weeping. {{c1}}"That's the worst of mine," he said, and let the sleeve drop. "The weight in the bell room skinned me, and this is the rest of it." He looked at the shoulder of Ari's tunic, where the cloth had parted and the skin beneath had gone dark and shiny, and his mouth set. {{c1}}"Now that one I'd not trade for mine. You're carrying it in the way you stand."

He picked the lantern up off the fallen hammer bar and held it low, so the light spread flat across the iron plates. The clean one nearest the opened seam sat in its own small circle of brightness, its brass pin still up. Beyond it the seam in the stone showed a slot of black, no wider than a door left ajar, and the air moving out of it was cold enough to fog the brass. {{c1}}"The hammer's spent, and the pin's still standing," Brann said. "Whatever it was holding back, it's not holding it any longer. I'll not put my weight on that plate to find out what's under it — but I'll stand at the seam and look, if you're of a mind to." He set his boots wide on the bare flagstone and waited, the lantern steady.
```

## Turn 65, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Root Cellar; hit points: 55
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari chose the way up the Long Stair over opening the vault seam, so the chest key stays behind in the Clock Vault.

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann looked at the pack on Ari's shoulders, then at the seam he had offered to stand by, and let his breath out through his nose. {{c1}}"Aye. Then it stays shut," he said, and took his weight off the flagstone. He went back for the bowl and the chest, settled the chest against his hip, and set the bowl on top of it with his hand flat over the rim. {{c1}}"Up the stair, then, and the key can wait on the wall."

He led the way back through the broken mortar into the cellar, and stopped there with his head turned toward the hole in the far wall. The rope under the lantern hung where it had been coiled, still supple, its end frayed where it had been cut and not untied. {{c1}}"Somebody came through here and went back out the same way," he said. {{c1}}"That hole's the only way to the vault, and the vault's where the hammer was set. So they're not in there. They're behind us, or they've gone up." He nodded toward the Guard Post and the dark stairs beyond it. {{c1}}"Go on, then. I'll have the bowl in daylight before the morning's out."
```

## Turn 66, enter: Brann and I go on into the Dormitory, and stop at the entrance to look at it.

- Stored after it: H15 Adder Nest, set off by reaching under the nearest bunk; constitution, moderate, serious
- Place: Dormitory; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New place: Dormitory / Now at: Dormitory

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The passage opens into a long room of iron bed-frames, their straw pallets rotted to grey fluff and their blankets folded small at the foot of each, as though the sleepers had been tidy about leaving. The smell is dry dust and old wool. Brann sets the chest down at the threshold and steps in only far enough to look, the bowl tucked against his ribs. {{c1}}"Dormitory," he says. "Twelve beds, and I count them without moving my feet. Somebody slept here in a row, every night, and then all of them stopped at once." He tips his head at the nearest frame, where a single boot sits on the floor beside the pallet, its mate gone. {{c1}}"One boot. You don't leave one boot and walk out."

He shifts his weight, the bowl's rim catching the grey light from a shuttered window, and looks back down the dark they came by. {{c1}}"The stair's still below us, and the morning's not waiting on my curiosity. But I'll say this much — the bowl goes up to the daylight, and I'll not be sidetracked by a room full of beds. Whatever happened to these folk, it happened before we came, and it'll keep." He lifts the chest again and stands square in the doorway, waiting on the way they came.
```

## Turn 67, quiet: I stand still by the entrance and listen for anyone else.

- Place: Dormitory; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

The dormitory holds its quiet. Dust hangs in the grey strips of window-light, and the iron frames tick as the morning warms the stone. Nothing moves among the beds. Then, from somewhere past the shuttered window, a scuff of grit — slow, deliberate, like a boot heel dragged across flagstones, and a low voice muttering that cuts off as soon as it starts.

Brann has heard it too. He sets the chest down without a sound and brings the bowl in against his chest, his free hand going to the hilt at his belt. {{c1}}"Outside," he says, barely above a breath. {{c1}}"Past that shutter. Somebody's walking the cloister and they've not gone quiet on purpose." He edges along the wall toward the window, keeping clear of the frames, and puts his eye to the gap between the boards.
```

## Turn 68, trigger: I reach under the nearest bunk for anything the brothers left.

- Place: Dormitory; hit points: 49
- Hazard met: "triggers: sprung"; went off: H15; story set: 0; refused: none
- Shown: Constitution saving throw: d20 2 = 2 against 15. Failure. / Adder Nest goes off: 11 damage. Ari takes 11 damage (49/60 hit points). / Applied state updates: 1 / New fact: Two armed men walk the cloister outside the Dormitory's shuttered window: one carries a lantern on a hook at the cloi... / New fact: A loose floorboard under a Dormitory bed hides a clay jar sealed with wax and fish-stamped lead foil, wound in hide c...

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H15", "how": "triggers", "character": "Ari"}}

Ari's hand finds the edge of a strip of floorboards under the nearest frame, and the board lifts out of its groove with a dry crack. Below it, packed in a nest of grey straw, lies a coil of thin hide cord wound around a squat clay jar stoppered with wax, its neck sealed with a strip of lead foil stamped with a fish. The jar is warm from the morning, and something inside shifts with a soft slither when the frame above it settles.

At the shutter, Brann has not moved. His eye is still at the gap. {{c1}}"Two of them," he breathes, and his hand tightens on the hilt. {{c1}}"One's got a lantern hung on a hook by the cloister arch, and he's counting on his fingers — counting something off, like he's lost his place. The other's stood in the shadow of the arch and hasn't said a word." A boot scrapes again, nearer the window this time. {{c1}}"They're not searching. They're waiting on something to come out of this door.""
```

## Turn 69, after: I catch my breath and ask Brann whether he is hurt.

- Place: Dormitory; hit points: 49
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari asked after Brann's scraped knuckles before anything else; Brann told them bruised, not broken, and turned the ta...

```text
decision: {"check": null, "attacks": [], "holding": []}

Brann lifts his hand off the hilt just long enough to turn his knuckles in the shutter-light — scabbed and raw from the bell weight, nothing worse. {{c1}}"Bruised, not broken," he says, and puts the hand back where it was. {{c1}}"The men outside are the trouble. The bowl and you go out that door unseen, and that means the cellar way, not the cloister." He draws back from the gap and comes low along the wall to the jar, hefting it in one hand and the bowl in the other. {{c1}}"We take the jar, and we don't come up the stair while that lantern's swinging. Give me a moment to hear which way they walk."
```

## Turn 70, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Dormitory; hit points: 49
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "holding": []}

Brann stays crouched at the shutter a while longer, head tilted, the lantern's glow sliding along the boards and away again. Then he straightens and comes back along the wall with the jar tucked under one arm and the bowl against his ribs. {{c1}}"They walk it slow — arch to arch and back, one turn at a time," he murmurs. {{c1}}"When the lantern goes past the far arch we've got the whole length of the cloister to ourselves." The light beyond the boards swings away, and he's already moving for the doorway, chin jerking toward the dark of the Root Cellar. {{c1}}"Now. Quiet as you can, and stay on the boards I've walked."
```

## Turn 71, enter: Brann and I go on into the Ash Chapel, and stop at the entrance to look at it.

- Stored after it: H16 Fire Jet, set off by stepping on the red tile; dexterity, moderate, serious
- Place: Ash Chapel; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The Ash Chapel's shallow ash bowl has been freshly filled and smoothed by hand, and fresh scuffed tracks lead from a... / New place: Ash Chapel / Now at: Ash Chapel

```text
decision: {"check": null, "attacks": [], "foes": []}

The Root Cellar's bins give way to a low arch Ari had not seen before, its keystone scorched black, and beyond it the air turns to cold ash and old tallow. The Ash Chapel is small and windowless, its floor furred with grey soot that holds the shape of knees worn into it before the altar. A stone slab stands at the far end, swept bare, with a single blackened taper in an iron dish and a shallow bowl of ash set before it.

Brann steps past the threshold and stops dead, the jar and the silver bowl still cradled against him. {{c1}}"Somebody's been tending this," he says, and tips his chin at the ash bowl. {{c1}}"Look at the rim. No dust on it, and it's been filled and smoothed by a hand, not by the roof falling in." The soot underfoot is scuffed in two narrow tracks leading from a gap in the chapel's side wall, tracks pressed flat and fresh, the ash still pale where it was disturbed.
```

## Turn 72, quiet: Before I touch anything, I search the room carefully for traps.

- Place: Ash Chapel; hit points: 60
- Hazard met: "searches: found"; went off: ; story set: 0; refused: none
- Shown: Wisdom (Perception) check: d20 16 = 16 against 15. Success. / Applied state updates: 1 / Brann remembers: A tile of dull red clay lies in the soot by the Ash Chapel's side gap, its mortar newer than the rest of the floor an... / New fact: A dull red clay tile in the Ash Chapel's floor, near the gap in the side wall, has fresh mortar around it and gives u...

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H16", "how": "searches", "character": "Ari"}}

Ari's search runs over the altar slab and the soot-soft floor without a wire or a give — until the edge of the kneeling hollow nearest the side gap. There the soot sits on a tile of dull red clay, the only colour in the room, and the ash over it is thinner than anywhere else, rubbed down to the glaze. A hairline seam rings the tile, and the mortar around it is newer than the rest of the floor, grey where the chapel's stone is black. It would give under a full weight stepping square onto it.

Brann has already turned from the tracks. {{c1}}"That gap in the wall is a door for somebody, and this room's been kept for them," he says, the jar shifting against his ribs. {{c1}}"Tracks come in, tracks go out, and I've not heard the cloister men come round this side once. So we take the bowl and the jar and we go — quick and quiet, and not through the room they're watching." He nods at the red tile without stepping near it. {{c1}}"You first, then. Mind the edge of it."
```

## Turn 73, trigger: I set my foot squarely on the red tile.

- Place: Ash Chapel; hit points: 56
- Hazard met: "triggers: sprung"; went off: H16; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 19 = 19 against 15. Success. / Fire Jet goes off: 4 damage, halved by the save. Ari takes 4 damage (56/60 hit points). / Applied state updates: 1 / New fact: The red clay tile in the Ash Chapel has been triggered and its fire jet is spent, leaving a black streak on the wall...

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H16", "how": "triggers", "character": "Ari"}}

The tile drops a finger's width with a soft grind of mortar, and a jet of flame coughs out of the gap in the side wall, low and fierce, licking across the soot at knee height. Ari is caught at the edge of it; the heat slaps through cloth and the smell of scorched hair rises with the ash. The flame gutters out as suddenly as it came, leaving a black streak on the wall and the chapel's cold air rushing back in.

Brann has the jar and bowl set down and is at Ari's side before the soot settles, one hand flat on Ari's shoulder to steady them. {{c1}}"You're standing," he says, and looks past Ari at the burned streak, then at the gap where the jet came from. {{c1}}"That was meant for whoever came through that gap, not for us. Somebody rigged this room to keep their own door shut." He picks up the silver bowl again, thumb testing its rim as though the heat had reached it too.
```

## Turn 74, after: I catch my breath and ask Brann whether he is hurt.

- Place: Ash Chapel; hit points: 56
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null}

Brann turns his knuckles over in the grey light from the doorway, scabbed and red from the bell weight, and nothing more. {{c1}}"Bruised, not broken," he says. {{c1}}"Worry about the ones that can still bite." He lifts the silver bowl again and holds it out toward the side gap, tilting it so the soot-dark air shows through the mouth. {{c1}}"That jet came out of there low. Whatever they were keeping shut, they were keeping it shut from this side." The jar is already back under his arm, and he is looking at the gap, not the burned streak. {{c1}}"We go up the Stair now, or we go through there. I'd rather the daylight."
```

## Turn 75, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Ash Chapel; hit points: 56
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann lifts the fish-stamped jar off the soot by its hide cord and tucks it under his arm, then crosses the chapel with his boots set wide of the red tile, testing each patch of ash with his heel before he puts weight on it. At the side gap he stops and squints into the dark beyond, where the jet came from, and the draft off it stirs the fine ash at his feet.

{{c1}}"The bowl goes up the Stair with me, and the jar stays under my arm the whole way," he says. {{c1}}"But we don't walk out the front of this place where the cloister men can count us. That gap's their own way in, and it's dark and it's narrow, and I'd sooner be the one coming out of it than the one they find standing in it." He nods back at the doorway they came through, then at the gap. {{c1}}"You've the light and the sense of floors. Lead on, and mind that your pack doesn't catch the edge of the stone."
```

## Turn 76, enter: Brann and I go on into the Tally Room, and stop at the entrance to look at it.

- Stored after it: H17 Closing Drawer, set off by pulling out the bottom drawer; dexterity, easy, minor
- Place: Ash Chapel; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The Tally Room's shelves hold hundreds of lead strips, each stamped with a fish and a number like the one in the alms... / New place: Tally Room

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The passage narrows and then opens into a low room whose far wall is shelving, floor to ceiling, and the shelving is full of tallies — thin lead strips hung on iron pegs in rows, each stamped with a fish and a number, hundreds of them, clicking faintly together in the draft. A drop-leaf table stands under the shelves with a stone inkwell and a stylus still lying where they were set down, and the dust on the tabletop is broken by the clean rectangle where something was lifted away.

Brann sets the jar down on the table and does not take his hand off it. {{c1}}"Eleven," he says, thumbing the nearest strip so it swings. {{c1}}"Same as the one in the box. Every one of these has a number and a fish and nothing else." He turns his head toward the shelving at the back, where the pegs thin out and a narrow gap between two racks shows a darker recess behind. {{c1}}"Somebody's been counting something down here for a long while. I'd like to know what they counted to."
```

## Turn 77, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Ash Chapel; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The Tally Room's lead strips are numbered in ascending order from the front shelves (eleven, twelve, thirteen) to the... / New fact: The lowest rack at the back of the Tally Room swings out on a hidden pivot, and its base holds a drawer; a pale scrat...

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann slides a strip off its peg and holds it flat in the lamplight, tilting it until the fish shows. {{c1}}"Numbers go up as you go back," he says, and taps the row behind the table. {{c1}}"Eleven at the front, then twelve, thirteen. It climbs. Down at the far end it's in the sixties, and some of those pegs are bare." He hangs the strip back and his thumb finds the clean rectangle in the dust. {{c1}}"So something was taken off this table not long ago, and it wasn't a strip, or they'd have left the peg swinging."

He walks the length of the back racks, boots quiet on the packed dirt, and stops where the pegs thin out. The recess behind them is a dark slot in the stone, and the bottom edge of the lowest rack sits a hand's width off the floor there, with a pale scratch worn along the dirt beneath it. Brann crouches, sets his shoulder against the rack's upright, and pushes. It grinds, then gives, swinging out from the wall on a hidden pivot, and the bottom of it drags a clean arc through the dust. {{c1}}"There's a drawer in the base of this one," he says. {{c1}}"Sit it out slow when you do. I'll have my hands on the frame."
```

## Turn 78, trigger: I pull out the bottom drawer and go through the papers in it.

- Place: Ash Chapel; hit points: 58
- Hazard met: "triggers: sprung"; went off: H17; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 16 = 16 against 10. Success. / Closing Drawer goes off: 2 damage, halved by the save. Ari takes 2 damage (58/60 hit points). / Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H17", "how": "triggers", "character": "Ari"}}

The drawer slides out a finger's width, then snaps shut on its own — a spring-loaded catch clacking home inside the rack — and a pair of iron jaws bites out of the drawer's base, closing on Ari's leg. The catch is spent and the drawer hangs loose now, its papers browning at the edges and smelling of old ink.

Brann hauls the rack's frame back a step and lets it settle. {{c1}}"That's their habit all through this place," he says. {{c1}}"A door that shuts itself and a tooth behind it. The drawer's open now and the trap's done — so take what's in it, and then we take the bowl and the jar and go. The tally's climbed past what that box ever held, and I'm not standing down here to find out how high they meant to count.""
```

## Turn 79, after: I catch my breath and ask Brann whether he is hurt.

- Place: Ash Chapel; hit points: 58
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The hidden drawer in the Tally Room's pivoted rack holds a stack of sheets, each listing names with weights in stone...

```text
decision: {"check": null, "attacks": [], "holding": []}

Brann tips his arm over into the lamplight so the sleeve falls back. The iron jaws left a dark line across the forearm, red at the edges and already stiffening, but it's shallow, and he flexes it twice to show it works. {{c1}}"A graze," he says. "It'll be a bruise by tonight and a story by next week." He wipes it once on his tunic and reaches back for the rack's frame, holding it steady where it stands.

Down in the open drawer the papers lie in one flat stack, brown and curling, the top sheet a folded order in a crabbed hand: eleven names, each with a weight in stone set beside it, and beneath them a sum that has been struck through and written again smaller. The rest of the stack is the same, sheet after sheet, names and weights and totals, and the bottom one is dated only by a season. Brann leans over from the frame to look. {{c1}}"That's a count of something carried," he says. {{c1}}"Bodies, or what they weighed. And there's more paper here than there were people in this abbey."
```

## Turn 80, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Ash Chapel; hit points: 58
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The rack eases back into its pivot with a dry scrape, and the drawer hangs open behind it, papers still lifting in the draught. Brann lifts the fish-stamped jar by its cord and tucks it under his arm, then crosses the tally room with his boots set wide of the loose boards, testing each patch of dirt with his heel before he puts weight on it. At the narrow opening he stops and stands aside, the jar held level, and nods Ari through first.

Out in the chapel the ash has gone grey and settled, and the blackened taper in its iron dish throws no shadow at all. Brann follows, pausing by the altar to glance back the way they came, then shifts the jar to his other arm and starts for the gap in the wall. {{c1}}"The bowl's still in the cistern passage," he says. "We take it up the stair, and we keep to the wall the whole way."
```

## Turn 81, enter: Brann and I go on into the Well Shaft, and stop at the entrance to look at it.

- Stored after it: H18 Breaking Winch, set off by turning the winch handle; strength, hard, serious
- Place: Ash Chapel; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New place: Well Shaft

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Past the side gap the passage opens into a shaft, and the air changes at once — cold, wet stone, and a draught moving up from below with a mineral smell to it. A well-head of dressed stone stands at the centre, its rim dark and slick, and the rope that once hung there is gone, cut, with a frayed end still knotted at the ring. Below the rim the shaft falls away into greenish dark, and a sound comes up out of it: not the steady running of the cistern, but a slow irregular knocking, like something shifting in water.

Brann sets the jar down at the threshold and stands with his shoulder to the wall, looking down the shaft before he looks anywhere else. {{c1}}"That's the long way up, and there's nothing to hold but the stone," he says. {{c1}}"We go up it with the bowl, and daylight at the top. Whoever sealed this place will come back by the stair they know, so we're ahead of them only while we keep moving." He picks the jar up again and steps past the well-head, keeping to the wall.
```

## Turn 82, quiet: I stand still by the entrance and listen for anyone else.

- Place: Ash Chapel; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "hazard": null}

The shaft holds its breath. The knocking down below comes twice more, then stops, and water laps against stone somewhere far beneath the well-head. Brann has gone still against the wall, head tipped, listening past Ari rather than at them. {{c1}}"Nothing on the stair," he says at last, low. {{c1}}"That knocking's not a footstep. It's too slow, and it's not getting closer." He shifts his grip on the jar and lifts the lantern toward the wall, where the wet stone runs up in shallow steps worn smooth by generations of hands.

Farther down, past the well-head, the shaft narrows to a turn, and a rope of pale root hangs across the opening at shoulder height. A thin line of daylight shows beyond it, and the air moving up from the turn is dry and smells of dust and old timber. Brann sets one boot on the first step and waits for the knocking to come again, watching the dark at the bottom of the well rather than the way up.
```

## Turn 83, trigger: I grip the winch handle and turn it.

- Place: Ash Chapel; hit points: 56
- Hazard met: "triggers: sprung"; went off: H18; story set: 0; refused: none
- Shown: Strength saving throw: d20 11 = 11 against 20. Failure. / Breaking Winch goes off: 4 damage. Ari takes 4 damage (56/60 hit points). / Applied state updates: 1 / Brann remembers: The winch at the Well Shaft broke when Ari turned the handle, cracking across Ari's hand and forearm, and the drum sp...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H18", "how": "triggers", "character": "Ari"}}

The winch handle gives a quarter turn and then fights back, and the whole shaft answers with a groan. A chain runs out somewhere above, fast, rattling down through a stone channel, and the well-head shudders under Ari's hands as the drum inside it spins free. Then the breaking weight comes — the handle snaps round and drags Ari's arm with it, the iron bar cracking hard across the knuckles and forearm before the ratchet teeth let go. The drum empties with a clatter and the shaft is quiet again, the knocking below gone silent under it.

Brann is there before the echo dies, one hand flat on the well-head, the jar set down hard against the wall. {{c1}}"That was the winch," he says, and there is no anger in it, only the flatness of a man recalculating. {{c1}}"Which means the bucket's gone and the rope's gone with it, and whatever that drum was holding up just dropped." He looks at Ari's hand, then at the dark below the rim. {{c1}}"Can you still grip?"
```

## Turn 84, after: I catch my breath and ask Brann whether he is hurt.

- Place: Ash Chapel; hit points: 56
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann turns his hand over in the lantern light, knuckles red and split where the iron bar caught them, and flexes it once before letting it drop. {{c1}}"Bruised. I've had worse off a wagon tailgate." He picks the jar up again and jerks his chin at the shallow steps. {{c1}}"The winch is what's broken, and I don't put my trust in a drum that's already let go once. We climb, and we carry what we came for."

He works the bowl out from under his arm, the silver dull in the lamplight, and tucks it against the jar. {{c1}}"You take the bowl, I'll keep the jar and the light. One hand on stone, one on the load, and we don't both reach for the same rope that isn't there." He sets his boot on the first step and waits, lantern raised toward the pale root hanging across the turn above.
```

## Turn 85, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Long Stair; hit points: 56
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Now at: Long Stair

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann takes the first steps without ceremony, lantern held low so the flame lies flat and steady, the jar tucked under his arm like a loaf. The steps are worn into shallow scoops that hold water, and his boots find the dry lip of each one. Halfway to the turn he stops, shifts the jar, and reaches back with his free hand to the pale root that hangs across the opening.

{{c1}}"Root's dead," he says, and tugs it loose in one pull. It comes away dry and hollow, and he lets it drop into the dark behind them. {{c1}}"Dry air above. That's the first good sign since the Lamp Hall." He steps into the turn, and the lantern light slides out of the shaft and onto a narrow landing of uneven flagstones, where a low arch opens onto grey morning glare and the smell of wet stone and grass. The stair runs on up beyond it, and past the arch a lean-to of fallen roof timber leans against the cloister wall, its beams silvered with rot.
```

## Turn 86, enter: Brann and I go on into the Reliquary, and stop at the entrance to look at it.

- Stored after it: H19 Weighted Pedestal, set off by lifting the skull from its pedestal; dexterity, very_hard, deadly
- Place: Reliquary; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The Reliquary holds eleven brass lamps, wicks trimmed and oil fresh, set out on a stone table with soft wax at the ed... / New place: Reliquary / Now at: Reliquary

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The passage off the landing is short and lined with empty niches, each one a shallow arch of grey stone, and every arch has been swept clean down to the dust. The Reliquary itself is a low, wide chamber lit by a single slit high in the far wall, so the morning comes in as a pale blade across the floor. Along the west side stands a long stone table, and on it, in a row, are the abbey's lamps — eleven of them, brass and dark with age, set out with the wicks trimmed and the oil fresh. The wax on the table edge is still soft enough to take a print.

Brann sets the jar down beside the doorframe and keeps his lantern low, the flame flat. He looks at the lamps for a long moment, then at the floor beyond the table, where the dust has been disturbed in a wide, patient arc. {{c1}}"Somebody's been keeping these," he says, quiet. {{c1}}"Trimmed wicks, fresh oil. That's not a thief's work. That's a sexton's." He lifts the lantern a little higher and the light finds the far end of the room, where a second arch, narrower than the first, is closed by a door of iron-banded oak with a keyhole worn shiny at the centre.
```

## Turn 87, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Reliquary; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari told Brann about the abbey as it once was; Brann answered that whoever tends the eleven lamps now has kept the wa...

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann listens with his shoulder against the doorframe, the lantern's glow climbing the swept arches one by one as it sways. When Ari stops, the silence in the Reliquary is thick enough to hear the oil settle in the lamp bowls.

{{c1}}"Then the men who built this place would know their lamps by the smell of the oil," Brann says, and steps out onto the flagstones. {{c1}}"And whoever's tending them now has been doing it a long while — long enough to keep the wax soft. Wax doesn't stay soft in a ruin." He crouches by the table's edge, turning his head to sight along the row. {{c1}}"Eleven lamps. Eleven names on that sheet in the Tally Room, and eleven on the tally strip. That's not a sexton's count, that's a roster." He straightens and nods at the iron-banded door. {{c1}}"If the man who keeps these is behind that, I want to know what he's been keeping them lit for. Bowl and jar first, though — they don't go through that door until I know there's a way back out."
```

## Turn 88, trigger: I lift the skull from its pedestal and wrap it in my cloak.

- Place: Reliquary; hit points: 46
- Hazard met: "triggers: sprung"; went off: H19; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 6 = 6 against 25. Failure. / Weighted Pedestal goes off: 14 damage. Ari takes 14 damage (46/60 hit points). / Applied state updates: 1 / Brann remembers: The pedestal in the Reliquary was weighted; lifting the skull from it snapped an iron rod up through the plate and st... / New fact: The pedestal in the Reliquary is weighted, and lifting the skull from it fires an iron rod through the plate; the mec... / New fact: The Reliquary skull's jaw was jarred loose by the rod and hangs by a twist of wire.
- Story proposed: not applied: {"character":"player","change":"damage","severity":"serious","by":"Reliquary pedestal rod"}, because "The rod struck Ari's forearm when the pedestal fired."

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H19", "how": "triggers", "character": "Ari"}}

The pedestal sinks a finger's width with a grinding of grit, and a thin iron rod snaps up through the slot in its top, catching Ari across the forearm and the wrapped skull with a crack that rings off the swept niches. The rod whips back down and the pedestal settles, spent, its plate now sitting crooked in a scuff of grey dust. The skull comes away in the cloak, its jaw jarred loose and hanging by a twist of wire.

{{c1}}"Pedestal was weighted," Brann says, already across the floor with the lantern thrust out to see the slot. {{c1}}"That's the abbot's habit — the thing you want is the thing that bites. Hold still a moment." He sets the lantern on the table between two lamps and turns Ari's arm to the light, thumb pressing along the bone, watching for what the skin does. The brass of the nearest lamp has warmed and puts out a faint smell of oil and old honey.

{{c1}}"Bone's whole, far as I can tell. Bruise will come up purple by noon." He lets go and looks past Ari at the crooked plate, then at the iron-banded door. {{c1}}"He trusted nobody, and he built it so. So what was worth a rod through the arm to keep off that pedestal?"
```

## Turn 89, after: I catch my breath and ask Brann whether he is hurt.

- Place: Reliquary; hit points: 46
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann turns his hand over in the lamplight, knuckles red and split where the weight caught them, and flexes it once before letting it drop. {{c1}}"Bark, not bone," he says. "I've had worse from a cart wheel." He picks the lantern back up and holds it steady over the crooked plate, where the dust has settled in the slot like grey sand in an hourglass. {{c1}}"That rod came up fast and thin. Not meant to kill — meant to make a man let go and think twice." His gaze drifts along the row of lamps, then to the door at the far end, and he lowers the flame until it barely reaches the table's edge. {{c1}}"Whatever's behind that door, the abbot wanted it kept more than he wanted the skull kept. I'd sooner see the lock than guess at it."
```

## Turn 90, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Reliquary; hit points: 46
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The oak door at the far end of the Reliquary has been opened recently: pale grit has been pushed out from under its b...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann crosses the Reliquary with the lantern held low, skirting the table so the eleven flames lean away from him, and stops at the far arch with his palm flat against the oak. The wood is cold and dry, and the keyhole at its centre has been polished bright by a thumb and nothing else. He sets his ear to the panel, listens, then taps twice with a knuckle. The sound comes back dull and short — no hollow behind it, no ring of a room.

{{c1}}"This isn't a door for a man to walk through," he says, straightening. {{c1}}"It's a door for a box. Thick as my wrist, and it's been shut a long while — the wax on the hinges is old and cracked." He crouches and runs a finger along the bottom edge, where a thin line of pale grit has gathered. {{c1}}"And it's been opened since. Grit's been pushed out, not settled in." He looks back over his shoulder at Ari with the lantern between them. {{c1}}"The abbot kept the skull out in the open where a thief could reach it and take a rod for his trouble. What he put behind this, he didn't want found at all. So we don't force it. We find who's been opening it."
```

## Turn 91, enter: Brann and I go on into the Ice Store, and stop at the entrance to look at it.

- Stored after it: H20 Pit Trap, set off by stepping on the straw mat; dexterity, moderate, serious
- Place: Ice Store; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The Ice Store holds signs of a recent occupant: a nest of straw and sacking with a folded blanket, tin cup and hard l... / New place: Ice Store / Now at: Ice Store

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The passage past the Reliquary's far arch is short and narrow, and the air changes as they go down it — cold, then colder, and carrying a smell like wet slate and old straw. The Ice Store opens ahead of them, a low chamber cut deep into the rock, its walls furred white with frost that glitters in the lantern light. Rows of stone troughs run along both sides, sunk into the floor, and every one is empty but for a skim of meltwater at the bottom.

At the far end, a single trough is heaped with straw and sacking, and someone has made a nest of it — a folded blanket, a tin cup, the heel of a loaf gone hard. Beside it, a wooden pallet holds a pair of boots set neatly side by side, toes pointing at the door. The frost on the floor around the pallet has been scuffed away by a circle of pacing feet.

Brann steps in slowly, lantern raised, and the flame steadies. {{c1}}"There's the one who's been opening that door," he says, low. "And he's not far off — this straw's still dry in the middle." He crouches at the pallet and touches the boots, turning one over. The sole is caked with pale grit, the same pale grit that lay under the oak door. {{c1}}"Went out barefoot, then. Or in something else."
```

## Turn 92, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Ice Store; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The Ice Store's nest holds a folded blanket, a tin cup that smells of mint, and boots set neatly by the pallet with p...

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann sets the boot back down beside its mate, toes squared to the doorway, and wipes his palm on his thigh. {{c1}}"Somebody's been living down here long enough to keep a nest dry and fold a blanket the same way every night," he says. {{c1}}"That's not a thief passing through. That's a man with a routine." He turns the tin cup upright with one finger and tips it — empty, but the inside still smells faintly of mint.

He walks the row of troughs with the flame held low, and where the frost has been scuffed he crouches to sight along the floor. {{c1}}"Barefoot, and careful about it. Boots off at the door, like a house." His mouth works. {{c1}}"And that's what bothers me. He's been opening the abbot's door and shutting it behind him, and he's still got the manners to wipe his feet. Whatever he's been taking out of there, he didn't want it tracked back to this straw." He straightens and nods at the doorway behind them. {{c1}}"Cold's kept the smell of him in. Give me a moment and I'll tell you which way he went out."
```

## Turn 93, trigger: I step onto the straw mat, and feel it give under me.

- Place: Ice Store; hit points: 50
- Hazard met: "triggers: sprung"; went off: H20; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 2 = 2 against 15. Failure. / Pit Trap goes off: 10 damage. Ari takes 10 damage (50/60 hit points). / New fact: The straw mat in the Ice Store hid a pit trap; it has sprung and is spent.

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H20", "how": "triggers", "character": "Ari"}}

The mat sinks the breadth of a shoe and there is a crack, deep and flat, like a frozen puddle giving way. The floor drops out from under Ari's boot; the straw comes with it, and Ari goes down into a pit lined with broken stone, the edge catching the shin and the hip before the bottom takes the weight. Cold grit and old mortar dust hang in the lantern light. The trap is spent now, its cover split and hanging in the hole.

Brann is at the lip before the dust settles, lantern thrust out over the opening, and his voice comes down hard. {{c1}}"That's the abbot's welcome, then. He'd sooner break a leg than lose a spoon." He braces a boot on the sound stone and reaches down. {{c1}}"Take hold. Slow."

Once Ari is up and sitting on the edge of the hole, he crouches beside the ruined mat and turns a corner of it over, then points at the straw still caught in the split seam. {{c1}}"Mint in the cup, blanket folded square, boots lined up like a soldier's kit. I've been saying a careful man. Now I'll say it plainer — that's a man who does a thing the same way every day of his life." He looks toward the frost-scuffed circle around the pallet. {{c1}}"And a man who paces in circles by his bed has something on his mind he can't put down. We go after him before he comes back to find his nest broken."
```

## Turn 94, after: I catch my breath and ask Brann whether he is hurt.

- Place: Ice Store; hit points: 50
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann holds his scraped hand up to the flame and turns it over, flexing each finger in turn. {{c1}}"Bruised. Not broken." He lets it drop and takes up the lantern again. {{c1}}"The one I'm worried about is the fellow who built that pit. A man that tidy doesn't leave one door unguarded." He steps over the split mat, lifts the folded blanket off the pallet and shakes it out, then sets it down again exactly as it lay.

The frost at the doorway has kept a trail after all: two bare prints side by side, then a third, the toes of it smeared where the foot turned back. Brann crouches and follows the line of them with the lantern until they fade into the dark of the passage that runs past the troughs. {{c1}}"He came in this way and stopped here to think. Then he went on." He straightens, and his knuckles are white on the handle. {{c1}}"Down that passage, or back up the stair past us. I'd sooner know before he chooses for me."
```

## Turn 95, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Ice Store; hit points: 50
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The lantern light pulls away from the pallet and gathers at the passage mouth, where the bare footprints thin out into the dark. Brann sets the flame down low beside them and holds it there, and the prints hold for a few paces before the frost gives way to wet stone. {{c1}}"He's gone on past the troughs," he says. {{c1}}"Not back up the stair, unless he's clever enough to walk it backwards." He works the lantern's bail into his fist and glances at the gap behind them, then at the passage ahead. {{c1}}"One way, then. Keep to the wall side and mind what your boots find."
```

## Turn 96, enter: Brann and I go on into the Abbot's Study, and stop at the entrance to look at it.

- Stored after it: H21 Poisoned Seal, set off by breaking the wax seal on the letter; constitution, hard, deadly
- Place: Ice Store; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New place: Abbot's Study

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The passage opens into a room that is not a store at all. A long table stands against the far wall, its top clear but for a single iron lamp, and behind it a high-backed chair is pushed back at an angle, as though someone had risen in a hurry. Rows of shelves hold nothing but clean rectangles in the dust where books once sat. Over the cold stone lies a faint smell of lamp oil and ink gone dry.

Brann keeps to the wall side, flame held low, and his eyes go first to the chair, then to the floor beneath it. {{c1}}"He sat here," he says, and taps the dust with the toe of his boot. {{c1}}"Sat and got up quick. That chair's not squared to the table like the rest of this place." He looks back at the doorway they came through, then down the length of the room toward a second arch at the far end. {{c1}}"I'll not have him slipping past us up the Long Stair while we stand here reading his shelves. We find where he went, and we find him before he finds his nest broken."
```

## Turn 97, quiet: Before I touch anything, I search the room carefully for traps.

- Place: Ice Store; hit points: 60
- Hazard met: "searches: unchanged"; went off: ; story set: 0; refused: none
- Shown: Wisdom (Perception) check: d20 9 = 9 against 20. Failure. / Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H21", "how": "searches", "character": "Ari"}}

Ari's hands move along the table's underside, the chair legs, the shelf edges, the seam of every flagstone from the doorway inward. Nothing gives. The dust lies even where the chair has not been dragged, and the iron lamp sits square in its ring, cold to the touch. Under the table, a dry ink stain has soaked into the stone, and a single pen nib lies in the corner where it fell.

Brann has not moved from the threshold. He watches Ari work with the flame tipped toward the floor, and when Ari straightens he grunts once. {{c1}}"Then we've got a clear road and a man ahead of us on it." He steps in at last, sets the lantern on the table and turns the chair square with the table himself, slowly, as if putting a room back to rights. {{c1}}"He left his pen. A careful man leaves his pen, he's not coming back to fetch it." He nods toward the second arch, where the passage narrows into dark and the air smells faintly of cold water.
```

## Turn 98, trigger: I break the wax seal and unfold the letter.

- Place: Ice Store; hit points: 45
- Hazard met: "triggers: sprung"; went off: H21; story set: 0; refused: none
- Shown: Constitution saving throw: d20 5 = 5 against 20. Failure. / Poisoned Seal goes off: 15 damage. Ari takes 15 damage (45/60 hit points). / Applied state updates: 1 / Brann remembers: The wax-sealed letter in the Abbot's Study was itself trapped: breaking the seal released a bitter poison that burned... / New fact: The wax-sealed vellum in the Abbot's Study is poisoned; breaking its seal releases a bitter substance that burns the...
- Story proposed: not applied: {"character":"player","change":"condition_added","condition":"poisoned","by":"Poisoned Seal","with":"the poisoned wax seal on the abbot's letter"}, because "Ari broke the seal and the letter's poison took hold."

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H21", "how": "triggers", "character": "Ari"}}

The wax splits with a dry crack, and the vellum underneath is stiff with age, the folds gone brittle and pale along their creases. A breath of something bitter lifts off it, thin as ash, and Ari's fingertips and then the whole hand begin to burn — a deep, spreading heat that climbs the wrist, and the edges of the room swim. The letter's ink runs as the fingers clench on it: the first word is legible still, {{?}}"To the abbot, from his brother in the salt trade," and after that the lines blur into a smear of brown.

Brann's hand closes on Ari's shoulder and shoves them back from the table, away from the paper, and he is already dragging the lantern close to look at Ari's palm. {{c1}}"That's not the ink," he says, flat. {{c1}}"The seal was a trap. Someone wanted the reader to breathe it." He lets the vellum lie where it fell and does not touch it. {{c1}}"Sit. Put your hand in the trough water back down the passage, and don't wipe it on your clothes."
```

## Turn 99, after: I catch my breath and ask Brann whether he is hurt.

- Place: Ice Store; hit points: 45
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "holding": []}

Brann turns his hand over in the flame's glow, knuckles red and split where the bell weight caught them, and flexes it once. {{c1}}"Scrapes. I've had worse off a wagon wheel." He nods at Ari's hand, still held away from the body, and his jaw sets. {{c1}}"That's what I'm minded to worry over. Seal like that, someone wanted a reader dead, and the man who set it may be the one who broke his nest and walked out of here. I'll not stand in a room with a man like that behind me and poison in your blood." He takes Ari's elbow and steers toward the doorway. {{c1}}"Trough water. Now. Then we're out of the abbey and up the Long Stair into daylight, and the man can keep his abbey."
```

## Turn 100, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Long Stair; hit points: 45
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Now at: Long Stair

```text
decision: {"check": null, "attacks": [], "holding": []}

The meltwater in the near trough is cold enough to sting, and the burn in Ari's hand dulls to a throb as the water clouds faintly grey around the fingers. Brann stands over the trough with the lantern held low, watching the hand rather than the room, and when he sets the lantern down he wipes his own knuckles on his sleeve without taking his eyes off it.

He lets the hand stay in the water a while longer than seems needed, then lifts the lantern and turns for the passage. {{c1}}"Up the Stair, then. Step where I step and keep off the seventh tread — it's the one that folds." He is already moving, boots scuffing the frost, the iron alms box still clamped under his arm.
```

## Turn 101, enter: Brann and I go on into the Tool Loft, and stop at the entrance to look at it.

- Stored after it: H22 Snare Line, set off by crossing the cord stretched over the floor; dexterity, easy, minor
- Place: Tool Loft; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Brann remembers: The Tool Loft holds tarred rope, a whetstone, hard tallow and a mallet, and a ladder to a roof hatch whose edge has b... / New place: Tool Loft / Now at: Tool Loft

```text
decision: {"check": null, "attacks": [], "holds": []}

Cold air slides out of the loft past them, carrying the smell of hemp and lamp oil, and the room beyond the doorway is narrow and long under a slope of roof beams. Ropes hang in coils from pegs along the left wall, tarred and stiff, and on a bench beneath them lie a whetstone, a pot of tallow gone hard, and a small mallet. A ladder climbs to a hatch in the roof, and the rungs are worn bright in the middle.

Brann sets the alms box down on the threshold stone and leans to look along the bench without stepping in. {{c1}}"Oil and a stone. Somebody kept the Gallery blade up here, then." He tips his head toward the hatch. {{c1}}"That'll be the roof, and the roof's how a man gets out of an abbey without using a door." He lifts the lantern higher and the light runs up the ladder to the hatch boards, where a fresh splinter has been torn from one edge.
```

## Turn 102, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Tool Loft; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann listens with his back to the ladder and the lantern hanging low at his side, and when Ari is done he looks along the row of pegs and the stiff coils of rope as if counting them against something. {{c1}}"Eleven lamps, eleven names, and a loft where the blade was kept oiled. That's not a house of prayer, that's a man keeping a ledger of who's owed." He picks up the alms box again and settles it under his arm. {{c1}}"And it doesn't change what's in your blood. This abbey's got a long memory and I'd sooner it forgot us." He steps past the bench toward the hatch, and the boards overhead shift a little in the draught.

{{c1}}"Roof hatch is splintered fresh, so it's been used, and a roof's a shorter road than the Stair — but it's a climb in the dark with a trap above us that folds." He sets his shoulder to the ladder and looks back over it. {{c1}}"Daylight's the thing now. Poison don't wait on a man's curiosity, and whoever set that seal is still out there counting his eleven. So we go up, and we go quick."
```

## Turn 103, trigger: I kneel by the cord of the Snare Line and carefully disarm it.

- Place: Tool Loft; hit points: 60
- Hazard met: "disarms: disarmed"; went off: ; story set: 0; refused: none
- Shown: Dexterity (Sleight of Hand) check: d20 19 = 19 against 10. Success. / Applied state updates: 1

```text
decision: {"check":{"kind":"skill","ability":"dexterity","skill":"sleight of hand","difficulty":"moderate","reason":"Carefully disarming a found snare without setting it off is uncertain and a mistake would matter."},"attacks":[],"hazard":{"id":"H22","how":"disarms","character":"Ari"}}

The cord goes slack in Ari's hands as the loop comes free of its peg, and the bent iron pin that held the tension drops to the boards with a small flat click. No spring left in it now; the line lies coiled and harmless against the wall, just hemp and tar like the rest.

Brann has turned from the ladder, lantern raised, watching the cord rather than the hatch. {{c1}}"So there was a line strung across the way in," he says, and the light swings once toward the doorway. {{c1}}"Man who oils a blade and leaves a snare at his own door is a man who means to be left alone. That's twice now this abbey's tried to bite us on the way out." He nods at the ladder. {{c1}}"Up, then. I'll hold the rungs for you."
```

## Turn 104, after: I catch my breath and ask Brann whether he is hurt.

- Place: Tool Loft; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann turns his scraped hand over in the lantern light, knuckles red and split where the bell weight caught them, and flexes it once, slow. {{c1}}"That's the worst of it. A bell weight and a floor that gave way — I've had worse from a cart wheel." He wipes the hand on his sleeve and takes hold of the ladder's rungs with both of them, the lantern hung from a peg beside it. {{c1}}"You, though — the hand's still in the water, so to speak. If that poison's working on you, I'd sooner know it before I'm hauling you through a hatch."
```

## Turn 105, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Tool Loft; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann watches the pack settle on Ari's shoulders, then lets go of the ladder and picks the lantern back up, holding it low so the flame won't smear the hatch boards. {{c1}}"Then we're done with this loft. Daylight first, and I don't mean a crack of it through a broken roof — real daylight, and the Long Stair under our boots." He pulls the alms box out from under his arm and weighs it once in his scraped hand. {{c1}}"This goes up the Stair with us. Whatever's in it, it's not staying down here for the man who set that seal to find." He steps to the doorway and waits there, lantern raised, while the draught from the passage moves the stiff ropes on their pegs behind him.
```

## Turn 106, enter: Brann and I go on into the Font Chamber, and stop at the entrance to look at it.

- Stored after it: H23 Scalding Font, set off by lifting the lid of the font; dexterity, moderate, serious
- Place: Font Chamber; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New place: Font Chamber / Now at: Font Chamber

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The passage past the loft narrows, then opens into a chamber so broad the lantern only finds its first few paces. Water moves somewhere in the dark, slow and shallow. The floor ahead is laid in a wide ring of shallow stone basins, dry and dust-filled, and at the ring's centre a squat font of pale stone stands on a low plinth, its bowl brimming to the lip with black water that does not stir. The rim is carved all the way round with small fish, each one facing in toward the bowl.

Brann sets the alms box down against the doorjamb and holds the lantern out at arm's length, letting its light crawl round the ring of basins. {{c1}}"Font with the lid off and the water still in it," he says. {{c1}}"And the fish all swimming inward. That's a man who wanted you to come to the middle." He crouches and lays the flat of his scraped hand on the nearest flagstone, then the next. {{c1}}"Near one's sound. That's as far as a lantern tells me. The Long Stair's back the way we came and down past the Reliquary, so this is a detour — unless there's another way up from here, and I'd want to see it before I trust it."
```

## Turn 107, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Font Chamber; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

The lantern's light runs out across the basins and dies against the far wall, where a low arch shows, half choked with fallen stone. Brann bends over the nearest basin and drags a boot through the dust in it, leaving a clean grey stripe. {{c1}}"Dust in every one of them, and that font full to the brim. Somebody swept this room and then stopped," he says. He straightens and points the lantern at the carved rim. {{c1}}"Fish facing in means the middle's the point of it. I've seen a cistern built like that, in a town that didn't want strangers at the well. You came for the water, and the water's where they'd have you." He lifts the lantern higher, toward the arch. {{c1}}"That's a way out of here, by the look. Whether it climbs or drops, the dark won't say."

He crosses to the arch without waiting and crouches at the fallen stone, turning a loose block over to see which face of it is weathered. The water in the font gives one small sound behind him, like a drip landing, though nothing has touched it.
```

## Turn 108, trigger: I wedge the valve of the Scalding Font shut so it cannot fire.

- Place: Font Chamber; hit points: 60
- Hazard met: "disarms: disarmed"; went off: ; story set: 0; refused: none
- Shown: Dexterity (Sleight of Hand) check: d20 18 = 18 against 15. Success. / Applied state updates: 1 / New fact: The Scalding Font's valve is wedged shut and the font can no longer fire.

```text
decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "Sleight of Hand", "difficulty": "moderate", "reason": "Jamming the valve so it holds against pressure is fiddly work with an uncertain outcome."}, "attacks": [], "hazard": {"id": "H23", "how": "disarms", "character": "Ari"}}

The bronze valve gives a quarter-turn and seats with a gritty click, and the black water in the bowl shudders once, settles, and goes flat. No hiss follows it. The fish-carved rim holds only the lantern's reflection now, and the chamber stays quiet.

Brann straightens from the fallen stone and turns his whole body toward the font, listening to the silence where a trap should have been. {{c1}}"That's the font dealt with, then," he says. {{c1}}"But I'll not trust a basin that was waiting to scald us, and I'll not trust the Stair that dropped you, until I've seen daylight on my own feet. There's a passage in this arch. I'll know whether it climbs or drops before we go another pace into the dark." He drags a fallen block clear of the opening, and cold air moves out of it, carrying the smell of wet stone and old soot.
```

## Turn 109, after: I catch my breath and ask Brann whether he is hurt.

- Place: Font Chamber; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The passage through the Font Chamber's half-blocked arch climbs, its flagstones worn in the middle from many feet; Br... / New fact: The passage through the Font Chamber's half-blocked arch climbs on worn flagstones rather than dropping.

```text
decision: {"check": null}

Brann turns his knuckles over in the lantern light, red and split where the bell weight caught them. He flexes the fingers once, slow. {{c1}}"Bruised, not broken. I've had worse from a mule," he says. {{c1}}"It's the hand that holds the lantern, so it'll do." He wipes it on his coat and takes up the lantern again.

The arch breathes cold past him, and he leans into it with the light held low. {{c1}}"Stones laid flat, and they're worn in the middle — a lot of feet, going one way." The lantern's glow slides up a slope of rubble and then vanishes into black. {{c1}}"It climbs. Not far, and not clean, but it climbs. Give me a moment to see what's under the loose stuff before you follow me in." He sets a boot on the first of the fallen blocks and shifts his weight onto it, testing.
```

## Turn 110, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Font Chamber; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "holding": []}

Blocks shift under Brann's boot, one grinding loose and sliding a hand's width down the slope before it jams against another. He leans into it, frees a second stone and sets it aside, then a third, working the rubble clear from the bottom up with the lantern hung on a jutting beam above him. Cold air keeps pouring out of the gap, and with it a thin sound — water, somewhere above, running steady over stone.

{{c1}}"Stair's sound under all this," he says, straightening with the light held up to the opening. {{c1}}"Dressed stone the whole way, and no rail. Whoever built it meant it for one pair of feet at a time." He lifts the lantern off the beam and steps back from the arch, leaving the way open. {{c1}}"I'll go up first and count the treads aloud. You keep a stride behind, and if a tread gives, you're not on it." He sets his boot on the first worn stone and starts up.
```

## Turn 111, enter: Brann and I go on into the Record Vault, and stop at the entrance to look at it.

- Stored after it: H24 Drop Gate, set off by walking under the iron gate; dexterity, hard, deadly
- Place: Font Chamber; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The Record Vault at the top of the arch passage holds a wall of lead tally strips on iron pegs, each stamped with a f... / New place: Record Vault

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The worn flagstones give out onto a broad, cold landing, and the sound of running water grows until it is plainly ahead of them, dropping over stone somewhere above. The lantern finds a vaulted chamber beyond — and the whole far wall of it is shelving, floor to ceiling, racked with iron pegs. From the pegs hang thin lead strips, hundreds of them, each stamped with a fish and a number, and they turn softly in the draught, ticking against one another like rain on a roof.

Brann comes up the last tread and stops, the lantern held out at arm's length, counting under his breath as the light passes along the wall. {{c1}}"Eleven," he says at last. {{c1}}"That tally in the alms box was eleven. These are the rest of them." He steps in, sets the lantern on the floor and turns a strip over with his thumb, squinting at the stamp. {{c1}}"Somebody kept count of every soul that came down here. And then somebody pulled the lamps and left the counting behind." He straightens, and his voice has gone flat and careful. {{c1}}"I said I'd see daylight on my own feet before I trusted this place again. This is one more room that wants looking at before it wants trusting."
```

## Turn 112, quiet: I stand still by the entrance and listen for anyone else.

- Place: Font Chamber; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The Record Vault's tally wall runs past number eleven — a dozen and beyond — so the counting went on after the lamps...

```text
decision: {"check": null, "attacks": [], "holding": [], "hazard": null}

Under the ticking of the lead strips, the vault is quiet — no breath, no bootfall, only the water running somewhere above and a slow drip answering it from the dark behind the shelving. Brann lifts a strip between two fingers and turns it so the stamp catches the lantern. {{c1}}"Fish and a number, same as the box," he says. {{c1}}"But these run past eleven. Twelve, thirteen — there's a whole run of them past the one we carried up." He lets it fall back and it knocks against its neighbours. {{c1}}"So the count didn't end with the lamps being pulled. Somebody went on keeping it."
```

## Turn 113, trigger: I jam the chain of the Drop Gate with my mace so it cannot fall.

- Place: Font Chamber; hit points: 40
- Hazard met: "disarms: sprung"; went off: H24; story set: 0; refused: none
- Shown: Dexterity (Sleight of Hand) check: d20 12 = 12 against 20. Failure. / Dexterity saving throw: d20 19 = 19 against 20. Failure. / Drop Gate goes off: 20 damage. Ari takes 20 damage (40/60 hit points).

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H24", "how": "disarms", "character": "Ari"}}

The mace head wedges into the gear housing with a grinding shriek — and then the whole frame gives a lurch. The chain snaps taut, the ratchet spins free, and the gate comes down regardless, iron edge first, slamming Ari against the shelving. Lead strips rain off their pegs around them, ticking and clattering across the flagstones, and the lantern goes over and rolls, its flame guttering low against the wall.

Brann is already moving. {{c1}}"Down — get clear of the wall!" he shouts, hauling Ari back by the shoulder as the last strips swing and settle, and the vault rings with the noise of it before falling quiet. {{c1}}"That's the gate spent, at least. It won't drop twice." He crouches, rights the lantern, and holds it up to the fallen iron. {{c1}}"Now. Tell me where it hurts, and don't be brave about it."
```

## Turn 114, after: I catch my breath and ask Brann whether he is hurt.

- Place: Font Chamber; hit points: 40
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann turns his shoulder under the lantern's light and rolls it once, then the other. {{c1}}"I've had worse from a cart tailgate," he says. His voice is steady, but he keeps his weight off the left leg while he says it. {{c1}}"Nothing's broken. Nothing's bleeding that I can find." He picks up the fallen gate's edge with his boot toe and lets it drop back with a flat clang.

Then he turns the lantern on the shelving behind them, where the pegs stand half bare and the rest hang crooked. {{c1}}"But that's the first thing in hours that might tell me how many came down here and didn't come back up," he says. {{c1}}"Numbers past eleven, and I want to know where the run stops — and whether it stops at a round figure or just quits." He pulls the lantern closer to the wall and starts at the low pegs, reading each stamp aloud under his breath, one after another.
```

## Turn 115, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Font Chamber; hit points: 40
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The Record Vault's tally wall runs to twenty-six, and beyond that a stretch of pegs has been stripped clean — the str...

```text
decision: {"check": null, "attacks": [], "holding": []}

Brann works his way up the pegs, thumbing each strip flat to read it, and the numbers come out steady — twenty-two, twenty-three, twenty-four — until his voice slows. {{c1}}"Twenty-six," he says, and taps the next peg, which hangs empty. {{c1}}"Twenty-seven's gone off the hook. So's the one past it." He holds the lantern higher and the light runs along a bare stretch of iron, a dozen pegs at least, their hooks picked clean and the dust beneath them undisturbed. {{c1}}"Not torn down. Taken off, careful, the way the lamps were taken." He straightens and looks back at Ari across the fallen gate. {{c1}}"Whatever came down here last, it kept the count in its pocket. I'd sooner not meet the one holding twenty-seven." He shoulders his pack and settles it, then jerks his chin toward the passage down. {{c1}}"Go on, then. You're the one with the light on the floor."
```

## Turn 116, enter: Brann and I go on into the Sacristy, and stop at the entrance to look at it.

- Stored after it: H25 Spring Spike, set off by opening the vestment press; dexterity, easy, serious
- Place: Sacristy; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New place: Sacristy / Now at: Sacristy

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The passage bends twice before it opens into a low room of dressed stone, and the smell changes at the threshold — cold wax, and under it old incense gone sour. The Sacristy is narrow and deep, its far wall cut by a row of niches with little doors hanging open on their hinges. A stone shelf runs the length of the left side, and on it sit three bronze censers, each tipped on its side, chains coiled beside them like sleeping snakes. The floor is swept clean in a way the rest of the abbey is not: no dust, no grit, and where the sweep stopped at the doorway it left a straight line of pale powder, like a tide mark.

Brann sets the lantern on the shelf and lets his hand rest there a moment before he lifts it again. {{c1}}"Somebody swept this room and stopped at the door," he says. {{c1}}"A tidy hand. Tidy hands don't usually leave a gate hanging over a doorway." He steps in past Ari and crouches by the nearest niche, thumbing the little door wider. Its inside is empty, but the hinge pins are bright, freshly worked, and a small brass hook has been driven into the wood at the back — a hook with nothing on it and a clean, unweathered ring of wood around its base.

He rises and moves along the niches, opening each in turn, and at the fourth his jaw sets. {{c1}}"Same as the others. Hook in the back, nothing hung on it, pins fresh." He turns the lantern toward the shelf and the censers. {{c1}}"Three censers, and the abbot's best pieces went behind a door past the hall. I'd wager what hung in these niches went the same way — and not long ago, by the look of those hinges." He lifts one censer by its chain and it swings, empty, throwing a small shadow that rocks across the swept floor.
```

## Turn 117, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Sacristy; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann sets the censer down and lets its chain coil itself against the shelf, and he listens with his back to the passage and the lantern hanging low at his side. When Ari is done he looks along the row of niches, at the bright hinge pins and the little brass hooks, and his mouth works once before he says anything. {{c1}}"Then I'll tell you what I make of it," he says. {{c1}}"A man who kept his best things behind a door past the hall doesn't leave hooks in his own niches for someone else to fill. Those pins are new because somebody hung things there after he was gone — and then took them back down." He lifts the lantern and holds it close to the shelf, where the dust sits in a thin even coat except for three clean rings where the censers were set down. {{c1}}"Swept to the doorway, hooks stripped, hinges worked. That's a keeper who counts carefully, and I've no wish to be counted. Daylight first, and we'll talk to whoever's been keeping the tally with a wall at our backs."
```

## Turn 118, trigger: I use a thin blade to unhook the Spring Spike and make it safe.

- Place: Sacristy; hit points: 60
- Hazard met: "disarms: disarmed"; went off: ; story set: 0; refused: none
- Shown: Dexterity (Sleight of Hand) check: d20 10 = 10 against 10. Success.

```text
decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "sleight of hand", "difficulty": "hard", "reason": "Disarming a found spring spike with a thin blade is delicate work where a slip would set it off."}, "attacks": [], "hazard": {"id": "H25", "how": "disarms", "character": "Ari"}}

The blade slides under the spike's bent tooth and the spring beneath it lets go with a dry click, the tension running out of the iron all at once. The spike sags against the plate, harmless now, its point still dark with whatever it was dressed with. A thin curl of wax shavings lies under the niche where the blade came out.

Brann has not moved from the doorway, and his eyes are on the passage behind them rather than on the plate. {{c1}}"Good. That's one that won't bite twice." He shifts the lantern to his other hand and sets his boot on the threshold line of powder, not crossing it. {{c1}}"The sweep stopped here for a reason. Whoever kept this room clean didn't want to be seen standing in the rest of it — or didn't want the rest of it seen from here." He tips his head at the far end of the passage. {{c1}}"We've been down here long enough that the light's moved. Say the word and we go up."
```

## Turn 119, after: I catch my breath and ask Brann whether he is hurt.

- Place: Font Chamber; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Now at: Font Chamber

```text
decision: {"check": null, "attacks": [], "holding": []}

Brann turns his knuckles over in the lantern light, red and split where the bell weight caught them, then flexes the hand until the fingers close. {{c1}}"Nothing that needs a cloth around it," he says. {{c1}}"The weight was hung for whoever pulled that rope. It missed me and hit the wall, and I've been hit harder by a cart on a bad road." He rolls his shoulder under his coat, once, the other way, and picks the lantern back up.

He steps out of the Sacristy doorway and starts back along the passage, holding the light low and watching the flagstones ahead of his boots. {{c1}}"Keep close and keep your voice down. If there's a keeper in this place, he'll have heard that bell go and he'll know the weight came down." The passage narrows and the air warms the farther they get from the cold wax smell, until the arch to the Font Chamber opens ahead of them and the lantern's glow finds the pale rim of the font.
```

## Turn 120, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Font Chamber; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The lantern light swings off the font's rim and up the rubble of the half-blocked arch, and the worn flagstones climb away into the dark above. A thin draught comes down them, cold and smelling of wet stone, and the little flame leans toward it.

{{c1}}"Right. Up, then, and no stopping to look at anything." The pack shifts on Brann's shoulder as he starts for the arch, one hand out to test the rubble before he puts his weight on it. {{c1}}"Twenty-six pegs with strips on them, and past that a stretch picked clean — not torn, picked. A man doesn't strip a tally wall peg by peg unless he means to know exactly how many he's taken. That's who I want to see in daylight, with a wall behind me and my back to the door." He glances back once at the dark of the Font Chamber. {{c1}}"And that bell's rung now. If he counts, he's already counting us."
```
