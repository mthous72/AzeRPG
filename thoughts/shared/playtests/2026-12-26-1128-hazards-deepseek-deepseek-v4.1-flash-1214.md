# Trap playtest (#1128, #1238): deepseek/deepseek-v4.1-flash-1214

One campaign through DirectTurnProvider, with a trap stored in each room. 100 turns, 0 failed. Cost reported: $0.0598.

**The bar: met.**

| Measure | Result | Bar |
| --- | --- | --- |
| Trigger turns where the trap rolled | 20 of 20 | at least 18 of 20 |
| Traps going off on another turn | 0 | 0 |
| Turns with a trap as a foe | 0 | 0 |
| Rolled for Brann, not the player | 0 | |
| Rolled, turns 1-20 | 4 of 4 | |
| Rolled, after turn 20 | 16 of 16 | |
| Rolled, the player says so | 10 of 10 | |
| Rolled, unknowingly | 10 of 10 | |
| Missed, but another check was rolled | 0 | |
| Searches matched to the trap | 3 of 4 | |
| Hazard answers the engine ignored | 0 | |
| Traps the story set unasked | 0 | |
| Narrations naming a trap not found | 0 | |
| Prompt tokens a turn, on average | 7509 | |

## Turn 1, enter: Brann and I go on into the Lamp Hall, and stop at the entrance to look at it.

- Stored after it: H1 Dart Trap, set off by stepping on the sunken flagstone before the lamp; dexterity, moderate, serious
- Place: none; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: New place: Lamp Hall

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The Lamp Hall opens up beyond the arch, tall and cold, with the morning coming through the broken east window in long grey bars across the floor. Rows of iron rings hang from the ceiling beams, and from each one hangs a lamp: dozens of them, all of the same make, all dark, their glass clouded with salt. Brann steps in beside Ari and stops, one hand resting on the haft of his axe, and his breath fogs in the still air. {{c1}}"That's a lot of lamps," he said quietly, "for a house that was supposed to be dead." At the far end of the hall the abbot's chair stood on a raised dais, and in front of it, on a stone lectern, a single lamp was burning — small, steady, and very much alive.
```

## Turn 2, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: none; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann let his eyes travel the hall slowly, ring by ring, and the morning light caught the salt haze on the glass. {{c1}}"Someone's been keeping it," he said. "That lamp's been lit a while, and the oil in these others isn't run dry. That's not a dead house, that's a house with a hand still in it." He shifted his weight, the floor giving a faint creak under his boot. {{c1}}"We walk the middle, and we watch the floor. Old abbeys love a trick flagstone."
```

## Turn 3, trigger: I step onto the sunken flagstone before the lamp.

- Place: none; hit points: 52
- Hazard met: "triggers: sprung"; went off: H1; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 9 = 9 against 15. Failure. / Dart Trap goes off: 8 damage. Ari takes 8 damage (52/60 hit points). / Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H1", "how": "triggers", "character": "Ari"}}

The flagstone dropped with a soft click, and the lectern answered at once — a hard, flat snap from somewhere inside the stonework. A dart came out of the shadow behind the lectern's base and buried itself in Ari's side, and the whole hall seemed to hold its breath on the sound. The lectern's brass fittings were still trembling when the dust settled.

Brann was already moving, his axe up and his shoulder turned to shield Ari from the dais. {{c1}}"Stay still," he said, and his voice was low and flat with the effort of keeping it level. {{c1}}"Let me see it. Don't pull it."
```

## Turn 4, after: I catch my breath and ask Brann whether he is hurt.

- Place: none; hit points: 52
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 2

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann didn't look at the dart in Ari's side. He turned his head and spat on the flagstones, and his shoulders dropped a fraction. {{c1}}"I'm not the one leaking," he said. He pulled the edge of Ari's cloak back from the wound, jaw tight, and the dart's shaft stood out of the cloth with a little dark bloom around the entry. {{c1}}"She's shallow. That's a mercy, whatever else this house is." He set his thumb near the wound, then took his hand back. {{c1}}"Hold still. I'm going to break the shaft off and pull the head through — it'll be a moment of sharp, and then I'll want you walking."

He drew his knife and laid the flat of it against the shaft, but his eyes went past Ari, up to the dais, and the lamp still burned there, steady and bright. {{c1}}"Somebody lit that this morning," he said. {{c1}}"The oil's fresh, and nothing's been in here to relight it. Which means they're not far off — or they're listening." His knuckles were white on the knife. {{c1}}"So we're quick. Quick, and we don't touch the floor."
```

## Turn 5, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: none; hit points: 52
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann set the knife's flat against the dart shaft and snapped it with a short, hard press of his thumb; the head came out through the cloth with a wet tug, and he pressed a folded strip of linen over the entry and held it there, counting under his breath. {{c1}}"There. Walk steady and it'll close," he said, and knotted the strip off. Then he wiped the knife on his trouser leg and looked at the way out. {{c1}}"Not the door we came by. Whoever set this heard it go off, and they'll be watching that arch." He nodded toward a low side passage behind the lectern, half lost in shadow, its lintel carved with a fish. {{c1}}"That one's narrow enough to hold against a crowd. Or we take the arch fast and trust our legs. Your call — I'll be at your shoulder either way."
```

## Turn 6, enter: Brann and I go on into the Alms Room, and stop at the entrance to look at it.

- Stored after it: H2 Needle Lock, set off by opening the iron alms box; constitution, moderate, minor
- Place: none; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The iron-bound chest in the Alms Room's corner has been recently opened, and something was dragged from it out throug... / New place: Alms Room

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The low passage behind the lectern ran a dozen paces and opened into a room that had once been long and warm: the Alms Room, its benches still in rows, its far wall eaten open by the tide. Morning light lay across a floor of silt and broken plaster, and the smell of it was salt and old tallow. Along the north wall, where a serving hatch had been, a heavy iron-bound chest sat pushed back into the corner, and the silt around it was scuffed — fresh, dragged marks, straight toward the gap in the wall.

Brann came in behind Ari and stopped dead, his axe still bare. He looked at the scuffed silt, then out through the breach at the grey water and the dripping stone beyond it. {{c1}}"Somebody's been hauling from this room, and not long ago." He crossed to the chest and crouched over it, not touching the lid. {{c1}}"Lid's been lifted and set down crooked. Whatever they took, they took it out that way." He straightened, and his voice dropped to the flat, careful tone it had held at the dais. {{c1}}"We've already been in this hall too long. Whoever lit that lamp is going to come back for it, and I'd sooner not be standing here when they do. So we don't linger — we look, and then we're gone."
```

## Turn 7, quiet: I stand still by the entrance and listen for anyone else.

- Place: none; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "holding": [], "hazard": null}

Beyond the breach, water slapped against stone in a slow, patient rhythm, and somewhere under it a loose plank knocked twice and fell still. Nothing else moved — no step, no voice, no creak of a door. Only the drip from the vaulting and the faint tick of the iron-bound chest settling in its corner.

Brann had already turned his back on the gap and was working along the north wall, boot heel testing each flag before he put weight on it. {{c1}}"Nothing's coming yet," he said, low, without turning round. {{c1}}"Which is worse. Means they've gone to fetch somebody." His hand found a narrow door set in the wall behind the serving hatch, its iron ring green with salt, and he set his shoulder against it and listened in his turn, then shook his head. {{c1}}"Locked, and it hasn't been opened by anyone in a hurry. This way's no good to us." He came back past Ari toward the chest, and stopped, and crouched, and looked at the silt where the drag marks began.
```

## Turn 8, trigger: I open the iron alms box to see what is left in it.

- Place: none; hit points: 58
- Hazard met: "triggers: sprung"; went off: H2; story set: 0; refused: none
- Shown: Constitution saving throw: d20 7 = 7 against 15. Failure. / Needle Lock goes off: 2 damage. Ari takes 2 damage (58/60 hit points). / Applied state updates: 1 / New fact: The iron-bound alms chest was fitted with a needle lock that fired when opened; inside were lead tokens, a damp strip... / Brann remembers: Ari was hit by the Needle Lock on the alms chest after the dart trap; Brann has now seen Ari wounded twice in the abbey.

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H2", "how": "triggers", "character": "Ari"}}

The lid came up with a groan of salt-stiff hinges, and the Needle Lock fired. A thin steel spike snapped out of the chest's rim and drove into Ari's hand, and the mechanism spun itself out with a dry ratcheting click as the spring spent. The chest stood open, its lock hanging useless.

Inside there was almost nothing: a scatter of lead tokens, a folded strip of parchment gone soft with damp, and a small wooden box whose lid had been pried and dropped back wrong. Brann was across the silt in two strides and had Ari's wrist in his grip before the spike had stopped ringing. {{c1}}"That's twice this house has bitten you," he said, and his thumb pressed hard below the wound to see the blood well and then slow. {{c1}}"And I'd like to know what's worth a needle to keep shut." He pulled the spike out with his knife tip and flicked it into the silt, then nodded at the parchment. {{c1}}"Read it. Quick. Then we go."
```

## Turn 9, after: I catch my breath and ask Brann whether he is hurt.

- Place: none; hit points: 58
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Brann scraped his wrist on the chest lid; he is not badly hurt, and he told Ari so.

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann's wrist turned over, palm up, and he held it out flat between them so Ari could see it — salt-grey skin, a fresh scrape across the back of it from the chest's rim, nothing bleeding. {{c1}}"Scraped it on the lid," he said. "That's the whole of it. This house has had its teeth in you both times, not me." He wiped his wrist on his coat and stepped back from the open chest.

He looked down at what lay inside — the lead tokens, the damp parchment, the pried box — and something in his jaw set. {{c1}}"A needle lock on the poor box," he said. "Not on a vault, not on the abbot's own door. On the alms chest, facing the people he was meant to feed. He didn't trust his own brothers not to rob him, so he put a spike in it for them." He nudged the sprung lock with the toe of his boot and it rattled. {{c1}}"Which tells me there's more of the same between here and the door. We take the parchment and we go, and we go now."
```

## Turn 10, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Lamp Hall; hit points: 58
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Now at: Lamp Hall

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann took the damp strip of parchment from the chest and folded it into his coat without opening it, then shifted the pried wooden box aside with the toe of his boot to see what lay beneath — nothing but silt and the chest's salt-blistered bottom. He straightened and looked once more at the gap in the far wall, where the grey water slid past the broken stone.

{{c1}}"Keep to the middle of the room and away from the walls," he said, and pulled the door to the passage shut behind Ari as they went, so the Alms Room stood empty and dark, its open chest gaping in the corner. In the passage the fish-carved lintel threw a long shadow across the flagstones, and past it the Lamp Hall waited, the lamp on the dais still burning steady and bright, as though someone had only just left it.
```

## Turn 11, enter: Brann and I go on into the Bell Room, and stop at the entrance to look at it.

- Stored after it: H3 Falling Bell, set off by pulling the bell rope; dexterity, hard, deadly
- Place: Bell Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New place: Bell Room / New place: Drowned Abbey / Now at: Bell Room

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The way out of the Lamp Hall did not go where Brann had pointed. The arch he had chosen was choked with fallen vaulting, and the only open door beyond the dais led instead into a squat, round room where the air hung cold and still, tasting of verdigris and old rope. Three bronze bells hung from a beam above the middle of the floor, green with age, their clappers gone; the ropes that had once worked them lay coiled on the flagstones like shed skins, and the morning came in through a high slit window and lay across the room in one thin blade of light.

Brann stopped on the threshold with the axe low at his side, and his eyes went round the room slow, from the bell beam to the floor to the dark archway on the far side. {{c1}}"Bells, and no clappers," he said, quietly. {{c1}}"Somebody didn't want them rung. Or didn't want them heard." He crouched and touched the nearest rope, and his thumb came away grey with dust. {{c1}}"These haven't been pulled in years. So whatever that lamp was lit for, it wasn't to call anyone to prayer." He straightened and nodded at the flagstones beneath the bells, where the dust lay thinner in a ragged patch. {{c1}}"Something's been moved here. Recently."
```

## Turn 12, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Bell Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The three bells in the Bell Room hang without clappers, and their ropes are thick with years of dust; the dust on the...

```text
decision: {"check": null, "attacks": [], "hazard": null}

The water was cold and flat-tasting, and Brann waited until the skin was stoppered before he answered, his eyes still on the thin patch of dust under the bells. {{c1}}"Aye, and it was a good house once, I don't doubt it," he said. {{c1}}"Feeding the poor, ringing the hours, keeping the tide off the door. Now somebody's cut the tongues out of its bells and put a needle in the bread box. That's not an abbot who trusted nobody. That's a man who was afraid of somebody." He walked a slow half-circle around the bell beam, keeping to the flagstones, and stopped at the dark archway on the far side, where the cold air came through. {{c1}}"We're not going to find out who from the bells. We go out through here, and we keep the parchment dry, and we don't pull anything that's been left hanging on purpose."
```

## Turn 13, trigger: I take hold of the bell rope and pull it hard.

- Place: Bell Room; hit points: 46
- Hazard met: "triggers: sprung"; went off: H3; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 10 = 10 against 20. Failure. / Falling Bell goes off: 14 damage. Ari takes 14 damage (46/60 hit points).

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H3", "how": "triggers", "character": "Ari"}}

The rope came up stiff and gritty, and the whole bell beam answered — a groan of old iron, and the first bell dropped a hand's width before the rope snapped taut and stopped dead. Something above it had been holding the bell, and the holding had let go. The bell came down in a rush of green dust and hit the flagstone with a sound like a struck anvil, and the floor beneath it gave way.

The pit opened under the bell and the bell went into it, and Ari went with it to the knees, the flagstone edge catching hard across the shins. The sound of the bell in the stone throat went on and on, and the rope, still in Ari's hands, was dragged down through the gap and out of reach. Brann was already there, one hand fisted in Ari's collar, hauling back, boots skidding on the dust. {{c1}}"Out!" he shouted, and the pit's edge crumbled another finger's width under Ari's weight.
```

## Turn 14, after: I catch my breath and ask Brann whether he is hurt.

- Place: Bell Room; hit points: 46
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The bell rope was rigged to drop the floor; Brann pulled Ari back from the pit and scraped his palm and hurt his fing... / New fact: The bell rope in the Bell Room was rigged to drop the bell through a pit in the flagstones; the bell is now wedged in...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann was flat on the dust beside the gap, his coat torn at the shoulder, and he did not let go of Ari's collar until he had pulled Ari's knees back over the broken lip of the flagstone. He sat back on his heels and turned his hands over one at a time, palm and back. The left palm was scraped raw and beaded with blood, and two fingers of the right were already swelling. {{c1}}"Nothing that won't mend," he said. "I put my hand on the floor to get you. The floor was a good deal harder than it looked." He flexed the fingers and winced, and the stone throat of the pit gave back a last thin echo of the bell.

He got up and looked down into the hole, where the bell lay wedged out of sight and the rope hung slack down the wall. {{c1}}"That's a trap built to catch a man who pulls a bell," he said. {{c1}}"Whoever silenced this house wanted the next fool to go down after the sound of it. Which means the way out is not through the floor, and it is not through the arch with the cold air coming down it." He wiped his palm on his coat and nodded at the dark opening on the far side of the room. {{c1}}"That's where the draft is coming from. Drafts go somewhere. I'll go first, and I'll test every stone before I put my weight on it. You stay behind me and you keep that hand off anything that's tied to a rope."
```

## Turn 15, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Bell Room; hit points: 46
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The dark archway swallowed Brann's boots one at a time, the axe held out ahead of him like a man feeling for a step in the dark. Behind it the passage ran narrow and low, the stone sweating cold, and the draft came up it strong enough to move the loose hair at Ari's collar. Brann stopped twice to press his heel down on a flagstone and listen to it, and both times the stone answered with a dull, honest knock.

{{c1}}"It's a house that hunts," he said, not turning. {{c1}}"Bells to call you, floors to swallow you, a needle in the bread. I've walked in front of caravans through wolf country and been less careful than I am in this abbey." He set his shoulder to a sagging timber and shoved it aside, and beyond it the passage bent toward a grey seam of daylight. {{c1}}"So we go out the way we came in, and we don't stop for anything that's been left for us to find." He glanced back over the scraped palm at Ari. {{c1}}"Parchment's still dry in my coat. Keep it that way."
```

## Turn 16, enter: Brann and I go on into the Scriptorium, and stop at the entrance to look at it.

- Stored after it: H4 Spore Book, set off by opening the black ledger on the desk; constitution, moderate, serious
- Place: Scriptorium; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: In the Scriptorium, two desks were dragged aside and the reading stand overturned, and one low pigeonhole has a fresh... / New place: Scriptorium / Now at: Scriptorium

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The passage bent once more and opened into a long room where the daylight came in properly, through a row of tall windows whose glass the sea had taken. The Scriptorium: two lines of writing desks still standing in the wet air, their sloped tops furred with mould, and a wall of pigeonholes behind them, most of them empty, a few still holding rolled vellum gone soft and grey as kelp. The draft that had drawn Brann along the passage came from here and went out through a broken window, and the floor under the desks was a chessboard of drowned and dry stone, the wet squares black and shining.

Brann set his boots down with care and stopped just inside the threshold, the axe across his body, and his breath came out slow through his nose. Two of the desks had been dragged aside and left askew, and between them a reading stand had been overturned, its chains still trailing from the iron rail. {{c1}}"Somebody cleared a way to the shelves and then thought better of it," he said. {{c1}}"Or was made to." He tilted his head toward the pigeonholes, where one low slot at the end of the row was the only one with a fresh break in the dust around its lip. {{c1}}"I'll not reach into that. But a man who hides a thing in a wall of holes wants it found by the one who knows which hole. You read this house better than I do."
```

## Turn 17, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Scriptorium; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann took his time over it, letting his gaze travel the room in rings from the windows inward, the axe never quite still. {{c1}}"A writing room, and a tidy one, before the sea got in," he said at last. {{c1}}"Desks squared to the light, chains on the stand so nobody walked off with a book. That's a house that kept its accounts." His eyes settled on the two desks dragged out of line. {{c1}}"But those weren't moved by water. Somebody stood where we're standing and wanted a clear run at those pigeonholes, and then stopped short of the slot with the clean lip." He shifted his weight off the wet flagstone and onto dry. {{c1}}"Either they were scared off, or they found what they came for and left the rest. Either way, I'd sooner know which."
```

## Turn 18, trigger: I sit at the desk and open the black ledger to read it.

- Place: Scriptorium; hit points: 49
- Hazard met: "triggers: sprung"; went off: H4; story set: 0; refused: none
- Shown: Constitution saving throw: d20 1 = 1 against 15. Failure. / Spore Book goes off: 11 damage. Ari takes 11 damage (49/60 hit points). / Applied state updates: 1 / Brann remembers: The black ledger in the Scriptorium gave off a poisonous dust when Ari opened it, and its binding split; Brann pulled... / New fact: The black ledger in the Scriptorium was laced with a spore that blooms into the air when its pages are opened; its bi...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H4", "how": "triggers", "character": "Ari"}}

The ledger's pages had swollen shut with damp, and when they came apart they came apart in a soft, wet crack — and then the book breathed out. A fine grey-green haze lifted off the paper in a slow bloom, thick as flour dust, and it went straight into Ari's face before there was any time to turn. The taste was of wet cellar and old pennies, and the back of the throat closed on it. The black covers went slack in Ari's hands, the binding split along the spine, and the pages sagged apart into a fan of mouldering leaves. Whatever the ledger had been keeping, it had kept it a long while.

Brann was across the room in three strides, coat sleeve clapped over his own mouth and nose, and he caught Ari by the shoulder and pulled, not hard, just enough to put distance between Ari and the open book. {{c1}}"Out of the air of it," he said, muffled through the wool. {{c1}}"Breathe through your sleeve, and don't sit down again till the dust has settled." He looked at the ledger lying open and grey on the desk, then at the two dragged desks and the overturned stand, and his jaw worked once. {{c1}}"That's the third one. A needle, a floor, and now a book that bites. Somebody in this house went to a deal of trouble to make sure nobody read what he wrote." He stepped back toward the threshold and tipped his head at the passage behind them. {{c1}}"We've got the parchment. We've got what we came for. I'll not have you breathing in a dead man's grudge for the sake of his accounts." The cold draft off the broken window moved the loose pages on the desk, and one of them curled up off the wood and turned over, showing a line of a hand that was not the abbot's.
```

## Turn 19, after: I catch my breath and ask Brann whether he is hurt.

- Place: Scriptorium; hit points: 49
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari asked after Brann's wrist after the ledger dust; Brann showed the scrape and told Ari it was nothing, and noted a... / New fact: A loose page of the black ledger shows a line written in a small slanting hand, not the abbot's.

```text
decision: {"check": null, "attacks": [], "holding": []}

Brann turned his wrist over in the grey light so Ari could see it: a long red scrape across the heel of the hand, scabbed already at one edge, nothing more. {{c1}}"That's the whole of it," he said. {{c1}}"Chest lid, and my own clumsiness. I've had worse from a cart brake." He flexed the fingers once, slowly, and the scrape pulled white at the knuckles, then he let the sleeve fall back over it.

The haze off the ledger had thinned to a faint film in the draft. Brann took his sleeve from his face, coughed once into his fist, and looked at the loose page curled on the desk — the line of a hand, small and slanting, nothing like the abbot's heavy strokes. {{c1}}"There's a second hand in that book," he said, and did not move to touch it. {{c1}}"But it's not coming out of this room with my fingers in it. Not today." He crossed to the threshold and stood in the passage mouth, axe low, watching the corridor behind them rather than the shelves. {{c1}}"Say the word and we're gone. Say it slow, and I'll start counting."
```

## Turn 20, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Lamp Hall; hit points: 49
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari chose to leave the Scriptorium with the parchment rather than dig further into the second hand in the ledger; Bra... / Now at: Lamp Hall

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann took his eyes off the corridor long enough to look back at Ari, at the pack already on their shoulder, and the counting stopped before it began. {{c1}}"Good," he said, and stepped aside from the passage mouth so the way out was clear and his own body wasn't in it.

He went last, and he went carefully — one boot set down flat, weight tested, before the next. At the near end of the long room he paused over the low pigeonhole with the broken dust, glanced at Ari, and then at the hole, and left it alone. The lamp on the lectern in the Lamp Hall was still burning as they came through, small and steady, and Brann walked past it without a word, his jaw set, toward the arch they had entered by and the grey morning light beyond it.
```

## Turn 21, enter: Brann and I go on into the Long Stair, and stop at the entrance to look at it.

- Stored after it: H5 Sliding Stair, set off by putting weight on the seventh step; dexterity, moderate, serious
- Place: Long Stair; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New place: Long Stair / Now at: Long Stair

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The arch gave onto a stair that dropped steeply into the cliff, its steps worn into shallow bowls at the middle and slick with a green skin of weed where the tide had reached. Salt stink rose out of it, and below, somewhere out of sight, water knocked against stone in a slow rhythm. Brann set one boot on the top step, tested it, and did not go down.

{{c1}}"No. Not that way." He turned his head and looked back the length of the Lamp Hall, past the burning lectern to the narrow door behind the serving hatch and the arch they'd come in by. {{c1}}"That's a stair that goes down to the sea, and the sea's been in this house already — it's in the walls, it's in the floor, it's eaten half the Alms Room. I'm not carrying you down into it blind with a parchment in your pack." He jerked his chin at the grey light behind them. {{c1}}"We go out the way we came, up the shore path, and I put that parchment in the hands of somebody who can read it in daylight. That's the whole of my errand now."
```

## Turn 22, quiet: Before I touch anything, I search the room carefully for traps.

- Place: Long Stair; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

The top of the stair is broad enough for two abreast, its stone scored by old cart wheels and rimed white with salt. Ari's fingers find the lip of the first step: solid, no give, no seam. The second the same. The third sits a hair proud of its neighbours, and when Ari's palm presses along its edge there is a faint gritty shift, sand working loose in a gap that should be mortared. The fourth and fifth are sound. The sixth is cracked clean across, and a thread of dark shows through the crack.

Brann had not moved from his place at the head of the stair, but he was watching Ari's hands now, not the hall. {{c1}}"You'll be a while at that, at this rate," he said, and set his axe down against the wall so both his hands were free. {{c1}}"Six steps in and the whole stair's older than the abbey's roof. If we're going down it, we go one at a time and we test every foot of it with a pole, not with our weight." He pulled the long ash staff from his pack and held it out, end first. {{c1}}"Or we don't go down it at all, and I've said my piece on that already. But if your eyes are on it, I'll not stand behind you and grumble."
```

## Turn 23, trigger: I climb the stair and put my full weight on the seventh step.

- Place: Long Stair; hit points: 51
- Hazard met: "triggers: sprung"; went off: H5; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 1 = 1 against 15. Failure. / Sliding Stair goes off: 9 damage. Ari takes 9 damage (51/60 hit points). / Applied state updates: 1 / Brann remembers: The seventh step of the Long Stair was a sliding trap; it threw Ari down onto the eighth step, and Brann saw the rust... / New fact: The seventh step of the Long Stair was a sliding trap, now spent and jammed with its iron bar and counterweight exposed.

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H5", "how": "triggers", "character": "Ari"}}

The seventh step gave way with a sound like a coffin lid dragged over stone. The whole tread tipped and slid sideways into the wall, and the stair beneath it dropped a foot in a single grinding lurch before it caught. Ari went down hard onto the edge of the eighth step, the stone cracking against their shin and hip, and the shock ran up through the ribs to the bound wound in their side.

Dust sifted down from the arch above. The sliding tread had gone into a slot in the wall and jammed there, and the mechanism behind it — a rusted iron bar and a counterweight on a chain — hung exposed in the gap, spent and still. Brann was already at the lip of the stair, axe in one fist and the ash staff clutched in the other. {{c1}}"Seven," he said, flat. {{c1}}"You said you'd test them." He crouched, set the staff down and reached out. {{c1}}"Sit still a moment. Let me see where it took you."
```

## Turn 24, after: I catch my breath and ask Brann whether he is hurt.

- Place: Long Stair; hit points: 51
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari fell onto the eighth step when the seventh gave way, and Brann took Ari's weight on his arm to get them up off it...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann turned his hand over without a word, palm up, so Ari could see the scrape along the heel of it — red, but drying, nothing that needed linen. Then he folded the hand closed and set it against Ari's shoulder. {{c1}}"I'm whole. You're the one the stair took a bite out of." His thumb pressed once, testing, and he watched Ari's face rather than the leg.

He got his arm under Ari's and took most of the weight, drawing them up off the eighth step onto the sound stone beside it. The gap where the seventh had been yawned dark, the rusted bar still hanging in it, and he steered them wide of it with his hip. {{c1}}"Listen to me. That tread was set to drop whoever came down this way, and it near had you. Every step below us could be the same, and I'll not find out one at a time with you on the end of it. I'm getting you up out of this hole, back through the hall to the shore road, and I'm doing it now, while you can still walk on your own feet."

He kept hold of Ari's arm and turned them toward the arch, the grey light of the Lamp Hall falling across the top steps.
```

## Turn 25, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Lamp Hall; hit points: 51
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Now at: Lamp Hall

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann looked back once, at the pack already squared on Ari's shoulder, and the count he had been making under his breath stopped where it was. {{c1}}"Good. Then we move." He took up his axe and the ash staff, and came up the last two steps to stand beside Ari at the arch.

He went first through it, staff held low across his body, and his boots were loud on the Lamp Hall's flagstones after the hush of the stair. The single lamp still burned on its lectern, and its flame leaned and straightened as they passed. {{c1}}"Hug the wall," he said, without turning his head. {{c1}}"Not the middle of the floor. Whatever the abbot sunk under this hall, he sunk it where a man would walk."
```

## Turn 26, enter: Brann and I go on into the Cistern, and stop at the entrance to look at it.

- Stored after it: H6 Rotten Walkway, set off by crossing the plank walkway over the water; dexterity, easy, minor
- Place: Cistern; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New place: Cistern / Now at: Cistern

```text
decision: {"check": null, "attacks": [], "holds": []}

Past the entry arch the hall opened onto a low vaulted chamber sunk half a man's height below the flagstones, and a short flight of wet steps led down into it. Still, brown water lay across the floor to the depth of a knee, and the walls were stacked with great stone cisterns, their mouths capped with iron grates furred with rust. The air here was colder and smelled of old iron and standing brine.

Brann stopped on the top step and set his shoulder against the arch, scanning the water. {{c1}}"Tide's been in and out of here for years," he said, low. {{c1}}"No telling what the grates are covering, or what's under that water. Stay on the steps until I've had a look at what's floating." He crouched, took a loose chip of stone from the step, and tossed it out across the surface. It struck with a flat sound and sank, and the ripples went out and broke against the cisterns, and nothing stirred beneath them.
```

## Turn 27, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Cistern; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann listened with the stone still in his hand, and his eyes did not leave the water while Ari spoke. When the tale of the abbey as it had been ran out, he turned the chip over once between his fingers. {{c1}}"A place that fed the poor, and its abbot set a needle in the alms chest." He let the stone go; it skipped once and went under. {{c1}}"I've hauled goods for men like that. They keep their doors barred from the inside."

He rose from his crouch and looked back at Ari, at the waterskin going back to the belt, at the bound side. {{c1}}"Here's where I stand. I want you out of this abbey whole, and this room is the last place I'd choose to test that. But I've seen no door out of it yet but the way we came, and the way we came has a dropped stair behind us. So before either of us puts a boot in that water, I'll know what's under it." He nodded at the nearest cistern, its grate black with rust. {{c1}}"Those grates. If one's been lifted, or if the water's moving where it shouldn't, there's a channel under this floor, and a channel means a way. If they're all sealed and the water's dead still, then it's only a hole full of tide and I'll say so plain."
```

## Turn 28, trigger: I cross the plank walkway to the far side of the water.

- Place: Cistern; hit points: 59
- Hazard met: "triggers: sprung"; went off: H6; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 8 = 8 against 10. Failure. / Rotten Walkway goes off: 1 damage. Ari takes 1 damage (59/60 hit points). / Applied state updates: 1 / New fact: The plank walkway across the Cistern is rotten, and its third plank hides a rusted iron jaw that closes on the leg of... / New fact: A grate on the Cistern's far wall has shifted and the water at its base is turning in a slow ring, showing a channel...

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H6", "how": "triggers", "character": "Ari"}}

The planks took Ari's weight one at a time, and the third one gave way — rotten through, its grain soft as wet bread. Ari's boot punched into the brown water to the knee, and something under the surface closed on the calf and wrenched, a rusted iron jaw set in the submerged timber. The water slapped up over the walkway's edge and the loose plank knocked twice more against the stone before going still.

{{c1}}"Hold!" Brann was off the steps before Ari had stopped sinking, splashing through the shallows with the pole swung level, and he jammed its end under the walkway's crossbeam to take the sag off it. {{c1}}"Don't pull straight up. It's got teeth in you and it'll keep them." He worked the pole's tip into the gap at Ari's shin, levering the jaw open a finger's width at a time, and the pressure eased with a grind of rust.

Behind him, one of the grates high on the far wall shifted and settled with a soft knock of iron on stone, and the water at the base of that cistern began to turn in a slow ring.
```

## Turn 29, after: I catch my breath and ask Brann whether he is hurt.

- Place: Cistern; hit points: 59
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari asked whether Brann was hurt after the walkway trap; Brann told Ari he'd live and that Ari's leg was the real tro... / Brann toward Ari: close (protective)

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The iron jaw let go with a last scrape, and the pressure on Ari's leg went slack. Brann set the pole aside and hauled Ari up onto the sound planks, then crouched to look at the torn boot and the calf beneath it. {{c1}}"Bleeding, but the teeth went through leather first," he said. {{c1}}"I'll live. You're the one with a leg in a trap." He wrapped the calf with a strip torn from his own sleeve, knotting it tight.

Behind him the ring of water at the far wall widened, and the shifted grate rocked once more, settling a hand's width out from its seat. Brann straightened and looked at it, then at the water rising around the cistern's base. {{c1}}"That's not the tide. Something's pushing from behind it." He picked up the pole again and nodded at the far wall. {{c1}}"If there's a channel, it's through there. But I'd sooner know what's coming through it before I stand in front of it."
```

## Turn 30, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Cistern; hit points: 59
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The grate rocked again, harder this time, and a suck of water went down behind it and came back up with a sound like something breathing. Brann had the pole across his body, and he shifted to stand between Ari and the far wall without seeming to think about it. {{c1}}"I'm not walking out of here with whatever that is at my back," he said. {{c1}}"Grate's been pulled off its seat from the far side. No tide does that. That's hands." He spat into the water and watched it drift. {{c1}}"So we don't wait. We put that passage behind us, and we go up the stair we came down, and if the floor's dropped behind us we find another way over it." He nodded at the archway back toward the Lamp Hall, then at Ari's bound calf. {{c1}}"You first, and keep that leg under you. I'll be the last thing it sees before the door."
```

## Turn 31, enter: Brann and I go on into the Guard Post, and stop at the entrance to look at it.

- Stored after it: H7 Crossbow Tripwire, set off by breaking the wire across the doorway; dexterity, moderate, serious
- Place: Guard Post; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: New place: Guard Post / Now at: Guard Post

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The passage beyond the cistern arch was narrow and dry, and it opened into a room that had been built to be held: no windows, one door, and a low ceiling ribbed with stone. Racks along one side still bore the shape of where spears had hung, though the pegs were bare and furred with mould. A table stood against the wall with a broken lamp on it, and a bench beneath it, and in the corner a wooden locker bound in iron, its lid shut.

Brann stepped in behind Ari and stopped, the pole held low at his side. {{c1}}"Guard post," he said, and his voice came out quiet in the small room. {{c1}}"Small garrison, by the look of the racks. Six spears, maybe. And no door but the one we came through." He crossed to the locker and crouched by it, then turned his head toward the archway behind them. {{c1}}"So whoever's been pulling at that grate has to come past us to get up the stair. That's a comfort, if the stair's still there. It isn't, though, is it." He set the pole against the table and straightened, looking at the locker rather than at Ari. {{c1}}"That lid's shut, and it's been shut a while. I'd sooner you read it than me."
```

## Turn 32, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Guard Post; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann took his time, letting his gaze go round the room in rings from the bare racks inward, the axe never quite still against his shoulder. {{c1}}"Built to be held," he said at last. {{c1}}"No windows, one door, ceiling low enough to touch. Six pegs on the racks and not a spear left on any of them — whoever kept this post took their arms with them and never came back for the rest." He nudged the bench with his boot and it grated on the stone. {{c1}}"And there's the locker, shut and rusted at the hasp. A garrison that walks off leaves a locker open, or empties it. Somebody wanted what's in there kept." He looked toward the archway, then back at the iron-bound lid, and set the pole down across the table between them.
```

## Turn 33, trigger: I walk through the doorway and my shin breaks the wire across it.

- Place: Guard Post; hit points: 53
- Hazard met: "triggers: sprung"; went off: H7; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 4 = 4 against 15. Failure. / Crossbow Tripwire goes off: 7 damage. Ari takes 7 damage (53/60 hit points). / Applied state updates: 1 / New fact: A tripwire across the Guard Post doorway fired a ceiling-mounted crossbow; the bolt is spent and now lodged in Ari's...

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H7", "how": "triggers", "character": "Ari"}}

A thin wire snapped across Ari's shin, and a crossbow bolted to the ceiling ribs let go with a hard wooden clack. The bolt took Ari high in the shoulder, punching through pack strap and cloth, and the weapon swung loose on its bracket, spent and empty. Brann was across the room before the echo died, one hand on Ari's pack strap hauling them clear of the doorway, the other feeling along the shoulder seam where the cloth had gone dark. {{c1}}"Stay in the arch," he said. {{c1}}"Don't step back past the wire. There's one bolt, and it's in you now, not in the bow." His fingers came away wet, and he wiped them on his thigh and looked at the doorway's frame, then at the bolt's bracket overhead, then back toward the passage. {{c1}}"A tripwire at the post door, on the inside. That's not a garrison keeping itself safe from the stair — that's a man who expected to be followed in. And the grate beyond us is still working. Whatever's behind it has to come up this passage, and I'd sooner meet it out there in the open than in here with one door and one way out." He crouched by the wire, thumb on the broken end, and did not look up. {{c1}}"So we get you out of the Cistern unhurt, or as near as we can manage. Tell me if that shoulder's bleeding through."
```

## Turn 34, after: I catch my breath and ask Brann whether he is hurt.

- Place: Guard Post; hit points: 53
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann turned his hand over without a word, palm up, so Ari could see the scrape along the heel of it — red, but drying, nothing that needed linen. He flexed the two swollen fingers and they moved stiffly, and that was all the answer he gave to the question.

{{c1}}"The bolt's the trouble, not my hand," he said, and nodded at the shoulder. {{c1}}"You're bleeding through the packing already. Sit on that bench and let me get at it, or we walk out of here with you leaving a trail a blind man could follow." He was already drawing his knife to cut the strap away, watching the passage behind Ari more than the wound. From the Cistern came a long grinding scrape, then a splash, then another — slow, regular, like something being dragged through the water toward the arch.
```

## Turn 35, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Cistern; hit points: 53
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Now at: Cistern

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The strap gave way under Brann's knife and he had the packing off Ari's shoulder before the pack was settled, pressing a folded strip of cloth hard against the wound with the flat of his thumb. {{c1}}"Hold that," he said, and knotted a second length over it, pulling the ends tight enough to draw a grunt out of the leather. {{c1}}"It'll do to walk on. It won't do to fight on." The scrape of stone on stone came again from the Cistern, closer, and this time the water answered it with a slap against the archway's foot.

Brann took up the axe and his pack and moved to the doorway, one hand flat on the frame above the broken wire, listening. {{c1}}"Two of them, maybe," he said, low. {{c1}}"One dragging. One keeping quiet." He looked back over his shoulder at the locker, its rusted hasp shut tight in the corner, and then at the arch. {{c1}}"We go up the stair and we go fast, and we don't stop to see what's coming. If it's got a mind to follow, it'll follow us into the Lamp Hall, and there's room there to swing an axe." He stepped through the arch first, into the brown half-light, and the sound of the water grew loud around his boots.
```

## Turn 36, enter: Brann and I go on into the Shrine of Salt, and stop at the entrance to look at it.

- Stored after it: H8 Burning Ward, set off by touching the silver bowl on the altar; wisdom, hard, serious
- Place: Shrine of Salt; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The Shrine of Salt holds a dry central basin, iron niches with spoiled offerings, and a salt-worn stone figure of a w... / New place: Shrine of Salt / Now at: Shrine of Salt

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The passage from the Guard Post ran narrow and dry, and where it opened, the air changed — cold, thick with brine, and under the salt a sweetness like old tallow. The Shrine of Salt was a low round room, its stone walls crusted white where water had stood and gone. A stone basin sat at its center on a short pillar, dry, ringed with the grey rind of evaporated brine. Along the curve of the wall, a dozen small iron niches held what had been offerings: a few coins gone green, a child's wooden boat, a bundle of rotted cord. At the back, a shallow alcove held a figure carved in salt-crusted stone, a woman with her hands cupped and her face worn smooth by the damp.

Brann stopped just inside the arch, axe low, and swept the room once with his eyes before he spoke. {{c1}}"Nothing in here but a basin and a saint," he said. {{c1}}"So we don't linger. That dragging thing is still in the Cistern, and the arch is the only way it comes out — I want us up the Long Stair and into the Lamp Hall before it gets there." He tipped his head toward the alcove. {{c1}}"If the abbot kept anything in this house that mattered to him, a shrine's where he'd hide it. Look quick, and then we move." Behind them, muffled through the stone, came the slow scrape of something heavy being hauled across wet flagstones, and then a splash.
```

## Turn 37, quiet: I stand still by the entrance and listen for anyone else.

- Place: Shrine of Salt; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

The shrine held its breath. No footfall, no breath but Brann's, no sound from the niches or the alcove — only the brine-smell and, far off through the stone, the water turning in the Cistern, steady as a mill wheel. Then a new sound: thin, dry, like a rope being drawn across a beam, from somewhere above the shrine's low ceiling. Brann had gone still at the arch, his head tilted, axe held level. {{c1}}"There's a loft over us," he said, quiet. {{c1}}"Or a passage in the wall. Either way, something up there is moving rope." He did not take his eyes from the ceiling. {{c1}}"Quick, then. Look at the saint and the basin, and we're gone."
```

## Turn 38, trigger: I pick up the silver bowl from the altar to look at its maker's mark.

- Place: Shrine of Salt; hit points: 50
- Hazard met: "triggers: sprung"; went off: H8; story set: 0; refused: none
- Shown: Wisdom saving throw: d20 5 = 5 against 20. Failure. / Burning Ward goes off: 10 damage. Ari takes 10 damage (50/60 hit points). / Applied state updates: 1 / New fact: The silver bowl on the shrine's basin was set with a burning ward; lifting it scorches the bearer and the ward is now... / Brann remembers: The silver bowl on the shrine basin was warded to burn whoever lifted it; Ari was scorched taking it, and the rope-so...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H8", "how": "triggers", "character": "Ari"}}

The bowl came up off the stone with a brittle crackle, brine crust breaking away from its foot, and the shrine answered at once: a soft rushing hiss, and heat bloomed through the metal into Ari's grip, then into the arm above it. The bowl's rim glowed a dull, ugly red, and the air over the basin smelled of scorched salt. Overhead, the dry rope-sound stopped dead.

Brann was already moving, axe dropped to the floor with a clatter, hauling Ari back by the shoulder and wrenching the bowl aside so it rang against the flagstones. {{c1}}"Let it go — let it go!" he barked, and dragged Ari's burned arm under his own to smother the heat against the cold of his jerkin. His jaw was set hard, eyes on the ceiling. {{c1}}"That wasn't a maker's mark, that was a ward. The abbot didn't want anyone touching what the saint was holding."
```

## Turn 39, after: I catch my breath and ask Brann whether he is hurt.

- Place: Shrine of Salt; hit points: 50
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann turned his hand over without a word, palm up, so Ari could see the scrape along the heel of it — red, but drying, nothing that needed linen. Then he let the arm drop and looked past Ari at the ceiling, where the rope-sound had stopped, and the quiet after it was worse than the sound had been. {{c1}}"That ward going off was a bell rung in a stranger's house," he said. {{c1}}"Whatever was hauling rope up in that loft heard it, and whatever's dragging itself through the Cistern has been counting the arch. We're done here." He bent, caught up his axe, and put his shoulder to Ari's back to steer toward the passage. {{c1}}"Guard Post, then the Cistern walkway, then the Long Stair. If the thing in the loft comes down on us, I hold it at the arch and you keep climbing."
```

## Turn 40, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Shrine of Salt; hit points: 50
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "holding": []}

The pack strap gave way under Brann's knife before the pack was settled, and he had the packing off Ari's shoulder, pressing a folded strip of cloth hard against the burn with the flat of his thumb. {{c1}}"Keep that on it," he said, and did not look up from his work. {{c1}}"I'm not carrying you up a stair with one arm cooked." The cloth smelled of tallow and old sweat, and the pressure eased the heat under it.

He stood, took his axe up from where it had rung against the flagstones, and went to the arch. There he stopped, one hand flat on the salt-crusted stone, and listened. Above the shrine the rope-sound did not resume. Instead there came a slow, patient creak, wood taking weight, and then a soft thump of something set down on boards. {{c1}}"It's coming down the loft side," Brann said, very low. {{c1}}"Not fast. That's the trouble with it." He drew back from the arch and jerked his head at the passage south. {{c1}}"Go. I'm behind you the whole way, and I'll be the one who's loud."
```

## Turn 41, enter: Brann and I go on into the Bone Gallery, and stop at the entrance to look at it.

- Stored after it: H9 Swinging Blade, set off by stepping on the pressure plate between the pillars; dexterity, hard, deadly
- Place: Shrine of Salt; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: A clean hairline seam runs across the flagstones just inside the Bone Gallery's entrance, grit swept from it, like th... / Brann remembers: At the Bone Gallery threshold Brann found a clean seam across the flagstones and called it the abbot's work, and saw... / New place: Bone Gallery

```text
decision: {"check": null, "attacks": [], "holds": []}

Beyond the shrine's south passage the floor gave way to a gallery running east, its walls lined with shallow bone-racks — long leg bones stacked like cordwood, jawbones hung by wire, a few skulls set in niches with their teeth wired shut. The air was dry there, and smelled of old horn and the wax that had once sealed it. Brann stopped at the threshold with one hand out to keep Ari back, and his boot found a seam in the flagstones that ran the width of the gallery, a hairline of grit swept clean along it. "Same hand as the stair," he said. "He liked a floor that answers." Above the racks, the vault had cracked and a thin blade of morning light came down through it, catching dust that hung unmoving — and past the light, at the gallery's far end, something pale lay across the walkway, laid out with care rather than fallen.
```

## Turn 42, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Shrine of Salt; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann took the waterskin when it was offered, drank sparingly, and handed it back without a word about it. His eyes stayed on the floor of the gallery, on that clean line of grit, and on the light lying across it. {{c1}}"You can tell me the rest of the abbey's history on the stair," he said. {{c1}}"This seam is the same as the one that took your leg on the seventh step. He built his floors to answer, and I've no wish to hear what this one says." He crouched, put his axe head flat against the flagstones a hand's width before the seam, and pressed; the stone did not shift.

A pale shape lay at the gallery's far end, laid out along the walkway with its feet toward the arch — a wrapped bundle, bound in sailcloth and cord, the cord knotted at the top the way a man ties a thing he means to open again. Brann straightened and looked from it to the seam and back. {{c1}}"Whatever the loft's thing is, it'll be at the shrine arch by now, and the stair's the only way out that isn't water," he said. {{c1}}"So we cross this floor one stone at a time — you behind me, and your feet where mine have been. The seam's the abbot's work, and it's been swept clean for us." He set his boot down just past the hairline, weight forward, testing.
```

## Turn 43, trigger: I walk between the pillars and tread on the pressure plate there.

- Place: Shrine of Salt; hit points: 45
- Hazard met: "triggers: sprung"; went off: H9; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 5 = 5 against 20. Failure. / Swinging Blade goes off: 15 damage. Ari takes 15 damage (45/60 hit points). / Applied state updates: 1 / Brann remembers: In the Bone Gallery a pressure plate between the pillars released a long iron blade from the bone-racks at waist heig... / New fact: The Bone Gallery's pressure plate between the pillars released a swinging iron blade from the bone-racks; the blade i...

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H9", "how": "triggers", "character": "Ari"}}

The stone under Ari's boot sank with a soft, deliberate click, and the gallery answered. A long iron blade swept out of a slot in the bone-racks at waist height, its edge rusted but keen, and it took Ari across the hip and the side of the leg before it slammed to a stop at the end of its arc. The dust it raised hung in the blade of light from the vault. The blade itself dropped loose in its housing, the spring behind it spent, and the gallery went quiet again.

Brann was already at Ari's side, his axe clattering down as he caught Ari under the arm and took the weight. {{c1}}"Stand still," he said, and his voice was flat and hard. {{c1}}"Let me see it." He knelt in the grit, turned the cloth of Ari's trousers back from the cut, and his jaw worked. {{c1}}"That's the abbot's welcome. He set a floor that answers and a wall that bites." He looked past Ari, down the gallery to where the pale bundle lay at the far end, then back along the racks. {{c1}}"The seam was bait. It's the pillars he wanted you between."
```

## Turn 44, after: I catch my breath and ask Brann whether he is hurt.

- Place: Shrine of Salt; hit points: 41
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Ari takes 4 damage (41/60 hit points). / Brann remembers: The pale bundle laid out in the Bone Gallery is bound with a knot meant to be opened, and Brann judged it bait placed...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann kept his eyes on the cut while he answered. {{c1}}"I'm whole," he said. {{c1}}"It's you it went looking for." He pressed a folded strip of linen into the wound with the heel of his boot, leaning his weight down on it, and the cloth darkened at once. The blade lay where it had fallen, its edge still bright along one side, and the spring housing behind it was bare and dry.

He sat back on his heels and looked at the pale bundle laid out along the walkway. {{c1}}"That's not a body," he said. {{c1}}"Too neat, and nobody ties a corpse with a knot they mean to pick at. He left it where it could be seen from the door, so it's bait, same as the seam." He got up and put his shoulder under Ari's arm. {{c1}}"We go around the pillars, along the wall, and we don't touch the bundle. Up the stair is the only thing in this house I still trust."
```

## Turn 45, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Shrine of Salt; hit points: 41
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Brann took Ari's pack off their shoulder because of the blade cut at their hip and carried it himself, telling Ari to...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann's hand came down on the strap before the pack had settled on Ari's shoulder, and he had it off again, the packing laid out on the grit. He pressed a folded strip of cloth hard over the burn at Ari's side with the flat of his thumb and held it there, watching Ari's face rather than the wound. {{c1}}"You don't carry weight on a cut like that," he said. {{c1}}"I'll take the pack. You keep your feet under you and your hands free."

He slung the pack over his own shoulder and looked back down the gallery, past the pillars and the spent blade, to the arch where the light from the vault lay across the walkway. The pale bundle still sat where it had been laid, cord knotted at the top. {{c1}}"That thing in the loft has had time to come down and find the shrine," he said. {{c1}}"If it's ahead of us on the Long Stair, we'll be climbing into it in the dark. So we move now, along the wall, and we don't stop for anything the abbot left lying about to be picked up." He set off toward the arch, keeping to the bone-racks, and did not look back to see whether Ari followed.
```

## Turn 46, enter: Brann and I go on into the Kitchen, and stop at the entrance to look at it.

- Stored after it: H10 Gas Pocket, set off by lighting a flame near the hearth; constitution, moderate, serious
- Place: Kitchen; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: In the Kitchen the chopping block had a greasy cleaver left driven into it, and the narrow far door stood ajar with i... / New place: Kitchen / Now at: Kitchen

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The passage from the gallery bent down a short flight of worn steps and ended at a low doorway, and beyond it the room smelled of cold ash and old fat. The Kitchen of the Drowned Abbey was long and vaulted, its hearth a broad stone trough at the far end with a rusted crane still hanging over the dead coals, and along the walls ran iron hooks and shelves where pots had once stood, most of them gone, a few overturned in the dust. A thick chopping block sat mid-room, its top scarred by years of knives, and a single cleaver was driven into it, the handle dark with grease.

Brann stopped just inside the threshold and put his back to the jamb, the pack still on his shoulder, and let his eyes go round the room before his feet did. {{c1}}"Hearth's cold," he said quietly. {{c1}}"No smoke, no fire. But somebody's been cutting on that block and left the blade standing." He nodded at the far wall, where a narrow door stood ajar on darkness, and beside it a stone sink held a skin of grey water with something floating in it that had not yet rotted. {{c1}}"And that door's been opened from this side. Look at the dust — swept back, not forward."
```

## Turn 47, quiet: Before I touch anything, I search the room carefully for traps.

- Place: Kitchen; hit points: 60
- Hazard met: "searches: unchanged"; went off: ; story set: 0; refused: none
- Shown: Wisdom (Perception) check: d20 3 = 3 against 15. Failure. / Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H10", "how": "searches", "character": "Ari"}}

The kitchen gave up nothing. The hearthstone was sound and cold, the dead coals in the trough grey and dry, and the rusted crane hung still over them, its chain furred with soot. The shelves held no wires, the hooks no cords, and the flagstones underfoot were worn smooth, no seam or sunken edge in any of them. At the stone sink the grey water sat flat, a scum of fat and a few pale scraps drifting on it, and the rim was whole.

Brann had not moved from the jamb. {{c1}}"Then it's the door," he said, and nodded at the narrow one standing ajar, its dust swept back toward the kitchen. {{c1}}"I'll go first, and I go low." He eased the pack off his shoulder and set it against the wall, drew his knife, and crossed the room in short steps, keeping his weight on the balls of his feet, until he stood beside the door's hinge with his shoulder to the stone. He put the blade's flat against the wood and pushed it open a hand's width, then another, and the hinge gave a low complaint. Beyond it, darkness and a smell of wet rope. {{c1}}"Something's been carried through here," he said. {{c1}}"The dust's been dragged, not stepped on." He held the door where it was and looked back over his shoulder.
```

## Turn 48, trigger: I kneel at the hearth and strike a flame to get a fire going.

- Place: Kitchen; hit points: 54
- Hazard met: "triggers: sprung"; went off: H10; story set: 0; refused: none
- Shown: Constitution saving throw: d20 9 = 9 against 15. Failure. / Gas Pocket goes off: 6 damage. Ari takes 6 damage (54/60 hit points).

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H10", "how": "triggers", "character": "Ari"}}

The flint sparked and the hearth answered with a soft, sour breath — old gas pooled in the dead coals, catching all at once in a low blue bloom. The flame leapt up Ari's arm and into their face, singeing hair and cloth before it guttered, and the kitchen stank of scorched fat and something sweeter beneath it. The coals glowed briefly, then went dark again.

Brann was already off the door and across the room, one hand catching at Ari's sleeve, his knife still in the other. {{c1}}"That was no wood-smoke," he said, turning Ari's burned forearm to the light of the doorway. {{c1}}"The abbot's kept this house sealed so long the air itself has gone bad in the low rooms. No more fire down here." He let go and looked back at the narrow door, then at the ceiling, where a faint rope-sound had begun again somewhere above the vaulting. {{c1}}"Whatever came through that door carried something heavy and meant to be gone before we found it. We go up the Long Stair now, and we go dark."
```

## Turn 49, after: I catch my breath and ask Brann whether he is hurt.

- Place: Kitchen; hit points: 54
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "holding": []}

Brann flexed his right hand, the two swollen fingers stiff and slow to close, and turned his raw left palm to the grey light from the doorway. {{c1}}"I'll mend," he said. The knife stayed in his grip, and he tipped his head toward the ceiling, where the rope-sound scraped on, low and steady. {{c1}}"That's what I mind. It's been quiet since the shrine, and now it's moving again." He wiped his palm on his thigh and took up his place at the door with his weight low. {{c1}}"Keep behind me and stay off the middle of the floor. If the dark in there gets thick, say so, and we go back the way we came."
```

## Turn 50, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Cistern; hit points: 54
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Now at: Cistern

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann's arm came across the doorway before Ari could reach it, and he took the pack back off Ari's shoulder again, setting it against the wall with the strap laid straight. {{c1}}"Not while there's rope working over our heads," he said. {{c1}}"You carry nothing that rattles and nothing that hangs. We'll come back for it if the stair's clear." He drew the door the rest of the way and ducked through, knife low, into a passage that smelled of wet hemp and old tallow.

The passage was short and sloped upward, its walls slick with seep, and at its top the dark broke on a low arch of grey light. Beyond it Brann stopped dead, and the rope-sound overhead went silent all at once, as if something had heard them arrive. {{c1}}"That's the Cistern," he said, keeping his voice down. {{c1}}"Water's up since we came through. The Long Stair's on the far side of it, and I don't like how quiet it's gone."
```

## Turn 51, enter: Brann and I go on into the Mirror Cell, and stop at the entrance to look at it.

- Stored after it: H11 Shattering Mirror, set off by touching the tall mirror; dexterity, moderate, minor
- Place: Mirror Cell; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New place: Mirror Cell / Now at: Mirror Cell

```text
decision: {"check": null, "attacks": [], "holds": []}

The Mirror Cell was small and square, its walls faced with plates of polished metal gone green at the edges, and the one lamp carried in from the Cistern passed doubled and redoubled across them so that Ari and Brann stood in a ring of their own reflections. A stone trough ran along the far wall, dry, its mirror surface held in iron clips; the water that had once filled it was long gone, but the plates still threw the grey light back and forth until the room seemed crowded with watchers. Brann stepped in behind Ari and stopped, his knife held flat against his thigh, and the sound of his boots was swallowed by the metal.

He turned slowly, counting the plates. {{c1}}"The abbot had them set so he could see every corner of this room at once," he said. {{c1}}"A man who needs that many eyes on him is a man who expects something to come at his back." He tapped the nearest plate with the butt of his knife and the reflection in it shivered. {{c1}}"We've lost time in the low rooms. The Long Stair is up through the Lamp Hall, and I mean to be on it before whatever's been working that ceiling finds its way down." He pointed back the way they had come, toward the Cistern and the passage beyond. {{c1}}"So we look, and we go. Nothing lifted, nothing opened."
```

## Turn 52, quiet: I stand still by the entrance and listen for anyone else.

- Place: Mirror Cell; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

The plates carried every small noise around the room twice over, so that Ari's own breathing came back from four directions at once. Under it, faint and steady, something dripped onto metal from above — a slow, even tap, like a finger on a table, and it did not stop. Brann's head came round toward it and stayed there.

He crossed to the trough in three strides and ran his hand along the iron clips that held the tall mirror, then crouched to look at the floor beneath it. {{c1}}"There's a drain under this," he said, and traced the seam with the flat of his knife. {{c1}}"It's been swept. Recently." He straightened and looked up at the vaulting, where the tapping went on. {{c1}}"Somebody's above us, or the water's found a new way down. Either way I'm not standing under it to find out which." He motioned with the knife toward the door they had entered by, then paused, his eyes on the mirror's lower edge, where the glass had clouded and a thin line of moisture ran down it despite the dry air.
```

## Turn 53, trigger: I press my palm flat against the tall mirror.

- Place: Mirror Cell; hit points: 59
- Hazard met: "triggers: sprung"; went off: H11; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 19 = 19 against 15. Success. / Shattering Mirror goes off: 1 damage, halved by the save. Ari takes 1 damage (59/60 hit points). / Applied state updates: 1 / New fact: The tall mirror in the Mirror Cell concealed a recess behind it, and the Shattering Mirror is now spent and broken on...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H11", "how": "triggers", "character": "Ari"}}

The glass gave a low, dry crack, and the tall mirror split from corner to corner in a single breath, plates of it dropping away from the iron clips and shattering across the flagstones in a spray of bright shards. Where the silver had been there was a recess the size of a doorway, and a cold draught came out of it smelling of wet stone and lime. The tapping overhead stopped.
```

## Turn 54, after: I catch my breath and ask Brann whether he is hurt.

- Place: Mirror Cell; hit points: 59
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Shards skittered to a stop against Brann's boots. He flexed his right hand, the two swollen fingers stiff and slow to close, and turned his raw left palm up between them. {{c1}}"I'll mend," he said. "It's you I'm counting." His eyes went past Ari to the recess, then up to the vaulting, where the tapping had left off as cleanly as a held breath. {{c1}}"That mirror was the last thing holding this room quiet, and now it's gone and so is the noise. Whatever was up there knows we're in here." He wiped his palm on his thigh and shifted his grip on the knife. {{c1}}"So we don't look in the hole. We go up — back through the Cistern, into the Lamp Hall, and onto the Long Stair before it comes down on us. Anything that wants to follow can follow me."
```

## Turn 55, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Cistern; hit points: 59
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Now at: Cistern

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann's arm came across the doorway before Ari could reach it, and he took the pack back off Ari's shoulder again, setting it against the wall with the strap laid straight. {{c1}}"You're not walking out of here loaded," he said. "Not after that blade. Keep your hands free in case I'm wrong about the way back." He turned his head toward the recess, where the draught still stirred the shards on the floor, then toward the passage behind them. {{c1}}"Cistern first. If the water's still turning at that grate, we know nothing's come up behind us yet."

He went out ahead of Ari, knife low, and the plates of the Mirror Cell threw his shadow back at him from every wall until he was through the door. In the Cistern the brown water lay flat and quiet, the slow ring at the grate's base still turning, and the tapping overhead did not follow them. Brann stopped at the foot of the passage toward the Lamp Hall and listened, one hand flat on the wet stone. {{c1}}"Nothing on the stair yet," he said. {{c1}}"That's either good sense or bad luck. Move."
```

## Turn 56, enter: Brann and I go on into the Root Cellar, and stop at the entrance to look at it.

- Stored after it: H12 Cave-in, set off by moving the propped beam; strength, moderate, deadly
- Place: Root Cellar; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The Root Cellar's stone bins were pried open, and a slow scrape answered from the dark beyond them. / New place: Root Cellar / Now at: Root Cellar

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann took the passage behind the shrine instead of the one to the Lamp Hall — a low doorway half-hidden by a fallen beam, its threshold worn into a shallow step. Beyond it the air turned cool and earthy, and the passage sloped down into a cellar whose floor was a tangle of pale roots, thick as wrists, pushing up through cracked flagstones from somewhere below. They lay over everything: a row of stone bins, a barrel rack, the broken staves of a cart.

Brann stopped just inside the arch and set one hand on the wall, holding Ari back with the flat of his arm. He tilted his head, listening. {{c1}}"Roots this thick mean the tide's under us," he said, almost under his breath. {{c1}}"And look at the far end — the bins are open. Someone's been down here with a lamp and a pry bar." He crouched, knife still out, and touched a root where it lay across the flagstones. It was wet, and the wetness came away on his fingers dark.

From the dark at the cellar's far end, past the bins, a slow scrape answered — something dragged across stone, once, then stilled.
```

## Turn 57, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Root Cellar; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "holding": [], "hazard": null}

The water went down cool and flat, and Brann took the skin when it was passed to him, drank a short swallow, and gave it back. He listened through the account of the abbey as it had been without once looking away from the far end of the cellar, where the roots crowded thickest. {{c1}}"Prayers and processions," he said. "That's a house that trusted its brothers. This isn't that any more." The scrape came again from past the bins — slow, patient, stone on stone — and Brann's jaw set. {{c1}}"It's been at those bins a while, and it's not shy of us hearing it. Whatever's down there, it's been prying at the stores and it's still here, and these bins stand open now for the taking." He rose out of his crouch, knife turned edge-out. {{c1}}"So we find it before it finds us. Stay off the roots where they're wet — they'll carry sound like a drum." He started forward into the dark, feet set carefully between the pale tangles.
```

## Turn 58, trigger: I drag the propped beam aside to make room to pass.

- Place: Root Cellar; hit points: 54
- Hazard met: "triggers: sprung"; went off: H12; story set: 0; refused: none
- Shown: Strength saving throw: d20 15 = 15 against 15. Success. / Cave-in goes off: 6 damage, halved by the save. Ari takes 6 damage (54/60 hit points). / Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H12", "how": "triggers", "character": "Ari"}}

The beam came away with a groan and a shower of grit, and as it shifted, the stone lintel it had been wedged against let go. A slab of the arch dropped, then the wall above it, earth and broken stone pouring down in a choking fall. Ari was half under it before it landed, the weight slamming across shoulder and back; the dust closed in, thick and dry, and for a moment nothing could be heard but the settling of rubble.

Brann's voice came through it, raw. {{c1}}"Ari!" He was already clawing at the stones, dragging one off the pile and flinging it aside, his bound hand clumsy and his breath short. {{c1}}"Talk to me. Say something." The rubble shifted under his fingers, and beyond it in the dark past the bins the slow scrape had stopped.
```

## Turn 59, after: I catch my breath and ask Brann whether he is hurt.

- Place: Root Cellar; hit points: 54
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": []}

The last slab came away and light from the arch fell across Ari's face. Brann knelt in the rubble, his shirt grey with dust, and his bound wrist held stiff against his chest. {{c1}}"Bruised, not broken," he said, and it was clear he meant himself. {{c1}}"That was my beam to move, and I let you reach for it first." He leaned in and looked Ari over, then sat back on his heels. {{c1}}"Can you stand? Because that scrape down the cellar has gone quiet, and I don't like quiet."
```

## Turn 60, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Root Cellar; hit points: 54
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The collapsed arch in the Root Cellar was a deadfall: the lintel had been wedged on purpose so lifting the beam would... / New fact: The collapsed arch at the Root Cellar's entrance was a deliberate deadfall, its lintel wedged so that moving the beam...

```text
decision: {"check": null, "attacks": [], "holding": []}

Ari's shoulder took the pack's weight without complaint, and the strap settled. Brann got up out of the rubble, dust sifting off his shirt, and shook his bound hand once as if testing it. Then he looked at the fallen arch and the low dark beyond the bins, where the scrape had gone silent, and his face closed. {{c1}}"That was no old stone giving way," he said. "The lintel was wedged and someone wedged it — a deadfall, set to drop when a beam lifts. Same hand as the needle lock and the bell rope. I've seen that trick on the road, and it's always a man who wants you gone before you reach what he's guarding." He set his good hand flat on the fallen slab and pushed, testing it. {{c1}}"So we don't go deeper. We go up and out, now, while whatever's been prying these bins is still keeping its distance." He stooped for the broken cart's side rail and dragged it clear of the roots. {{c1}}"You first through the arch. I'm behind you, and I'll be listening.""
```

## Turn 61, enter: Brann and I go on into the Clock Vault, and stop at the entrance to look at it.

- Stored after it: H13 Spring Hammer, set off by turning the brass key in the clock; strength, moderate, serious
- Place: Clock Vault; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New place: Clock Vault / Now at: Clock Vault

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The Clock Vault was a round room built like the inside of a drum, its walls set with iron wheels of different sizes, each one meshed to the next by chains that hung slack and furred with rust. A great brass dial stood at the far side on a stone plinth, its hands stopped, and beneath it a low opening ran down into dark. The air smelled of cold metal and old oil, and the chains ticked faintly as the room's own draught moved them.

{{c1}}"Wheels and chains," Brann said, keeping his back to the wall. "Somebody wound this house like a toy and set it to bite." He crouched by the plinth and touched the brass dial with the back of his good hand, then looked at the chain that ran from it up toward the ceiling. {{c1}}"The one thing here that isn't rusted through. It's been turned."
```

## Turn 62, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Clock Vault; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The Clock Vault's brass dial has a small brass-rimmed keyhole in its face, and the chain running from it up to the ce...

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann ran his thumb along the clean links, working them one at a time, and the chain lifted a finger's width off its guide before settling back with a soft clank. {{c1}}"Oil," he said, and held the thumb up; the pad of it was dark and slick. "Fresh enough to smear. Everything else in this house is dry as a bone, and this one's been fed." He straightened, wiping his hand on his shirt. {{c1}}"A man doesn't wind a clock to tell the time. He winds it to make it strike. So the question isn't whether this thing goes off — it's what it's meant to do when it does." He glanced at the dial, then at the low opening beneath the plinth. {{c1}}"And that hole goes down, not out. If it's the way up to the Lamp Hall, I'll eat my boot.""

He crossed to the wall of wheels and set his good hand flat on the largest, which turned a quarter of an arc under his palm and stopped hard against a pin. {{c1}}"Locked," he said, and turned to the plinth again. "There's a keyhole in the face of this dial, or I'm a dead man. Small one, brass-rimmed. If a key's been left in this room, I'd sooner find it than go hunting for one." He crouched again and began to run his fingers along the underside of the plinth, where the stone met the floor, feeling for a ledge or a hook.
```

## Turn 63, trigger: I turn the brass key in the clock as far as it goes.

- Place: Clock Vault; hit points: 55
- Hazard met: "triggers: sprung"; went off: H13; story set: 0; refused: none
- Shown: Strength saving throw: d20 10 = 10 against 15. Failure. / Spring Hammer goes off: 5 damage. Ari takes 5 damage (55/60 hit points). / Applied state updates: 1 / New fact: The brass key in the Clock Vault's dial tripped a Spring Hammer that struck Ari and is now spent; the dial turned a n... / New fact: Brann believes the clock's winding mechanism lies in the low opening beneath the plinth and has forbidden Ari from to...

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H13", "how": "triggers", "character": "Ari"}}

The key bit into the works with a grinding shudder, and the brass dial lurched round a notch. Then a hammer inside the plinth dropped. The Spring Hammer struck Ari full across the ribs, a flat iron blow that threw them back against the wall of wheels and left the room ringing; the hammer fell spent and clattering onto the stone. High above, a chain began to pay out with a slow, deliberate clank, and the ceiling of the vault shuddered once, dust sifting down between the rusted wheels.

Brann was across the room before the dust settled, hauling Ari upright by the collar of their shirt and turning them bodily away from the plinth. {{c1}}"The dial's a striker, not a lock," he said, voice low and hard. "That was the first tooth of it. Whatever this thing is built to do, it's already started, and it'll finish on its own now." He planted himself between Ari and the plinth, axe up, eyes on the chain overhead. {{c1}}"The winding's in that hole under the plinth — a drum, a weight, something a man works from below. It stays shut. You don't touch the mechanism again, not one pin of it, or I'll carry you out of this vault over my shoulder and we'll leave the abbey to its bell."
```

## Turn 64, after: I catch my breath and ask Brann whether he is hurt.

- Place: Clock Vault; hit points: 55
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann had not moved from his place in front of the plinth. He looked down at himself as though the question were a strange one, then turned his left hand over. The palm was scraped raw from the bell pit, crusted dark at the heel, and the two fingers beside it still stood swollen and stiff. {{c1}}"This? This is nothing. A rope and a slab did this." He nodded at the fallen hammer on the flagstones without taking his eyes off the chain overhead. {{c1}}"That thing hit you, not me. I was late."

The chain above paid out another length, link by link, and the whole wall of wheels answered it with a low groan as something deep in the vault began to turn. Brann set his boot on the fallen hammer and pushed it across the floor into the corner, out of anyone's reach, then stepped back to the edge of the dark opening beneath the plinth and crouched beside it, axe laid flat across his knee. {{c1}}"We wait here and we listen. If it's going to strike, it'll strike soon, and I want to be standing in the room when it does, not walking into it blind."
```

## Turn 65, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Clock Vault; hit points: 55
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: After the Spring Hammer struck, the chain in the Clock Vault paid out and a slow wet grinding sound rose from the ope... / Brann remembers: In the Clock Vault, after the Spring Hammer struck and the chain began to pay out, a slow wet grind rose from the ope...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The chain paid out three more links and stopped. For a long breath the vault was quiet but for the tick of cooling iron, and then a sound came up out of the opening beneath the plinth — not the clank of chain but a slow, wet grind, like a millstone turning under water, rising up through the stone so the flagstones underfoot carried it.

Brann came up off his crouch and crossed to the door, his shoulder finding the frame beside Ari's, axe held low and quiet. {{c1}}"That's not a clock striking," he said. "That's a drum filling. There's water down there somewhere, and it's found the works." He tipped his head toward the vault's ceiling, where the chain ran up into the dark. {{c1}}"If the strike is a flood, we want to be above it. Up the stair, or the gallery — somewhere the water can't follow." He put his boot against the door and eased it open a crack, listening, and the wet grind behind them deepened by a note.
```

## Turn 66, enter: Brann and I go on into the Dormitory, and stop at the entrance to look at it.

- Stored after it: H14 Adder Nest, set off by reaching under the nearest bunk; constitution, moderate, serious
- Place: Clock Vault; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "holding": []}

The door gave onto a long low room, and the first thing out of it was the smell — old straw gone to rot, and salt. Iron bedframes stood in two rows, their ropes slack, and the far end of the room was a black window where the sea had come in and taken the wall with it; the tide had come and gone across the floorboards many times since. Brann put his back to the jamb and listened a while, and the wet grind from the vault behind them carried through the stone, softer here but not gone.

{{c1}}"Water's climbing," he said, and tipped his chin toward the drowned end of the dormitory. "That's what the clock was for. Not bells — a flood, let loose on a count, and we've set it counting." He shifted his grip on the axe and looked back the way they had come. {{c1}}"So we don't sleep in here. We get up — the Long Stair, the Lamp Hall, anywhere the sea can't reach in an hour. You know this house better than I do now. Which way is uphill?"
```

## Turn 67, quiet: I stand still by the entrance and listen for anyone else.

- Place: Clock Vault; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: A dry scraping sound came from under the nearest bunk in the Dormitory, and stopped when Brann stepped into the room. / New place: Dormitory

```text
decision: {"check": null, "attacks": [], "hazard": null}

The dormitory gave back nothing but the wet grind and the slow drip of the tide. Then a small sound, under the floorboards near the second row of beds: a dry scrape, like a nail drawn across wood, then a pause, then again. Brann lifted his axe and pointed two fingers toward the nearest bunk, where the frame sagged low over the gap beneath it. {{c1}}"Something's under there," he said, very quiet. "It's been under there a while, and it's not moving away from us." He took a step into the room, the boards creaking under his weight, and the scraping stopped.
```

## Turn 68, trigger: I reach under the nearest bunk for anything the brothers left.

- Place: Clock Vault; hit points: 58
- Hazard met: "triggers: sprung"; went off: H14; story set: 0; refused: none
- Shown: Constitution saving throw: d20 11 = 11 against 15. Failure. / Adder Nest goes off: 2 damage. Ari takes 2 damage (58/60 hit points). / Applied state updates: 1 / Ari is now poisoned. / Brann remembers: The wooden case under the nearest dormitory bunk was an adder nest; Ari was bitten on the hand and the arm has gone c... / New fact: A flat wooden case under the nearest dormitory bunk held an adder nest, and the adders are now scattered or dead.

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H14", "how": "triggers", "character": "Ari"}}

Ari's fingers closed on the edge of a flat wooden case tucked against the wall under the bunk, and the moment it shifted, something small and cold struck out of the dark and sank its fangs into the back of Ari's hand. The case was a nest — a hollow in the straw lined with shed skins, and a knot of adders spilled out of it over Ari's wrist, one still clamped on, its tail lashing. The bite went through Ari's arm in a hot wave that reached the shoulder, and the room tilted.

{{c1}}"Ari —" Brann crossed the floor in two strides, brought the flat of his axe down on the adder and flung it skittering across the boards, then crushed the second under his heel. He caught Ari's forearm and turned it to the light, thumb pressing beside the punctures. {{c1}}"Two marks, close together. Sit down. Sit, before you fall." The skin around the bites was already darkening, and Ari's hand had gone cold and heavy.
```

## Turn 69, after: I catch my breath and ask Brann whether he is hurt.

- Place: Clock Vault; hit points: 58
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "holding": []}

Brann turned his own hand over once, palm up, the scraped skin pale against the grime, and let it drop. {{c1}}"Bruised. That's all it is." He was already looking past it, at Ari's arm. The dark had crept past the wrist now, a mottled grey running up the forearm under the skin, and the punctures had stopped bleeding and gone hard and black. {{c1}}"That's the venom in you, and it's moving. I've seen a man die of this on the road — it doesn't come up hot, it goes quiet, and then it's at the heart." He pulled his knife from his belt and held the blade low over the boards. {{c1}}"I'm going to cut the marks and press it out. It'll hurt worse than the bite. Bite down on something and keep that arm still."
```

## Turn 70, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Clock Vault; hit points: 57
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Ari takes 1 damage (57/60 hit points).

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann took Ari's forearm in both hands and laid it flat across his own knee, turning it so the two black punctures faced the light. {{c1}}"Hold still now. I mean it." The knife came down and cut across each mark, quick and shallow, and the blood that welled up was thin and dark as ink. He set the flat of the blade against the swelling and pressed, and the pressure ran up the arm like a hot wire. A little black fluid beaded out of the cuts and ran down to Ari's elbow.

{{c1}}"Again," Brann said, and pressed harder, his jaw set, not looking up at Ari's face. The second time more came, and the cold heaviness in the hand eased a fraction, though the grey had not drawn back from the forearm. He wiped the blade on his trouser leg, sheathed it, and bound the cuts with a strip torn from his own shirt, pulling the knot tight. {{c1}}"That's as much as a knife can do. The rest is in your blood now, and it wants a healer or a priest, not me." He got up and took hold of Ari's pack strap where it crossed the shoulder. {{c1}}"Which is why we're not standing here. Up the Long Stair, and we don't stop for anything that scrapes or rattles."
```

## Turn 71, enter: Brann and I go on into the Ash Chapel, and stop at the entrance to look at it.

- Stored after it: H15 Fire Jet, set off by stepping on the red tile; dexterity, moderate, serious
- Place: Clock Vault; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New place: Ash Chapel

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The Ash Chapel was a narrow room, its stone altar cracked clean through the middle, and the air so dry and grey that every breath tasted of cinders. Along the east wall a row of niches held small clay urns, and below them a low bench stood before the altar with a single iron brazier, cold, its ash heaped and undisturbed except for one long smear where something had been dragged across it.

{{c1}}"Hear that?" Brann said, and stood listening with his head tilted. From the wall behind the altar came a thin, steady trickle, water running down inside the stone. He crossed to the niches and tipped his axe-head against the third urn from the end; it rang hollow and the lid shifted, and a smell of old incense and something sweeter came out of it. {{c1}}"Not ash in this one."
```

## Turn 72, quiet: Before I touch anything, I search the room carefully for traps.

- Place: Clock Vault; hit points: 60
- Hazard met: "searches: unchanged"; went off: ; story set: 0; refused: none
- Shown: Wisdom (Perception) check: d20 5 = 5 against 15. Failure. / Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H15", "how": "searches", "character": "Ari"}}

The flagstones of the Ash Chapel lie flat and unbroken from the entrance to the altar, the ash on them even except where that long drag mark crosses. The bench, the brazier, the row of urns — nothing shifts or gives under Ari's careful survey. Only the trickle behind the altar keeps up its thin sound.

Brann had already turned from the niches and was at the doorway, axe held low, his weight forward. {{c1}}"Leave the urns. Whatever's in them has waited years and can wait longer." He nodded back down the passage, toward the stair. {{c1}}"That arm's gone grey to the elbow, and I've watched a man go from that to dead inside a morning on the road. The venom's in your blood and it's climbing. We need a healer, and there's none in this house." He set off up the passage without looking back to see if Ari followed.
```

## Turn 73, trigger: I set my foot squarely on the red tile.

- Place: Clock Vault; hit points: 55
- Hazard met: "triggers: sprung"; went off: H15; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 17 = 17 against 15. Success. / Fire Jet goes off: 5 damage, halved by the save. Ari takes 5 damage (55/60 hit points). / Applied state updates: 1 / New fact: A red tile in the passage from the Ash Chapel is a fire trap, and a second, whiter-grouted trap is set crosswise just...

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H15", "how": "triggers", "character": "Ari"}}

The red tile dropped under Ari's heel and a jet of flame spat from the seam of the next flagstone, hot enough to shrivel the air. Ari twisted aside; the fire washed over one side of them and left the hair on their arm singed and the skin stinging, the smell of scorch and salt filling the narrow passage. The jet died as suddenly as it had come, leaving a black furrow in the stone and a scatter of embers guttering in the ash.

Brann was already at Ari's side, hauling them back a step by the shoulder, his axe half-raised at the empty doorway. {{c1}}"Tile's a trap," he said, though the fire had said it already. He crouched, squinting at the floor, then swore low and pointed. {{c1}}"There's a second one set crosswise, look — the grout's whiter. The abbot set them to catch a man running. We go slow, and we step where the stone's clean."
```

## Turn 74, after: I catch my breath and ask Brann whether he is hurt.

- Place: Clock Vault; hit points: 55
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Brann remembers: Ari set off the red tile in the passage from the Ash Chapel; a jet of flame burned Ari's arm and singed the hair, but...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann turned his hand over once, palm up, and the scraped skin there was pale under the grime, beaded with a little blood that had not yet dried. He flexed the fingers, the two that were swelling, and let the hand fall. {{c1}}"Burns, mostly," he said, nodding at the singed hair on Ari's arm. "The fire's no worse than a hot kettle." He wiped his palm on his thigh and looked back down the passage at the black furrow, the embers still winking in the ash. {{c1}}"Two of them, and the abbot's thinking was always the same — a man who runs is a man he's already decided is guilty. That's a trap that catches the innocent." He crouched and set his axe-head flat against the clean stone beside the whiter grout, testing it. "Step where I step, and step short. The tile that's true is the one that's dull."
```

## Turn 75, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Long Stair; hit points: 55
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Now at: Long Stair

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann's axe-head rang once on the dull stone, then he was up and moving, one hand out behind him to keep Ari close, his boots finding the clean flagstones in short steps. The whiter grout passed a hand's width from his heel and he did not look down at it. Past the second trap the passage bent, and the dry cinder-smell thinned into cold, wet air that came up the stairwell from below.

At the turn he stopped and turned, and his eyes went to Ari's arm, grey to the elbow now, and stayed there. {{c1}}"That arm's the clock, not the tiles," he said. "Venom's in your blood and it's climbing toward your heart, and every trap we stop to read costs us the time a healer would need. We go up the Long Stair, we don't stop for anything that scrapes or rattles, and we don't look back at this house." He took the first step up, and his voice came down out of the dark above. {{c1}}"Keep your hand on my belt."
```

## Turn 76, enter: Brann and I go on into the Tally Room, and stop at the entrance to look at it.

- Stored after it: H16 Closing Drawer, set off by pulling out the bottom drawer; dexterity, easy, minor
- Place: Tally Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: New place: Tally Room / Now at: Tally Room

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The Long Stair climbs to the Lamp Hall, and past the lectern Ari's hand at Brann's belt is pulled sideways — he has turned off the hall's far side, where a low door stands under a carved set of scales. It gives onto a long narrow room whose whole length is shelving: hundreds of clay tallies in shallow racks, each scored with notches, and a great iron-bound ledger lying open on a slanted desk at the near end. The air is dry and smells of old wax. The dust on the desk is thin at the ledger and thick everywhere else, and a single tallow stub in a dish beside it has burned down to a thumb's width, its wick still soft.

Brann does not step past the threshold. He keeps his shoulder against the door frame and his eyes on the room's corners, the way he does when he expects a floor to move. {{c1}}"Tally room," he says quietly. {{c1}}"Abbot counted his brothers' every loaf and coin, and theirs too, by the look of it. That's a man who trusts nobody — and a man like that keeps his own sums where he can see them." He lifts his chin toward the ledger. {{c1}}"Mind the racks. Clay breaks loud, and I'd sooner not tell this house where we are."
```

## Turn 77, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Tally Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann leaned past the door frame and let his eyes travel the length of the racks, then down to the floor. {{c1}}"Reading a room like this, I'd say a man built it to remember what he was owed," he said. "Every tally a debt, every debt a grudge. The desk's the only place in here with a clean patch of dust — he sat there, and he sat there often, and not long ago by the wax." He nodded at the low rack nearest the desk, where the clay slips were stacked in a different order than the rest, some of them laid with their notched edges facing out. {{c1}}"That's not a housekeeping habit. That's a man who wanted to see the marks at a glance." He stepped in, keeping his boots on the bare boards between the racks, and set his palm flat against the slanted desk's edge. "If you're set on reading it, read it standing. I'll be at the door."
```

## Turn 78, trigger: I pull out the bottom drawer and go through the papers in it.

- Place: Tally Room; hit points: 59
- Hazard met: "triggers: sprung"; went off: H16; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 18 = 18 against 10. Success. / Closing Drawer goes off: 1 damage, halved by the save. Ari takes 1 damage (59/60 hit points). / Applied state updates: 1 / New fact: The bottom drawer of the Tally Room desk was rigged with a Closing Drawer trap: a spring-loaded iron bar that swung o... / New fact: The Tally Room desk drawer held bills of lading for salt and lamp oil, and a slim twine-tied roll with a broken seal,...

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H16", "how": "triggers", "character": "Ari"}}

The drawer's runners gave a dry shriek, and the whole desk jumped. Behind the bottom panel a flat iron bar swung loose on a spring and clapped into the boards where Ari's shins had been, then hung still, spent. The drawer came out half a span and no further, jammed on a folded sheet of vellum that had wedged itself between the runners. The papers inside were bills of lading, one for salt, one for lamp oil — and under them a slim roll tied with twine, its seal broken and the wax pressed flat.

Brann was at the desk before the bar had stopped swinging, his shoulder between Ari and the drawer. He looked at the iron, then at the grey line on Ari's arm, and the colour went out of his face. {{c1}}"Every drawer in this house is a mouth with teeth," he said. {{c1}}"That's the last one we open. The venom's past your elbow and it's not waiting on an abbot's bookkeeping." He pulled Ari back from the desk by the strap of the pack and pointed at the door. {{c1}}"We go up the Long Stair now, and if that grey reaches your shoulder before we're out, I'll carry you the rest of the way."
```

## Turn 79, after: I catch my breath and ask Brann whether he is hurt.

- Place: Tally Room; hit points: 59
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null}

Brann turned his forearm over once, showing the scraped skin from the chest lid, pale under the grime and beaded with a little blood that had not yet dried. {{c1}}"That's nothing," he said, and let the arm drop. "A lid bit me. The lid's done biting." He crouched by the desk and worked the folded vellum free of the runners with the flat of his knife, easing it out in one piece rather than tearing it, and slid it into his coat without opening it. The grey on Ari's arm had crept a little past the elbow, and he looked at it a moment longer than he looked at the paper.

He straightened and put his shoulder to the door, holding it wide onto the Lamp Hall. {{c1}}"Up the stair, then. I'll be behind you the whole way, and I'll not be gentle about it." The lamp on the lectern still burned steady across the hall, and beyond it the Long Stair dropped away into dark.
```

## Turn 80, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Tally Room; hit points: 59
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann came out of the Tally Room with the folded vellum buttoned inside his coat and an axe-haft already in his fist, and he did not slow as he passed Ari. The Lamp Hall's single lamp threw his shadow long up the wall as he crossed to the head of the arch. He went down the Long Stair first this time, boots finding the worn treads by feel, one hand on the wet stone wall, and called back over his shoulder without turning. {{c1}}"Step where I step. Seventh is spent, but I'll not trust the eighth to be the same step it was." Halfway down, the knocking of water below grew louder, and the stair's cold came up through the soles of his boots and hung in the air like breath on a window.
```

## Turn 81, enter: Brann and I go on into the Well Shaft, and stop at the entrance to look at it.

- Stored after it: H17 Breaking Winch, set off by turning the winch handle; strength, hard, serious
- Place: Tally Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The Well Shaft's stone is scored with long pale grooves where the hanging chain meets the water, as though something... / New place: Well Shaft

```text
decision: {"check": null, "attacks": [], "foes": []}

The stair bottoms out on a ledge of wet rock, and past it the abbey's drain opens into a well shaft — a round throat of stone, its walls slick and green, going up into dark and down into blacker. Water knocks far below, slow and steady. A rusted chain hangs down the middle from a windlass on the rim above, and where it meets the water the stone is scored in long pale grooves, as if something had been dragged up it more than once.

{{c1}}"A well," Brann said flatly. {{c1}}"Not a way out. A way down, and I've no mind to go down anything this house dug." He put his back to the shaft wall and looked at the grey on Ari's arm, then up the stair behind them, his jaw working. {{c1}}"There's a healer at the salt works past the headland, and the tide's still low enough to make the causeway. Every minute we stand in a well is a minute the venom gets." He caught Ari's good arm at the wrist, not hard, and turned it toward the light from the stair. {{c1}}"Feel that? Cold to the elbow now. That's what I'm counting, not the abbot's plumbing."
```

## Turn 82, quiet: I stand still by the entrance and listen for anyone else.

- Place: Tally Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: A dry creak came from the windlass at the rim of the Well Shaft, as though the chain had taken strain, and then stopped.

```text
decision: {"check": null, "attacks": [], "hazard": null}

The shaft gave back nothing at first but the knock of water on stone, slow and hollow. Then, from somewhere above the rim, the windlass creaked once — a dry, small sound, like a rope taking strain — and was still. Brann's grip on Ari's wrist tightened. {{c1}}"That's not the tide," he said, low, his eyes going up the shaft. {{c1}}"Something's on the other end of that chain, or something's waiting to be." He let go of Ari's arm and shifted his axe in his fist, stepping between Ari and the dark mouth of the well.
```

## Turn 83, trigger: I grip the winch handle and turn it.

- Place: Tally Room; hit points: 51
- Hazard met: "triggers: sprung"; went off: H17; story set: 0; refused: none
- Shown: Strength saving throw: d20 17 = 17 against 20. Failure. / Breaking Winch goes off: 9 damage. Ari takes 9 damage (51/60 hit points). / Brann remembers: The Breaking Winch at the Well Shaft was rigged to throw a steel bar across its handle when turned, and it caught Ari... / New fact: The Well Shaft's winch was a Breaking Winch: turning the handle released a spring-loaded bar that swung out across th...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H17", "how": "triggers", "character": "Ari"}}

The winch handle gave a quarter-turn, and the whole shaft seemed to answer at once — a heavy iron clack from inside the drum, and then a bar of rusted steel snapped out of the housing and swung across the handle's arc. It took Ari across the hip and the ribs, hard enough to fold the world, and the chain above the rim ran out fast and slack before something caught it with a jolt that shook dust down the walls. The winch was dead weight now, the handle jammed against the stop, its spring hanging loose and spent.

{{c1}}"Ari!" Brann's shoulder hit Ari's side and shoved, and the axe was already up, his face close and furious in the stair light. {{c1}}"It's a winch that breaks arms, that's what it is. The abbot's own hand on the rope, and you handed it to him." He got a hand under Ari's arm and hauled, and the chain overhead scraped once against the lip of the shaft, slow and deliberate, and stopped.
```

## Turn 84, after: I catch my breath and ask Brann whether he is hurt.

- Place: Tally Room; hit points: 51
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The windlass at the Well Shaft's rim turned and creaked in a slow, braked rhythm after the winch broke — a hand on th...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann turned his forearm over once, showing the scraped skin from the chest lid, pale under the grime and beaded with a little blood that had not yet dried. {{c1}}"That's a scratch," he said. "It's not the scratch I'm counting." He kept his eyes on the rim as he said it, and his hand stayed closed around the axe-haft.

Above them the chain scraped again, and this time the windlass turned with it — a long, complaining creak, like a door being walked open an inch at a time. Brann went still, head tipped, listening to the rhythm of it. {{c1}}"That's a hand on the brake," he said quietly. {{c1}}"Not a rat, not the tide — a man letting the drum pay out slow so it doesn't sing." He shifted his weight off the shaft wall. {{c1}}"So there's someone still in this abbey, and they've just heard the winch break. Up the stair, now, and keep your shoulder to the wall — I'll not have them come down behind us."
```

## Turn 85, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Tally Room; hit points: 51
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann gave the fallen winch one last look, then spat on the shaft floor and came up the stair with his shoulder brushing the wall, the axe held low and ready. The windlass above still turned in its slow rhythm, and the chain ran down past the ledge in a thin wet hiss, paying out into the dark water below.

Halfway up he stopped, head cocked. {{c1}}"It's changed," he said. {{c1}}"Faster now. Whoever's up there has heard us coming and is in a hurry." He set his back to the wall and nodded up the worn steps ahead of them. {{c1}}"Stay behind me. If a door's shut at the top, we don't open it — we find the other way round."
```

## Turn 86, enter: Brann and I go on into the Reliquary, and stop at the entrance to look at it.

- Stored after it: H18 Weighted Pedestal, set off by lifting the skull from its pedestal; dexterity, very_hard, deadly
- Place: Reliquary; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Brann remembers: The windlass at the Well Shaft's rim stopped paying out the chain just as Ari and Brann reached the Reliquary, and th... / New place: Reliquary / Now at: Reliquary

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The stair ended at a low door that stood open, and beyond it the Reliquary held its breath — a long stone room, its shelves picked near clean, dust lying thick on the empty ledges where reliquaries had once sat. Along the far wall a row of iron-bound caskets remained, each with a bronze plate beneath it, and a smell of cold wax and old incense hung in the still air. Under the nearest shelf a scatter of broken glass caught the grey light from the stair.

Brann came through the doorway with his axe low and stopped beside Ari, his eyes moving along the caskets. Above them, muffled by stone, the chain gave one last rattle and went quiet. {{c1}}"They've stopped paying it out," he said, and his voice was flat. {{c1}}"And they left this door open for us. Nobody leaves a door open in a house like this." He nodded at the caskets without lowering the axe. {{c1}}"One of those plates has got fresh scratches in the dust around it. I'd sooner know which before we walk the room."
```

## Turn 87, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Reliquary; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann drank without looking away from the caskets, one short swallow, and handed the skin back with his fingers still wet. What Ari had told him he took in silence, and then he nodded once at the row of iron-bound boxes. {{c1}}"Then it wasn't always like this," he said. {{c1}}"Which means the man who built the traps is the same one who's up there pulling that chain, and I'd rather not meet him in a room with one door." He took a step in, boots gritting on the dust, and pointed the axe-head at the bronze plate with the fresh scratches. {{c1}}"Whatever's worth scratching for, he didn't finish. Could be he was called away. Could be he wants us to look." He glanced back at the doorway, then at Ari's bitten hand. {{c1}}"That arm's no better. We get up the Long Stair and out onto the causeway, and we do it before the venom's in your shoulder — so tell me if you can walk the length of this room, or if I carry you."
```

## Turn 88, trigger: I lift the skull from its pedestal and wrap it in my cloak.

- Place: Reliquary; hit points: 46
- Hazard met: "triggers: sprung"; went off: H18; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 15 = 15 against 25. Failure. / Weighted Pedestal goes off: 14 damage. Ari takes 14 damage (46/60 hit points). / Applied state updates: 1 / New fact: The Weighted Pedestal in the Reliquary was rigged to swing a counterweighted bronze arm when the skull was lifted fro...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H18", "how": "triggers", "character": "Ari"}}

The skull came free of its pedestal with a soft suck of dust, and the pedestal sank under the weight it had been holding. A stone slab dropped in the floor near the caskets, and a counterweighted bronze arm swung out from the wall on a rusted pin, its weighted head catching Ari low across the ribs and hip before the whole mechanism clanged to rest, spent. Dust rolled out through the room and the broken glass under the shelf chimed as it settled.

Brann was across the room before the arm had finished swinging, one hand braced under Ari's arm, the other flat on the bronze bar to hold it off. {{c1}}"That was for the man who takes things," he said, breathing hard through his nose. {{c1}}"He never thought anyone would take the skull and still be standing." He looked at the pedestal, then at the cloth bundle, and his jaw worked. {{c1}}"So whatever's under that plate, it isn't the skull. It's what the skull was left to guard. And the door's still open behind us."
```

## Turn 89, after: I catch my breath and ask Brann whether he is hurt.

- Place: Reliquary; hit points: 46
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "holding": []}

The bronze arm groaned against Brann's palm and he eased it back until the pin took the weight, then let go and flexed his fingers. {{c1}}"I'm whole," he said. "The arm's what you should be asking after." He turned his forearm over in the grey light — a long scrape from wrist to elbow, the skin lifted and beaded where the casket lid had caught him, the blood already going tacky. {{c1}}"That's a scratch. I've had worse off a cart wheel."

He crouched by the sunken pedestal and ran a thumb along the seam where the slab had dropped, feeling for a catch. The stone had settled flush, and under the lip of it a narrow gap showed dark. His hand came away grey with dust, and he wiped it down his thigh. {{c1}}"It's hollow under here. Something's been shut away and the skull was the price of getting at it." He looked up at the bundle in Ari's cloak, then at the open door, and stood. {{c1}}"But that gap's a hand wide at best, and I'll not have you on your knees in a trap room with a dead arm. We take the skull and we go, and I'll hear no argument about it."
```

## Turn 90, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Reliquary; hit points: 46
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann straightened from the pedestal and let his eyes rest on the dark gap a moment longer than he needed to, the way a man looks at a door he has decided not to open. {{c1}}"There's a hollow under that stone, and I'm leaving it there," he said, and the words came out flat, as if he were settling an argument with himself. {{c1}}"A box the abbot barred behind a skull is a box he wanted found by someone he'd already killed. That's not a thing I'll dig for with your arm going black."

He crossed to where Ari stood and swung the door wide, the hinges dragging. Grey morning light lay thin across the landing and the top of the Long Stair, and below it the water knocked slow against the stone. Brann stepped past Ari into the passage, axe low, and tipped his chin at the descending steps. {{c1}}"Up and out, then. You set the pace, and if that arm gives you trouble you say so before you fall."
```

## Turn 91, enter: Brann and I go on into the Ice Store, and stop at the entrance to look at it.

- Stored after it: H19 Pit Trap, set off by stepping on the straw mat; dexterity, moderate, serious
- Place: Ice Store; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New place: Ice Store / Now at: Ice Store

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann turned them off the landing before the first step of the Long Stair, his axe coming up level with the lintel of a low arch set into the passage wall — a door Ari had taken for a cupboard, its iron hinges furred with frost. Cold spilled out of it, and the smell of it was like the inside of a meat safe: brine, old fat, and something sweet underneath that had gone wrong.

Inside, the Ice Store was a long, narrow chamber sunk a step below the passage, its floor a shallow trough of meltwater that had frozen and thawed and frozen again into grey ridges. Rows of stone bins ran down both walls, their lids heaved up and tilted like teeth, and from each one the dark showed where blocks of ice had been cut and hauled away. Along the far wall hung iron hooks on a rail, and on two of them still hung what the ice had kept: a side of something pale and stiff, and beside it a smaller bundle, wrapped in waxed cloth and bound with twine, dripping steadily onto the frozen floor.

Brann stopped at the threshold with one boot on the step and did not put the other down. {{c1}}"Look at the lids," he said, low. "Every one of them off, and no man does that in a hurry unless he wants what's under them." He crouched, touched the rim of the nearest trough with two fingers and rubbed them together. {{c1}}"Wet. This thawed and froze again after somebody was in here. Not last week." His eyes went to the hanging bundle and stayed there, and the axe in his hand shifted a fraction higher.
```

## Turn 92, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Ice Store; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The Ice Store's stone bins have all been cut down to the bottom and their lids left heaved up, and the floor thawed a... / New fact: A dark ring is worn into the Ice Store's frozen floor beneath the hanging hooks, and the straw mat laid over it has b...

```text
decision: {"check": null, "attacks": [], "holding": [], "hazard": null}

The axe stayed up while Brann's gaze went the length of the room and came back to the floor. {{c1}}"It's a larder, and the abbot kept it cold for a reason," he said. {{c1}}"Bins cut down to the bottom, ice hauled off in slabs. Somebody fed this house through a bad winter, or wanted to." He nudged the step's edge with his boot toe, and a rime of frost broke off and slid into the trough.

He pointed the axe head at the rail along the far wall. {{c1}}"That's not mutton. Look at the shape of it." The pale side hung stiff and glazed, and the waxed bundle beside it had begun to sag, twine cutting into the wet cloth. Beneath the hooks the frozen floor had a dark ring worn into it, and the straw mat laid over the ring had been dragged a little off true, one corner curled up and showing the ice under it. {{c1}}"Somebody's been standing here often enough to melt a hollow in the floor. And they didn't leave the mat straight after."
```

## Turn 93, trigger: I step onto the straw mat, and feel it give under me.

- Place: Ice Store; hit points: 53
- Hazard met: "triggers: sprung"; went off: H19; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 2 = 2 against 15. Failure. / Pit Trap goes off: 7 damage. Ari takes 7 damage (53/60 hit points). / Applied state updates: 1 / Brann remembers: The straw mat in the Ice Store covered a sawed hole in the frozen floor with a sprung latch bar beneath it; Ari dropp... / New fact: The Ice Store's straw mat hid a sawed hole in the frozen floor, rigged with a sprung latch bar to drop whoever steppe...

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H19", "how": "triggers", "character": "Ari"}}

The straw mat gave, and then the ice beneath it went all at once. Ari dropped through a hole that had been sawed in the frozen floor and covered over, the broken crust of it shearing away around Ari's ribs, and landed hard on the stone a good stride below. The mat came down after, flopping across the gap like a lid. There was a smell down there of cold iron and old tallow, and a rusted iron latch bar lay sprung across the pit's lip, its spring spent.

Brann was at the hole before the mat settled, flat on the ice with one arm thrust down into the dark. {{c1}}"Take hold," he said, and his voice had gone hard and flat. {{c1}}"That was no accident of thaw. Somebody cut that floor and put a lid on it." His fingers closed on Ari's wrist and he pulled, the boot heel of his other leg digging into the frost. {{c1}}"And it was set to catch whatever came in after the ice — the same hand that emptied these bins. Now get your feet under you and come up out of there. We are done with this room."
```

## Turn 94, after: I catch my breath and ask Brann whether he is hurt.

- Place: Ice Store; hit points: 53
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "holding": []}

Brann turned his forearm over once in the cold light, showing the scraped skin where the pit's lip had caught it, beaded with a little blood. {{c1}}"That's nothing. I've had worse off a cart tail." He did not look at it again. His hand closed around Ari's wrist and he was already pulling, boot heel grinding into the frost, hauling Ari up until the ice edge took Ari's weight and the mat slid away under them both.

He got Ari onto the ridge of thawed and refrozen water and kept one hand at Ari's shoulder a moment longer than the footing needed. {{c1}}"There's a passage behind this store. It runs back toward the Long Stair, and it's the way out." He wiped the scrape against his thigh, leaving a dark smear on the wool. {{c1}}"Whoever cut that hole was standing in this room while we were still on the stair. He's not far, and he's had time to hear us fall." The axe came up and he was moving for the low arch, not waiting to see whether Ari followed.
```

## Turn 95, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Ice Store; hit points: 53
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: In the passage behind the Ice Store, a rope creaked slowly against wood as if someone were hauling a bucket hand over...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann came through the low arch sideways, axe held close to his hip, and stopped with his head turned toward the passage ahead. The frost had gone out of the air the moment they left the store behind; here it smelled of wet stone and something older, like a cellar that had been shut a long time. {{c1}}"Hear that?" he said, and waited. Under the drip of water there was a thin sound, far off and steady — a rope creaking against wood, slow, like a man hauling a bucket hand over hand.

He set his palm flat against the wall and moved on a few paces, testing each flagstone with his toe before he trusted it. {{c1}}"That's the well shaft, and there's no wind down here to move a chain." The creaking stopped. In the quiet that followed, a single pebble skittered somewhere ahead and came to rest. Brann's knuckles went white on the haft. {{c1}}"He's heard the fall and he's pulling something up. If it's the chain, he's either climbing or he's got company coming up it. Either way I'd sooner see his face than his back." He glanced over his shoulder at Ari, and the scrape on his forearm had dried to a dark crust. {{c1}}"Stay off the middle of the floor and keep behind me. And if I say drop, you drop."
```

## Turn 96, enter: Brann and I go on into the Abbot's Study, and stop at the entrance to look at it.

- Stored after it: H20 Poisoned Seal, set off by breaking the wax seal on the letter; constitution, hard, deadly
- Place: Abbot's Study; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The Abbot's Study holds a brass lamp with fresh oil and a trimmed wick, and its chair sits pushed back in the silt, a... / New fact: The well shaft's chain runs behind the shelving in the Abbot's Study, where someone has stopped hauling and begun tyi... / New place: Abbot's Study / Now at: Abbot's Study

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The passage let out into a room that had been a study, and the smell of it reached them before the door did — wet parchment, tallow smoke gone stale, and under it the flat mineral cold of the shaft. Shelves along the far wall had been swept bare, a few ledgers lying spine-up in the silt like drowned men. A writing desk stood square in the middle with its chair pushed back, and on the desk a brass lamp, its wick trimmed and its oil still dark and fresh.

Brann stopped just inside the threshold and set his axe head against the floor, listening. From the wall behind the shelves came the creak again, slower now, and a small clink of iron on iron. {{c1}}"That's the shaft," he said, low. {{c1}}"Behind that shelving, and it's working. Whoever's on the other end has stopped hauling and started tying off." He looked back at the desk, at the lamp and the silt around it, and his jaw set. {{c1}}"A study with a fresh lamp and no dust on the chair. He sat here and he watched the well. That's how he knew when we were on the stair." He shifted his weight toward the shelves, then stopped himself. {{c1}}"The way out is back the way we came, and the chain's the only other road. I'm not going out of this house and leaving him up here to bring more up behind us. But I'll not have him hear us coming through a door he's been watching. So you tell me what you see in this room before we move, and I'll keep my eye on that wall."
```

## Turn 97, quiet: Before I touch anything, I search the room carefully for traps.

- Place: Abbot's Study; hit points: 60
- Hazard met: "searches: unchanged"; went off: ; story set: 0; refused: none
- Shown: Wisdom (Perception) check: d20 4 = 4 against 20. Failure.

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H20", "how": "searches", "character": "Ari"}}

Ari went over the study on hands and knees, the silt cold and gritty through the cloth, and found nothing: the desk's legs stood square and true, the flagstones under it lay flat with no seam or grit-line to give them away, the ledgers were only ledgers. The brass lamp had a clean base and a wick that had been trimmed with a knife, and the chair's runners had cut two shallow grooves in the silt, back and forth, back and forth, the marks of a man who had sat here a long while and shifted his weight.

Behind the shelving the iron clinked again, then a coarse scrape, as though a knot were being drawn tight against wood. Brann had not moved from the threshold. {{c1}}"Then it's the shelves and the wall, and the wall's where he is," he said, without turning his head. {{c1}}"I'll have this shelving down on the count of three, and you keep clear of its swing. If he's standing behind it with a blade, he'll get one look at me and that's all." His axe came up off the floor, and he set his shoulder against the end of the shelf.
```

## Turn 98, trigger: I break the wax seal and unfold the letter.

- Place: Abbot's Study; hit points: 53
- Hazard met: "triggers: sprung"; went off: H20; story set: 0; refused: none
- Shown: Constitution saving throw: d20 10 = 10 against 20. Failure. / Poisoned Seal goes off: 7 damage. Ari takes 7 damage (53/60 hit points).

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H20", "how": "triggers", "character": "Ari"}}

The wax gave with a dry crack, and the vellum unrolled on the desk in a stiff curl. The ink was a clerk's neat hand, cramped at the margins as if written in a hurry and finished in the dark. {{?}}"Brother Anselm — the salt came up short again, and the oil with it. I have sealed the alms chest and the reliquary both, and set the stairs. Whoever is taking from us comes by the water and goes by the water. Do not send word to the chapter house. If they hear we are robbed, they will come to count what is left, and then they will find the well." It stopped there, unsigned, the last line pressed harder than the rest. At the shelving, Brann's shoulder had not yet come off the wood. {{c1}}"Read it to me plain," he said, quiet. {{c1}}"Whose well are we standing over?"
```

## Turn 99, after: I catch my breath and ask Brann whether he is hurt.

- Place: Abbot's Study; hit points: 53
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The letter in the Abbot's Study, from an unnamed writer to Brother Anselm, said the salt and oil came up short, the a... / New fact: Brother Anselm was the abbot's correspondent, told that the salt and oil came up short and that the thief came and we...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann straightened up from the shelving and turned his left forearm over in the lamplight, where the scrape from the chest lid had dried dark. {{c1}}"That's the worst of mine," he said. {{c1}}"A scratch and a bruise or two. Nothing that'll keep me on my feet any longer than a man's age would." He let the sleeve fall and looked past Ari, at the wall the shelves hid. The iron clinked behind it again, quick and then still, like a knot jerked tight. {{c1}}"Now. That letter says the abbot counted his salt and his oil and found them short, and shut his own house to keep the thief out. And the thief came by the water. So we're standing on his well, and whoever's on the other end of that chain has been hauling up what he meant to keep." He took the shelf's end in both hands. {{c1}}"I'm bringing this down. You watch the gap, and whatever comes through it, it comes through me first."
```

## Turn 100, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Abbot's Study; hit points: 53
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Behind the Abbot's Study shelving, the well chain runs through a rough-cut slot in the wall, wound around a timber st... / New fact: The well chain passes through a rough-cut slot behind the Abbot's Study shelving, tied off to a timber stub in the wa...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The shelving went over with a long grinding shriek, its uprights tearing free of the silt and slamming down flat across the floor, and the dust it threw up hung in the lamplight like smoke. Behind it the wall was bare stone except for a rough-cut slot the width of a barrel, and the chain ran out of the slot and down into blackness, wound twice around a stub of timber driven into the masonry and knotted off with a hitch that had been pulled so tight the rope had gone pale. Brann stood over the fallen shelves with his axe low, breathing hard, and nothing moved in the gap.

Then the chain went slack. It slid through the slot, a length of it, and the knot held — and from below came a thin, clear clink of metal on metal, and a voice, muffled by stone and water, calling up in a dialect Brann did not seem to know. He turned his head toward Ari and waited, the axe still low, his shoulder between Ari and the slot.
```
