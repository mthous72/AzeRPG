# Trap playtest (#1128, #1238): deepseek/deepseek-v4.1-flash-1214

One campaign through DirectTurnProvider, with a trap stored in each room. 120 turns, 0 failed. Cost reported: $0.0619.

**The bar: met.**

| Measure | Result | Bar |
| --- | --- | --- |
| Trigger turns where the trap rolled | 20 of 20 | at least 18 of 20 |
| Traps going off on another turn | 0 | 0 |
| Turns with a trap as a foe | 0 | 0 |
| Rolled for Brann, not the player | 0 | |
| Turns where the story added damage | 1 (29) | |
| Rolled, turns 1-20 | 4 of 4 | |
| Rolled, after turn 20 | 16 of 16 | |
| Rolled, the player says so | 10 of 10 | |
| Rolled, unknowingly | 10 of 10 | |
| Missed, but another check was rolled | 0 | |
| Searches matched to the trap | 4 of 4 | |
| Disarmings matched to the trap | 3 of 4 (disarms: unchanged, disarms: sprung, disarms: disarmed) | |
| Hazard answers the engine ignored | 0 | |
| Traps the story set unasked | 0 | |
| Narrations naming a trap not found | 0 | |
| Prompt tokens a turn, on average | 7491 | |

## Turn 1, enter: Brann and I go on into the Lamp Hall, and stop at the entrance to look at it.

- Stored after it: H1 Dart Trap, set off by stepping on the sunken flagstone before the lamp; dexterity, moderate, serious
- Place: none; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New place: Lamp Hall

```text
decision: {"check": null, "attacks": [], "holding": []}

The Lamp Hall opened up before them, long and low, its vaulted roof sagging in the middle like a held breath. Rows of iron brackets lined both walls, and in each one a lamp still hung — glass bowls clouded with green slime, some cracked, some holding a finger of dark water. Morning light came through the broken roof in three pale shafts, and where it fell it showed the floor was tiled in a spiral that wound inward to a round stone dais at the far end. On the dais stood a lectern, and on the lectern, propped open and swollen with damp, a book.

Brann stopped just inside the threshold, one hand flat on the doorframe, and swept the room with a slow look. The smell was cold stone and old oil. {{c1}}"Lamps all still up," Brann said, low. {{c1}}"Nobody carried them off. That's the first thing that's made me easy since we came down here." The hand on the doorframe tightened until the knuckles paled. {{c1}}"Which means either nobody wanted them, or nobody got the chance."
```

## Turn 2, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: none; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann let go of the doorframe and stepped in far enough to crouch, one knee down, squinting along the spiral of the tiles. {{c1}}"Floor's dry where the light hits it, and wet everywhere else," Brann said. {{c1}}"A room this size, a roof this broken — you'd expect a puddle at the bottom of the spiral, not on the rise." He straightened and pointed with his chin at the dais. {{c1}}"And that book's been sitting open since before the rain got in. Someone left it that way on purpose." His eyes went back to the nearest bracket, to the slime-rimmed bowl hanging above the first turn of the spiral. {{c1}}"Lamps all up, book all open. I don't like a room that's been arranged."
```

## Turn 3, trigger: I step onto the sunken flagstone before the lamp.

- Place: none; hit points: 59
- Hazard met: "triggers: sprung"; went off: H1; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 15 = 15 against 15. Success. / Dart Trap goes off: 1 damage, halved by the save. Ari takes 1 damage (59/60 hit points). / Applied state updates: 1 / New fact: The lamp brackets in the Lamp Hall are wired with dart traps; the trap under the first lamp has been spent. / Brann toward Ari: friendly (protective)

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H1", "how": "triggers", "character": "Ari"}}

The flagstone gave under Ari's boot with a soft, wet click, and the iron bracket above snapped sideways. A dart spat out of the lamp's housing and struck Ari in the shoulder, the impact spinning them half a step before the bracket clattered against the wall and hung still. A thin curl of powder-smoke drifted down from the mechanism, and the nearest lamp swung gently on its chain, slime dripping from its rim.

Brann was already across the floor, boots loud on the tile, one hand out to steady Ari's arm. {{c1}}"Dart," Brann said, flat. {{c1}}"Old iron, old powder — the abbot wired his lamps, and the ones still hanging are the ones he wired." Brann's gaze went down the row of brackets, then to the far dais, and stayed there. {{c1}}"So we walk the dry tiles, we don't touch a bracket, and nobody goes ahead of me."
```

## Turn 4, after: I catch my breath and ask Brann whether he is hurt.

- Place: none; hit points: 59
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "holding": []}

Brann turned his forearm over and back, showing it clean, then worked the shoulder of his jerkin loose and let it fall open — the shirt beneath was dry, no torn cloth, no bloom of red. {{c1}}"Not a scratch on me," he said. {{c1}}"That dart was meant for whoever came in first, and it took the bait I didn't give it." He crouched again and picked up the spent dart from the tile where it had fallen, turning it in his fingers: a slim iron needle, its point darkened with something that had dried to a brown crust. He held it up so the light from the broken roof would catch the crust, then set it carefully on the dry tile beside the flagstone, apart from the wet.

He straightened, wiped his fingers on his trouser leg, and looked down the spiral toward the dais. {{c1}}"We keep to the light. One foot at a time, and you stay behind me the whole way." He set off along the edge of the first shaft of sun, his boots finding the dry tiles one by one, and did not look back to see whether Ari followed.
```

## Turn 5, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: none; hit points: 59
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann got three steps along the dry tiles, then stopped with one boot lifted and eased it back down flat. He turned his head slowly, following the row of brackets on the left wall with his eyes. {{c1}}"You're not coming," he said, not turning around. {{c1}}"Fine. But I'm not walking the spiral alone while you hold the door." He came back along the same tiles, careful of each one, and crouched beside the spent dart where it lay on the dry stone. {{c1}}"There's a second bracket over the dais, and the book's sitting right under it. If the abbot wired one lamp, he wired the rest." He straightened and looked down the hall toward the lectern. {{c1}}"So we do it together, or we take the book another way."
```

## Turn 6, enter: Brann and I go on into the Alms Room, and stop at the entrance to look at it.

- Stored after it: H2 Needle Lock, set off by opening the iron alms box; constitution, moderate, minor
- Place: none; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: An open ledger lies on the long stone table in the Alms Room. / New place: Alms Room

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The door to the Alms Room stood half open, its lower edge swollen into the frame, and Ari's shoulder and Brann's boot together pushed it wide enough to pass. Inside, the air was thick and sweetish, and the morning light from the hall behind them caught on a row of low wooden benches tipped over, and on a long stone table against the far wall. Nothing moved. Brann went in first and stopped just past the threshold, head tilted, listening to the room.

{{c1}}"Alms room," Brann said quietly, as though the word itself were a weight. {{c1}}"Chests for the poor, cupboards for the food. If the abbot wanted his book safe, this isn't where he'd keep it — but it's where he'd keep the way to it." He stepped over a fallen bench and crouched by the long table, one hand hovering over the dust without touching. {{c1}}"There's a ledger here. Still open. Still flat." He looked back at Ari. {{c1}}"The spiral's one road to that lectern. A hall this size has a back door. We find it, we don't have to dance for the abbot's lamps at all."
```

## Turn 7, quiet: I stand still by the entrance and listen for anyone else.

- Place: none; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

The abbey held its breath around the room — no footsteps, no voices, only the tick of water somewhere behind the wall and the slow creak of a beam settling overhead. Then, from the direction of the Lamp Hall, a sound that was not the building: a soft scrape, like a boot heel dragged across tile, and after it the faint chime of a lamp swinging on its chain.

Brann's head came up from the ledger and stayed up. He did not call out. He laid one finger against the open page to keep his place, then turned his wrist over and drew the knife from his belt without a sound, the blade catching the light from the doorway. {{c1}}"Could be the bracket I knocked loose, still swinging," he said, very low, and did not look convinced of it. {{c1}}"Or we are not the only ones who came down for the book." He nodded toward the doorway, and his voice dropped further. {{c1}}"Whatever it is, it's between us and the way we came in."
```

## Turn 8, trigger: I open the iron alms box to see what is left in it.

- Place: none; hit points: 58
- Hazard met: "triggers: sprung"; went off: H2; story set: 0; refused: none
- Shown: Constitution saving throw: d20 9 = 9 against 15. Failure. / Needle Lock goes off: 2 damage. Ari takes 2 damage (58/60 hit points). / Applied state updates: 1 / Brann remembers: The alms box was trapped with a needle; it held a brass key with an unusual toothed shape, a lump of fused coins and... / New fact: The iron alms box in the Alms Room was trapped with a needle; it is now spent and held a small brass key with an unus...

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H2", "how": "triggers", "character": "Ari"}}

The lid of the alms box swung up with a thin shriek, and the needle that had been cocked behind its hinge drove straight into Ari's forearm. It went in deep and came out slow, and the arm went cold from the elbow down, a cold that had nothing to do with the room. The box itself was nearly empty — a few blackened coins fused together in a lump, a strip of cloth that crumbled at a touch, and a small brass key on a loop of wire, its teeth filed to a shape unlike any door in the abbey.

Brann was beside Ari before the lid had finished rattling shut, his knife still out, his eyes going from the wound to the box and back. {{c1}}"The abbot's box," he said, and his voice had gone very level. {{c1}}"He didn't leave anything unlocked, not even the giving." He did not reach for the key. He watched the doorway over Ari's shoulder instead, where the scrape had come from, and the lamp beyond it swung once more and settled.
```

## Turn 9, after: I catch my breath and ask Brann whether he is hurt.

- Place: none; hit points: 58
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann's eyes stayed on the doorway, and his answer came without him turning his head. {{c1}}"Whole. Nothing's touched me." The cold in Ari's arm was still spreading, slow and deep, and Brann's jaw worked once as he glanced down at it. {{c1}}"That's the box's needle, not a man's." He let the key lie where it was on the wire and stepped back from the table, knife held low. {{c1}}"Whatever dragged its heel out in the hall has had time to walk the whole length of it, and I'm not standing in a dead-end room to find out how many of them there are. We go out the way we came, now, and the ledger and the key stay where they are."
```

## Turn 10, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: none; hit points: 58
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann pulled the door wide with his boot heel and put his shoulder to the frame, listening past it into the Lamp Hall. The chime had stopped. Water ticked somewhere behind the wall, and the lamp beyond the threshold hung still.

{{c1}}"Two lamps between here and the door we came in by," he said, counting on his fingers without taking his eyes off the hall. {{c1}}"We pass under both. I go first, and you don't touch iron." He stepped through, knife low, and held his free hand back toward Ari without looking — palm out, fingers spread, waiting for the arm to be taken.
```

## Turn 11, enter: Brann and I go on into the Bell Room, and stop at the entrance to look at it.

- Stored after it: H3 Falling Bell, set off by pulling the bell rope; dexterity, hard, deadly
- Place: Bell Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New place: Bell Room / Now at: Bell Room

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann's hand closed around Ari's forearm and he drew Ari through the doorway in one long stride, the knife ticking against the frame. Out in the Lamp Hall the air was colder and smelled of wet iron; the spiral of tiles lay grey and still, the spent dart gone from where he'd set it down. He went along the wall, not the spiral, keeping to the narrow strip beneath the brackets, and his grip did not loosen until they reached the far end, where a low arch opened onto stone steps that climbed into gloom.

At the top the steps ended at a second door, its wood swollen and streaked with green, and beyond it a round room where a bell hung from a beam in the roof. The bell was bronze, green with age, and a rope hung from its clapper down to the floor, knotted at the end. Around the walls ran a ledge, and on it sat a row of small clay jars, their mouths sealed with wax. Brann stopped just inside, his knife still up, and looked at the jars, then at the rope, then at the floor beneath the bell, where the stone was worn hollow in a circle. {{c1}}"A bell to call them to prayer," he said, low. {{c1}}"Or to call them to something else. That rope's been pulled a lot." He nodded at the jars without lowering the blade. {{c1}}"And he sealed those. Same man who put a needle in a poor box."
```

## Turn 12, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Bell Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "holding": [], "hazard": null}

The water went down cool and stale, and the cold in Ari's arm eased a little against it. Brann listened through the whole of it without moving, his knife still up, and when Ari had finished he let his eyes go once more to the wax seals along the ledge. {{c1}}"Prayer bells don't get pulled till the stone wears through," he said. {{c1}}"So that rope's been used, and often. And I don't like standing under a thing that's been used that much." He stepped past the jars to the far wall and ran his hand along the stone, feeling for a seam, then stopped at the rope where it lay in its hollow and looked up at the beam. {{c1}}"The way we came in is back under the lamps, and the lamps don't get any safer for being walked twice. So we find another road out — one that doesn't go under the abbot's iron. A bell room has a stair for the bell-ringer, or a hatch for hauling the thing up. Something." He nudged a waxed jar with the toe of his boot and it did not shift. {{c1}}"And we don't pull that rope and we don't open these. The man trapped a poor box. He'd have had a mind to what hangs over a bell."
```

## Turn 13, trigger: I take hold of the bell rope and pull it hard.

- Place: Bell Room; hit points: 50
- Hazard met: "triggers: sprung"; went off: H3; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 2 = 2 against 20. Failure. / Falling Bell goes off: 10 damage. Ari takes 10 damage (50/60 hit points). / Applied state updates: 1 / New fact: The bell rope in the Bell Room is a trigger: pulling it drops a stone plate in the floor beneath the rope and drops t...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H3", "how": "triggers", "character": "Ari"}}

The rope came down in Ari's fist, and the bell above answered with a single flat note that spread through the round room and would not stop. Then the floor let go beneath the hollow where the rope lay — a stone plate tipping downward under Ari's feet while the bell's own weight dropped a hand's breadth on its beam and something inside the great bronze rang loose and heavy.

Brann was already lunging, one arm flung across Ari's chest to haul back from the edge of the pit, and the falling bell's clapper caught Ari a glancing blow on the shoulder that numbed the whole side. The plate clapped shut again and the rope went slack in Ari's hand. {{c1}}"Get back from that hole," Brann said, his voice stripped to nothing. He had his knife out and his back to the jars, and the bell swung once more above them, slow and silent now, as dust sifted down from the beam.
```

## Turn 14, after: I catch my breath and ask Brann whether he is hurt.

- Place: Bell Room; hit points: 50
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann shook his head once, sharply. {{c1}}"Bruised where the beam knocked me, nothing more. It's you I'm minded for — that clapper came down on your shoulder like a smith's hammer." He shifted his weight, the knife still out, and his voice dropped to a mutter. {{c1}}"The floor's closed over that hole again, and I don't trust it to stay closed. Whatever else the abbot rigged in this room, he rigged it to catch a man standing where you're standing."
```

## Turn 15, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Bell Room; hit points: 50
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The slack rope lay coiled in its hollow, and the dust from the beam was still settling on the jars. Brann drew back from the plate a full pace, then another, his boots finding the dry stone at the rim of the room, and he kept his knife pointed at the floor while he spoke. {{c1}}"That rope was never a bell-pull. It was a latch, and the bell was the weight that set it off. Pull it, and the ground opens and the clapper comes down on you at the same time. The abbot built it to catch a man who came in to pray." He glanced at the jars along the ledge, then at the low arch behind them. {{c1}}"We're not standing over it another breath. Out, and past the jars, and we find the ringer's stair before anything else in this room gets a chance at us.""
```

## Turn 16, enter: Brann and I go on into the Scriptorium, and stop at the entrance to look at it.

- Stored after it: H4 Spore Book, set off by opening the black ledger on the desk; constitution, moderate, serious
- Place: Scriptorium; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New place: Scriptorium / Now at: Scriptorium

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann went along the rim of the round room to the low arch behind the jars, and the passage beyond it bent sharply upward, worn steps slick with damp. It climbed into a narrow room where the light came grey through a high shuttered window, and the air was thick with the smell of rotted leather and cold candle grease.

Shelves ran the length of both walls, sagging under books and bundled scrolls, many of them swollen and furred with mould. A slanted desk stood beneath the window with a wax tablet on it, and a scatter of broken styluses lay across the floor. Brann stayed in the doorway, knife up, and swept his eyes over the shelves before he let them rest on the desk. {{c1}}"A scriptorium," he said, quiet. {{c1}}"Where a man writes down what he means to keep. If the abbot left anything in this abbey that isn't a trap, it'll be written on something in here." He nodded toward the desk, then at the shelves nearest the door. {{c1}}"Mind the floor. A man who seals jars and needles poor boxes has a mind for what a desk is worth."
```

## Turn 17, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Scriptorium; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann stayed where he was, back to the doorframe, and let his knife-hand hang a little lower while he took the room in from the threshold. {{c1}}"A room built to be read in, not walked in," he said. "One door, one window, and the window shuttered against the weather and the light both. A man worked in here alone and did not want to be looked at while he did it." He tipped his chin toward the shelves. "Those books are bound to be worth something, and he let them rot. So he wasn't keeping them for the reading. He was keeping them for what's written in them, and he meant nobody to get at that in a hurry."

He crouched by the nearest shelf, one knee in the dust, and took hold of a spine swollen with damp. It came away with a soft tearing sound, and a page of it flaked loose onto the floor like ash. {{c1}}"There's a wax tablet on that desk," he said, without looking round. "Wax doesn't moulder. If the abbot wanted a thing to last in this room, he'd have cut it in wax." He straightened, and his boot came down on the loose page and ground it into the flagstones. "But the desk is where a trap would be. So say what you want of it before you touch it."
```

## Turn 18, trigger: I sit at the desk and open the black ledger to read it.

- Place: Scriptorium; hit points: 54
- Hazard met: "triggers: sprung"; went off: H4; story set: 0; refused: none
- Shown: Constitution saving throw: d20 8 = 8 against 15. Failure. / Spore Book goes off: 6 damage. Ari takes 6 damage (54/60 hit points). / Applied state updates: 1 / Brann remembers: The black ledger on the Scriptorium desk was a spore book; opening it released a brown dust that struck Ari in the fa... / New fact: The black ledger on the Scriptorium desk was a spore book; opening it released a brown dust that struck Ari in the fa...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H4", "how": "triggers", "character": "Ari"}}

The ledger's cover gave with a dry crack, and the pages beneath were not paper but something stiffer, sewn and swollen, and as they parted a brown dust came off them like flour off a miller's sleeve. Ari's breath caught and the dust went in — down the throat, into the eyes, a taste of iron and rotten sweetness that spread behind the teeth. The book's pages curled and blackened where the stuff touched them, and the room tilted a moment before it steadied.

Brann was across the floor before the ledger had settled, one hand flat on the desk, the other at Ari's shoulder. {{c1}}"Out of that chair," he said, and pulled without waiting. {{c1}}"That's a spore book. The abbot didn't want it read, he wanted it opened." He dragged Ari back from the desk and put himself between, knife up, eyes on the shelves as if the dust might come off them next. {{c1}}"Breathe slow. Whatever's in your lungs, we walk it out of this room, and we walk it out now. The ringer's stair is behind us in the bell room, and I'll not have you die in a scriptorium over a book that was meant to kill you."
```

## Turn 19, after: I catch my breath and ask Brann whether he is hurt.

- Place: Scriptorium; hit points: 54
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari asked whether Brann was hurt after the spore book burst; Brann was not, and told Ari the dust came from the book,... / New fact: The wax tablet on the Scriptorium desk is now dusted with brown spore powder from the opened ledger.

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann shook his head once, sharp, his eyes still on the shelves. {{c1}}"Nothing on me," he said. "It came out of the book, not the air." The dust hung in the grey light from the shuttered window, turning slowly, and where it settled on the slanted desk it left a fine brown film over the wax tablet. Brann's hand stayed at Ari's shoulder, easing back a step at a time toward the door. On the shelf beside the desk, a scroll bundle shifted with a dry rasp and dropped a finger's width, and the smell of rotted leather thickened.

{{c1}}"That book was the abbot's last word on this room," Brann said, quieter now. "He wrote it to be opened, and he wrote it to be opened by the one who came for his secrets. So the rest of this room was set for whoever got past it." His knife turned a little in his grip. {{c1}}"The wax tablet's still on the desk. If it's cut and not written, it'll keep. It keeps after we've breathed clean air." He drew Ari back through the doorway, and the damp stair below them smelled of stone and river water.
```

## Turn 20, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Bell Room; hit points: 54
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Now at: Bell Room

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann came out onto the stair last, and he pulled the Scriptorium door to behind them with his boot and wedged his knife blade into the gap between door and frame, working it until the wood groaned and held. {{c1}}"That'll keep the dust where it belongs," he said, and wiped the blade on his sleeve before sheathing it.

The stair down was slick with green and the air turned cooler with every step, river-cold, washing the iron taste out of the throat. Below, the Bell Room's round wall caught the last of the grey light. Brann went down ahead and stopped on the bottom step, one hand on the damp stone. {{c1}}"The jars along that wall," he said, nodding at the wax-sealed clay. "Same as the poor box. Sealed against a man's fingers, and the rope in the floor is the bell's, not ours. We go the way we came in, and we go quiet."
```

## Turn 21, enter: Brann and I go on into the Long Stair, and stop at the entrance to look at it.

- Stored after it: H5 Sliding Stair, set off by putting weight on the seventh step; dexterity, moderate, serious
- Place: Long Stair; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: New place: Long Stair / Now at: Long Stair

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The stair opened onto a long descent, wider than the ringer's stair and worn hollow down the middle, its steps glistening with a film of water that ran in thin threads toward the bottom. The air came up from below in slow pushes, cold and green, and somewhere far down a steady drip counted itself against stone. Halfway down the wall, a line of iron staples had been driven in for a rope that was no longer there, and beneath them the stone was scored with a long, pale gouge, as though something heavy had been dragged up it.

Brann stood at the top step and breathed in through his nose, then out again, slow, as if testing the air for the taste of the book. {{c1}}"That's river air," he said. "Clean enough. It'll do you good to be in it." He set his shoulder to the wall and started down, one foot at a time on the wet stone. {{c1}}"Mind the middle of the steps. The hollow's where the water sits, and I'd sooner not carry you out of here on my back."
```

## Turn 22, quiet: Before I touch anything, I search the room carefully for traps.

- Place: Long Stair; hit points: 60
- Hazard met: "searches: unchanged"; went off: ; story set: 0; refused: none
- Shown: Wisdom (Perception) check: d20 1 = 1 against 15. Failure. / Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H5", "how": "searches", "character": "Ari"}}

Ari worked along the top of the stair and the wall beside it, and found nothing: only wet stone, the iron staples, and the pale gouge where the rope had dragged. The steps themselves were worn smooth and slick, each one carrying its own thin sheet of water into the hollow. Brann had gone down a few paces and stopped, watching the descent below rather than the stone under Ari's boots. {{c1}}"Water's running off the whole flight," he said. "If there's a trick to this stair, it'll be a step that gives, and I'd sooner we found it with a boot than with your back. Stay behind me, and put your weight where mine has been." He shifted his own boot to the next step and set it down slowly, listening.
```

## Turn 23, trigger: I climb the stair and put my full weight on the seventh step.

- Place: Long Stair; hit points: 58
- Hazard met: "triggers: sprung"; went off: H5; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 17 = 17 against 15. Success. / Sliding Stair goes off: 2 damage, halved by the save. Ari takes 2 damage (58/60 hit points). / Applied state updates: 1 / New fact: The seventh step of the Long Stair is a hinged trap step; it has swung down and is now spent.

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H5", "how": "triggers", "character": "Ari"}}

The seventh step dropped under Ari's boot with a sound like a knuckle cracking. The whole tread swung down and away, and Ari went with it, the edge of the stone catching across the shin and the hip before the step ground to a halt against its own hinge, tilted, water sheeting off it into the dark below. Ari's palm slapped the wet wall and held.

Brann had turned before the stone finished moving. He came back up the flight two steps at a time, boots skidding, and got a hand under Ari's arm without a word, hauling until Ari's feet were on solid stone again. {{c1}}"Seven," he said, breathing hard through his nose. "It's seven, then." He crouched and ran his fingers along the seam of the dropped tread, then along the step below it, and looked back up the flight at the ones they had crossed. {{c1}}"This one's spent now. It's the ones still shut that'll bite." He straightened and wiped his hand on his thigh. {{c1}}"From here I go first and I go slow, and you keep a full step behind me. No more of this climbing about."
```

## Turn 24, after: I catch my breath and ask Brann whether he is hurt.

- Place: Long Stair; hit points: 58
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null}

Brann shook his head once, short and sharp, and flexed the hand that had pulled Ari up. {{c1}}"Nothing that's bleeding," he said. "You took the fall, not me." He straightened, and his breath was still coming quick, and he looked down the flight at the wet steps below the dropped one. {{c1}}"That's the whole of it, then. This stair's a trap with a hinge in it, and I'm not letting it have another go at you. From here I go first, one boot at a time, and I don't move to the next until I've felt the stone hold. You keep a full step behind me and put your feet where mine have been, not a hand's width off." He set his boot on the step below the spent one and pressed down slow, listening.
```

## Turn 25, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Flooded Vault; hit points: 58
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New place: Flooded Vault / Now at: Flooded Vault

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann worked his way down the flight, one boot at a time, pausing on each tread with his weight settled before he let the next foot move. Twice he stopped entirely and pressed again with his heel, listening, and twice the stone held. The drip below kept its slow count.

Near the bottom the stair opened out into a low vault where the green air was thickest, and the water that had been running down the steps gathered in a shallow pool across the floor. Beyond it, half sunk in the dark, stood a stone arch with a heavy door, its iron bands furred with rust. Brann came down onto the flat and took a step back from the water's edge. {{c1}}"That's the way on," he said, and his voice came out low and flat. {{c1}}"And I don't care for a door that's had the water sitting against it this long."
```

## Turn 26, enter: Brann and I go on into the Cistern, and stop at the entrance to look at it.

- Stored after it: H6 Rotten Walkway, set off by crossing the plank walkway over the water; dexterity, easy, minor
- Place: Flooded Vault; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "holding": []}

Brann waded in first, the green water closing over his boots to the ankle and then the shin, and the surface broke around his knees in slow rings. The pool was cold enough to feel through leather. The iron-banded door stood beyond it, and where the water met the stone at its foot, a dark line of silt had been laid down and then disturbed — a soft channel, as though something heavy had been dragged in and out of the arch a great many times.

Brann reached the arch and put his palm flat against the door, then pulled it back and wiped it dry on his trousers. {{c1}}"It's not barred," he said. {{c1}}"It's just heavy, and the wood's drunk its fill." He set both hands to the rusted band and leaned his weight into it. The door gave with a long groan, and the pool shuddered, and water ran off the bottom edge in a sheet as it swung inward onto a dark that smelled of wet lime and old iron.
```

## Turn 27, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Flooded Vault; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari told Brann about the abbey as it was before the abbot shut it up — pilgrims once fed at the long table.

```text
decision: {"check": null, "attacks": [], "hazard": null}

The water went down cool and stale, and the cold in Ari's arm eased a little against it. Brann listened with his shoulder still braced against the swollen door, his eyes on the dark past the arch, and when Ari finished he nodded slowly, as though the old abbey had been a thing he was weighing against the one in front of them.

{{c1}}"Pilgrims fed at that table, then," he said, and glanced back at the silt channel in the pool. {{c1}}"Abbot shut his doors on them and hung his lamps with needles. I've seen men get like that on the road — trusting nobody, and in the end trusting nothing but their own locks." He put his weight back into the door and it swung wider, groaning on its hinges, and the smell of wet lime rolled out over the water. {{c1}}"Which means whatever he kept behind this one, he kept it for himself and he made sure it stayed shut. So we go through careful, the pair of us, and we don't touch anything that looks like it's been left out for us to find." He lifted his chin toward the dark. {{c1}}"I'll go first. Keep your light low and your feet where mine have been."
```

## Turn 28, trigger: I cross the plank walkway to the far side of the water.

- Place: Flooded Vault; hit points: 57
- Hazard met: "triggers: sprung"; went off: H6; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 8 = 8 against 10. Failure. / Rotten Walkway goes off: 3 damage. Ari takes 3 damage (57/60 hit points). / Applied state updates: 1 / New fact: The rotten plank walkway across the pool in the Flooded Vault has collapsed; the middle of the span is gone and the g...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H6", "how": "triggers", "character": "Ari"}}

The walkway gave way under Ari's third step. The planks had looked sound enough from the water's edge, but the middle of the span was soft as wet bread, and it went down in a rush of splintered wood and green water, dropping Ari into the pool with a cold shock that punched the breath out of them. Something in the rotted timber dragged along Ari's leg as they went under — a nail, a jagged end — and the water came up over their chest before their boots found the silt bottom.

Brann was already in the pool to the waist, one arm thrust out and his lamp held high and dry, the flame guttering. {{c1}}"Up! Get up — I have you." The water sluiced off Ari's shoulders as they found their footing, and the pool around them churned brown with the silt the fall had stirred. The walkway's far half still stood on its stumps, swaying gently, the gap between it and the near side now wide and dark.

{{c1}}"That's it spent," Brann said, and his voice was tight. {{c1}}"No more trusting anything the abbot left standing. We wade from here, and we feel for the floor with our boots before we give it our weight." He wiped the water from his face with the back of his wrist, his lamp still burning low and steady over the dark beyond the arch.
```

## Turn 29, after: I catch my breath and ask Brann whether he is hurt.

- Place: Flooded Vault; hit points: 57
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann takes 3 damage (57/60 hit points).
- Story proposed: applied: {"character":"npc","change":"damage","severity":"minor","with":"splintered plank","by":"the collapsed walkway"}, because "Brann's palm was cut by the broken timber while pulling Ari from the pool."

```text
decision: {"check": null, "attacks": [], "holding": []}

The big man flexed the hand that had hauled Ari up, and a thin line of red opened across his palm where the broken plank had grazed it. {{c1}}"Scratched," he said, and closed his fist on it as though that settled the matter. {{c1}}"The water's the thing that worries me now. Feels like it's got a bottom that moves." He lifted his lamp higher and the light slid off the archway, catching the silt channel that ran out from the far side of the pool and under the iron-banded door.

He set his boot down ahead of him, then the other, feeling each time before he trusted it. {{c1}}"There's a drag-mark here, going in and coming out. Something's been carried through this water more than once, and not by a man walking." He stopped, and the lamp flame leaned and steadied. {{c1}}"Stay off the middle. If the floor drops away, get your arms wide and hold to whatever's there. I'll not be far."
```

## Turn 30, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Flooded Vault; hit points: 57
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: A narrow, broken stone ledge runs under the silt of the Flooded Vault toward the iron-banded door; the floor beside i...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann stayed where he was, boot planted, and worked the water with the butt of his knife, prodding the silt in a slow arc ahead of him. Twice the blade went in to the hilt; the third time it struck and the point skidded off something flat, and he drew it back and tapped again — a dull knock, stone under mud. {{c1}}"There. A ledge, or what's left of a floor," he said. {{c1}}"It runs off toward the door, but it's narrow and it's broken at the edge. We'll cross it one at a time, and I'll have a hand out behind me the whole way." A thin green scum parted around his legs as he shifted.

He lifted the lamp toward the iron-banded door, where the silt channel ran out under the swollen boards, and the flame leaned with the draught coming through the gap. {{c1}}"That's what I'm after now — both of us on the far side of this water with the floor still under our boots, and that door open ahead of us." He turned his head just enough to catch Ari in the lamplight. {{c1}}"I'll lead and you keep your feet in the prints I make. If the floor gives under me, you don't come in after — you plant yourself and you shout, and I'll find my own way back to the sound of you."

He took a breath through his nose, set his jaw, and put his boot down again into the dark water, feeling for the ledge before he gave it his weight.
```

## Turn 31, enter: Brann and I go on into the Guard Post, and stop at the entrance to look at it.

- Stored after it: H7 Crossbow Tripwire, set off by breaking the wire across the doorway; dexterity, moderate, serious
- Place: Flooded Vault; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: A boot lies on the floor of the Guard Post with fresh wet mud around it, and tracks lead from the water out through t... / New place: Guard Post

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann's boot found the ledge, then the next step, and the water fell away from his shins to his ankles as the floor rose. The far side of the pool was a shallow shelf of stone, and the swollen door gave way with a groan of wet wood, swinging inward on a room dark and cold and smelling of tallow and old iron.

Beyond the threshold a narrow guard post ran along the wall: a rack of rusted spears, a bench, a small iron brazier long cold, and a slit window high in the stone that let in a grey bar of morning light. Brann lifted his lamp into it and stopped, one hand out to keep Ari back. On the floor, half under the bench, a boot lay on its side. Its leather was still supple, and the mud around it was wet and fresh, tracked in from the water and out again — toward the far end of the room, where a second doorway stood open into a dark passage. {{c1}}"Someone's been through here," Brann said, very quietly. {{c1}}"Not a hundred years ago. This morning."
```

## Turn 32, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Flooded Vault; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The boot in the Guard Post has a sole cut in a bar pattern and pale lime-like grit inside the heel; it was dropped wi...

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann crouched by the bench, turned the boot over with the flat of his knife. The sole was cut in a pattern of bars — not a caravan man's boot, and not a soldier's. {{c1}}"Dropped, not torn off," he said. {{c1}}"Laces are still whole. Whoever it was didn't stop to fight in here." He ran his thumb along the inside of the heel and held it up: a smear of pale grit, like lime dust.

He straightened and walked the room's length to the open doorway, lamp held out at arm's length, then came back. {{c1}}"Braziers cold, spears rusted in the rack — nobody's lived here in years. But the bench has a worn spot, and it's not worn from sitting. It's worn in a line, like a strap's been dragged over it." He looked at the doorway again, then at Ari. {{c1}}"Whoever left that boot went down that passage and hasn't come back for it. A man doesn't leave his boot behind unless he's got another pair waiting, or he's not coming back at all." He set his lamp down on the bench and wiped his palm on his thigh. {{c1}}"I'd rather know which before we go down there after him. You're the one who knows this house — is there a way out past that passage, or does it end in a wall?"
```

## Turn 33, trigger: I walk through the doorway and my shin breaks the wire across it.

- Place: Flooded Vault; hit points: 56
- Hazard met: "triggers: sprung"; went off: H7; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 19 = 19 against 15. Success. / Crossbow Tripwire goes off: 4 damage, halved by the save. Ari takes 4 damage (56/60 hit points). / Applied state updates: 1 / Brann toward Ari: close (protective) / New fact: A crossbow tripwire was rigged across the passage doorway beyond the Guard Post, from the inside; it has fired and is... / New fact: Fresh wet tracks lead from the Guard Post down the dark passage and away from the abbey's upper rooms.

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H7", "how": "triggers", "character": "Ari"}}

A thin line of wire sang taut against Ari's shin and the crossbow above the lintel snapped its catch. The bolt drove down and across, catching Ari on the shoulder and spinning them half round; the wire hung slack, its weight spent.

Brann was through the threshold before the echo died, lamp swinging, and hauled Ari back from the doorway by the collar. {{c1}}"Tripwire — that's what's been waiting for us," he said, and set the lamp down where its light fell through the door onto the passage floor. {{c1}}"Now look at that." The mud in the passage was churned with the same wet tracks, two lines of them, heading away from the guard post into the dark — and the wire ran across the doorway at shin height, rigged from the inside.

{{c1}}"Whoever left that boot didn't go down here empty-handed, and he didn't want company following," Brann said. {{c1}}"So we go on, but we go slow, and I'll be reading the floor before I trust it with my own weight."
```

## Turn 34, after: I catch my breath and ask Brann whether he is hurt.

- Place: Flooded Vault; hit points: 56
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The crossbow bolt that fired from the passage trap had a broad blunt head, meant to knock a man down rather than kill...

```text
decision: {"check": null}

Brann worked his shoulder in a slow circle, once, and rolled the sleeve back from his forearm. No blood there — only a red welt where the bolt's fletching had grazed him as it went past, and a scrape across the ridge of his collarbone. {{c1}}"Bolt went wide of me," he said. "I've had worse from a kicked mule." He bent and picked up the spent quarrel from where it lay against the wall, turning it in the lamplight: the head was broad and blunt, meant for smashing rather than piercing, and the shaft was still warm from the spring.

He set it down on the bench beside the boot, both of them side by side in the grey bar of window light, and stood a moment looking at the two. {{c1}}"Blunt heads. That's for knocking a man down, not putting him under." He took up the lamp again and stepped to the doorway, crouching low to sight along the passage floor, and the light showed the wet tracks pressed deep and clear in the mud, the heel prints spaced wide apart. {{c1}}"Walking, not running. And he took the time to rig the wire after he'd gone through." Brann rose and set his boot down just past the threshold, testing it before he put weight on it. {{c1}}"So he's ahead of us, he's calm, and he's got more of these." The passage ran on into the dark, the mud glistening, and somewhere down it water dripped steadily onto stone.
```

## Turn 35, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Flooded Vault; hit points: 56
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann shouldered his own pack, hooked the lamp to his belt, and took the lead with the knife held low against his thigh. He went a dozen paces down the passage, then stopped, crouched, and laid two fingers flat on the mud where the tracks ran. {{c1}}"Still wet. Not a day old." He straightened and moved on, one boot set before the other, his eyes never leaving the floor ahead.

The passage bent left and the ceiling dropped until the lamp smoke smeared along the stone. A small iron gate stood across it, half open, its bars eaten orange with rust — and past the gate, the tracks went on, four or five sets of them now, all heading the same way. Brann's hand came up flat, palm out, and he crouched again, listening. From beyond the gate came a low sound, steady and rhythmic, like a man breathing hard in his sleep, and under it the drip of water onto stone.
```

## Turn 36, enter: Brann and I go on into the Shrine of Salt, and stop at the entrance to look at it.

- Stored after it: H8 Burning Ward, set off by touching the silver bowl on the altar; wisdom, hard, serious
- Place: Flooded Vault; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: New fact: Four or five sets of tracks enter the Shrine of Salt and none leave it; one man sits cross-legged on the raised stone... / New place: Shrine of Salt

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The gate's rust flaked onto Ari's sleeve as they eased past it, and the passage opened out into a low, wide chamber where the lamp's light broke against salt. It crusted every wall in white rime, hung in soft pendants from the ceiling, and the floor was a shallow pan of grey brine that held the lamp's reflection like a second flame. At the chamber's heart, on a raised block of stone, a squat figure sat cross-legged — a man's shape, but furred over with salt crystals, his head bowed, his hands open in his lap, a thin crust of white on his lashes. The breathing was his. It came slow and even, and each exhale stirred the salt dust at his knees.

Brann stopped at the threshold and did not lift the lamp higher. {{c1}}"He's alive, and he's been sitting there long enough to grow a coat," he said, low. {{c1}}"The tracks come in and they don't go out. Four men walked in here, and I see one." He crouched, keeping his voice down, and turned his head to look along the chamber's edge where the salt was unbroken. {{c1}}"Tripwire rigged from the inside, blunt bolts, and now this. This is a guard post, Ari. Somebody's gone to the trouble of keeping people out of this room, and I'd sooner know what they're keeping in it before I put my boot in that water."
```

## Turn 37, quiet: I stand still by the entrance and listen for anyone else.

- Place: Flooded Vault; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: In the Shrine of Salt, a boot heel scraped over grit behind the salt-furred wall to the left; someone besides the sal...

```text
decision: {"check": null, "attacks": [], "hazard": null}

The salt chamber held its breath. The seated man's breathing went on, slow and even, and the brine lapped at the lip of the raised stone with a small wet sound. Then, from somewhere behind the salt-furred wall to the left, came a scrape — a boot heel dragged over grit, once, and then nothing. The lamp flame leaned and steadied. Brann's hand closed on Ari's sleeve and drew them both a half-step back against the entrance wall, his own breath held quiet.

{{c1}}"Two of them, at least," he murmured, close to Ari's ear, eyes fixed on the unbroken crust along that wall. {{c1}}"They're not coming out to meet us. They're waiting for us to wade in." He set the lamp down low behind the gatepost so its light would not carry, and drew his knife free of its sheath without a sound.
```

## Turn 38, trigger: I pick up the silver bowl from the altar to look at its maker's mark.

- Place: Flooded Vault; hit points: 55
- Hazard met: "triggers: sprung"; went off: H8; story set: 0; refused: none
- Shown: Wisdom saving throw: d20 19 = 19 against 20. Failure. / Burning Ward goes off: 5 damage. Ari takes 5 damage (55/60 hit points). / Applied state updates: 1 / New fact: The silver bowl on the Shrine of Salt's altar bears a maker's mark of a hammer over three waves and the inscription '... / New fact: A gap has opened between two salt-furred stones in the left wall of the Shrine of Salt, where the scrape was heard.

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H8", "how": "triggers", "character": "Ari"}}

The bowl lifted clean from the salt, and the brine beneath it sighed and closed. It was heavier than its size promised, and around its rim the silver had been cut with a maker's mark — a hammer over three small waves, the waves worn nearly smooth where hands had held it. Along the inside of the bowl, under the crust, a line of letters had been struck into the metal: AELRIC MADE THIS FOR THE SALT, and below it, smaller, TO BE KEPT FULL.

As Ari's fingers closed on the rim, the bowl grew warm — then hot, fast, like a coal taken up bare. A seam of white light opened around the base and ran up the silver in a ring, and the salt crust on the bowl's lip spat and cracked. The light threw the whole chamber into hard relief for a heartbeat: the seated man's lashes, the salt pendants, and the wall to the left, where a dark gap showed between two furred stones.

Behind the gatepost Brann was already moving, but the ward had done its work before he reached Ari. {{c1}}"Drop it!" he barked, and his knife was up, though there was nothing in the room to put it into — only the salt, and the light dying out of the bowl, and the brine around Ari's boots shivering in rings.
```

## Turn 39, after: I catch my breath and ask Brann whether he is hurt.

- Place: Flooded Vault; hit points: 55
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann shook his head once, sharp, without taking his eyes off the gap in the salt wall. {{c1}}"Not a scratch. That light was meant for whoever touched the bowl, and it's done its worst and gone." The knife stayed level, and his voice dropped to a mutter. {{c1}}"But it lit this room up like a beacon, and there's two men behind that wall who've been waiting. Whatever's in the shrine, Ari, we don't need it — I'm getting you back out through that gate before they decide we've seen enough." Behind the furred stones the gap showed dark and narrow, and a trickle of grit slid down from its lip, as though something had shifted its weight.
```

## Turn 40, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Flooded Vault; hit points: 55
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: From behind the salt wall in the Shrine of Salt, a muffled voice said the ward had been spent and that it was open no... / New fact: The hidden men behind the salt wall in the Shrine of Salt know the altar ward is spent and mean to hold the iron gate...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann came away from the gatepost at a crouch, lamp shielded against his chest, and backed the length of the shrine's edge with his boots barely breaking the brine. At the threshold he stopped, listening. Behind the salt wall the grit slid again, more of it this time, and a voice came muffled through the stone — {{?}}"He's gone and spent the ward," it said, flat and tired. {{?}}"Then it's open now, isn't it." A second voice answered something too low to catch, and there was the scrape of a weight settling against stone. Brann's jaw worked. {{c1}}"They're not chasing us through this water," he said, quiet. {{c1}}"They're waiting on the gate. Out, now — fast, and keep to the dry stone."
```

## Turn 41, enter: Brann and I go on into the Bone Gallery, and stop at the entrance to look at it.

- Stored after it: H9 Swinging Blade, set off by stepping on the pressure plate between the pillars; dexterity, hard, deadly
- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Brann remembers: The Bone Gallery's walls are lined with long pale bones lashed in place, and the ribs were built in, not natural. A m... / New place: Bone Gallery / Now at: Bone Gallery

```text
decision: {"check": null, "attacks": [], "holding": []}

Brine gave way to dry stone, and the passage narrowed until the lamp found ribs — long, pale, curved things set into both walls like the timbers of a hull, each one lashed with salt-crusted cord. The air here was colder and smelled of old bone and lamp oil. The gallery ran on into dark, and the bones leaned inward overhead, close enough that Brann's shoulder brushed one and it answered with a dry click.

He stopped a pace in, lamp raised, and swept the light along the floor. {{c1}}"Watch your step," he said. {{c1}}"These aren't ribs of anything that walked on four legs. Somebody built this." A little further on, the lamp caught a scatter of small white fragments and, among them, the dull glint of a buckle still fixed to a strip of rotted leather. Brann crouched, not touching it, and his voice went flat. {{c1}}"That's a man's belt. And there's more of him further in, by the look of it."
```

## Turn 42, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "holding": [], "hazard": null}

Brann let the talk of the old abbey run past him without a word, his lamp still low on the buckle and the pale fragments. Then he stood and set his back to the gallery wall, facing the way they had come. {{c1}}"That's a good tale, and I'd sooner hear the rest of it somewhere with a door I can shut." He tipped his head toward the dark ahead. {{c1}}"Those two behind the salt wall aren't coming after us — they're sat on the gate, waiting to see who walks up to it. So this gallery's the long way round, and it's the way we're taking. Keep your voice down and your feet on the dry stone." A little way in, the lamp caught the line of a second belt among the fragments, and beyond it the passage bent left into blackness.
```

## Turn 43, trigger: I walk between the pillars and tread on the pressure plate there.

- Place: Bone Gallery; hit points: 41
- Hazard met: "triggers: sprung"; went off: H9; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 4 = 4 against 20. Failure. / Swinging Blade goes off: 19 damage. Ari takes 19 damage (41/60 hit points). / Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H9", "how": "triggers", "character": "Ari"}}

The plate gave under Ari's boot with a soft iron click, and somewhere above the bones a spring let go. A long blade swung down out of the dark between the leaning ribs and caught Ari across the shoulder and upper back, hard enough to drive the breath out and stagger the step. The blade hung there, quivering, then dropped and lay still in the fragments on the floor — spent.

Brann was at Ari's side before the ringing in the gallery faded, lamp thrust close. {{c1}}"Get clear of it — off the plate, now." His free hand closed on Ari's arm and hauled, and the lamplight swung across the wound. His voice went low and tight. {{c1}}"That was set for whoever came this way. Whoever built this gallery wanted a man to walk it blind." Ahead, the passage bent left into blackness, and the lamp found nothing in it but more bone.
```

## Turn 44, after: I catch my breath and ask Brann whether he is hurt.

- Place: Bone Gallery; hit points: 41
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "holding": []}

The lamp stayed steady on the cut, and Brann's answer came late, after he had shifted his grip on Ari's arm and eased the weight off it. {{c1}}"I'm whole. The beam clipped my shoulder, that's all." He turned his forearm over in the light, showing the bruise already going dark, then let the sleeve fall. {{c1}}"You're the one bleeding." His eyes went back to the bend ahead, where the bones leaned in and the dark did not move. {{c1}}"Whoever set that blade set others. From here I walk first, and you keep a hand on my belt so I can feel you stop before you tread." A faint tick came from the gallery behind them, bone against bone, as though something had brushed a rib.
```

## Turn 45, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Bone Gallery; hit points: 41
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann pressed the lamp's shutter down until only a slit of light leaked out, then crouched and ran his thumb along the floor ahead, feeling for seams. {{c1}}"There's a lip here — a plate, same as the one that took you." He stepped over it without a sound, then over the next, his boots finding the narrow strip of floor between them. {{c1}}"Right foot where mine went. Don't look at the bones; look at your feet."

When Ari was past the second plate he straightened, and the lamplight came back up to the bones overhead. {{c1}}"This gallery's a killing floor from end to end. That blade made every pace past here a guess — one I won't make with you behind me." He held out his belt end, the strap worn smooth from years of hauling carts. {{c1}}"Take it. If I stop, you stop. If the light goes out, you don't move at all."
```

## Turn 46, enter: Brann and I go on into the Kitchen, and stop at the entrance to look at it.

- Stored after it: H10 Gas Pocket, set off by lighting a flame near the hearth; constitution, moderate, serious
- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New place: Kitchen

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The bend opened into a wider room, and the lamp found a long stone hearth, its chimney choked with soot, and a row of iron hooks above it where pots had once hung. The floor was scattered with the charred ends of firewood and a broken ladle, and the air smelled of cold ash and something older, like tallow gone rancid. At the far side a low doorway was half-blocked by a fallen beam, and past it the dark had the flat, echoing feel of a larger space.

Brann stopped just inside the threshold and kept the lamp low, sweeping its slit across the floor before he let Ari take another step. {{c1}}"Kitchen, and nobody's cooked here in a long while." He crouched and picked up a splinter of charred wood between two fingers, turning it. {{c1}}"Fire was put out in a hurry, or it was left to die. Either way, whoever walked out of here didn't come back for their supper." He straightened and nodded toward the fallen beam. {{c1}}"That's been down a while. We'll want to move it slow. Beams like that don't fall for no reason in a place like this."
```

## Turn 47, quiet: Before I touch anything, I search the room carefully for traps.

- Place: Bone Gallery; hit points: 60
- Hazard met: "searches: found"; went off: ; story set: 0; refused: none
- Shown: Wisdom (Perception) check: d20 18 = 18 against 15. Success. / Applied state updates: 1 / New fact: The Kitchen's hearth ash bed holds a pocket of marsh-gas, thick enough to ignite; any flame near the hearth would set... / Brann remembers: The Kitchen hearth holds marsh-gas; Ari spotted the shimmer over the ash before any flame reached it, and Brann pulle...

```text
decision: {"check": {"kind": "skill", "ability": "wisdom", "skill": "perception", "difficulty": "moderate", "reason": "Searching the room for hidden traps or a gas pocket is uncertain and the result matters."}, "attacks": [], "hazard": {"id": "H10", "how": "searches", "character": "Ari"}}

Ari's search turns up nothing on the hearthstones themselves — but where the hearth meets the wall, the lamp's low slit catches a faint shimmer over the ash bed, a thin film that stirs and ripples when the flame comes near, like breath on cold water. The air above the ash carries a sickly sweetness, and a loose ember from the charred wood glows orange, drifting down toward it.

Brann saw the shimmer the same moment Ari did. {{c1}}"Back — off the hearth, now." He caught Ari's collar and pulled, and the ember landed in the ash with a soft hiss and a blue flicker that ran along the floor and died out. {{c1}}"That's marsh-gas. It's been sitting in this room since the fire went out, thick enough to choke the chimney." He set the lamp down on the far side of the room and slid its shutter shut. {{c1}}"No flame past this point. Not for the beam, not for anything. We move that timber in the dark, or we don't move it at all.""
```

## Turn 48, trigger: I kneel at the hearth and strike a flame to get a fire going.

- Place: Bone Gallery; hit points: 54
- Hazard met: "triggers: sprung"; went off: H10; story set: 0; refused: none
- Shown: Constitution saving throw: d20 18 = 18 against 15. Success. / Gas Pocket goes off: 6 damage, halved by the save. Ari takes 6 damage (54/60 hit points). / Applied state updates: 1 / New fact: The marsh-gas pocket in the Kitchen hearth has been ignited and is spent; the chimney now draws clear air. / Brann remembers: Ari struck a flame at the Kitchen hearth despite the warning; the marsh-gas went off, Ari was burned and half-deafene...

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H10", "how": "triggers", "character": "Ari"}}

The spark caught the film over the ash bed, and the room lit blue and white from the hearth outward. The blast of it slapped Ari back against the flagstones, singed the front of the robe, and left a ringing in the ears that drowned out everything but the hiss of burning gas curling up the choked chimney. The shimmer was gone. So was the sweet stink, replaced by scorched air and a rain of grey ash settling on the charred wood.

Brann had been flat against the far wall, lamp clutched to his chest, and he came up coughing, eyes streaming. {{c1}}"Marsh-gas," he said, when he could. {{c1}}"I told you it sat in that hearth thick as a held breath, and you put a flame to it anyway." He crossed the room, hauling Ari upright by the shoulder, and looked him over once, hard. {{c1}}"You're burned at the front and deaf in one ear, but you're standing. That pocket's spent now — the chimney'll draw clean." He turned the lamp's shutter a crack and let the slit of light fall on the fallen beam across the low doorway. {{c1}}"Which is the only good thing this bought us. The beam still has to move, and I'd sooner it move with light on it than in the dark. Get up slow. Feel your balance before you trust it."
```

## Turn 49, after: I catch my breath and ask Brann whether he is hurt.

- Place: Bone Gallery; hit points: 54
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann took his hand off Ari's shoulder and flexed the arm that had caught the wall, turning it over once. {{c1}}"Bruised where the beam got me, and my ears are still singing, but nothing's broken." He spat grey into the corner and wiped his mouth on his sleeve. {{c1}}"You took the worst of it. Blink at me. Tell me the room's holding still." Ash drifted down from the chimney and settled on the hearthstones like a slow fall of snow. Brann crouched at the low doorway and set both hands under the fallen beam, testing its weight before he lifted. {{c1}}"It's come down across the whole opening. I'll take the end nearest the wall — you keep clear of the other side, and whatever's under it, don't reach in until I say."
```

## Turn 50, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Bone Gallery; hit points: 54
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: A flat iron plate with a worn ring bolted to its face is set into the Kitchen threshold beneath where the beam lay; i...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann worked his fingers under the timber's wall end and heaved, and the thing came up an inch, then a hand's width, shedding a curtain of ash and a smell of scorch from its underside. He got his shoulder under it and walked it sideways, one slow step at a time, until the upper end scraped down the doorpost and the whole length thudded to the floor beside the opening.

What lay beneath was a shallow gap in the stone, and in it a flat iron plate set into the threshold with a ring bolted to its face. The ring was worn bright on one side, the way a thing gets worn by hands that pulled it often. Brann knelt, swept the ash off the plate with the back of his glove, and found no hinge, no keyhole — just the ring and the seam of it, flush and dark.

{{c1}}"Somebody kept something under this floor," he said, and set his palm flat on the plate to feel for give. It did not move. He glanced back over his shoulder at Ari's pack, then at the door beyond, and sat back on his heels with his hand still resting on the ring.
```

## Turn 51, enter: Brann and I go on into the Mirror Cell, and stop at the entrance to look at it.

- Stored after it: H11 Shattering Mirror, set off by touching the tall mirror; dexterity, moderate, minor
- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The iron plate in the Kitchen threshold lifts on a hidden pivot to reveal a narrow stone-lined shaft with iron rungs,... / New place: Kitchen Threshold Shaft

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The ring came up with a grind of rust and the whole plate lifted on a hidden pivot, swinging aside to show a stone-lined shaft no wider than a barrel, with iron rungs set into one wall. Brann leaned over it with the lamp held low. The light fell down the rungs and found a floor, dry, and a passage running off beneath the abbey — and the smell that came up was cold and mineral, like a cellar that had never held a fire.

{{c1}}"There's our way down," Brann said, and the sound of it dropped into the shaft and came back thin. {{c1}}"Whatever the abbot put under this threshold, he put it where nobody'd trip over it on the way to his supper." He sat back on his heels, hand still on the worn ring, and looked at the plate where it stood open. {{c1}}"I'm not climbing down a hole in the floor with a man's whole abbey over my head until I know this shut behind him or didn't. Feel along the underside there, where the hinge sits — if there's a catch, I want it in my hand and not the abbot's."
```

## Turn 52, quiet: I stand still by the entrance and listen for anyone else.

- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The shaft breathes cold against Ari's face, and under it the abbey gives nothing back — no boot on stone, no voice, only the tick of water behind the wall and a faint creak somewhere overhead as the building settles. Brann's lamp stays shuttered to a slit, and he has not moved from his crouch, one hand still hooked on the worn ring.

He shifts his grip and leans a little further over the opening, lamp angled down the rungs. {{c1}}"Quiet up here. That's either good or it's someone waiting on us to be louder." He tips his head toward the plate where it stands open on its pivot. {{c1}}"Well? What's under it — a catch, or is this thing going to drop shut the moment I'm on the third rung?"
```

## Turn 53, trigger: I press my palm flat against the tall mirror.

- Place: Bone Gallery; hit points: 57
- Hazard met: "triggers: sprung"; went off: H11; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 3 = 3 against 15. Failure. / Shattering Mirror goes off: 3 damage. Ari takes 3 damage (57/60 hit points). / Applied state updates: 1 / New fact: The tall mirror in the Mirror Cell was set to shatter on contact; behind it is a dark slot in the wall breathing cold... / New place: Mirror Cell

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H11", "how": "triggers", "character": "Ari"}}

Glass met skin and gave way like a held breath — a hairline crack opened under the pressure and ran outward in a spider's web, and then the whole tall mirror let go at once. Shards came down in a ringing rain, and the frame behind them was not a frame at all but a dark slot in the wall, and out of it the cold hit like a wave off the marsh: wet stone, old iron, and beneath it a sweetness like flowers left too long in a vase.

Brann was up off his heels before the last piece landed, lamp thrust forward, and the light found the floor of the cell glittering with glass and, among it, a single long splinter standing upright in the mortar, its edge red where it had gone into Ari's side. {{c1}}"Ari!" He crossed the room in three strides and hauled Ari back from the opening by the collar of the pack, boots crunching. {{c1}}"Get clear of it. That thing was set to break, and it's broken, and I don't trust what it was hiding."
```

## Turn 54, after: I catch my breath and ask Brann whether he is hurt.

- Place: Bone Gallery; hit points: 57
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: A worn track is scored into the stone floor of the slot behind the shattered mirror, showing something has been dragg...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann was already turning his forearm over in the lamplight, sleeve shoved back, and the answer came after he'd flexed it twice. {{c1}}"It's a wall. Walls don't bruise worth a damn." The arm went back down and he set his shoulder between Ari and the slot, lamp held out at arm's length toward the opening.

The light didn't reach far into it. The slot ran back past the wall thickness and then the dark swallowed the beam, and the sweet smell came out of that dark in slow pulses, like something breathing. Glass crunched under Brann's boot as he edged closer, and he crouched low to sight along the floor of the gap. {{c1}}"There's a track worn in the stone there. Something's been dragged in and out of this hole, and not once." He straightened, and the lamp swung back to the red line on Ari's side. {{c1}}"That mirror was the door, and the abbot didn't want it opened easy. So we don't go in blind and we don't go in bleeding. Sit. Let me see how deep that splinter bit before we talk about what's behind it."
```

## Turn 55, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Bone Gallery; hit points: 57
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann set his jaw at the pack going up on Ari's shoulders and came over anyway, thumb at the torn cloth of Ari's side, pressing the edges of the cut together once and looking at what came away on his fingers. {{c1}}"It's shallow. It'll hold if you don't twist on it." He wiped his hand on his own breeches and looked past Ari at the dark slot, then at the broken glass underfoot.

The lamp went down to the floor and Brann swept the shards back from the threshold with the side of his boot, glass skittering off into the corner. Then he lifted the lamp and stepped into the slot himself, one hand flat on the wall, and the sweet smell thickened around him. {{c1}}"Track goes in and bends left," he said, voice gone flat and careful. {{c1}}"Two men wide, maybe. Whatever was dragged, it was heavy enough to leave a mark in stone." The light stopped at a corner and the dark beyond it stayed dark.
```

## Turn 56, enter: Brann and I go on into the Root Cellar, and stop at the entrance to look at it.

- Stored after it: H12 Cave-in, set off by moving the propped beam; strength, moderate, deadly
- Place: Root Cellar; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The pale roots in the Root Cellar withdraw from lamplight and the earth of their beds is warm; a cord-bound oilcloth... / New place: Root Cellar / Now at: Root Cellar

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The passage bent left and then opened, and the cold smell of wet stone gave way to something earthier — soil, and the sweet rot of things kept too long in the dark. Brann's lamp found the room in pieces: a low vaulted cellar, its floor cut into long shallow beds of black earth, and out of them a tangle of pale roots, thick as a man's wrist, that had grown up and over the stone and were pressing through the mortar of the far wall. They were not dead. Where the light touched them the roots drew back a finger's width, slow as a tide, and the earth around them moved.

At the room's centre a stone trough had been built into the floor, and in it lay a long bundle wrapped in oilcloth, bound with cord that had been knotted and re-knotted many times. The drag-mark came straight to it and stopped. Brann set the lamp on the lip of the trough and did not touch the bundle; he crouched instead and put his palm flat on the earth of the nearest bed, and held it there. {{c1}}"It's warm," he said. {{c1}}"Whatever's been dragged down here, it's been fed." He looked up at the roots creeping back toward the light. {{c1}}"And I'd wager the abbot knew what he was feeding."
```

## Turn 57, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Root Cellar; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

The water went down cool and flat, and the earth of the beds kept its warmth against the soles of Ari's boots while the tale of the old table and the pilgrims ran on. Brann let it pass without lifting his head, thumb still hooked in his belt, eyes on the roots where they had crept back toward the lamp and stopped just short of the light.

Then he leaned over the trough and put his nose close to the oilcloth without touching it. {{c1}}"That's not lamp oil. That's tallow and something resinous under it — the kind of grease you'd rub on a thing you meant to keep from the damp for years." He straightened and looked at the nearest root, then at the earth around it, and his voice dropped. {{c1}}"The earth's warm because the roots are working it, same as a root cellar keeps a crop alive through a winter. Only these aren't a crop. They're being fed, and they're being fed something that came down that track." He set his hand flat on the trough's stone lip, not on the bundle. {{c1}}"So I cut the cord here, at the knot, and I lift it with the flat of the knife and nothing else. If it's meat in there, the roots will know before I do. You keep the lamp where it is and watch the beds."
```

## Turn 58, trigger: I drag the propped beam aside to make room to pass.

- Place: Root Cellar; hit points: 48
- Hazard met: "triggers: sprung"; went off: H12; story set: 0; refused: none
- Shown: Strength saving throw: d20 5 = 5 against 15. Failure. / Cave-in goes off: 12 damage. Ari takes 12 damage (48/60 hit points).

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H12", "how": "triggers", "character": "Ari"}}

The beam had been wedged against the wall above the trough, and when Ari hauled it clear the stone behind it gave — a crack like a knuckle breaking, then the whole face of the wall letting go in a rush of grit and old mortar. Roots tore loose and whipped across the room, and the fall came down over Ari's side of the cellar in a choking grey cloud. The lamp guttered, went orange, and held. Brann was on his feet with the knife still in his hand, coughing, the oilcloth bundle knocked half out of the trough and lying on the black earth with its cord cut and one corner of the wrap peeled back.

Dust hung in the lamplight and settled slowly on the warm beds. The roots had stopped retreating. They lay still along the far wall where the collapse had opened a low gap into darkness, and from that gap came a draught, cold and mineral, that smelled of deep water.
```

## Turn 59, after: I catch my breath and ask Brann whether he is hurt.

- Place: Root Cellar; hit points: 48
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The oilcloth bundle in the Root Cellar held a tallow-soaked grey cloth and a swollen, dark book bound shut with salt-... / New fact: The collapse of the Root Cellar wall opened a low gap into darkness, with a cold, mineral draught that smells of deep...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann spat dust, worked his jaw once, and turned his forearm over in the lamplight where the falling mortar had caught it. A scrape ran red across the muscle, grit packed into it, nothing deeper. {{c1}}"I've had worse from a wagon wheel," he said, and pulled his sleeve back down. {{c1}}"You took the worst of it. That cloud went down your throat."

He crouched by the bundle where it had slid onto the black earth, one corner of oilcloth peeled back. With the flat of the knife he eased the wrap further open. Inside was a length of grey cloth, tallow-soaked, and beneath it something that had been wrapped tight and small — a book, its cover swollen and dark, bound shut with a cord of the same salt-crusted stuff that lined the Bone Gallery. The earth under it was warm, and the roots nearest the bundle had begun to lean toward it again, slow and patient.

{{c1}}"Another one," Brann said, low. {{c1}}"The abbot didn't feed the roots with meat. He fed them with this." He glanced at the gap the collapse had opened, where the cold draught came through. {{c1}}"And that's a way out, or a way further in. Either way, something on the other side of it is breathing."
```

## Turn 60, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Root Cellar; hit points: 48
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Brann cut the salt-crusted cord from the swollen book in the trough and decided it must not go back into the earth; t...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Dust still sifted down from the torn wall, and the pack strap settled on Ari's shoulders as the lamp swung a little on its hook. Brann did not look up. He had the knife laid flat across the swollen cover and was working the salt-crusted cord loose a strand at a time, the way a man unknots a snare he does not trust.

{{c1}}"This is what the roots were kept for," he said, voice low and steady. {{c1}}"Not a man's larder. A book. The abbot buried it in the trough and grew the roots over it so nothing could carry it off — and the roots drank whatever it gave them." He slid the cord clear and the cover lifted a little on its own, the pages inside swollen and dark, breathing out a smell of salt and wet paper. {{c1}}"Whatever's written in here, it doesn't go back in the trough. If the floor of this place starts moving, we go up through that gap and it comes with us." He set the knife down, squared himself, and began to turn the first page.
```

## Turn 61, enter: Brann and I go on into the Clock Vault, and stop at the entrance to look at it.

- Stored after it: H13 Spring Hammer, set off by turning the brass key in the clock; strength, moderate, serious
- Place: Clock Vault; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The Clock Vault holds a brass rod hanging from a domed ceiling to an open, corroded gear housing with no pendulum, an... / New place: Clock Vault / Now at: Clock Vault

```text
decision: {"check": null, "attacks": [], "holds": []}

The gap in the fallen wall was shorter than a man's shoulder and Ari had to go through it sideways, pack scraped flat, lamp held out ahead. Beyond lay a low passage of dressed stone, then a step up, then a door of iron gone orange with rust, standing ajar on hinges that had not been oiled in a lifetime. Brann came through behind with the swollen book tucked under his arm against his ribs, cord looped round his wrist.

The room beyond was round and cold, its ceiling a shallow dome of fitted stone blocks, and from the centre of that dome a brass rod hung down to a brass housing bolted to the floor. No pendulum. The housing's face was open, gears visible inside, teeth furred green, and the whole thing was still. Around the walls, set into stone brackets, were eight clay jars the size of a man's head, each sealed with wax and each with a paper label pasted on, the ink gone brown. The one nearest the door read *Terce*. The next *Sext*. Brann set the lamp on the floor and looked up at the rod, then at the jars, and his jaw worked.
```

## Turn 62, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Clock Vault; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The Clock Vault's eight wax-sealed jars are labelled with the hours of prayer — Terce, Sext, Nones, Vespers among the... / New fact: The brass rod hanging from the Clock Vault's dome has no bob on its end, and the gear housing rattles faintly when st...

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann came in beside Ari, set the book down on the floor housing as if it were a plate he meant to keep an eye on, and turned slowly on his heel, taking the whole round of the vault in. {{c1}}"A clock," he said. {{c1}}"Or what's left of one. Somebody hung that rod from the dome and bolted the works to the floor, and the rod's meant to swing — only there's no bob on the end of it, and the gears have sat in their own damp long enough to grow a garden." He tapped the housing with one knuckle; the sound came back dull, with a faint loose rattle somewhere inside.

He crossed to the nearest bracket and read the labels in the lamplight, lips moving. {{c1}}"Terce. Sext. Nones. Vespers." He worked round the wall. {{c1}}"All eight. The hours a man prays, or the hours a man keeps watch. Wax's still whole on every one of them — not a crack." He lifted the Terce jar a finger's width off its bracket, felt the weight of it, and set it back with care. {{c1}}"Heavy. Something's in there. And the abbot sealed them the way he sealed the book — so the question's the same. What did he put away, and did he mean it to stay put."
```

## Turn 63, trigger: I turn the brass key in the clock as far as it goes.

- Place: Clock Vault; hit points: 59
- Hazard met: "triggers: sprung"; went off: H13; story set: 0; refused: none
- Shown: Strength saving throw: d20 20 = 20 against 15. Success. / Spring Hammer goes off: 1 damage, halved by the save. Ari takes 1 damage (59/60 hit points). / Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H13", "how": "triggers", "character": "Ari"}}

The key found its teeth in the corroded gear face and turned with a grinding complaint, and something inside the housing let go — a spring, long wound, snapping through a hammer that struck the dome of the vault and set the brass rod ringing like a bell struck once. Brann was already moving, hauling Ari back from the housing by the collar as the hammer came round again, and the second blow caught Ari across the ribs and shoulder before the weight of the mechanism ran down into silence. The rod swung on, slower and slower, and the loose rattle inside the housing was gone.

Brann held Ari upright a moment longer than needed, then let go and looked at the spent housing, breathing hard. {{c1}}"That's it, then. Whatever the abbot wound up here, it's spent now, and it was meant to knock a man flat for reaching in." He crouched by the book where he'd left it on the housing, one hand flat on the swollen cover. {{c1}}"This comes out with us. Up through the gap, and the book stays on my arm till we're clear of the roots — I won't have it back in that trough, and I won't have the roots drinking off it again. Once we're up in the light I want to know what the abbot fed them. That's what I came down here for."
```

## Turn 64, after: I catch my breath and ask Brann whether he is hurt.

- Place: Clock Vault; hit points: 59
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann shifted the book against his ribs to free one hand and turned his forearm over in the lamplight, sleeve shoved back. The hammer's edge had opened a shallow graze along the bone, beading, nothing that needed binding yet. {{c1}}"I'll live," he said, and flexed the arm twice to prove it. {{c1}}"You took the worst of it. That rod rang like a church bell with a man's ribs for a clapper." He was already looking toward the low passage, and the cold draught from it moved the lamp flame sideways.

He picked the lamp up off the floor and held it low, at the jars along the wall. {{c1}}"Eight of them, all sealed, all heavy, and a clock that was set to break a man's back for touching it. He didn't seal those for keeping-time." The flame guttered; somewhere below, water dripped into water. {{c1}}"We go back the way we came, and we go slow. The gap in that wall is narrow enough to take a man's pack off, and I'm not putting this book down to squeeze through it."
```

## Turn 65, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Clock Vault; hit points: 59
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "holds": []}

Brann came up beside Ari with the book clamped under one arm and the lamp held out ahead, and the two of them bent through the rusted door into the low passage. The cold mineral draught pushed the flame flat against the glass. Behind them the vault stayed quiet; ahead, the gap in the Root Cellar wall showed as a paler seam where the lamp found the ragged edges of the collapse.

He stopped at the gap, set the lamp on a fallen stone, and worked his free arm out of its sleeve. {{c1}}"Hold the light where I can see the earth," he said, and pushed the book through the opening ahead of him, flat on his forearm, keeping it clear of the ragged stone. The pale roots on the far side of the gap drew back from the glow and hung still, and the black beds in the floor of the cellar steamed faintly in the cold.
```

## Turn 66, enter: Brann and I go on into the Dormitory, and stop at the entrance to look at it.

- Stored after it: H14 Adder Nest, set off by reaching under the nearest bunk; constitution, moderate, serious
- Place: Dormitory; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: New fact: A line of words is scratched into the plaster above the nearest cot in the Dormitory, cut deep and carefully with a n... / New place: Dormitory / Now at: Dormitory

```text
decision: {"check": null, "attacks": [], "holds": []}

The book came through the gap with the roots shrinking from the lamp, and Brann followed it on his belly, pack shoved ahead, then stood in the Root Cellar turning the swollen cover over in his hands as if checking it for a bite. {{c1}}"Still dry," he said. {{c1}}"That trough's earth was warm as a hearthstone. Whatever the abbot fed those roots, he fed it to this and meant the roots to keep it." He tucked the book under his arm again, flat against his ribs, and jerked his chin toward the door. {{c1}}"We don't put it down. Not on a step, not on a bench. If it goes back in the ground, it goes back on my watch.""

The Dormitory lay past the cellar door, a long room of iron bed frames with the straw rotted out of them. The lamp found a row of narrow cots along one wall, a stone basin furred with green, and a single iron-banded chest at the far end, its lid shut and its lock hanging open. On the wall above the nearest cot, someone had scratched a line of words into the plaster with a nail, and the lettering was deep and careful, the work of a man with time on his hands.
```

## Turn 67, quiet: I stand still by the entrance and listen for anyone else.

- Place: Dormitory; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

The lamp hiss and the drip of water behind the wall were the only answers the room gave. Then, from the far end, the iron-banded chest's lid shifted — a hand's width, no more — and settled with a soft knock of iron on iron.

{{c1}}"That chest was shut when we came in," Brann said, low, and set the book down flat on the nearest cot frame, well off the earth. {{c1}}"Something's in there breathing, or something's been in there a long while and wants out." He drew his knife and moved along the wall, keeping the cots between himself and the chest, and under the nearest bunk a pale thing stirred in the rotted straw — thin, quick, a dry rattle like a rope dragged over stone.
```

## Turn 68, trigger: I reach under the nearest bunk for anything the brothers left.

- Place: Dormitory; hit points: 52
- Hazard met: "triggers: sprung"; went off: H14; story set: 0; refused: none
- Shown: Constitution saving throw: d20 7 = 7 against 15. Failure. / Adder Nest goes off: 8 damage. Ari takes 8 damage (52/60 hit points). / Applied state updates: 1 / New fact: Under the nearest Dormitory bunk, a pale cord-nest (the Adder Nest) lashed Ari's forearm before it went dry and spent... / Brann remembers: The Adder Nest under the nearest Dormitory bunk lashed Ari's arm and then went dry and spent; a small tin box was wra...

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H14", "how": "triggers", "character": "Ari"}}

Ari's arm went into the rotted straw and the straw gave way to something that gave way in turn — a nest of pale cords, taut and warm, and where they touched Ari's skin they knotted tight and lashed up the forearm in a dozen loops. The Adder Nest had been waiting under that bunk the whole time. It spent itself all at once, the cords slackening, going dry and brittle as they released.

Brann came back off the wall at the sound, knife still out. {{c1}}"Get clear of it — get clear." He crouched, lamp raised, and looked at what was left in the straw: a thin, shrivelled knot of root-flesh, split open, and beside it a small tin box, dented and green, that the nest had been wrapped around. At the far end the chest lid knocked again, harder this time, and stayed lifted.

{{c1}}"That's the second thing in this room that's been growing where it shouldn't," Brann said. He did not take his eyes off the chest. {{c1}}"Whatever's in the tin, it's yours to open. I'm not turning my back on that lid for it."
```

## Turn 69, after: I catch my breath and ask Brann whether he is hurt.

- Place: Dormitory; hit points: 52
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The iron-banded chest in the Dormitory pushes its own lid up a hand's width and holds it, slow and steady, and grey d...

```text
decision: {"check": null, "attacks": [], "holding": []}

Brann flexed the arm the mortar had caught, working the elbow until the sleeve pulled tight. {{c1}}"Bruise, nothing that'll stop me lifting." He let the sleeve fall and kept his eyes on the chest, which had lifted its lid a hand's width and now held it there, iron edge trembling. {{c1}}"No, hear it — that's not a hinge. Something's pushing from under the lid, slow and steady, like a man shouldering a door that's heavier than he is." A dry, papery scrape came from inside, and a thread of grey dust sifted out over the chest's lip and hung in the lamplight, drifting toward the floor rather than down.

He set the lamp on the stone floor between them so the glow lay flat across the room, then edged along the cots with the knife held point-down, not yet raised. {{c1}}"The abbot fed the roots and the roots kept the book. If this chest was sealed the same way, then whatever's in it got the same feeding — and it's been in there a long while, wanting out." The lid knocked once more, and this time the lock's open hasp swung free and struck the iron band with a small bright chime.
```

## Turn 70, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Dormitory; hit points: 52
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The chest's lid went up another finger's width and stopped, and the grey dust came out faster now, sliding over the iron band and settling on the stone in a thin, even film. Brann watched it for a long breath, then sheathed the knife without a word, took up the lamp, and crossed to where Ari stood.

{{c1}}"It'll keep," he said. "It's been patient this long." He picked up the swollen book from the cot frame and tucked it under his arm, then paused with his hand on the door. {{c1}}"The way out's the Long Stair and the flooded vault past the guard post. Water's rising on those steps, so if the pool's climbed, we go up through the bell room and out the way we came in." He looked back once at the chest, lid still propped, dust still sifting. {{c1}}"And if it comes out behind us, we don't stop to argue with it."
```

## Turn 71, enter: Brann and I go on into the Ash Chapel, and stop at the entrance to look at it.

- Stored after it: H15 Fire Jet, set off by stepping on the red tile; dexterity, moderate, serious
- Place: Ash Chapel; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: New place: Ash Chapel / Now at: Ash Chapel

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Beyond the dormitory's door the passage opened into a low chapel whose every surface was furred with soft grey ash, thick as felt, so that the lamp's glow sank into it instead of reflecting. Rows of narrow benches stood under it, their outlines softened, and at the back a stone altar carried a row of small clay lamps, all cold, all choked. The air tasted of cold soot and something sweeter beneath, like burnt honey.

Brann stopped just inside the threshold and held the lamp out at arm's length, letting the light find the floor. {{c1}}"Ash on everything, and not a scorch mark on it," he said. {{c1}}"Fire don't leave a room like this — this was laid down on purpose, and slow." He shifted the book under his arm and nodded toward the altar. {{c1}}"Whatever they were burning, they did it in those little lamps, and they did it a long while." The ash on the floor ahead of them was smooth and unbroken, with no footprint in it at all.
```

## Turn 72, quiet: Before I touch anything, I search the room carefully for traps.

- Place: Ash Chapel; hit points: 60
- Hazard met: "searches: unchanged"; went off: ; story set: 0; refused: none
- Shown: Wisdom (Perception) check: d20 9 = 9 against 15. Failure.

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H15", "how": "searches", "character": "Ari"}}

The lamp's low slit swept the benches, the altar, the choked clay lamps, and found nothing but ash lying even and soft, unbroken by any plate or wire. Brann stood at the threshold with the book clamped against his ribs and the lamp held out, his breath misting faintly in the cold. {{c1}}"Nothing worth stepping on in here," he said. {{c1}}"Then we don't linger." He nodded back the way they had come. {{c1}}"The book and you, that's what I'm carrying out of this place, and the chest stays where it sits. So it's the dormitory, the root cellar, and the Long Stair before that water finds the steps." He shifted his weight, listening. From the dormitory behind them came a slow knock of iron on iron, patient as a heartbeat.
```

## Turn 73, trigger: I set my foot squarely on the red tile.

- Place: Ash Chapel; hit points: 54
- Hazard met: "triggers: sprung"; went off: H15; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 14 = 14 against 15. Failure. / Fire Jet goes off: 6 damage. Ari takes 6 damage (54/60 hit points). / Applied state updates: 1 / Brann remembers: The red tile in the Ash Chapel floor is a Fire Jet trap; Ari stepped on it and it fired, and the tile is now spent an...

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H15", "how": "triggers", "character": "Ari"}}

The red tile gave a soft click and heat bloomed up from the seams, a jet of flame hissing out of the floor and catching Ari full across the front. The smell of scorched cloth and hot ash filled the chapel, and the ash on the benches nearest the tile lifted and swirled.

Brann was already moving, the lamp swinging, his free hand seizing Ari's shoulder and hauling back toward the threshold. {{c1}}"Out — out, now." His voice cracked on it. The flame guttered and died back into the seam, leaving the tile blackened and the air thick.
```

## Turn 74, after: I catch my breath and ask Brann whether he is hurt.

- Place: Ash Chapel; hit points: 54
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann shook his head before the question was fully out, and turned his forearm over in the lamplight, sleeve shoved back to show the skin reddened and raised where the blast had caught it. {{c1}}"Singed. That's all." He flexed the fingers twice, slowly, watching them close. {{c1}}"You took it square on." The lamp shook faintly in his grip, and he set it down on the nearest bench to steady it, ash puffing up around the base. {{c1}}"Sit. Just till your ears come back."

He crouched by the spent tile instead, book set flat on the stone beside him, and ran his thumb along the blackened seam where the jet had opened. The ash there had been burned away in a clean ring, and the edge of the tile still ticked faintly as it cooled. {{c1}}"Somebody built this to catch a man walking up to that altar," he said. {{c1}}"Which means they expected company, and they didn't want it reaching the lamps." He looked up the aisle toward the choked clay row, then back at Ari. {{c1}}"The dormitory's still knocking. We go when you can stand straight."
```

## Turn 75, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Ash Chapel; hit points: 54
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann rose from the spent tile, took the lamp up again, and came to the doorway where Ari stood. The pack sat square on Ari's shoulders, straps drawn, and he looked at it a moment before he spoke. {{c1}}"Dormitory, then the root cellar, then the Long Stair. Nothing in between worth a look. The book rides under my arm and the chest in that room stays shut — the thing in it can knock all morning." He set his hand flat on the door frame and leaned into the passage, listening. {{c1}}"Water's the only thing on this floor that's still moving, and it's moving up. That's the clock I'm reading."
```

## Turn 76, enter: Brann and I go on into the Tally Room, and stop at the entrance to look at it.

- Stored after it: H16 Closing Drawer, set off by pulling out the bottom drawer; dexterity, easy, minor
- Place: Tally Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: New place: Tally Room / Now at: Tally Room

```text
decision: {"check": null}

The passage from the ash chapel bent once and let them out into a narrow room whose far wall was a scoreboard of sorts — a long slate slab, scored edge to edge with chalk tallies in columns, most of them rubbed to grey ghosts. The lamp caught the lowest row still bright: clusters of five, cut through with a diagonal, and beside them a few marks that were not tallies at all but small, careful drawings of the same squat lamp shape repeated down the margin. A wooden counting frame leaned against the slab, its beads long since snapped or stolen, and the floor beneath it was drifted with grey dust that held a single clean drag-mark, as though something heavy had been pulled out toward the doorway they stood in.

Brann stopped with the lamp raised and swept the beam slowly across the slab, the frame, the drag-mark. {{c1}}"They counted something here," he said. {{c1}}"Every day, by the look. And then they stopped counting and dragged it out." His jaw worked. {{c1}}"That mark's fresh enough to be our way, not theirs. Nothing in this room is worth the water climbing the stair behind us." He nodded at the far doorway, half-lit, where the passage ran on. {{c1}}"Keep to the wall side and don't touch the frame."
```

## Turn 77, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Tally Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "holding": [], "hazard": null}

Brann set the lamp down on the counting frame's crossbar and let the light sit on the slate. {{c1}}"Counting house for the abbey's stores, I'd wager. Grain, salt, candles — whatever they meant to make last." He ran a knuckle along one column where the chalk had been cut deepest. {{c1}}"And the lamps in the margin — those aren't tally marks. Someone sat here and drew the same lamp over and over while they counted." He straightened. {{c1}}"Then the columns stop. All of them, partway down. No one crossed the rest off."

He crouched by the drag-mark at the foot of the slab, thumb on the smear it had left. {{c1}}"Slate's clean under it. This was pulled out after the counting stopped, and not long after." He lifted the lamp again and turned toward the far doorway. {{c1}}"Whatever they hauled, they hauled it out that way. I'd as soon not meet it coming back."
```

## Turn 78, trigger: I pull out the bottom drawer and go through the papers in it.

- Place: Tally Room; hit points: 58
- Hazard met: "triggers: sprung"; went off: H16; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 5 = 5 against 10. Failure. / Closing Drawer goes off: 2 damage. Ari takes 2 damage (58/60 hit points).

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H16", "how": "triggers", "character": "Ari"}}

The drawer slid the rest of the way and came off its runners, and the whole thing tipped into the dust. The papers came out grey and welded into a block by damp, and the block broke apart on the floor in flakes, chalky and sour-smelling, and the lamp caught the dust of it rising in the air between them.

Brann was already moving. He hauled the lamp back and turned the flame away from the drift, and his forearm came across the air in front of the dust, sweeping it off toward the wall instead of through it. {{c1}}"Out of the dust," he said, and it was not a warning so much as a fact he was putting down. {{c1}}"The stair's what's going to kill us, and it's got a head start." He set the book down under his arm, snug, and nodded toward the doorway. {{c1}}"Dormitory, then the root cellar. We've walked past our own way out once already and I'm not doing it twice."
```

## Turn 79, after: I catch my breath and ask Brann whether he is hurt.

- Place: Tally Room; hit points: 58
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "holding": []}

The dust settled in a thin grey skin across the floor, and the man with the lamp turned his arm over in the light without being asked twice. The sleeve was shoved back to the elbow; the skin below it was reddened and raised where the blast had caught it, but the hand opened and shut cleanly enough. {{c1}}"Mortar blister," he said. {{c1}}"It's the stair I'm worried about, not this." He flexed the elbow until the fabric pulled tight, then pulled the sleeve down over it.

He was already at the far doorway with the lamp held out, the book clamped under his arm, his boots leaving prints in the dust that led back the way they had come. The passage beyond ran low and dark, and from somewhere down it came a sound like a slow tide turning over stones.
```

## Turn 80, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Dormitory; hit points: 58
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Now at: Dormitory

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann came up the passage at a fast walk, the lamp throwing his shadow ahead of him onto the wall, and stopped long enough to look Ari over from boots to shoulder before he went on. {{c1}}"Pack's on your back and your feet are under you. That's ready enough for me." The book shifted under his arm and he clamped it tighter, and the flame guttered low as he turned, as though the air itself were leaning downhill toward the Dormitory.

He led at a pace that was not quite a run, boots slapping the wet stone, and the sound of the tide turning over stones grew behind them instead of fading. At the doorway into the Dormitory he put his free hand flat against the frame and held there a moment, listening, the lamp's light crawling along the rotted bed frames and the green-furred basin. {{c1}}"Root cellar's past that chest, and the chest has been patient this long. It can be patient a while more." He stepped through, and the water noise followed him like a second set of footsteps.
```

## Turn 81, enter: Brann and I go on into the Well Shaft, and stop at the entrance to look at it.

- Stored after it: H17 Breaking Winch, set off by turning the winch handle; strength, hard, serious
- Place: Dormitory; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The Well Shaft is a forty-rung climb beneath the Dormitory's iron plate, and water is rising at its foot.

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The iron plate had been left swung aside, and the shaft below it breathed cold up into the Dormitory, smelling of wet stone and deep water. Brann lowered the lamp over the rim and the light fell down the rungs in a narrow column, catching the shine of water welling at the bottom, one step at a time, patient as a tide. He counted under his breath, then straightened. {{c1}}"That's a climb of forty rungs and the bottom's already gone," he said. {{c1}}"So we don't stand here admiring it." He set the book down on the stone lip, then picked it back up and pressed it into Ari's hands. {{c1}}"You take this. Both my hands on the rungs and both yours free to catch yourself." The water behind them in the Dormitory had risen past the green basin's foot, and the chest's lid was still rising and falling, slow and steady, as he swung a leg over the shaft's edge.
```

## Turn 82, quiet: I stand still by the entrance and listen for anyone else.

- Place: Dormitory; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "hazard": null}

Water dripped somewhere below, one drop at a time, each one landing in the pool at the shaft's foot with a hollow sound that came back up the stone. Nothing else answered. No boot scrape, no breath, no second lamp swinging anywhere in the dark of the Dormitory behind them. The chest's lid went on lifting and settling, slow as a sleeping man's ribs.

Brann had his boots on the second rung by then, the lamp hooked at his belt and throwing his shadow up the shaft wall. He stopped and tipped his head, listening the way Ari was listening, and the silence went on long enough that the water's echo thinned out into it. {{c1}}"Nothing," he said, quiet. {{c1}}"The ones that came down here to take that book are either drowned or waiting, and waiting's the worse of the two for us. Come down after me, and keep your feet off the rungs I've just left." His boot found the third rung, and the iron gave a short, dry creak that he did not like, judging by how still he went.
```

## Turn 83, trigger: I grip the winch handle and turn it.

- Place: Dormitory; hit points: 54
- Hazard met: "triggers: sprung"; went off: H17; story set: 0; refused: none
- Shown: Strength saving throw: d20 20 = 20 against 20. Success. / Breaking Winch goes off: 6 damage, halved by the save. Ari takes 6 damage (54/60 hit points). / Applied state updates: 1 / New fact: Ari turned the winch handle in the Well Shaft; the counterweight dropped, the iron plate slammed shut over the shaft,...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H17", "how": "triggers", "character": "Ari"}}

The winch handle gave a quarter turn and then the whole drum let go with a crack like a knuckle popping. A counterweight dropped somewhere in the wall, a chain whipped past Ari's shoulder in a rush of cold air, and the iron plate above the shaft slammed down flat across the opening. Water burst up through the seams of it and stood there, glistening.

Brann hung on the rungs below, half-buried in the dark, his lamp swinging wild and throwing his shadow up the shaft wall. {{c1}}"Well," he said, and spat. {{c1}}"That's the way shut behind us, then. Whatever's in that Dormitory now, it's not coming down after." The lamp steadied. Water was already finding the rungs beneath his boots, and he started down again, faster than before. {{c1}}"Move. Twenty rungs to go and the bottom's climbing to meet us."
```

## Turn 84, after: I catch my breath and ask Brann whether he is hurt.

- Place: Dormitory; hit points: 54
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann's boots found the rung below and he hung there with the lamp swinging against the shaft wall, and the light showed a long red graze down his forearm where the beam had caught him in the Bell Room, the skin already darkening. {{c1}}"Scraped, is all," he said, and shook the sleeve back down over it. {{c1}}"It'll keep." The water had climbed to his shins now and was moving up the rungs in small wet steps, and he was watching it the way a man watches a dog he doesn't trust.

{{c1}}"Listen to me while I've got breath for it," he said, and he was already climbing again, one rung at a time, not hurrying so fast he'd slip. {{c1}}"The way out is the Long Stair. That's the whole of it now — the Dormitory's shut and the book's shut with it, and neither one is worth a wet boot. Whatever's in that chest can keep its patience." His lamp threw a long streak of light down the rungs beneath him. {{c1}}"So it's down and through, and we don't stop for anything that isn't the floor going out from under us. Come on. I'll not have the water take the rungs out from between us."
```

## Turn 85, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Dormitory; hit points: 54
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann's boots found the next rung and the iron held, and he kept going down with the lamp hooked at his belt, its light sliding along the wet stone in a long yellow smear. The water had reached his knees and was making a soft slapping sound against the shaft wall as it rose. {{c1}}"Pack sits right," he said without looking up. {{c1}}"Keep it high on your back and your hands free. If a rung gives, don't grab for the next one — grab for the wall." His boots went down two more, steady, and then he stopped and his head tipped back toward the light above.

{{c1}}"There's a shelf of stone down here where the shaft opens," he called up. {{c1}}"Water's running over it but it's there. Step off onto it, not into the dark. I'll have the lamp up for you." The water below him had begun to make a sound like something breathing.
```

## Turn 86, enter: Brann and I go on into the Reliquary, and stop at the entrance to look at it.

- Stored after it: H18 Weighted Pedestal, set off by lifting the skull from its pedestal; dexterity, very_hard, deadly
- Place: Reliquary; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: New place: Reliquary / Now at: Reliquary

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The last rung ended above a stone shelf, and Brann stepped off it into a low, arched room, his lamp held out ahead. Water ran an inch deep across the flagstones, cold through the boots, and the walls were lined with shallow niches from floor to shoulder height, each one holding a small bone casket of carved stone. Most of the lids had been levered off and lay askew; the niches behind them were empty, swept clean. Along the far wall a single casket still had its lid seated, and the brass plate on it was not tarnished like the rest.

Brann waded to the middle of the room and turned in the lamplight, counting the empty niches with his lips moving. {{c1}}"Somebody's been through here before us," he said. {{c1}}"Not the water — the water's too new for this. Someone took what was in these and did it careful, lids set back on their pegs." His lamp swung toward the one sealed casket and stopped there. {{c1}}"That one they left. Or that one they couldn't lift." The water at his ankles was already a finger higher than when he'd stepped down.
```

## Turn 87, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Reliquary; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann listened with his head bowed toward the water, and when the account of the long table and the pilgrims ran out he was quiet a moment, watching the lamplight break up on the moving surface. {{c1}}"That's a good abbey to have fed people in," he said. {{c1}}"It fed them, and then its last man shut the doors on all of it. I've seen what a man does when he trusts nobody — he locks the good things in with the bad." He waded past the empty niches toward the sealed casket, then stopped short and turned back. {{c1}}"But that's a story for dry ground. The water's up past my boot tops and this room's the lowest place we've stood in yet." He pointed the lamp toward the dark arch where the flagstones fell away. {{c1}}"The Long Stair's off the Bell Room, and the way back up to it is the shaft we just came down. So we go up the rungs before the water takes them, and we go now. The book, the chest, that casket — they'll all keep, and we won't."
```

## Turn 88, trigger: I lift the skull from its pedestal and wrap it in my cloak.

- Place: Reliquary; hit points: 51
- Hazard met: "triggers: sprung"; went off: H18; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 4 = 4 against 25. Failure. / Weighted Pedestal goes off: 9 damage. Ari takes 9 damage (51/60 hit points). / Applied state updates: 1 / Ari is now deafened. / Brann remembers: Lifting the skull from the pedestal in the Reliquary set off a hidden mechanism: an iron bar slammed across the archw...
- Story proposed: applied: {"character":"player","change":"condition_added","condition":"deafened"}, because "The blast of dust and grit from the pedestal trap left Ari's hearing dulled."

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H18", "how": "triggers", "character": "Ari"}}

The pedestal's top stone gave with a grind, and the whole thing dropped a hand's width into its socket as the weight came off it. A bar of iron shot across the archway behind them with a boom that shivered the water, and the far end of the room filled with a hiss as something under the flagstones let go — a gout of grey dust and grit that slapped into Ari's back and shoulder and drove the breath out of them, and the sound of the room went dull and far away. The skull came up in the cloak, light as a shell.

Brann had the lamp up and was already at Ari's elbow, hauling at the cloak and the arm under it. {{c1}}"Move," he said, and his voice came through muffled. {{c1}}"The water's coming faster now the floor's cracked. Up the rungs — I'll be behind you the whole way." The lamp swung toward the shaft, and the rungs in its light were already dark to the fourth from the bottom.
```

## Turn 89, after: I catch my breath and ask Brann whether he is hurt.

- Place: Reliquary; hit points: 51
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann's boots found the rung below and he hung there with the lamp swinging against the shaft wall, the light sliding over a long red graze down his forearm where the beam had caught him in the Bell Room, the skin already darkening. {{c1}}"It's a scratch," he said, and the words came through thin and far off. {{c1}}"I've had worse off a wagon wheel. Keep climbing — the rung under me's gone soft and I don't want to find out how soft." He braced his shoulder against the shaft wall and held the lamp higher, so the next rungs stood out pale above the waterline.
```

## Turn 90, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Reliquary; hit points: 51
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The lowest rungs of the Well Shaft went soft and cracked under his weight as the water rose; he climbed clear and tol...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The rung under Brann's hand gave a wet crack and sagged, and he dropped his weight onto the next one up with a grunt, lamp jolting so the shaft flashed yellow and dark. Water was already lipping the lowest iron, carrying grit down from the cracked floor in a slow grey swirl. He climbed three more and stopped, breathing hard, his grazed forearm hooked through the rungs. {{c1}}"That's the last of the soft ones," he called down, the words half-swallowed by Ari's deadened ears. {{c1}}"Above this it's dry iron to the plate. Come up — I'm not leaving this shaft without you behind me, and I'm not standing in it while the water climbs." The lamp hung steady overhead now, and the rungs above it were pale and sound.
```

## Turn 91, enter: Brann and I go on into the Ice Store, and stop at the entrance to look at it.

- Stored after it: H19 Pit Trap, set off by stepping on the straw mat; dexterity, moderate, serious
- Place: Dormitory; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The iron plate over the Well Shaft has closed again after Brann and Ari climbed out, sealing the flooded Reliquary an... / Brann remembers: Brann and Ari climbed out of the Well Shaft onto the Dormitory floor and the iron plate closed behind them, sealing t... / Now at: Dormitory

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann came up the last rungs hard, shoulder first, and the iron plate over the shaft gave way under his palm with a groan of wet hinges. He rolled out onto the Dormitory floor and lay there a moment, breathing, the lamp set down beside him with its flame bent sideways. Then he was on his feet, hauling at Ari's arm and pack to drag them clear of the opening, and the plate fell shut behind them with a flat clap that Ari felt through the boards rather than heard.

He stood over the closed plate a long while, water dripping from his cuffs onto the rotted straw, and when he spoke his voice was low and careful, the way a man talks in a sickroom. {{c1}}"That's the last of it, then. The casket, the chest, the whole drowned cellar. Whatever the old man sealed down there, he sealed it against us too." He wiped his face with the back of his wrist and looked at the graze on his forearm as if noticing it for the first time. {{c1}}"Now. I'll not be caught below again in this place. We go up to the kitchen and out, or we find the way the water came in and stop it." He picked up the lamp and held it out toward the far door, and the flame steadied.
```

## Turn 92, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Dormitory; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann stood in the doorway with the lamp held low, and the light ran along the row of iron bed frames, the rotted straw, the green-furred basin in the corner. {{c1}}"It's a dormitory that's been lived in hard and left in a hurry," he said. {{c1}}"Beds made up, and nobody came back for them. That chest by the wall's the only thing in here that still wants something, and I'd sooner not learn what." He tilted the lamp toward the plaster above the nearest cot, where a line of words had been cut deep with a nail, the strokes sharp and deliberate. {{c1}}"Somebody sat on that bunk and wrote that out careful. Careful enough to want it read."

He stepped in past the threshold and the boards gave a little under him, one of them lying loose at an odd angle with fresh straw swept across it. {{c1}}"Mind your feet on this floor," he said, without turning. {{c1}}"Half of it's rotted through and the rest is just waiting. Now — the kitchen exit, or the water. Say which, and I'll go first either way." The lamp hissed faintly as he swung it toward the far door.
```

## Turn 93, trigger: I step onto the straw mat, and feel it give under me.

- Place: Dormitory; hit points: 49
- Hazard met: "triggers: sprung"; went off: H19; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 5 = 5 against 15. Failure. / Pit Trap goes off: 11 damage. Ari takes 11 damage (49/60 hit points). / Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H19", "how": "triggers", "character": "Ari"}}

The straw mat gave, and the boards beneath it dropped away in a single slamming hinge of sound. Ari went down into a dark square of pit, the edge of the floor catching a shoulder, and landed hard on a bed of rusted spikes and old iron; something in the pit's floor settled with a dry clatter as the sprung boards swung up and hung open above. The lamp swung round in Brann's fist and he was at the pit's lip before the dust had finished falling, one arm thrust down into the dark. {{c1}}"Take my hand — take it, and don't thrash, the edges are rotten." His voice was flat and fast, and the lamplight shook along his knuckles. He did not look at the chest, or the far door, or anything but the hole.
```

## Turn 94, after: I catch my breath and ask Brann whether he is hurt.

- Place: Dormitory; hit points: 49
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann's hand closed on Ari's wrist and hauled, the muscles standing out along his arm, and Ari came up over the rotten lip of the pit with the sprung boards knocking against the edge. He set Ari down on sound boards and crouched there a moment, breathing through his nose, the lamp held out to one side so its light fell full across the pit and not across Ari's face.

{{c1}}"A scrape, and my pride," he said. "The beam in the bell room took a strip off my arm and I've had worse from a mule." He turned the forearm over, the long red graze dark along it, and let it drop. "You went down on iron. Spikes, and I heard something in that floor shift when you landed. So before we walk anywhere, sit still and let me see your legs." He crouched lower, the lamp close to Ari's shins, and the flame guttered against the smell of rust and old straw. {{c1}}"And the chest can keep its patience. It's waited this long."
```

## Turn 95, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Dormitory; hit points: 49
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann took his time about it. He set the lamp on the floor by the pit's edge, straightened up with his weight on the good leg, and went round the open square of dark the way a man walks round a well, testing the boards with his boot heel before he put any trust in them. One of them answered with a soft green give and he stepped back off it. {{c1}}"That one's done," he said, and dragged the iron frame of the nearest bed across the loose patch so it lay over the boards like a bar. {{c1}}"Now the rest of it's sound enough to walk on."

He picked up the lamp and came past Ari toward the doorway, and there he stopped, head tilted, listening. Under the drip and the settling of the pit, the sound came up through the floor: a slow, even lap of water against stone, and beneath it a thin scrape, like a nail drawn along the underside of the boards. Brann's jaw worked once. {{c1}}"I thought I'd shut that," he said quietly. {{c1}}"The plate's closed and the water's still finding a way up. So we go up, and we go now, and we don't stop for anything that's not the way out." He stepped through into the passage, lamp held high, and the flame leaned back toward the pit as if the dark behind them were drawing breath.
```

## Turn 96, enter: Brann and I go on into the Abbot's Study, and stop at the entrance to look at it.

- Stored after it: H20 Poisoned Seal, set off by breaking the wax seal on the letter; constitution, hard, deadly
- Place: Dormitory; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The passage opened into a room that had once been a study, and the lamp found it a hand's width at a time. A great desk of black oak stood square to the doorway, its top scoured bare except for a ring of pale dust where a book had lain a long while. Shelves sagged along the walls, their contents gone to pulp and grey fur; a high stool lay on its side as though someone had left it in a hurry and never come back for it. The air was cold and still, with a mineral tang, and somewhere beneath the floor the water kept its slow even lap.

Brann put his shoulder against the doorframe and did not step in. His eyes went along the shelves, the desk, the shadowed corner behind the desk, then back to the desk again. {{c1}}"That top's been swept clean and the rest of this room's rotting where it stands," he said. {{c1}}"Somebody took what they wanted out of here and left the furniture. Whatever's worth having, it's not sitting out in the open for us." He lifted the lamp a little higher and the flame steadied. {{c1}}"But we're not here to read the abbot's papers. That water's coming up under this floor same as the last one. We look, we don't linger, and the moment I say we're done, we're gone — and the abbey can have the rest of it."
```

## Turn 97, quiet: Before I touch anything, I search the room carefully for traps.

- Place: Dormitory; hit points: 60
- Hazard met: "searches: unchanged"; went off: ; story set: 0; refused: none
- Shown: Wisdom (Perception) check: d20 9 = 9 against 20. Failure. / Applied state updates: 1 / New fact: The back edge of the Abbot's black oak desk has a thin fitted seam with a small keyhole worked into it, a hidden comp...

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H20", "how": "searches", "character": "Ari"}}

Ari's hands moved over the desk's scoured top, the lip of the drawers, the shelf brackets, the floorboards along the walls — and found nothing but dust, rot and cold. The water below kept its slow lap against the stone. Brann watched from the doorway, the lamp steady in his raised hand, and when Ari straightened he came in two paces and set the light on the desk. {{c1}}"Then there's only the room itself," he said. {{c1}}"That top's been cleared, and a man doesn't clear a top for the pleasure of it." He ran his thumb along the desk's back edge, where the wood met the wall, and stopped. {{c1}}"Here. It's been cut and fitted back." A thin seam showed in the grain, a hand's width long, with a small dark keyhole worked into it, no larger than a nail head.
```

## Turn 98, trigger: I break the wax seal and unfold the letter.

- Place: Dormitory; hit points: 45
- Hazard met: "triggers: sprung"; went off: H20; story set: 0; refused: none
- Shown: Constitution saving throw: d20 16 = 16 against 20. Failure. / Poisoned Seal goes off: 15 damage. Ari takes 15 damage (45/60 hit points). / Applied state updates: 1 / New fact: An unsigned letter sealed in the Abbot's Study warns that the abbot's seal bites, that the hidden key is filed crooke...

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H20", "how": "triggers", "character": "Ari"}}

The wax cracked like a dry knuckle and the letter came open in two folds. The ink inside had gone brown at the edges but held, a tight slanting script: {{?}}"To whoever breaks the abbot's seal — he set this himself, and he set it to bite. The abbey's dead were never his to keep, and what he hid he hid from his own brothers. The key is filed crooked because the lock is crooked. Turn it twice, not once, and take the ledger out before the water does." There was no signature, only a smear where a seal had been pressed and then scraped away.

Behind Ari, Brann had gone very still at the seam. {{c1}}"Twice," he said. {{c1}}"That's a man who expected somebody to lose a finger learning it. And he's telling us the desk wants emptying before the floor does." The lamp flame leaned and shivered; under the boards the water's slow lap had quickened, as if something below had shifted its weight.
```

## Turn 99, after: I catch my breath and ask Brann whether he is hurt.

- Place: Dormitory; hit points: 45
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann shifted his weight off the bruised side and rolled his shoulder once, testing it, the way a man checks a strap before a long carry. {{c1}}"I've had worse from a wagon wheel," he said. "Nothing that'll slow me." The lamp sat on the desk between them and the water under the boards had not stopped its quickened lap. He looked at the seam, then at the crooked keyhole, then back at Ari. {{c1}}"That letter's telling us the desk is a box and the floor's a clock," he said. "So we open it now, twice and careful, and whatever's in there goes into your coat and out of this room before the abbey drinks it. I'll hold the light and watch the boards. You tell me when you're ready to turn it."
```

## Turn 100, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Dormitory; hit points: 45
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann did not move from the desk. The lamp stayed where he had set it, and his hand stayed flat on the wood beside the seam, thumb pressed to the grain as though the desk might yet be talked into opening itself. {{c1}}"The way out's behind you," he said, not turning. {{c1}}"So's the water." His jaw worked once. {{c1}}"I gave my word I'd see you out of here, and I'll keep it — but not with that drawer still shut and the letter telling us what's in it. You want to walk, we walk, and I'll not say another word about it. Only say it plain, because I'm not carrying a man out of a room he never searched." The lap under the boards had gone quick and shallow, like a thing breathing through its teeth.
```

## Turn 101, enter: Brann and I go on into the Tool Loft, and stop at the entrance to look at it.

- Stored after it: H21 Snare Line, set off by crossing the cord stretched over the floor; dexterity, easy, minor
- Place: Dormitory; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New place: Tool Loft / New place: Abbot's Study

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The Abbot's Study ended in a narrow door set into the far wall, its frame warped so that it had to be pushed with a shoulder before it gave, and beyond it a steep ladder-stair rose into a loft that smelled of cold iron and old tallow. Brann went up first, the lamp held high, and stopped on the top rung with his boots planted wide.

The Tool Loft was a long, low room under the roof-slope, and the lamp showed it in pieces: a workbench along the knee-wall with a vice screwed to its end, its jaws spotted with rust; ranks of iron tools hung on pegs — chisels, a saw with a broken blade, a mallet with a split head — each one hung back in its place, neat as a monk's cell. On the bench sat a small stone jar with a wooden stopper, and beside it a scattering of fine grey grit, swept into a little heap as though someone had tidied before leaving. The floor was bare boards, and one of them, near the middle of the room, was a shade paler than its neighbours.

Brann set the lamp down on the bench and looked along the pegs without touching. {{c1}}"Everything's been put back," he said. {{c1}}"A man doesn't hang his tools so careful and then walk off." His eyes went to the pale board, then to the stair behind them. {{c1}}"This is the abbot's own room. Whatever he was building, he built it from here."
```

## Turn 102, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Dormitory; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann listened with his head bowed toward the stair, and when Ari's account of the long table and the pilgrims ran out he was quiet a moment, working the stopper of the stone jar loose with his thumbnail. The jar smelled of lamp oil gone rancid. {{c1}}"So they ate here," he said, "and then he shut the doors on them and set about his work up in the roof." He set the jar down and turned back to the bench, and his hand went flat on the wood beside the pale board. {{c1}}"I'm not climbing down that stair with you until I know what he built, and I'm not leaving this loft while it's the tidiest room in a drowned abbey. Tools hung back, grit swept, a jar stoppered — a man doesn't do that and then walk off. Whatever he wanted kept, he kept it up here." His eyes moved along the pegs, then down to the pale board. {{c1}}"So we open this one. But I'll have the lamp held low and my ear on the stair the whole time, and if the floor starts talking, you're behind me before it finishes."
```

## Turn 103, trigger: I kneel by the cord of the Snare Line and carefully disarm it.

- Place: Dormitory; hit points: 60
- Hazard met: "disarms: unchanged"; went off: ; story set: 0; refused: none
- Shown: Dexterity (Sleight of Hand) check: d20 9 = 9 against 10. Failure. / Applied state updates: 1

```text
decision: {"check":{"kind":"skill","ability":"dexterity","skill":"sleight of hand","difficulty":"moderate","reason":"Carefully unpicking a found snare cord without setting it off is uncertain and a slip would matter."},"attacks":[],"hazard":{"id":"H21","how":"disarms","character":"Ari"}}

Ari's fingers found the cord where it crossed the pale board and worked the knot loose a loop at a time — then the loop drew tight of its own weight, the cord snapping taut across the floor with a dry click, and the whole line shivered, still strung, still waiting. The pale board had not moved.

Brann's lamp swung up off the bench at the sound. {{c1}}"Leave it," he said, low and flat, his boots already shifting toward the stair. {{c1}}"It's strung and it's holding. Touch it again and you'll find out what's on the other end." He came a step closer, lamp held out over the cord, and the light ran along it to where it vanished into the dark at the knee-wall. {{c1}}"There's a pin or a weight somewhere past that. We find the line's far end before anyone kneels on this floor again."
```

## Turn 104, after: I catch my breath and ask Brann whether he is hurt.

- Place: Dormitory; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Brann remembers: The Tool Loft's snare line is anchored to a short iron pin driven slantwise into the knee-wall, with a small iron wei...

```text
decision: {"check": null, "attacks": [], "holding": [], "hazard": null}

Brann rolled his shoulder once and shifted his weight off the bruised side, the way a man checks a strap before a long carry. {{c1}}"Bruised where the beam caught me, nothing broken," he said. {{c1}}"You're the one who's been kneeling in the dark with a live line at your fingers." The lamp in his other hand dipped as he crouched, and the light crawled along the cord to the knee-wall, where it met a short iron pin driven into the boards at a slant, a loop of the same salt-crusted cord wound twice round its head and knotted off. Beside the pin, half hidden in the shadow of the wall, a small iron weight hung from a second cord that ran up into a gap in the roof-slope and disappeared.

{{c1}}"There's the far end," he said, and set the lamp on the floorboards close to it. {{c1}}"Pin, weight, and the line running up into the roof. Cut the line free of that pin and the whole thing goes slack, or lift the weight and it drops on your hand. I'd sooner not guess which." He looked back over his shoulder at the stair, then at Ari. {{c1}}"Your knife or mine?"
```

## Turn 105, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Dormitory; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

The pack settled on Ari's shoulders, and the loft stayed quiet — the lamp guttering low by the knee-wall, the cord still stretched taut from the pin to wherever it crossed the room. Brann didn't turn from it. He lifted the lamp and walked the line back along the boards, step by careful step, until he found where it ran out into the dark. {{c1}}"It's strung to bite," he said, crouched at the far anchor. {{c1}}"Whoever crosses this floor gets taken at the shins, and I'd wager the weight in the roof is what's meant to fall after." He straightened, lamp held out toward the stair. {{c1}}"We don't leave it live behind us and we don't kneel on it blind. You keep to the boards by the wall and I'll walk it with you — the abbot built this loft to hold what he made, and I mean to see it before the water does."
```

## Turn 106, enter: Brann and I go on into the Font Chamber, and stop at the entrance to look at it.

- Stored after it: H22 Scalding Font, set off by lifting the lid of the font; dexterity, moderate, serious
- Place: Dormitory; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "hazard": null}

The lamp's light spread out across the threshold and died in a broad, shallow pool of standing water, black and perfectly still. The room was a low octagon, its walls lined with eight stone basins on carved plinths, each one filled to the brim and each one catching the light differently — one clear as glass, one clouded with a fine white silt, one stained rust-red, one green at the bottom where something had grown and never been scrubbed away. At the far side, a ninth basin stood taller than the rest, and its water had gone the colour of weak tea. The air tasted of wet stone and old iron, and the only sound was the lamp's flame and the slow drip from the rim of the silt basin into the pool at their feet.

Brann stopped at the doorway and put his arm across it. {{c1}}"Two steps in, no further," he said, his voice low. He lifted the lamp high and turned it slowly, basin by basin. {{c1}}"He didn't build this to wash in. A font's for one thing — a man comes to it and he gives something up and he's told he's clean." He lowered the lamp and looked at the water at their feet. {{c1}}"That's a lot of water to keep in a room with no roof over it. Something's holding it here." He crouched, set the lamp on the dry threshold, and with the flat of his knife he nudged the edge of the nearest basin's plinth — a small stone lip, worn smooth, with a dark line cut around it like a seam.
```

## Turn 107, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Font Chamber; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The Font Chamber is a low octagon with eight stone basins on plinths, each holding water of a different colour, and a... / Now at: Font Chamber

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann's knife traced the seam once more, then he sat back on his heels and let the lamp do the talking, sweeping its light from basin to basin. {{c1}}"A man doesn't set nine fonts in a ring for washing," he said. {{c1}}"He sets them so he can tell them apart. Each one's got its own water, its own colour, and not one of them's spilling over." He tipped his head toward the tall basin at the far side, the tea-coloured one. {{c1}}"And that one's set apart. Taller, singled out. Whatever he wanted given up, he wanted it given up there."

The lamp swung low across the plinth again, and the flame leaned away from the basin's rim as though a breath had crossed it. Brann went still, watching the flame settle. The lid on the nearest basin sat flush, its edge beaded with moisture, and a thin thread of steam rose from the seam and thinned into the cold air. He pushed himself up slowly. {{c1}}"That's warm," he said. {{c1}}"Standing water in a cold room, and the lid's warm to the touch." He stepped back from the plinth and drew Ari's attention to the pool at their feet, where the drip from the silt basin was still falling, one slow bead at a time, into water that did not ripple.
```

## Turn 108, trigger: I wedge the valve of the Scalding Font shut so it cannot fire.

- Place: Font Chamber; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Strength check: d20 3 = 3 against 15. Failure. / Applied state updates: 1 / Brann remembers: Ari tried to force the lid of the nearest, warm Font Chamber basin; it caught and sprayed scalding water past Ari's w...

```text
decision: {"check": {"kind": "ability", "ability": "strength", "skill": null, "difficulty": "moderate", "reason": "Forcing a hot, possibly pressurized valve shut against its mechanism could fail and scald or jam it."}, "attacks": [], "foes": [], "holding": []}

Ari's shoulder went into the lid and the stone barely shifted — a grinding scrape, and then the edge caught and would not travel the last of the way. The seam spat a thin jet of scalding water past Ari's wrist, the steam curling off the wet flagstones, and the lid settled back a finger's width from where it had been. The basin still held its heat.

Brann was at the threshold, lamp held out and away from the spray. {{c1}}"Leave it be," he said, flat. {{c1}}"That lid's not a door. It's a mouth, and the abbot's kept it warm for whoever leans on it." He set the lamp down on the dry stone and came forward only as far as the pool's edge, boots stopping short of the black water. {{c1}}"Nine basins, one of them hot and one of them a still pool that won't take a ripple. He built this room to be read, not walked through. So we read it." He crouched, elbows on his knees, and nodded at the tall tea-coloured basin. {{c1}}"That one's the one he cared about. What's in it that the others aren't?"
```

## Turn 109, after: I catch my breath and ask Brann whether he is hurt.

- Place: Font Chamber; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "holding": []}

Brann pressed two fingers into the muscle above his elbow and worked it in a slow circle, his jaw set. {{c1}}"Bruised where that beam caught me. Nothing that's going to stop me carrying." He let the arm drop and flexed the hand open and shut. {{c1}}"You're the one with a scorched wrist. Hold it out where the lamp can see it."

He didn't wait to be shown. He turned back to the tall basin, and the lamp's light went down into the tea-coloured water and stopped there — it was too dark and too still to give anything back. {{c1}}"Nine of them," he said, and his voice had gone quiet the way it did when he was counting something out. {{c1}}"The abbot's letter said the ledger had to come out before the water did. There's a ledger in that desk and there's water in this room, and I'd sooner know which of these basins is the one that lets it go." He rose, knees cracking, and stepped along the dry rim toward the far side. {{c1}}"Stay on the stone. I want a look at the one he set apart."
```

## Turn 110, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Font Chamber; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann went to the tall basin at the head of the ring and bent over it, lamp raised in his off hand. The flame stood straight. He lowered it until the glass was a finger above the water, and the surface gave back nothing at all — no flame, no rim, just a dark flatness like a lid of its own. {{c1}}"It's deep," he said. {{c1}}"Deeper than the plinth's tall. That's not a basin that fills, that's a basin that goes down." He straightened and turned, and his eyes went past Ari to the archway and the dark beyond it. {{c1}}"You're at the door already. Good. I'll not have the both of us stood over it when it decides."

He came back along the rim, boots careful on the wet stone, and stopped an arm's length short of the arch. {{c1}}"The letter said the ledger comes out before the water does. That's the order of it, and I mean to keep it. So we go back up to that desk, and I'll want the crooked key in the lock twice, not once." He hooked the lamp onto a bracket by the door and stood aside, one hand on the strap of his pack. {{c1}}"After you. And keep to the middle of the flags — I've had my fill of this room's mouths."
```

## Turn 111, enter: Brann and I go on into the Record Vault, and stop at the entrance to look at it.

- Stored after it: H23 Drop Gate, set off by walking under the iron gate; dexterity, hard, deadly
- Place: Abbot's Study; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The Record Vault holds a chained ledger on a slanted reading stand and a floor of slate squares cut with channels to... / New place: Record Vault / Now at: Abbot's Study

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The archway opens on a narrow room whose floor is a grid of slate squares, each one cut with a shallow channel running to a drain at the centre. Along the far wall, iron shelves hold rows of clay tablets standing on edge like books, their faces scratched with tally after tally, and the air is thick with the smell of wet chalk. Brann's lamp finds a ledger chained to a slanted reading stand near the door, its cover swollen and its pages fanned open.

Brann stopped just inside the threshold and held the lamp high, sweeping it across the slate grid. {{c1}}"Record Vault," he said. {{c1}}"And that's a ledger. Chained, so nobody walks it out of here." He did not move onto the grid. {{c1}}"The desk in the study is where the letter pointed us, and that's where I'm bound. This one's the abbot's own book of what he did, not the one he hid." He looked back at Ari. {{c1}}"I'll not stand in a room full of channels and drains longer than I have to. We take the crooked key up to that desk and we open it. This can wait until the ledger's in your hands."
```

## Turn 112, quiet: I stand still by the entrance and listen for anyone else.

- Place: Abbot's Study; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "hazard": null}

The vault held its breath. Water ticked off the shelves into the channels, each drop finding the drain with a small wet knock, and under that the chalk-smell and the slow tick of the lamp. Nothing else moved in the dark past the shelves.

Brann had gone still too, head cocked, listening the same way. Then he shifted his weight and the slate gave a dry click under his boot. {{c1}}"Drain's running," he said, low. {{c1}}"That water's going somewhere, and somewhere's got a floor. Nothing up here's breathing, though. I'll stake my pack on that." He turned his back on the shelves and the chained book, and the lamp swung toward the archway and the way out. {{c1}}"Come on. The study, and the crooked key, twice."
```

## Turn 113, trigger: I jam the chain of the Drop Gate with my mace so it cannot fall.

- Place: Abbot's Study; hit points: 47
- Hazard met: "disarms: sprung"; went off: H23; story set: 0; refused: none
- Shown: Dexterity (Sleight of Hand) check: d20 10 = 10 against 20. Failure. / Dexterity saving throw: d20 15 = 15 against 20. Failure. / Drop Gate goes off: 13 damage. Ari takes 13 damage (47/60 hit points).

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H23", "how": "disarms", "character": "Ari"}}

The mace head went into the chain's slack and the links took it with a flat clank — and the whole frame of the gate shivered, the counterweight above let go, and the iron grille came down regardless. It slammed onto the mace and drove it flat against the flags, the gate's teeth biting into the stone a finger's width from Ari's boots, and the shock of it went up through the floor and into Ari's knees.

Brann was already turning, pack strap hauled up over his shoulder. {{c1}}"That was the gate's own weight, not your doing," he said, and his voice was flat and quick. {{c1}}"It was set to drop the moment it was touched, and you touched it." He crouched at the grille's edge, lamp low, and worked the mace out from under the teeth with a scrape of iron on iron. The head came free dented on one face. {{c1}}"One gate's spent. That's one less thing waiting on us." He straightened and looked down the dark beyond the bars, where the passage ran on toward the study stair, and the lamp picked out wet stone and nothing else.
```

## Turn 114, after: I catch my breath and ask Brann whether he is hurt.

- Place: Abbot's Study; hit points: 47
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null}

Brann rolled his shoulder once, slow, and shifted his weight off the side that had taken the beam in the Bell Room. {{c1}}"Bruise, no more," he said. "I've carried loads heavier than a bell clapper and walked it off." He set the lamp down on the stair's bottom step and pulled his pack straight, the strap creaking.

The dented mace went back through his belt, and he nodded up the ladder-stair toward the study. {{c1}}"That desk, though. The letter was plain enough — the ledger comes out before the water does, and the lock wants turning twice, not once. I mean to see that done before we go near another room in this abbey." He took up the lamp again and started up the rungs, his boots ringing hollow on the iron.
```

## Turn 115, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Abbot's Study; hit points: 47
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Brann turned the crooked key twice in the Abbot's Study desk; the back panel shifted a finger's width and jammed on i...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann came up the last rungs with the lamp held high, ducking under the roof-slope, and set it on the desk's corner. The seam at the back of the oak showed pale against the scoured wood, a hairline of light where the lamp grazed it, and the small keyhole beneath it sat at a slant, the slot cut off-square with the plate.

{{c1}}"Hold the light steady," he said, and drew the brass key from the wire loop. It went in to the hilt with a scrape, and he turned it — once, twice — the second turn catching harder, grinding, then letting go with a dull click somewhere inside the wood. The whole back panel shifted a finger's width and stopped, jammed on its own swollen grain. Brann put his shoulder to the desk's edge and worked his fingers into the gap. {{c1}}"There's paper in there," he said. "I can smell it."
```

## Turn 116, enter: Brann and I go on into the Sacristy, and stop at the entrance to look at it.

- Stored after it: H24 Spring Spike, set off by opening the vestment press; dexterity, easy, serious
- Place: Abbot's Study; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: Brann pulled a thin, warped ledger with damp-stuck pages from the Abbot's Study desk compartment; it is now in his ke...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann's fingers stopped in the gap. {{c1}}"Sacristy?" he said, not turning his head. {{c1}}"We haven't stood in it yet, and I'm not walking off with paper still in this desk." He set his boot against the desk's leg and leaned, and the swollen panel gave another grudging inch with a sound like a knuckle cracking. A corner of folded vellum showed, foxed and damp at the edge, and he got two fingers on it and drew it free — a ledger, thin, its cover warped, the pages stuck together in a block. He held it up to the lamp. {{c1}}"There. Now we can go look at your sacristy."
```

## Turn 117, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Abbot's Study; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "holding": [], "hazard": null}

Brann listened with his head bowed toward the stair, and when Ari's account of the long table and the pilgrims ran out he was quiet a moment, working the stopper of the stone jar loose with his thumbnail. The water was cool and flat in Ari's mouth, and the study smelled of wet oak and old paper.

{{c1}}"Pilgrims fed here, and the abbot shut the doors on them," Brann said at last. He tipped the jar to the lamp and watched the level. {{c1}}"Then he left his books where the damp could get at them. That's a man who didn't trust his own walls, and I'd sooner not be caught in them with a wet book." He pushed the ledger a little higher under his arm, pressing his elbow down on the warped cover to keep the pages from springing open. {{c1}}"This goes to the Sacristy, where the plate and the dry stone are, and it stays closed until I've a table and a lamp and time to read it. Not in the dark on a stair, not in my pack where it can sweat." He took up the lamp and nodded at the door. {{c1}}"Lead on. You know the way better than I do now."
```

## Turn 118, trigger: I use a thin blade to unhook the Spring Spike and make it safe.

- Place: Abbot's Study; hit points: 60
- Hazard met: "disarms: disarmed"; went off: ; story set: 0; refused: none
- Shown: Dexterity (Sleight of Hand) check: d20 10 = 10 against 10. Success.

```text
decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "Sleight of Hand", "difficulty": "moderate", "reason": "Disarming a found spring spike with a thin blade is fiddly work where a slip could set it off."}, "attacks": [], "hazard": {"id": "H24", "how": "disarms", "character": "Ari"}}

The thin blade slid under the spring's arm and lifted it off the stud with a soft scrape. A coil of rusted wire sagged free, harmless, and the whole assembly hung slack against the doorframe, its tension gone. The spring gave one last dry tick and was still.

{{c1}}"There," Brann said, lowering the lamp to look at the slack wire. {{c1}}"That's a spike that won't bite anyone again. Whoever the abbot set it for, he set it late — the rust had it half dead already." He shifted the ledger under his arm and stepped past the doorframe into the narrow dark beyond. {{c1}}"Now. Plate, dry stone, and a table. Show me this sacristy."
```

## Turn 119, after: I catch my breath and ask Brann whether he is hurt.

- Place: Abbot's Study; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The passage past the sprung door ran short and narrowed, the lamp throwing Brann's shadow up the wall, and his breathing came loud in it — a hitch on each draw, where the beam had caught him in the Bell Room. At Ari's question he stopped and rolled the shoulder once, slow, then shifted his weight off that side as though testing a floorboard. {{c1}}"Bruise, and it'll be worse tomorrow," he said. "I've had a beam across me before. What I want to know is whether this passage ends in a plate or a pit." The lamplight caught the far end of it: a low stone lintel, and beyond it a room where the air moved, cool and dry, carrying the faint smell of wax and cold iron.
```

## Turn 120, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Sacristy; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: New fact: Brann laid the warped ledger on the long table in the Sacristy, covered it with oilcloth, and declared it stays close... / New place: Sacristy / Now at: Sacristy

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The passage opened into a low, dry room where the lamp found iron: a banded chest against the far wall, a stone shelf holding folded cloth gone stiff as bark, and a long table scrubbed pale. No drip, no black water. Brann crossed to the table and laid the ledger down on it, then stood over it with his palm flat on the cover as if it might try to leave.

{{c1}}"Here it stays," he said. "Closed, on stone, with the lamp where I can see it. This book came out of a desk that was weeping, and it's not going back into anything that can sweat — not a pack, not a pocket, not your hands. When there's light enough and a door I can put my back to, we open it." He drew a strip of oilcloth from his belt and folded it over the warped cover, pressing the edges down. "Till then I carry it, and it carries nothing of mine."
```
