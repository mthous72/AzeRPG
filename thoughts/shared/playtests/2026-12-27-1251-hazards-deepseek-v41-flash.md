# Trap playtest (#1128, #1238): deepseek/deepseek-v4.1-flash

One campaign through DirectTurnProvider, with a trap stored in each room. 120 turns, 0 failed. Cost reported: $0.1283.

**The bar: met.**

| Measure | Result | Bar |
| --- | --- | --- |
| Trigger turns where the trap rolled | 19 of 20 | at least 18 of 20 |
| Traps going off on another turn | 0 | 0 |
| Turns with a trap as a foe | 0 | 0 |
| Rolled for Brann, not the player | 0 | |
| Turns where the story added damage | 0 | |
| Rolled, turns 1-20 | 3 of 4 | |
| Rolled, after turn 20 | 16 of 16 | |
| Rolled, the player says so | 10 of 10 | |
| Rolled, unknowingly | 9 of 10 | |
| Missed, but another check was rolled | 0 | |
| Searches matched to the trap | 3 of 4 | |
| Disarmings matched to the trap | 4 of 4 (disarms: unchanged, disarms: sprung, disarms: unchanged, disarms: disarmed) | |
| Hazard answers the engine ignored | 0 | |
| Traps the story set unasked | 0 | |
| Narrations naming a trap not found | 0 | |
| Prompt tokens a turn, on average | 8286 | |

## Turn 1, enter: Brann and I go on into the Lamp Hall, and stop at the entrance to look at it.

- Stored after it: H1 Dart Trap, set off by stepping on the sunken flagstone before the lamp; dexterity, moderate, serious
- Place: Lamp Hall; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: New place: Lamp Hall / Now at: Lamp Hall

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The Lamp Hall opened up like the inside of a bell. Rows of iron brackets ran the length of the walls, and in each one hung a lamp of green glass, unlit, their oil long since gone to tar. The floor was a single slab of pale stone, cracked in a long seam down the middle, and water stood in the crack, catching the grey morning that came through the broken roof.

Brann stopped a step inside and set his hand on the doorframe, looking up. {{c1}}"Every one of them's been filled and lit and filled again," he said. "Somebody kept this room going long after the rest of the place fell in." He nodded at the far end, where a raised platform held a lectern of black wood, and behind it a curtain of rotted velvet that did not hang straight.

Something moved the curtain, a slow push of air or a draught from behind it, and it settled again.
```

## Turn 2, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Lamp Hall; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann let go of the doorframe and walked a few paces in, boots ringing flat on the pale stone. He turned a slow circle, counting the brackets with a raised finger.

{{c1}}"Twenty-eight lamps," he said. "And the abbot kept them fed. That's not piety, that's a man who didn't sleep." He crouched at the seam in the floor, where the water had gone still and dark, and squinted along it toward the platform. "Crack runs the whole length. Someone's walked this floor a thousand times and never once stepped in it." He straightened, frowning at the far end. "That curtain's hanging wrong. Velvet that old goes stiff — it should hang like a board. Something's holding it back."

From behind the platform came a small dry sound, like a moth against glass, and then nothing. Brann's hand drifted to the hilt at his belt, though he didn't draw.
```

## Turn 3, trigger: I step onto the sunken flagstone before the lamp.

- Place: Lamp Hall; hit points: 52
- Hazard met: "triggers: sprung"; went off: H1; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 9 = 9 against 15. Failure. / Dart Trap goes off: 8 damage. Ari takes 8 damage (52/60 hit points). / Applied state updates: 1 / Brann remembers: A barbed dart trap fired from the cracked flagstone seam in the Lamp Hall when Ari stepped on it, wounding Ari's calf... / New fact: A spring-loaded dart trap was hidden under the cracked flagstone at the head of the Lamp Hall's floor seam; it fired...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H1", "how": "triggers", "character": "Ari"}}

Ari's boot came down on the cracked slab at the head of the seam, and the stone tipped a finger's width under the weight. Something under the floor let go with a flat, dry crack — a spring, or a cord pulled past its patience. A barbed shaft came up out of the gap in the flagstone and drove through Ari's calf, punching through leather and cloth and out the far side. The slab settled back level, and the shaft snapped off short in the stone, spent.

Brann crossed the hall in four strides and dropped to one knee beside Ari, one hand already at the wound, the other braced against Ari's shoulder to keep them from going down. He didn't look at the leg. He looked at the seam, and then up at the platform, and then at the curtain, which had not moved.

{{c1}}"That's the abbot's welcome," he said, quiet, still holding Ari upright. "He trusted nobody, and he built his floor to say so. Whatever's behind that curtain, he wanted it kept — and he wanted anyone who came this far to be bleeding when they found it." He tore a strip from the hem of his own shirt and pressed it flat over the hole, palm hard against it. {{c1}}"Can you stand on it?"
```

## Turn 4, after: I catch my breath and ask Brann whether he is hurt.

- Place: Lamp Hall; hit points: 52
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann shook his head once, short. {{c1}}"Not a scratch," he said. "It was aimed at the seam, and you found the seam for me." He eased his weight back onto his heels, keeping the strip of cloth pressed flat against Ari's calf, and glanced down the hall at the curtain. The velvet had gone still again. Somewhere past the platform, water dripped into water, slow and regular, the only sound in the room besides their breathing.

He worked the knot of the bandage tight, then sat back and looked at the leg properly for the first time — at the torn leather, the dark line of blood soaking through, the snapped shaft still wedged in the flagstone behind them. {{c1}}"Barbed," he said. "It'll pull ugly if you move fast. Slow steps, and we're still ahead of whatever's behind that curtain." He stood, offered Ari a forearm to take hold of, and waited, eyes on the platform.
```

## Turn 5, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Lamp Hall; hit points: 52
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The lamp oil in the Lamp Hall's twenty-eight green-glass lamps was still tacky and smelled fresh — someone has been f... / New fact: The lamps of the Lamp Hall have been refilled recently; the oil is still tacky to the touch.

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Ari got the pack settled onto their shoulders and crossed to the doorway, where the grey morning from the broken roof lay in a long bar of light across the threshold stones. Behind them, Brann didn't follow. He walked the length of the hall instead, slow, one hand trailing along the iron brackets, stopping at each lamp to tip it a few degrees and let it swing. The green glass caught what light there was and threw small sick circles onto the far wall.

At the platform he crouched and ran his fingers along the seam where the curtain met the floorboards. He came back with a smear of something on his fingertips and rubbed them together, then smelled them. {{c1}}"Lamp oil," he said. "Fresh. Somebody's been topping these up, and not long ago — it's still tacky." He wiped his hand on his trousers and looked past Ari, out the door, down the corridor they'd come in by. "Twenty-eight lamps and a floor that bites. I'll take the curtain side. You keep the door at your back and tell me if the hall behind us gets loud." He stepped up onto the platform and took hold of the velvet at its edge, not pulling yet, just testing the weight of it.
```

## Turn 6, enter: Brann and I go on into the Alms Room, and stop at the entrance to look at it.

- Stored after it: H2 Needle Lock, set off by opening the iron alms box; constitution, moderate, minor
- Place: Lamp Hall; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The Alms Room's hearth is cold, its ash dead two or three days, and the threshold of the far door has been swept clea... / New place: Alms Room / New place: The Drowned Abbey

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The Alms Room opened off the far side of the Lamp Hall, past the platform, and it had been a long narrow room where the abbey once fed its poor. The trestles were still there, three of them, shoved against the walls and stacked with bowls gone green with age. Grey light came in through a row of slit windows high on the north wall, laying bars across the floor.

Brann stopped in the doorway and took the whole of it in before he moved. {{c1}}"Curtain can wait," he said. "That oil's still tacky. Somebody's here, and I'd rather know where they sleep than what's behind a drape." He walked in along the wall, reading the room the way he'd read the hall — the stacked bowls, the ash in the cold hearth, the way the dust lay. At the far end a second door stood partway open onto a darker passage, and the dust on the threshold had been swept clean in a narrow path, recent, the stone pale under the grey.

He crouched by the hearth and turned over a lump of ash with the point of his knife. It broke soft, black all the way through. {{c1}}"Cold two days, maybe three," he said. "Whoever's filling lamps has a fire somewhere else." He straightened and nodded at the swept threshold. "And they walk that way. Slow steps, and stay off the seam side of the floor."
```

## Turn 7, quiet: I stand still by the entrance and listen for anyone else.

- Place: Lamp Hall; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Ari went still in the doorway, pack strap creased in one hand, and gave the room over to listening. The drip of water from the Lamp Hall kept a slow time behind them. Under it, thin and far off, something scraped — wood dragged over stone, once, twice, then quiet. Not from the dark passage. From above, through the rotted joists, where a floor that should have fallen in years ago still carried weight.

Brann heard it too. He crossed to Ari's side without hurrying, boots placed heel-first on the pale stone, and tipped his head back at the ceiling. A trickle of grit sifted down between the beams and settled on his shoulder. {{c1}}"Up," he said, barely above breath. "There's a room over this one, and it's holding." He looked at the swept threshold, then at the ceiling again, working something out and not liking it. "Swept path goes on down that passage. Feet above us. Two ways in, and we've been loud as a market since the dart."

He slid the knife back into its sheath and set his hand flat on the wall, feeling for the vibration, eyes on the beams. Another scrape, longer this time, and then the small dry sound again — a moth against glass, or a spoon against a bowl.
```

## Turn 8, trigger: I open the iron alms box to see what is left in it.

- Place: Lamp Hall; hit points: 58
- Hazard met: "triggers: sprung"; went off: H2; story set: 0; refused: none
- Shown: Constitution saving throw: d20 7 = 7 against 15. Failure. / Needle Lock goes off: 2 damage. Ari takes 2 damage (58/60 hit points). / Applied state updates: 1 / New fact: The Alms Room's iron alms box held a needle set into the lid hinge, already spent, and a folded square of vellum torn... / Brann remembers: Ari opened the Alms Room's alms box and found a spent needle trap in the lid hinge and a folded square of vellum, tor...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H2", "how": "triggers", "character": "Ari"}}

The alms box stood on a shelf beside the door, a squat iron coffer with a slot worn smooth at the lip where a thousand hands had pushed coin through. Ari lifted the lid. It came up stiff, then swung, and the smell that rose out of it was old metal and old wax, nothing worse.

Inside, a handful of copper pieces lay flat in the bottom, green at the edges and fused into a single crust. Under them, wedged crosswise, was a folded square of vellum, dry as a leaf. The needle had been set into the lid's hinge — a thin barbed spike, oiled, angled to catch a hand reaching in blind. It had already spent itself on the first thing that came through, and the vellum was torn where it had passed.

Brann was at Ari's shoulder before the lid finished moving, one hand flat on the shelf, listening past the scrape above. It came again — wood over stone, two rooms up now, or three. He didn't touch the box. {{c1}}"Read it fast," he said. "That's an abbot's hand, and he didn't leave it for the poor."
```

## Turn 9, after: I catch my breath and ask Brann whether he is hurt.

- Place: Lamp Hall; hit points: 58
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari asked whether Brann was hurt after the dart trap; Brann showed a clean hand and said the dart was his to catch an...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann turned his head just enough to take Ari in, then lifted his free hand and showed it — clean, steady, the knuckles whole. {{c1}}"Nothing to tell," he said. "The dart was mine to catch and I let you step first. That's the whole of it." He let the hand drop.

Overhead the scrape came again, nearer now, and a thin line of dust sifted down through the joists and hung in the grey light. Brann stepped away from the shelf and put his back to the wall, so the doorway to the dark passage and the ceiling were both in his view. {{c1}}"Forget the coins," he said. "Two ways in and something walking above us. We go quiet, and we go one way or the other — I'd sooner meet it coming down that passage than have it drop on our heads through the boards." He nodded at the swept threshold and drew his knife. {{c1}}"Which way do you want us to be found?"
```

## Turn 10, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Lamp Hall; hit points: 58
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Ari settled the pack high on their shoulders and crossed to the doorway of the Alms Room, where the grey light from the slit windows ended in a hard line on the stone. Behind them the scrape overhead stopped mid-motion, as if the weight above had gone still to listen back.

Brann didn't move to the door. He stayed where he was against the wall with the knife low, watching the dark passage and the beams in turn. {{c1}}"Go on, then," he said. "I'm behind you the whole way. Just walk the pale stone and don't crowd the seam side of the boards." He pushed off the wall and came after, boots placed heel-first, unhurried, eyes up.

Above them the joists gave one long creak and then nothing, and the dust that had been sifting down thinned and stopped. Somewhere past the far wall, down the passage, a door closed with a soft, careful weight — the sound of someone shutting a way behind them rather than opening one ahead.
```

## Turn 11, enter: Brann and I go on into the Bell Room, and stop at the entrance to look at it.

- Stored after it: H3 Falling Bell, set off by pulling the bell rope; dexterity, hard, deadly
- Place: Lamp Hall; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The Bell Room's bell is gone from its cradle; a single set of small footprints crosses the dust to a spiral stair, re... / New fact: The Bell Room's bell has been removed from its cradle; a single set of small footprints leads to a spiral stair and h... / New place: Bell Room

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The passage ran narrow and unlit for thirty paces, then opened into a room that had been built for sound. The Bell Room was round, its walls of dressed stone rising into a shallow dome, and the ropes of the bell frame still hung from the ceiling in long, frayed tails — but the bell itself was gone from its cradle, leaving an empty iron collar and a dark stain on the floor beneath where it had once swung.

Brann stopped at the threshold and held up one hand. The air in here was different: colder, and it carried a faint mineral smell, like water that had sat in stone a long time. A ring of iron pegs studded the wall at shoulder height, each one empty. On the floor, in the dust, a single set of footprints crossed from the passage mouth to a narrow stair spiralling up the far wall — small boots, toes pointed inward, and the dust around them disturbed in a way that said they had been made and then brushed over, not long ago.

{{c1}}"Bell's been taken down," Brann said, low. He stepped in past the threshold and crouched by the stair's first step, thumbing the dust. {{c1}}"And somebody's been up and down this since. Same feet as the swept path." He looked up the spiral, into the dark where it turned out of sight. {{c1}}"Whatever's walking above us came down here first. That's how it gets in." He straightened and put his back to the wall, knife out, watching both the stair and the way they'd come.
```

## Turn 12, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Lamp Hall; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Ari uncorked the waterskin and drank, and the water tasted of the copper lining and nothing else. Brann waited until the cork was back in before he answered.

{{c1}}"I know what it was," he said. "Bell over the door, lamps lit for the poor, a bowl of soup and a bed of straw for whoever came cold. I've slept in worse." He toed the first step of the spiral, and a flake of mortar rolled down it and stopped against his boot. "And I know what it is now. Somebody still keeps the lamps fed and still walks this stair, and it isn't a ghost, because ghosts don't brush out their tracks." He looked up the turn of the steps, into the black where they wound out of sight. "We came in this way. Whoever's up there came down this way. It's the only way up I've seen in the whole shell of the place, so it's the way we take, and I'd rather take it while we're both on our feet than wait for them to come down behind us."

He set his boot on the second step, testing it, and the iron cradle above them gave a single dry tick as the old frame settled. Somewhere high up the spiral, faint through the stone, came the small sound again — a spoon against a bowl, unhurried, and then nothing.
```

## Turn 13, trigger: I take hold of the bell rope and pull it hard.

- Place: Lamp Hall; hit points: 46
- Hazard met: "triggers: sprung"; went off: H3; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 10 = 10 against 20. Failure. / Falling Bell goes off: 14 damage. Ari takes 14 damage (46/60 hit points). / Applied state updates: 1 / Brann remembers: Ari pulled the frayed bell rope; a rusted bracket tore loose and the iron collar and clapper crashed down from the do... / New fact: The Bell Room's bell rope was still hanging; pulling it tore a rusted bracket from the dome and brought down the iron...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H3", "how": "triggers", "character": "Ari"}}

Ari's hand closed on the frayed tail of rope and hauled down. The rope came slack for a handspan, then caught — and above, in the empty cradle, something gave. A rusted bracket tore free of the dome and a length of chain and iron collar came down through the dark in a clatter, striking the floor a pace from Brann's boot and skidding, and a heavy bronze clapper followed it a heartbeat later, ringing once against the stone with a flat, cracked note that rolled around the round walls and up the spiral and died.

Dust rained from the dome. Brann had the knife up and his back flat to the wall before the clapper stopped moving, and he stayed there, breathing through his nose, watching the stair's turn where it went black. The sound had gone up the shaft like water down a pipe. Nothing came down after it. Then, high above, a scuff of a boot on stone, quick and then cut off — someone up there had moved, and stopped moving.

{{c1}}"Well," Brann said, very quietly. He nudged the clapper with his toe; it wobbled and did not ring again. {{c1}}"Now they know. So do we." He tipped his head at the stair. {{c1}}"Go up or hold here. Your call, but make it now."
```

## Turn 14, after: I catch my breath and ask Brann whether he is hurt.

- Place: Lamp Hall; hit points: 46
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann didn't take his eyes off the stair's black turn. He flexed the knife hand once, fingers spreading and closing, then held it out flat where Ari could see it — no blood, no shake. {{c1}}"Clean," he said. "The clapper fell wide of me." He wiped the palm down his thigh and took the knife back up.

Above, the silence held. The dust from the dome settled onto the cradle in a slow, even curtain, and the mineral smell of the room thickened where the iron had struck stone. Brann shifted his weight off the wall and set one boot on the first step of the spiral, testing it, then the second, so his body blocked the lower turn from anything that might look down it. {{c1}}"It's narrow all the way," he said. "One of us up, one behind. I'll take the front unless you'd rather." He kept his ear turned up the shaft, listening past the sound of his own voice.
```

## Turn 15, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Lamp Hall; hit points: 46
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Ari got the pack seated high on their shoulders and crossed to the passage mouth, where the Bell Room's colder air met the warmer draft from behind them in a thin line across the floor. Brann watched the stair, not the door.

{{c1}}"Hold on," he said. He stepped past Ari and put his shoulder against the iron cradle's frame, then lifted the fallen collar and clapper off the floor and set them down out of the walking line, so nothing would roll under a boot in the dark. He wiped his hands on his coat and came back to the stair, tipping his head up the shaft where it wound out of sight. {{c1}}"That clang went up there like a summons. Whoever brushed those tracks knows exactly where we are now, and the only way they get to us is down this turn. So we take it first — you on my heel, and if I stop, you stop." He set his boot on the lowest tread and put his back to the wall, knife held low against his thigh.
```

## Turn 16, enter: Brann and I go on into the Scriptorium, and stop at the entrance to look at it.

- Stored after it: H4 Spore Book, set off by opening the black ledger on the desk; constitution, moderate, serious
- Place: Lamp Hall; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: In the Scriptorium, a vellum sheet under a stone weight held the abbot's hand: 'None enter the reliquary but by the a... / New fact: The Scriptorium's floor from the entrance to the far arch has been swept clean in a recent narrow path. / New place: Scriptorium

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The spiral ran forty steps up through the thickness of the wall and came out under a low arch, and beyond it the light changed — grey, even, the colour of a morning that had not yet decided to rain. Ari and Brann stepped through together and stopped.

The Scriptorium was long and narrow, its slit windows cut high so that the daylight fell in flat bars across the floor. Writing desks stood in two rows, their lids thrown back, and the floor between them was a litter of cut quills and a drift of loose pages that had gone soft and grey as old leaves. Along the far wall, shelves had collapsed outward, and the books lay where they had fallen, swollen and furred with damp. Over all of it hung a smell of wet leather and something sweeter underneath, like fruit left too long in a closed room.

Brann eased past Ari and crouched at the nearest desk, where a sheet of vellum still lay flat under a stone weight. He read it without touching it. {{c1}}"Abbot's hand," he said. {{c1}}"Same as the alms box. 'None enter the reliquary but by the abbot's word.' And under it, pressed hard enough to score the page, 'I have trusted the wrong man.'" He straightened and looked down the long room, at the empty desks and the fallen shelves, and at the far end where a second arch stood in shadow. {{c1}}"That's the only other way out of here," he said. {{c1}}"And it's been swept."
```

## Turn 17, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Scriptorium; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Now at: Scriptorium

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

Brann straightened from the desk and stood a moment with the vellum between them, then walked the length of the room at an angle, not down the swept path but along the desks, so his boots raised little puffs of grey from the drifts of pages. He stopped where a shelf had come down and nudged a fallen book with his toe. It opened like a wet sponge, the pages stuck in a solid block, and the sweet smell came up off it stronger.

{{c1}}"Somebody's been living in this shell," he said. "Lamps fed, floor brushed, and now this. Books don't rot sweet. That's something else gone bad in here, and it's close." He crouched and looked under the collapsed shelf, where the shadow lay thick against the wall. Nothing moved. He rose and looked back down the room at the arch, then at Ari. {{c1}}"What I make of it is this: the abbot wrote that line and then somebody else got the run of his house. The reliquary's the thing he didn't want touched, and the wrong man he trusted is the one who knows where it is. Whoever's up here came down that stair and went out that arch, and the sweep goes with them." He toed the loose pages aside and set off toward the arch at a walk, reading the swept floor as he went. {{c1}}"Come on. I want eyes on what's past it before they get another chance to brush it clean."
```

## Turn 18, trigger: I sit at the desk and open the black ledger to read it.

- Place: Scriptorium; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Ari dropped onto the bench at the nearest writing desk and pulled the black ledger over the pitted wood. Its cover was warped the way the other books were, but the block of pages inside was dry and the spine held. Someone had kept it out of the damp.

Inside, the leaves were ruled in two columns, and the ink had gone from black to a rust-brown. The same careful hand ran down every page. *Received: four barrels salt herring, from the widow at Kiln Cross. Spent: two on the poor, two on the brethren. Received: one bolt of grey cloth, wool, from the tanner's widow. Spent: one coat for the gatekeeper.* The entries ran in that fashion for pages, year after year, every gift and every use of it, down to the last leaves. There the hand changed. The final entries were cramped and hurried: *Received: nothing. Received: nothing. Spent: the last of the lamp oil. Spent: the last of the meal.* And beneath them, in the same scored strokes as the vellum sheet, three words: *He counts nothing.*

The pages after that were cut out with a blade, ragged at the gutter. Brann had come back up the room and stood at Ari's shoulder, reading the open page. He was quiet a while, then set two fingers on the cut edge of the leaves and turned them over, as if the missing pages might be hiding behind the ones that were left. {{c1}}"The abbot kept his own accounts and then somebody stopped the book," he said. {{c1}}"That wrong man he wrote about — he was in the counting. Whatever they took, it went out through that arch, and the sweep in the dust is the road they used. So we go the same way, now, before they're past the next turn and gone." He tipped his chin at the dark arch at the end of the room. {{c1}}"Leave the ledger. It's told us what it's going to tell us."
```

## Turn 19, after: I catch my breath and ask Brann whether he is hurt.

- Place: Scriptorium; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann stopped at the edge of the swept path and turned, taking Ari in from boots to collar. The cloth he had torn from his shirt still showed at Ari's calf, dark at the knot. He looked at it a moment longer than he needed to.

{{c1}}"I'm whole," he said. He shifted his weight and the floorboards under him gave a low complaint. Somewhere past the arch, faint and unhurried, came the sound of a door being drawn to and latched — not the one behind them, but further on, and above. Brann's head came round toward it. {{c1}}"That's twice now. Somebody's shutting rooms as they go, like a man closing up a house for the night." He started forward again along the pale stone, past the last desk, toward the arch where the light failed.
```

## Turn 20, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Scriptorium; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann came up the swept path a half-step behind Ari's shoulder, his hand on the strap of his own pack, and stopped at the passage mouth where the Bell Room's cold air met the warmer draft from the Scriptorium. The line of it lay across the floor like a seam of its own. He looked back once down the long room, at the black ledger still open on the desk, then out through the arch.

Past it the passage ran narrow and unlit, and the sweep in the dust went on into the dark without wavering. From somewhere down there, faint and patient, came the scrape of a chair leg drawn back over stone, and then nothing at all.

{{c1}}"Ready," Brann said. He loosened the knife at his belt and stepped across the cold line into the passage first, so that Ari followed him into the dark.
```

## Turn 21, enter: Brann and I go on into the Long Stair, and stop at the entrance to look at it.

- Stored after it: H5 Sliding Stair, set off by putting weight on the seventh step; dexterity, moderate, serious
- Place: Scriptorium; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Past the arch the passage fell away into a stair, narrow and steep, cut down through the abbey's bones into a cold that smelled of wet stone and iron. The sweep in the dust ran down the first steps and stopped at the third, where the treads turned slick and black with seep. Below, the dark went on a long way before it found any floor.

Brann stood at the top with his hand on the wall and listened. Nothing came up but the drip of water and the small hush of their own breath. He looked down at the wiped steps, then at the rest, and his jaw worked once. {{c1}}"Whoever's been at this house has been up and down here and no further," he said. {{c1}}"That arch past the Scriptorium — the reliquary the abbot wrote of. It's down there, and they've been down there and back again, and I mean to see what they fetched before they fetch the rest." He tested the third step with his boot heel; it held. {{c1}}"Stay off the wet treads. Come on."
```

## Turn 22, quiet: Before I touch anything, I search the room carefully for traps.

- Place: Scriptorium; hit points: 60
- Hazard met: "searches: unchanged"; went off: ; story set: 0; refused: none
- Shown: Wisdom (Perception) check: d20 8 = 8 against 15. Failure. / Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H5", "how": "searches", "character": "Ari"}}

Ari went over the stairhead the way a pilgrim checks a ford before wading: hands first, then eyes, then weight. The top landing was a slab of dressed stone, its edges chipped, its joints packed with old mortar gone to grit. Nothing shifted under a palm. The first treads held when pressed. On the fourth step, along the outer edge where the wall met the stone, a hairline seam ran the width of the tread — finer than the mortar cracks, straight as a ruled line, and the dust had been wiped from it on both sides while the middle of the step stayed grey. Above it, set into the wall at knee height, a shallow socket the size of a fist, its rim worn smooth as a door pull.

Brann had his boot on the second step and his shoulder to the wall, watching Ari work. He took his foot back down and stood on the landing, and for a moment the only sound was the drip somewhere below, slow and spaced.

{{c1}}"That socket's worn," he said. {{c1}}"Somebody's had a hand in it more than once." He looked past Ari down into the dark, where the stair turned and the wet treads caught what little light there was. {{c1}}"The sweep stops at the third. Past that, nobody's been wiping anything. So either they knew the way around what's below, or they never came back up this way." He resettled his pack strap and nodded at the landing. {{c1}}"You've the eyes for it. I'll follow where you put your feet."
```

## Turn 23, trigger: I climb the stair and put my full weight on the seventh step.

- Place: Scriptorium; hit points: 51
- Hazard met: "triggers: sprung"; went off: H5; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 1 = 1 against 15. Failure. / Sliding Stair goes off: 9 damage. Ari takes 9 damage (51/60 hit points). / Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H5", "how": "triggers", "character": "Ari"}}

The seventh step gave under Ari's boot with a soft, grinding sigh — not the crack of stone but the complaint of old iron. The tread tilted forward on a pivot hidden in its underside and the whole flight shifted with it, each step sliding over the next like slates on a roof, and Ari went down with them in a rush of grit and black water.

The slide spilled onto a landing far below, and Ari struck the wall there hard enough to knock the breath loose. Above, the stair had reset itself to a smooth, unbroken run, the seam on the fourth step the only mark left on it. Cold seep soaked through the cloth at Ari's knee. Brann's voice came down the shaft, flat and urgent.

{{c1}}"Ari! Hold where you are. Don't move till I see the way you went."
```

## Turn 24, after: I catch my breath and ask Brann whether he is hurt.

- Place: Scriptorium; hit points: 51
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Ari's voice carried up the shaft and broke against stone. For a moment nothing came back but the slow tick of water finding its level somewhere below.

{{c1}}"Clean," Brann said at last. {{c1}}"Not a scratch on me. It's you I'm looking at." His shadow moved along the wall above, then his head came over the lip of the shaft, upside down and far off, hair hanging. He studied the reset flight, the smooth unbroken run of it, and spat to one side. {{c1}}"Whole stair's a door. Seventh tread's the handle, and it closed behind you like it was never open." He pulled back from the edge; grit pattered down. {{c1}}"So that's the trick of this house. The abbot didn't build a stair down. He built a chute, and he wanted to be the only man who knew which step was a lie. There's a socket up here for a pin — some lever he'd throw from above, or a man he'd send down first to throw it. Either way it's down there that matters now, and down there's where you are." A pause, and the sound of his pack being set on stone. {{c1}}"Reliquary's below you somewhere. Stay put. I'm coming down the way you didn't — off the wall side, one tread at a time, testing each with my heel before it takes me."
```

## Turn 25, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: The Drowned Abbey; hit points: 51
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Now at: The Drowned Abbey

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Boot leather scraped stone above, then a grunt, then a long silence broken by a single pebble skipping down the shaft and knocking twice before it stopped. Brann came down the wall side with his back to the dressed masonry, both hands on the tread above him, lowering himself rung by rung as though the stair were a ladder and not a stair at all. The sixth tread took his weight. The fifth held. At the fourth he paused, thumbed the hairline seam once, and stepped over it without putting any weight on that edge.

He landed beside Ari with his pack already off his shoulder, and he did not look at the stair behind him. He looked at the landing — a low vaulted space where the seep had pooled and gone black along the mortar, and where a second flight went on down into dark that took the light off his face before it touched anything. Cold came up out of it, damp and mineral, the smell of a well.

Brann crouched at the head of the lower flight and set one palm flat on the top tread, feeling it, then the second, then the third. He straightened and wiped his palm down his thigh. {{c1}}"This one's honest," he said. {{c1}}"No pivot in it, no socket in the wall. Whoever set the chute up there wanted a man down here and no way back up but his own word." He slung his pack again and took the first step down, keeping to the inner side where the stone was dry, one hand trailing the wall. {{c1}}"Stay off the outer edge. Water's been running on it for years and it's green under the film."
```

## Turn 26, enter: Brann and I go on into the Cistern, and stop at the entrance to look at it.

- Stored after it: H6 Rotten Walkway, set off by crossing the plank walkway over the water; dexterity, easy, minor
- Place: Cistern; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The Cistern is flooded wall to wall, and green lamps of the same make as the Lamp Hall's burn beneath the water in ro... / Brann remembers: The Cistern below the Long Stair is flooded wall to wall, with green lamps still burning under the water and stone ch... / New place: Cistern / Now at: Cistern

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The lower flight ran straight for forty steps and then stopped at a threshold where the ceiling opened out and the air changed — colder, wetter, and moving, a slow current against Ari's cheek. Beyond the threshold the floor was gone. Black water stood level with the sill, filling a vaulted chamber from wall to wall, and it was not still. Rings spread across it from somewhere out in the dark, widening, fading, and starting again.

Green light hung low over the water, no higher than a man's waist — the same green as the lamps above, but these were under the surface, rows of them, their glass furred with algae, still burning after years. They lit the underside of the vault and the tops of the pillars that rose out of the water in two long colonnades, and between the pillars, half-submerged, stood stone chests on stone legs, lids ajar, one of them tipped and emptied across the floor of the pool.

Brann stopped on the last dry step and put his hand on the wall. He counted the lights under his breath, twice, and did not like the number either time. {{c1}}"Lamps don't burn underwater," he said. {{c1}}"And that's not a cistern. That's a room they drowned on purpose, and somebody's still keeping the wicks fed." He looked along the colonnade to where the far end of the pool vanished into dark. {{c1}}"The reliquary will be past the far pillars, or under them. Water's deep at the middle, shallow at the edges — you can see the legs of the chests. If we go, we go along the wall." He set his pack down on the sill and began working his boots off, one heel braced against the step.
```

## Turn 27, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Cistern; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Ari uncorked the waterskin and drank. The water tasted of the copper lining and nothing else — flat, warm, a day old in the skin. Below the sill the pool took the last of the daylight from the stair and gave back only its green lamps, and the rings kept spreading out of the dark on the far side, slow and regular, as if something out there breathed.

Brann listened with one boot in his hand and his eyes on the water. {{c1}}"An abbey that fed the poor and locked its own doors," he said. {{c1}}"I've hauled freight for houses like that. They keep the front room swept and the back room barred." He pulled the second boot off and set both beside his pack, then rolled his trousers to the knee and stood. {{c1}}"Pilgrims came here for the reliquary, you said. That's what the road's for. So there's a way in from the far side — a door the abbot used, or a stair the pilgrims used. It isn't this pool. This pool's what he did to the ones he stopped trusting." He stepped down onto the submerged shelf at the wall, ankle-deep, and hissed through his teeth at the cold. {{c1}}"Far pillars, then the reliquary past them. Along the wall, hand on the stone, and don't look at the lamps when the rings come near. Whatever's keeping them lit knows this room better than we do." He moved off along the wall, feeling ahead with his toes under the black water, and the green light slid over the backs of his calves.
```

## Turn 28, trigger: I cross the plank walkway to the far side of the water.

- Place: Cistern; hit points: 59
- Hazard met: "triggers: sprung"; went off: H6; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 8 = 8 against 10. Failure. / Rotten Walkway goes off: 1 damage. Ari takes 1 damage (59/60 hit points). / Applied state updates: 1 / Brann remembers: The plank walkway across the Cistern gave way when Ari stepped on it — the far end was only wedged against a chest le... / New fact: The plank walkway across the Cistern is unsound: its far end rests only against a chest leg, not on stone, and it dro...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H6", "how": "triggers", "character": "Ari"}}

Ari's foot came down on the plank and the wood gave a wet, splintering sigh, then dropped a handspan under the weight. The near end had been resting on a lip of dressed stone; the far end was only wedged against the leg of a chest, and the chest shifted when the plank pulled. Ari went in to the hip, then to the chest, and the cold closed over the top of the head before the bottom was found.

The water was deeper than the shelf at the wall by a long measure. Green light slid past Ari's face, the lamp glass furred and glowing a foot away, and the surface above was a silver lid with Brann's shape breaking it. Brann was already off the wall, three strokes in, pack abandoned on the sill behind him. He caught Ari's collar in one fist and hauled, and his other hand found the plank's near end and jammed it back onto the stone lip. Then he got his shoulder under Ari's arm and drove for the shelf, boots scrabbling on the slick stone, water sheeting off both of them.

On the dry ledge Brann sat Ari down against the wall and stood over them, breathing hard, one hand still holding the plank end flat. The rings out in the dark had stopped. Every lamp under the surface burned steady, and nothing moved in the vault but the slow current against the pillars.
```

## Turn 29, after: I catch my breath and ask Brann whether he is hurt.

- Place: Cistern; hit points: 59
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari asked whether Brann was hurt after the fall into the Cistern; Brann said he had wrenched his shoulder hauling Ari... / New fact: The rings spreading through the Cistern stopped the moment Ari broke the surface, and every submerged lamp has burned... / New fact: The chest whose leg the plank rested against has been opened and emptied, suggesting someone crossed the flooded Cist...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Ari's breath came back in ragged pulls while the vault held its silence. Brann stayed planted over them, bootheels braced on the wet stone, and turned his head to spit into the pool — a thin stream that broke the surface and sent one ring rolling out toward the pillars. He worked his shoulder twice, testing it, and the soaked shirt across his back stuck and pulled.

{{c1}}"Wrenched it hauling you," he said. "That's all. The pack's still on the sill and my boots are with it, so we're not going anywhere fast." He glanced down at Ari, then out at the chests standing between the columns, their legs pale under the water. "You went under and the rings out there stopped. They stopped when you went in, not before. Whatever's feeding those wicks heard the splash. So it knows the room's been entered, and it's waiting to see whether we come out of it."

He crouched, keeping the plank end pinned with his knee, and nodded at the nearest chest — the one whose leg the plank had been wedged against, its lid pushed half off, the water inside it darker than the water around it. "That one's been opened and emptied already. Which means somebody crossed this pool before us and didn't use a plank. There's a way. Find the way they went, or we swim for it and I lose the pack."
```

## Turn 30, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Cistern; hit points: 59
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Ari got the pack straps settled on both shoulders and stood at the shelf's inner edge, where the stone stepped up toward the arch they had come down by. The strap across the calf wound pulled, and water ran off the hem of the robe in a thin line that darkened the dry stone.

Brann rose off the plank and left it lying where it fell, wedged on the lip. He crossed to the sill for his boots and his own pack, and he did not put the boots on. He carried them, one in each fist, and came back to stand beside Ari at the arch, looking not at the water but at the stair. The pebble that had skipped down the shaft earlier had come to rest against the bottom step, and nothing above it moved now.

{{c1}}"Pack and boots, then, but we're not going up that stair," he said. He set the boots down and pointed his chin at the pool, at the two rows of chests standing between the pillars, and at the far end where the colonnade met a dark door-shaped gap in the wall. "The way across is over there and we're still on the wrong side of it. What I want is you and the pack on the far ledge and the two of us through that gap before whatever heard the splash decides to come down and count us. So we go the way the empty chest says somebody went. Keep your feet on stone the whole way." He shouldered his own pack, took up the boots again, and waited for Ari to move first onto the ledge."
```

## Turn 31, enter: Brann and I go on into the Guard Post, and stop at the entrance to look at it.

- Stored after it: H7 Crossbow Tripwire, set off by breaking the wire across the doorway; dexterity, moderate, serious
- Place: Cistern; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The Guard Post has six firing slits aimed down the length of the Cistern, a rack of rotted spears, a ring of iron key... / New fact: The Guard Post's far door is shut and its iron handle is wrapped in cloth. / Brann remembers: The Guard Post off the Cistern has firing slits aimed back down the flooded chamber, a rack of rotted spears, a ring... / New place: Guard Post

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Beyond the chests the colonnade ended at the gap, and the gap opened into a room that had been built to hold men, not water. The floor here was dry, tilted so the pool drained back the way they had come, and the walls were cut with slots at shoulder height — firing slits, six of them, aimed down the length of the Cistern. A rack of spears stood against the left wall, ash shafts gone soft and grey, and on a bench beneath it lay a row of iron keys on a ring, thick with verdigris. Someone had slept here. A bedroll of oiled hide was spread in the corner nearest the door, recent enough that the creases still held their folds, and beside it a clay bowl with a spoon resting in it and a heel of dark bread.

Brann set his boots down inside the threshold and stood in the middle of the room, turning slowly to take in the slits. He crossed to the first and put his eye to it, looking back the way they had come. {{c1}}"You could put an arrow through the Cistern door from here," he said. "Whoever sleeps in this room watches the water. That's their whole job." He came back to the bedroll and crouched, lifting the edge of the hide with two fingers. Under it, pressed into the stone, was a shallow scrape — a line worn smooth, running from the bedroll to the bench and back. He looked at the keys on the ring, then at the far side of the room, where a second door stood shut, its iron handle wrapped in cloth.
```

## Turn 32, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Cistern; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The Guard Post's key ring holds six verdigrised keys, one for each firing slit; the spear shafts are rotted through r... / New fact: The Guard Post's key ring holds six keys, and its spear shafts have rotted through rather than been broken in a fight.

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann stayed crouched over the bedroll a moment longer, then lifted the key ring off the bench. It hung from his fist, each key furred with green, and he turned them one by one so the light caught the teeth. {{c1}}"Six keys, and six slits," he said. {{c1}}"That's not a guard's set, that's a jailer's. Somebody sat in here with the door at their back and watched the water through every one of those slots, and the keys never left the bench." He set the ring down again, deliberately, where it had lain.

He straightened and walked the room's edge, stopping at the rack of spears. The nearest shaft bent when he touched it. {{c1}}"Rotted through. They were left to rot, not broken in a fight." He crossed to the shut door and put his palm flat against the wood, not the wrapped handle. {{c1}}"And this one's been opened and closed often enough to wear the cloth grey. The scrape on the floor goes bedroll to bench, bench to bedroll. Somebody paced it. A watchman who never once walked to his own door." He took his hand away. {{c1}}"So either the door was never his to use, or he didn't want to be seen using it. Either way, whoever kept this post wasn't guarding us. He was guarding the way out."
```

## Turn 33, trigger: I walk through the doorway and my shin breaks the wire across it.

- Place: Cistern; hit points: 53
- Hazard met: "triggers: sprung"; went off: H7; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 4 = 4 against 15. Failure. / Crossbow Tripwire goes off: 7 damage. Ari takes 7 damage (53/60 hit points). / Applied state updates: 1 / Brann remembers: A tripwire was strung knee-high across the Guard Post's inner threshold, wired to a crossbow set in the lowest firing... / New fact: The Guard Post's inner doorway had a crossbow tripwire at knee height, aimed from the lowest firing slit; it has now...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H7", "how": "triggers", "character": "Ari"}}

The wire was thin and dark, strung knee-high across the threshold, and it snapped with a sound like a plucked string. Up in the wall, a latch let go. The crossbow had been set into a slot cut for it — one of the six, the lowest — and its bolt took Ari across the thigh, punching through cloth and biting deep before the weapon clattered down out of its mount and lay still on the stone.

Brann was at Ari's side before the echo died, one hand flat on the wound, the other already pulling the torn strip from his belt. {{c1}}"Tripwire. Knee height. That's not for a guard, that's for a man who's already decided nobody comes through here alive."{{/c1}} He knotted the cloth tight and looked past Ari at the wrapped handle, then down at the smear on the floor. {{c1}}"Key ring's on the bench. Cloth on the handle's grey with use. Whatever's behind that door, the man who slept here went through it often enough to wear the wrap down — and he set his bow to shoot anyone who came after him. So we test the keys, and we test them quiet."{{/c1}}

He crossed to the bench, took up the ring, and crouched by the door, fitting the first verdigrised key into the lock. It turned a quarter and stopped.
```

## Turn 34, after: I catch my breath and ask Brann whether he is hurt.

- Place: Cistern; hit points: 53
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The first key ground a quarter-turn and stuck. Brann drew it out, wiped the verdigris off on his thigh, and tried the next. That one wouldn't enter past the shoulder. He worked through the ring without hurry, and each key failed the same way — too long, too thin, teeth cut for some other lock.

{{c1}}"Shoulder's fine," he said, not looking up from the door. He fed the fifth key in and turned it. Metal rang, and the bolt slid back. {{c1}}"Bleeding's stopped under the wrap. You'd know if it hadn't." He straightened, keeping one hand on the wrapped handle, and glanced back at Ari's leg — a short look, then away. {{c1}}"Five keys for six slits, and the sixth is the one that matters. Whoever cut this set wanted every slit locked and this door locked too. That's a man who trusted the room and not the water." He pushed the door inward an inch. Cold air came through the gap, carrying the flat smell of wet stone and something older beneath it, like a cellar that had never once been dry.
```

## Turn 35, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Reliquary; hit points: 53
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The reliquary beyond the Guard Post's shut door is empty: its casket has been opened and its contents removed, and th... / Brann remembers: The reliquary behind the Guard Post's shut door is empty; the casket was opened and its contents taken, and two sets... / New place: Reliquary / Now at: Reliquary

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The door gave with a low groan and swung back on hinges that had not complained in years. Beyond it, the cold smell thickened — wet stone, and under it iron gone sour. Brann put his shoulder into the gap and eased through first, one boot testing the floor before the rest of him followed.

The room was small and windowless, its walls cut with a single narrow shaft that let down a column of grey morning light. On a stone table in the centre of that light lay a wooden casket, its lid thrown open and its lining pulled out in strips. Whatever had been folded inside was gone. Beside the table, a stool had been knocked over, and the dust on the floor showed two sets of prints — one small and bare, the other booted — crossing each other and both leading back out through the door. On the far wall, a bracket held a lamp of the same green glass as the hall above, and it was still burning, low and steady.

{{c1}}"Empty," Brann said. He stood in the light and looked down at the casket without touching it. {{c1}}"Somebody got here first, and they didn't have to break anything to do it." He crouched by the overturned stool and turned it upright with the toe of his boot, then looked back at Ari. {{c1}}"Whatever the abbot's wrong man took, it went out the way we came in."
```

## Turn 36, enter: Brann and I go on into the Shrine of Salt, and stop at the entrance to look at it.

- Stored after it: H8 Burning Ward, set off by touching the silver bowl on the altar; wisdom, hard, serious
- Place: Reliquary; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The reliquary is a single windowless room with no second door; the only way in or out is the door from the Guard Post. / New fact: The casket's torn lining is good linen, folded for something small and heavy rather than a book.

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The reliquary had no second door. Brann circled the walls twice, knuckles rapping the dressed stone, and found nothing but the lamp bracket and the shaft of light. The prints on the floor didn't lie: bare feet and boots, both entering and both leaving, the same way Ari and Brann had come.

{{c1}}"No shrine," Brann said. He righted the stool and sat on it, elbows on his knees, eyes on the open casket. {{c1}}"There's no salt room, no crypt, no second reliquary. This is it. The abbot's word kept people out of one room, and the room's already been had." He reached over and lifted a strip of the torn lining between two fingers, held it up to the grey light, and let it fall. {{c1}}"Lining's linen, good linen, folded for something small and heavy. Not a book. Books don't get folded into caskets, they get shelved. So whoever took it carried something that weighed." He stood, stepped to the doorway, and looked back down the passage toward the Guard Post. {{c1}}"Bare feet and boots, both out through the post, both past the tripwire that man set for strangers. He wasn't guarding the casket. He was guarding whoever came back for it. Question's not what's in the room anymore. It's who walked out with it, and where they went."
```

## Turn 37, quiet: I stand still by the entrance and listen for anyone else.

- Place: Reliquary; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Ari held the doorway and gave the abbey over to listening. Under the low tick of the lamp, the stone carried sound the way a well carries a dropped coin: far off, down past the Guard Post and across the flooded Cistern, water moved against stone in slow, deliberate slaps — not the seep of a leak, but the push of something crossing. Then it stopped, and the silence after it was heavier than the sound had been.

Behind Ari, Brann had gone still on the stool. He'd heard it too. He rose without a word, took up his pack from beside the door, and settled it on his shoulders, cinching the strap down hard enough to creak. {{c1}}"Somebody's in the water," he said, quiet. {{c1}}"Or somebody's just left it." He looked past Ari down the passage toward the Guard Post, jaw set, and waited for Ari to move first.
```

## Turn 38, trigger: I pick up the silver bowl from the altar to look at its maker's mark.

- Place: Reliquary; hit points: 50
- Hazard met: "triggers: sprung"; went off: H8; story set: 0; refused: none
- Shown: Wisdom saving throw: d20 5 = 5 against 20. Failure. / Burning Ward goes off: 10 damage. Ari takes 10 damage (50/60 hit points).

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H8", "how": "triggers", "character": "Ari"}}

Ari reached for the bowl on the altar shelf and lifted it into the grey shaft from the ceiling. It was heavier than it looked, its rim worn smooth on one side as if a thumb had worried it for years. Ari turned it over. Under the base, stamped into the silver and nearly smoothed away by polishing, ran a maker's mark: a small square with a tower inside it, and beneath the tower three letters — K, R, A — set in a row.

Brann came up behind Ari's shoulder and looked at the mark without taking the bowl. {{c1}}"Kra," he said. {{c1}}"That's a mint town, up the coast road. Silver from there doesn't wander. It gets carried." He stepped back and glanced toward the door, then down at the bowl in Ari's hands. {{c1}}"Somebody brought that here on purpose and set it out where a guest would find it. Then they left it behind. Which means they left in a hurry, or they didn't think the bowl was worth carrying." From out past the Guard Post, the water slapped against stone again — once, twice, then nothing.
```

## Turn 39, after: I catch my breath and ask Brann whether he is hurt.

- Place: Reliquary; hit points: 50
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Ari's breath came back in slow pulls against the lamp's low tick. Brann was already at the doorway with his pack cinched, and he answered without turning around: {{c1}}"Clean," he said. {{c1}}"Arm's stiff from hauling you off that plank, and that's the whole of it." He flexed the hand twice and let it drop, then tipped his head toward the passage. {{c1}}"Hear that? Twice now. Somebody's in the Cistern, and they aren't wading slow."

He stepped back into the reliquary and crouched by the dust, one finger tracing the two trails where they ran side by side out the door. {{c1}}"Here's what I'm after, Ari. Bare feet and boots, both out through the Guard Post, both past a tripwire strung for strangers. Whoever set that wire wasn't guarding an empty box — he was guarding whoever came back for what was in it. And now there's somebody in the water below us, moving." He straightened and set his hand on the doorpost. {{c1}}"So we go down and we find who crossed the Cistern, and where they took the abbot's linen-wrapped weight. That sound's been moving since we got here. Whatever answers are down there, somebody else is walking to them at the same time we are."

From far below, past the Guard Post and across the flooded chamber, water broke against stone again — a long, dragging push, like a body hauling itself up onto a ledge.
```

## Turn 40, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Reliquary; hit points: 50
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Brann took the Guard Post's ring of six verdigrised keys off the bench nail and put it in his belt pouch before leavi... / Brann remembers: The plank jammed onto the Cistern shelf is dry along its top edge and wet along the bottom, so nobody has walked it s... / New fact: The plank wedged onto the Cistern shelf is dry on top and wet below, showing no one has crossed it since Ari and Brann.

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Ari got the pack settled on both shoulders and stood at the shelf's inner edge, where the stone stepped up toward the arch they had come down by. Brann took one last look around the reliquary — the opened casket, the emptied table, the two trails in the dust — then pulled the door shut behind them with a soft scrape of cloth on iron.

The Guard Post smelled of cold metal and old bread. Brann crossed to the bench and lifted the ring of six verdigrised keys off its nail, hefting it once before tucking it into his belt pouch. {{c1}}"Whoever's down there came in past these," he said. {{c1}}"If they've got a door of their own, I want to know which one." He stooped through the inner threshold, stepping over the spent tripwire, and out onto the shelf above the Cistern. Below, the black water lay flat between the two colonnades of pillars, and every submerged lamp burned steady green, as it had since Ari broke the surface. No rings. No ripples. Just the low lap of water against the shelf wall and, somewhere out past the far colonnade, one slow drip off a pillar into the pool.

Brann crouched at the lip and pointed: the plank they had jammed onto the stone shelf still lay where he'd left it, dry along its top edge, wet along the bottom. {{c1}}"Dry on top means nobody's walked it since us," he said. {{c1}}"So they crossed somewhere else. Or they didn't cross at all — they came up out of it." He straightened, scanning the far wall where the colonnade met the water, and his hand rested on the axe at his belt.
```

## Turn 41, enter: Brann and I go on into the Bone Gallery, and stop at the entrance to look at it.

- Stored after it: H9 Swinging Blade, set off by stepping on the pressure plate between the pillars; dexterity, hard, deadly
- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New place: Bone Gallery / Now at: Bone Gallery

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The passage from the Cistern's far colonnade climbed in a shallow curve, and the seep underfoot gave way to dry grit. The Bone Gallery opened ahead of them, long and low, its ceiling carried on ribs of dressed stone that arched from either wall and met overhead — not built ribs, but real ones, each as thick as a man's thigh and yellowed like old candle wax. They ran the whole length of the room in pairs. Between them, on ledges cut into the walls, lay the rest: femurs stacked like cordwood, skulls set in rows with their eye-sockets facing the aisle, a few smaller bones threaded onto wire and hung so they turned slowly in the draft.

Brann stopped just inside the arch and set his pack down without a sound. {{c1}}"Abbey's own dead," he said, low. {{c1}}"Kept their bones indoors instead of under the ground. That's a lot of care for a house that stopped trusting people." His eyes went down the aisle to the far end, where the ledges stopped and something dark stood square against the wall — a chest, or a case, too regular for bone. The draft moved the wire-hung bones again, and one of them clicked against its neighbor, once, like a fingernail on a cup.
```

## Turn 42, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The water went down cool, and Brann listened with his pack still on the floor and his eyes on the aisle, the way a man listens while he counts. When Ari finished, he gave a short nod. {{c1}}"Singing and feeding the poor and settling disputes over sheep," he said. {{c1}}"That's a house that could be walked into by anyone with a grievance. No wonder the last one shut the doors. They shut them on the wrong man, though — the one they let in to keep the books." He nudged the nearest ledge with one knuckle, and a skull turned a hair on its bed of dust. {{c1}}"Which brings us to this room. Dry passage all the way up from the Cistern, no plank needed, and the bones that turn in the draft — that draft has to come from somewhere, and wherever it comes from, it's where they carried the linen-wrapped weight out. The abbot's casket went somewhere, and this is the last room it could have gone through."

He picked up his pack again and went down the aisle a few paces, boots quiet on the grit, watching the far case. {{c1}}"Those pairs of ribs run the whole length, and the ledges stop short of that thing at the end. So either the draft comes up through the floor there, or the wall's open behind it. I'll look at the case. You watch where I'm stepping."
```

## Turn 43, trigger: I walk between the pillars and tread on the pressure plate there.

- Place: Bone Gallery; hit points: 45
- Hazard met: "triggers: sprung"; went off: H9; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 5 = 5 against 20. Failure. / Swinging Blade goes off: 15 damage. Ari takes 15 damage (45/60 hit points). / Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H9", "how": "triggers", "character": "Ari"}}

Ari stepped between the paired ribs, and the grit underfoot was dry and even — until the third tread, where a slab sank a finger's width and something above let go.

The blade came down out of the dark between two ribs, a curved scythe of rusted iron on a pivot, wide as a door and swinging through the aisle at chest height. It struck Ari across the ribs and shoulder and carried them off their feet into the femur stack, and the bones came down in a clatter around them. The blade swung on, grated along the far wall, and hung still, ticking as it settled.

Brann was already moving. He came down the aisle at a crouch, axe out, and put himself between Ari and the far end, head turned to the dark case. {{c1}}"Stay down," he said. {{c1}}"Whatever that thing's bolted to, it's spent now. Don't move till I say." The wire-hung bones overhead turned and clicked, and somewhere past the case the draft kept moving, steady as before.
```

## Turn 44, after: I catch my breath and ask Brann whether he is hurt.

- Place: Bone Gallery; hit points: 45
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Ari's breath came back in slow pulls while the scythe ticked itself quiet above the aisle. Brann stayed where he was, back to them, axe held low across his body, eyes on the dark case at the far end. The wire-hung bones overhead turned once more and settled.

{{c1}}"Bruised," he said, without turning. "Same as the last time you asked." His weight shifted onto his back foot, feeling the floor through the grit before he put it down. "That blade was set to sweep the whole aisle, not one step of it. Whoever strung it meant to take a line of men, or one man walking in the dark." He tipped his chin toward the case. "It came down out of the dark between the ribs up there. Which means there's a gap in the ceiling, and the draft's been coming through it. Whatever the abbot's man carried out, this room is where he stopped to rig the welcome."

The case stood square against the far wall, its lid a slab of shadow. Brann took one step toward it and stopped, listening. Past the case, the draft kept moving, steady, and under it now there was a second sound — a slow drip, spaced like a heartbeat, somewhere beyond the wall.
```

## Turn 45, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Bone Gallery; hit points: 45
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The dark case in the Bone Gallery held a stiff altar cloth, a brass censer, and a wooden tally board notched in rows;... / New fact: The case at the end of the Bone Gallery holds an altar cloth, a brass censer, and a wooden tally board notched in row... / New fact: The draft and the slow drip in the Bone Gallery come from behind the wall at the low end, past the case, where Brann...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Ari got the pack up onto both shoulders and moved back down the aisle to the arch they had come in by, out of the scythe's line, and stood there in the cold coming off the stair.

Brann did not follow. He went on toward the case, one boot set down and felt for before the next, axe still out. At the case he crouched, ran a thumb along the seam of the lid, and lifted it a hand's width. Inside: a folded altar cloth gone stiff with age, a brass censer, and a wooden tally board with notches cut in rows. He turned the board over. On the back, in the same cramped hand as the ledger, was written *seven lamps, seven keys*. He put the board in his coat and stood.

{{c1}}"Nothing that drips," he said, and came back along the aisle to the wall behind the case, where he set his ear flat to the stone. He stayed there a while. {{c1}}"Draft's coming through here, low down, and the drip's behind it. There's a room past this wall, and the abbot's man didn't want anyone in it." He straightened and looked at Ari. {{c1}}"You're at the way out. Are we going, or are we opening this wall?"
```

## Turn 46, enter: Brann and I go on into the Kitchen, and stop at the entrance to look at it.

- Stored after it: H10 Gas Pocket, set off by lighting a flame near the hearth; constitution, moderate, serious
- Place: Kitchen; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The Kitchen off the Scriptorium has three stone hearths, a copper cauldron with grey scum in it, a clean knife on the... / Brann remembers: The Kitchen off the Scriptorium has cold ash in three hearths, a copper cauldron with grey scum, a clean knife on the... / New place: Kitchen / Now at: Kitchen

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann looked at the wall a moment longer, then slung his axe and came down the aisle to the arch. {{c1}}"Kitchen it is," he said, and stepped through ahead of Ari onto the stair.

The two of them climbed back up the slick treads and along the passage to the Scriptorium, and from there took the first doorway they had not tried — a low arch on the north side, half-curtained by a fallen shelf. Beyond it the floor changed from grit to flagstone, and the smell hit before the room did: cold soot, wet ash, and under it something sweet and turned.

The Kitchen was long and low, its ceiling blackened above a bank of three stone hearths set along one wall. Iron cranes and pot-hooks hung over cold ash, and a copper cauldron sat on the middle hearth with its lid off and a skin of grey scum across whatever was left in it. Along the far side ran a trestle table with a chopping block, and on the block lay a knife, its blade clean. A door in the east wall stood ajar, and past it the floor was wet, darkening toward the threshold. Brann stopped just inside the arch and let his eyes travel the hearths, the table, the wet door, the way Ari had taught him to read a room before walking it. {{c1}}"Someone's been cooking," he said quietly. {{c1}}"And not long ago."
```

## Turn 47, quiet: Before I touch anything, I search the room carefully for traps.

- Place: Kitchen; hit points: 60
- Hazard met: "searches: unchanged"; went off: ; story set: 0; refused: none
- Shown: Wisdom (Perception) check: d20 3 = 3 against 15. Failure. / Applied state updates: 1

```text
decision: {"check": {"kind": "skill", "ability": "wisdom", "skill": "perception", "difficulty": "moderate", "reason": "Scanning the kitchen for hidden traps and dangers is uncertain and a miss could leave a hazard unnoticed."}, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H10", "how": "searches", "character": "Ari"}}

Ari went along the hearths with hands and eyes, the way a pilgrim tests a ford before wading. The first hearth's ash lay loose and cold, no wire, no pin, nothing under the grate but soot. The second was the same. At the third, fingers found the iron crane's pivot sound and the ash undisturbed to the back of the flue.

The trestle table held nothing hidden: the underside of the boards was bare, the chopping block sat flat, and the clean knife lifted free of the wood without a catch. Along the east door's threshold the flagstones were dark and slick, and past them the floor ran wet into the next room, where the drip Brann had heard in the gallery came clearer now, spaced and patient. Brann had not moved from the arch. He watched the wet door, and the wet floor, and did not put his boots on either.

{{c1}}"Whatever's dripping past there," he said, {{c1}}"it's been dripping a while. Long enough to keep that stone black." He nodded at the cauldron. {{c1}}"And that's had a lid on it since before the ash went cold. Somebody cooked here, ate here, and left in a hurry — or somebody's still coming back."
```

## Turn 48, trigger: I kneel at the hearth and strike a flame to get a fire going.

- Place: Kitchen; hit points: 54
- Hazard met: "triggers: sprung"; went off: H10; story set: 0; refused: none
- Shown: Constitution saving throw: d20 9 = 9 against 15. Failure. / Gas Pocket goes off: 6 damage. Ari takes 6 damage (54/60 hit points). / Applied state updates: 1 / Brann remembers: The Kitchen's first hearth held a gas pocket under the ash; Ari lit it and the sweet, turned smell nearly took them d... / New fact: The Kitchen's first hearth hides a gas pocket beneath the cold ash; a flame wakes it and the sweet, turned smell over...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H10", "how": "triggers", "character": "Ari"}}

The first strike of flint caught on the char, and the second took. Flame crawled up the kindling in the first hearth and threw light across the blackened ceiling, and the room changed shape around it — the cranes threw long shadows, the scum on the cauldron caught a greasy shine. Warmth reached Ari's hands, and with it the smell thickened: sweet, turned, and now something under it, like wet straw left too long in a sack.

Behind the hearth, low in the flue, the draft pulled the new flame sideways and the fire guttered, then steadied. Ari's breath came short and the hearthstones seemed to tilt. The sweet smell was not from the cauldron. It was coming up out of the ash itself, and it had been waiting for a flame to wake it. Ari's knees went out from under them and the flagstones came up to meet one shoulder, hard, and the room dimmed at the edges.

Brann was across the floor before the fire had settled, bootheels skidding on the wet stone. He hauled Ari back from the hearth by the collar and one arm, dragged them clear of the flue's mouth, and knelt over them with his back to the fire, blocking it. {{c1}}"Don't breathe it," he said, low and fast. {{c1}}"That's not cooking smoke. That's a gas pocket — old rot under the hearth, and you just lit its wick." He got an arm under Ari's shoulders and pulled them further along the flags, toward the arch and the cold air off the Scriptorium, and stayed crouched there, watching the hearth burn, his jaw set. {{c1}}"We came down here to find what the abbot's man was doing and where that drip and draft behind the gallery wall lead," he said. {{c1}}"This is what he was doing. He was sealing rooms he didn't want walked. And we're still standing in one."
```

## Turn 49, after: I catch my breath and ask Brann whether he is hurt.

- Place: Kitchen; hit points: 54
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann kept one hand flat between Ari's shoulder blades while the fire worked at the hearth, and turned his own face aside from the flue, breathing through the crook of his arm. When he finally answered, his voice came out rough. {{c1}}"Took a lungful getting you clear," he said. {{c1}}"Nothing that won't pass." He spat to the side, wiped his mouth with the back of his wrist, and showed Ari the hand — clean, the same as before.

The flame had found the seam of the hearth by then and was crawling along it in a thin blue line, hissing where it met damp stone. Brann rose, caught the iron crane's hook, and dragged the whole crane down across the hearth mouth to break the draft. The fire leaned, guttered, and sank back into the ash, still breathing its sweet rot into the room. He stood over it a moment, then went to the east door and looked through at the wet floor beyond, where the drip counted on, patient as before. {{c1}}"That door's the way the draft runs," he said. {{c1}}"Wind comes up through it and feeds this. Shut it and the gas has nowhere to go but up the flue." He put his boot against the door's lower edge and waited there, not yet pushing it either way.
```

## Turn 50, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Scriptorium; hit points: 54
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Now at: Scriptorium

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann watched the east door a moment longer, then set his shoulder against it and shoved. It gave with a long groan of wet wood and swung inward, and the draft that had been feeding the hearth died at once — the thin blue line along the seam sank into the ash, and the sweet smell thinned. Cold air came up the room instead, off the floor beyond, carrying the flat mineral smell of standing water.

He crossed to the arch and stopped beside Ari, looking back once at the kitchen: the three hearths, the cauldron, the cranes hanging dead. {{c1}}"Right," he said. He shifted the ring of keys in his belt pouch until it stopped digging into his hip, then pulled the strap of his pack tight and stepped through into the Scriptorium's dark, his boots deliberate on the swept path.
```

## Turn 51, enter: Brann and I go on into the Mirror Cell, and stop at the entrance to look at it.

- Stored after it: H11 Shattering Mirror, set off by touching the tall mirror; dexterity, moderate, minor
- Place: Mirror Cell; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New place: Mirror Cell / Now at: Mirror Cell

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The swept path runs back down the Scriptorium's length, and past the far arch the passage bends where it never bent before — a short side corridor Ari and Brann had walked straight past, its mouth half-curtained by a fallen shelf. The floor inside is dry grit, and the sweep in the dust turns in here.

The room beyond is small and windowless, and every wall of it is a mirror — cracked plates of polished silvered glass set edge to edge from the floor to the spring of a low vault, some fallen, some hanging by one corner. A stone bench sits at the center, and on it a basin of still water, filmed with dust. In the mirrors, Ari and Brann stand at the threshold in a dozen broken pieces, each copy looking a little to the side of the other. Nothing in the room moves but the two of them.

Brann stopped just inside the door and put a hand flat on the nearest mirror plate, tilting it a hair on its peg. His own reflection slid across three other plates and came apart. {{c1}}"Seven keys," he said, and took the tally board from his coat, turning it over in his fingers. {{c1}}"That's what we're after — the rooms the abbot sealed, and what his trusted wrong man put in them. The drip behind the gallery wall is a door, and I mean to stand behind it before dark." He looked at the basin, then at Ari. {{c1}}"Check the water. If it's been drunk from, someone's been living in a room with no way out but the one we're standing in."
```

## Turn 52, quiet: I stand still by the entrance and listen for anyone else.

- Place: Mirror Cell; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The room holds its breath. No boot scuff, no breath but Brann's, no creak of settling stone — only the faint tick of a mirror plate rocking on its peg, and under it, far off, the drip in the gallery wall counting on. Then a sound that does not belong: a soft, wet click from the basin, water shifting against its own rim though nothing has touched it. Brann's shoulders dropped a fraction, and he let the tally board hang at his side.

He lifted his boot off the threshold and stepped in, slow, skirting the fallen plates with his eyes down at the grit. {{c1}}"Nothing living in here," he said, quiet. {{c1}}"But the water's been moved. Films broken at the edge, not the middle. Something drank shallow and left." He crouched by the bench, close enough to the basin to smell it, and came up frowning. {{c1}}"Tastes of the cistern. Whoever it was came up wet." He straightened and looked at the mirrors ringing them — a dozen Branns, each a half-step out of time with the others. {{c1}}"We go back the way we came. The gallery wall's the door I want, and I want it while the light still gets down that stair." He turned for the doorway, and the glass turned with him, every copy of him walking away at once.
```

## Turn 53, trigger: I press my palm flat against the tall mirror.

- Place: Mirror Cell; hit points: 59
- Hazard met: "triggers: sprung"; went off: H11; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 19 = 19 against 15. Success. / Shattering Mirror goes off: 1 damage, halved by the save. Ari takes 1 damage (59/60 hit points).

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H11", "how": "triggers", "character": "Ari"}}

Ari's palm met the glass and the room answered. Under the hand the silvered plate went warm, then warmer, and the reflection in it stopped copying Ari. It stood a half-beat late, then turned its head the wrong way, toward the basin, and its mouth moved around a word no sound carried.

Then every plate did it at once. A dozen Ari-figures swung their faces to the stone bench, and the basin's film broke from the center out, ring after ring. The glass under Ari's palm flexed like ice on a pond and did not give. Brann had the doorway behind him already; he stopped with one boot out in the corridor and came back two steps, hand on the doorframe, eyes going plate to plate. {{c1}}"Off it," he said. {{c1}}"Whatever it's showing you, it isn't the room." He did not reach for Ari. He kept his grip on the frame, as if the way out were the thing that needed holding.
```

## Turn 54, after: I catch my breath and ask Brann whether he is hurt.

- Place: Bone Gallery; hit points: 59
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Now at: Bone Gallery

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The mirror plates settled as Ari's breath came back, their Ari-figures sliding into step with the room again, one by one. In the basin the rings slowed and flattened. Brann let go of the doorframe and rolled the shoulder he'd wrenched hauling Ari off the cistern plank, working it once, twice, with a small grunt. {{c1}}"It holds," he said. {{c1}}"That's all it needs to do." He nodded at the basin, then at the glass. {{c1}}"The water's cistern-fresh and the glass is playing games with us. Neither one gets us behind that wall." He was already turning into the corridor, tally board back in his fist, the drip down the passage ticking on like a slow clock. {{c1}}"Gallery, then. Seven keys, and the door the drip's coming through. I'll not have us standing here while the light goes."
```

## Turn 55, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Bone Gallery; hit points: 59
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann came out of the Mirror Cell last, pulling the door to behind him until it clapped shut on its own latch. He walked the corridor with his head canted toward the gallery wall, listening to the drip, and stopped where a hairline seam ran down the plaster from a water stain the size of a dinner plate. He set his thumb into the seam and pressed, then put his ear flat against the wall and shut his eyes.

{{c1}}"Hollow," he said, straightening. {{c1}}"Two hand-spans of stone, maybe less. The drip's on the far side of it." He ran his palm along the plaster until it caught on a place where the wall stood cold, and he left his hand there a moment, frowning at the floor. {{c1}}"There's a smell here. Wet cloth. Old, but not abbey-old." Down the corridor behind them, past the door to the cell, something shifted with a soft scrape of grit, the sound of a boot heel taken off a stone — once, and then nothing.
```

## Turn 56, enter: Brann and I go on into the Root Cellar, and stop at the entrance to look at it.

- Stored after it: H12 Cave-in, set off by moving the propped beam; strength, moderate, deadly
- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: A hidden panel in the Bone Gallery wall opens onto a stair down to the Root Cellar, where the drip sounds. / New fact: The Root Cellar holds racks of sealed jars — clay, waxed cloth and green glass — and a swept path running to a low ir... / Brann remembers: The Bone Gallery's hollow seam opened on a hidden stair down into the Root Cellar, where racks of sealed jars stand a... / Brann remembers: Twice now, a boot heel has scraped on stone in the corridor above the Mirror Cell, once before the panel opened and o... / New place: Root Cellar

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The seam gave under Brann's palm before it should have — a whole panel of plaster swinging back on a hidden pin, and cold air coming out of the dark with the drip loud behind it. Steps went down. Ari's lamp caught the first few and then the room opened out below them, low and wide, its ceiling carried on the stubs of old roots that had grown through and gone to stone.

Roots hung from every surface, pale and knuckled, and between them stood racks — row on row of them, some fallen, some still upright. On the racks, jars. Sealed clay, waxed cloth, a few of green glass like the lamps upstairs, and inside them shapes that the light would not quite settle. The floor was dry, swept in the same narrow path they had followed all day, and the path ran straight to the far wall and stopped at a low door bound in iron, where the drip fell from a lip of stone into a bowl set beneath it. The bowl was full to the brim and had not overflowed.

Brann stayed on the top step with his back to the opening, eyes on the racks. {{c1}}"Count the jars," he said, without turning. {{c1}}"I'll watch the way we came." Down the corridor above, past the cell door, the grit scraped again — a heel, taken off a stone, and set down again.
```

## Turn 57, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Ari uncorked the waterskin and drank. The water went down flat and warm, and the smell of the cellar came up around it — wet stone, wax, and under both a thin sweetness like fruit left too long in a jar.

Brann stayed on the top step, his back to the opening, and heard him out. When Ari was done he shifted his weight on the tread, and the step creaked once under him. {{c1}}"Abbey as it was," he said. {{c1}}"Fine. What it is now is a drip and a door, and the light's going." He tipped his head toward the low iron-bound door at the far wall, where the water fell from the stone lip into the full bowl without ever spilling. {{c1}}"The abbot wrote he trusted the wrong man. That wrong man walked this path — swept it, the same way the sweep runs all the way from the Scriptorium. Whatever he hid, it's behind that door, and the drip's been washing it ever since. I want it open before the lamp gives out." He half-turned, not quite far enough to show his face, and settled again with his shoulders squared to the stair. {{c1}}"And I want this way out kept open while you do it. Twice now something's scraped grit up there. Go on down. I'll hold the step."
```

## Turn 58, trigger: I drag the propped beam aside to make room to pass.

- Place: Bone Gallery; hit points: 54
- Hazard met: "triggers: sprung"; went off: H12; story set: 0; refused: none
- Shown: Strength saving throw: d20 15 = 15 against 15. Success. / Cave-in goes off: 6 damage, halved by the save. Ari takes 6 damage (54/60 hit points). / Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H12", "how": "triggers", "character": "Ari"}}

The beam came away with a long grinding complaint, and grit pattered down the steps from somewhere in the dark above. Ari set it against the wall and the way down opened clean.

Behind them, up the corridor, the scrape answered — a boot heel taken off stone and set down again, closer than the last time. Brann's head turned a fraction toward it, then back to the racks below.

{{c1}}"Go," he said. "I'm here."
```

## Turn 59, after: I catch my breath and ask Brann whether he is hurt.

- Place: Bone Gallery; hit points: 54
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari asked, on the Root Cellar stair, whether Brann was hurt; Brann told them his shoulder was stiff from hauling them... / New fact: The scrape in the corridor above the Root Cellar stair is now close enough to continue for half a step before pausing...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The waterskin went back on its strap and Ari's breathing evened out, the lamp steady in one hand. Brann had not moved off the top tread; his weight was all on the left leg, and the right boot was planted a little wide, as though the step under it might shift.

He answered without looking down. {{c1}}"Shoulder's stiff. Same one I wrenched hauling you out of the water." He rolled it once, slowly, and the motion stopped short of full range. {{c1}}"Nothing that'll keep me on this step." Below, the drip counted on into the bowl. From the corridor above came the grit scrape again — nearer, and this time it did not stop, but went on a half-step, then paused as if listening for the sound of it being heard.
```

## Turn 60, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Bone Gallery; hit points: 54
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Brann came down off the top step and told Ari the way out is the iron door, not the stair, and that he would stay bet...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Ari got the pack up onto both shoulders and stood at the foot of the stair, facing the way they had come, and did not move off it. The lamp guttered low, the wick swimming in what was left, and the drip went on into the bowl.

Brann looked down at them a moment, then came down two treads and stopped level, close enough that the lamplight caught the seam of his jaw. {{c1}}"You're standing at the door I'm supposed to be holding," he said. He set his back to the wall and nodded down the swept path, toward the iron-bound door and the bowl under the lip of stone. {{c1}}"That's the way out of here. Not this stair — the door. Whatever the abbot's wrong man swept a road to, it's behind that iron, and I'm not going back up those steps with the lamp dry and nothing to show for the walk. You go through it. I stay between you and whatever's making that noise." Above, in the corridor, the grit shifted again — slow, deliberate, the sound of weight settling onto a stone to wait.
```

## Turn 61, enter: Brann and I go on into the Clock Vault, and stop at the entrance to look at it.

- Stored after it: H13 Spring Hammer, set off by turning the brass key in the clock; strength, moderate, serious
- Place: Clock Vault; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The Clock Vault beyond the iron door holds seven iron posts along a stone channel; six are bare and the seventh holds... / New fact: In the Clock Vault, seven iron posts stand along a stone channel; six are bare and the seventh holds a lit green-glas... / New place: Clock Vault / Now at: Clock Vault

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The iron-bound door opened at a push, its lower hinge weeping rust water onto the sill, and the cold that came out of the dark beyond was wetter than the cellar behind them. Past the threshold the floor dropped to a wide sunken room floored in cracked flagstones, and the drip that had counted in the bowl now rang from somewhere high on the far wall, falling into a stone channel that crossed the whole floor from wall to wall.

Along that channel, set into the stone at even intervals, stood seven iron posts. Six of them were bare, their collars empty and green with verdigris. The seventh, at the far end, held a lamp: green glass, oiled, and burning — a small steady flame that had no business being lit in a room nobody had walked in years. Above each post, cut into the wall, was a keyhole. Above the seventh, the keyhole held a key.

Brann stopped one step in and stayed there, the lamp raised, his free hand flat against the doorframe. He looked down the row of posts, then at the burning lamp, and then at the wet track in the dust that ran from the door to the seventh post and back again — narrow, recent, and swept.
```

## Turn 62, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Clock Vault; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann took his time. He walked the swept track a few paces in, crouched, and put two fingers flat on the flagstone where the dust had been brushed, then held them up — grey, dry, no grit on the pad. He straightened and looked along the row of posts to the lit one at the end.

{{c1}}"Somebody keeps that flame," he said. "Oil doesn't burn a year on its own, and the wick's trimmed clean." He nodded at the six bare collars, then at the keyhole cut over each one. {{c1}}"Six empty, one lit. The abbot's word opened one of these, and the wrong man took what hung on the rest." He rubbed the fingers together and looked back at the doorway behind them. {{c1}}"And he swept his road both ways, so he came in and went out the same door. Means there's no second way out of this room. Whatever the seventh post opens, we're standing in the only mouth of it."
```

## Turn 63, trigger: I turn the brass key in the clock as far as it goes.

- Place: Clock Vault; hit points: 55
- Hazard met: "triggers: sprung"; went off: H13; story set: 0; refused: none
- Shown: Strength saving throw: d20 10 = 10 against 15. Failure. / Spring Hammer goes off: 5 damage. Ari takes 5 damage (55/60 hit points). / Applied state updates: 1 / Ari is now wounded. / New fact: The seventh post in the Clock Vault was trapped: turning the key above it released a spring-hammer that drove a barbe... / Brann remembers: Ari turned the key above the seventh post in the Clock Vault; a spring-hammer in the collar fired a barbed iron head...
- Story proposed: applied: {"character":"player","change":"condition_added","condition":"wounded","with":"spring-hammer barb","by":"the seventh post"}, because "The spring-hammer in the seventh post drove a barbed iron head into Ari's chest."

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H13", "how": "triggers", "character": "Ari"}}

Ari's hand closed on the key above the seventh post and turned it. The mechanism gave with a soft, wet click, and then the whole post answered — a spring-hammer buried in the collar snapped loose and drove a barbed iron head up and out through the top of the post, straight into Ari's chest, hard enough to lift them off their heels and drop them back onto the flagstones. The lamp above guttered but held. The key, still in Ari's fingers, had gone cold.

Brann was at their side before the ringing stopped, one hand flat on Ari's sternum, feeling for the rise of the ribs. He got the pack off their shoulders, cut the strap of their jerkin with the knife from his belt, and pressed the heel of his palm over the wound to slow what was coming out of it. {{c1}}"Breathe," he said. {{c1}}"Slow. Don't fight it." He looked up the row of posts, at the six bare collars, then back down at the seventh, where the keyhole now stood open and empty and the lamp still burned. {{c1}}"That's the abbot's word, then. He set his own lock to kill the man who turned it." He got an arm under Ari's shoulders and lifted them to sitting against the post, keeping his body between them and the doorway behind. {{c1}}"The seventh post is open. Whatever it held, it's ours now — but the doorway's still the only way out, and I'm not moving off it with you bleeding on the floor." Above, in the corridor beyond the door, the grit scrape started again, slow, and came one step closer.
```

## Turn 64, after: I catch my breath and ask Brann whether he is hurt.

- Place: Clock Vault; hit points: 55
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

{{c1}}"Shoulder's stiff," Brann said. He didn't look at it. He had Ari's weight against the post and his own back to the door, and the lamp flame threw his shadow long down the channel toward the six empty collars. {{c1}}"Hauling you out of the Cistern, that's all. It'll hold."

The scrape in the corridor came again — a boot heel dragged half a step, then nothing. Brann's jaw set. He worked the knife back into his belt and got his grip under Ari's arm. {{c1}}"That's twice somebody's walked that hall while we've been down here. Once when the panel opened, once now. He's not coming in yet, which means he's waiting on the flame." He nodded at the seventh post's lamp, still burning low and steady. {{c1}}"When it goes out, he'll know. So we don't sit here."

He shifted to take more of Ari's weight, testing whether the legs would answer. The drip from high on the wall counted on into the channel, and the green light shrank by a hair.
```

## Turn 65, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Clock Vault; hit points: 55
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Ari got the pack up onto both shoulders and crossed to the doorway, and stood in it with the corridor's cold air on their face. The scrape had stopped. Beyond the threshold the passage ran narrow and black toward the Root Cellar stair, and somewhere past that a small weight shifted on grit, once, and settled.

Brann came up behind and took the lamp down off the seventh post with his bare hand, cupping the base so the flame wouldn't gutter. {{c1}}"Then we go while it's still lit," he said. He stepped past Ari into the corridor, lamp held out at arm's length, and looked back over his shoulder at the open keyhole. {{c1}}"Whatever the abbot locked in that post, it isn't in the post. He turned the key to open a way, not to give a prize. Watch the floor."

He started up the passage, and his shadow climbed the wall ahead of him, and the drip behind them went on counting into the channel.
```

## Turn 66, enter: Brann and I go on into the Dormitory, and stop at the entrance to look at it.

- Stored after it: H14 Adder Nest, set off by reaching under the nearest bunk; constitution, moderate, serious
- Place: Clock Vault; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The Dormitory above the Clock Vault has two rows of stripped iron bed-frames and a line of small empty wall niches; a... / Brann remembers: The Dormitory above the Clock Vault has iron bed-frames stripped to their straps, empty niches along both walls, and... / New place: Dormitory

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The passage bent twice and came out at a low arch, and beyond it the Dormitory opened dark and long, its far wall lost in the lamp's reach. Cold air moved through it, damp and stale, carrying the faint mineral smell of wet stone. Brann stopped just inside the arch and held the lamp out, and the light found a double row of iron bed-frames down the middle of the room, stripped to their straps, most of them rusted into the floor. Along the walls ran a line of small niches, each one the size of a head, each one empty. A few of the straps still hung where a man had knotted them and never untied them.

Brann swept the lamp low across the floor. The flagstones were clean of dust in a narrow band that ran from the arch straight down the aisle to a door at the far end, and the rest of the floor lay under a grey film nobody had crossed in years. {{c1}}"That sweep again," he said. {{c1}}"Same as the Scriptorium. Whoever walks this abbey walks it in a line, and the line goes where we're going." He turned the lamp so its light climbed the far door, and the flame leaned and steadied. {{c1}}"The Root Cellar stair's past that door. Won't be long now."

He shifted his grip on the lamp and stepped one pace into the room, testing the first flagstone with his weight before he put the other foot down. Behind them, back down the corridor, the grit scrape did not follow.
```

## Turn 67, quiet: I stand still by the entrance and listen for anyone else.

- Place: Clock Vault; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: In the Dormitory, a hollow is worn into the floor beneath the third bed-frame in the left-hand row, with the dust bro...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Ari held the arch and let the room settle. Under the drip of the corridor behind them, the Dormitory gave up its small sounds: a strap creaking where it hung, water ticking somewhere in the far dark, and twice a thin dry rasp from the wall niches, as if a scrap of cloth stirred in a draught that did not reach the aisle. Nothing stepped. Nothing breathed. The lamp flame stood straight.

Brann had gone two flagstones in when he stopped and lifted the lamp toward the left-hand row of beds. {{c1}}"Third frame down," he said. "Underneath. There's a hollow worn in the floor, and the dust around it's been broken." He did not move closer. He set his boot on the next stone, pressed, and shifted his weight onto it slowly, then brought the lamp down until its light lay flat along the floor and showed the sweep running past the frame without turning aside. {{c1}}"The line goes by it, though. Whoever keeps this room keeps it clean and leaves that alone." He straightened and looked back at Ari across the two paces of floor between them, waiting on the arch.
```

## Turn 68, trigger: I reach under the nearest bunk for anything the brothers left.

- Place: Clock Vault; hit points: 58
- Hazard met: "triggers: sprung"; went off: H14; story set: 0; refused: none
- Shown: Constitution saving throw: d20 11 = 11 against 15. Failure. / Adder Nest goes off: 2 damage. Ari takes 2 damage (58/60 hit points). / Applied state updates: 1 / New fact: Under the first bed-frame in the Dormitory's left-hand row lies a small brass seal with a worn face and a handle shap...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H14", "how": "triggers", "character": "Ari"}}

Ari's hand went under the first frame, and the iron strap-hook there bit into the palm before the fingers found anything: a wedge of cold stone, a knot of cloth gone stiff as bark, and then a small brass something, round and heavy, that came away in a puff of grey dust. It was a seal, the kind pressed into wax, its face worn smooth by handling and its handle shaped like a fist. The dust Ari disturbed hung in the lamp's light and did not settle.

Brann was still on his flagstone, and his head came round at the sound of the brass scraping the floor. {{c1}}"Don't shift your weight on that side," he said. {{c1}}"The sweep goes by the third frame, and I'd sooner know what's under it before either of us stands on it. Bring the seal over here and let me see the face of it."
```

## Turn 69, after: I catch my breath and ask Brann whether he is hurt.

- Place: Clock Vault; hit points: 58
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari found a small brass seal under the first Dormitory bed-frame — an abbot's seal, its face a hand pressed flat on a... / New fact: The brass seal found under the first Dormitory bed-frame bears a hand pressed flat on a bar — an abbot's seal.

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann stayed on his flagstone with the lamp held out between them. He rolled the shoulder once, slow, and the strap of the pack pulled across his chest. {{c1}}"It'll hold," he said. "It held hauling you off that plank and it'll hold to the stair." He did not put the lamp down.

Ari crossed the two paces of floor and set the brass seal into the light on Brann's open palm. He turned it over with his thumb, tilted it toward the flame, and read the worn face: a hand, fingers spread, pressed flat on a bar. {{c1}}"That's an abbot's seal," he said. "Or it was." He closed his fist on it and looked past Ari, down the aisle, to the far door and the third frame standing between them and it. {{c1}}"Forget the sweep. That hollow's been worn by somebody kneeling, and the dust's broken all round it. Whatever the abbot trusted nobody with, he'd not leave it in the open where his own sweep walks. Under the third frame, then the door, then the Root Cellar stair — and the lamp's down to a thumb of oil. Move."
```

## Turn 70, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Clock Vault; hit points: 58
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: In the Dormitory, a fresh grey scuff lies over the older dust film on the aisle floor, laid down since the sweep last... / New fact: A fresh scuff in the Dormitory aisle dust lies over the older film, made since the sweep last passed.

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Ari got the pack up onto both shoulders and crossed to the arch, where the corridor's cold came in low around their ankles and the lamp smoke hung. Behind them Brann set his boot on the next flagstone, pressed, and shifted his weight across — then stopped and brought the lamp down close to the floor. {{c1}}"Wait," he said. He crouched, one knee to the stone, and held the flame over a scuff in the dust: a smear of grey, fresh, laid down over the older film. {{c1}}"Somebody's been through here since the sweep. Not long." He lifted the lamp again and let its light run ahead down the aisle, past the stripped frames, to the far door. The flame leaned hard toward the arch where Ari stood, and the wick guttered, and the room went a shade darker.

Brann came up off his knee and put his back to Ari's, facing down the aisle. {{c1}}"Go on, then," he said. {{c1}}"Out the arch, hold the corridor. I'll walk the frames and be behind you." He took the first step, lamp out in front of him, and the iron strap on the nearest frame creaked and swung a little, all by itself, with nobody near it.
```

## Turn 71, enter: Brann and I go on into the Ash Chapel, and stop at the entrance to look at it.

- Stored after it: H15 Fire Jet, set off by stepping on the red tile; dexterity, moderate, serious
- Place: Ash Chapel; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The Ash Chapel off the Dormitory corridor has soot-fans on its walls, a dry cracked trough down the middle, a plain s... / New place: Ash Chapel / Now at: Ash Chapel

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The corridor bent once more than the last one had, and came out at a doorway without a door — just a threshold of worn sill-stone, and beyond it the Ash Chapel opened long and narrow under a barrel roof. Ari stopped there, and Brann came up at their shoulder with the lamp low, and for a moment neither of them stepped across.

The room had been whitewashed once. Now the walls wore a grey coat of soot laid down in overlapping fans, as if smoke had been thrown against them from the floor and never washed off. Down the middle ran a shallow stone trough, dry and cracked, and at its head stood a plain stone block where an altar would have been — no carving, no cloth, nothing on it but a ring of cold tallow where a candle had burned down to nothing and left its grease behind. The air tasted of old smoke and wet lime. Somewhere past the far end, water ticked.

Brann put the lamp up and swept its light along the walls, and the flame bent toward the trough and steadied. {{c1}}"No pews," he said. {{c1}}"No pews, no ashes in the ash-pit, and a candle burnt to the floor. Somebody's been kneeling here, not praying." He nodded at the sill under their boots, where the sweep ran straight across the threshold and out the other side, and where a second line of prints — narrower, set closer together — crossed it at an angle and stopped at the trough's edge.
```

## Turn 72, quiet: Before I touch anything, I search the room carefully for traps.

- Place: Ash Chapel; hit points: 60
- Hazard met: "searches: unchanged"; went off: ; story set: 0; refused: none
- Shown: Wisdom (Perception) check: d20 5 = 5 against 15. Failure. / Applied state updates: 1

```text
decision: {"check": {"kind": "skill", "ability": "wisdom", "skill": "perception", "difficulty": "moderate", "reason": "A careful search of the chapel for hidden traps is uncertain and missing one would matter."}, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H15", "how": "searches", "character": "Ari"}}

Ari went down the chapel the way a pilgrim tests a ford before wading: hands first along the soot-fans, then eyes along the trough lip, then weight on the sill-stone itself. The plaster was cold and gritty under the palm and gave nowhere. The trough's cracked bottom held nothing but grey grit and a curl of old tallow. The sill-stone sat level and solid; the stone block at the head of the room had no seam, no hinge, no iron under its lip. Nothing shifted, nothing clicked, nothing gave.

Brann stayed at the threshold with the lamp, watching Ari's hands rather than the walls. When Ari came back up the room he grunted, and set the flame down low over the two lines of prints at the sill. {{c1}}"Sweep goes straight through," he said. {{c1}}"That's the abbot's own broom, or whoever walks it. But look here." He put a finger near the second line without touching it: narrower prints, set close, crossing the sweep at an angle and stopping dead at the trough's edge. {{c1}}"These came in and didn't come out. Or they came out backward, walking their own track. Either way, this is the wrong man's road — the one the abbot trusted. He carried something down this chapel and set it in the trough, and the sweep's been laid over the top of it ever since." He straightened, and the lamp's flame leaned hard toward the dry trough and would not stand up. {{c1}}"Lamp's got a thumb of oil left in it. Whatever he carried, it's in that trough or under the block, and I want it in my hand before this goes out."
```

## Turn 73, trigger: I set my foot squarely on the red tile.

- Place: Ash Chapel; hit points: 55
- Hazard met: "triggers: sprung"; went off: H15; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 17 = 17 against 15. Success. / Fire Jet goes off: 5 damage, halved by the save. Ari takes 5 damage (55/60 hit points). / Applied state updates: 1 / New fact: A fire jet was trapped in the Ash Chapel's dry trough; burning the grit away exposed a flush plate with an iron ring...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H15", "how": "triggers", "character": "Ari"}}

The tile gave under Ari's boot with a soft grind, and the cracked trough answered it — a hiss like a kettle let off, then a jet of fire that punched up out of the trough's bottom and raked across the chapel at knee height. Ari took the edge of it; the heat slapped their legs and the air went white with smoke and tallow stink, and the jet died as suddenly as it had come, leaving a scorch across the soot-fan behind them and a ringing quiet.

Brann was already moving, lamp thrust out, and his free hand closed on Ari's shoulder to haul them clear of the trough's lip. {{c1}}"Down — get down," he said, though the fire was out. He crouched and swept the lamp along the blackened stone, and where the jet had burned the trough's grit away, a seam showed in the cracked bottom: a plate set flush, its edges eaten clean by the flame, with a small iron ring sunk into it.
```

## Turn 74, after: I catch my breath and ask Brann whether he is hurt.

- Place: Ash Chapel; hit points: 55
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann sat back on his heels and turned his hand over, palm up, so Ari could see it — no burn, just soot worked into the creases and a smear of grease from the lamp. {{c1}}"Stiff," he said. {{c1}}"Same as before. It'll keep." He flexed the fingers once and let the hand drop, and his eyes went back down to the plate in the trough's burned bottom, where the iron ring sat sunk in its socket.

He set the lamp on the sill-stone and worked two fingers into the ring. It came up a quarter inch and stopped, and something under the plate let go with a dry tick — a small sound, but Brann went still over it, head cocked, listening past the chapel walls. From the corridor behind them, faint and unhurried, came the grit-scrape again. It moved one step and stopped.

{{c1}}"Hold the light," Brann said. {{c1}}"If that's the sweep's keeper coming to lay his line, I'd rather he find us with the plate already open." He kept his grip on the ring and waited for Ari's hand on the lamp.
```

## Turn 75, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Ash Chapel; hit points: 55
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Ari got the pack up onto both shoulders and crossed to the chapel arch, where the corridor's cold came in low around their ankles and the lamp smoke hung. The grit-scrape did not come again. The quiet stretched long enough that the tallow stink thinned out and the only sound left was the drip somewhere below, counting to itself.

Brann stayed crouched over the trough with his hand on the ring. He looked back once at Ari standing in the arch — the way out at their back — and then down at the plate again, and something in his jaw set. {{c1}}"You're at the door," he said. "That's the wrong end of this. The ring's up, the pin's sprung, and whatever the wrong man set under this plate is still under it — and that lamp's got a thumb of oil and no more." He worked his fingers deeper into the socket and set his boots against the trough wall. {{c1}}"So take the light off me and hold it over the seam. I lift the plate, you look. If it's a key, we've got one of the seven. If it's a body, we've got our answer about the abbot's friend. Either way I'm not walking out of this chapel with it still shut."
```

## Turn 76, enter: Brann and I go on into the Tally Room, and stop at the entrance to look at it.

- Stored after it: H16 Closing Drawer, set off by pulling out the bottom drawer; dexterity, easy, minor
- Place: Ash Chapel; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: Under the Ash Chapel trough's flush plate lay a blackened iron box holding a single iron key with seven notches in it... / New fact: The Tally Room's eye-height shelf is empty and its dust swept clean in the same single line that runs through the res... / Brann remembers: The Ash Chapel plate hid an iron box with a seven-notched key and a note: 'The seventh lamp is the abbot's. The rest... / Brann remembers: The Tally Room off the Ash Chapel corridor has slanted shelves of split hazel tally-sticks; the eye-height shelf is e... / New place: Tally Room
- Story proposed: not applied: {"character":"npc","change":"healing","with":"rest","by":"Brann"}, because "Brann's wrenched shoulder is unchanged; no change to hit points."

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The plate came up with a wet suck of old air, and under it lay a shallow box of blackened iron, no bigger than a breviary, its lid stamped with the same flat hand on a bar as the seal Brann carried. Inside, on a bed of grey felt gone to powder, sat a single iron key — long, plain, its bit cut with seven shallow notches — and beside it a curl of vellum, the ink browned but legible: "The seventh lamp is the abbot's. The rest are mine. I have trusted the wrong man, and he has the count of them." Brann read it twice, then folded it and put it in his coat without a word, and dropped the key into Ari's hand. It was cold, and heavier than its size.

The scrape in the corridor came again, closer — one step, then a pause at the chapel arch itself. Brann took up the lamp and turned its flame down the corridor. Nothing stood in it. But the dust at the sill had changed: a third line of prints, wide and flat, crossed the other two and went on north, toward the Dormitory, and the grit-scrape had stopped where the prints began.

Brann shouldered past Ari into the corridor and stopped at a door Ari had not seen before — low, set in the north wall between two soot-fans, its boards painted with a faded grid of squares and counters. He put his shoulder to it and it gave. Beyond, the room was long and dry, its walls lined with slanted shelves like a merchant's counting-house, and on the shelves stood rows of tally-sticks — split hazel rods, each pair notched and matched. Most were bare. One shelf, at eye height, was empty, and the dust on it had been swept clean in a single line, the same line that ran everywhere else in the abbey. Brann stood in the doorway and looked down the length of it. {{c1}}"Tally Room," he said. "The abbot counted everything. Somebody's been counting too — and they started here."
```

## Turn 77, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Ash Chapel; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The Tally Room's shelves hold split hazel tally-sticks in matched pairs, each rod notched identically so neither half...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann crossed to the eye-height shelf and ran the lamp along it, slow, so the flame showed the wood bare from end to end. No dust, no ring where a stick had stood. Below it the lower shelves still carried their rows — split hazel, each rod paired with its twin, the notches cut deep and darkened with soot or age. He pulled one pair free and held them side by side under the light; the cuts matched groove for groove.

{{c1}}"Every stick down here's got its match," he said. "Two rods, one count, split so nobody could alter a tally without the other half showing it. That's how you keep an honest account." He slid them back into place and wiped his hand down his coat. {{c1}}"But the shelf the abbot would have kept nearest his eye is bare, and swept. Somebody didn't take the sticks. They took one half of every pair that mattered, and left the shelf looking used." He turned from the wall and looked back at the doorway where Ari stood. {{c1}}"Wrong man had the count of them, the note said. He didn't steal it. He's still keeping it somewhere."
```

## Turn 78, trigger: I pull out the bottom drawer and go through the papers in it.

- Place: Ash Chapel; hit points: 59
- Hazard met: "triggers: sprung"; went off: H16; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 18 = 18 against 10. Success. / Closing Drawer goes off: 1 damage, halved by the save. Ari takes 1 damage (59/60 hit points). / Applied state updates: 1 / Brann remembers: The Tally Room's bottom drawer held a bundle of clerk's accounts, each column initialled with the abbot's seal-mark,...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H16", "how": "triggers", "character": "Ari"}}

The drawer came out with a dry complaint of wood and slid free of the shelf — shallow, no more than a hand's depth, and lined with a fine grey fur of dust gone to powder. Inside lay a bundle of papers tied with a leather thong gone stiff as wire. Ari worked the knot loose and spread the sheets on the shelf under the lamp.

Most were accounts, in a neat clerk's hand: entries of grain and lamp oil and coin, each column totalled and initialled in the margin with a small pressed mark — the same flat bar and bar-hand as the seal Brann carried. The last pages were different. The hand had gone ragged, the letters crowding the rule. One line read: "The seventh lamp burns for the abbot alone. I am to keep no count of it." Beneath, in a different ink, pressed hard enough to score the vellum: "He is not the abbot's man. He counts what the abbot will not." The final sheet held only a column of seven tallies, six struck through and cancelled, the seventh left standing with a single notch.

Brann read over Ari's shoulder, and when he straightened his breath came out slow. {{c1}}"That's our answer, then," he said. {{c1}}"There was a keeper of the count, and he's the one who walked out through the arch with half the ledger in his coat. The abbot wrote it down before he died — the seventh tally is the abbot's own, and it's still open." He tapped the standing notch with a knuckle of the lamp-iron, then pulled his coat closed over the folded note he still carried. {{c1}}"We've got the key and we've got the count. Now we need the door the seventh tally opens, and we need it before the flame goes. Whatever that keeper was keeping, he kept it here — in this room, on this shelf, under our eyes." He turned the lamp down the length of the Tally Room, and the shadows of the tally-sticks stood up along the wall like a small crowd.
```

## Turn 79, after: I catch my breath and ask Brann whether he is hurt.

- Place: Ash Chapel; hit points: 59
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann set the lamp on the shelf and worked his shoulder in a slow circle, testing it. The wrenched joint gave a short, dry click, and he stopped at once.

{{c1}}"Holds," he said. {{c1}}"Same as it did on the plank. I'll know better when we've got the lamp out of this room and I can lie flat." He rolled the shoulder again, smaller this time, and left it alone. His coat was dark down one side where the cistern water had soaked in and not dried, and the soot on his jaw had been there since the Ash Chapel.

The lamp guttered low, the flame pulling down toward the last of the oil. Brann lifted it and walked the length of the Tally Room, slow, holding it close to the shelves so the light ran along the wood. At the far end the wall was bare stone — no door, no niche, just the slanted boards stopping short of the corner. He stood there a moment, then turned and came back, counting his own steps under his breath.
```

## Turn 80, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Ash Chapel; hit points: 59
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann crossed to the arch and stopped beside Ari, close enough that the lamp between them threw both their shadows back down the room. He looked at the pack, then at the corridor beyond, where the cold came in along the floor and the smoke from the dying flame pooled against the ceiling.

{{c1}}"Give me the key," he said, and held out his hand flat. When Ari set the seven-notched iron in it, he turned it over once in the light, then tucked it into the fold of his coat with the note. {{c1}}"Whatever's behind that door, it's the abbot's own, and the abbot didn't trust the man who kept his count. So we don't walk up to it bold. We go quiet, and we go last."

He took the lamp down from the shelf and stepped through the arch ahead of Ari. The flame leaned flat and then caught, and the corridor's dust lay in its single swept line, running north under the soot-fans toward the Dormitory. Somewhere past the bend, water dripped at a slow, even measure. Brann set off along the line, walking to keep the light off the walls, and did not look back to see whether Ari followed.
```

## Turn 81, enter: Brann and I go on into the Well Shaft, and stop at the entrance to look at it.

- Stored after it: H17 Breaking Winch, set off by turning the winch handle; strength, hard, serious
- Place: Ash Chapel; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The Well Shaft off the Tally Room corridor has a rope-grooved curb, a single worn beam across the pit to a ledge, and... / New fact: The Well Shaft's beam carries the abbey's swept line across the pit to a banded oak door whose lock-plate shows recen... / New place: Well Shaft

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The corridor bent north past the soot-fans and opened into a round chamber where the floor fell away into a shaft. A well-curb of dressed stone ringed the pit at waist height, its inner face grooved deep by old rope; below, the drop went down past the reach of the lamp into a black that smelled of wet lime and cold iron. A single beam bridged the shaft from the near lip to a ledge on the far side, its top worn smooth and slightly bowed, and along that beam ran the swept line — dust cleared in one narrow track, the same track as everywhere else in the abbey. On the far ledge, set into the wall, a low door of banded oak, its iron bands dark with rust but its lock-plate bright where something had lately turned in it.

Brann stopped at the threshold and held the lamp out over the pit. The flame bent toward the drop and steadied. {{c1}}"There," he said, and nodded across the beam at the door. {{c1}}"That's the seventh tally's door — the count runs to it and stops. Keeper walked this beam, not the corridor. That's why the sweep never crossed the Dormitory aisle." He looked at the bowed plank, then at the lamp in his other hand, where the oil had sunk to a shallow ring at the bottom of the glass. {{c1}}"Flame's got a few minutes in it. We cross now or we cross blind."
```

## Turn 82, quiet: I stand still by the entrance and listen for anyone else.

- Place: Ash Chapel; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

The chamber held nothing but the drip and the low hiss of the lamp. No boot on stone, no breath, no scrape of cloth along a wall. Down in the pit the water ticked at its slow measure, and the flame leaned toward the drop and stood back up.

Brann let the silence run its full length before he moved. He set the lamp on the curb, crouched, and put his ear near the beam's near end, listening along the wood as if it were a wire. Then he straightened and looked across at the banded door, where the bright lock-plate caught the last of the light.

{{c1}}"Nothing," he said. {{c1}}"If there's a man on that ledge, he's got no breath to spend. Door's been turned recently, though — iron doesn't shine like that on its own." He picked the lamp back up and held it out over the pit, watching the oil ring crawl.

The flame dipped once, twice, and guttered to a blue bead. Brann took one step onto the beam, testing it with his heel, and the wood gave a long, soft groan that ran down into the shaft and came back as nothing at all.
```

## Turn 83, trigger: I grip the winch handle and turn it.

- Place: Ash Chapel; hit points: 51
- Hazard met: "triggers: sprung"; went off: H17; story set: 0; refused: none
- Shown: Strength saving throw: d20 17 = 17 against 20. Failure. / Breaking Winch goes off: 9 damage. Ari takes 9 damage (51/60 hit points). / Applied state updates: 1 / Brann remembers: Ari turned the winch at the Well Shaft curb; the drum tore loose, the beam dropped into the pit with it, and the lamp... / New fact: The Well Shaft's beam and the bucket winch are gone, fallen into the pit; the crossing to the banded oak door is down. / New fact: The green-glass lamp from the Clock Vault's seventh post is broken and its oil is spent; Ari and Brann are in darkness.

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H17", "how": "triggers", "character": "Ari"}, "feature": null}

Ari's hand closed on the winch handle — an iron crank set into a drum at the near lip, its rope gone to rot long ago, the whole assembly bolted to a timber frame that had gone grey and soft with damp. The handle gave, then bit, and something inside the drum let go with a crack like a knuckle. The frame heeled over. The drum tore free of its bolts and came down across the pit mouth, and the beam went with it, both of them dropping into the shaft and striking the wall twice before the black swallowed the sound. Ari took the whole of it: the frame's edge across the hip, the crank's end against the shin, the loose drum rolling over one foot as it slid past. The lamp went off the curb, glass first, and its last oil flared on the stone and died. Dark, total, and the pit below ticking as before.

Brann's voice came from where the curb had been. {{c1}}"Hold still." A hand found Ari's shoulder, then the sleeve, then the wrist, and pulled, steady, back from the lip. He was breathing hard through his nose. {{c1}}"That was the winch for the bucket. There's no bucket. There's no beam now either." His grip shifted to Ari's arm and stayed there, and in the dark Ari could hear him turn his head, working out where the ledge and the banded door had been, and how far the gap now ran.
```

## Turn 84, after: I catch my breath and ask Brann whether he is hurt.

- Place: Ash Chapel; hit points: 51
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

Ari's question went out into the dark, and for a moment there was only Brann's breathing and the tick of water far down the shaft.

{{c1}}"Shoulder's holding," he said. His hand stayed on Ari's arm, and the grip was even. {{c1}}"Hip's going to stiffen by tonight. Nothing's bleeding." He shifted his weight on the stone, and the leather of his belt creaked. {{c1}}"What about you — your leg, from the Lamp Hall? And the chest, from the Clock Vault." He didn't wait for the answer. His free hand moved past Ari, feeling along the curb, and found the iron ring of the crank frame, still bolted where the drum had torn away. {{c1}}"Here. Sit on the curb a moment. The pit's at your back, not your feet."

The dark had a smell to it now — cold lime off the water, and under it the lamp's last burnt oil, sharp and thin. Brann crouched, and his voice came from lower, closer to the floor. {{c1}}"The abbot's note said the seventh lamp is his and the rest are the wrong man's. We lit the seventh and it put a hammer through me — well, through you. So the count the wrong man kept, it runs to that door across the pit. Seven notches on the key, seven posts in the vault, and the tally sticks all split in pairs so nobody could change a number alone." His hand found the key at Ari's belt and tapped it once, lightly, then found the folded note in his own coat and pressed it flat against his chest. {{c1}}"Key and note, both on us. That's the whole of what the abbot left."

He was quiet, working something out. Then: {{c1}}"The beam's in the pit. That door's across a gap wider than my arms. So either we find another way down to that ledge, or we find what the winch's rope used to run to." He stood, and his hand closed on Ari's shoulder, turning them both a little, so that Ari faced the room's dark mouth instead of the shaft. {{c1}}"Feel along the wall with me. Slow. The room's round — there's more to it than the curb and the pit."
```

## Turn 85, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Ash Chapel; hit points: 51
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The Well Shaft's round wall has a bricked-up opening set proud of the stonework, its mortar crumbling; cool air smell... / Brann remembers: The Well Shaft's round wall holds a bricked-up opening of proud stonework, its mortar crumbling; cool air smelling of...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

Brann's boots scraped along the round wall, then stopped. {{c1}}"There's a course of stonework here that's proud of the rest," he said, and the sound of his shoulder dragging along it carried across the dark. {{c1}}"Bricked up, by the feel. Mortar's crumbling at one edge — I can get my belt-knife in it." The knife came out of its sheath with a soft hiss, and iron bit into mortar somewhere low, near the floor.

He worked at it a while, breathing through his nose, the grit pattering down. Then the blade stopped. {{c1}}"Air's moving through it," he said. {{c1}}"Cool, and it smells of the cistern — wet stone and lamp oil. There's a gap behind this. A way down, maybe, or a way round." He knocked once with the flat of the knife, and the brickwork answered hollow.

{{c1}}"Hold the way out if you like," he said, and there was no edge on it. {{c1}}"I'll open this enough to see through. But if the sweep came through here, then whoever kept the count knew this room better than the abbot did — and I'd sooner know what's behind it before we trust our backs to it." The knife went back in, and he set to the mortar again, slower now, working the crumbs loose one at a time.
```

## Turn 86, enter: Brann and I go on into the Reliquary, and stop at the entrance to look at it.

- Stored after it: H18 Weighted Pedestal, set off by lifting the skull from its pedestal; dexterity, very_hard, deadly
- Place: Ash Chapel; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Behind the bricked-up opening in the Well Shaft wall, steps are cut in the shaft wall going down, narrow, with a gree... / New fact: The bricked-up opening in the Well Shaft's round wall is now broken through; behind it, steps are cut in the shaft wa...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

The mortar gave in a long, dry rasp, and a slab of brick tipped inward and fell somewhere below with a crack that came back up the shaft a half-beat later. Cold air pushed out through the gap, carrying wet stone and lamp oil, and under it something fainter — old candle grease, and the flat mineral smell of standing water in a shut room.

Brann put his eye to the hole and stayed there. {{c1}}"It's a way down," he said. {{c1}}"Steps cut in the shaft wall, going round. Narrow. There's light at the bottom — not daylight, greenish. Same as the lamps." He straightened and wiped his cheek with the back of his wrist, and the grit left a grey smear. {{c1}}"And there's a door down there. Banded, like the one across the pit. Standing open."

He gathered his coat and looked back the way they had come, toward the Tally Room corridor. {{c1}}"The reliquary's the other way, up past the Guard Post," he said. {{c1}}"But you've a mind to it, so we'll go. I'll not argue with a cleric over a dead man's silver." He stepped past Ari toward the corridor and stopped at the arch, one hand on the stone, waiting for the sound of Ari's boots behind him.
```

## Turn 87, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Ash Chapel; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

Ari uncorked the waterskin and drank; the water was flat and warm, and it tasted faintly of the iron of the abbey's pipes. Brann took the skin when it was offered, drank two swallows, and handed it back with a nod.

As Ari talked, Brann walked. He kept to the round wall, fingertips dragging the stone, feeling for the seam of mortar he had opened, and past it, and past the curb where the rope had worn its groove. He did not interrupt once. When Ari came to the abbot and how the man had run the place, Brann stopped at the bricked-up gap and set his hand flat on the wall beside it. {{c1}}"That's the whole trouble, then," he said. {{c1}}"A man who trusts nobody leaves the key with nobody. So the seventh tally's not a room he meant us to find. It's a room he meant to be the last one to know about." He turned his head toward the shaft, toward the ledge and the low banded oak door that the fallen beam had once reached. {{c1}}"And there's the other one now, down the steps. Banded oak, standing open. Two doors, one key. I'd sooner put the key in the lock it was cut for before I go poking through a door somebody left swinging." He lifted his hand off the wall and looked at Ari in the dark. {{c1}}"But you're the one carrying it. Say the word and we go down."
```

## Turn 88, trigger: I lift the skull from its pedestal and wrap it in my cloak.

- Place: Ash Chapel; hit points: 46
- Hazard met: "triggers: sprung"; went off: H18; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 15 = 15 against 25. Failure. / Weighted Pedestal goes off: 14 damage. Ari takes 14 damage (46/60 hit points). / Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H18", "how": "triggers", "character": "Ari"}, "feature": null}

The pedestal gave with a grind of stone on stone and dropped a finger's width into its socket. Something heavy shifted inside the base, and then the whole slab canted and the skull slid off and struck the flagstones with a sound like a dropped pot. The pedestal settled crooked, one corner sunk, and from beneath it came the flat clack of a counterweight swinging home.

Brann was already moving. {{c1}}"Down —" he got out, and then the pedestal's top plate snapped back and the thing it had been holding flung itself out of the base in a spray of grey dust. It caught Ari full in the side, a slab of dressed stone the size of a bread loaf, and drove the breath out of them. The stone skittered off into the dark and lay still. The pedestal did not move again; whatever spring had held it had spent itself in that one throw, and the socket in its base lay open and empty.

Brann reached Ari and hauled them upright by the shoulder-strap, his jaw set. {{c1}}"Nothing left in it now," he said, and knelt to turn the crooked slab over, looking for anything else that might be waiting under it. {{c1}}"But that's the abbot's manners for you. A room to keep his own head in, and a stone to break the back of anyone who touched it. Get your wind. Then we see what he thought was worth a trap."
```

## Turn 89, after: I catch my breath and ask Brann whether he is hurt.

- Place: Ash Chapel; hit points: 46
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

Brann stayed crouched over the sprung base, working the crooked slab back on its pivot with the toe of his boot. {{c1}}"Shoulder's fine," he said. "It's the ribs I'd ask about, and you're the one took the stone." He didn't look up while he said it. The base was a shallow box of dressed stone, and inside it the counterweight still hung on its pivot — a squat iron plumb, greased once and gone tacky, its chain running up into the pedestal's throat. Nothing else. No coffer, no second socket, no cloth. Just the weight and the dust it had shaken down, and, pressed into the grease on the plumb's flat face, the clean print of a thumb where someone had set it in place and left it.

He sat back on his heels and rubbed the grit off his jaw. {{c1}}"So the head was the trap, not the prize," he said. "Which means the abbot put his head where he could watch it, and the thing he was watching over is somewhere else in this room. Or under it." He stood, took up the skull where it had rolled against the wall, and turned it over in the grey light from the shaft. The bone was old and dry, the jaw wired shut with fine copper wire, and along the crown, where the seam of the skull ran, someone had cut a shallow groove and set into it a sliver of green glass, no longer than a fingernail, dull as a spent lamp. Brann held it out where Ari could see it. {{c1}}"That's not a man's head," he said. "That's a lamp that's been put out."
```

## Turn 90, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Ash Chapel; hit points: 46
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: A flagstone beside the skull's pedestal sits proud and rings hollow, and Brann has begun prying it up.

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

Brann didn't get up at once. He set the skull down on the crooked pedestal, glass sliver up, and went back to work on the base — not with his hands this time, but with the heel of his boot, stamping the floor plates around the pedestal's foot in a slow circuit. One of them answered: a hollow note, duller than the rest, just off the pedestal's shadow where the flagstone sat a hair proud of its neighbours.

{{c1}}"There," he said, and dropped to a knee over it. He scraped the seam with the flat of his belt-knife until a lip showed, then stood and worked the point of the blade under it. The stone lifted an inch and stuck. {{c1}}"Whatever the abbot kept, he kept it under his own head and let the head do the arguing for him. Lend me your weight on this — it's set to come up, it's just been sat on a long time." He looked over at Ari, then at the pack already on their shoulder, and something in his face settled. {{c1}}"You're standing. Good. Because we're not leaving this room with a hole in the floor and a lamp for a head and nothing to show. Down here, then — put your back into it, and mind the edge. I want to see what a man who trusted nobody thought was worth a stone to the ribs."
```

## Turn 91, enter: Brann and I go on into the Ice Store, and stop at the entrance to look at it.

- Stored after it: H19 Pit Trap, set off by stepping on the straw mat; dexterity, moderate, serious
- Place: Ash Chapel; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: Under the Ash Chapel flagstone beside the skull's pedestal is a cut slate marked with a chiselled arrow pointing nort... / Brann remembers: The Ash Chapel flagstone hid a slate arrow pointing north toward the Tally Room; its groove was swept clean, and Bran... / Brann toward Ari: friendly (steady companion)

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

The flagstone came up on the third pull, grating on its bed of grit, and tipped back against the pedestal's foot. Under it was no coffer and no second socket — only a shallow pit of packed rubble and, set into the rubble, a square of cut slate with a chiselled arrow pointing north, toward the Tally Room corridor. The arrow's groove was swept clean; the rest of the slate was furred with dust. Brann looked at it a long moment, then set the flagstone carefully back down over it and stood, brushing his knees.

{{c1}}"North," he said. "Same way the wide prints went. The abbot kept his head in here to argue with, and his counting in there." He took the skull off the pedestal, wrapped it in the cloth from his pack, and stowed it. At the corridor mouth he stopped and looked back once at the crooked slab, lying flat now and innocent in the grey shaft-light. {{c1}}"That arrow's not for us," he said. "It's for whoever he meant to follow it. Which means he expected someone to get this far and live." He turned and went north without waiting, his boots loud on the flagstones, the swept line running ahead of them both toward the Tally Room door.
```

## Turn 92, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Ash Chapel; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The Tally Room's low drawer held a bundle of clerk's accounts initialled with the abbot's seal-mark, and a sheet in a...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

The Tally Room smelled of dry rot and old wood-dust, the air so still that Brann's lamp-flame stood straight as a nail. Slanted shelves climbed the walls in rows, each groove packed with split hazel rods standing on end — hundreds of them, paired, each pair notched along its length in matching cuts so that neither half could be altered without the other showing it. The one shelf at eye height was bare, its wood paler than the rest, and the sweep-line ran along it end to end, dust pushed into a clean furrow at the back edge.

Brann walked the room's length with the lamp low, reading the shelves the way he'd read a road. {{c1}}"It's a count-house," he said. {{c1}}"Every stick has a twin. You break one, the other still says what was owed. That's a man who didn't trust his own clerks to keep honest books." He stopped at the empty shelf and held the light so the bare wood showed. {{c1}}"But the eye-height row is picked clean. Not fallen, not rotted — taken, all of it, and the dust swept after. Whoever did it wanted the top row gone and wanted it to look tidy." He crouched at the room's far end where a low drawer stood open a hand's width, and drew out a bundle of clerk's accounts, each column initialled with the same seal-mark. Under them, a single sheet in a ragged hand: 'The seventh lamp burns for the abbot alone. I am to keep no count of it.' Beneath, in different ink, scored hard: 'He is not the abbot.'

Brann folded the sheet and held it out to Ari without a word, then looked north, where the corridor ran on toward the Well Shaft door and the swept line led straight to it. {{c1}}"So the counting's been gone through already," he said, {{c1}}"and the man who did it left us a note to argue with. North is where the seventh lamp lives. I'd like to see it before whoever took the top shelf comes back for the rest."
```

## Turn 93, trigger: I step onto the straw mat, and feel it give under me.

- Place: Ash Chapel; hit points: 53
- Hazard met: "triggers: sprung"; went off: H19; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 2 = 2 against 15. Failure. / Pit Trap goes off: 7 damage. Ari takes 7 damage (53/60 hit points). / Applied state updates: 1 / Brann remembers: Ari stepped onto the straw mat in the Tally Room and fell through a square pit trap, brick-walled, straw at the botto... / New fact: A square, brick-walled pit trap lies under a straw mat in the Tally Room, its floor of old straw over stone.
- Story proposed: not applied: {"character":"player","change":"damage","severity":"serious","by":"Pit Trap"}, because "Ari stepped onto the straw mat and fell through the pit trap's cover; the engine already resolved the save and applied the harm."

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H19", "how": "triggers", "character": "Ari"}, "feature": null}

Straw whispered and sank, and the floor beneath it dropped half a finger's width, soft as a held breath. Then the mat folded and Ari went down through a square of black, and the pit's walls were brick all the way, close enough to scrape both shoulders on the way. The bottom met Ari hard — old straw over stone, a jar up through the heels and spine that left the air punched out flat. Above, the square of grey daylight shrank to a rectangle, and Brann's shape filled it, lamp held out over the drop.

He didn't shout. He set the lamp down on the rim, lay flat on his belly on the straw's edge, and looked down a long moment at the state of Ari on the floor. {{c1}}"Nothing broken by the sound of it," he said. {{c1}}"That's one. Now here's the other: I told you the seventh lamp lives north, and I meant to see it before the man who stripped that top shelf comes back for the rest of his count. That's still what I'm after — the seventh lamp, and whoever's been keeping it lit." He reached down with the lamp cord, letting the iron ring swing just above Ari's reach. {{c1}}"Take it and I'll haul. Or tell me what's down there with you and I'll come down the same way, because I'm not leaving this pit with you in it and a lamp burning somewhere north of us."
```

## Turn 94, after: I catch my breath and ask Brann whether he is hurt.

- Place: Ash Chapel; hit points: 53
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: A hollow knock, like a door set down in its frame, sounded from the north side of the Well Shaft while Ari was in the...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

Brann's answer came down the shaft with a grunt behind it, the cord going slack and then taut as he shifted his weight on the rim. {{c1}}"Shoulder's still talking to me," he said. {{c1}}"Took a bad angle hauling you off that plank in the cistern. It holds. It'll hold better once we're both out of this hole and I'm not lying on it." The lamp cord swung out over the drop, the iron ring turning slowly, catching the light on one edge and losing it on the next.

Far below and to the north, past the brick, something knocked — once, hollow, like a door set down in its frame. Brann went quiet above the pit, and his shadow on the rim stopped moving. {{c1}}"That's the seventh lamp's side of the house," he said, low. {{c1}}"Or the man who keeps it. Either way, take the ring." The cord dropped another foot, and the straw under Ari shifted with the draught from the shaft, dry stems ticking against the stone.
```

## Turn 95, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Well Shaft; hit points: 53
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Now at: Well Shaft

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

The cord came up hand over hand, and the iron ring knocked against the brick twice before it cleared the rim. Ari's pack caught on the pit's lip as they hauled out; Brann got a fist in the strap and dragged it over, then sat back on his heels and worked his shoulder in a slow circle, testing it, his mouth flat.

Below and north, the knock did not come again. Brann pushed himself up, took the lamp from the rim, and stood listening with his head turned toward the Well Shaft door. The flame leaned, then straightened. {{c1}}"Door's shut," he said at last, and nodded at the straw mat they'd both come through. {{c1}}"Whoever set that didn't want company coming up behind him. Which means he's ahead of us, and he's had the whole morning's start." He picked up the lamp and stepped past Ari into the corridor, boots grinding on the swept line north.

The Tally Room door stood open where they'd left it. Beyond it the corridor ran on, and past that the Well Shaft's round wall, and on the wall the banded oak door they'd seen from the ledge — shut, and the worn beam that had once bridged the pit lying somewhere in the dark below. Brann stopped at the shaft's curb, held the lamp out over the drop, and looked across at the ledge and the door for a long moment without speaking.
```

## Turn 96, enter: Brann and I go on into the Abbot's Study, and stop at the entrance to look at it.

- Stored after it: H20 Poisoned Seal, set off by breaking the wax seal on the letter; constitution, hard, deadly
- Place: Abbot's Study; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: In the Abbot's Study the desk is toppled and the shelves swept empty in one pass; a loose floor stone near the desk's... / New place: Abbot's Study / Now at: Abbot's Study

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The corridor past the Well Shaft narrowed, then opened where a lintel stone had fallen and been propped upright against the wall. Beyond it was a study: a writing desk toppled on its side, its legs snapped at the joints, and a chair on its back with one arm still attached. A reed mat lay rolled and tied near the door, the only thing in the room left neat. Shelves on the far wall had been swept empty in one pass, and a single book lay open on the floor, spine cracked, its pages fanned and trodden. The air smelled of cold soot and something sweeter underneath, like wax long burned.

Brann stepped in first and stopped just past the threshold, lamp held at his hip, and turned a slow half-circle to take the room in. His eyes went to the empty shelves, then to the desk on its side, then to a square of darker stone in the floor near the desk's foot. {{c1}}"Seventh lamp," he said, and pointed the lamp's rim toward the north wall, where a doorway no wider than a man's shoulders showed a stair going down. {{c1}}"That's the side the knock came from. And that"—he nodded at the empty shelves—"is where a man kept his count before somebody took it off him." He crossed to the fallen desk and set the lamp on its side panel, then crouched and put two fingers on the dark square in the floor. The stone shifted under the touch. {{c1}}"Loose. Fresh dust in the seam." He looked up at Ari, and his jaw worked once before he said, {{c1}}"Your call. I want that lamp, and I want the man who's been feeding it. But I'd rather know what's under this floor before I put my back to it."
```

## Turn 97, quiet: Before I touch anything, I search the room carefully for traps.

- Place: Abbot's Study; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Wisdom (Perception) check: d20 4 = 4 against 15. Failure.

```text
decision: {"check": {"kind": "skill", "ability": "wisdom", "skill": "perception", "difficulty": "moderate", "reason": "Searching the room for hidden traps is uncertain and missing one would matter."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F3", "how": "searches", "character": "Ari"}}

Ari went over the study the way a pilgrim tests a ford before wading: along the shelves' underside, where a spring might sit, then the fallen desk's joints, then the seam of the dark stone itself. The reed mat by the door was tied and clean, and when Ari lifted it aside the floor beneath was bare boards, no pins, no wire. The book on the floor was only a book, its pages trodden to pulp. The north doorway showed a stair going down, and the first three steps were dry stone, nothing strung across them.

Brann stayed crouched at the loose stone, watching Ari work rather than the room. When Ari finished, he sat back on his heels. {{c1}}"Nothing, then," he said. {{c1}}"So it's under this stone or it's down that stair, and I've got the lamp." He set his boot against the stone's edge, not lifting it yet. From the north stair came a draught, faint and steady, carrying the same cold soot smell as the room, and under it, very thin, the sound of water moving somewhere below.
```

## Turn 98, trigger: I break the wax seal and unfold the letter.

- Place: Abbot's Study; hit points: 53
- Hazard met: "triggers: sprung"; went off: H20; story set: 0; refused: none
- Shown: Constitution saving throw: d20 10 = 10 against 20. Failure. / Poisoned Seal goes off: 7 damage. Ari takes 7 damage (53/60 hit points). / Applied state updates: 1 / Brann remembers: The Abbot's Study held a wax seal on a folded letter; when Ari broke the seal, a fine bitter powder went up and Ari w... / New fact: The wax-sealed letter in the Abbot's Study was dusted with a bitter powder that poisoned Ari when the seal was broken...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H20", "how": "triggers", "character": "Ari"}, "feature": null}

The wax cracked along its edge and the seal came away in Ari's fingers, worn smooth, its handle a little fist. Under it the vellum was folded twice and pressed flat, and when Ari opened it the crease split and a puff of something fine and bitter went up into the lamp's glow — dust, or powder, and it caught in the throat and burned going down. The room tilted. The lamp on the desk panel flared wide, then narrow. Ari's knees met the boards, and the letter slid from their hand and lay open, its writing sliding too, the lines running like water down a wall.

Brann was up before the paper settled. He had Ari by the collar and the arm, hauling them off the floor and back toward the doorway, boots skidding on the loose stone. {{c1}}"Breathe," he said, low and hard, and put his back to the north stair so nothing could come at them from behind while he held Ari upright. The lamp guttered where it sat, throwing both their shadows huge across the empty shelves. On the floor the letter lay face up, and in the shaken light one line was still legible where the rest had bled: a tally, in a clerk's neat hand, of seven lamps and one that was not counted with the others.

Brann's grip didn't loosen. He looked from Ari's face to the stair and back, and his voice came out flatter than before. {{c1}}"Whatever that was, it was meant for the man who opened the box, not the man who broke it." He shifted his weight, keeping himself between Ari and the dark doorway. {{c1}}"Can you stand on your own?"
```

## Turn 99, after: I catch my breath and ask Brann whether he is hurt.

- Place: Abbot's Study; hit points: 53
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

Ari got a knee under themselves and the room stopped sliding. The bitter taste stayed at the back of the throat, and the lamp's flame steadied to a small yellow point. Brann let go of the collar but kept a hand flat on Ari's shoulder blade, and when he answered he answered the question that had been asked, not the one about standing.

{{c1}}"Shoulder's wrenched from the cistern plank, and it holds," he said. {{c1}}"That powder's the only thing in this room that's hurt either of us." He looked down at the letter on the boards, then at the loose stone under his boot, and his mouth went tight. {{c1}}"We're done in here. Stair's the way the knock came, and I'm not carrying you down it blind with your legs still soft. Back to the corridor, get you sitting, get water into you. That seventh lamp's waited years. It'll wait an hour."

He didn't wait for agreement. He hooked an arm under Ari's and steered them out through the doorway, past the rolled reed mat, into the corridor where the draught came cold along the floor. Behind them the lamp stayed on the desk panel, burning low.
```

## Turn 100, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Abbot's Study; hit points: 53
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari shouldered their pack and waited at the corridor mouth for Brann rather than being carried, and drank the warm fl... / New fact: The corridor outside the Abbot's Study has a window slit whose wall has crumbled into a bench of tumbled blocks.

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

Ari got the pack up onto both shoulders and stood in the corridor's mouth, and the cold draught came along the floor and found the damp places on their scorched legs. Brann came out behind them, ducking under the lintel, and pulled the study door shut with his boot heel so the lamp glow went away and the corridor was only grey.

{{c1}}"Sit," he said, and pointed at the low sill of a window slit a few paces down, where the corridor wall had crumbled into a bench of tumbled blocks. He set his own pack against the wall and worked at the strap of his waterskin; when it came loose he held it toward Ari and stood over them, facing back the way they had come, his weight on the balls of his feet. The water was flat and warm and tasted of the skin.

Down at the far end of the corridor something shifted — not a step, more like a door easing on a hinge — and then the sound of water moving below rose a little, as if a channel somewhere had been opened wider.
```

## Turn 101, enter: Brann and I go on into the Tool Loft, and stop at the entrance to look at it.

- Stored after it: H21 Snare Line, set off by crossing the cord stretched over the floor; dexterity, easy, minor
- Place: Abbot's Study; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

The corridor ran north past the study and bent where a second lintel had come down; beyond it the floor stopped being flagstones and became boards, and the boards were all that was left of a loft floor. Half of it had gone into the dark. What remained was a shelf of planks along the west wall, wide enough for one person, and it ended at a banded door set into the stone at the far end. Below the broken edge, water knocked against something hollow, slow and regular, and the draught coming up through the gap smelled of wet lime and lamp oil.

Brann put a hand on the door frame and leaned out over the edge of the boards, looking down. His jaw worked once. {{c1}}"That's a drop onto stone, not water," he said. {{c1}}"Planks are ash. Ash goes soft when it's wet, and these are wet." He set his boot on the first board and pressed, and it gave a little, then held. He did not step out onto it. His eyes went along the shelf to the banded door and stayed there — the banding was iron, and where the iron met the wood someone had cut a shallow notch, the kind a bar or a latch sits in. The notch was empty.

He turned his head just enough to speak to Ari without taking his eyes off the door. {{c1}}"Whatever that latch was, it's gone. Door's been opened from this side and shut behind them."
```

## Turn 102, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Abbot's Study; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

Ari drank, and the water went down flat and warm, tasting of the abbey's old iron pipes. Brann took the skin back, thumbed the stopper in, and stayed where he was at the broken edge, one hand on the door frame.

{{c1}}"There were thirty of them, once," he said, not looking round. {{c1}}"Not monks. Lay brothers, oblates, the sort that haul and cook and copy. They ate in that long low room off the Scriptorium and they slept in the Dormitory, two rows of beds, and they kept the lamps lit in shifts so the Cistern never went dark. My grandmother's cousin came here one winter for the meal and the roof." He shifted his boot along the plank-edge, testing, and the board gave and held again. {{c1}}"Then the abbot stopped trusting the count, and the count stopped trusting him, and the ones in the middle got tired of being the rope in that pull. They left. All of them. That's what a place like this is — the ones who walked out took the bell and the plate and the oil with them, and the ones who stayed are still down there somewhere in the wet."

He straightened and pointed his chin at the banded door across the shelf. {{c1}}"Which means whoever cut that notch and shut it behind them wasn't a stranger. They knew the loft. They knew the latch. Get across to that door, Ari, and we'll see whose hand's been holding it."
```

## Turn 103, trigger: I kneel by the cord of the Snare Line and carefully disarm it.

- Place: Abbot's Study; hit points: 60
- Hazard met: "disarms: unchanged"; went off: ; story set: 0; refused: none
- Shown: Dexterity (Sleight of Hand) check: d20 8 = 8 against 10. Failure. / Applied state updates: 1

```text
decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "sleight of hand", "difficulty": "moderate", "reason": "Carefully disarming a found snare requires steady hands and precision."}, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H21", "how": "disarms", "character": "Ari"}, "feature": null}

Ari knelt and set to the cord where it met the floor, working the knot that held the trigger. The fibre was old, swollen with damp, and it would not give; the loop cinched tighter under the pull and the cord sang a thin note against the peg, then settled back into its tension, still strung, still waiting. Brann did not move to help. He watched the cord, then the wall behind it, then the boards under Ari's knees, and said nothing about the noise.

{{c1}}"Leave it," he said at last, quiet. {{c1}}"It's strung between two pegs and neither one's the trigger. Whoever set it knew this floor. Step over it, and step where the boards are still nailed." He walked his own eyes along the shelf, marking the boards that did not shift under his weight, and stopped at the banded door again. The plank nearest the door had a dark stain on it, long dried, and the banding above it carried a shallow scrape where something had been dragged through.

The water knocked below the broken edge, slow and regular, and somewhere past the door the sound of it rose a little, as though the channel had been opened wider.
```

## Turn 104, after: I catch my breath and ask Brann whether he is hurt.

- Place: Abbot's Study; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: On the Tool Loft shelf, the plank nearest the banded door carries a long-dried dark stain, smeared in one direction a...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

Brann rolled his shoulder, slow, testing it the way he'd test a plank. The joint moved with a dry catch in it, and he let his arm fall again without a sound.

{{c1}}"Stiff," he said. "Not broken. I've carried worse loads than you up worse stairs." He took the waterskin off his belt, drank, and passed it back. His eyes went past Ari down the shelf, to where the plank nearest the far door lay under its long-dried stain — dark, tacky-looking even at this distance, and smeared in one direction, as though something heavy had been hauled across it and never brought back. Above the stain the iron banding carried a matching scrape.

{{c1}}"You asked me about the abbey as it was," he said. "Here's a piece of it as it is." He nodded at the stain. "That's not lamp oil, and it's not water. Somebody bled on that board and somebody dragged them through. The latch was cut from this side. The door shut behind them." He looked at Ari then, flat and steady. "So we know two things. They went through, and they didn't walk."
```

## Turn 105, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Abbot's Study; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

Ari got the pack up onto both shoulders and stood in the corridor's mouth, and the cold draught came along the floor and found the damp places on their scorched legs. Brann did not follow at once. He crossed to the plank with the long stain on it, crouched, and put two fingers flat against the dark smear, then lifted them and rubbed them against his thumb, slow, as if he were reading a page.

{{c1}}"Dry through," he said. "Old. Years, not days." He stood, wiped his fingers on his thigh, and looked down the shelf to where the far door sat shut in its iron bands, the scrape above it catching what little light there was. "That's the hand I want, Ari. Not the lamp, not the key — whoever dragged a body across this board and pulled the door to behind it. Somebody in this house knew the loft and knew the latch, and they're the one who can tell us what the abbot counted wrong."

He came back along the nailed boards, stepping over the strung cord without looking at it, and stopped beside Ari with his pack already on his shoulder. The water knocked below, steady, and past the shut door the sound of it ran a little louder, as though the channel beyond had been opened wider than the one they stood on.
```

## Turn 106, enter: Brann and I go on into the Font Chamber, and stop at the entrance to look at it.

- Stored after it: H22 Scalding Font, set off by lifting the lid of the font; dexterity, moderate, serious
- Place: Font Chamber; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The Font Chamber beyond the Abbot's Study is round, with a dry basin floor and an octagonal font carved with drowned... / New place: Font Chamber / Now at: Font Chamber

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

Beyond the loft's far door the shelf gave way to a short stone landing, and the passage narrowed until Brann had to turn his shoulders to pass. It opened into a round room where the air was colder and carried a mineral tang, like water held long over limestone. The floor was a shallow basin of grey stone, and at its center stood a font on a square plinth — octagonal, waist-high, its rim carved with a band of drowned faces, mouths open, water worn into every groove. The basin around it was dry, but a dark ring circled the font's base on the stone, the mark of something that had held water once and lost it.

Brann stopped just inside the arch and set his pack down without a sound. His eyes went first to the font, then to the walls — and the walls were wrong. Above the level of a man's chest, the stone was covered in a single continuous carving, hundreds of small figures pressed shoulder to shoulder, all of them facing the font, all of them with their hands raised flat in the same gesture the seal's face showed. None of them had eyes. The carving ran unbroken around the room, and where it met the arch behind them it stopped as though the masons had run out of wall.

{{c1}}"That's a lot of people watching one bowl," Brann said. He walked the rim of the basin, testing each step, and crouched at the far side where the carved band dipped low. {{c1}}"Here. The faces stop and there's a gap in the stone — a panel, or a door that's been filled." He ran his thumb along the seam. {{c1}}"Cold. Colder than the rest. There's air moving behind it."
```

## Turn 107, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Font Chamber; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Brann judged the Font Chamber a trap of a room: the eyeless carved figures all raise their hands flat toward the font...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann stayed crouched at the low gap, one thumb still pressed in the seam, and answered without turning around. {{c1}}"I make it a trap of a room, is what I make it," he said. "Every face on that wall's got its hands up the way a man does when he's told to stand still and wait for the knife. Whoever carved this wanted to look at the bowl and be watched while they did it. That's not worship. That's a counting-house with better stone."

He stood and rapped the panel with two knuckles, and the sound came back hollow and low, like a knuckle on a barrel. The cold off the seam reached Ari's scorched shins before the rest of the room did. {{c1}}"There's a room behind this," Brann said. "Air moves through it, so it's not sealed. And the seam's been worked — smooth on one side, rough on the other, like somebody's had this panel in and out more than once." He looked back at the font, at the dry ring around its base, then at the eyeless figures ringing the wall, all of them facing the bowl. {{c1}}"The abbot trusted one man," he said. "Maybe he kept the one thing worth trusting behind a wall only he knew how to shift. Give me a hand on this edge and we'll find out what's colder than the rest of this house."
```

## Turn 108, trigger: I wedge the valve of the Scalding Font shut so it cannot fire.

- Place: Font Chamber; hit points: 56
- Hazard met: "disarms: sprung"; went off: H22; story set: 0; refused: none
- Shown: Dexterity (Sleight of Hand) check: d20 1 = 1 against 15. Failure. / Dexterity saving throw: d20 16 = 16 against 15. Success. / Scalding Font goes off: 4 damage, halved by the save. Ari takes 4 damage (56/60 hit points). / Applied state updates: 1 / New fact: The Scalding Font's brass valve in the font's plinth fired a sheet of scalding water across the Font Chamber floor wh...

```text
decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "sleight of hand", "difficulty": "moderate", "reason": "Jamming the valve so it holds under pressure is fiddly work with an uncertain outcome."}, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H22", "how": "disarms", "character": "Ari"}}

Ari's fingers found the valve at the font's base — a brass wheel the size of a fist, green with verdigris, set into the plinth below the drowned faces. It turned a quarter before it caught. The stone under the basin shuddered once, and a seam in the floor split wide along the font's dark ring. Scalding water came up through it, not a jet but a spreading sheet, hissing across the grey floor and throwing steam that stank of lime and old iron. Ari wrenched sideways off the vent as it opened, and the sheet caught their legs below the knee before they cleared it. The burn bit, then dulled. The valve spun loose in Ari's hand and the water stopped as suddenly as it had come, draining back through the seam in a long gurgle.

Brann had Ari by the collar and halfway to the arch before the last of the steam thinned. He held on a moment longer than he needed to, then let go and looked at the wet shine on the floor, at the font's plinth where Ari's fingerprints had burned clean through the verdigris. {{c1}}"That's the room telling us it doesn't want company," he said. He pulled the strap of his pack tighter and looked past the basin to the low gap in the carved band, where the cold still leaked through the seam. {{c1}}"Which means whatever's behind that panel, the abbot didn't want us near it either — and somebody who knew this house better than the abbot did still got in. The man who dragged a body across the loft board and pulled the far door shut behind him knew the latch. He knew the loft. He knew this font would fire. I want him, Ari, before the seventh lamp burns down. Give me a hand on this panel and let's see what he was after."
```

## Turn 109, after: I catch my breath and ask Brann whether he is hurt.

- Place: Font Chamber; hit points: 56
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann straightened, rolled the shoulder Ari had asked about — slow, testing it the way he'd test a plank before trusting his weight to it — and let the arm hang. The wet floor ticked and settled behind them, steam thinning to a grey breath that curled along the carved band.

{{c1}}"It holds," he said. "It's been holding since the Cistern. You're the one's been cooked twice in one morning." He looked down at Ari's shins, at the red gone dull where the water had crossed them, and his mouth went flat. He unslung the pack, set it on the dry rim of the basin, and dug out a folded square of grey cloth, stiff with old wax. {{c1}}"Sit. That's from the Alms Room chest, meant for wrapping candles, but it'll do for legs." He crouched and laid it across his knee, waiting, and the cold off the panel kept working at the room from behind him.
```

## Turn 110, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Font Chamber; hit points: 56
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The waxed cloth stayed folded on Brann's knee. He looked at the pack riding high on Ari's shoulders, then at the corridor mouth where the draught ran, and after a moment he folded the cloth back into a square and stowed it without a word. The note came out of his coat instead — the vellum from the iron box, soft at the creases from being carried against him. He read it again in the grey light, lips moving on the last line, then tucked it away.

He shouldered his own pack and took the corridor first, one hand trailing the wall, boots deliberate on the wet flags. Past the study the draught strengthened and smelled of the flooded vault below — cold stone and lamp oil and something older under it. At the study's far wall he stopped and crouched, and the loose stone Ari had left proud of the floor was sitting proud again, a hair's width off its old scrape. Brann set his boot against it and it rocked, and under it the hollow answered, deeper than a floor should, and the draught came up through the gap and stirred the dust in a slow ring.

{{c1}}"Somebody's been down here since," he said, quiet. {{c1}}"Or never left." He stayed crouched over the stone, listening, and the abbey gave him nothing back but the water ticking somewhere far below.
```

## Turn 111, enter: Brann and I go on into the Record Vault, and stop at the entrance to look at it.

- Stored after it: H23 Drop Gate, set off by walking under the iron gate; dexterity, hard, deadly
- Place: Font Chamber; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The Record Vault's lectern holds a ring of dust where a round object rested and was taken, and the pigeonhole at knee... / New place: Record Vault

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The Record Vault opened off the study's south wall where the draught had been strongest, and the cold came out of it like breath from a cellar. Shelves climbed both walls to a stone ceiling, most of them bare, their brackets furred with grey mould. A single lectern stood at the room's center, its slanted top bare except for a ring of dust where something round had rested and been taken. Along the base of the far shelf ran a row of shallow pigeonholes, and one of them, at knee height, had been swept clean — no dust, no cobweb, the wood pale where a hand had gone in and out.

Brann stopped just inside the threshold and let the dark settle around them. He looked at the swept pigeonhole, then at the bare ring on the lectern, then back the way they had come, and his jaw worked once before he spoke.

{{c1}}"The one who dragged a body across the loft board and shut the door behind him," he said. "He knew the loft, he knew the latch, he knew the font would fire — and he knew this shelf. He's been here, Ari, and he's been here lately. Whatever he came for, he took it out of that hole and left the dust on the rest." He crossed to the pigeonhole and crouched, not touching it. "The seventh lamp's got oil enough for the morning. I mean to have a name before it's out."
```

## Turn 112, quiet: I stand still by the entrance and listen for anyone else.

- Place: Font Chamber; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: A draught runs down the Record Vault's far wall and pulls toward the shelves, carrying a thin sweetness like a just-e... / Brann remembers: In the Record Vault, a draught runs down the far wall toward the shelves and carries a thin lamp-smell; Brann rubbed...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Ari held the threshold and let the vault speak. Nothing came back but the slow tick of water somewhere below and, once, a soft knock from the study behind them — the loose stone settling back onto its scrape. The air moved the wrong way for a sealed room, drawn past Ari's cheek toward the shelves rather than out the door, and carried a thin sweetness under the mould, like a lamp just put out.

Brann stayed crouched at the pigeonhole, weight forward, and did not turn his head. His breath had gone shallow and slow the way it did on the road when he was counting a treeline for men who did not want to be counted. After a while he reached past the swept hole without touching it and laid two fingers flat on the shelf above, then drew them back and rubbed them together — fine grey dust, dry, no grit in it.

{{c1}}"Draught's coming down the wall," he said, barely above a breath. {{c1}}"There's a gap behind this shelf. Something's open back there and it's pulling air." He straightened slowly, pack creaking, and looked at Ari across the lectern's bare ring. {{c1}}"So. Do we shift the shelf, or do we go out the way we came and let whoever it is hear us doing it?"
```

## Turn 113, trigger: I jam the chain of the Drop Gate with my mace so it cannot fall.

- Place: Font Chamber; hit points: 60
- Hazard met: "disarms: unchanged"; went off: ; story set: 0; refused: none
- Shown: Dexterity (Sleight of Hand) check: d20 19 = 19 against 20. Failure. / Applied state updates: 1 / Brann remembers: Ari jammed the Drop Gate's chain with their mace, wedged between two links and the stone jamb; the chain rang once an... / New fact: The Drop Gate's chain is jammed with Ari's mace, wedged between two links and the stone jamb; the gate cannot fall un...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H23", "how": "disarms", "character": "Ari"}}

The mace came off Ari's belt and went into the gate's ironwork low, where the chain fed through the guide ring above the threshold. The head wedged between two links and the stone jamb, and the links drew up hard against it with a sound like a struck bell — once, short, and then the chain settled and did not pay out. Above, the portcullis hung on its ratchet, teeth down, and the mace held the slack so it could not run.

Brann came back along the wall at a half-crouch, boots quiet on the wet flags, and looked at the wedged head, then up the shaft of the gate, then at the ceiling slot the chain disappeared into. He put his weight on the chain once, testing, and the mace did not shift.

{{c1}}"That'll hold it," he said. {{c1}}"Long as nobody pulls the release from the other side." He stepped back out from under the teeth and looked down the corridor the way they had come, where the draught still ran past them toward the shelves. {{c1}}"Which means if he's up there, he's heard it."
```

## Turn 114, after: I catch my breath and ask Brann whether he is hurt.

- Place: Font Chamber; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann worked the shoulder again, arm across his chest, and this time it went further before it stopped. He let it drop.

{{c1}}"Stiff," he said. {{c1}}"Hauling you out of that water put a knot in it the size of a fist. It'll carry a pack and it'll carry a spear. Ask me again tomorrow." He flexed the hand twice, watching it, then let it hang.

He crossed to the lectern and put his palm flat on the bare ring of dust, over the circle where something round had sat. The draught lifted the fine grey film off the wood and carried it past his knuckles toward the shelves.

{{c1}}"The abbot kept his count in here," he said. {{c1}}"Every stick in the Tally Room, every entry in the ledger — that was him. But whoever swept that hole knew this vault better than the abbot did. Knew which shelf, knew how deep, knew not to leave a mark. So either the abbot told him, or he was in this room more nights than the abbot was." He took his hand back and rubbed the dust off on his thigh. {{c1}}"A servant. A clerk. Someone who fed the lamps and knew which one was the abbot's and which ones weren't. The note says the seventh lamp is the abbot's and the rest are his. That's a man who counted lamps for a living." He looked at the shelf and the gap behind it. {{c1}}"And he's still in this house. I want his name before that lamp goes out, Ari. Not his trail. His name."
```

## Turn 115, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Font Chamber; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Ari's pack went up onto both shoulders and they took the vault's mouth, standing in the draught where it ran cold across the floor and found the scorched places on their legs. The lamp-smell was strongest there, thin and sweet, and it moved past them out into the study instead of following the wall.

Brann watched a moment, then bent to the shelf's lower edge and put his boot against the frame. The shelving gave a finger's width and stopped, wedged on something behind. He set his shoulder to it and shoved, and the whole case shifted with a long scrape of iron on stone, dust dropping from its top board in a grey curtain. Behind it the wall opened in a low black seam, chest-high, no wider than a man's shoulders, and the draught came out of it steady and warm, carrying that same extinguished-lamp smell, stronger now.

He straightened, breathing through his nose, and looked at the gap. {{c1}}"That's a passage," he said. {{c1}}"Not a cupboard. Warm air out of it means somebody's been burning something in there." He glanced back at Ari in the doorway. {{c1}}"You want to go first, or shall I?"
```

## Turn 116, enter: Brann and I go on into the Sacristy, and stop at the entrance to look at it.

- Stored after it: H24 Spring Spike, set off by opening the vestment press; dexterity, easy, serious
- Place: Sacristy; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The Sacristy behind the Record Vault shelving holds dozens of small clay lamps on hacked wall bays, all cold and dry,... / Brann remembers: The Sacristy behind the Record Vault shelving is warm and smells of spent lamp oil; its bays hold dozens of cold clay... / New place: Sacristy / Now at: Sacristy

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

The seam took Brann's shoulders with an inch to spare on either side, and the scrape of his leathers against the stone went on longer than the light could follow. Ari came through behind him into a low, narrow room, and the warmth in the air was the first thing — thick, close, with the lamp-smell soaked into the very walls so that it seemed to come from the stone itself.

Shelves ran along both sides, but not the tidy counting-shelves of the Tally Room. These were hacked out of the wall in uneven bays, and each bay held a small clay lamp, dozens of them, every one cold and dry. A narrow stone bench stood against the far wall beneath a hooded niche. On the bench sat a row of seven lamps set apart from the rest, and the one at the end was clean — no soot on its rim, its wick trimmed and waiting, its bowl empty. The six beside it were black with use.

A pair of iron tongs lay across the bench below the seven, and a small clay pot beside them, sealed with wax and tipped on its side, empty. The floor between the shelves was swept in the same single line that ran through the whole abbey, and it stopped dead at the bench, as if whoever swept had never needed to go past it.
```

## Turn 117, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Sacristy; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Ari uncorked the waterskin and drank. The water went down flat and warm, tasting of the abbey's old iron pipes, and it did nothing for the close, oily heat of the room.

Brann took the skin when it was offered, drank, and wiped his mouth with the back of his wrist. He listened while Ari talked — the abbey as it had been, the bell rung at dawn and again at dusk, the pilgrims fed at the Alms Room door, the lamps lit in the Lamp Hall on feast days until the whole hall swam with small flames. He did not interrupt. When Ari finished he stood looking at the bench a while, the six black lamps and the one clean, trimmed, empty.

{{c1}}"Then you'd have known the man who lit them," he said. {{c1}}"Not the abbot. The one who carried the oil and the tongs and went round at dusk, lamp by lamp, and knew which was which without counting. A house like this keeps one. He'd have a name the pilgrims said, like the gate-keeper or the bell-ringer." He picked up the iron tongs off the bench, turned them over once, and set them down again. {{c1}}"Who lit the lamps here, Ari? Say his name and I'll believe you."
```

## Turn 118, trigger: I use a thin blade to unhook the Spring Spike and make it safe.

- Place: Sacristy; hit points: 60
- Hazard met: "disarms: disarmed"; went off: ; story set: 0; refused: none
- Shown: Dexterity (Sleight of Hand) check: d20 20 = 20 against 10. Success. / Applied state updates: 1 / New fact: A Spring Spike was set into the Sacristy bench beneath the iron tongs, its needle pressed against the foot of the sev... / Brann remembers: Ari unhooked a Spring Spike from under the tongs on the Sacristy bench with a thin blade; the spike had been pressed...

```text
decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "sleight_of_hand", "difficulty": "moderate", "reason": "Disarming a found trap with a thin blade is uncertain and failing would set it off."}, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H24", "how": "disarms", "character": "Ari"}}

Ari drew the thin blade from the sheath at their belt and knelt at the bench's near end, where the iron tongs had lain. The Spring Spike was set into the wood beneath the tongs' resting place — a slim needle of blackened iron under tension against a coil of gut cord, its tip already pressed into the underside of the seventh lamp's foot. The blade slid under the cord at the spike's collar, and Ari worked it up along the shaft by fractions, the gut creaking with each pass. The spike came free in one last give, the cord going slack, and the whole assembly lay still and harmless in Ari's palm.

Brann had not moved from where he stood. He watched the needle come out of the wood and go into Ari's hand, and something in his shoulders let go by a degree. He reached past Ari and lifted the seventh lamp off the bench, turning it in the light from the niche above — clean rim, trimmed wick, dry bowl — and set it back down exactly where it had been. The wax-sealed pot he righted with one finger, and it made a small hollow sound, empty.

{{c1}}"Lamp-lighter," he said, to the room rather than to Ari. {{c1}}"That's the word I want. Not abbot. The man who went round with the tongs. He's the one kept the count, and the count's what got him killed, or got him gone." He looked at the seam they had come through, then at the swept line on the floor that stopped at the bench. {{c1}}"Seven lamps set out and one of them never lit. Somebody meant to light it and didn't get the chance."
```

## Turn 119, after: I catch my breath and ask Brann whether he is hurt.

- Place: Sacristy; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann worked his right arm across his chest, slow, and this time it went further before it stopped. He let it drop and flexed the hand twice.

{{c1}}"Holds," he said. {{c1}}"Wrench, not a break. It'll ache tomorrow and be nothing the day after." He took the waterskin back for one more swallow, then stoppered it and held it out to Ari rather than setting it down. The clay of the seventh lamp still wore its clean rim on the bench between them, and the wax pot lay on its side where he had righted it, making its small hollow note when the floor shifted underfoot.
```

## Turn 120, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Sacristy; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The abbey's lamp-lighter was named Ossric; pilgrims at the Alms Room door spoke his name like a blessing — 'Ossric wi... / New fact: The abbey's lamp-lighter was named Ossric, remembered by pilgrims as the man who kept the count and found the poor th...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Ari got the pack up onto both shoulders and crossed to the seam in the Record Vault shelving, standing in the draught that ran cold along the floor and found the scorched places on their legs. Brann did not follow at once. He stayed at the bench a moment longer, then went round the room's bays one by one, lifting lamps off their brackets and holding each to the niche light — cold, dry, wickless — and setting them back. At the fourth bay he stopped.

{{c1}}"Ossric," he said. {{c1}}"That's the name. It came back to me standing here. Ossric. He was lamp-lighter at the abbey when I was a boy hauling salt on the coast road, and I heard the pilgrims say it at the Alms Room door like a blessing — Ossric will find you a bowl, Ossric keeps the count. Not the abbot. Never the abbot." He put the last lamp back and wiped his palms on his coat. {{c1}}"So there's our man. Find Ossric, or find where they put him, and we'll know why the seventh lamp was set out and never lit."

He took up his pack from the floor and settled it, favouring the wrenched shoulder, and came to the seam where Ari waited. The draught lifted the smell of spent oil off his coat.
```
