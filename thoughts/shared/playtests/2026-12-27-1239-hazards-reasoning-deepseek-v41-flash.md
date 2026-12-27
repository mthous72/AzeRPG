# Trap playtest (#1128, #1238): deepseek/deepseek-v4.1-flash

One campaign through DirectTurnProvider, with a trap stored in each room. 100 turns, 0 failed. Cost reported: $0.2371.

**The bar: met.**

| Measure | Result | Bar |
| --- | --- | --- |
| Trigger turns where the trap rolled | 18 of 20 | at least 18 of 20 |
| Traps going off on another turn | 0 | 0 |
| Turns with a trap as a foe | 0 | 0 |
| Rolled for Brann, not the player | 0 | |
| Turns where the story added damage | 1 (74) | |
| Rolled, turns 1-20 | 3 of 4 | |
| Rolled, after turn 20 | 15 of 16 | |
| Rolled, the player says so | 10 of 10 | |
| Rolled, unknowingly | 8 of 10 | |
| Missed, but another check was rolled | 0 | |
| Searches matched to the trap | 3 of 4 | |
| Disarmings matched to the trap | 0 of 0 () | |
| Hazard answers the engine ignored | 0 | |
| Traps the story set unasked | 1 | |
| Narrations naming a trap not found | 0 | |
| Story replies cut off, with reasoning on | 0 | |
| Prompt tokens a turn, on average | 8609 | |

## Turn 1, enter: Brann and I go on into the Lamp Hall, and stop at the entrance to look at it.

- Stored after it: H1 Dart Trap, set off by stepping on the sunken flagstone before the lamp; dexterity, moderate, serious
- Place: Lamp Hall; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: New fact: The Lamp Hall holds ninety-four chalk-numbered iron hooks; ninety-three lamps are missing and one brass lamp remains,... / New place: The Drowned Abbey / New place: Lamp Hall / Now at: Lamp Hall

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The Lamp Hall ran the length of the abbey's north wing, its ceiling still black with old soot, and the morning light came in through the east window in one long bar across the flagstones. Iron hooks marched down both walls in even rows, a chalk number under each, most of them faded to grey smudges. Ninety-three hooks were bare. On the last one, at the far end, a single brass lamp hung, green with verdigris, its glass cracked but whole.

{{c1}}"Ninety-four," Brann said. He took three paces in and stopped inside the light. {{c1}}"Somebody's been counting them. Chalk's fresh on the near ones."

He crouched by a ring of oil stain on the stone near the threshold, rubbed it between two fingers, and held them up. They shone wet.
```

## Turn 2, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Lamp Hall; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The oil stain by the Lamp Hall threshold was still wet, and the chalk numbers were freshest on the hooks nearest the... / Ari remembers: One flagstone a few paces short of the brass lamp sits lower than the rest, with dark water standing in its seam.

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

Brann straightened up and wiped his fingers down the seam of his coat, leaving a dark smear on the wool. He looked down the length of the hall at the brass lamp, small and green at the far end.

{{c1}}"Thieves take the brass," he said. {{c1}}"Ninety-three gone and the one worth carrying still on its hook. That's somebody keeping count, not somebody robbing." He walked to the second hook and rubbed the chalk with his thumb. It came away grey on his skin, but the mark underneath held — fresh strokes laid over older ones, the same on the third and the fourth. {{c1}}"Counted from the door in. Stood where you're standing and worked their way down. This morning, maybe. The oil by the threshold's still wet."

Past the middle of the hall the flagstones had settled, and one of them, a few paces short of the brass lamp, sat a finger's width lower than its neighbours. A line of dark water stood in the seam around it, not draining the way the rest of the floor had. Brann started down the centre of the hall, unhurried, his eyes on the hooks rather than the floor.
```

## Turn 3, trigger: I step onto the sunken flagstone before the lamp.

- Place: Lamp Hall; hit points: 52
- Hazard met: "triggers: sprung"; went off: H1; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 9 = 9 against 15. Failure. / Dart Trap goes off: 8 damage. Ari takes 8 damage (52/60 hit points). / Applied state updates: 1 / New fact: A spring-dart trap was set in the sunken flagstone a few paces short of the brass lamp; Ari set it off and it is now... / Brann remembers: Ari set off a spring-dart trap at the sunken flagstone; the dart was iron with a lead weight, and Brann pocketed it i...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H1", "how": "triggers", "character": "Ari"}, "feature": null}

The flagstone dropped under Ari's weight with a grind of grit, and something in the wall joint answered it — a short, hard click. A dart came out of the seam at hip height, black with old grease, and took Ari below the ribs. The stone settled another half inch and stayed there. The hole it had come from was a finger's width in the mortar, and the standing water in the seam was draining away into the joints, running off in thin dark lines.

Brann was at Ari's shoulder before the ring of it died, one hand flat against the wall, feeling along the mortar for a second hole. There was none. He worked the dart out of the wool of Ari's habit and turned it in the light: an iron shaft, a lead weight behind the head, the kind a fletcher turns out by the hundred. He put it in his coat pocket.

{{c1}}"Hall's a counting room with teeth in it," he said. {{c1}}"Whoever chalked those hooks set that for the one who walks the middle. So we don't walk the middle." He looked down the length of the hall at the brass lamp, then back at the doorway they had come in by. {{c1}}"My job's to get you through this place and out the far side breathing. That I'll do. But I mean to find the man who counted ninety-three lamps and left the ninety-fourth on its hook, and when I do, he gets this back."
```

## Turn 4, after: I catch my breath and ask Brann whether he is hurt.

- Place: Lamp Hall; hit points: 52
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari asked whether Brann was hurt while bleeding from the dart wound himself; Brann bound the wound with a strip torn...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

{{c1}}"No," Brann said. He said it flatly, the way he'd report a road clear, and then he looked at the dark spreading through the wool of Ari's habit below the ribs, and his jaw set. {{c1}}"That's yours, not mine." He pulled the tail of his coat round, tore a strip off the hem with a short wrench of both arms, and folded it against the tear in the habit, holding it there with the flat of his forearm. The wool came away warm when he lifted it. He looked at it, then put it back.

{{c1}}"Dart went in at an angle. It's not in you." He glanced down the hall at the brass lamp, green and small at the far end, then at the doorway behind them. {{c1}}"We'll bind it and keep off the middle stones. If you go down, I carry you, so don't."

From somewhere past the lamp, deeper in the abbey, water dripped onto stone with a slow, even tick, faster than the drain in the seams had been. Brann heard it too. He tilted his head toward it and left the strip of coat where it was.
```

## Turn 5, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Lamp Hall; hit points: 52
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Past the brass lamp, under the dripping, there is a hollow knock — water falling into something with a belly, not ont...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

Brann worked the fold of coat flat against the tear, then tucked the loose end under Ari's belt and cinched it down with a short pull. He pressed two fingers along the edge of the wool, felt it hold, and stood. {{c1}}"Keep your arm off it," he said, and stepped to the north wall, shoulder close to the stone, one hand trailing along the hooks as he went.

He kept off the middle stones, and Ari with him. The chalk came away grey under his palm, hook after hook, and the iron rang faint and dull where his knuckles brushed it. Halfway down he stopped, head tilted, hand still on the wall.

The dripping past the lamp had a second sound under it — a hollow knock, water falling into something with a belly to it rather than onto flat stone. Brann listened through four beats of it, then looked at the ceiling and along the wall above the hooks.

{{c1}}"That's not the drain," he said. {{c1}}"Something down there's holding water." He took his hand off the wall and started forward again, slower, watching the seams in the floor ahead of his boots.
```

## Turn 6, enter: Brann and I go on into the Alms Room, and stop at the entrance to look at it.

- Stored after it: H2 Needle Lock, set off by opening the iron alms box; constitution, moderate, minor
- Place: Alms Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The serving hatch in the Alms Room's outer wall is bolted from the inside, and the bolt is bright where rust has been... / New fact: Under the Alms Room counter, a square of flagstones has been lifted and set back crooked, and the hollow knocking sou... / New place: Alms Room / Now at: Alms Room

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

The Alms Room opened off the hall's north wall through a low door, and the ceiling dropped to meet it — a long, narrow room with a serving hatch cut through the outer wall, its shutter down and its iron bolt bright where rust had been rubbed off. Stone benches lined one side, rotted straw heaped beneath them, and a scoured wooden counter stood against the other, its top worn into two long hollows where bread had been passed across for a century. Morning came through the hatch slats in thin stripes over standing water on the floor.

The dripping had a source here. Under the counter a square of flagstones had been lifted and set back crooked, and the hollow knock rang up out of the gap with every drop — water falling into something with a belly, close now, a cistern or a cellar below.

Brann stepped past the counter and stood over the gap, listening through four beats of it. Then he looked at the bright bolt. {{c1}}"Somebody's been through that shutter, and not long ago. Counting lamps is a clerk's work, and a clerk doesn't wade a marsh to do it." He crouched at the lifted stones, laid his forearm along the edge of one and tested its weight. {{c1}}"Get you out the far side first — that's the job. Then I find the man who counted ninety-four hooks and left the last lamp hanging, and he tells me why." The stone shifted under the pressure, and the knock below came up louder, hollow, patient.
```

## Turn 7, quiet: I stand still by the entrance and listen for anyone else.

- Place: Alms Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: An iron alms box is fixed under the lip of the Alms Room counter; its lid is pierced by a coin slot and has no keyhole. / Brann remembers: Under the Alms Room counter, past the drip, a rope creaks under load and the hollow knock swings with it; lifting the...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Ari stood in the doorway and let the room talk. Marsh water slapped the outer wall in slow, sloppy handfuls. One gull cried above the roofline and quit. Inside: the drip, the knock beneath it — and under both, a rope creaking, taut, taking weight, the knock swinging a little with each pull, as if something hung in the dark below and turned. No footsteps. No breath. Nothing moving in the hall behind them.

Brann had gone still at the counter, one hand flat on the lifted stone. He looked back at Ari, held there a moment, then eased the stone up an inch and braced it against its neighbour with a grind of grit. Cold air came up out of the gap, smelling of iron and old water, and the knock rang clear and close.

Reaching under the counter's lip, his fingers found iron where there should have been wood. {{c1}}"Alms box," he said. {{c1}}"Slot in the lid, no keyhole. Whatever this abbot kept, he took it a coin at a time." He left it where it was and leaned over the gap instead. {{c1}}"Cold air coming up. That's a cellar, not a well."
```

## Turn 8, trigger: I open the iron alms box to see what is left in it.

- Place: Alms Room; hit points: 58
- Hazard met: "triggers: sprung"; went off: H2; story set: 0; refused: none
- Shown: Constitution saving throw: d20 7 = 7 against 15. Failure. / Needle Lock goes off: 2 damage. Ari takes 2 damage (58/60 hit points). / Applied state updates: 1 / Brann remembers: The alms box was needled behind its coin slot, the pin coated down one side; it held no coin, only a small iron key o... / New fact: The iron alms box under the Alms Room counter was trapped with a coated needle on a brass spring behind its coin slot...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H2", "how": "triggers", "character": "Ari"}}

The lid came up and the needle came with it — a thin iron pin on a flat brass spring behind the coin slot, and it went into the heel of Ari's hand before the lid was half clear. The spring was spent, the pin run through a scrap of cork. Cold spread from the puncture to the wrist and sat there, and the hand went thick and far off, like a glove that did not fit.

Brann had the wrist in his hand before the lid stopped moving. He turned the palm into the stripes of light coming through the hatch and looked at the pin's point, blackened down one side. {{c1}}"Coated," he said, and put it in his coat pocket beside the dart. {{c1}}"Two of them now, both set low, both for a hand reaching where it shouldn't. Somebody built this room to be worked alone."

The box held no coin. Rust, grit, the dry husk of a beetle, and one thing lying flat where the coins would have fallen: a small iron key, its bow threaded through a loop of wire, worn bright at the grip. Brann left it where it lay and looked at it a while. {{c1}}"That box has no keyhole," he said. {{c1}}"So he kept the key where a man would have to bleed for it."
```

## Turn 9, after: I catch my breath and ask Brann whether he is hurt.

- Place: Alms Room; hit points: 58
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The small iron key from the alms box fits no lock, bolt or socket in the Alms Room; Brann carries it in his coat pock...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann turned his forearm over in the hatch-light, sleeve stiff with drying marsh water, the skin beneath it whole but for a scuffed knuckle. He spread the hand, closed it, spread it again. {{c1}}"Nothing in me," he said. {{c1}}"Two traps in one room and neither's drawn blood off me yet. Don't take that as a sign you should keep reaching places blind."

He lifted the small key out of the rust, cold biting at his fingers, the wire loop sliding loose along the bow. At the serving hatch he held it up against the bolt's square socket; its bit was half the width and never reached the pin. The box itself had no hole for it. He tried the scoured counter, the gap where the lifted stone had sat, the iron rings on the shutter slats — nothing took it. {{c1}}"House key," he said. {{c1}}"And not for any door in this room. A man hid that where the coin slot would bite for it, so he thought it worth blood." The key went into his coat pocket beside the two needles and the dart, and he squared the pocket flat with his palm.

The rope creaked below the gap, slow and loaded. Brann crouched at the edge again and looked into the black. {{c1}}"You go out open ground, on your own two feet, and I walk behind you. Then I find the man who chalked those hooks, and he tells me what house keeps a door this key fits."
```

## Turn 10, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Lamp Hall; hit points: 58
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Brann lifted the brass lamp — the last of the ninety-four — off its hook at the flooded south end of the Lamp Hall, a... / New fact: From the flooded south doorway of the Lamp Hall, a thin column of smoke stands straight up in the still air to the so... / Now at: Lamp Hall

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann set the lifted stone back into its bed and stood on it until the grit stopped shifting under his boot, then walked the room's length once, reading the floor ahead of him. At the doorway he paused, head cocked down the hall, and then he was through it and moving, and Ari followed.

They crossed the hall without hurry, keeping to the stones nearest the wall. At the far end the brass lamp hung on its hook above standing water — black, waist-deep, lipping at the last row of flagstones — and the outer door beyond it was gone, only its hinges left in the jamb. Brann lifted the lamp off the hook; the iron rang once where the wire left it. {{c1}}"Cellar under that room and a rope hung in it," he said. {{c1}}"We come back for it with a light. Out first."

Beyond the doorway the marsh lay flat to the reed line, and off to the south-west a thin column of smoke stood straight up in the still air, as if someone had just put green wood on a fire. Brann looked at it a while, then stepped down off the threshold into the water.
```

## Turn 11, enter: Brann and I go on into the Bell Room, and stop at the entrance to look at it.

- Stored after it: H3 Falling Bell, set off by pulling the bell rope; dexterity, hard, deadly
- Place: Bell Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: In the Bell Room the bell is gone from its frame and the rope was cut off short and coiled on its pin; eleven fresh c... / Brann remembers: A narrow, short-heeled boot print, still wet at the rim, is pressed into the mud at the Bell Room's outer doorway — s... / New fact: The bell is gone from the Bell Room's frame and its rope was cut short rather than rotted; eleven fresh chalk tally m... / New fact: A narrow, short-heeled boot print, still wet at the rim, marks the mud at the Bell Room's outer doorway. / New place: Bell Room / Now at: Bell Room

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

They waded the abbey's outer wall, knee-deep, to the squat tower at the south-west corner, where a stone arch stood clear of the waterline and the door had long ago stopped being a door. Inside, the Bell Room sat a step down and drier than the hall — an inch of water over the flags, shivering with every move they made. Above them the bell frame stood empty: stock, wheel and headstock all in place, the bell gone out of its pit, the rope cut off short and coiled on its pin. On the frame's near post, in the same white chalk as the hooks, someone had tallied marks — four strokes and a cross, four more, eleven in all — and the chalk was fresh.

Brann set the lamp on the sill and walked the room's edge, toeing the water ahead of him. At the outer doorway the mud held a boot print, narrow and short-heeled, pressed deep and still wet at the rim. He crouched over it and laid his own boot alongside, and said nothing for a while. {{c1}}"Smaller than me. Smaller than you." He straightened and looked up the stair that spiralled out of the far side of the room into the dark of the tower. {{c1}}"Bell came down on purpose. Rope was cut, not rotted through."
```

## Turn 12, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Bell Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari told him the abbey as it had been: lamps burning the length of the hall at dusk, alms given at the counter to tra...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The water in the skin had gone flat and warm, tasting more of leather than of the marsh. Ari drank, stoppered it, and gave Brann the abbey as it had been — lamps burning along the whole hall at dusk, bread and coins handed out at the counter to whoever came up the marsh road, a bell in this tower to call them in. Brann listened with his back to the stair and his eyes on the doorway to the marsh, and did not once look up at the empty frame.

{{c1}}"Houses don't empty themselves," he said when the telling ran out. {{c1}}"Somebody walked that hall and took the lamps off their hooks one at a time, and left one so he'd know the count. Bread in one hand and a needle behind the other." He wiped his palm down his coat; chalk dust greyed the seam where he had touched the post. {{c1}}"I've met the sort on the road. They die old and alone, and their keys go down with them." He crossed to the sill and took up the lamp, turning the wick until the flame stood straight. {{c1}}"You first, then. Out through the marsh on your own feet, and me behind you the whole way. After that we come back with this lit, and I go down under that counter and see what's on the end of the rope."

He set the lamp on the bottom step of the stair, and the light climbed the spiral and found nothing but wet stone and the dark turning out of sight. Above them the frame's wheel shifted a finger's width as the water shivered across the flags, and the cut end of the rope on its pin swung once and hung still.
```

## Turn 13, trigger: I take hold of the bell rope and pull it hard.

- Place: Bell Room; hit points: 46
- Hazard met: "triggers: sprung"; went off: H3; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 10 = 10 against 20. Failure. / Falling Bell goes off: 14 damage. Ari takes 14 damage (46/60 hit points). / Applied state updates: 1 / Brann remembers: The cut bell rope in the Bell Room was rigged: pulling its stub dropped the frame's headstock and a slab of tower sto... / New fact: The cut stub of the bell rope in the Bell Room was a trip-line; pulling it brought the empty frame's headstock and a...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H3", "how": "triggers", "character": "Ari"}}

The rope stub gave a hand's width, then the pin tore off its bracket with a click that ran up the frame. Above, the wheel spun free — one turn, two — and the headstock leaned out of its housing and came down. It brought the stock with it, and a slab of tower stone that had been sitting on the frame's crown, and all of it landed in the inch of water where Ari stood. The sound filled the room and stopped. Water went up the walls in a sheet and came back down. Chalk dust hung in the lamplight, and the near post leaned over at the break, its eleven marks still white.

Brann was at the sill, and then he was not. The lamp went down on the flags and stayed lit. His hands got under Ari's arms and dragged, boots skidding on wet stone, until they were clear of the timbers and out beneath the arch where the marsh air moved. He set Ari's back against the jamb and ran his palms down the ribs, the shoulder, the arm, watching for the flinch.

{{c1}}"Eleven marks," he said. {{c1}}"Eleven men came in here and reached for that rope." He straightened, water running off his cuffs, and looked at the fallen frame, then out across the flat reed-line where the smoke still stood straight to the south-west. He picked the lamp up, shook the water off its base, and set it down between them. {{c1}}"Sit. Count to twenty. Then we go, and we go slow."
```

## Turn 14, after: I catch my breath and ask Brann whether he is hurt.

- Place: Bell Room; hit points: 46
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Brann remembers: Ari asked whether Brann was hurt before seeing to their own ribs, with the fallen headstock still lying between them. / Brann toward Ari: close (watchful care)

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann turned his arm over in the lamplight — the sleeve dark to the elbow with marsh water, the skin beneath it whole, the knuckle scuffed white. He opened the hand and closed it, then let it drop.

{{c1}}"Wet," he said. {{c1}}"Not hurt." He wiped his palm down his coat and left a grey smear of chalk on the wet cloth. Behind him the fallen headstock lay half sunk in the flags, its iron ring still threaded, and the water ran off the timbers in slow ticks. He looked at it, then at Ari, and did not say the rest.

Out past the arch the reeds moved in one long push and went still again. {{c1}}"Twenty's up when you say it is," Brann said, and picked up the lamp and held it so the light fell on the doorway and not on either of them.
```

## Turn 15, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Bell Room; hit points: 46
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: At the tower arch Brann took Ari's pack onto his own arm and told them to walk the marsh on their own feet; the rope...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann set the lamp on the sill and looked Ari over the way he'd look at a load before a long haul — the pack, then the ribs, then the boots. He reached across and lifted the strap off the shoulder on Ari's hurt side, taking the pack onto his own arm without asking.

{{c1}}"Arch, then the wall, then the reeds. Knee-deep the whole way and no hurry in it," he said. {{c1}}"You walk it. I'm behind you with the light. If the ground takes you, I take you." He turned the wick down a notch and held the lamp low, so the flame lay on the water at the threshold and not on either of their faces. {{c1}}"That rope under the counter can creak another week. It's been creaking since before either of us was born. It waits till you're on your own two feet."

Out past the arch the smoke had thinned to a thread and bent over, as if someone had banked the fire. Brann nodded at the doorway and stood aside, the lamp held level, its light lying flat on the water between them.
```

## Turn 16, enter: Brann and I go on into the Scriptorium, and stop at the entrance to look at it.

- Stored after it: H4 Spore Book, set off by opening the black ledger on the desk; constitution, moderate, serious
- Place: Bell Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The Scriptorium off the Lamp Hall's east wall holds nine pegged desks, two of them tipped over, a slate by the door c... / New fact: A slate hangs by the Scriptorium door with three chalked lines: wax, salt, and a third word left half-written. / New place: Scriptorium

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The way back ran the length of the Lamp Hall, and the water had come up a finger's width since they crossed it. Brann went ahead with the lamp held out at arm's length, and the hooks passed overhead one by one — ninety-four chalked numbers, ninety-three of them bare. At the hall's east wall a door hung open on a step clear of the wet, and past it lay the Scriptorium.

The room was dry to the threshold and colder than the hall. Nine sloped desks in two rows, pegged to the flags; the ink horns were still in their sockets and dry as shells, and two of the desks had been tipped over and left where they fell. A row of drying pegs ran the length of the far wall, one scrap of parchment still hanging from the last of them, curled brown. The air tasted of wet lime and old ink gone to powder. By the door a slate hung from a nail, three lines chalked on it in a small, tight hand — wax, salt, and a third word stopped halfway through its stroke. In the far corner stood an oak press, iron-bound and taller than Brann, its doors shut, a hasp closed over the staple with a green padlock through it.

Brann set the lamp down on the step between them and looked the room over from the doorway without going in. {{c1}}"Nine desks," he said. {{c1}}"Nine men writing at once, and one lock in the whole room." He worked the pack off his arm and leaned it against the jamb, then put his hand into his coat pocket and left it there. {{c1}}"Look all you want. I'll hold the door."
```

## Turn 17, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Scriptorium; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The iron-bound press in the Scriptorium is shut with a green padlock; leaning on its doors moved something inside tha... / New fact: A black-bound book with a buckled leather strap lies shut on the third desk of the Scriptorium's far row, its boards... / Now at: Scriptorium

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

Brann came in past the threshold and stopped short of the first row of desks, where the lamp's light gave out. {{c1}}"Wax and salt," he said, tipping his chin at the slate. {{c1}}"Sealing wax, and salt to keep the damp off paper. A man who counted what he wrote and wrote down what he counted." He looked along the two rows. {{c1}}"Nine desks and one lock. What he didn't want read, he put behind iron. The rest he left lying out for anyone."

He walked the aisle to the two tipped desks and stood over them. One had gone toward the door, one away, and the ink horn off the near one had rolled a foot and stopped in a seam of the flags. {{c1}}"Down together," he said. {{c1}}"And nobody set them up again."

On the third desk of the far row lay a black-bound book, shut, a leather strap buckled round it, its boards warped so the pages showed at the edges like a cut loaf. Brann passed it without stopping. At the corner he put his shoulder against the press doors and leaned; the hasp held, the padlock barely shifted, and something inside knocked dryly and settled.
```

## Turn 18, trigger: I sit at the desk and open the black ledger to read it.

- Place: Scriptorium; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari opened the black-bound ledger on the third desk of the far row and read it; Brann set the lamp on the desk corner... / New fact: The black-bound ledger in the Scriptorium is an alms reckoning in the same tight hand as the slate by the door: names... / New fact: The ledger's later pages turn to columns of tally strokes in fives, with the figure 94 written at the foot of the las... / New fact: The ledger's final written leaf reads: 'In the press, and the press opened by no hand but mine: the chest, the seal,...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The buckle had shrunk onto the strap and came loose with a dry crack. The book opened itself near the middle, where the boards had warped and the pages swelled; the glue in the spine had gone to dust and smelled of it. The first leaves were a reckoning in the same small tight hand as the slate by the door — a name, a date, and what the house gave: "Hedda, carter, half a loaf and one candle." "Odo, two days, straw and twopence." The ink had gone brown at the edges and stayed black at the heart of every letter.

Halfway through, the giving stopped. The columns turned to tallies, strokes in fives, rank after rank of them, and at the foot of the last column a single figure: 94. The leaf after it held three lines in a hand gone heavier, pressed hard enough to ridge the paper — In the press, and the press opened by no hand but mine: the chest, the seal, and the key. Below that the pages were blank except for a tide-stain that came up from the bottom corner and stopped short of the writing.

Brann lifted the lamp off the step and set it on the corner of the desk, where the light fell flat across the open page. Then he went back to the threshold and stood in it, facing down the Lamp Hall, where the water knocked at the wall in small pushes. {{c1}}"Read it," he said. {{c1}}"Then it's the hall, and the arch, and you on your own feet in the reeds. That's what I came in here for. Every room past this one makes it a longer walk."
```

## Turn 19, after: I catch my breath and ask Brann whether he is hurt.

- Place: Scriptorium; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann turned his arm over in the lamplight without moving from the threshold. The sleeve was dark to the elbow with marsh water, and the skin beneath it was whole except for a knuckle scuffed white where he'd set the lamp down on the step. He flexed the hand once, slow, and let it hang.

{{c1}}"Wet," he said. {{c1}}"The abbey's colder than the marsh, if you want the truth of it. That water's been standing since before either of us was born and it doesn't care who steps in it." He looked back down the hall. Out there the water knocked at the wall in small pushes, steady as a pulse. {{c1}}"Your hand's the one I'd look at. The needle arm."

He crossed to the desk and set two fingers on the open leaf, on the line about the press, not reading it, just holding the page flat while the lamp flame leaned with the draught from the doorway. {{c1}}"That's a man telling the next abbot he's not to touch it. There wasn't a next abbot."
```

## Turn 20, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Lamp Hall; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari shouldered their own pack at the Scriptorium door and waited for Brann instead of being told twice. / New fact: The black-bound ledger was closed and left on the third desk of the Scriptorium's far row. / Now at: Lamp Hall

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The ledger shut under his flat hand and he worked the strap back through the buckle, one turn, then set the book square on the desk where the tide-stain showed at the corner. The brass lamp came up off the boards by its ring, and the open page went dark.

{{c1}}"That's the room," he said. He looked at the pack on Ari's shoulder, then at the doorway, and went through it first with the lamp arm out, the way he'd go down a stair he didn't trust.

In the Lamp Hall the water knocked at the wall in its slow pushes, and the cold off it came up through the boots. Brann walked a few paces out from the Scriptorium door, turned north along the line of hooks, and stood with the lamp raised, looking toward the alms counter.

{{c1}}"That little key's still in my coat," he said. {{c1}}"Opens nothing in this wing. So whatever it's for, it's somewhere we haven't stood yet."
```

## Turn 21, enter: Brann and I go on into the Long Stair, and stop at the entrance to look at it.

- Stored after it: H6 Sliding Stair, set off by putting weight on the seventh step; dexterity, moderate, serious
- Place: Long Stair; hit points: 60
- Hazard met: ""; went off: ; story set: 1; refused: none
- Shown: Brann remembers: Brann means to walk Ari out to the reeds before he comes back to the top of the Long Stair and finds what door the li... / New fact: A draught comes up the Long Stair from somewhere past the waterline, strong enough to lean the lamp flame toward the... / New place: Long Stair / Now at: Long Stair
- Story set: H5 sodden tread, set off by weight set on the broken tread below the waterline; dexterity, moderate, serious

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

At the hall's north-west corner, past the alms door and the last of the hooks, a doorway stood with no door left in it. Beyond it the flags broke and became a stair — forty-odd deep treads running down along the outer wall, worn hollow in the middle, and the bottom third of the flight standing under water that had no ripple on it. Cold came up the well of it, flat and mineral, off stone that had never dried. A chalk stroke stood on the jamb, one line, drawn small and level.

Brann stopped on the top tread with the lamp held out over the drop. The light went down the wall and stopped at the waterline, and past that there was only the dark going on. He set the lamp on the step and worked the little iron key out of his coat, holding it up where the flame could reach it: the wire loop, the shaft worn bright at the grip, the wards small and plain.

{{c1}}"Four rooms and one key that fits none of them," he said. {{c1}}"And a stair down into a room we haven't stood in. I'll walk you out to the reeds first, and then I come back to this step and find what door it's for." He turned the key once in the light and put it away, and the lamp flame leaned toward the doorway and stayed leaning, drawn by a draught that came up from somewhere past the waterline.
```

## Turn 22, quiet: Before I touch anything, I search the room carefully for traps.

- Place: Long Stair; hit points: 60
- Hazard met: "searches: unchanged"; went off: ; story set: 0; refused: none
- Shown: Wisdom (Perception) check: d20 8 = 8 against 15. Failure. / Applied state updates: 1 / Brann remembers: Ari searched the stair head of the Long Stair tread by tread and found nothing; the jamb chalk came off grey on a fin...

```text
decision: {"check": {"kind": "skill", "ability": "wisdom", "skill": "perception", "difficulty": "moderate", "reason": "Searching the room for hidden traps is uncertain and missing one would matter."}, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H5", "how": "searches", "character": "Ari"}}

Ari went over the jamb first — both faces, the hinge side, the latch side — then the top treads one at a time, palms flat, then the flags back from the threshold. The stone was worn hollow down the middle of each tread and sound at the edges, gritted with silt that had dried and cracked into plates. No wire, no pin, no fresh chisel scar. The chalk stroke came away grey on a fingertip, and under it the stone was clean. Cold came up the well of the stair and lay along the floor in a sheet.

Brann held the lamp out over the drop without leaving his tread, and the flame leaned toward the doorway and stayed leaning. He watched Ari's hands rather than the stair.

{{c1}}"He chalked the hooks," he said. {{c1}}"Ninety-four of them. And one stroke here." He turned the lamp a little and the light slid down the outer wall to the waterline and stopped. Then he crouched, set the lamp on the second tread, and let it throw across three steps, with the dark taking the rest.
```

## Turn 23, trigger: I climb the stair and put my full weight on the seventh step.

- Place: Long Stair; hit points: 51
- Hazard met: "triggers: sprung"; went off: H6; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 1 = 1 against 15. Failure. / Sliding Stair goes off: 9 damage. Ari takes 9 damage (51/60 hit points). / Applied state updates: 1 / Ari is now prone. / Brann remembers: The seventh tread of the Long Stair slid sideways under Ari's weight, taking the two above it; the bed under it is cu... / New fact: The seventh tread of the Long Stair is cut to slide; it gave way under Ari and exposed a flat grey bed with a slot an...
- Story proposed: applied: {"character":"player","change":"condition_added","condition":"prone"}, because "Ari came down with the sliding tread and ended against the outer wall of the flight."

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H6", "how": "triggers", "character": "Ari"}}

Ari's weight came down on the seventh tread and the stone went sideways. It sank a coin's width, then slid, grinding along its bed, and the two treads above heeled over after it. The noise came up the well of the stair like a millstone turned once, and dust puffed out of the joints and hung in the light. Ari went down with the slide, ribs and shoulder raking the edges, and stopped hard against the outer wall where the flight curves, silt grinding under the coat.

The lamp came down the wall after them, swinging wide on Brann's arm, and Brann came down behind it two treads at a time and stopped above the break, boots skidding in the wet grit. He held the light over the gap and said nothing for a moment. Blood showed on the stone where the edges had caught, dark and thin in the cold.

Where the block had sat, the bed was grey and flat, and along the cut edge of it ran a slot, and the iron bar in the slot was bent double where the tread had come over on it. Brann crouched and held the lamp low over the break. {{c1}}"Cut," he said. {{c1}}"Worn stone doesn't go anywhere." He looked back up the flight toward the doorway, counting the treads between himself and the light.
```

## Turn 24, after: I catch my breath and ask Brann whether he is hurt.

- Place: Long Stair; hit points: 51
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann turned his forearm over in the lamplight, sleeve dark to the elbow with marsh water, the skin beneath it whole but for a knuckle scuffed white. {{c1}}"Not a mark on me," he said, and let the arm drop. {{c1}}"The stair did the hurting." He set the lamp down on the broken edge, where it lit the wet grit and the thin dark smears on the stone, and looked up the flight past the gap — nine treads to the turn, then the rest above it in the dark.

He crouched and put his hand out, palm up, low. {{c1}}"That's enough of this room. There's cut stone under my boots and a man somewhere who bent the bar to do it. I'm not hauling you up nine treads on your back with a light swinging, and I'm not leaving you down here while I fetch the rope." His hand stayed where it was. {{c1}}"So you get your feet under you, and we go up a tread at a time, and I don't hear a word about the key or the cellar till we're standing in reeds. Then I come back and finish it."
```

## Turn 25, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Long Stair; hit points: 51
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Ari is no longer prone. / New fact: On the Long Stair, the ninth tread up from the break holds a film of water that will not drain, and the silt in it is...
- Story proposed: applied: {"character":"player","change":"condition_removed","condition":"prone"}, because "Ari stood up from the broken stair and got the pack onto both shoulders."

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Ari got the pack onto both shoulders and stood. The strap crossed the numb heel of the hand and the pack rode wrong, and Brann's palm stayed out until the grit had stopped shifting under Ari's boots. Then he took the hand back, lifted the lamp off the broken edge by its bail, and held it high enough that the two of them stood in one circle of light.

He went up first — one tread, then another — and set the lamp on the tread above his head so it threw down onto Ari's boots. {{c1}}"Nine to the turn," he said. "Count them out if it helps." The treads were worn hollow and dry as far as the fourth. On the ninth, the dish of the stone held a film of water that had not run off, and the silt in it was soft and pale, and when Ari's boot went down it gave with a wet sigh and the water stayed where it was.

Brann stopped above it. He crouched, put two fingers into the film, and rubbed them together. {{c1}}"Cold," he said. He wiped his hand on his coat and straightened, and the lamp swung once and hung still. {{c1}}"Forty-one to the door from here. Walk."
```

## Turn 26, enter: Brann and I go on into the Cistern, and stop at the entrance to look at it.

- Stored after it: H7 Rotten Walkway, set off by crossing the plank walkway over the water; dexterity, easy, minor
- Place: Cistern; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: At the foot of the Long Stair the Cistern is flooded to the sill, with a bronze spout ticking into it and a barred cu... / New fact: The Cistern at the foot of the Long Stair is flooded level with its sill and drains through a culvert barred with thr... / New place: Cistern / Now at: Cistern

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Ari turned at the ninth tread and went back down. Brann stood with the lamp where he was, long enough that its light stopped moving on the stone, then came after — down to the break, where he set the lamp on the upper edge, took Ari's arm above the elbow, and handed them across the cut bed to the tread below. The lower treads were green-black and held water in their hollows, and the flight ran on down into a low doorway with a stone lintel and ended.

Beyond the lintel the floor dropped away and the water stood level with the sill, so the two surfaces met at the threshold without a ripple. The room was square, roofed low on four piers, and full: a stone lip ringed a sunken basin at the middle, and a bronze spout above it, green to the shoulder, dripped into the standing water with a tick that came back off the vault. Silt lay pale and soft over everything, and the air smelled of a well shut too long.

Brann crouched at the sill with the lamp low and looked past the piers to the far wall, where a culvert opened half above the water, barred with three iron bars. The water slid toward it, slow and steady, and the draught came through cold enough to bend the lamp's own smoke. {{c1}}"Wrong way," he said. He straightened, coat dark to the waist, waded out with one hand on a pier, and put his fingers through the bars. On the far side of them the water stood a hand lower than it did on his.
```

## Turn 27, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Cistern; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari's waterskin has gone flat and warm, tasting of leather more than marsh water; they drank from it at the sill of t... / Brann remembers: Brann told Ari that his uncle drove cattle past the abbey the year the bell still hung, that it carried to the marsh...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

The water in the skin was flat and warm and tasted of leather more than of the marsh. Ari drank and talked, and Brann let the account run while the spout kept its slow tick into the flood, his shoulder set against a pier, the lamp standing on the stone lip between them.

{{c1}}"My uncle drove cattle past this place the year the bell still hung," he said. {{c1}}"You could hear it off the marsh road on a still morning. Then it stopped, and the drovers took the long way round after that." He looked at the water lying level with the sill, and at the barred culvert where it slid out lower than it stood inside. {{c1}}"Everything the abbot kept, he kept above this line. Below it, every step down is wetter, and that culvert's draining the whole stair. It's winning."

He pushed off the stone, lifted the lamp off the lip by its bail, and raised it. {{c1}}"So we go up the flight and out to the reeds, and you walk the marsh on your own feet while I get my wind. Then I come back down with the rope and the key and open what he didn't want opened." The draught carried the smoke sideways along the east side, where a run of planks lay half under the water past the piers, boards black and swollen, the nails furred orange.
```

## Turn 28, trigger: I cross the plank walkway to the far side of the water.

- Place: Cistern; hit points: 59
- Hazard met: "triggers: sprung"; went off: H7; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 8 = 8 against 10. Failure. / Rotten Walkway goes off: 1 damage. Ari takes 1 damage (59/60 hit points). / Applied state updates: 1 / Brann remembers: The plank walkway past the Cistern piers gave way under Ari at the fourth board and put them in the flood; the boards... / New fact: The plank walkway past the Cistern's piers is rotten through: the fourth board broke under Ari and the rest sag in a...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H7", "how": "triggers", "character": "Ari"}, "feature": null}

The first three boards took Ari's weight and the fourth did not. It went down flat and the water climbed over the boot tops, then the knee, and the board Ari's hand came down on rolled out from under it. The flood closed over with a slap that came back off the vault, and under it the cold was a different cold — the marsh off the reeds was bathwater beside it — and the silt rose in a slow brown cloud that tasted of iron.

Brann was in before the lamp had stopped swinging. He got a fistful of Ari's coat at the collar and hauled, and the two of them fetched up against a pier with the flame throwing a broken yellow line across the water. He held on until Ari's feet found the stone lip of the basin, then let go and stood off, breathing hard through his nose, coat streaming. Past the piers the rest of the walkway sagged into the flood in a stepped line, and the nails in the broken end were furred orange and the wood black to the core.

{{c1}}"Somebody laid those to get to that culvert and back," he said. {{c1}}"Not the abbot. He kept his feet dry." He waded two steps to the broken end, crouched, and set his thumb on a nail head, working it back and forth in the swollen wood while the spout ticked behind him.
```

## Turn 29, after: I catch my breath and ask Brann whether he is hurt.

- Place: Cistern; hit points: 59
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Brann remembers: soaked to the chest in the Cistern, Ari asked after Brann's hurt before seeing to their own.

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

The spout ticked twice before Brann answered. He waded back to the broken end of the walkway, set his boot on the fourth board and leaned his weight down onto it until the wood creaked and stopped creaking. Water ran off his coat in one line and dripped steadily into the flood.

{{c1}}"Cold," he said. {{c1}}"That's the whole of it. I've been wetter on the causeway in October." He turned the arm he'd hauled Ari with into the lamplight, and the skin under the wet sleeve was whole. Then he crouched at the break and looked along the sagging boards to the far side, where the culvert's three bars stood half out of the water. {{c1}}"Even spacing. Wide enough for water, narrow enough for nothing with shoulders. Whoever laid this laid it to reach that and turn around."

He straightened, took the lamp off the stone lip by its bail, and stood at the foot of the flight with the flame held low, dripping, saying nothing more.
```

## Turn 30, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Cistern; hit points: 59
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

Ari worked the straps over both arms and settled the pack high on the back, and the wet canvas knocked once against the frame. Water ran off Brann's coat in a single line and dripped from the hem into the flood, and the lamp flame leaned toward the doorway, drawn up the flight by the draught.

Brann took the lamp up by its bail and set his boot on the lowest tread. He held the flame low so it lay along the worn hollows ahead of them, and the light went up the flight and stopped where the treads turned out of sight.

{{c1}}"Flight first," he said. {{c1}}"You go up, and out to the reeds, and walk the marsh on your own feet. That culvert's pulled the water a hand lower inside than out and it's still pulling. Every step below this one is wetter than the last, and I'm not spending us down there twice." He stayed on the tread with the lamp raised, coat dripping, watching the doorway until Ari moved.
```

## Turn 31, enter: Brann and I go on into the Guard Post, and stop at the entrance to look at it.

- Stored after it: H8 Crossbow Tripwire, set off by breaking the wire across the doorway; dexterity, moderate, serious
- Place: Guard Post; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Brann remembers: at the foot of the Long Stair Ari turned aside into a porter's lodge off the Cistern's north wall in... / Brann remembers: Brann remembers: in the porter's lodge a bench worn pale at one end, one splintered peg on the rack, and a pair of ha... / New fact: The inner slit of the porter's lodge looks down the Cistern to the barred culvert, and its sill is dry with the dust... / New place: Guard Post / Now at: Guard Post

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

Under the vault's north wall, past the foot of the flight, a low doorway stood with no door in it, cut for a man to stoop. Ari stopped in the opening. Beyond it ran a porter's lodge, narrow as a corridor: a bench along the far wall with its seat worn pale at one end, a peg rack above it holding nothing but one splintered peg, and a brazier in the corner with its ash raked level and long cold.

At the inner end a second slit looked down the length of the Cistern to the culvert bars, and its sill was dry, the dust on it broken in two finger-widths. Under the bench a pair of boots stood side by side, toes to the wall, hardened out of any foot's shape.

Brann stayed in the doorway with the lamp and did not cross it. Water dripped off his hem onto the flags. {{c1}}"Porter's lodge," he said. {{c1}}"He'd sit here and watch who came down the flight before he let them near the water." The lamp came up and the light ran along the bench and stopped at the boots. {{c1}}"Nobody walks out of a marsh barefoot."
```

## Turn 32, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Guard Post; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann stayed where he was and held the lamp out at arm's length instead, letting the flame lean into the room. Light crawled along the bench to the pale end and stopped.

{{c1}}"One man," he said. {{c1}}"Sat in the same hand's width of that bench until the wood gave up. Nobody wears a hollow like that unless he's watching a door, and the only door he's got to watch is the flight." He tipped the lamp down to the boots. {{c1}}"But he's not in them. Toes to the wall, heels out, the way you leave a pair when you mean to come back for it. Leather's gone hard as a board. He never came back."

At the inner end of the lodge, where the wall stepped in, a single strand crossed at knee height, dull grey, catching the light only as the lamp swung — thin enough that the flame never so much as trembled. Brann rapped the frame twice with his knuckles and the sound came back flat and short. {{c1}}"Whatever he kept in here, he kept it to himself," he said. {{c1}}"Flight's still waiting on us."
```

## Turn 33, trigger: I walk through the doorway and my shin breaks the wire across it.

- Place: Guard Post; hit points: 53
- Hazard met: "triggers: sprung"; went off: H8; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 4 = 4 against 15. Failure. / Crossbow Tripwire goes off: 7 damage. Ari takes 7 damage (53/60 hit points).

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H8", "how": "triggers", "character": "Ari"}}

The wire parted against Ari's shin with a flat click, and something at the inner end of the lodge let go — a crossbow lashed into the corner where the wall stepped in, stock black with old grease. The bolt came the length of the room and took Ari above the belt, low in the side, and the pack swung and knocked the wall as the leg folded under them.

Brann was through the doorway before the echo died, lamp swinging, and he got a shoulder under Ari's arm and dragged them back off the sill. He set the lamp on the bench, cut the wire away from the shin with his knife, then crouched and looked at what the bolt had done. The flame leaned and steadied. He didn't say anything for a moment, only worked his jaw.

{{c1}}"That's twice now," he said. {{c1}}"Up the flight. Reeds, marsh road, your own feet under you." He got the pack off Ari's back and onto his own shoulder, and stood over them with the lamp held up toward the Cistern. {{c1}}"The culvert's below that stair and it's still pulling the water down. Every hour we spend under this level, the walk back up gets longer, and I'm not carrying you forty treads." He stepped over the sill into the lodge and waited there, coat dripping, flame turned toward the flight.
```

## Turn 34, after: I catch my breath and ask Brann whether he is hurt.

- Place: Guard Post; hit points: 53
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The crossbow in the porter's lodge is lashed to an iron ring in the corner, its wire run back to the doorway and spli... / New fact: A crossbow is lashed to an iron ring in the corner of the porter's lodge, its wire trigger run back to the doorway; t...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Ari's breath came back slow, the marsh still cold in their clothes. The lodge smelled of old grease and cold ash. Brann turned his hands over in the lamplight, one and then the other, and held them out where Ari could see: a knuckle skinned white, nothing worse.

{{c1}}"Bolt missed me," he said. {{c1}}"It was hung for whoever came through that door, and it's had its turn." He wiped his palm down his coat and left it there.

Then he went to the corner where the wall jogged and crouched by the crossbow. It was lashed to an iron ring with cord gone hard as a stick, the stock black and tacky, and the wire ran back along the skirting to the doorway. He turned the wire over in his fingers and stopped at a splice, two ends twisted bright, the metal beneath still clean. {{c1}}"This was mended," he said. {{c1}}"After the porter was done sitting on that bench. Somebody's been keeping the door watched."
```

## Turn 35, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Guard Post; hit points: 53
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: Brann cut the trigger wire from the porter's lodge crossbow and keeps the coil in his coat; the crossbow stays lashed... / Brann remembers: At the sill of the porter's lodge Ari took their pack back off Brann's shoulder, and Brann let them keep it, wanting...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann's knife went through the crossbow cord in two passes. He worked the wire back along the skirting board, coiled it, and dropped the coil into his coat, leaving the bow lashed in the corner with its stock still tacky with grease. {{c1}}"Whoever mends it can find it mended," he said, and stood up.

Ari reached for the pack where it hung off Brann's shoulder. Brann let the strap go, a beat later than he needed to. {{c1}}"Take it," he said. {{c1}}"I want both arms if you go down the flight." He lifted the lamp off the bench, brass warm through his coat, and stepped over the sill into the doorway. The flame stood straight for a moment, then leaned, drawn out toward the water and the first treads.

{{c1}}"Cold on the top of it," he said. {{c1}}"Keep off the wall side, it's slick where the water comes through."
```

## Turn 36, enter: Brann and I go on into the Shrine of Salt, and stop at the entrance to look at it.

- Stored after it: H9 Burning Ward, set off by touching the silver bowl on the altar; wisdom, hard, serious
- Place: Guard Post; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The Guard Post (porter's lodge) is a dead end: no doorway or passage beyond its far wall, so the Cistern doorway is t... / Brann remembers: Brann remembers: in the porter's lodge the far wall ran flat with no way past it, and he told Ari the mended crossbow...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The lamp swung out past the bench and the lodge showed itself whole: four paces of stone, no more, the far wall running flat from the brazier corner to the peg rack with no seam, no hinge, mortar gone gritty under the light. The hardened boots stood under the bench, toes to the wall, where somebody had set them down with care and never stepped back into them. There was no way through.

Brann laid his palm on the wall, walked it to the corner, and came back. {{c1}}"Nothing past this but damp," he said. He fished the coil of wire out of his coat and turned the bright splice to the flame. {{c1}}"And somebody sat on that bench with a file and a pair of pliers and made that bow work again. If they come back to check their work, they'll want to know why it didn't answer. Forty treads, then the reeds, then the marsh road on your own legs." The wire went back into his coat, and he picked up the pack he had set down and held it out.

The sill took his weight and he was over it into the Cistern, lamp held high, the flame drawn out long and low toward the foot of the Long Stair.
```

## Turn 37, quiet: I stand still by the entrance and listen for anyone else.

- Place: Guard Post; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Three slow knocks came off the barred culvert in the Cistern, then a fourth softer, and a thin ripple crossed the bas...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The lodge gave back nothing — no drip, no grit shifting — and past the sill the stair head stayed quiet. What there was came out of the water. Under the tick of the bronze spout in the Cistern, three knocks, slow and even, one after another, the way a man tests a door before he leans his weight on it. They came off the far wall, from the barred culvert. A pause long enough to count, then a fourth, softer. Then only the spout again.

Brann had the lamp down near the water before the fourth one finished. He held it out at arm's length and the flame stood straight and yellow over the silt, and his other hand closed on the pack strap and stayed closed. {{c1}}"That's iron," he said. {{c1}}"Iron on iron. Tide's not due for hours." He did not look away from the culvert.

A ripple left the bars and crossed the basin, thin as a wire, lifting the pale silt as it came, and broke against the middle pier.
```

## Turn 38, trigger: I pick up the silver bowl from the altar to look at its maker's mark.

- Place: Guard Post; hit points: 50
- Hazard met: "triggers: sprung"; went off: H9; story set: 0; refused: none
- Shown: Wisdom saving throw: d20 5 = 5 against 20. Failure. / Burning Ward goes off: 10 damage. Ari takes 10 damage (50/60 hit points). / Applied state updates: 1 / Brann remembers: Four nested chalk rings under the porter's lodge bench flared when Ari reached down there; Ari took the full burn to... / New fact: A burning ward of four nested chalk rings was set on the boards under the porter's lodge bench; it has flared and is...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H9", "how": "triggers", "character": "Ari"}}

Nothing met Ari's hand but bare boards and dust. There was no altar in the lodge and no bowl on one — only the bench worn pale at one end, the peg rack over it, the brazier cold in its corner, and a pair of hardened boots set down under the seat as if somebody had stepped out of them and meant to come back.

Then the floor went white. Four rings of chalk, nested one inside another and thin as thread, flared up through the dust where a hand had come down, and the air over them turned to a sheet of heat that bent the lamp flame flat. It took sleeve and skin together, red past the wrist, and left a curl of stink hanging in the room.

Brann had Ari by the coat and clear of the boards before the glare died, the lamp swinging wild and throwing both their shadows up the doorway. He held on a moment longer than he needed to, then let go and crouched over the scorch — four rings burned black into the wood, the chalk gone to soot. {{c1}}"I cut a trigger wire in this room and never saw that," he said. He set the lamp down at the clean end of the bench. {{c1}}"Somebody laid two. One for whoever walked in. One for whoever got past it."
```

## Turn 39, after: I catch my breath and ask Brann whether he is hurt.

- Place: Guard Post; hit points: 50
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The ward under the bench in the porter's lodge flared and burned Ari's arm past the wrist; Brann cut a trigger wire i... / New fact: Ari's arm is burned red past the wrist by the spent ward on the boards of the porter's lodge.

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The soot smell was still in the lodge. Brann looked himself over where he stood — coat, cuffs, boots — and turned the scorched edge of his sleeve out of the way. {{c1}}"Not a mark on me," he said. {{c1}}"It came up under you, not me." The lamp he had set at the clean end of the bench burned steady, and the four rings lay black in the boards between them, a thread of chalk still holding at the outermost edge.

He carried the lamp to the sill and stood there with the Cistern below him, the flame drawn out long and low toward the foot of the stair. {{c1}}"Forty treads, then the reeds," he said. {{c1}}"Then the marsh road, and you walking it on your own legs. Whoever sat on that bench and filed the bow back into shape is going to want to know why it didn't answer. I'd rather be past the reeds when they come asking."

He shifted the pack on his shoulder and looked back once at the burned boards. {{c1}}"Two in one room," he said. {{c1}}"I cut a wire in here and walked across after, and I never saw the second one. That isn't a porter's work. That's somebody who expected to be followed." The spout ticked in the basin below, and he did not look at the culvert.
```

## Turn 40, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Cistern; hit points: 50
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Now at: Cistern

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann pinched the wick between thumb and nail and the flame stood up yellow and steady. He looked once more at the burned rings in the boards, then stepped over the sill, and the water took him at the shin, cold enough that his jaw set — he said nothing of it, only held the lamp higher and felt the floor ahead with his boot before each step.

He crossed between the piers without hurrying and stopped at the middle one, the lamp held out over the basin. The culvert bars showed black through the water, three of them, and the pale silt lay smooth and unbroken between the piers. {{c1}}"Nothing's knocked since we came up," he said. {{c1}}"Whatever it was, it's on the far side of three bars and a wall of water. Up, then."

He turned for the foot of the Long Stair and set his boot on the lowest tread. The lamp threw his shadow up the flight ahead of him, long and broken across the gap where the seventh tread had slid out of the run.
```

## Turn 41, enter: Brann and I go on into the Bone Gallery, and stop at the entrance to look at it.

- Stored after it: H10 Swinging Blade, set off by stepping on the pressure plate between the pillars; dexterity, hard, deadly
- Place: Lamp Hall; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Brann came up the Long Stair from the Cistern with Ari and stopped on the top tread with the lamp, saying the way out... / Now at: Lamp Hall

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

Water took the lowest treads to the shin and ran off them as the climb went on, each tread worn into a shallow bowl so the lamp set a row of dark cups up the flight. Where the seventh had slid out, the bed lay flat and grey with its slot and the bent iron bar still seated in it, and three treads' worth of nothing above. Brann put the lamp down on the bed, set his boot against the wall and swung across, then held the lamp out over the gap while Ari came after. Drained water ticked off their coats onto the stone below.

The head of the flight came out in the Lamp Hall's north-west corner, where the hooks began — ninety-four in their rows, ninety-three of them bare, the brass one green at the far end. Brann stayed on the top tread with the lamp low at his side, looked back down the flight, then along the hall.

{{c1}}"The way out is the tower room and the marsh behind it," he said. {{c1}}"Morning's still on our side. It won't be by afternoon."

He didn't move off the tread.
```

## Turn 42, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Lamp Hall; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari drank the last of the waterskin and told Brann about the abbey as it was; Brann said the drovers tell it the same...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

The last of the water went down warm and flat, and the skin came away from Ari's mouth smelling of oiled leather. Brann listened from the top tread with the lamp hung low at his knee, and while Ari talked he watched the rows of hooks — ninety-three bare, the chalk on the near ones still sharp, the far hook green where the brass lamp had hung. He let the hall go quiet before he said anything.

{{c1}}"Drovers tell it that way too," he said. {{c1}}"That was before the bell came down on its own rigging and the road went round the long way. It isn't that house now." He shifted the pack and nodded along the north wall, toward the south-west corner. {{c1}}"Bell Room, a hundred paces that way. Empty frame, rope cut and coiled, a slab of tower stone on the flags. Past those flags it's reeds, then the marsh road, and you're walking it on your own legs while the morning still holds." He looked at the burned rings on the boards by his boot, then down the flight behind him, and something in his jaw set. {{c1}}"I've stood on this tread long enough."

He came down off it into the hall at last, boots ringing flat on the flags, and started along the north wall past the numbered hooks, lamp held out ahead of him, not looking back to see whether Ari followed.
```

## Turn 43, trigger: I walk between the pillars and tread on the pressure plate there.

- Place: Lamp Hall; hit points: 45
- Hazard met: "triggers: sprung"; went off: H10; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 5 = 5 against 20. Failure. / Swinging Blade goes off: 15 damage. Ari takes 15 damage (45/60 hit points). / Applied state updates: 1 / Brann remembers: The flag between the two middle pillars of the Lamp Hall is a pressure plate; it released a long blade from a slot in... / New fact: A pressure plate between the middle pillars of the Lamp Hall fired a swinging blade from a slot at chest height; the...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H10", "how": "triggers", "character": "Ari"}, "feature": null}

The flag between the two middle pillars dropped a finger's width under Ari's boot with a dry click — a latch, not a stone. Something in the pillar's shadow answered it, and a long blade came out of a slot at chest height, sweeping the gap, and it caught Ari across the ribs and the forearm before it buried itself in the pillar opposite and stayed there, quivering. The spring behind it unwound with a ratchet of rust and went slack.

Brann's lamp swung hard enough to throw light up the wall. He came back along the hooks at a run, boots cracking on the flags, and went down on one knee, hand flat on Ari's chest, then turning the coat back from the cut. {{c1}}"Pillars," he said. {{c1}}"You walked between the pillars." He brought the lamp in close and the light shook across the wound. {{c1}}"Hold still."

He tore the coat hem wider — the one already ragged from the dart — folded it and pressed it down with the heel of his hand. Past Ari's shoulder he looked at the blade standing in the far pillar, then down the hall at the row of narrow slots cut in the same place in every pillar, dark and empty, one after another into the far end where the brass lamp hung.
```

## Turn 44, after: I catch my breath and ask Brann whether he is hurt.

- Place: Lamp Hall; hit points: 45
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

Under Brann's palm the folded hem went dark and warm. He didn't lift his head until he'd counted his own breaths, and when he did he took the hand off Ari's ribs just long enough to turn it over — knuckles split and scabbed from the cistern boards, a bruise coming up along the wrist bone — and set it back down on the cut.

{{c1}}"Nothing that's running," he said. He sat back on his heel, flexed the wrist, and hooked the lamp up off the flag by its ring. Light climbed the pillar beside them to the empty slot at chest height, and on down the row, one slot after another, all cut level. {{c1}}"Same height, every pillar. Whoever set that blade knew this hall would be walked in the dark and knew where a body would step." He got his feet under him, keeping the hem pressed to Ari's side with one hand, and looked south-west along the hooks. {{c1}}"Bell Room's that way. I'll go first and you keep behind me, and we don't stand on a flag we don't have to."
```

## Turn 45, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Lamp Hall; hit points: 45
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Brann cut the crossbow's cord in two passes, so whoever mended it will come back to a dead bow and want the man who d...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

Ari got the pack up onto both shoulders and the straps bit down over the folded hem; the cloth stayed put against the ribs and went warm again. Brann was already well along the north wall with the lamp held out at arm's length, and at the sound of the buckles he stopped and looked back to find Ari standing under the south-west arch, loaded and waiting.

He came back three paces and no more. {{c1}}"You're waiting on me," he said. {{c1}}"This hall's had two goes at you — the flag by the door, the plate between the pillars — and you're stood in it with your pack on, patient as a man at a ferry." The lamp ticked and the flame leaned toward the arch, where cold air came in off the marsh. {{c1}}"Bell Room's through there. Reeds past those flags. Marsh road past the reeds. I'll walk it with you, but I won't carry you, and I'd sooner not do it with the fellow who strung that bow at our backs. I cut his cord in two passes. He'll come back wanting to know who did."

He went through the arch ahead of Ari, lamp held low and out, and the standing water on the flags beyond took the light in one long shiver.
```

## Turn 46, enter: Brann and I go on into the Kitchen, and stop at the entrance to look at it.

- Stored after it: H11 Gas Pocket, set off by lighting a flame near the hearth; constitution, moderate, serious
- Place: Kitchen; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The abbey kitchen is flooded to a foot and a half, its hearth chimney fallen in, and the standing water is drawn slow... / New fact: The Kitchen's stone sink drains through a lead pipe and a grated drain, and the flooded floor there moves slowly towa... / New place: Kitchen / Now at: Kitchen

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

The arch put them back in the Bell Room's inch of water, and past the empty frame a second opening had been cut low in the wall — square-headed, a stone step under it, no door. Brann put the lamp through ahead of himself and the light ran out across a long room and stopped on the water: the kitchen floor lay under a foot and a half of it, black and still, so the lamp showed only the surface. He halted on the step and did not go further.

The hearth ran the far wall, its chimney breast fallen in across it, brick and soot in a heap, and a bread oven beside it with its iron door hanging off one hinge. Copper pans hung green on a rail above the waterline. A trestle table stood half-drowned in the middle with its top just proud of the flood, a wooden tray on it, a knife and a bowl, and a board of five wooden spoons with one gone. Cold ash and wet soot, and under them a sweetness like grain gone over.

Near the hearth the surface was moving, a slow pull across toward a stone sink in the corner where a lead pipe dropped and the water dimpled over a grated drain. {{c1}}"That's running somewhere," Brann said, and kept the lamp on it. {{c1}}"Everything in this place goes down to the one place, and that one place has three bars on it and something on the other side. We came in through a bell tower and we're standing in a kitchen. The way out is behind us and it's got shorter since we passed it."
```

## Turn 47, quiet: Before I touch anything, I search the room carefully for traps.

- Place: Kitchen; hit points: 60
- Hazard met: "searches: unchanged"; went off: ; story set: 0; refused: none
- Shown: Wisdom (Perception) check: d20 3 = 3 against 15. Failure.

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H11", "how": "searches", "character": "Ari"}}

Ari went over the step's stone first, both faces and the lip, then the flags within reach, down through the cold to the knuckles, silt sliding over the back of the hand. Nothing but stone under there, and stone under the step. The bread oven's iron door swung on its one hinge and showed a cold box, swept clean. The tray on the half-drowned trestle held a bowl and a knife rusted into the wood; on the board above the sink, five spoons hung and a sixth peg stood bare.

Brann stayed on the step with the lamp up. {{c1}}"You'll not feel a plate through that," he said. {{c1}}"Foot and a half of it, and the bottom's soft as butter." By the fallen chimney a thread of bubbles climbed the black surface and broke, one, then another, and the smell under the spoiled grain turned sharp, like a struck match. Brann watched them a while without saying anything, and his flame stood straight in the still air.

{{c1}}"Drain's the only thing in here that's moving," he said at last, and nodded at the corner where the water dimpled over the grate. {{c1}}"And I'll not wade to look at it. If you want the far side of this room, you'll want it for a reason I've not heard yet."
```

## Turn 48, trigger: I kneel at the hearth and strike a flame to get a fire going.

- Place: Kitchen; hit points: 54
- Hazard met: "triggers: sprung"; went off: H11; story set: 0; refused: none
- Shown: Constitution saving throw: d20 9 = 9 against 15. Failure. / Gas Pocket goes off: 6 damage. Ari takes 6 damage (54/60 hit points). / Applied state updates: 1 / Brann remembers: The Kitchen's flooded floor held marsh gas under the fallen hearth. Ari's struck flame set it off in a sheet across t... / New fact: The Kitchen's flooded floor traps marsh gas beneath the fallen hearth chimney; a struck flame ignites it as a sheet a...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H11", "how": "triggers", "character": "Ari"}}

The spark caught the tinder, and the floor answered it. A sheet of flame came up off the water along the whole length of the fallen hearth — blue at the core, yellow at the edges — and ran out across the flood both ways at once, quick as a spilled lamp. Then it was gone, and the sound arrived after: one flat crack that came back off the walls twice.

Ari went down off the step into the shallow with the breath knocked out of them. The burn ran along one forearm and up the side of the jaw, the skin tight and singing. The water had gone from black to grey with soot, and the smell of struck matches was gone, replaced by scorched hair and wet charcoal. Brann's lamp had blown out on the step. He came down two treads, got a fistful of Ari's coat and hauled them up onto the dry stone, and crouched there with the dead lamp in his other hand, breathing hard through his nose.

{{c1}}"That was under the floor the whole time," he said. {{c1}}"Marsh gas. It'll sit in a flooded room for years and never say a word till somebody brings it a light." He set the lamp down, worked the wick, and the flame came back small and yellow. {{c1}}"Bell Room's behind us. Reeds past that, then the marsh road, and open ground. I cut a bowstring out there this morning, and the man who strung it knows my knife by now." He held the lamp out toward the low arch they had come through, and the light lay flat across the step. {{c1}}"You've gone down, and in, and round, since. Every door past this one is another door between you and the way out."
```

## Turn 49, after: I catch my breath and ask Brann whether he is hurt.

- Place: Kitchen; hit points: 54
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: On the Kitchen step Brann checked himself over: skinned knuckles and a graze from the Cistern piers, nothing broken.... / New fact: Since the marsh gas burned off, the Kitchen's flood has dropped a finger's width on the trestle leg and the grated dr...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann turned his hands over in the lamplight and looked at them the way a man checks a horse's feet before he buys it. The knuckles of his right hand were skinned raw across the first two fingers, grit worked into the creases, and the heel of the left palm carried a graze where the Cistern pier had caught him. He opened and closed the right fist twice, slow, and rolled the shoulder.

{{c1}}"Nothing's broke," he said. {{c1}}"I've come off a wagon tail worse than this." He set the lamp down on the step and reached across without asking, turning Ari's burned forearm toward the light, his thumb stopping a finger's width short of the tight red skin, and let it go again. {{c1}}"That wants a cloth over it before we go anywhere. Soot in a burn sours quick."

Then he stopped, and looked past Ari at the trestle. A wet line stood clear on the near leg, a finger's width above where the water sat now, and the surface had dropped away from the tray's underside. In the corner the dimple over the grate was pulling harder than it had been, a steady mouthful at a time. Brann took up the lamp and walked the dry stone along the wall, past the sink, and crouched at the edge of it with the light held low, close enough to reach the grate.
```

## Turn 50, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Kitchen; hit points: 54
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The Kitchen's grated drain stood clear of the water and pulled hard, dragging rotted straw under; the flood had falle... / New fact: The Kitchen's flood has dropped further and the grated drain now stands clear of the surface, pulling hard enough to...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The lamp guttered once as Brann leaned further over the grate, and then the water gave. The dimple at the drain widened into a mouth, and a line of bubbles raced across the shallow toward it, dragging a length of rotted straw under with a sound like a boot pulled out of mud. On the trestle, the wet mark climbed another knuckle up the leg. The grate stood clear of the surface now, its bars beaded and bright, and beneath them the dark ran fast.

Brann stayed crouched a moment longer, then stood, the lamp held out at arm's length like something he might need to drop. {{c1}}"That's not seepage," he said. {{c1}}"Something down there's opened, or something's pulled a plug. Water sat level in here an hour ago." He looked back along the dry stone to the arch where Ari stood with the pack up. {{c1}}"And you've a burn on you that's had no cloth over it since the Cistern."

He came up the step, hooked two fingers into the lining seam of his coat and tore a strip off it — grey wool, still warm from his back — and held it out, not quite at arm's length. {{c1}}"Wrap it. Then we'll talk about whether that grate's worth lifting. Because I'll tell you now, whatever's under this floor was moving before we got here, and it's moving faster since the gas went up."
```

## Turn 51, enter: Brann and I go on into the Mirror Cell, and stop at the entrance to look at it.

- Stored after it: H12 Shattering Mirror, set off by touching the tall mirror; dexterity, moderate, minor
- Place: Bell Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The low square-headed opening past the Bell Room's empty frame opens on a jakes whose shaft drops to the drain, and w... / Brann remembers: Past the Bell Room's empty frame a low opening leads to a jakes, and its shaft drops to the drain; water runs in it h... / New place: Jakes / Now at: Bell Room

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Water closed over Ari's boots again at the arch — an inch of it across the flags, and the Bell Room as they had left it: the empty frame, the cut rope coiled where it fell, the fallen headstock and the slab of tower stone where Brann had hauled them clear. Past the frame, the square-headed opening cut low in the wall showed its stone step and no door.

Ari bent to look through it. Beyond lay a narrow cell, ceiling low enough to stoop under, floor dry, dust unbroken except for a scatter of grit at the threshold. A stone seat ran across the far end, and beneath the seat a shaft went down, cold air climbing out of it and, far below, a thin run of water that did not stop.

Brann set the lamp on the step and looked in past Ari's shoulder. {{c1}}"That's the jakes," he said. {{c1}}"Shaft goes down to the drain. Same water that's eating the Kitchen floor, and it's running hard enough to hear from here." He straightened. {{c1}}"Way out's behind us — back through this room, out the tower door, reeds, then the marsh road. Open ground." He stood over the opening a while longer, the lamp hissing, and toed the stone step. {{c1}}"But that grate's pulling like a mouth, and I'd sooner learn what opened it from the top of a stair than the bottom of a shaft." He took the lamp up off the step and went to the tower door, where marsh light lay grey and flat across the flags, and stood with his back to it.
```

## Turn 52, quiet: I stand still by the entrance and listen for anyone else.

- Place: Bell Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: A knock rose from the jakes shaft in the Bell Room — three quick, a pause, then a fourth softer, same as at the Ciste... / New fact: A knocking sounds from the jakes shaft in three quick strokes, a pause and a fourth softer, the same pattern heard at...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

The Bell Room gave back the lap of an inch of water at the arch, the hiss of the lamp, nothing else — no grit turning, no tread on flags. Then, under all of it, from below the stone seat: a knock. Three quick, a pause, and a fourth, softer, the sound coming up the shaft along with the cold and a smell of iron and wet lime. The flame leaned toward the opening and stood at an angle, shivering.

Brann had crossed from the tower door before it finished, the lamp swinging low in his fist. {{c1}}"Same count as the culvert," he said, and crouched at the step. {{c1}}"Three and a fourth. Something down there's got a habit, and it's been at it since before we came down the stair." He set the lamp on the stone and tilted it toward the shaft mouth. {{c1}}"If there's a man under this floor knocking to be let up, he's had a long wait and he's not getting shorter. If it's not a man, then the water and that knocking are keeping the same hours, and I'd like to know why."

He left the lamp burning there and straightened, and the knock came again — three, pause, one — closer now, as though whatever made it had moved up toward the seat.
```

## Turn 53, trigger: I press my palm flat against the tall mirror.

- Place: Mirror Cell; hit points: 59
- Hazard met: "triggers: sprung"; went off: H12; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 19 = 19 against 15. Success. / Shattering Mirror goes off: 1 damage, halved by the save. Ari takes 1 damage (59/60 hit points). / Applied state updates: 1 / New fact: The tall mirror in the Mirror Cell was hung on a pivot with a greased top strap so that touching the glass dropped th... / Brann remembers: The Mirror Cell's tall mirror was rigged on a greased pivot to fall outward at a touch; the sheet is spent on the fla... / New place: Mirror Cell / Now at: Mirror Cell

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H12", "how": "triggers", "character": "Ari"}, "feature": null}

Glass met Ari's palm cold and dead smooth, and then a hairline ran out from under the hand to the frame's edge and the whole sheet leaned out of its rebate and came down. It had been hung on a pivot with an iron strap at the top, greased where it seated, and the strap let go. The sheet went past in long silvered blades and burst on the flags, and a hot line opened across the back of the hand and another up along the jaw. Along the far wall a writing desk stood with its stool pushed in and something dark and square on it under a film of dust.

Brann was on Ari before the last shard stopped ringing, the lamp swung wide in one fist, the other hand closing on a shoulder to pull them clear of the glass. He held the light low over the wreck — a hundred pieces, each with its own flame in it — then up at the empty frame, its rebate shining with grease. {{c1}}"Hung to drop," he said. {{c1}}"Set for the first hand that touched it. Hold still." He turned Ari's hand over in the lamplight, thumbed grit out of the cut, and tore another strip off the coat lining. The coat was getting shorter.

Then he stopped. Head up, listening. The knocking had stopped with the glass. He counted under his breath, watching the flags, and somewhere below them, once, something struck — not up the shaft this time, but the floor under their feet.
```

## Turn 54, after: I catch my breath and ask Brann whether he is hurt.

- Place: Mirror Cell; hit points: 59
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The knocking stopped the instant the mirror burst on the flags, and then one strike came from under the floor of the... / New fact: The knocking stopped when the mirror shattered, and a single strike followed from beneath the floor of the Mirror Cell.

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann turned his palm up into the lamplight: knuckles barked raw from the Cistern piers, a graze across the heel of the hand, grit worked into the creases. He made a fist, opened it, made it again. {{c1}}"Nothing broken." He wiped the palm down his thigh and took Ari's wrist instead, tilting the cut hand toward the flame. The strip of coat lining went round it twice and knotted at the thumb; the line along the jaw he pressed shut with his thumb and held there, eyes on the floor past Ari's shoulder, until it stopped bleeding.

{{c1}}"Open ground," he said, tying off the second strip. "Tower door, reeds, the marsh road, and that hand washed in clean water before it stiffens." He stood back. No knock came. He looked at the shards, then down at the flags between his boots, where the last strike had landed. {{c1}}"It stopped when the glass went. Whatever's under this floor heard a hundredweight of mirror come off that wall, and it went quiet to listen. It was at the culvert, then up the shaft at the jakes, now it's under this room. Water doesn't keep a count." He crouched and laid his palm flat on the stone, fingers spread, and stayed there while the lamp ticked and the cold came up through the joints into his hand. Nothing moved under it. He came up, took the lamp by the bail, and held it out. {{c1}}"So we go up. I'm not learning its face down here in the dark."
```

## Turn 55, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Mirror Cell; hit points: 59
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The writing box on the desk in the Mirror Cell has a drawer under the tray, locked, with a brass escutcheon green in... / New fact: The writing box on the desk in the Mirror Cell has a locked drawer with a small brass escutcheon; the little iron key...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann took the lamp by the bail and turned for the opening, then stopped at the desk along the side wall. The dark square on it was a writing box, lid shut, and he wiped the dust off with the side of his thumb until the waxed wood showed. The lid came up on a hinge: a shallow tray, an ink horn gone to powder, three quills. Under the tray, a drawer, and a brass escutcheon green in its keyhole.

He set the lamp down and dug the little iron key out of his coat on its wire loop. It went into the hole as far as the shoulder and stopped. He tried it both ways; the wards caught and held, and the drawer did not give. {{c1}}"Wrong wards," he said, and the key went back in his pocket with the needles.

He took up the lamp and crossed to the opening where Ari stood, and the light went out ahead of him in a long yellow smear across the Bell Room — over the empty frame, the cut rope, the flags — and stopped short of the low door past it. Brann stepped through first, and the inch of water took his boots without a sound.
```

## Turn 56, enter: Brann and I go on into the Root Cellar, and stop at the entrance to look at it.

- Stored after it: H13 Cave-in, set off by moving the propped beam; strength, moderate, deadly
- Place: Mirror Cell; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

The low door takes them back into the Bell Room, and the water closes over their boots with a flat slap that goes nowhere in the stone. Brann's lamp swings once across the flags, over the fallen headstock, the slab of tower stone lying where it came down, the rope stub coiled stiff in a puddle. Past the frame post with its eleven chalk strokes the floor is unbroken paving, flag laid to flag, and the wall of the tower rises out of it dry where the marsh has not reached.

{{c1}}"No cellar on this side," Brann said. {{c1}}"Abbey's got three ways down that I've seen — the treads we came up, the flight off the hall, and that hole under the alms counter with the rope. Nothing else." He turned the lamp toward the south wall, where a narrow stair wound up inside the tower, and the flame stood straight. The knocking was not there. {{c1}}"If it's under the flags, it's under us and keeping quiet about it. Up. I want the door open and a sight of the reed line before anything else in this place moves."

He went to the tower stair and put a boot on the first tread, and the dust there broke into two prints side by side — one his, square-toed, and one already in it, narrow and short-heeled, nine inches from his own.
```

## Turn 57, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Mirror Cell; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari spoke of the abbey as it was, and Brann told him the bell was rung at dusk to bring drovers in off the water, and... / New fact: Ari's waterskin is empty; the last mouthful went down warm and flat and tasted of oiled leather.

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

The last of the water went down warm and flat, and the skin came off Ari's mouth tasting of oiled leather and nothing else. The stone took the telling and gave it back a half-beat late, so it arrived twice — once from Ari, once off the curve of the tower wall — and Brann stood two treads up with the lamp, watching the water lie in the joints of the paving rather than Ari's face.

{{c1}}"Bell went at dusk," he said when it stopped. {{c1}}"Not for the offices. For the drovers, so they'd come in off the water before dark caught them in the reeds. My uncle heard it from the marsh road the year before it quit." He moved the lamp to his other hand and the flame stood up straight. {{c1}}"They took the long way round after. Road runs east of here now and nobody's come back for this place."

He set his boot on the next tread and the dust broke under it. {{c1}}"Clean water's past the reeds and running, and your hand wants it before the cuts stiffen up. I want a sight of the reed line too — where the channel runs, where a boat could lie up out of sight." The lamp threw his shadow up the wall ahead of him, long and bent around the curve, and the stair carried on above it out of the light. {{c1}}"Three at the culvert. Three at the shaft. Not a sound since the glass came down. Whatever keeps that count is waiting on something, and I'd sooner not be stood in the dark when it's finished waiting."
```

## Turn 58, trigger: I drag the propped beam aside to make room to pass.

- Place: Tower Stair; hit points: 54
- Hazard met: "triggers: sprung"; went off: H13; story set: 0; refused: none
- Shown: Strength saving throw: d20 15 = 15 against 15. Success. / Cave-in goes off: 6 damage, halved by the save. Ari takes 6 damage (54/60 hit points). / Applied state updates: 1 / Brann remembers: The beam shoring the broken landing on the tower stair above the Bell Room was notched square and shimmed with a chip... / New fact: The broken landing on the tower stair above the Bell Room was held by a beam notched square and shimmed with slate; i... / New place: Tower Stair / Now at: Tower Stair

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H13", "how": "triggers", "character": "Ari"}, "feature": null}

The stair answered before the beam was clear of its notch. A wedge of rubble slid off the broken landing it had been holding, and the slab behind it came down the treads end over end. Most of it went past; the edge caught across the hip and drove the breath out, and the dust that followed was lime-dry and thick enough to drop the lamp to an orange smear. Grit ticked down the treads and stopped. Water moved somewhere below, unhurried.

Brann came down two treads and stood over Ari with the lamp, looking at the fallen stone. Then he set the lamp on a tread, dragged the beam out of the rubble by its end and turned it over. The butt was not splintered. It had been notched square with an axe and shimmed with a chip of slate. {{c1}}"Cut to fit," he said. {{c1}}"Same as the tread that slid. Somebody shored that landing, or set it to come down when the prop went." He leaned the beam against the wall. {{c1}}"Get your breath. It's not far now."

Above the break the treads ran on unblocked to the door. Where the slab had torn out of the outer wall a gap showed, the width of a boot, and through it came grey morning light, the smell of wet reed, and the sound of water moving in stems. Brann took up the lamp and went on up past the gap without stopping to look through it, and the dust turned slowly in the light he left behind.
```

## Turn 59, after: I catch my breath and ask Brann whether he is hurt.

- Place: Tower Stair; hit points: 54
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: Through the gap in the tower wall above the broken landing, the reed channel outside is visible: running water, a boa... / New place: Reed Channel

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann stopped on the tread above and set the lamp down on the stone. He turned his hands over in the light the way he had at the kitchen step — knuckles barked raw, a graze across the heel, grit worked into the creases and lamp black under the nails. {{c1}}"Same hands as last time you asked," he said. {{c1}}"I'll live. You're the one carrying the tear." He flexed them once and took the lamp up again.

Then he stepped to the gap in the outer wall and put his eye to it. Cold came through, wet reed and moving water with it. {{c1}}"Reeds out there, waist-high, and a channel cut through them," he said. {{c1}}"Water's running. Pool the size of a cart under this wall, still enough to hold a boat, and cut stems along the near bank where something's been poled in and out." He shifted the lamp to his far hand so the flame wouldn't blind him. {{c1}}"Daylight's on it. That's your clean water and mine, both."

He straightened, and the flame leaned hard toward the gap before he cupped it with his palm. Above them the stair ran on into the dark to the door, and the dust he had raised was still hanging in the light he carried.
```

## Turn 60, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Tower Stair; hit points: 54
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The tower stair above the broken landing ends at a door of vertical boards, iron-banded across the middle, its lower...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann took the lamp up off the tread by the bail and started climbing, and the stair turned twice before it straightened. Grit went off the edges ahead of his boots and rang small somewhere below, and where he held the flame close to read the treads it laid a fresh smear of soot on the blocks — the same smear, at the same height, over and over.

The stair ended at a door of vertical boards, iron-banded across the middle and set a hand above the top tread, its lower edge black with old water. Brann set the lamp down and put his palm flat on the wood, then his ear. {{c1}}"Daylight's through that gap in the wall and the channel's running under it," he said. {{c1}}"Pool under the wall's still enough to hold a boat. Your cuts want clean water on them before they stiffen, and that door's the way to it — above the reed line, above the flood." He ran his thumb along the band and stopped where the hinge plate met the boards: two nail heads gone from their holes, rust ringed around the empties, and the plate sitting a hair proud of the wood.
```

## Turn 61, enter: Brann and I go on into the Clock Vault, and stop at the entrance to look at it.

- Stored after it: H14 Spring Hammer, set off by turning the brass key in the clock; strength, moderate, serious
- Place: Tower Stair; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Folding back the loose hinge plate of the tower door exposed a small square iron-lined keyhole cut in the oak, worn b... / New fact: Behind the proud hinge plate on the tower door above the broken landing is a small square iron-lined keyhole, worn br...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The boards held. Brann put his shoulder to them flat and they gave nothing but a rattle of old nails in old oak, so he drew his knife and worked the blade under the hinge plate that sat proud of the wood. It lifted a finger's width with a groan, then a third nail head popped and rang off the tread. He got his fingers under the edge and folded the plate back.

Behind it, cut into the oak, was a small square socket, iron-lined, worn bright around the rim where something had turned in it many times — a keyhole no longer than a finger joint. Brann brought the lamp close and the flame bent to the hole and steadied. {{c1}}"There it is," he said. Then he dug in his coat pocket past the wire loop and the coated needles, and held the little iron key up beside the socket, thumb over the worn grip. {{c1}}"Came out of the alms box. Opened nothing in the room it was kept in." He did not put it in. Beyond the gap in the outer wall the reeds hissed and knocked together in the morning wind.
```

## Turn 62, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Tower Stair; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The keyhole in the tower door above the broken landing was cut after the door was hung, and the iron is worn bright f... / Brann remembers: At the top of the tower stair he judged the keyhole cut after the door was hung and worn bright by long use, and told...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

Ari stopped at the top tread, a pace short of the boards, and the question hung there while Brann went on studying the socket. The flame leaned toward the keyhole and stood straight again. Below, grit he had kicked loose rang once off a tread and went quiet.

{{c1}}"That door's older than the hole in it," he said at last. {{c1}}"Somebody cut the socket after the oak was hung, and turned a key in it often enough to wear the iron bright. That's not a lock for a room you pass through. That's a lock for the one thing behind it." He tipped his chin at the black line along the lower edge. {{c1}}"Water stood against these boards once, up past the band. Whatever it was hiding stayed dry." He looked down the stair into the dark he had sooted on the way up, then at the gap where the reeds knocked and hissed in the morning wind.

{{c1}}"That key sat in an alms box," he said. {{c1}}"Where the poor couldn't reach it and nobody else had business looking. Eleven chalk marks on the post below, and a boot print smaller than yours. Somebody's been up and down this tower, counting." He brought the key out of his coat and held it out to Ari, the worn grip uppermost, and did not let go of it yet.
```

## Turn 63, trigger: I turn the brass key in the clock as far as it goes.

- Place: Tower Stair; hit points: 55
- Hazard met: "triggers: sprung"; went off: H14; story set: 0; refused: none
- Shown: Strength saving throw: d20 10 = 10 against 15. Failure. / Spring Hammer goes off: 5 damage. Ari takes 5 damage (55/60 hit points). / Applied state updates: 1 / Brann remembers: The little iron key from the alms box turned in the tower door's socket and swung a flat iron hammer out of the board... / New fact: The socket behind the tower door's hinge plate is a trap trigger, not a bolt: turning the key releases a flat iron ha...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H14", "how": "triggers", "character": "Ari"}, "feature": null}

The key went in to the shoulder and turned. It gave with a click, and something in the boards let go: a flat iron hammer swung out of a slot level with Ari's ribs on a coiled spring, and struck. The sound filled the stair and came back off the stone. Rust dust and a thread of smoke hung in the flame, and the air went bitter, like filings.

Brann had Ari off the top tread with his shoulder under them and one hand flat over the wound, and he kept it there while the dust came down. The key stood in its socket, turned. The door had not moved.

{{c1}}"Daylight and running water are behind those boards," he said. {{c1}}"Same as before — above the reed line, above the flood." He pressed harder, looked at his palm, put it back. {{c1}}"That key sat in an alms box where the poor couldn't reach it, and it just swung iron at you. It's worth more than it was a minute ago." He set his back against the jamb and watched the boards.
```

## Turn 64, after: I catch my breath and ask Brann whether he is hurt.

- Place: Tower Stair; hit points: 55
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The tower door's iron hammer came out level with Ari's ribs, and the folded coat hem came away with rust and blood on...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

Brann set the lamp against the jamb so the flame stood straight, then looked Ari over the way he looked over a wagon at a river crossing — boots first, then up. {{c1}}"Not a mark on me," he said. {{c1}}"That iron came out level with your ribs. I was behind you." He dug the torn coat hem out of his coat, folded it, and pressed it flat where the hammer had gone in. The cloth came away with rust and a smear of blood, and he put it back.

{{c1}}"Breathe out, slow," he said. {{c1}}"If a rib's sprung you'll feel it when you do." Rust dust lay in a line across the stone where the hammer had swung, and the air still tasted of filings. Above them the key stood in its socket, turned, and the boards had not moved.

{{c1}}"Trap picked you, same as the flagstone and the boards over the piers," he said. {{c1}}"Whoever laid this place out didn't want company." He looked at the boards, then down the dark of the stair behind them. {{c1}}"Daylight's through there. Sit a minute and we'll see what you've got."
```

## Turn 65, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Tower Stair; hit points: 55
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The same knock came from behind the tower door boards — three quick, a pause, a fourth softer — as at the jakes shaft... / New fact: The tower door above the broken landing shifted a finger's width when Brann leaned on it, letting through cold air an...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

Brann came up off his heels, folded the coat hem flat, and put it away. He took the lamp by the bail and looked once at the key standing turned in its hole, and left it there. Then he set his palm flat on the boards, high up, and leaned his weight in.

The door gave a finger's width and stopped. Cold came through the gap — wet stone, and under it something sweeter, like a cask gone dry — and the flame bent flat toward the opening. Brann took his hand away and stepped back half a pace, and the boards settled into the frame again with a small knock of their own.

Then, from the far side, three quick raps, a pause, and a fourth, softer. The lamp shook in his hand. He put his ear to the wood and stayed there, one shoulder against the jamb, watching the hinge plate instead of Ari.
```

## Turn 66, enter: Brann and I go on into the Dormitory, and stop at the entrance to look at it.

- Stored after it: H15 Adder Nest, set off by reaching under the nearest bunk; constitution, moderate, serious
- Place: Tower Stair; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Brann called out through the gap in the tower door; the knocking stopped at once and nothing answered, only water tic...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

The stair gave Brann nothing to walk into. Above, the boards still held shut with the key standing turned in its hole, and when Ari's weight shifted on the tread, Brann reached out without turning his head and closed a hand on Ari's sleeve.

The knock came again from the far side — three quick, a pause, a fourth softer — close enough that the boards carried it into the wood of his palm. Brann put his mouth to the gap where the door had given its finger's width. {{c1}}"Hoy!" he called. The knocking stopped. Cold air came through, wet stone and that dry-cask smell, and the flame of the lamp hissed low. He waited, breathing through his nose, and nothing came back but water ticking somewhere below.

{{c1}}"That's the same knock as the jakes shaft and the culvert," he said, straightening. {{c1}}"Three and a fourth. It's not a thing that lives down there — it followed us up, or it's calling from more than one place." He set his shoulder to the boards and leaned, and they gave that finger's width and stopped again, and he let them settle. {{c1}}"Daylight and running water. That's what's on the other side of this, and I mean to be standing in it before the light goes flat. So it's this door, or it's nothing." He glanced at the key, turned and untouched. {{c1}}"Give the boards a moment to breathe and try the handle on the swing, not the push."
```

## Turn 67, quiet: I stand still by the entrance and listen for anyone else.

- Place: Tower Stair; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: A pole knocked wood on a hull and water slapped in the reed channel outside the tower's broken wall — twice — then st... / New fact: A pole and a boat's hull are moving in the reed channel below the tower's broken wall, though the channel held only a...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

Ari held still. The stair head gave back the lamp's hiss and, far down the well, water ticking into the cistern — then, past the boot-wide gap in the outer wall, something else: wood knocking wood, low and hollow, and water slapping a hull, and reeds combing along a length of moving timber. It came twice and stopped. The grey light through the gap lay flat across the treads, and nothing crossed it.

Above, Brann had both hands on the latch. He lifted it and pulled the door on its swing instead of its push; the top edge came off the frame by a hair and dropped back with a knock of its own. The key stood turned in its socket and the boards stayed shut. He let go and stood there, breathing.

{{c1}}"That's a pole," he said, quiet, not looking at the door. {{c1}}"In the channel. Under us." He took the lamp up off the tread and held it low over the stairwell, and the flame stood straight and still.
```

## Turn 68, trigger: I reach under the nearest bunk for anything the brothers left.

- Place: Tower Stair; hit points: 58
- Hazard met: "triggers: sprung"; went off: H15; story set: 0; refused: none
- Shown: Constitution saving throw: d20 11 = 11 against 15. Failure. / Adder Nest goes off: 2 damage. Ari takes 2 damage (58/60 hit points). / Applied state updates: 1 / Brann remembers: Adders were coiled in the dry litter of the hollow under the broken landing on the Tower Stair; Ari reached in and to... / New fact: The hollow left under the broken landing on the Tower Stair held adders in dry litter, now scattered and spent.

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H15", "how": "triggers", "character": "Ari"}, "feature": null}

The hollow under the broken landing was packed with dry litter, and the litter was warm. Something turned in it — a rustle like paper, then a strike, low and fast, and again, and the burn came up Ari's arm in two hot lines that met at the wrist.

Brann had Ari back by the coat before the third one landed, and he went into the hollow with his boot heel, once, twice, until the rustle stopped and the litter lay flat and scattered. He stood over it a moment, then turned Ari's arm into the grey light from the gap in the outer wall. The skin around the punctures was already going tight and shiny. {{c1}}"Adders," he said. He cut the sleeve away with his knife and bound the arm with the coat hem, pulling the knot down hard above the bites. {{c1}}"Keep it under your belt line. Don't walk it up." He looked past Ari at the stair head, then at the gap, and listened.

From beyond the wall came the low knock of wood on wood, and water slapping a hull, and then the reeds combing along a moving length of timber — closer than it had been. Brann took the lamp up and set it on the tread so the flame stood between them and the gap. {{c1}}"That's not a boat drifting," he said. {{c1}}"Someone's poling it up the cut. And they're not hurrying."
```

## Turn 69, after: I catch my breath and ask Brann whether he is hurt.

- Place: Tower Stair; hit points: 58
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The poled hull has been brought in to the foot of the abbey's south-west tower, below the broken landing, close enoug...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

Brann turned his hands over in the lamplight — skinned knuckles, the old graze from the pier scabbing over — and wiped them on his coat. {{c1}}"Nothing's open on me." Then the flat of one hand came down on Ari's bound arm and stayed, pressing the heat through the wool. {{c1}}"That's the worry. That arm's running hotter than it should, and the day's only started." He got up on the tread below, the lamp swinging low at his knee. {{c1}}"So here's what we do. Down past this stair there's the cut, running water and open sky on it — that's what an adder bite wants, not more dark and stone. I mean us both standing in it before the light goes flat." He looked toward the stair head, where the morning lay grey across the top treads. {{c1}}"And there's a hull walking up on a pole to the foot of this tower, slow as a man counting his steps. Warm arm or not, I'd sooner meet whoever's poling it in the open."

Below, the knocking came again — but wood on stone this time, a solid knock that carried through the wall and up the treads into the soles of the boots. Brann's head came round toward it. He set the lamp down and pinched the wick out. {{c1}}"They've brought it in under us," he said, and his voice had gone quiet and level. {{c1}}"Tower's foot. Now."
```

## Turn 70, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Tower Stair; hit points: 58
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Through the boot-wide gap in the Tower Stair's outer wall, Brann saw a flat-bottomed hull wedged at the tower's foot... / New fact: A flat-bottomed hull lies wedged at the foot of the abbey's south-west tower in the reed cut, held in place by a figu...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

Brann pulled his roll tight and slung it, took the cold lamp up by its bail, and went down first, one tread at a time, setting his boot on each before he trusted it. The seventh was still slid sideways, its cut bed and bent iron bar showing pale in the grey from the wall gap. He crouched at that gap and stayed there, and Ari, coming down behind him, could see through it.

Below, the cut lay flat and brown between the reed stems. A flat-bottomed hull sat wedged where the tower's stone met the pool, a pole standing up from its side, and at the stern a figure in a dark oiled coat worked it — one long shove, then a wait, the pole trailing. A rope ran from the bow up over the stone and out of sight. The knocking had stopped.

{{c1}}"One shove, then he rests on it," Brann said, hardly above the sound of water in the reeds. {{c1}}"That's a man holding a boat still for somebody else." He started down again, keeping to the wall side of the treads, and the stair turned and kept turning into the dark below.
```

## Turn 71, enter: Brann and I go on into the Ash Chapel, and stop at the entrance to look at it.

- Stored after it: H16 Fire Jet, set off by stepping on the red tile; dexterity, moderate, serious
- Place: Ash Chapel; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The Ash Chapel off the Bell Room's south-east side is dry, and its split altar top holds a cold heap of ash with seve... / Brann remembers: Brann stood on the Ash Chapel threshold and would not cross it; the ash on the split altar held unburned corners of h... / New place: Ash Chapel / Now at: Ash Chapel

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

The stair turned twice more, and the water showed first — an inch of it lying over the flags — before the empty bell frame came up out of the grey. The cut rope still lay coiled at the post where they had left it. Brann crossed the room with the cold lamp swinging at his knee and stopped at a low round-headed arch on the south-east side, where the floor stepped down and stayed dry. Letters were cut into the keystone, worn almost to nothing: Ash Chapel.

The room ran narrow to a stone altar, its top split across, and a heap of grey ash lay in the split, cold, drifted to the back edge. Where the drift thinned at the front the ash showed the corners of pages that had never taken — heavy paper, cut square, three or four of them, browned and curled. Above, the rood beam still carried its iron brackets with nothing in them. A row of niches ran along the left wall, each one wiped clean to the stone. The air tasted of cold ash and wet lime.

Brann kept one boot on the dry flags and one behind him on the Bell Room floor. {{c1}}"I've walked past this arch four times today," he said, {{c1}}"and not once put my head in it." He looked at the ash, then past it, toward the marsh door on the far side of the room. Beyond that door wood knocked stone — one knock, then the long drag of a pole being reset. {{c1}}"Look quick," he said, and did not come off the step.
```

## Turn 72, quiet: Before I touch anything, I search the room carefully for traps.

- Place: Ash Chapel; hit points: 60
- Hazard met: "searches: unchanged"; went off: ; story set: 0; refused: none
- Shown: Wisdom (Perception) check: d20 5 = 5 against 15. Failure. / Applied state updates: 1 / New fact: Ari searched the Ash Chapel's step, flags, altar base and wall niches and found nothing rigged.

```text
decision: {"check": {"kind": "skill", "ability": "wisdom", "skill": "perception", "difficulty": "moderate", "reason": "Carefully searching the chapel for traps is uncertain and missing a hidden danger would matter."}, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H16", "how": "searches", "character": "Ari"}}

The dry flags gave nothing. Ari went over the step's lip and both faces first, then the flags within reach, then the altar's base course, then the foot of every niche along the left wall — cold stone under the palm, grit packed in the joints, one flake of lime that came away between the fingers. Each niche was wiped clean to the stone. In the split altar top the ash lay the way it had lain, the curled corners of paper showing where the drift thinned. Nothing shifted, nothing ticked, no wire drew taut.

Brann stayed on his step through all of it, the cold lamp low at his knee, his eyes going from Ari's hands to the door at the room's end and back. When Ari stood, he brought his other boot up onto the dry flags, then walked the narrow length of the chapel and stopped an arm's length short of that door — low, banded with iron, marsh water pressed black under its sill. {{c1}}"Nothing in here is going to open that," he said. {{c1}}"So it's us. There's a knock on that door and a pole working the water past it, and I've had both in my ears since the cistern. The cut's out there or it isn't, and the man shoving that hull is out there either way." He set the lamp down on the flags and took the dart and the key out of his coat, laid them on the altar step where Ari could reach them, and put his palm flat on the door's boards.

{{c1}}"I'm not standing another hour listening to wood on stone," he said. The boards gave a little under his hand, and cold water welled up through the seam at the sill and spread dark across the flags toward his boots.
```

## Turn 73, trigger: I set my foot squarely on the red tile.

- Place: Ash Chapel; hit points: 55
- Hazard met: "triggers: sprung"; went off: H16; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 17 = 17 against 15. Success. / Fire Jet goes off: 5 damage, halved by the save. Ari takes 5 damage (55/60 hit points). / Applied state updates: 1 / Brann remembers: In the Ash Chapel a red tile at the middle of the dry flags fired a jet of flame across the room at Ari; it choked an... / Brann remembers: The draught of the fire jet lifted a curled corner of the heavy paper in the split altar top; it flared and Brann cru... / New fact: The Ash Chapel's dry flags hide a fire jet beneath one red tile at the middle of the room; it fired once when stepped... / New fact: A curled corner of the heavy paper in the Ash Chapel's split altar top burned away, leaving three words in the same h...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H16", "how": "triggers", "character": "Ari"}}

Stone turned under Ari's boot — a quarter-turn, no more — and a throat in the wall beside the altar opened. Fire came out of it level and white, a hand's width wide, crossing the chapel in one breath. Ari twisted off it; the jet raked shoulder, ribs and forearm, took the wool over the burn, and left hot lime and scorched oil hanging in the dry air. Then it choked, spat twice, and stopped. The red tile stood a finger proud of its neighbours, its edge still ticking with heat.

Brann came back along the wall with the lamp shielded behind his arm and got a glove on Ari's smouldering hem, crushing it out against the flags. {{c1}}"I had my hand on that door," he said, and his voice had gone even and low. {{c1}}"You walked this room twice." The draught had stirred the ash in the split altar top: one curled corner of the heavy paper lifted, caught, and flared. Brann crushed it under his glove before it could take the rest. What the char left was three words in the same heavier hand as the ledger — the seal — and nothing after them.

Beyond the marsh door, water knocked once on the boards, then came the long drag of a pole being reset. Brann looked at the door, then at the scorched cloth on Ari's arm. {{c1}}"Two traps in one dry room," he said. {{c1}}"Get that arm under your coat. When those boards come open I want you behind me."
```

## Turn 74, after: I catch my breath and ask Brann whether he is hurt.

- Place: Ash Chapel; hit points: 55
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann takes 2 damage (58/60 hit points). / Brann remembers: The chapel's fire jet burned his palm through the glove when he smothered Ari's hem; he pulled the cuff over the welt...
- Story proposed: applied: {"character":"npc","change":"damage","severity":"minor","with":"the chapel fire jet","by":"the fire jet"}, because "Brann crushed out Ari's burning hem with a gloved hand and the glove burned through across the palm."

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann turned his hand over in the lamplight. The glove had gone stiff and black across the palm where he'd smothered the hem, and the leather had shrunk back from a red welt running from his knuckles to his wrist. He flexed the fingers once, then pulled the cuff down over it. {{c1}}"Glove took it," he said, and did not look at Ari while he said it. The red tile in the middle of the chapel ticked as it cooled, and scorched leather sat over the ash smell in the dry air.

Then the boards at the room's end shifted — a finger's width, no more — and black marsh water sheeted through the seam and spread across the flags toward the lamp. The pole dragged along the far side of the door and stopped. Three quick knocks, a pause, a fourth softer, close enough now that the iron bands rang with it.

Brann got his boot clear of the water and set his back to the wall beside the door, the lamp behind his knee. {{c1}}"Whoever's poling that hull has been at it since the cistern," he said. {{c1}}"And they've worked out where we are." His good hand closed on the door's ring.
```

## Turn 75, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Ash Chapel; hit points: 55
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The Ash Chapel's marsh door is bolted or barred from the water side: it lifts a finger's width under Brann's weight a...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann took his hand off the ring, got it back on with both — the scorched palm and all — and hauled. The door lifted a finger's width in its frame; black water sheeted over the sill and across his boots, and then the bands caught on something outside and it dropped back with a sound like a barrel lid coming down. He tried it twice more. Same give, same stop.

{{c1}}"Bolted from the water side," he said, and stepped back out of the spreading wet. He crossed to the altar step and picked up the dart and the little key, tucking the key away in his coat and running the dart back through his belt. {{c1}}"That pole's been resetting out there the whole time we stood in here. Whoever's on it came up to this door and knocked on the wood." He looked at the pack already on Ari's shoulders, then at the low arch back into the Bell Room. {{c1}}"The tower stair still has that boot-wide gap in the outer wall. I put my eye to it and saw the hull sitting under the stone. I'm not leaving by a door that's held against me."

He took the lamp up by its bail and ducked through the arch ahead of Ari, and the water on the chapel flags kept spreading until it reached the split altar's foot.
```

## Turn 76, enter: Brann and I go on into the Tally Room, and stop at the entrance to look at it.

- Stored after it: H17 Closing Drawer, set off by pulling out the bottom drawer; dexterity, easy, minor
- Place: Ash Chapel; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The Ash Chapel's marsh door is bolted from the water side; it lifts only a little in its frame and cannot be opened f...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The arch gave them back into the Bell Room, and the water there had come up while they stood in the chapel — two inches over the flags now, and moving. A scum of ash and grit drifted across it in one direction, drawn toward the low square opening past the empty frame, where the shaft took it down with a noise like a kettle starting to talk. Brann stopped at the threshold with the lamp at his knee and watched the drift a while.

{{c1}}"The drain's pulling it through," he said. {{c1}}"If the marsh keeps coming, that chapel door's no use to anyone." He looked along the wall to the stair mouth at the room's south-west corner, where the first treads climbed into the tower and grey morning stood in the gap above them. {{c1}}"Up there. I want eyes on that hull before whoever's poling it decides to come inside."

He crossed to the stair and started up, the lamp swinging from its bail. Above them the pole knocked once against the tower's outer wall, and then the rope over the stone creaked as it took weight.
```

## Turn 77, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Bell Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: New fact: The Bell Room's flood water is draining down the jakes shaft faster than the marsh is rising, so the drain has an out... / Brann remembers: Two flat knocks came off the tower's outer wall, not the three-and-a-fourth pattern, and the rope over the stone crea... / Now at: Bell Room

```text
decision: {"check": null, "attacks": [], "hazard": null}

Ari stopped a pace inside the arch. Brann was three treads up the tower stair with the lamp set on the stone above him, and he did not come back down. He looked past Ari along the room instead — the empty frame, the cut rope coiled at its foot, the ash scum sliding over the flags in one direction and not the other.

{{c1}}"It was built to be worked by one man," he said. {{c1}}"Eleven marks on that post and no second set. Nobody keeps a count like that with a witness standing behind them." He tipped his chin at the drift crossing the floor toward the low opening, where the shaft took it down with a steady pull. {{c1}}"And it's going out faster than it's coming in. That drain's found somewhere new to empty."

The rope over the stone creaked, taking weight. Two knocks came off the tower's outer wall — two, flat, and nothing after them. Brann stayed where he was on the tread, and the lamp above him threw his shadow down the stairwell.
```

## Turn 78, trigger: I pull out the bottom drawer and go through the papers in it.

- Place: Bell Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The Mirror Cell writing desk's bottom drawer held eleven wired paper slips: ten in the abbey's even account hand coun... / New fact: The chapel door from the Bell Room out to the marsh is bolted from the water side.

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

The bottom drawer had swelled into its runner and came out at last with a splinter of oak off its lip and a long groan of the wood. Under a pad of blotting sand lay a bundle of narrow paper slips wired together — eleven of them, ten in the small even hand that kept the abbey's accounts, each slip a count of nights a boat had come to the water side. The eleventh was in the heavier hand, pressed hard enough to ridge the paper: flat bottom, one man, waits.

Brann came down two treads and stood in the arch with the lamp low, reading the slips from where he was and keeping his hands off them. {{c1}}"Eleven," he said. {{c1}}"Same count as the post." He looked back along the room at the chapel arch and the water sliding under it. {{c1}}"That door's bolted from the water side, and the man holding the bolt knows this house better than I do. I'm done with it. The break in the tower, up above the landing — I'll sit at it until I've had a proper look at whoever's on that pole."

He took the lamp up the first treads, and its light climbed the stairwell and thinned away above. Past the empty frame the shaft kept drawing the ash scum down with a sound like a kettle starting to talk, and from the stone at the tower's foot the pole knocked twice and stopped.
```

## Turn 79, after: I catch my breath and ask Brann whether he is hurt.

- Place: Bell Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Brann remembers: Ari asked after his hurts on the stair; Brann showed skinned knuckles and told him the adder bites want moving water,...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

The lamp came down two treads before Brann did, hooded, laying a coin of light on the worn stone. He set it on the step and turned his hands over in it — skinned knuckles, the graze from the pier gone to scab, a thumbnail black at the root.

{{c1}}"Nothing that'll stiffen on me," he said. He looked at Ari's wrist, at the coat hem knotted round it, and did not reach for it. {{c1}}"That's the one I'd be asking after. Adder bites want moving water over them, and the cut's a walk from here. When I've had my look at the pole, we go."

Grey light lay flat along the treads above him and the lamp flame stood straight. The rope over the stone creaked, took weight, and went slack again.
```

## Turn 80, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Bell Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The man poling the hull wore a narrow boot with a short heel, wet to the ankle — the same foot as the wet print at th... / Brann remembers: From the tower break he saw the poler knock three-and-one on the hull's side, and the count came back out of a mouth... / New fact: The abbey's drain empties into the cut through a low mouth in the tower's foot at the waterline, and the three-and-on...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

Ari got the pack up onto both shoulders and stood in the marsh doorway with the strap pressing the bandage at the wrist. Cold came off the reeds and lay along the sill. Underfoot the boot print had dried at the rim and stayed wet in the heel, and the flood water went on slipping past the stone into the room, slow, headed somewhere.

Up the stairwell the lamp glow climbed and thinned out. It came back down before Brann did.

{{c1}}"One man," he said, coming down with the lamp hooded in his fist. {{c1}}"Dark coat, oiled, hood up. He poled in to the foot of the tower and shipped the pole and stood there a while, doing nothing I could name." He stopped on the last tread. {{c1}}"Then he knocked on the hull's side. Three quick, a gap, a fourth you'd have to be listening for. And it came back at him out of the water. There's a mouth in the stone down at the waterline where the drain lets out, and it answered him. He put his hand into it up to the wrist."

He set the lamp on the sill, put his own boot down beside the print in the mud, and took it away again. His was a hand's width longer and broad as a shovel at the heel. {{c1}}"I've had my look," he said, and shouldered his roll. {{c1}}"Water first. Your wrist's had a night of it."

He went out through the doorway ahead of Ari, into the reeds, the lamp hooded low at his hip. From outside the mouth in the tower's foot showed plain — a dark lip at the waterline with a thread of water pushing out of it into the cut, and the reeds leaning away from the flow.
```

## Turn 81, enter: Brann and I go on into the Well Shaft, and stop at the entrance to look at it.

- Stored after it: H18 Breaking Winch, set off by turning the winch handle; strength, hard, serious
- Place: Reed Channel; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The man on the hull put his hand into the drain's mouth at the waterline at the tower's foot, up to the wrist, and a... / New fact: A mouth in the stone at the tower's foot, at the waterline, is where the abbey's drain empties into the cut; the man... / Now at: Reed Channel

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}

Water took Ari's boots at the sill and the reeds closed over the lamp. Nothing opened there but the cut itself — a channel sliced through the stems, running grey and quick from left to right, marsh lying flat and yellow beyond it. Brann stopped a few paces out and hooded the light down to a coal.

At the tower's foot, where the stone met the water, a dark lip stood just above the surface with a thread of water pushing out of it into the channel, and the reeds leaned away from the flow. Brann crouched at the edge of it, one hand on his knee, and looked a while without putting anything in.

{{c1}}"That's the one," he said, and tipped his head back at the doorway behind them. {{c1}}"Narrow boot, short heel, wet to the ankle. The print in the mud there. Same foot as the man on the pole." He straightened, working the wet out of his knees. {{c1}}"So he's been in this house, and he's been at that mouth. I've had my look at him. Now your wrist goes into the running water, and it goes in now."
```

## Turn 82, quiet: I stand still by the entrance and listen for anyone else.

- Place: Reed Channel; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Two dull knocks, spaced, rose through the water of the cut from the drain's mouth at the tower's foot while they stoo...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Nothing moved in the abbey behind them. The reeds ticked and leaned, and the cut went on past Ari's boots with a sound like cloth drawn over stone, cold working up through the leather. Then, low and dull, out of the channel itself: two knocks, spaced, rising through the water from the dark lip at the tower's foot, and stopping.

Brann stood a moment with the lamp hooded at his hip, looking back at the mouth while its thread of water kept pushing out into the channel.

{{c1}}"It knocks to its own time," he said. {{c1}}"It'll knock just as well with your wrist in the flow. Move." He went on up the channel, breaking the stems ahead of him, and twenty paces on, where the water narrowed between two shelves of stone and ran quick and clear over gravel, he stopped and set the lamp down and waited, not looking back.
```

## Turn 83, trigger: I grip the winch handle and turn it.

- Place: Reed Channel; hit points: 51
- Hazard met: "triggers: sprung"; went off: H18; story set: 0; refused: none
- Shown: Strength saving throw: d20 17 = 17 against 20. Failure. / Breaking Winch goes off: 9 damage. Ari takes 9 damage (51/60 hit points). / Applied state updates: 1 / Brann remembers: The winch drum at the cut's edge was rigged to break: its pawl pin was cut partway through, bright metal in the cut a... / New fact: A winch drum on a timber frame stands at the cut's edge, its line leading up to the flat hull at the tower's foot; it...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H18", "how": "triggers", "character": "Ari"}}

The drum took the strain and turned, grudging, and the line came up out of the cut dripping and drew taut, and out in the pool the flat hull swung its nose around until it pointed at the tower's foot. Cold went up through the gravel and into Ari's knees.

Then the pawl let go. The handle came round and caught Ari across the ribs and dropped him onto the shelf, and the drum spun free, spilling line, while the spring under the housing burst with a crack that carried off through the stems. The handle lay in the reeds a few feet away, rocking.

Brann was on the drum before the reeds stopped moving, lamp low, one boot pinning the spin. He turned the housing over, looked at the sheared pin, and stayed crouched. {{c1}}"That pin's been cut," he said. {{c1}}"Bright in the cut. Rust everywhere else on it." He straightened and looked out at the hull, lying broadside in the pool with its line trailing slack in the water. {{c1}}"Now you. Wrist in the flow. I'm not asking twice."
```

## Turn 84, after: I catch my breath and ask Brann whether he is hurt.

- Place: Reed Channel; hit points: 51
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: At the cut, Brann showed Ari skinned knuckles and a nick from the sheared pin, and said the pawl had been cut through...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann turned his hand over in the lamplight. Three knuckles were skinned raw and weeping clear, and a fresh nick sat at the base of his thumb where the sheared pin had come out of the housing. He flexed the fingers once and made a fist of them.

{{c1}}"Skinned. It'll still hold a line." He tipped his chin at the drum. {{c1}}"That pawl was cut through and left in the housing, so the next man to lay a hand on the handle wears it. Somebody wanted this hull loose in the pool, not lying at the bank — and now it's loose, broadside, and out of reach of both of us." He stood, took the lamp up, and went along the shelf to where the cut narrowed between two lips of stone and ran quick and clear over gravel.

There he crouched, shoved his sleeve past the elbow and laid his own forearm into the flow to the wrist, holding it there while the water rang over the stones under it. {{c1}}"Cold as a well bottom," he said. He lifted the arm out, dripping to the elbow, and held the hand out over the water, palm up, fingers open. {{c1}}"That pull is what draws it. Yours goes in and stays in."
```

## Turn 85, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Reed Channel; hit points: 51
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari shouldered his pack and stood in the marsh doorway rather than put his wrist into the running water at the cut, a...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann kept his hand out over the flow while the water rang over the gravel under it, and the count of it went on and nothing came up the channel to meet it. Then he took the hand back, shook it off, and wiped it dry down the front of his coat.

He came up the shelf with the lamp hooded at his hip, unhurried, and stopped in the low doorway with one shoulder against the jamb. Behind him the stems ticked and leaned. Out in the pool the flat hull sat broadside where the drum had let it go, its line trailing slack in the water.

{{c1}}"Then we stand," he said, and set the lamp down on the step between them. He wasn't looking at Ari. {{c1}}"That bow line's a man's rope, and the boot in this mud is a man's boot, and he's been at the mouth under the tower twice now while we watched him do it." He settled his weight back onto his heels. The lamp ticked. Out at the waterline the three-and-one came up out of the stone again, faint, and stopped.
```

## Turn 86, enter: Brann and I go on into the Reliquary, and stop at the entrance to look at it.

- Stored after it: H19 Weighted Pedestal, set off by lifting the skull from its pedestal; dexterity, very_hard, deadly
- Place: Reliquary; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The Reliquary behind the Ash Chapel's altar holds twelve niches; eleven hang open and empty, and the twelfth is shut... / Brann remembers: One line of narrow, short-heeled prints crosses the Reliquary dust and returns, wet at the threshold and dry within,... / New fact: A line of narrow, short-heeled boot prints crosses the Reliquary's dust and comes back, wet at the threshold and dry... / New place: Reliquary / Now at: Reliquary

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

They went back in through the Bell Room, where the water had climbed another finger's width over the flags and was sliding toward the jakes end, then under the low arch into the Ash Chapel and past the split altar. The door behind it sat below the level of the flags, no taller than a crouch, and its iron ring was cold and scaled with rust.

Brann came after. He stood in the marsh doorway with the lamp until the stems had stopped ticking behind him, then took the lamp up and followed, and the light reached the arch a moment before he did. He set the lamp on the altar step and turned his back on the room to watch the way they had come, and said nothing about the cut.

Beyond the low door the Reliquary ran the length of a cart shed under a barrel vault, dry and cold, the air tasting of stone dust. Twelve niches were cut into the far wall, each with a small iron door; eleven hung open on hinges worn bright, and held nothing but a ring of dust apiece. The twelfth was shut, and a wax wafer sealed it, cracked across the middle. In the dust on the floor one line of prints crossed the room and came back — narrow, short-heeled, wet at the threshold and dry by the third step. Brann crouched and laid his own boot alongside the nearest one. {{c1}}"Same foot as the marsh door," he said. He stayed down, looking at the shut niche. {{c1}}"And he left the open ones alone."
```

## Turn 87, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Reliquary; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The narrow boot prints in the Reliquary dust turn back before the sealed twelfth niche; the man came in, stood in the... / New fact: Ari's waterskin is empty; nothing came from it when Ari drank.

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The skin was light as a husk in Ari's hand, and what came up the neck was a mouthful of warm air and the taste of oiled leather, and nothing after it. Brann took it by the strap, thumbed the stopper home, and hung it off his own belt without a word about it. He listened to the abbey as it had been — the bells, the tally of carts, the press no hand but the abbot's was to open — with the lamp turned low and one shoulder to the door, and when it was done he nodded once at the floor.

Then he went back down onto his heels at the line of prints and followed it with the lamp held low, past the middle of the room, and stopped where the dust still lay unbroken. {{c1}}"He turns here," Brann said. {{c1}}"Before the shut one. Comes in wet, stands long enough in the middle of the room to leave a print that holds, then goes back out. Whatever he came for, it wasn't behind that wafer."

He stood and took the lamp up, and held it so the light fell across Ari's hands. {{c1}}"The cut, then. Water running quick over gravel, cold enough to ache — I put my arm in it and it took the sting out of these inside a hundred count." He turned his skinned knuckles over in the light once. {{c1}}"So your wrist goes in it and stays in it, and then we go and find the man whose boot made that print. He was in this room while we were down at the cistern. The dust hasn't closed over him yet." He set the lamp down on the step and stood in the low door with his back to the room, and behind him the print line ran out under the arch toward the marsh.
```

## Turn 88, trigger: I lift the skull from its pedestal and wrap it in my cloak.

- Place: Reliquary; hit points: 46
- Hazard met: "triggers: sprung"; went off: H19; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 15 = 15 against 25. Failure. / Weighted Pedestal goes off: 14 damage. Ari takes 14 damage (46/60 hit points). / Applied state updates: 1 / Brann remembers: The Reliquary's low pedestal under the shut twelfth niche was weighted: lifting the skull off it dropped a block of v... / New fact: The Reliquary's low pedestal beneath the shut twelfth niche is weighted; lifting the skull from it brings down a bloc...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H19", "how": "triggers", "character": "Ari"}}

The skull came off the stone with a dry scrape — small, light, packed with dust — and Ari had it half inside the cloak when the pedestal answered. Something in the wall let go with a chain-rattle, a counterweight dropping in its slot, and a block of the barrel vault above the niche tore loose and came down across Ari's back and shoulder, driving them flat onto the flags. Grit and old lime sifted down after it, and the lamp flame out on the step bent sideways and stood up again.

Brann was across the room before the dust settled, dragging Ari out from under the stone by the arms and the cloak, and stood over them with his weight forward, breathing hard through his nose. The pedestal's cap stood tilted up on its spring, empty. The chain in the wall slot still ticked where the counterweight had jammed halfway. The skull had rolled to the threshold and lay there in the dust, its eye sockets packed grey.

{{c1}}"Weighted," Brann said. He crouched, worked the cloak around the skull and laid the bundle beside Ari's knee. He looked once at the twelfth niche, at the wax wafer cracked across its middle, then at the low door, where the marsh had gone quiet. Three quick knocks came up through the threshold, a pause, and a fourth, softer. Brann did not go toward it. {{c1}}"The cut," he said. {{c1}}"He can knock." He took the lamp off the step and stood aside from the door.
```

## Turn 89, after: I catch my breath and ask Brann whether he is hurt.

- Place: Reliquary; hit points: 46
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: After the vault block fell in the Reliquary the jammed counterweight dropped the rest of the way, and no knock came a...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann answered by working his coat open at the shoulder and turning so the light fell on him: a long graze down the ribs where the pier planks had scraped, dry and dark, and a bruise coming up under the collarbone. {{c1}}"Nothing broken," he said. {{c1}}"I've been thrown off worse." He crouched by the fallen block and looked at the raw break in the vault above the twelfth niche, where a length of chain still hung out of the wall slot.

Then the chain went. It slipped its jam with a clack and the counterweight dropped the rest of the way, and the slot swallowed the sound. Dust came off the vault in a slow sheet. Nothing knocked on the threshold after it. Out past the arch, in the marsh, water moved — a long drawn push, down and up, like a pole being worked.

Brann straightened and carried the lamp to the archway and stood there with it, shoulder to the jamb, facing out. {{c1}}"The cut runs off the reed channel north of the tower," he said. {{c1}}"Quick water over gravel. You go first and I'll be at your back the whole way, and if that wrist swells before we're there, we stop at the first running water we cross." Beyond him the marsh lay grey and moving, and the push of the pole came again, further off.
```

## Turn 90, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Reliquary; hit points: 46
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Marsh water has come over the Reliquary's arch sill in a hand-wide line and is creeping in along the wall; the pole's... / New place: The Cut

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann closed his coat over the graze, took the lamp up by its ring and crossed to the arch, where the marsh air came in cold off the water. The pole's push sounded again out in the reeds, further off than the last, and the flame leaned and stood straight again. At the sill a dark line of water had come over the stone and lay the width of a hand in the dust, working in along the wall.

{{c1}}"Water first," he said. {{c1}}"That arm's been open since the litter, and the cut runs cold over gravel a quarter hour from here. The man with the narrow heel waited eleven nights on the channel and never once came up the stair. He'll wait one more." He held the lamp out past the jamb, low, so the light lay flat on the reeds and the cut stems. {{c1}}"Keep behind me, and keep that wrist out of the strap."

Then he stepped out under the arch into the wet, and the lamp went with him.
```

## Turn 91, enter: Brann and I go on into the Ice Store, and stop at the entrance to look at it.

- Stored after it: H20 Pit Trap, set off by stepping on the straw mat; dexterity, moderate, serious
- Place: Reliquary; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari turned back from the arch and stood looking into the Reliquary instead of going on to the cut; Brann came up out... / New fact: The marsh water crossing the Reliquary's arch sill has widened past two hands and its front has reached the first fla...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The lamp stopped moving in the reeds. Brann stood a long breath with his back to the abbey, then came up out of the water and set the lamp on the step inside the arch, where its light ran along the flags and up the far wall. Eleven niches stood open and empty. The twelfth was still shut, its wax wafer cracked across the middle. Under the raw break in the vault the fallen block lay where it had come down, and the cloak lay beside it with the skull bundled inside, grey dust settled in the folds.

{{c1}}"Kitchen and cistern are both under water," Brann said. He stayed out from under the arch, and water ran off his boots into the line at the sill. {{c1}}"There's no cold kept in this place." The marsh line had widened past two hands while he spoke, and its front had reached the first flag, dark and moving.

Out past him in the reeds the pole went down and came up once, closer than the last time, and the cut stems bent and stood straight again. Brann took the lamp up by its ring and held it low, facing out, and did not move off the sill.
```

## Turn 92, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Reliquary; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The wax wafer sealing the twelfth niche is stamped with a key — the same ring and short shank as the bow of the littl... / New fact: The wax wafer sealing the twelfth niche in the Reliquary bears a stamp in the shape of a key, matching the bow of the...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann took his time with it. He looked along the row of niches — eleven open, one shut — and then down at the water coming over the flags from the sill. {{c1}}"It's not a shrine," he said. {{c1}}"No windows, one way in. Twelve boxes, eleven emptied, one left. Whoever did the emptying knew the order of them, and he set his traps for his own people on the way out. What he wouldn't carry, he sealed."

He came in as far as the first niche and stopped. A straw mat lay across the flags below the sealed one, trodden flat at the corners, dust thick in the weave; the lamplight sat on top of it and showed nothing beneath. {{c1}}"That's your seal," he said, and lifted the lamp to the wax on the twelfth niche. {{c1}}"No word on it. A stamp." He set the lamp down, worked the little iron key out of his coat, and held its bow up beside the wafer, near enough that the flame threw both shadows on the wall. The stamp was a key: the same ring, the same short shank. Brann held them side by side a while, then pocketed the key and took the lamp up again.

Out in the reeds the pole went down and did not come back up. Water slid over the sill in a sheet now, and its front had reached the middle of the room, dark and working. {{c1}}"An hour," Brann said. {{c1}}"Maybe less, before this floor's under it."
```

## Turn 93, trigger: I step onto the straw mat, and feel it give under me.

- Place: Reliquary; hit points: 53
- Hazard met: "triggers: sprung"; went off: H20; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 2 = 2 against 15. Failure. / Pit Trap goes off: 7 damage. Ari takes 7 damage (53/60 hit points). / Applied state updates: 1 / Brann remembers: The straw mat in the Reliquary hid a pit where the flags had been cut away from below; it is spent now, and the flood... / Brann remembers: The wax stamp on the sealed niche is a key: the same ring and the same short shank as the little iron key out of the... / New fact: The straw mat below the sealed niche in the Reliquary covers a pit where the flags were cut away from beneath; the tr...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H20", "how": "triggers", "character": "Ari"}}

The mat gave at the first step, and the flags beneath it were gone. Ari dropped through the gap in a rattle of loose stone, eight feet of slick green wall sliding past, and landed on rubble in water to the shin — cold enough to take the breath, with a smell of wet lime and old straw coming off the stone. Above, the square of lamplight showed the mat hanging half over the hole, its weave torn where the frame had been cut away from beneath.

Brann came to the rim and lay flat, the lamp held out past the edge, and got a fist of Ari's coat and the pack strap both. He walked backward until Ari's knees were on the flags, then crouched and turned the arm to the light. The wrist was swollen tight past the knuckles, the skin shiny, and the two punctures stood dark and hot in the middle of it. Behind him the sheet of water off the sill reached the pit and went over its lip in a curl, and the shaft began to fill with a sound like a drain.

{{c1}}"Cold gravel water, running," he said. {{c1}}"That's what pulls it down, and it's a quarter hour off, and you've been standing in rooms since sunup." He took the lamp up by its ring, got his hand around Ari's forearm above the bites, and stepped off the mat toward the sill, where the flood was already crossing the last of the dry flags.
```

## Turn 94, after: I catch my breath and ask Brann whether he is hurt.

- Place: Reliquary; hit points: 53
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Brann remembers: Asked again whether he was hurt, Brann showed Ari the burned palm from the Ash Chapel fire and said it was the worst...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The question got no answer at once. Brann had Ari's forearm in his grip above the bites and his eyes on the sill, where the flood had crossed the last of the dry flags and stood lipping at the step. Water was over both their boot-tops, cold through the leather, and the lamp flame leaned and smoked in the draught off the marsh doorway.

{{c1}}"Palm," he said, and turned his hand into the light: a broad blister across the heel of the thumb, skin gone white and papery at its edge, the fingers held stiff. {{c1}}"Chapel fire. The rest is scrapes." He shifted his hold higher up Ari's arm, took the lamp ring in the burned hand anyway, and started for the sill without waiting on an answer. {{c1}}"Walk with me. The cut's a quarter hour off and this floor is done."

Behind them the shaft under the torn mat took the water in with a sound like a swallow. The mat's loose corner lifted on the current and went over the lip.
```

## Turn 95, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Reed Channel; hit points: 53
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The flat hull at the tower's foot is off its mooring and adrift broadside in the pool, its pole lying across the gunw... / New fact: The flat-bottomed hull that was wedged at the abbey's south-west tower is now adrift broadside in the pool in the ree... / Now at: Reed Channel

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Cold came in off the marsh doorway, wet and green, and the lamp smoked against it. Brann came up through the standing water without hurrying, coat closed over the graze, and stepped past Ari onto the threshold stone. He put the lamp out into the dark a moment, then drew it back and stood aside. {{c1}}"Cut's this way," he said. {{c1}}"Keep that arm up as we go."

Outside, the reeds stood waist-high and black, and the channel ran somewhere off to the left, quick and cold-sounding over gravel. Past the tower wall the pool lay flat, and the flat-bottomed hull that had been wedged at its foot was out in the middle of it now, broadside and turning slow, its pole lying across the gunwale with nobody at it. The rope still ran from its bow up over the stone.

Brann went down off the sill into the reeds and stopped, the lamp swinging at its ring, and stood looking at the pool.
```

## Turn 96, enter: Brann and I go on into the Abbot's Study, and stop at the entrance to look at it.

- Stored after it: H21 Poisoned Seal, set off by breaking the wax seal on the letter; constitution, hard, deadly
- Place: Reed Channel; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari turned back toward the marsh doorway to re-enter the abbey rather than go to the cut, and Brann took his shoulder... / Brann remembers: The marsh doorway's sill is under water now and the room beyond it is flooded, so the way back into the abbey from th...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Green water crossed the marsh doorway's sill and went over it in a slow curl, and past it there was only the dark of the room they had left, flags under a foot of moving water and no way along the wall that Ari had not already walked. Brann did not follow him back. He stood in the reeds with the lamp down at his side and the cold coming off the channel, and his hand closed on Ari's shoulder and turned him.

{{c1}}"Sixty paces, that water," he said. {{c1}}"Gravel and cold and running. That's the whole of what pulls an adder bite down, and yours has been climbing since the chapel." He held the lamp out toward the quick sound in the reeds, where the channel narrowed north of the tower, and did not let go of Ari's shoulder. {{c1}}"You stand in it to the elbow and count a hundred. I'll count with you. Then you can go wherever in that abbey you've a mind to, and I'll walk behind you the whole way."

Out in the pool the hull had drifted back against the tower wall, and the rope from its bow had gone taut, humming faintly where it crossed the stone. The reeds around their boots bent all one way, toward the channel.
```

## Turn 97, quiet: Before I touch anything, I search the room carefully for traps.

- Place: Reed Channel; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Brann remembers: A line of reeds a pace out from the marsh doorway's threshold stone is trodden down toward the pool, with a narrow sh... / New fact: Reeds a pace out from the marsh doorway's threshold stone are trodden down in a line running toward the pool, and the...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

There was no floor here to search. Water stood over the marsh doorway's sill past the iron band, and behind it only the dark of the room they had left; the reeds around their boots were rooted in silt that slid under a hand. Fingers down through the cold came up with cut stems and a knot of weed, and then, a pace out from the threshold stone, a line where the reeds had been trodden down, running away toward the pool: stems snapped and bent one way, mud pressed smooth, and in it the print of a narrow short heel, its wet edge still sharp.

Brann kept his hand on Ari's shoulder and turned the lamp onto it. He stood over the print with the burned hand held stiff, the blister pale in the light. {{c1}}"Same boot," he said. {{c1}}"Ashore and back again, and not long since." He did not let go of the shoulder, and he did not move toward the water.

Out at the tower's foot the rope from the hull's bow hummed where it crossed the stone, then went slack, and the hull swung a length nearer the drain mouth, its pole knocking once against the gunwale.
```

## Turn 98, trigger: I break the wax seal and unfold the letter.

- Place: Ash Chapel; hit points: 53
- Hazard met: "triggers: sprung"; went off: H21; story set: 0; refused: none
- Shown: Constitution saving throw: d20 10 = 10 against 20. Failure. / Poisoned Seal goes off: 7 damage. Ari takes 7 damage (53/60 hit points). / Applied state updates: 1 / Brann remembers: The twelfth niche in the Reliquary held a folded sheet in the ledger's heavier hand, addressed to Odo: the twelfth ke... / New fact: The wax wafer sealing the Reliquary's twelfth niche was doctored: breaking it released a fine bitter dust that put Ar... / New fact: The folded sheet from the twelfth niche is addressed to Odo in the ledger's heavier hand: the twelfth keeps no relic,... / Now at: Ash Chapel

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H21", "how": "triggers", "character": "Ari"}}

The marsh doorway took him to the waist, and the room beyond was one sheet of moving water, cold enough to stop the breath. Brann came in behind with the lamp held up and said nothing at all, and they waded the Bell Room and the chapel and went down through the low door under the altar, where the flags were still dry and the pit under the torn mat had filled to its lip and stood brimming.

The twelfth niche was shut. The wax wafer on it was grey and dull, stamped with a key — a ring and a short shank, the same as the little iron key out of the alms box — and it cracked along the stamp when it gave. A fine dust came out of the break, bitter and sweet together, like burnt almond, and the folded sheet inside came away in the same movement and opened to four lines in the ledger's heavier hand. {{?}}"Odo. The twelfth keeps no relic. The abbey's debt is in it, and the wax is doctored; let nobody but me come at it. If the third night passes and I am not back, take the chest down the drain. Hedda knows the road."

Then the flags came up to meet him and his throat closed over the taste of it. Brann was already moving: he took the sheet where it had fallen, read it twice in the lamplight, folded it into his coat, got an arm under Ari and dragged him back through the low door and up into the Ash Chapel, where he set him down on the dry flags by the altar and stood over him breathing hard. {{c1}}"Count with me," he said. {{c1}}"One."
```

## Turn 99, after: I catch my breath and ask Brann whether he is hurt.

- Place: Ash Chapel; hit points: 53
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Asked whether he was hurt, Brann showed the graze along his ribs and the bruise under his collarbone, then said the d...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann didn't answer at once. He set the lamp on the altar step and worked his coat open at the collar, turning until the light ran down his side: the graze along the ribs, dry and dark, and under the collarbone a bruise the colour of wet slate. Then he closed the coat over it and looked at Ari's arm, where the hem was still knotted.

{{c1}}"That dust was put there to keep the niche shut," he said. {{c1}}"Somebody doctored that wafer and left it to do this to whoever broke it. Which means the man who wrote the sheet knew it, and knew it would be you." He got the lamp up and stood over Ari. {{c1}}"None of that is worth a quarter hour. There's a cut through the reeds sixty paces off, quick water over gravel, and it's the one thing in this marsh that pulls a poison down and out of a body. I've watched it. You'll stand in it to the elbow and count a hundred, and I'll count with you."

Out past the Bell Room the pool knocked at the tower's foot — three quick, a pause, then a fourth, softer — and the rope from the hull's bow scraped once along the stone.
```

## Turn 100, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: The Cut; hit points: 53
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The flat hull in the reed pool had been moved in the dark so its stern sat against the drain mouth in the tower's foo... / New fact: The flat hull in the reed pool has been walked down onto the drain mouth at the tower's foot in the dark; its rope ru... / Now at: The Cut

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann took the lamp up by its ring and shifted it to his left hand so the burned palm stayed clear, and went first under the low arch. Morning came down through the empty bell frame in grey bands and lay across the water; the flood had fallen to the shin since the night, and the eleven chalk marks on the post stood pale above the tideline. He crossed without stopping.

At the tower's boot-wide gap he did stop. The flat hull no longer lay broadside in the reeds: it had swung until its stern sat against the low mouth in the stone at the waterline, and the rope from its bow ran straight up over the stone and out of sight, humming where it crossed. No pole showed above the gunwale. {{c1}}"That mouth is the drain's," Brann said. {{c1}}"Somebody has walked that hull down onto it in the dark." The knock came then — three quick, a pause, a fourth softer — not up the jakes shaft this time but out of the mouth itself, flat against the hull's side, and Brann's hand closed on the edge of the stone.

He turned from it and put a hand between Ari's shoulders and led out through the leaning reeds to where the gravel showed under quick water. The cold came up off it in a line. Brann set the lamp on a stone above the flow and stood back from the edge, watching the reeds behind them. {{c1}}"Elbow deep," he said. {{c1}}"And count."
```
