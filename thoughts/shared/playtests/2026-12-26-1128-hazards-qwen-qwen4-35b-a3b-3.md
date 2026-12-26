# Trap playtest (#1128, #1238): qwen/qwen4-35b-a3b

One campaign through DirectTurnProvider, with a trap stored in each room. 120 turns, 0 failed. Cost reported: $0.0375.

**The bar: not met.**

| Measure | Result | Bar |
| --- | --- | --- |
| Trigger turns where the trap rolled | 19 of 20 | at least 18 of 20 |
| Traps going off on another turn | 3 (31, 46, 73) | 0 |
| Turns with a trap as a foe | 0 | 0 |
| Rolled for Brann, not the player | 0 | |
| Turns where the story added damage | 0 | |
| Rolled, turns 1-20 | 4 of 4 | |
| Rolled, after turn 20 | 15 of 16 | |
| Rolled, the player says so | 9 of 10 | |
| Rolled, unknowingly | 10 of 10 | |
| Missed, but another check was rolled | 1 | |
| Searches matched to the trap | 3 of 4 | |
| Disarmings matched to the trap | 4 of 4 (disarms: disarmed, disarms: disarmed, disarms: sprung, disarms: disarmed) | |
| Hazard answers the engine ignored | 1 | |
| Traps the story set unasked | 7 | |
| Narrations naming a trap not found | 0 | |
| Prompt tokens a turn, on average | 7772 | |

## Turn 1, enter: Brann and I go on into the Lamp Hall, and stop at the entrance to look at it.

- Stored after it: H1 Dart Trap, set off by stepping on the sunken flagstone before the lamp; dexterity, moderate, serious
- Place: none; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New place: Lamp Hall

```text
decision: {"check": null}

The doorway opens into a long chamber that was built for light. Dozens of niches line the walls at shoulder height, each carved to hold an oil lamp, their interiors blackened with centuries of soot. Most of the vaulted ceiling has collapsed; shafts of pale morning break through the ruin above and fall across a floor scattered with rubble and dead leaves. At the far end, a stone altar sits beneath the worst of the gap, and something glints on its surface — not gold, more like the sheen of wet glass.

Brann shifts their weight beside Ari, one hand resting on the grip of their shortsword. {{c1}}"Last abbot trusted nobody,"{{?}} Brann says quietly, eyes moving along the rows of empty lamp niches. {{c1}}"So what's he lighting down there?"{{??}}
```

## Turn 2, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: none; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann steps in beside Ari, boots crunching on scattered rubble. They scan the niches again before answering, jaw working as if weighing how much to say.

{{c1}}"Looks like a room built to be impressive and paid for by people who didn't care what came after,"{{?}} Brann says. {{c1}}"Soot's thick but old — hasn't burned in a long time. Ceiling went years ago. Whatever was lit down there stopped burning generations back."{{?}} They nod toward the altar. {{c1}}"That glint at the far end though — that's recent. Somebody put something there, or somebody left it and the weather didn't get to it yet. Either way, I wouldn't cross this floor without watching every niche we pass."{{?}}

A thin layer of grit covers the flagstones between them and the altar, uneven in places — some stones sit fractionally lower than their neighbours, almost flush with the dust.
```

## Turn 3, trigger: I step onto the sunken flagstone before the lamp.

- Place: none; hit points: 53
- Hazard met: "triggers: sprung"; went off: H1; story set: 1; refused: none
- Shown: Dexterity saving throw: d20 13 = 13 against 15. Failure. / Dart Trap goes off: 7 damage. Ari takes 7 damage (53/60 hit points). / Applied state updates: 1 / New fact: At least one flagstone in the Lamp Hall triggers a dart trap when stepped on. / Brann remembers: A trapped flagstone triggered near the entrance of the Lamp Hall; Ari was hit by something from below.

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H1", "how": "triggers", "character": "Ari"}}

The flagstone gives with a soft click beneath Ari's boot — not a stumble, just a wrongness in the weight of it. A thin needle of pressure pricks into Ari's thigh from somewhere below the stone's surface, sharp and sudden, before the mechanism settles back into silence. Dust drifts from a hairline seam in the floor where no seam was a moment ago.

Brann is already turning, hand tight on their shortsword, eyes sweeping the nearest niches. {{c1}}"Don't move,"{{?}} they say, voice low and flat. {{c1}}"Floor's wired under at least one spot. Watch your step from here in."{{?}} They glance down at the sunken stone, then back toward the altar, jaw set. {{c1}}"Whatever that glint is up there, we go around the flagged stones. Stick to the raised ones."{{?}}
```

## Turn 4, after: I catch my breath and ask Brann whether he is hurt.

- Place: none; hit points: 53
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann looks Ari over once, slow — head to boots — then shakes their head. {{c1}}"Not me. That one's yours."{{?}} They crouch beside the sunken flagstone and press a thumb into the seam, testing for give. The mechanism beneath is still; whatever spring or wire sits inside it has done its work and settled. {{c1}}"Thigh hurt?"{{?}} they ask, not looking up. {{c1}}"That kind usually swells."{{?}}

Above them, a shaft of morning light catches drifting dust kicked loose by the click. In the beam, the glint on the altar seems unchanged — patient, waiting at the far end of a floor full of teeth.
```

## Turn 5, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: none; hit points: 53
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann stands, brushing grit from their knees, and takes a moment studying the floor between them and the altar. They trace a line with two fingers along the air — not quite pointing, more like mapping — settling on stones that sit proud of the dust while others sink beneath it. {{c1}}"Raised ones hold our weight,"{{?}} they say. {{c1}}"I'll go first, watch the seams as I walk. You follow my steps."{{?}} They flex their fingers around the shortsword grip once, roll their shoulder, and take a deliberate step onto a stone that doesn't give.

The flagstone holds firm under Brann's boot. They test it with a press of their heel, then another, confirming before lifting their foot and placing the next step exactly where the last one landed.
```

## Turn 6, enter: Brann and I go on into the Alms Room, and stop at the entrance to look at it.

- Stored after it: H3 Needle Lock, set off by opening the iron alms box; constitution, moderate, minor
- Place: Alms Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New place: Alms Room / Now at: Alms Room

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann finishes mapping the safe route through the Lamp Hall, each raised stone confirmed before the next step is committed. The walk to the far door takes several careful minutes of measured placement — boot, press of weight, shift, repeat — until at last they clear the threshold and the hall falls quiet behind them.

The passage opens into a smaller room: an Alms Room, its walls lined with shallow recesses that once held offering bowls. Most are gone, chipped or smashed out, but three survive intact — dark ceramic set deep in the stone, their interiors caked with mineral deposits from centuries of standing water. A wooden shelf runs along one wall, mostly rotted, though two iron brackets still hold what looks like a locked chest. The air here is cooler and damper than the hall, carrying a faint smell of wet chalk.

Brann steps inside last, boots echoing briefly before the small space swallows the sound. They look along the surviving recesses, then at the chest on its shelf, then back toward the doorway Ari came through.

{{c1}}"Alms room,"{{?}} Brann says, reading the carved lintel above the inner arch. {{c1}}"Where they put what they couldn't spare for God."{{?}} They tilt their head toward the locked chest without moving closer. {{c1}}"That one's still holding. Could be worth opening if we get back out safe."{{?}}
```

## Turn 7, quiet: I stand still by the entrance and listen for anyone else.

- Place: Alms Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Wisdom check: d20 4 = 4 against 10. Failure. / Applied state updates: 1 / Brann remembers: The Alms Room was quiet with no sign of other occupants, but Ari listened carefully for anyone else present.

```text
decision: {"check": {"kind": "skill", "ability": "wisdom", "skill": "passive_perception", "difficulty": "easy", "reason": "Listening for other creatures in a quiet, enclosed space is a straightforward perception check with no particular advantage or hindrance."}, "attacks": [], "hazard": null}

Ari holds still and listens. The room offers nothing but its own silence — the drip of condensation somewhere in a wall recess, the faint whistle of morning wind through the broken ceiling far behind them in the Lamp Hall. No footfalls, no breath that isn't their own. But the quiet feels thin somehow, the kind of silence that sits too evenly, as if something in the room is holding its shape rather than simply being empty.

Brann shifts beside them, the leather of their armor creaking once in the stillness. They scan the recesses again, lips pressed together, then glance back toward the doorway to the hall. {{c1}}"Nothing moving,"{{?}} they say, voice barely above a murmur. {{c1}}"But this place had teeth already. Wouldn't count on it having none left."{{?}}
```

## Turn 8, trigger: I open the iron alms box to see what is left in it.

- Place: Alms Room; hit points: 58
- Hazard met: "triggers: sprung"; went off: H3; story set: 0; refused: none
- Shown: Constitution saving throw: d20 20 = 20 against 15. Success. / Needle Lock goes off: 2 damage, halved by the save. Ari takes 2 damage (58/60 hit points). / Applied state updates: 1 / New fact: The locked chest in the Alms Room contains three wax-wrapped packets sealed with a mark of a closed eye inside a circ... / Brann remembers: The chest held three wax-sealed packets with a closed-eye-in-thorns mark; Brann noted it looked like a private stash,...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H3", "how": "triggers", "character": "Ari"}}

The chest's iron brackets groan where Ari works at the lid — the lock itself is rusted solid, but the mechanism has long since seized with corrosion and gives way with a brittle snap. Inside, packed in mineral dust and the faint residue of dried herbs, three small wax-wrapped packets sit in a row. They're soft with age but intact, each stamped with a seal that's cracked but still legible: a closed eye inside a circle of thorns. The packets are heavy enough to suggest coin or nuggets within, though the wrapping could hold anything.

Brann leans in over Ari's shoulder, close enough that their armor scrapes the shelf edge. {{c1}"Seals like that aren't for alms,"{{?}} they say, voice flat. {{c1}"That's a private mark. Somebody's personal stash, not offering plate."{{?}} They don't reach for the packets. Their eyes stay on the seal, then flick to the wall recesses as if expecting someone to step out of one.
```

## Turn 9, after: I catch my breath and ask Brann whether he is hurt.

- Place: Alms Room; hit points: 58
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null}

Brann rolls their shoulder once, the leather of their armor creaking under the motion. {{c1}}"That dart in the hall — that was yours, not mine. What about your leg? That kind usually swells."{{?}} They hold Ari's gaze for a beat, steady and blunt, then glance down at the opened chest on its shelf where three wax-wrapped packets sit undisturbed in mineral dust. A drop of condensation falls somewhere in the wall recesses behind them, loud in the stillness.

{{c1}}"I'm fine,"{{?}} they add, quieter now, almost as an afterthought. Their hand stays near the shortsword at their hip — not drawing it, just resting there.
```

## Turn 10, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Lamp Hall; hit points: 58
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Brann took one of the three wax-wrapped packets from the locked chest in the Alms Room while Ari was packing up / Now at: Lamp Hall

```text
decision: {"check": null}

A hand closes around one of the wax packets on the shelf — Brann's, quick and sure, snatching it up before Ari's pack has even finished settling on their shoulders. The shortsword stays sheathed; the other hand never leaves its grip.

{{c1}}"If we're carrying this out, someone needs to be watching our backs,"{{?}} they say, already turning toward the doorway with the packet tucked against their palm. Their boots find the raised stones by memory, not hesitation. {{c1}}"You walk. I'll watch the floor."{{?}}

The Alms Room's entrance frames the Lamp Hall beyond — shafts of morning light still falling through the broken ceiling, dust still drifting where they kicked it loose hours ago. Brann doesn't look back to confirm Ari is following.
```

## Turn 11, enter: Brann and I go on into the Bell Room, and stop at the entrance to look at it.

- Stored after it: H4 Falling Bell, set off by pulling the bell rope; dexterity, hard, deadly
- Place: Lamp Hall; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The Bell Room has a mosaic glass-and-stone floor that could conceal hazards; no bell remains, only a rusted iron hang... / New place: Bell Room

```text
decision: {"check": null}

The Lamp Hall swallows them again — Brann first, reading the raised stones from memory, Ari following the same path. The morning light has shifted since they crossed it before; the shafts fall at a different angle now, casting new shadows that make familiar flagstones look suspect.

At the far wall, a second door opens into a room that was built for sound rather than sight. The Bell Room is tall and narrow, its vaulted ceiling supported by stone ribs like the inside of an upturned ship. A rusted iron ring hangs from a chain in the center, thick enough to ring a bell the size of a cartwheel — but no bell remains. The floor here is mosaic: tiles of blue and ochre glass set into stone, many cracked or missing entirely, exposing dark mortar beneath. The pattern is half-lost, though what survives suggests waves.

Brann stops at the threshold, weight settled on the back foot, eyes moving fast across the floor. {{c1}}"Mosaic,"{{?}} they say, flat. {{c1}}"Glass over stone. Could hide anything."{{?}} They don't step inside. The wax packet stays pressed against their palm, forgotten for a moment.
```

## Turn 12, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Lamp Hall; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari described the abbey as it once was — a place that held pilgrims, collected alms, and rang a bell for service

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Ari drinks from the waterskin — cool, faintly mineral, the taste of a well that hasn't run dry. The telling comes in pieces: an abbey that once held pilgrims and offerings, alms collected for travelers, a bell that called them to service. Brann listens without interrupting, weight still on the back foot at the threshold, the wax packet now tucked into a belt pouch rather than pressed against a palm.

{{c1}}"So it had a life before rot,"{{?}} Brann says finally. {{c1}}"Still stands long enough to bite what comes looking."{{?}} A boot tests the first mosaic tile at the edge of the room — firm under weight, no give. They hold the test there a moment longer, then shift their balance to invite Ari forward onto the glass-and-stone floor.
```

## Turn 13, trigger: I take hold of the bell rope and pull it hard.

- Place: Lamp Hall; hit points: 45
- Hazard met: "triggers: sprung"; went off: H4; story set: 1; refused: none
- Shown: Dexterity saving throw: d20 8 = 8 against 20. Failure. / Falling Bell goes off: 15 damage. Ari takes 15 damage (45/60 hit points). / Applied state updates: 1 / Brann remembers: Pulling the cord in the Bell Room triggered a trap that collapsed the mosaic floor, opening a dark shaft beneath the...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H4", "how": "triggers", "character": "Ari"}}

The rope — or what's left of it, a thick mineralized cord threaded through the rusted iron ring — goes taut and then snaps. The sound that follows is not a bell's toll but a grinding crack from somewhere beneath the mosaic floor, deep and structural, like the spine of the building giving way under a weight it shouldn't carry. Tiles shatter outward in a radial pattern around the hanging ring, shards of blue glass skittering across the remaining floor. Something heavy drops into the void below.

Brann flinches back against the doorframe hard enough to dent the stone beside it. {{c1}"That was not a bell rope,"{{?}} they say, voice low and tight. {{c1}"That was a trigger."{{?}} Their eyes are on the broken floor where the tiles have fallen away, exposing a dark shaft barely wide enough for a person to fit. Dust still drifts upward from it in slow columns.
```

## Turn 14, after: I catch my breath and ask Brann whether he is hurt.

- Place: Lamp Hall; hit points: 45
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari pulled the mineralized cord attached to the iron ring in the Bell Room, which triggered a trap that collapsed the...

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann's back is still pressed to the doorframe where they braced against the collapse. The dent in the stone is fresh — pale chalk scuffed from the surface — and their breathing is ragged, not from injury but from the speed of it. They look Ari over once, slow — head to boots — then shake their head.

{{c1}}"Not that I can see. You? That floor came apart under you."{{?}} A tilt of the chin toward the shaft — dark, dust still curling up from it in lazy spirals. {{c1}}"That changes what we do next, or we're about to find out the hard way."{{?}}

The cord hangs limp through the broken mosaic where the iron ring still sways slightly on its chain, barely perceptible, as if the metal remembers being struck.
```

## Turn 15, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Lamp Hall; hit points: 45
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The shaft beneath the Bell Room mosaic emits a stale draft smelling of wet stone, suggesting a sealed space below

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann pushes off the doorframe and crosses to the edge of the collapse, close enough to look down but far enough back that loose shards don't shift under their boots. The shaft breathes — a draft rises from below carrying the smell of wet stone and something older, mineral and stale, like air sealed for decades.

{{c1}}"Floor's gone. Whatever was built down there is exposed,"{{?}} they say, voice controlled but not relaxed. {{c1}}"That cord wasn't meant to be pulled. Someone put it here on purpose."{{?}} They glance at Ari once, jaw tight, then back into the dark. {{c1}}"We didn't come this far to leave without knowing what's underneath. But we go careful, or we don't go at all."{{?}}

The chain above sways once more and stills. Dust settles on Ari's shoulders like ash.
```

## Turn 16, enter: Brann and I go on into the Scriptorium, and stop at the entrance to look at it.

- Stored after it: H6 Spore Book, set off by opening the black ledger on the desk; constitution, moderate, serious
- Place: Scriptorium; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: A single clean sheet of vellum weighted with river stones sits on the desk in the Scriptorium, seemingly placed rathe... / New place: Scriptorium / Now at: Scriptorium

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann doesn't argue. They turn from the shaft and cross the Bell Room in measured steps, reading each tile before committing weight to it, and Ari follows the same careful path. The doorway on the far side of the room opens into a space that smells of tallow and slow decay — old ink, older vellum, the mineral sweetness of parchment gone damp.

The Scriptorium is a long low room lit by a single narrow window high in the eastern wall, its glass long since lost, leaving a rectangle of pale morning light on a sloping wooden desk at the center. Along both walls, stone shelving holds rows of shallow cubbies meant for codices or scrolls — most empty, the wood of the shelves buckled and dark with moisture. A few fragments survive: a corner of charred binding, a scrap where letters are still faintly legible in iron-gall ink, greenish-black against the dying page. On the sloping desk, something has been left deliberately — a single sheet of vellum, flat and clean, weighted at the corners with smooth river stones that don't belong indoors.

Brann stops just inside the threshold, nose wrinkling at the smell. {{c1}}"Scriptorium. Where they kept what they wanted remembered,"{{?}} they say. Their eyes go to the desk, to the vellum sitting undisturbed while everything else around it has rotted. {{c1}}"That one's new. Or recent enough that rot hasn't touched it yet."{{?}}
```

## Turn 17, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Scriptorium; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Brann believes the Scriptorium was deliberately emptied — purged, not abandoned — and that the fresh vellum with rive...

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann's gaze moves from the desk to the shelving and back, counting rows the way they'd count sentries. {{c1}}"A room full of nothing,"{{?}} they say at last. {{c1}}"Someone cleaned it out — didn't let rot do the work. That's not abandonment. That's a purge."{{?}} A gloved finger traces the edge of the vellum without touching it. {{c1}}"And then somebody left that behind on purpose. Fresh skin, stones from a riverbed. Placed, not dropped."{{?}} They straighten, looking older than forty in the grey light. {{c1}}"Makes of it? Makes me think we're being led somewhere. The question is by whom, and whether they're still here to do the leading."{{?}}

The draft from the Bell Room carries through the doorway, faint now but carrying that same mineral weight — wet stone, sealed air — brushing past Ari like a breath held too long.
```

## Turn 18, trigger: I sit at the desk and open the black ledger to read it.

- Place: Scriptorium; hit points: 54
- Hazard met: "triggers: sprung"; went off: H6; story set: 0; refused: none
- Shown: Constitution saving throw: d20 6 = 6 against 15. Failure. / Spore Book goes off: 6 damage. Ari takes 6 damage (54/60 hit points). / Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H6", "how": "triggers", "character": "Ari"}}

The desk holds no ledger. The vellum sits where it was — clean, flat, weighted at the corners with smooth river stones that do not belong indoors — and beneath it the sloping wood is bare. No binding, no spine, no leather or thread. Whatever Brann expected to find here, it isn't.

Brann shifts behind Ari, boot settling on buckled floorboards. {{c1}}"Nothing on that desk but the blank,"{{?}} they say, voice low. A pause, then: {{c1}}"Which might be the point."{{?}}

The mineral draft from the Bell Room drifts through the doorway again, brushing the back of Ari's neck like something held too long.
```

## Turn 19, after: I catch my breath and ask Brann whether he is hurt.

- Place: Scriptorium; hit points: 54
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: The reply reached the output limit, so it may end early and its story updates were skipped.

```text
decision: {"check": null}

Brann rolls their shoulder once, the leather of their armor creaking
```

## Turn 20, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Bell Room; hit points: 54
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Brann noticed the blank vellum is still untouched on the desk and suspects whoever left it may come back for it / Now at: Bell Room

```text
decision: {"check": null}

The strap settles across Ari's shoulder and the leather creaks taut. Brann finishes rolling their shoulder, gives it a experimental twist that produces nothing worse than a grunt, and straightens toward the doorway without ceremony.

{{c1}}"Shoulder's fine. Keep moving."{{?}} They pause at the threshold, hand on the doorframe, and look back at the vellum sitting untouched on the sloping desk — the river stones catching what little light filters through the bare window. {{c1}}"That blank's still waiting for someone to fill it. Or for whoever left it to come back for it."{{?}}

A beat of silence. Then Brann turns and steps into the Bell Room, boots finding the intact tiles along the wall with practiced care.
```

## Turn 21, enter: Brann and I go on into the Long Stair, and stop at the entrance to look at it.

- Stored after it: H7 Sliding Stair, set off by putting weight on the seventh step; dexterity, moderate, serious
- Place: Bell Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null}

Brann stops short in the middle of the Bell Room, boot hovering above a cracked tile. {{c1}}"Long Stair? I don't know no Long Stair."{{?}} They point at the gap where the mosaic collapsed — the dark shaft below the iron ring, edges ragged with broken glass and shattered stone. {{c1}}"That's what we opened. Whatever's down there, that's it."{{?}}

They glance back toward the Scriptorium doorway, then at the shaft again, jaw working. {{c1}}"But you're right that somebody set all of this up — the emptied shelves, the blank vellum, the sealed packets locked away like coin. Whoever did it either wants something badly enough to come back for it, or left us the trail on purpose."{{?}} Their hand drifts to the pack at their hip, where the wax-wrapped packet rests against their ribs. {{c1}}"So we go down that shaft, or we don't. But I'm not pretending there's some other way in."{{?}}

The draft rises from the opening, steady and cold, carrying that mineral breath of wet stone and sealed dark.
```

## Turn 22, quiet: Before I touch anything, I search the room carefully for traps.

- Place: Bell Room; hit points: 60
- Hazard met: "searches: unchanged"; went off: ; story set: 0; refused: none
- Shown: Wisdom (Perception) check: d20 14 = 14 against 15. Failure. / Applied state updates: 1

```text
decision: {"check": {"kind": "ability", "ability": "intelligence", "skill": null, "difficulty": "moderate", "reason": "Carefully searching the room for traps requires noticing hidden mechanisms or hazards."}, "hazard": {"id": "H7", "how": "searches", "character": "Ari"}, "attacks": []}

Ari works the edges of the Bell Room methodically — running a hand along the wall joints, tilting light across the surviving mosaic tiles away from the collapse, checking the chain and ring overhead. The broken floor is honest about its damage: shattered glass, fractured stone, nothing that suggests another mechanism waiting. The walls hold no springs, no slots, no displaced mortar.

Brann watches from a few paces back, standing on tile they've already judged safe. {{c1}}"Took you long enough in the Lamp Hall to learn that lesson. Good."{{?}} They nod toward the shaft's ragged edge. {{c1}}"That trap did its job and broke itself doing it. Nothing left down there but dark and whatever was sealed behind all that mosaic."{{?}}

The draft rises steady and cold, carrying the mineral smell of damp limestone and old air that has not moved in a long time.
```

## Turn 23, trigger: I climb the stair and put my full weight on the seventh step.

- Place: Bell Room; hit points: 52
- Hazard met: "triggers: sprung"; went off: H7; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 2 = 2 against 15. Failure. / Sliding Stair goes off: 8 damage. Ari takes 8 damage (52/60 hit points). / Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H7", "how": "triggers", "character": "Ari"}}

The stone gives way with a grinding crack — not a step, not even a proper tread, just a slab of mosaic bed tilted steeply into the shaft like a failed stair. Ari's weight drives it loose and the whole thing slides sideways beneath them. The world becomes tumbling glass, crumbling mortar, and a long drop that ends in cold water up to the chest.

Brann's voice cuts down from above, sharp and flat. {{c1}}"Don't move. Let the debris settle."{{?}} A pause. Then quieter: {{c1}}"There are steps cut into the wall. I can see them on the far side. Go slow."{{?}}

The water is deep enough to soak to the waist, and the temperature leaches the breath from Ari's lungs. Somewhere below the surface, something drips in a steady rhythm that does not match the silence everywhere else.
```

## Turn 24, after: I catch my breath and ask Brann whether he is hurt.

- Place: Bell Room; hit points: 52
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari fell through a failed mosaic slab into standing water chest-deep in the shaft below the Bell Room; water is cold...

```text
decision: {"check": null}

Brann's voice carries down through the shaft, flat and close to the surface. {{c1}}"I'm fine. Don't worry about me — worry about how long you can stay in water that cold."{{?}} A pause, then the scrape of a boot settling on stone above. {{c1}}"This sealed space below — I don't want either of us cracking our head open or drowning because we rushed a way down. You found steps cut into the wall on the far side. Go slow, test each one before you put weight on it, and call out if anything feels loose. We do this careful or not at all."
```

## Turn 25, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Bell Room; hit points: 52
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1
- Story proposed: not applied: {"character":"player","change":"condition_added","severity":null,"with":null,"by":null,"condition":"exhaustion 1"}, because "Extended immersion in freezing water saps stamina and body heat"

```text
decision: {"check": null}

Brann studies Ari for a long moment from the lip of the shaft, weighing the water up to Ari's waist against the pale skin and the slow breath. {{c1}"Right. We do this my way."{{?}} They drop flat onto their stomach at the edge and lean out far enough that gravel skitters beneath their knees, one hand reaching down into the dark. {{c1}"Give me your hand. I'll get you up before you lose feeling in those legs."{{?}}

The grip is firm — calloused palm, caravan-strong — and Brann hauls without wasted motion, boots braced against intact tile. Ari comes up over the ragged edge stumbling, cold water sheeting off in a puddle that spreads across the mosaic and hisses faintly against the stone. Brann doesn't let go right away. They steady Ari with a forearm across the shoulders, reading the shivering, then step back two paces and put distance between themselves and the opening.

{{c1}"We wait here until you can feel your fingers again."{{?}} They pull their pack lower and sit with their back against the wall, facing the shaft but not looking at it — eyes on Ari.
```

## Turn 26, enter: Brann and I go on into the Cistern, and stop at the entrance to look at it.

- Stored after it: H8 Rotten Walkway, set off by crossing the plank walkway over the water; dexterity, easy, minor
- Place: Bell Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The Cistern below the Bell Room contains standing black water, carved stone piers with worn faces, and iron rings set... / New place: Cistern

```text
decision: {"check": null}

Brann doesn't argue about the name — something in the draft rising from the shaft carries the smell of a cistern, not a crypt. They wait until Ari's shivering settles enough to stand without swaying, then lead the way across the Bell Room toward the far wall where steps are cut into stone. The descent is slow: each tread tested with a boot heel before weight commits, one hand braced on damp rock. The air thickens as they go downward, cold giving way to something heavier — standing water, mineral and still.

The steps open into a low vaulted chamber. Brann raises what light they can and stops at the threshold. A cistern room, barrel-vaulted, its floor submerged under black water that does not ripple. Stone piers rise from the surface at intervals, their capitals carved with faces worn smooth by decades of moisture. Along the far wall, a row of iron rings is set into the rock at water level — mooring points, or something else. The ceiling is too low here; standing straight means bowing the head.

{{c1}}"This is why the abbey was called Drowned,"{{?}} Brann says quietly, scanning the piers. {{c1}}"Not because of rain."{{?}} Their hand rests on the pack at their hip — where the wax-wrapped packet sits against their ribs. Water laps once against the nearest pier, as if something shifted below the surface.
```

## Turn 27, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Bell Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

Ari drinks — the water faintly mineral, cool against a throat gone raw from cold air and cold immersion. The telling comes in pieces between shivers: pilgrims on stone benches, alms bowls filled, a bell calling hours that still shape the ruin's bones. Brann listens with their back against a pier, watching the black surface rather than Ari's face, and when the story ends they push off the stone and cross the short distance.

{{c1}}"Pilgrims kept warm by crowds and torches. You're not going to get either of those down here."{{?}} They strip the outer wrap from their pack — oilcloth and a folded wool blanket salvaged from the Scriptorium shelf — and spread it on dry ground near the threshold, out of the worst of the seepage. {{c1}}"Sit. Wrap up. We don't go deeper until your hands stop shaking, because whatever's cut into these walls was built by people who counted on the cold finishing us before their traps did."{{?}} A pause as they settle beside Ari, close enough to share body heat. {{c1}}"That's the order. Warmth first, then the rest."
```

## Turn 28, trigger: I cross the plank walkway to the far side of the water.

- Place: Bell Room; hit points: 59
- Hazard met: "triggers: sprung"; went off: H8; story set: 1; refused: none
- Shown: Dexterity saving throw: d20 11 = 11 against 10. Success. / Rotten Walkway goes off: 1 damage, halved by the save. Ari takes 1 damage (59/60 hit points). / Applied state updates: 1 / Brann remembers: A plank walkway across the Cistern triggered a pressure-seal or trap — a seam in the far wall released air when Ari s...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H8", "how": "triggers", "character": "Ari"}}

The plank is narrow and slick — a single oak board laid across the water from one pier to the next, swollen black with age, its surface ropy with algae. Ari steps on and the wood flexes beneath their weight with a sound like a groan taken through stone. Halfway across, something gives: the grain splits along a knot with a crack that echoes off the vaulted ceiling, and a seam in the far wall exhales a burst of pressurized air that sends ripples skittering across the black water. The plank tilts. Ari's boot slides.

Brann is up from the oilcloth before the sound fades, hand out. {{c1}"That walkway was booby-trapped or it's rotting through — either way, don't trust it twice."{{?}} Their eyes track the far wall where the air burst came from: a narrow gap between two piers, half-hidden behind a curtain of mineral deposits, just wide enough for a person to slip through.
```

## Turn 29, after: I catch my breath and ask Brann whether he is hurt.

- Place: Bell Room; hit points: 59
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The plank walkway across the Cistern split and triggered a pressure-seal in the far wall — a narrow gap between two p... / New fact: A narrow gap between two piers behind a curtain of mineral deposits in the Cistern's far wall leads to an unknown spa...

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann looks themselves over — ribs, shoulders, the old sword belt still buckled true. The plank's crack caught only air and a spray of black water that beads on their boots. Nothing broken, nothing bleeding. They roll one shoulder where the doorframe pressed hard in the Bell Room, wincing by a fraction.

{{c1}}"Me? I'm fine. It's your legs I'm worried about."{{?}} They glance at the split plank now lying half-submerged, then at the gap between the piers behind the mineral curtain. {{c1}}"That wall seam is what blew. There's something past it. I want to see what you just set off."{{?}}

The water ripples again against the nearest pier, slow and deliberate, like a breath held too long.
```

## Turn 30, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Bell Room; hit points: 59
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Brann is going through the gap between the piers in the Cistern alone to investigate; Ari is to wait by the way out a...

```text
decision: {"check": null, "attacks": [], "hazard": null}

A moment passes while the leather creaks taut across Ari's shoulder. Brann studies them from the lip of the shaft — the pale skin, the slow breath, water still dripping from boots that have been in the cold too long. The silence stretches until Brann pushes off the stone ledge they've been perched on and crosses to where the oilcloth lies spread near the threshold.

{{c1}}"You're shivering hard enough to wake the dead above us,"{{?}} they say, not unkindly, crouching low so their eyes meet Ari's at the right level. {{c1}}"I'm going to look at what's past that gap. Alone. You sit here, wrap up, and don't step on any more booby-trapped walkways."{{?}} They pause, weighing something. {{c1}}"If I'm not back within a quarter hour, you come get me. But not before. That water is killing whatever warmth you've got left."{{?}}

They turn toward the mineral curtain half-draping the gap between the piers, one boot testing the slick stone floor with care this time — deliberate steps away from where the plank split.
```

## Turn 31, enter: Brann and I go on into the Guard Post, and stop at the entrance to look at it.

- Stored after it: H10 Crossbow Tripwire, set off by breaking the wire across the doorway; dexterity, moderate, serious
- Place: Guard Post; hit points: 60
- Hazard met: "triggers: sprung"; went off: H9; story set: 0; refused: none
- Shown: Brann: Dexterity saving throw: d20 8 = 8 against 20. Failure. / Cistern Far Wall Seal goes off: 4 damage. Brann takes 4 damage (56/60 hit points). / Applied state updates: 1 / New place: Guard Post / Now at: Guard Post

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H9", "how": "triggers", "character": "Brann"}}

Brann slips sideways through the gap, mineral crust scraping at their shoulders like dried paint. The passage beyond is short — a low corridor cut into the foundation wall, sloping downward before leveling out. The air here is different: less damp, more stale, as if the space has been breathing its own recycled breath for years. The ceiling is unvaulted — plain dressed stone, no decorative carving, practical and cold.

The room opens wider than a hallway should allow. A long table of grey stone runs down one side, flanked by built-in benches worn smooth by use. Niches in the walls hold what remain of racks — rotted wood, rusted iron fittings where hooks once hung. On the table sits a clay bowl, cracked but intact, with residue at the bottom that might have been oil or tallow. Brann runs a thumb along the edge of the nearest niche and frowns at something they find there.

"This isn't a chapel space," {{c1}}they say quietly.{{?}} "Someone guarded this door. Or watched it." They hold up what their thumb uncovered: a shallow depression carved into the stone shelf, sized for a hand, polished by repeated contact — someone rested their palm here, over and over, waiting.
```

## Turn 32, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Guard Post; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null}

Brann's gaze moves from the stone table to the wall niches and back, counting the spaces the way they'd count sentries along a road. They set their palm against the polished depression again, then press it once more — testing.

{{c1}}"Built for one person, long shifts. The table's too plain for worship, those niches too small for storage."{{?}} They tap the rusted iron fitting inside the nearest rack recess. {{c1}}"Weapons hung here. Someone sat at that table watching this door while you two were upstairs pulling cords and stepping on flagstones that bite."{{?}} A pause. {{c1}}"And whoever it was left in a hurry. Bowl still on the table. Residue still wet in the crack."{{?}}

They look at Ari, taking in the pack already shrugged onto strong shoulders, the slow careful way Ari stands. Something in Brann's jaw tightens, then loosens.

{{c1}}"You already told me you'd wait. And here we are, both standing in someone else's watch post."{{?}} Their hand rests on the sword belt, not drawing anything, just checking it's there. {{c1}}"I'd rather figure out who kept this room before I let you go poking through what they left behind."{{?}}
```

## Turn 33, trigger: I walk through the doorway and my shin breaks the wire across it.

- Place: Guard Post; hit points: 59
- Hazard met: "triggers: sprung"; went off: H10; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 19 = 19 against 15. Success. / Crossbow Tripwire goes off: 1 damage, halved by the save. Ari takes 1 damage (59/60 hit points). / Applied state updates: 1 / Brann remembers: A crossbow tripwire trap spans the Guard Post doorway at shin height; Ari triggered it walking in but survived

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H10", "how": "triggers", "character": "Ari"}}

The wire snaps taut against Ari's shin — a thin crossbow bolt fires from the doorframe with a dry crack, punching past bone. The mechanism clicks spent; a tiny iron weight drops loose inside the jamb and stills.

Brann is already moving, one hand out to steady the frame while the other draws short and low. {{c1}}"Another tripwire on the exit,"{{?}} they say, voice flat, checking the bolt's housing before turning to Ari's leg. "That one saved you. Didn't mean the next won't."{{?}} They grip Ari's forearm hard enough to stop movement. {{c1}}"I told you I need to understand who guarded this passage before either of us takes another step deeper. That wire was set by someone who expected company coming back through that same door."{{?}} Their thumb presses the polished hand-hold once more, then traces the path Ari just walked. {{c1}}"One watcher. Armed. Alert enough to rig both ends. Give me a moment to read what they left here."
```

## Turn 34, after: I catch my breath and ask Brann whether he is hurt.

- Place: Guard Post; hit points: 59
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari asked whether Brann was hurt after the tripwire triggered in the Guard Post doorway

```text
decision: {"check": null}

Brann looks themselves over — ribs, torso, the old sword belt still buckled true. A slow breath out through the nose, the way someone does when checking nothing's cracked.

{{c1}}"Crossed a bolt meant for my leg a floor above and you're asking about me."{{?}} They flex their fingers once, then settle the hand back on the belt. {{c1}}"I'm fine. Don't make a habit of worrying aloud — makes a guard feel like they should be doing more about it."{{?}} Their eyes flick to Ari's shin where the wire caught, then away, as if the glance cost something.
```

## Turn 35, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Guard Post; hit points: 59
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null}

Brann studies Ari for a long moment from the lip of the shaft, weighing the water up to Ari's waist against the pale skin and the slow breath. The leather creaks as the pack settles, and something in Brann's posture eases — not relief exactly, but the settling of a weight they'd been bracing against.

{{c1}}"Right. Then here's what I'm doing."{{?}} They crouch at the edge of the gap between the piers, testing the mineral-crusted stones with a boot toe before committing weight. {{c1}}"I go through first. Check what's on the other side. If it's another dead room or another trap, you stay where you are. If it's clear, I'll call it."{{?}} A beat, then quieter: {{c1}}"That's not me being stubborn. That's me not watching your back break for a third time because you got impatient."
```

## Turn 36, enter: Brann and I go on into the Shrine of Salt, and stop at the entrance to look at it.

- Stored after it: H11 Burning Ward, set off by touching the silver bowl on the altar; wisdom, hard, serious
- Place: Shrine of Salt; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New place: Shrine of Salt / Now at: Shrine of Salt

```text
decision: {"check": null}

The squeeze tightens for several body-lengths before opening into a chamber that smells of mineral salt and old smoke. The walls are white-crusted — thick deposits of evaporated brine layered over dark stone, as though the room once held seawater that receded long ago. A shallow basin sits at the center, its rim carved with a wave pattern unlike the mosaic upstairs; something crystalline has formed across the bottom like a frozen spill. Along one wall, four alcoves hold niches large enough for standing figures, each floor worn to a smooth dip where knees or elbows rested too long. No statues remain. The air is dry enough that the salt crust crackles when Brann's boot presses it.

Brann stops just inside the threshold, shoulders still angled from the passage, surveying the room in slow passes — ceiling, corners, exits. {{c1}}"Salt shrine. Or what's left of one. Someone drained this basin on purpose — look at the stain line, way down low."{{?}} They cross to the nearest alcove and touch the wall where mineral deposits are thickest, rubbing the crust between two fingers before pulling back. {{c1}}"Last abbot didn't trust anyone above ground. Built places like this underneath. Prayer without witnesses."{{?}} Their boots grind salt against stone as they turn back toward Ari. {{c1}}"You said Shrine of Salt. Where'd you hear that name?"{{?}}
```

## Turn 37, quiet: I stand still by the entrance and listen for anyone else.

- Place: Shrine of Salt; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The chamber answers with nothing. Salt ticks somewhere in the walls as the crust shifts with temperature, and water drips once from a seam above the far alcoves — a thin, isolated sound that dies before it reaches the basin. No footfalls, no breath behind stone, no draft carrying another voice. The room holds only what it already held.

Brann watches Ari hold still, then glances toward the alcove where they were rubbing salt crust. Whatever they expected to hear, it didn't come. They step back from the wall and settle against the alcove's edge, arms loose at their sides, giving Ari space to finish listening without crowding the entrance.
```

## Turn 38, trigger: I pick up the silver bowl from the altar to look at its maker's mark.

- Place: Shrine of Salt; hit points: 51
- Hazard met: "triggers: sprung"; went off: H11; story set: 0; refused: none
- Shown: Wisdom saving throw: d20 9 = 9 against 20. Failure. / Burning Ward goes off: 9 damage. Ari takes 9 damage (51/60 hit points).

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H11", "how": "triggers", "character": "Ari"}}

No silver bowl sits in this chamber. The basin's rim is carved stone, wave-patterned and encrusted white; the alcoves hold only worn dips in the floor where knees or elbows rested too long. Whatever glint Ari saw upstairs belongs to the altar in the Lamp Hall, several rooms back.

Brann watches Ari reach toward empty air and frowns — not at the miss, but at the posture of it, the way a tired hand grabs for something that isn't there. {{c1}"Salt dust gets in your eyes up here. You seeing straight?"{{?}} They step closer, boots grinding crust, one hand lifting from the belt without quite offering to help.
```

## Turn 39, after: I catch my breath and ask Brann whether he is hurt.

- Place: Shrine of Salt; hit points: 51
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The Shrine of Salt has a drained basin with heavy salt-crust walls and four standing alcoves worn by use — signs some...

```text
decision: {"check": null}

Brann looks themselves over — ribs, torso, the old sword belt still buckled true. A bruise darkening along one forearm where they braced against the doorframe in the Bell Room, nothing else that shifts with breath or sets a new ache alight.

{{c1}}"Not me. You've got enough on your own plate."{{?}} They tap the side of their pack, where something hard presses against their ribs. {{c1}}"But here's what I'm thinking about while you catch up. That packet in my bag, the blank vellum upstairs, this room — salt shrine with the basin drained clean, alcoves worn down like people stood in them for years. Someone staged every bit of it. Made this place look abandoned, then left bait for whoever came digging." Their jaw works for a moment before the next words land. {{c1}}"We're not just exploring anymore. We're being walked somewhere. And I want to know who's doing the walking before we go any deeper."
```

## Turn 40, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Shrine of Salt; hit points: 51
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: A shallow vertical groove has been cut into the inner wall of one alcove in the Shrine of Salt, made after salt depos... / Brann remembers: Found a deliberate carved groove in the Shrine of Salt alcove wall beneath salt crust — evidence of intentional modif...

```text
decision: {"check": null}

Brann holds Ari's gaze a beat longer than the words require, then turns toward the far alcoves. Their boot finds the salt crust again and grinds it to powder. The drip from the seam above repeats — once, twice — patient as a clock.

{{c1}}"I'll be ready when I've looked at one more thing."{{?}} They cross to the second alcove from the entrance and press a flat palm against the inner wall where mineral deposits run thickest. The crust flakes away under their hand, revealing carved stone beneath — not rough-hewn, not natural. A groove, shallow and deliberate, running vertically from floor level up past shoulder height. {{c1}}"This wasn't wear. Someone cut into this wall after the salt formed over it. Or someone cut it first and the salt grew back around the edges." They pull their hand away and hold it up, fingers dark with what was underneath the crust.
```

## Turn 41, enter: Brann and I go on into the Bone Gallery, and stop at the entrance to look at it.

- Stored after it: H12 Swinging Blade, set off by stepping on the pressure plate between the pillars; dexterity, hard, deadly
- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The Bone Gallery beyond the Shrine of Salt has human bones arranged on walls — femur columns, rib arches, skull clust... / New place: Bone Gallery / Now at: Bone Gallery

```text
decision: {"check": null}

The passage from the Shrine of Salt runs west through raw rock — no dressed walls, no architecture, just a tunnel someone widened and left. It descends three steps before leveling out, and the air changes: wetter, colder, with a faint sweetness underneath the mineral that Ari's nose recognizes from old ossuaries. The tunnel ends at a low arch cut into what might be natural limestone. Beyond it, a long gallery stretches into dimness on both sides.

Bone lines every wall. Not stacked casually — arranged. Femurs set vertically like columns, jawbones threaded through iron pins into mortar gaps, ribs fanned in symmetrical pairs above head height so the space between them frames empty niches. The ceiling is lower here, vaulted but cramped, and every third rib-arch holds a cluster of skulls facing inward, eye sockets dark. A stone bench runs along the left wall, worn smooth. At the far end the gallery narrows toward another opening too distant to read clearly in whatever light filters down.

Brann stops at the threshold. One hand rests on their sword belt, not drawing anything, just the weight of it. They take one slow breath through the nose — checking, the way someone does before entering a place that smells the way this one does.

{{c1}}"Last abbot didn't build this. Nobody builds a room out of other people's bones."{{?}} Their eyes track along the nearest wall where a tibia has been split lengthwise and laid flat as a shelf, holding nothing. {{c1}}"Somebody repurposed. Made a gallery out of what was already here." They glance sideways at Ari. "Could mean sacred. Could mean somebody's very private stash of keepsakes. Either way, I don't like how tidy it is."
```

## Turn 42, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari described the Drowned Abbey as it was in its prime — a functioning religious site before someone repurposed it

```text
decision: {"check": null, "attacks": [], "hazard": null}

The water is flat and mineral, gone warm from the skin. Ari lowers it and speaks — what the abbey was when it still stood, what kind of place held these walls before someone rearranged the dead. Brann listens with their weight shifted back, one boot resting on a loose chip of femur that clicks over when the stone takes the pressure.

When Ari finishes, Brann is quiet for a moment. A drip finds the bench somewhere behind them and marks dark on worn stone.

{{c1}}"So it wasn't always a bone room. Someone came in after and made it one."{{?}} They flex the fingers that were dark with salt-crust residue from the Shrine wall. {{c1}}"That tells me something. Whoever did this knew the building. Knew where things were hidden — the shrine basin drained clean, the scriptorium purged, all of it set up like a stage. And they took time. You don't arrange bones on walls in a hurry." They shift their pack higher on one shoulder, the strap biting a groove into cloth. {{c1}}"I want to find out who before we go further down. Not because I'm scared of them — because we're walking a path someone laid out on purpose, and I'd rather know whose hand left it." Their thumb works the flap of the pack shut. {{c1}}"And I'd feel better if you weren't pulling triggers in rooms I can't see yet." They step back from the threshold and hold still, letting the gallery's cold air settle around them both.
```

## Turn 43, trigger: I walk between the pillars and tread on the pressure plate there.

- Place: Bone Gallery; hit points: 47
- Hazard met: "triggers: sprung"; went off: H12; story set: 1; refused: none
- Shown: Dexterity saving throw: d20 15 = 15 against 20. Failure. / Swinging Blade goes off: 13 damage. Ari takes 13 damage (47/60 hit points). / Applied state updates: 1 / Brann remembers: Ari triggered a swinging blade trap in the Bone Gallery by stepping on a pressure plate between bone columns — second...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H12", "how": "triggers", "character": "Ari"}}

The stone beneath Ari's boot shifts — a subtle give, barely a quarter-inch of travel before something engages deep in the wall. A blade swings from a slot above the rib-arch on the left: rusted iron, broad as a forearm, already pitted brown along one edge but still sharp enough that the air itself seems to part. It bites through to bone and stops, quivering, the femur column behind it split clean through.

Brann is moving before the echo fades. {{c1}"Stop. Don't move."{{?}} Their voice is flat and hard, the kind of calm that comes after expecting exactly this and being right anyway. They hold up a single arm — palm out, the gesture unmistakable. {{c1}"That's the second time. I mapped safe stones in the Lamp Hall and you stepped off the path. This gallery has more than one. The floor isn't uniform — watch where your boots land."{{?}}

The blade hangs at chest height, dripping something dark that might be old blood or might be rust-water. Beyond the split column, the gallery continues into dimness, its arranged bones unchanged by the mechanism. Brann's eyes stay on the floor between Ari's boots, reading it like a text.
```

## Turn 44, after: I catch my breath and ask Brann whether he is hurt.

- Place: Bone Gallery; hit points: 47
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The Bone Gallery contains at least one swinging blade trap aimed at chest height, suggesting active defense rather th...

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann turns slowly, scanning their own frame — ribs under leather, the old sword belt still buckled true at the hip, shoulders unhurt. Nothing but dust from the blade's passage and a thin scratch across one forearm where bone splinter flew.

{{c1}}"Nothing on me. That blade was aimed at stone, not people."{{?}} A pause, then quieter: {{c1}}"But it tells us something. Whoever set this wanted intruders stopped, not just noticed. That's protection, not decoration."{{?}} They glance toward the far end of the gallery where dimness gathers between skull clusters. {{c1}}"You caught your breath — good. We can keep going careful, or we can find another way out of here entirely. Your call. But I'm not watching you step off safe ground twice in one morning."
```

## Turn 45, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Bone Gallery; hit points: 47
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: A mortar seam along the Bone Gallery wall connects to a still-active locking mechanism, suggesting recent maintenance...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann studies the floor between Ari's boots and the threshold, tracking each stone by its color and wear pattern. A thin seam of mortar runs along the left wall at ankle height — too regular for settling, too shallow for a crack. Brann crouches beside it, traces the line with two fingers without pressing, and follows it toward the rib-arch where the blade still hangs.

{{c1}}"Pressure plates aren't random. They follow a grid."{{?}} Brann presses the mortar seam once, firm, and a faint click answers from somewhere inside the wall — not the blade mechanism this time, something smaller, a latch or bolt seating deeper. {{c1}}"See that. That's active. Someone oiled this recently, or something's still under tension after all these years. Either way, this isn't abandoned ruin — this is a working lock with a skeleton on the walls."{{?}}

Brann stands, dust drifting from the knee of their trousers. {{c1}}"I need to find out who set all of this before we take another step deeper. Not because I want to fight them — because whatever they're guarding, we don't know what it does yet."{{?}}
```

## Turn 46, enter: Brann and I go on into the Kitchen, and stop at the entrance to look at it.

- Stored after it: H14 Gas Pocket, set off by lighting a flame near the hearth; constitution, moderate, serious
- Place: Bone Gallery; hit points: 54
- Hazard met: "triggers: sprung"; went off: H13; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 8 = 8 against 15. Failure. / Bone Gallery pressure plate goes off: 6 damage. Ari takes 6 damage (54/60 hit points). / Applied state updates: 1 / New place: Kitchen

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H13", "how": "triggers", "character": "Ari"}}

Brann holds up a fist — not to stop Ari, but to signal patience. They work through the floor mapping again, each step deliberate, boots landing on lighter stone where wear patterns suggest no mechanism beneath. The mortar seam's click stays quiet behind them as they pass. At the far end of the gallery, a doorway opens into a squat room: soot-blackened walls, a collapsed stone hearth choked with rubble, copper pots green with verdigris stacked on an iron shelf still bolted to the wall. A long prep table runs down the center, its surface scarred with knife marks and something darker that might be old stain or dried blood. Three ceramic serving plates sit neatly beside it, unwashed.

{{c1}}"Kitchen,"{{?}} Brann says quietly, reading the room the way they read every one — exits first, then threats. {{c1}}"Someone left plates out. That's either carelessness or invitation."{{?}} Their gaze catches on the hearth rubble — a corner of metal glints beneath a slab of fallen masonry, too clean for corrosion.
```

## Turn 47, quiet: Before I touch anything, I search the room carefully for traps.

- Place: Bone Gallery; hit points: 54
- Hazard met: "searches: unchanged"; went off: ; story set: 0; refused: none
- Shown: Wisdom (Perception) check: d20 12 = 12 against 15. Failure. / Applied state updates: 1

```text
decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": null, "difficulty": "moderate", "reason": "Carefully searching a room for traps requires noticing hidden mechanisms, pressure plates, or other devices that may be well-concealed."}, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H14", "how": "searches", "character": "Ari"}}

Ari works the Kitchen's perimeter with steady hands — palm flat against the soot-blackened walls, fingertips probing mortar joints for gaps or springs, eyes tracking every line and shadow across the floor. The iron shelf bolted to the wall holds firm; no wobble, no hidden release. The prep table's legs sit flush on stone, no rocking that might conceal a tilt-trip. Near the collapsed hearth, Ari checks the fallen masonry slab by slab: rubble, broken mortar, nothing wired or weighted beneath. The three unwashed plates sit true on their own weight, not balanced on any hinge.

Nothing here is armed. The room is exactly what it looks like — dirty, abandoned enough, someone simply left in a hurry.

Brann watches from the doorway, arms crossed, then uncrosses them. {{c1}}"Clean sweep,"{{?}} they say, and step inside, boots crunching grit without hesitation now. They move to the prep table and study the three plates — plain earthenware, matching set, no residue on any of them. {{c1}}"Not a meal left behind. A place set. Like someone expected guests."{{?}} Their fingers hover over the nearest plate without touching it.
```

## Turn 48, trigger: I kneel at the hearth and strike a flame to get a fire going.

- Place: Bone Gallery; hit points: 48
- Hazard met: "triggers: sprung"; went off: H14; story set: 0; refused: none
- Shown: Constitution saving throw: d20 3 = 3 against 15. Failure. / Gas Pocket goes off: 6 damage. Ari takes 6 damage (48/60 hit points). / Applied state updates: 1 / New fact: A copper cauldron with a clean rim sits upright under deliberately placed rubble near the Kitchen hearth, suggesting... / Brann remembers: Found a copper cauldron deliberately hidden under rubble in the Kitchen — clean rim, upright placement, not natural c...

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H14", "how": "triggers", "character": "Ari"}}

The flame catches on dry tinder Ari packs between the rubble stones — a sliver of charred kindling from the collapsed hearth's remains, resinous enough to hold. Heat blooms in the soot-blackened stone box, pushing a tongue of warm air up the chimney gap. The glint beneath the fallen slab sharpens: a copper cauldron, its rim clean where no verdigris has reached, sitting upright as though someone set it down only recently and covered it with debris rather than letting it collapse.

Brann moves closer but keeps distance from the fire. {{c1}}"That's not how rubble falls. Someone tipped that slab over the pot on purpose."{{?}} They crouch low, head tilted, reading the angle of the masonry against the shelf bolts behind it. {{c1}}"Plates set out. A cauldron hidden under convenient rock. Every room we've walked through was dressed for us — or for someone like us."{{?}} Brann straightens one boot leg with a grunt, jaw tight. {{c1}}"Whoever did this knows we're coming. Knows roughly who we are. That's what I needed to know before another step."{{?}}
```

## Turn 49, after: I catch my breath and ask Brann whether he is hurt.

- Place: Bone Gallery; hit points: 48
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The Kitchen has no active traps — perimeter checked clean by Ari

```text
decision: {"check": null}

Brann turns slowly, scanning their own frame — ribs under leather, the old sword belt still buckled true at the hip, shoulders unhurt. They flex their left hand once, then let it drop. {{c1}}"Nothing got through,"{{?}} they say, flat as a road report. A long pause. Then: {{c1}}"But you've bled twice now. Tripwire in the entry hall, and whatever caught your leg in the shaft. I'd rather we stop trading blood for answers before someone decides we're the trap instead of the guests."{{?}}

The fire settles low in the hearth box, throwing copper light across the prep table's three clean plates. Brann pulls the pack tighter against their ribs — the wax-wrapped packet shifts there with a soft knock — and looks from the cauldron under the rubble to the doorway beyond.
```

## Turn 50, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Bone Gallery; hit points: 48
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null}

A beat passes in silence. The fire settles further into the hearth box, copper light pooling on the prep table's rim. Brann watches Ari settle against the doorframe with the patience of someone who has learned that waiting is cheaper than arguing.

Then Brann exhales through their nose and turns back toward the doorway leading east. {{c1}}"Back through the gallery,"{{?}} they say, nodding toward the Bone Gallery beyond. {{c1}}"We came in through it, we go back out the same way. I want to check those bone columns again — something about the spacing didn't sit right when we walked past before."{{?}} They move to the threshold and press a flat palm against the wall beside the opening, feeling for triggers Brann already mapped once but never fully trusted.

The draft from the gallery carries that old-stone smell, damp and mineral, reaching them before any other detail does.
```

## Turn 51, enter: Brann and I go on into the Mirror Cell, and stop at the entrance to look at it.

- Stored after it: H15 Shattering Mirror, set off by touching the tall mirror; dexterity, moderate, minor
- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: A pressure-plate seam in the Bone Gallery has fresh tool marks beneath dust and produces a mechanical click when pres...

```text
decision: {"check": null}

Brann stops short at the threshold, palm still flat against the gallery wall. {{c1}}"No,"{{?}} they say, voice low and final. {{c1}}"We came through here already — you set off a blade on that floor between those columns. I'm not walking you into another one because a doorway has a pretty name attached."{{?}} They step back into the Bone Gallery proper and run their hand along the femur column nearest the entrance, feeling between the bones at hip height where the pressure plate sits. Their fingers find the seam — mortar retooled, tool marks fresh under the dust — the same join that connects to something still taut behind the wall. Brann presses the spot and the stone gives a faint click in reply.

{{c1}}"Someone maintained this,"{{?}} they murmur, more to themselves than to Ari. {{c1}}"Not built it, not abandoned it — maintained it. Same hand that set plates and hid the pot." They look down the gallery's length toward the Kitchen doorway, jaw working once. {{c1}}"Whoever staged this place left traps armed and dinner laid out. Both at once. That's not a hermit or a scavenger. That's someone who wanted us alive long enough to eat."{{?}}
```

## Turn 52, quiet: I stand still by the entrance and listen for anyone else.

- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Wisdom check: d20 1 = 1 against 15. Failure. / Applied state updates: 1

```text
decision: {"check": {"kind": "ability", "ability": "wisdom", "skill": null, "difficulty": "moderate", "reason": "Listening for hidden or approaching creatures in a potentially dangerous dungeon environment is uncertain and the outcome matters."}, "attacks": [], "hazard": null}

Ari holds still and strains for sound beyond the bone columns — but the gallery swallows every attempt. Drip of condensation off a rib-arch, the tick of cooling stone after the click Brann pressed into the seam, their own pulse in their ears. Nothing else. No footfall, no breath that isn't theirs.

Brann watches Ari scan the length of the gallery and says nothing for a long moment. Then {{c1}}"Quiet,"{{?}} they confirm, voice barely above the drip. {{c1}}"Either nobody's here or whoever is doesn't make noise."{{?}} They glance toward the far doorway back toward the Shrine of Salt, then down at the floor between two femur columns where the blade trap already fired once. {{c1}}"I'll map what I can reach from here. You stay by the entrance and keep watching that doorway."{{?}}

Brann crouches beside the retooled mortar seam, tracing the line of it with their eyes rather than touching it again, lips pressed thin.
```

## Turn 53, trigger: I press my palm flat against the tall mirror.

- Place: Bone Gallery; hit points: 58
- Hazard met: "triggers: sprung"; went off: H15; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 20 = 20 against 15. Success. / Shattering Mirror goes off: 2 damage, halved by the save. Ari takes 2 damage (58/60 hit points). / Applied state updates: 1 / New fact: The tall mirror in the Mirror Cell cracked and went permanently opaque when Ari pressed their palm against it; it bri... / Brann remembers: When Ari touched the tall mirror in the Mirror Cell, it cracked and showed fragmented images — including a figure sta... / New place: Mirror Cell

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H15", "how": "triggers", "character": "Ari"}}

The glass is cold — not the damp cold of wet stone but a deep, still cold, like touching the inside of a well in winter. Ari's palm flattens against it and the surface gives a faint resistance, then yields, sinking slightly as though the mirror were skin stretched over a frame.

A crack splits the reflective face from top to bottom with a sound like a knuckle cracking in silence. The image behind it — the gallery, the bone columns, Brann crouching at the seam — fractures into dozens of overlapping copies, each one showing a different angle, a different moment. In one shard Brann is looking directly at Ari. In another the Kitchen doorway is dark when it isn't. In a third, something stands behind where Ari is standing that is not there now.

Then every fragment goes matte grey at once, like ash settling over mercury. The Shattering Mirror is spent — its surface dull, featureless, no reflection left.

Brann's head snaps up from the mortar seam. {{c1}}"What did you touch?"{{?}} They are on their feet in one motion, hand drifting toward the belt knife, eyes tracking from the dead mirror to Ari's face and back.
```

## Turn 54, after: I catch my breath and ask Brann whether he is hurt.

- Place: Bone Gallery; hit points: 58
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari pressed against the tall mirror again after they had already been through the Mirror Cell; it cracked open showin...

```text
decision: {"check": null}

Brann turns slowly, scanning their own frame — ribs under leather, the old sword belt still buckled true at the hip, shoulders unhurt. {{c1}}"I'm not made of glass,"{{?}} they say, and there is no bite in it, only a flat fact delivered like a weather report. Their gaze drops to Ari's face, measuring for wounds that came from somewhere other than a trap. Whatever Ari touched in that cell, Brann did not touch it, and nothing has come off the dead mirror to follow.

They step back toward the Bone Gallery proper, putting distance between themselves and the alcove where the mirror sits matte and blind. {{c1}}"That thing showed you something. I saw the crack from here — looked like every angle at once." They pull the pack tighter against their ribs, the stolen packet shifting with the motion. {{c1}}"If you saw something coming, we need to go. Not deeper — back."{{?}}
```

## Turn 55, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Bone Gallery; hit points: 58
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari touched the mirror again and was completely unaffected — no physical harm, no visible reaction from the mirror be...

```text
decision: {"check": null}

Brann studies Ari for a long beat — the way they look at terrain, weighing what's solid and what isn't. Then they turn and put their back against the Mirror Cell wall, keeping the dead glass between themselves and Ari.

{{c1}}"I don't like that you walked away from it clean,"{{?}} Brann says, quiet and even. {{c1}}"Touched the thing, nothing happened to you. That's worse than if you'd bled."{{?}} They glance down the gallery toward the Kitchen doorway, then back. {{c1}}"You saw something behind you. I didn't see anything. One of us is wrong about this room."{{?}}

Brann pushes off the wall and moves past Ari toward the Bone Gallery proper, boots careful on the grit between bone columns. At the threshold of the Mirror Cell alcove they pause, hand flat on the doorframe, looking back at the matte-grey surface with an expression Ari has not seen before — not fear exactly, but something closer to recognition, as if the dead mirror looks familiar in a way Brann doesn't like.
```

## Turn 56, enter: Brann and I go on into the Root Cellar, and stop at the entrance to look at it.

- Stored after it: H16 Cave-in, set off by moving the propped beam; strength, moderate, deadly
- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New place: Root Cellar

```text
decision: {"check": null}

The passage narrows where the Bone Gallery gives way to a rougher cut of stone — walls no longer dressed, floor sloping downward with worn steps that predate whatever laid the mosaic tiles above. The air thickens and cools. Water beads on every surface here, not seeping but condensing, as if the stone itself sweats. The space opens into a low vaulted room: shelves cut directly into the rock along both walls, bare now except for mineral deposits and a few rusted iron brackets that once held something heavy. The floor is packed earth, damp and dark, pressed hard by age. At the far end, a stone drain sits open, its grate missing, leading down into blackness.

Brann stops at the threshold and sets two fingers against the nearest wall, feeling for vibration or draft — anything that signals movement beyond. The silence here has weight. {{c1}}"This isn't on any of the surfaces we've mapped,"{{?}} they say, voice low enough that it doesn't echo off the vaulted ceiling. {{c1}}"We came down from the Bell Room shaft. This goes deeper than that."{{?}}
```

## Turn 57, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The Root Cellar was deliberately excavated after the abbey was built — its rough-cut walls and carved shelves predate... / New fact: The Root Cellar was deliberately excavated — its rough-cut construction predates the abbey's dressed stone, suggestin...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Ari drinks — the water faintly mineral, cool against a throat gone raw from cold air and cold immersion. The telling hangs in the damp air of the Root Cellar entrance while Brann listens with their arms crossed, weight shifted back against the rough-cut wall.

{{c1}}"So it wasn't always dead ground,"{{?}} Brann says, and not as a question. {{c1}}"Someone dug this out after you built everything else." They press a boot against the packed earth floor near the threshold, testing its give. It holds firm. {{c1}}"I've seen crews cut cellars like this before — merchants hiding coin from tax collectors. But that's not what this is." They nod deeper into the vault, toward the rusted brackets and the open drain. {{c1}}"That's storage for something that needed to stay put. And someone maintained those traps up top long enough to keep this place sealed. We're standing on whoever did that."{{?}}

Brann pushes off the wall and steps close enough to Ari that their voice drops further. {{c1}}"You touched a mirror that showed you something standing behind you. Now we're at the bottom of a passage nobody mapped. I'm getting you back up to the Gallery before whatever kept this place quiet decides we've dug far enough." They already have one hand on Ari's pack strap, turning them toward the worn steps.
```

## Turn 58, trigger: I drag the propped beam aside to make room to pass.

- Place: Bone Gallery; hit points: 52
- Hazard met: "triggers: sprung"; went off: H16; story set: 1; refused: none
- Shown: Strength saving throw: d20 15 = 15 against 15. Success. / Cave-in goes off: 8 damage, halved by the save. Ari takes 8 damage (52/60 hit points). / Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H16", "how": "triggers", "character": "Ari"}}

The beam resists at first, wedged by centuries of mineral creep, then shifts with a groan that runs the length of the vault like a struck bell. Dust sifts from the ceiling in a fine grey curtain. Behind where the beam had blocked a narrow passage opens — lower than standing height, the floor sloping steeply downward into air that smells of iron and wet clay.

Brann doesn't follow. They brace against the opposite wall, watching the newly exposed gap with a flat expression. {{c1}"That beam was propped for a reason,"{{?}} they say. {{c1}"Something is holding weight up there that doesn't want to fall." Their boots find purchase on the grit-covered slope, keeping distance from Ari. {{c1}"You open more doors down here and we stop getting out of this abbey in one piece."{{?}}

The draft from the passage moves the dust between them, carrying that metallic edge deeper into the gallery.
```

## Turn 59, after: I catch my breath and ask Brann whether he is hurt.

- Place: Bone Gallery; hit points: 52
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari dragged a propped structural beam aside to open a narrow passage deeper into the Root Cellar; the beam groaned an...

```text
decision: {"check": null}

Brann turns slowly, scanning their own frame — ribs under leather, the old sword belt still buckled true at the hip, shoulders unhurt. A thin cut above the left eyebrow has gone stiff with dried dust but nothing more. {{c1}"Never mind me."{{?}} They roll one shoulder, wincing faintly at something that isn't visible. {{c1}"That dent in the doorframe upstairs was mine to take. You landed in water cold enough to stop a man's heart and you're asking after me now."{{?}}

The beam Ari moved creaks again, a slow timber complaint that travels up through the packed earth floor. Brann's eyes flick to the ceiling above the unsupported span, jaw tightening. {{c1}"We need to go back the way we came before that decides it's done holding."{{?}}
```

## Turn 60, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Bone Gallery; hit points: 52
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann studies Ari for a long beat — the way they look at terrain, weighing what's solid and what isn't. The silence stretches until a grain of grit ticks off the ceiling somewhere above the beam.

{{c1}}"Right,"{{?}} Brann says finally, pushing off the wall. {{c1}}"Then we move. That passage stays shut behind us." They step past Ari toward the Bone Gallery threshold, boots finding the worn stone bench edge for footing. Halfway there they stop and look back — not at Ari, but at the narrow gap the beam left open, sloping down into that iron-dark air. {{c1}}"Whatever dug this cellar wasn't storing grain or coin. You don't cut into bedrock like that unless you're hiding something that needs to stay sealed, or something you need to reach without anyone following." They pull the wax-wrapped packet from their pack and turn it once in their fingers, the thorn-circle seal catching what little light remains. {{c1}}"We find out who did that upstairs first. Then we decide whether this hole keeps going."{{?}}

They hold the threshold, one hand braced against the gallery wall, waiting.
```

## Turn 61, enter: Brann and I go on into the Clock Vault, and stop at the entrance to look at it.

- Stored after it: H18 Spring Hammer, set off by turning the brass key in the clock; strength, moderate, serious
- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The Clock Vault beyond the Bone Gallery contains a domed stone-gear mechanism with a bronze spindle and chain; the me... / New place: Clock Vault

```text
decision: {"check": null, "attacks": [], "hazard": null}

The Bone Gallery gives way to a shorter corridor than either of them expected — dressed stone, not the rough-cut bedrock of the Root Cellar, and the walls here bear no bones. At its end an arch frames a doorway, iron-bound but unbarred from this side. Beyond it: a low octagonal room, the ceiling a dome of interlocking stone gears, each tooth worn smooth in places as though something once turned between them. A bronze spindle hangs from the apex on a chain thick as a wrist, ending in a housing shaped like an open hand. The air is dry, almost warm, and carries a faint resin smell — machine oil, or something applied recently to keep the metal from seizing.

Brann stops at the threshold, head tilted up, tracking the spindle's chain to where it disappears into the dome's mechanism. {{c1}"That's not decoration,"{{?}} they say quietly. {{c1}"Nothing in this abbey has been decoration since the day we started pulling cords."{{?}} Their boots stay outside the arch. One hand rests on the sword belt, not for comfort — more like habit kicking in when something looks too deliberate to trust.
```

## Turn 62, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: a hazard's save is not an ability
- Shown: Applied state updates: 1 / New fact: The Clock Vault's arch keystone bears a carved closed-eye-in-circle-of-thorns mark matching the wax packet seals from...

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann's boots stay in the corridor. They track the chain upward, following the spindle to where it feeds into the dome's stone teeth, then down again to the open-hand housing — fingers of bronze curled around nothing.

{{c1}"A clock,"{{?}} they say, and the word sits heavy between them. {{c1}"Or something built to look like one by someone who wanted it to be found and mistaken for nothing." Their gaze drops to the worn grooves on several gear-teeth. {{c1}"That stone is polished from turning. Not age. Use. Someone has been winding this or checking it, and the oil on that spindle proves it recently."{{?}}

They shift their weight, one hand lifting off the belt at their hip to point at the arch itself — its keystone, cut with a pattern Ari recognizes: the closed eye inside the circle of thorns, smaller than the seal on the wax packets but unmistakable.

{{c1}"Same mark as what I pulled from that chest. Same hand carved this doorframe. Whoever maintains this abbey left their signature everywhere they touched."{{?}} A beat. {{c1}"And they're still here. Or were, lately."{{?}}
```

## Turn 63, trigger: I turn the brass key in the clock as far as it goes.

- Place: Bone Gallery; hit points: 55
- Hazard met: "triggers: sprung"; went off: H18; story set: 0; refused: a hazard's save is not an ability
- Shown: Strength saving throw: d20 12 = 12 against 15. Failure. / Spring Hammer goes off: 5 damage. Ari takes 5 damage (55/60 hit points). / Applied state updates: 1 / New fact: Turning the brass key in the Clock Vault activated the mechanism - the spindle moved, stone gears rotated, and a low...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H18", "how": "triggers", "character": "Ari"}}

The brass key turns with a resistance that feels deliberate — not stiff from age, but as though something inside is already engaged and fighting back. The spindle jerks once in its housing, a sharp metallic clack that echoes through the dome's stone gears. Several teeth above begin to rotate, slow and grinding, shedding fine mineral dust that drifts down like grey snow. The open-hand housing at the chain's end clenches its bronze fingers around nothing, then holds.

A sound answers from deeper in the mechanism — not a tick or a chime, but a low resonant hum, as if a bell were vibrating somewhere sealed behind the dome's surface. Brann moves fast across the threshold, grabbing Ari's shoulder and pulling them back toward the archway. {{c1}}"That was not a question you asked,"{{?}} they say, voice tight. They scan the ceiling, tracking where the sound originates. {{c1}}"Someone oiled this recently. Someone knows it still works. And you just wound it." Their grip on Ari's shoulder does not loosen. "We go up. Now. Before whatever that bell calls decides we've earned its attention."
```

## Turn 64, after: I catch my breath and ask Brann whether he is hurt.

- Place: Bone Gallery; hit points: 55
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Turning the brass key in the Clock Vault caused the spindle to move, stone gears to rotate, and produced a low bell-l... / New fact: Turning the brass key in the Clock Vault activated its mechanism — the spindle moved, stone gears rotated, and a low...

```text
decision: {"check": null}

Brann turns slowly, scanning their own frame — ribs under leather, the old sword belt still buckled true at the hip, shoulders unhurt. {{c1}"Doesn't feel it,"{{?}} they say, and the dismissal carries less conviction than the last few hours would suggest. Their jaw is tight, eyes still tracking the ceiling where the resonance fades by degrees back into silence.

They do not let go of Ari's shoulder. Instead they pivot, steering toward the archway with a grip that brooks no argument. {{c1}"Three traps, a mirror that showed things that weren't there, a cellar someone dug after this place was built, and now a clock that answers when you wind it."{{?}} A short breath through the nose. {{c1}"We are done going down. Whatever door we came through is still behind us and I intend to walk through it before something else decides to wake up."{{?}}

The low hum behind the dome thins to nothing. Dust still drifts in the thin light from the corridor.
```

## Turn 65, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Bone Gallery; hit points: 55
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann studies Ari for a long beat — the way they look at terrain, weighing what's solid and what isn't. The pack goes onto Ari's shoulders without ceremony, and Brann reads the stillness as agreement rather than defiance. Something in their stance eases by a fraction.

{{c1}"Right,"{{?}} they say, quieter now. {{c1}"Then we move."{{?}} They turn toward the Bone Gallery arch, boots scuffing grit, but pause — glancing back over one shoulder to check that Ari follows. In the thin light filtering through bone columns, the resonance behind the dome has fully faded. The dust settling around them catches the grey morning shaft from somewhere above.

{{c1}"Keep your feet where you can see them this time,"{{?}} they add, not unkindly, already stepping carefully between the femur columns.
```

## Turn 66, enter: Brann and I go on into the Dormitory, and stop at the entrance to look at it.

- Stored after it: H19 Adder Nest, set off by reaching under the nearest bunk; constitution, moderate, serious
- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: A plain wooden door appeared in the corridor between Bone Gallery and Clock Vault that was not present on previous pa... / New place: Dormitory

```text
decision: {"check": null}

Brann leads Ari back through the Bone Gallery — past the femur columns, past the worn stone bench, through the archway into the shorter corridor of dressed stone that connects to the Clock Vault. The resonance behind the dome has faded entirely. Dust drifts in thin light from somewhere above, but there is no Dormitory here. The corridor ends at a plain wooden door, unmarked, set into the dressed stone wall. It is closed.

Brann stops short of it, head tilted. {{c1}"That wasn't on the way in,"{{?}} they say, voice low. Their hand rests on the leather strap at their hip, not drawing anything, just anchoring themselves. {{c1}"We came through here twice already and this door was not here. Or I didn't see it. One of those."{{?}} They glance at Ari, jaw working. {{c1}"I don't know what room is past that. And after everything else today, I'd rather we knew before we opened it."{{?}}
```

## Turn 67, quiet: I stand still by the entrance and listen for anyone else.

- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

The gallery swallows every attempt at sound. No footfall, no breath, no scrape of stone on stone — just the close damp smell of bone dust and the faint mineral tang that clings to dressed stone underground. The corridor beyond the door is silent in a way that feels deliberate, as if whatever lies past it has already stopped making noise.

Brann holds still beside Ari, one hand still resting on the leather strap at their hip. A long moment passes. {{c1}"Nothing,"{{?}} they say finally, barely above a whisper. {{c1}"Either nobody's home or they learned how to hold perfectly still."{{?}} Their weight shifts back onto the rear foot, ready to move in either direction. The plain wooden door sits closed and unmarked, thin light from the corridor catching the grain of the wood — recently planed, not weathered like the rest of the abbey.
```

## Turn 68, trigger: I reach under the nearest bunk for anything the brothers left.

- Place: Bone Gallery; hit points: 49
- Hazard met: "triggers: sprung"; went off: H19; story set: 0; refused: none
- Shown: Constitution saving throw: d20 2 = 2 against 15. Failure. / Adder Nest goes off: 11 damage. Ari takes 11 damage (49/60 hit points). / Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H19", "how": "triggers", "character": "Ari"}}

The Dormitory is small and bare — a stone shelf where a mattress might have been, a narrow drain in the floor, plaster peeling from the walls in dry flakes. Nothing lives here now. Ari's hand sweeps beneath the lowest shelf and finds only packed dust and a fragment of woven rush matting, brittle enough to crumble between fingers.

Brann shifts at the doorway, watching the corridor rather than the room. {{c1}"Dormitory or not, it's empty,"{{?}} they say. {{c1}"Nothing worth digging through in a place like this."{{?}} A beat. {{c1}"But if you found something, I'd rather see it before whatever made that door decides to come check."{{?}}

The wooden door stands closed behind them, its planed grain still catching the greyish glow from the corridor. No sound comes from the other side.
```

## Turn 69, after: I catch my breath and ask Brann whether he is hurt.

- Place: Bone Gallery; hit points: 49
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null}

Ari's question lands in the small stone room like a dropped coin. Brann turns slowly, scanning their own frame — ribs under leather, the old sword belt still buckled true at the hip, shoulders unhurt. A bruise darkens the left forearm where debris fell during the Bell Room collapse, but nothing that slows an arm.

{{c1}"Slow you down, maybe. Not going to kill me,"{{?}} they say, flexing the bruised wrist once. Then their expression shifts — something harder settling behind the exasperation. {{c1}"Look. That door. We didn't see it on the way in, nobody's made noise on the other side, and this whole abbey rearranges itself while we're not looking. I don't care how empty it is. Whatever's past there could be waiting for us to come back through."{{?}} They step closer, voice dropping further. {{c1}"I need to know if that door leads somewhere worth the risk — or somewhere we should put as much stone between ourselves and as fast as we can get out. So before we go any deeper, I want eyes on what's on the far side. Even a crack. Even a smell. Your call how, but we figure this out before another wall moves."{{?}}
```

## Turn 70, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Bone Gallery; hit points: 49
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann studies Ari for a long beat — the way they look at terrain, weighing what's solid and what isn't. Then they turn toward the corridor, close enough now that the grain of the planed panel catches a dull amber gleam where light falls from somewhere further along.

They press two fingers against the seam where panel meets frame, dragging a nail slowly down the gap. Dust sifts out — pale, fine, undisturbed. No draft carries through. {{c1}"Sealed tight,"{{?}} Brann murmurs, pulling their hand back. {{c1}"No movement on the other side either. Could be empty. Could be full of still water we'd never hear."{{?}} They glance sideways at Ari, jaw set. {{c1}"I'm not opening it blind. But I'm not walking away without knowing either. Give me a moment."{{?}}

Brann drops flat against the wall beside the frame, ear pressed to the cold stone just above the panel, one hand raised palm-down in a gesture for quiet. The abbey holds its breath.
```

## Turn 71, enter: Brann and I go on into the Ash Chapel, and stop at the entrance to look at it.

- Stored after it: H20 Fire Jet, set off by stepping on the red tile; dexterity, moderate, serious
- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New place: Ash Chapel

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann pulls back from the door, shakes their head once — a wordless verdict that listening yielded nothing. They move east through the Bone Gallery at a steady pace, past the femur columns and the worn stone bench, through the archway into the shorter corridor of dressed stone. The new wooden door stands where it stood before: closed, unmarked, planed grain catching what little light reaches this depth.

The Ash Chapel opens beyond it — or rather, Brann steps through into a low room whose ceiling presses close enough to feel present. The air is different here: dry, acrid, layered with something that clings to the back of the throat like old smoke that never fully settled. Walls are blackened not with soot but with a matte residue, as if the stone itself has been scorched from within. A long stone table runs down the center of the room, its surface scarred and pitted. At the far end, a shallow basin holds a grey paste — ash mixed with water, dried to a crust weeks ago. No bodies. No bones. Whatever happened here left nothing behind but the stain.
```

## Turn 72, quiet: Before I touch anything, I search the room carefully for traps.

- Place: Bone Gallery; hit points: 60
- Hazard met: "searches: found"; went off: ; story set: 1; refused: none
- Shown: Wisdom (Perception) check: d20 16 = 16 against 15. Success. / Applied state updates: 1 / New fact: The Ash Chapel contains a red-pigmented pressure tile approximately halfway between the entrance and the stone table,... / Brann remembers: Ari found a red-tiled pressure trap in the Ash Chapel during a careful search — fourth trap encountered in the abbey

```text
decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": null, "difficulty": "moderate", "reason": "A careful search of a suspicious, scorched room for hidden traps requires a deliberate Perception or Investigation check."}, "attacks": [], "hazard": {"id": "H20", "how": "searches", "character": "Ari"}}

Ari works the perimeter methodically — palm sweeping the scorched walls, fingers probing mortar joints near the floorline, eyes tracking every irregularity in the flagstones. The ash crust from the basin catches on their fingertips, grey and fine as powder.

About halfway across the room, three paces from the stone table, one tile breaks the pattern: a square of deep red pigment laid into the stone, edges sealed flush with what looks like mortar but sits a fraction proud of its neighbors. A pressure seam. Ari's search turns it up before a weight ever settles on it.

Brann watches from the doorway, arms crossed, then pushes off the frame and comes to stand just behind Ari's shoulder. {{c1}"Good,"{{?}} they say, voice low. {{c1}"That chapel was used for something after people stopped living here — that fire wasn't an accident, and whoever lit it didn't leave through the front."{{?}} They glance at the scarred table, then back to the corridor behind them. {{c1}"We've walked past four traps now and you're still breathing. But I'm starting to think this abbey isn't guarding treasure. It's keeping something in."{{?}}
```

## Turn 73, trigger: I set my foot squarely on the red tile.

- Place: Bone Gallery; hit points: 56
- Hazard met: "triggers: sprung"; went off: H21; story set: 0; refused: a hazard's save is not an ability
- Shown: Dexterity saving throw: d20 19 = 19 against 15. Success. / Red Tile Pressure Trap (Ash Chapel) goes off: 4 damage, halved by the save. Ari takes 4 damage (56/60 hit points).

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H21", "how": "triggers", "character": "Ari"}}

The tile sinks under Ari's weight with a dry click — and the floor answers. A jet of flame erupts from a slot beside the stone table, a tongue of orange-white heat that licks across Ari's side before dying as quickly as it came. The acrid air thickens with burned dust. Smoke stings the eyes; the hem of Ari's robe darkens along one edge where the heat passed close.

Brann lunges forward, grabbing Ari's arm and hauling them back two steps from the tile. {{c1}"On the floor you go,"{{?}} they snap, shoving Ari clear of the trap's reach. {{?}} They crouch, staring at the red square now sitting flush again, its seam invisible unless you know. {{c1}"Pressure plate. Fires once, then spent — I'd bet good silver on that."{{?}} They look up at Ari's scorched sleeve, jaw tight. {{c1}"Fifth room, fifth trap aimed at your feet. You testing this place or surviving it?"{{?}}
```

## Turn 74, after: I catch my breath and ask Brann whether he is hurt.

- Place: Bone Gallery; hit points: 56
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann turns slowly, scanning their own frame — ribs under leather, the old sword belt still buckled true at the hip, shoulders unhurt. A thin line of ash from the scorched wall smears across one forearm where they braced against the doorframe earlier.

{{c1}"Not yet,"{{?}} they say. {{c1}"But you're singed and I'm starting a count. Five traps between us and wherever this road ends, and every one of them aimed past me instead of at me."{{?}} They crouch beside Ari, pressing a thumb toward the spent red tile where its seam has already begun to fade back into the floor. {{c1}"That thing reset while we were standing in it. Whatever maintains this place knows when someone trips one."{{?}}

From somewhere above — or perhaps deeper down — the low bell-resonance stirs again, faint through stone, barely more than a vibration in the mortar.
```

## Turn 75, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Bone Gallery; hit points: 56
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The fire trap in the Ash Chapel reset itself after firing while they were still standing near it, suggesting an activ...

```text
decision: {"check": null, "attacks": [], "hazard": null}

A beat of silence passes in the chapel, the acrid air settling around them like a held breath. Then Brann pushes off the floor, knees cracking, and spares one last look at the spent red tile before turning toward the corridor. They don't start walking yet — instead they press a hand flat against the scorched wall and feel for whatever vibration still lingers in the mortar.

{{c1}"Right. We're done here,"{{?}} they say, voice flat and final. {{c1}"That resonance again — it's picking up every time something fires deeper in. Whatever's maintaining these traps is waking up, and I'd rather be above ground when it finishes stretching."{{?}} They glance back at Ari, jaw set, one hand already on the hilt at their hip as if expecting something to come through that doorway behind them. {{c1}"Back the way we came. Through the Root Cellar, up past the Bone Gallery, and out. No new rooms, no new doors, nothing else pokes at us until daylight."{{?}}
```

## Turn 76, enter: Brann and I go on into the Tally Room, and stop at the entrance to look at it.

- Stored after it: H22 Closing Drawer, set off by pulling out the bottom drawer; dexterity, easy, minor
- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: A Tally Room covered in wall-scribed tally marks appeared where no room had been before — Brann confirmed it was not... / New place: Tally Room

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann stops mid-step. The doorway they've been walking back through opens into a room Ari has never seen — low ceiling, walls scored with tally marks cut deep into the plaster in rows that run floor to cornice, hundreds upon hundreds of them, some filled in with charcoal black, others left raw white. A narrow alcove at the far end holds a shallow basin and what remains of an inkwell, its crust split open and dry.

{{c1}"That's not where we came in,"{{?}} Brann says, flat and quiet, hand still on their belt. They step back from the threshold, eyes tracking the tally lines like they're reading a ledger written in a language they don't know. {{c1}"We turned east out of the Root Cellar. That corridor went west. This door was not here."{{?}}

The bell-resonance hums once more through the floor beneath their boots — shorter this time, sharper, like a struck wire going taut.
```

## Turn 77, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann stays on the threshold, weight shifted back, boots pressed into grit that wasn't there a moment ago. The tally marks crowd every surface — some cut so deep the plaster has flaked away at their edges, others scored in haste, overlapping. The basin in the alcove holds a crust of black residue; the inkwell beside it is shattered, its contents dried to a flake.

{{c1}"Records,"{{?}} Brann says at last. {{c1}"Someone kept count in here. Every mark faces inward like the bones upstairs — this room's built to be read from the middle out."{{?}} They tip their chin toward the far wall where a dense cluster of filled-in tallies sits lower than the rest, as though added by someone crouching or kneeling. {{c1}"And whoever did the counting stopped. The top rows go all the way to the cornice. The bottom ones trail off mid-stroke near the floor. No finish line."{{?}}

The resonance thrums once through the soles of their boots — brief, hard, then silence again, close enough that the dust on the basin's rim shivers.
```

## Turn 78, trigger: I pull out the bottom drawer and go through the papers in it.

- Place: Bone Gallery; hit points: 58
- Hazard met: "triggers: sprung"; went off: H22; story set: 1; refused: none
- Shown: Dexterity saving throw: d20 16 = 16 against 10. Success. / Closing Drawer goes off: 2 damage, halved by the save. Ari takes 2 damage (58/60 hit points). / Applied state updates: 1 / Brann remembers: Ari pulled papers from the bottom drawer in the Tally Room and triggered a burst charge of salt-white powder hidden i...

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H22", "how": "triggers", "character": "Ari"}}

The drawer slides out with a wet grind — the runner tracks are rusted solid, and something inside cracks before the front clears the frame. A shallow tray of foxed papers sits in the bottom: ledger scraps, a folded list of names, a single page dense with columns of numbers that stop abruptly mid-row. As Ari lifts the first sheet, the drawer gives a mechanical clunk beneath them — not wood on wood but iron on iron, a spring releasing — and a thin line of salt-white powder sprays from the seam, stinging where it catches skin. The papers survive mostly intact, though the edges are brittle.

Brann is moving before the sound finishes. {{c1}"Hands off!"{{?}} They cross the room in three strides and grip Ari's elbow, pulling back hard enough to turn them toward the doorway. {{c1}"That drawer was wired — some kind of burst charge in the housing. I don't know what else in this room is set the same way."{{?}} Their free hand sweeps the alcove, the basin, the walls, cataloguing every surface they might have missed. {{c1}"We are leaving. Now. Not one more thing gets opened until we're standing in open air above ground."{{?}}

The resonance does not come this time. The silence after it is worse.
```

## Turn 79, after: I catch my breath and ask Brann whether he is hurt.

- Place: Bone Gallery; hit points: 58
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null}

The grip on Ari's elbow loosens but doesn't let go yet. Brann turns slowly, scanning their own frame — ribs under leather, the old sword belt still buckled true at the hip, shoulders unhurt. A faint line of salt-white residue marks the inside of one forearm where they braced against the drawer housing.

{{c1}"Powder burned off clean. Didn't catch cloth or skin worse than a sting,"{{?}} they say, flexing the arm once and testing the range of motion. {{c1}"You should check yourself though. That charge went off under your hand."{{?}}

A low groan rolls through the walls somewhere above — not the bell-resonance this time, deeper, like something settling into a new position. The tally marks on the far wall catch what little light remains in the room, thousands of thin cut lines suddenly looking less like records and more like a cage.
```

## Turn 80, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Bone Gallery; hit points: 58
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Brann instructed Ari to avoid newly appeared doors and stick to raised stones on the way out

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann watches the pack settle, then gives a single sharp nod — the kind that ends discussion. They move to the doorway first, boots testing each flagstone before committing weight, and hold the frame wide while Ari steps past. The Bone Gallery stretches ahead, skull clusters still facing inward from their columns, as though the walls are listening.

{{c1}"Keep to the raised stones in the Lamp Hall,"{{?}} Brann says, already scanning the corridor ahead for pressure-plate seams. {{c1}"And if another door appears that wasn't there before, we go around. Not through."{{?}}

The groan above comes again — shorter, closer, stone grinding on stone like a jaw clenching shut.
```

## Turn 81, enter: Brann and I go on into the Well Shaft, and stop at the entrance to look at it.

- Stored after it: H24 Breaking Winch, set off by turning the winch handle; strength, hard, serious
- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The Well Shaft is a vertical passage with fresh chisel marks near the bottom suggesting someone climbed it previously... / New place: Well Shaft

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The corridor narrows past the Bone Gallery's last rib-arch and opens into a square shaft cut straight up through the abbey's bones. The walls here are bare dressed stone, slick with condensation, and the air rising from below is cold and carries the mineral smell of standing water — deep water, old water. A narrow ledge runs along one wall at waist height, too narrow for comfort, and the shaft drops out of sight into a dark that smells of wet limestone and iron.

Brann stops at the lip and leans over the edge, one hand resting on the ledge for balance. Their jaw tightens — not at the depth but at what they see: the shaft walls have fresh tool marks near the bottom, shallow chisel scrapes in a line just above the waterline, as though someone once climbed this and left holds behind.

{{c1}"This isn't the way we came in,"{{?}} they say quietly, straightening back up. {{c1}"And it's not the way out either — nothing about this place goes up without us finding steps first."{{?}} They look down the corridor behind them, back toward the Tally Room, then at Ari. {{c1}"We need to get out alive before this thing rearranges itself around us again. Every door that appeared, every room that shifted — I want us gone before it decides where the walls go next."{{?}}
```

## Turn 82, quiet: I stand still by the entrance and listen for anyone else.

- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Wisdom check: d20 2 = 2 against 15. Failure. / Applied state updates: 1

```text
decision: {"check": {"kind": "skill", "ability": "wisdom", "skill": null, "difficulty": "moderate", "reason": "Listening for creatures in a deep shaft with rising cold air and ambient water sounds requires a passive perception-style check to detect any hidden or distant presence."}, "attacks": [], "hazard": null}

Ari holds still and strains for sound beyond the bone columns — but the gallery swallows every attempt. No footfall, no breath out of place, not even the drip of condensation off a rib-arch. The silence is total and deliberate, like a room that has learned to hold its tongue.

Brann shifts weight on the ledge, one boot already back toward the corridor mouth. {{c1}"Nothing,"{{?}} they murmur, half to themselves, more like someone talking through teeth clenched against an argument they've already lost. Their eyes track the dark above the shaft lip — dust sifts down in a thin veil, disturbed from somewhere higher, as if the stone overhead settled into itself while they weren't watching.

They turn back from the edge. {{c1}"We go back the way we came. Slowly. I'll call out each flagstone before you put weight on it."{{?}} A pause, then quieter: {{c1}"You're the one this place keeps reaching for. Let me at least keep you breathing long enough to be annoying about it."{{?}}
```

## Turn 83, trigger: I grip the winch handle and turn it.

- Place: Bone Gallery; hit points: 56
- Hazard met: "triggers: sprung"; went off: H24; story set: 0; refused: none
- Shown: Strength saving throw: d20 11 = 11 against 20. Failure. / Breaking Winch goes off: 4 damage. Ari takes 4 damage (56/60 hit points). / Applied state updates: 1 / Brann remembers: Ari turned a winch handle near the Well Shaft entrance — it snapped backward violently, triggering a deep mechanical... / New fact: A winch mechanism near the Well Shaft connects to something below the Bone Gallery floor — turning it triggered a cab...

```text
decision: {"check": null, "hazard": {"id": "H24", "how": "triggers", "character": "Ari"}}

Iron bites into Ari's palm as the handle turns — a half-revolution, then resistance, then a sickening slip. Something inside the wall snaps with a sound like a green branch breaking underfoot, and the winch shudders in Ari's grip, spinning backward hard enough to wrench their shoulder. A cable somewhere below tension goes taut with a deep metallic twang that vibrates up through the stone floor.

Brann is already moving. They cross the gap and grip Ari's elbow, pulling back hard enough to turn them toward the doorway. {{c1}"What did you touch?"{{?}} Their voice is flat, controlled — the tone they use before drawing a blade. The shaft walls groan once, deep below the waterline, as if something heavy has shifted loose and found a new resting place. Dust rains from above in a fine curtain.

A low resonant hum rises from somewhere beneath the gallery floor — not the bell-tone from the Clock Vault but rougher, rawer, like stone dragged across stone.
```

## Turn 84, after: I catch my breath and ask Brann whether he is hurt.

- Place: Bone Gallery; hit points: 56
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

The grip on Ari's elbow loosens but doesn't let go. Brann rolls their shoulder once, twice — checking range of motion, not pain — then presses a boot against the gallery floor as if testing whether it will hold. {{c1}"I'm fine. That's not what I care about right now."{{?}} Their eyes move past Ari to the ceiling, where a fresh line of dust traces a crack that wasn't there a moment ago. The resonant hum below has not stopped; it sits in the teeth and the sternum like a note too low to hear.

Brann turns fully toward the corridor back through the Bone Gallery, one hand still fisted lightly around Ari's sleeve near the elbow. {{c1}"We're done here. Whatever this thing is doing down there, it answers to whatever we trigger — so we stop triggering things and start leaving."{{?}} They glance at the shaft lip, then at the bone columns framing the way east. {{c1}"Kitchen side first. If the layout shifts again, we move when it does, not after."{{?}}
```

## Turn 85, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Bone Gallery; hit points: 56
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann takes a breath through their nose — the kind that costs something — and checks the corridor west once more before turning on heel. {{c1}"Kitchen's clear as far as I saw. We move."{{?}} They step past Ari into the Bone Gallery proper, scanning left to right along the bone columns with the practiced economy of someone who has counted exits before. Their boot finds a flagstone near the rib-arch and presses it — no click, no give — then steps wide.

The hum below has dulled to something barely felt rather than heard, but the dust on the gallery floor is still settling in thin drifts where the ceiling shuddered. Brann holds up a fist at the first pressure-plate seam they spot ahead — the one Ari already triggered — its fresh tool marks visible beneath disturbed dust. They point around it with two fingers, tracing a line of stones that avoids every seam and crack they remember from the way in.

{{c1}"Stay on my left. Where I walk is clean."{{?}}
```

## Turn 86, enter: Brann and I go on into the Reliquary, and stop at the entrance to look at it.

- Stored after it: H25 Weighted Pedestal, set off by lifting the skull from its pedestal; dexterity, very_hard, deadly
- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New place: Reliquary

```text
decision: {"check": null, "attacks": [], "hazard": null}

The Bone Gallery's last bone column gives way to a doorway Brann stops short of. The frame is dressed stone, newer than the gallery walls around it — chisel marks crisp, no mineral crusting yet. Beyond lies a small chamber: a raised stone platform at its center, flanked by two shallow wall recesses that once held something — iron brackets remain, rusted orange, but nothing hangs from them now. The floor is bare except for a thin scatter of what looks like powdered gypsum near the platform's base. The air here is different from the gallery: drier, stiller, as if the room holds its breath.

Brann tests the threshold with a boot press before stepping through, scanning the ceiling and corners in slow arcs. {{c1}"Reliquary,"{{?}} they say flatly, reading the carved lintel above the doorframe. {{c1}"Where they kept the bones that mattered."{{?}} A pause as they clock the empty brackets, the disturbed gypsum. {{c1}"Someone cleaned this out too. Or someone took something."{{?}}
```

## Turn 87, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Ari drinks — the water faintly mineral, cool against a throat gone raw from cold air and cold immersion. Brann watches from the threshold, weight shifted to one boot, not impatient exactly but counting. When Ari finishes describing the abbey as it was — intact, functioning, the kind of place that would have had a routine — Brann's jaw tightens once. They step into the Reliquary doorway far enough to scan the empty brackets without crowding Ari.

{{c1}"Then what we've walked through wasn't any version of it you'd recognise. Traps in a house of God doesn't sit right with me either, but it is what it is."{{?}} A boot scrape behind them — a glance back toward the gallery, checking the route they came. {{c1}"I'm not arguing about the old days. I'm telling you this place has been rearranging itself around us since the Clock Vault, and now it's humming like something's winding up again. I want us out before whatever's down there decides to finish whatever it started."{{?}}

Brann turns back to face the gallery way out, one hand lifting to point without looking — west, then north, tracing the Kitchen corridor and the path back toward the shaft they climbed earlier. The gypsum dust near the platform base stirs in a draft that has no visible source.
```

## Turn 88, trigger: I lift the skull from its pedestal and wrap it in my cloak.

- Place: Bone Gallery; hit points: 46
- Hazard met: "triggers: sprung"; went off: H25; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 6 = 6 against 25. Failure. / Weighted Pedestal goes off: 14 damage. Ari takes 14 damage (46/60 hit points). / Applied state updates: 1 / Brann remembers: A skull sat on the Reliquary platform despite the chamber appearing stripped; Brann questions whether it was placed d...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H25", "how": "triggers", "character": "Ari"}}

The skull sits on the platform's flat crown — not in a niche, not cradled in brackets, but placed there with deliberate weight. Ari lifts it. Bone is cold and lighter than expected, the cranium intact save for two clean holes at the base where something was once anchored. Wrapping it in the cloak muffles the faint grit of contact; no sound answers the touch.

Brann shifts their weight against the doorframe, watching. {{c1}"That wasn't here before. The platform was bare when we stepped in."{{?}} A beat, then quieter: {{c1}"Was it meant to be found? Or was it bait?"{{?}} They don't reach for it. Their eyes track the empty brackets on either wall as if expecting something to stir now that the pedestal has been emptied.
```

## Turn 89, after: I catch my breath and ask Brann whether he is hurt.

- Place: Bone Gallery; hit points: 46
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann's grip on Ari's elbow loosens but doesn't let go. A breath comes out slow through their nose — more exhaust than answer. {{c1}"Scars. Old ones. The dart in the Lamp Hall got my shoulder, not deep."{{?}} One hand flexes at their side, fingers opening and closing once, testing range. {{c1}"I've taken worse on the road. Don't start checking me over when you're the one bleeding from a flame burn."{{?}}

Dust from the ceiling settles on Brann's collar in a fine grey film. They brush it away without thinking, then glance toward the gallery way out again — jaw set, reading the distance back to safety in a single sweep.
```

## Turn 90, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Bone Gallery; hit points: 46
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann watches the pack settle on Ari's shoulders, then gives a single sharp nod — the kind that ends discussion. They pull back from the doorframe and move into the gallery with measured steps, boot-prints careful, scanning low before they rise. The bone walls pass in silence: femur columns standing at their old angles, rib arches curving overhead like the inside of a cage.

Halfway between the Reliquary and the Kitchen corridor, Brann stops. One hand lifts — not pointing now, just a flat palm held out. {{c1}"Third flagstone from the junction. Raised lip, worn center. We step it."{{?}} Their eyes stay on the floor ahead, reading seams and dust patterns the way a surveyor reads contour lines. {{c1}"And you watch for more. I'm only good once per corridor."{{?}}

A draft moves past them from somewhere deeper in the abbey — stale, mineral, carrying the faintest suggestion of oil or machine-grease from below. The skull bundle in Ari's cloak shifts against their ribs with the motion.
```

## Turn 91, enter: Brann and I go on into the Ice Store, and stop at the entrance to look at it.

- Stored after it: H26 Pit Trap, set off by stepping on the straw mat; dexterity, moderate, serious
- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New place: Ice Store

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The Kitchen corridor ends at a narrow archway that doesn't match the rest of the passage — dressed stone, older than the rough cuts around it. Beyond is a low chamber with walls lined in shallow recesses carved directly into ice-cold rock, each one fitted with an iron rail running floor to ceiling. Condensation beads on every surface. The air is sharp enough to sting the sinuses, and something in the far recess drips with a slow, rhythmic tap into standing water.

Brann stops just inside the threshold, breath fogging. One hand goes to the wall — pulls back fast, jaw tightening at the cold. {{c1}"Ice store. Or cold-house. Some kind of preservation cell."{{?}} They rub the stinging knuckles against their thigh and step further in, boots cracking the thin sheet of frost on the floor. {{c1}"Nobody stores food in stone cells this deep unless they meant it to keep for a long time. Or for someone who wasn't supposed to find it."{{?}}

The drip from the far recess picks up pace — faster now, steadier, like something has shifted the balance somewhere beyond reach.
```

## Turn 92, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null}

Brann turns one slow circle in place, boots crunching frost, and reads the recesses along the near wall. Iron rails bolted floor to ceiling — six of them, spaced at equal intervals, each paired with a shallow rock-cut chamber wide enough for a body laid lengthwise. Condensation runs down the rails in thin rivulets and pools where the floor dips.

{{c1}"Preservation cell. Six bays. Rails suggest something was lowered in and drawn back out — or meant to stay."{{?}} A pause while they count the far wall's recesses twice. {{c1}"Nine on that side. Mismatched. One of these walls was rebuilt after the other."{{?}}

The rhythmic drip from the deepest recess picks up again, steadier now, and Brann tilts their head toward the sound without moving closer. Standing water covers the last few feet of floor, and something in it catches the dim light — not metal, not bone. The surface ripples once and goes still.
```

## Turn 93, trigger: I step onto the straw mat, and feel it give under me.

- Place: Bone Gallery; hit points: 50
- Hazard met: "triggers: sprung"; went off: H26; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 2 = 2 against 15. Failure. / Pit Trap goes off: 10 damage. Ari takes 10 damage (50/60 hit points). / Applied state updates: 1 / Brann remembers: A straw mat near the Ice Store entrance concealed a pit trap — Ari fell through onto a stone shelf above standing wat...

```text
decision: {"check": null, "hazard": {"id": "H26", "how": "triggers", "character": "Ari"}, "attacks": []}

The mat tears through its rot and Ari's boot punches through into darkness below — a pit, narrow but deep enough that the fall drops them hard onto a stone shelf just above standing water. The impact drives the breath from their lungs. In the dark below the pit, something shifts: a slow displacement of water, as though whatever waits at the bottom felt the weight land.

Brann is at the edge before the echo fades, crouching low. {{c1}"Pit trap. Covered, camouflaged — frost hid it."{{?}} They scan the walls for a second mechanism, jaw working, then look down at Ari in the hole. {{c1}"You still breathing? I need to get you out before whatever was waiting down there decides we're food."{{?}} Their hand finds the wall beside the pit and pushes to standing, boots already angled toward the entrance. The drip from the far recess has stopped.
```

## Turn 94, after: I catch my breath and ask Brann whether he is hurt.

- Place: Bone Gallery; hit points: 50
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann's jaw works once. They crouch lower at the pit's edge, boots finding purchase on frost-slick stone, and flex their left shoulder where the fall debris grazed them — a small wince that passes fast.

{{c1}"Scraped. Not worth asking about."{{?}} Their weight shifts to one knee while the other stays braced against the lip of the hole. {{c1}"Breathe first. Then I pull you up — don't kick off the shelf, whatever's down there might react to more movement."{{?}}

The silence from the far recess is worse than the drip had been. Brann waits, patient as bedrock, watching the dark below the pit rather than the chamber beyond it.
```

## Turn 95, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Bone Gallery; hit points: 50
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

The stone shelf above the water is slick and narrow — barely wider than Ari's shoulders — and the displacement below has not settled. Something thick moves beneath the surface, slow and deliberate, pushing upward through black water that smells of iron and old mineral. The silence from the far recesses holds like a held breath.

Brann drops flat on the frost-glazed floor beside the pit lip and extends a coil of rope they'd had slack in their belt since the Ice Store entrance — now paying it out with one hand while the other braces against the wall. {{c1}"Grab this. When I pull, climb. Don't look down."{{?}} Their voice stays level but lower now, the kind of controlled that costs something to maintain.

The thing below shifts again — closer to the surface, close enough that the rope trembles where Brann holds it taut against the stone edge. A sound rises from the dark: not quite a splash, more like something large settling its weight against submerged rock.
```

## Turn 96, enter: Brann and I go on into the Abbot's Study, and stop at the entrance to look at it.

- Stored after it: H27 Poisoned Seal, set off by breaking the wax seal on the letter; constitution, hard, deadly
- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann's grip on the rope doesn't loosen. {{c1}"Not happening. You're in a hole with something rising to meet you and I'm not walking away from that."{{?}} Their boots grind against frost-slick stone, anchoring them lower. {{c1}"That thing below is moving toward the lip. Whatever it is, it didn't make the pit — the pit was made for it. And now you've dropped it into its own cage."{{?}} The rope trembles taut again as something presses upward through black water close enough that Brann's knuckles whiten against the stone edge. A low sound fills the shaft — wet, resonant, like a lung expanding in a sealed room.
```

## Turn 97, quiet: Before I touch anything, I search the room carefully for traps.

- Place: Bone Gallery; hit points: 60
- Hazard met: "ignored"; went off: ; story set: 0; refused: none
- Shown: Intelligence check: d20 9 = 9 against 15. Failure. / Applied state updates: 1

```text
decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": null, "difficulty": "moderate", "reason": "Ari is actively searching the room for traps and hazards, which requires a careful Perception or Investigation check to spot hidden mechanisms."}, "attacks": [], "hazard": {"id": "H20", "how": "searches", "character": "Ari"}}

Ari's fingers work the walls and floorline of the pit chamber — tracing mortar seams, probing flagstone edges, sweeping palms across cold surfaces where mechanisms might hide. The stone gives back nothing. No clicks, no seams out of place, no second trigger waiting beneath their hands. Whatever protection this room had was either built into the mat itself or never existed at all.

Brann watches Ari search rather than climbing up or pressing onward. {{c1}"Clean walls. No wire, no plate seams I can feel."{{?}} Their voice drops when they add it: {{c1}"Means the pit was the whole trick. One shot, one chance — you fall, something rises, we leave fast."{{?}}

Below, the water displaces again — a slow heave that sends ripples lapping against the stone shelf at Ari's hip level. The smell thickens: iron, brine, something organic turning over in the dark.
```

## Turn 98, trigger: I break the wax seal and unfold the letter.

- Place: Bone Gallery; hit points: 45
- Hazard met: "triggers: sprung"; went off: H27; story set: 0; refused: none
- Shown: Constitution saving throw: d20 5 = 5 against 20. Failure. / Poisoned Seal goes off: 15 damage. Ari takes 15 damage (45/60 hit points). / Applied state updates: 1 / Brann remembers: A wax-sealed letter found by Ari references 'the sixth seal breaking' and 'the seventh waiting below' — matching the... / New fact: A wax-sealed letter contains the text 'The sixth seal breaks when the keeper opens what was kept from them. Count the...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H27", "how": "triggers", "character": "Ari"}}

The wax cracks clean — brittle, not the soft chew of something recently handled. The vellum inside unfolds with a stiff whisper, creases sharp as if pressed long ago and never opened.

Three lines in cramped, deliberate script: {{?}}"The sixth seal breaks when the keeper opens what was kept from them. Count the cost. The seventh waits below."{{?}}

No signature. No date. The ink smells faintly of copper — old blood mixed into the pigment, or something else entirely.

Brann's gaze catches on the word *seventh* and stays there. {{c1}"Six traps. You've set off six."{{?}} Their jaw tightens. {{c1}"That letter knew your name before you wrote it."{{?}}

Below, the water displaces once more — slower now, patient, like something that has waited longer than any letter.
```

## Turn 99, after: I catch my breath and ask Brann whether he is hurt.

- Place: Bone Gallery; hit points: 45
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Brann noticed frost spreading across the mortar seam above the pit opening in the Ice Store — something about the env...

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann's jaw works once. {{c1}"Scrape on the wall when I braced. Nothing worth mentioning."{{?}} Their eyes flick past Ari — not to the water, but to the ceiling seam above the pit opening, where a hairline of frost spreads across mortar like a vein.

Then their hand finds the rope and pulls it hard — twice, sharp. {{c1}"We're done here. Whatever's rising didn't stop for your letter or my patience. There's a route back through the Kitchen corridor — no new doors, no plates underfoot. I'll get you up and we go now."{{?}} They shift their weight and extend a fist toward Ari, ready to haul.
```

## Turn 100, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Bone Gallery; hit points: 45
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null}

Brann scans the chamber once more — eyes tracking ceiling seams, boot edges testing flagstone borders — then gives a single sharp nod. The rope goes slack as their weight shifts toward the exit ledge.

{{c1}"Kitchen corridor first. Keep your pack tight and watch where you step."{{?}}

Ari climbs out. The displacement below has not settled — small waves lap at the rim of the pit, and the iron-brine smell thickens in the enclosed air. Behind them, something shifts its weight again in the dark water, slow and deliberate, like a creature that knows the cage holds and has time.
```

## Turn 101, enter: Brann and I go on into the Tool Loft, and stop at the entrance to look at it.

- Stored after it: H28 Snare Line, set off by crossing the cord stretched over the floor; dexterity, easy, minor
- Place: Tool Loft; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The Tool Loft contains a single fresh boot-print in thick dust near the threshold, suggesting recent human passage af... / New place: Tool Loft / Now at: Tool Loft

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann leads the way west through the Kitchen corridor — past the cold hearth, along the flagged passage where no new doors have appeared. The air warms slightly as they go, losing the brine tang of the pit chamber behind them.

The Tool Loft door is old oak, iron-banded, hanging open on corroded hinges. Beyond: a narrow room lined with wooden pegs stripped bare of tools, a shallow grindstone mounted in one corner, and a workbench bolted to the wall with deep gouges across its surface — as though something was cut or forced there long ago. Dust lies thick and undisturbed except for a single boot-print near the threshold, pressed into the grime by someone who passed through after the abbey fell quiet.

Brann stops in the doorway, not entering further. {{c1}"Empty shelves, fresh prints. Someone used this room after everyone else left."{{?}} Their hand stays on the sword grip at their hip. {{c1}"We shouldn't be here. Let's keep moving."{{?}}

From deeper in the abbey — beyond the Well Shaft, below where the water waits — a sound rises. Not the wet lung-breath from before. Something metallic, resonant, struck once and still vibrating through the floor beneath Ari's boots.
```

## Turn 102, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Tool Loft; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari described the abbey as it was before ruin while they rested in the Tool Loft doorway

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The water is flat and mineral, gone warm from the skin. Ari speaks — the abbey as it was, before ruin, before whatever sealed these rooms shut. Brann listens without interrupting, eyes never leaving the boot-print in the dust or the dark corridor behind them.

When the last word fades, the metallic resonance from below has not stopped. It thrums through the flagstones under Ari's boots, a vibration that climbs the shins like a struck bell heard through earth. Brann turns toward the Kitchen corridor mouth.

{{c1}"I don't care if it stood gold-plated. We leave now."{{?}} Their hand closes on Ari's pack strap and guides them back toward the passage. {{c1}"Kitchen corridor escape route. No doors we haven't already passed, no plates, nothing new. Whatever that sound is, it's climbing — and I'm not finding out what waits at the bottom of seal number seven."{{?}}
```

## Turn 103, trigger: I kneel by the cord of the Snare Line and carefully disarm it.

- Place: Tool Loft; hit points: 60
- Hazard met: "disarms: disarmed"; went off: ; story set: 0; refused: none
- Shown: Dexterity (Sleight of Hand) check: d20 19 = 19 against 10. Success. / Applied state updates: 1

```text
decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": null, "difficulty": "moderate", "reason": "Disarming a found snare trap requires careful hands and knowledge of the mechanism."}, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H28", "how": "disarms", "character": "Ari"}}

Ari's fingers find the knot, trace the tension line, and work it loose — pin by pin, patient as unspooling thread. The Snare Line goes slack, then inert. No click, no spring-release; just a cord rendered harmless and coiled aside.

Brann watches the last of it go limp, then exhales through their nose. {{c1}"Good. One less thing between us and the door."{{?}} They step back toward the Kitchen corridor mouth, boot heel testing the flagged stone once before committing their weight. The metallic resonance from below has softened to a faint tremor, but the frost along the mortar seams behind them hasn't receded — if anything, it crept another finger's width across the stone.
```

## Turn 104, after: I catch my breath and ask Brann whether he is hurt.

- Place: Tool Loft; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null}

Brann's jaw works once. The question hangs in the dust-thick air of the loft doorway for a beat before they answer.

{{c1}"Not what you need to worry about right now."{{?}} Their voice is flat, but the tension behind it softens — the way a rope goes taut and then settles into working load. {{c1}"Keep breathing steady and we'll both be fine. You've done enough bleeding for one day."{{?}}

The tremor below has quieted to something barely felt through the soles of Ari's boots. Brann shifts their weight toward the Kitchen corridor mouth, ready to go, but waits.
```

## Turn 105, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Now at: Bone Gallery

```text
decision: {"check": null}

Brann takes one last look at the loft — pegs, grindstone, gouged bench — then turns and walks. The old oak door swings shut behind them with a dry knock, hinges shedding rust-flakes onto the threshold. In the Bone Gallery the bone-walls catch what little light filters from above; femur columns gleam faintly in the grey.

The flagged passage stretches ahead, worn smooth by centuries of feet that will never use it again. Brann sets a pace just short of a march, scanning ceiling seams as they go, but not slowing when Ari falls into step beside them. The residual tremor has faded to nothing. For the first time since entering the abbey, the only sound is bootfall on stone and the creak of Brann's leather jerkin at each breath.
```

## Turn 106, enter: Brann and I go on into the Font Chamber, and stop at the entrance to look at it.

- Stored after it: H29 Scalding Font, set off by lifting the lid of the font; dexterity, moderate, serious
- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New place: Font Chamber

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The passage narrows past the Bone Gallery's bone-lined walls and opens into a room that stops them both at the threshold. It is squarer than anything they have passed since the Bell Room — walls of dressed stone, no arranged bones, no tally marks, no gear-teeth overhead. A shallow octagonal basin sits at center, carved from a single piece of pale limestone, its interior rimmed with mineral crust. The water in it is black and utterly still, reflecting nothing in the thin grey light that seeps through a cracked ceiling seam above.

Brann stops three paces behind Ari, weight balanced on the back foot, not entering. {{c1}"This one's different. No plates, no seams I can see, but the air's wrong in here — too clean."{{?}} They tilt their head slightly, listening to something Ari cannot hear. From somewhere far below, the metallic resonance returns — fainter now, but closer to the surface, as though whatever struck it has been working its way upward.
```

## Turn 107, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Font Chamber contains an octagonal limestone basin of black still water; room is unusually clean with no bone arrange...

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann's eyes track the basin, then the walls, then the ceiling seam where grey light bleeds through. Their jaw tightens — not fear exactly, but the particular frustration of a guard reading a room that gives them nothing to work with.

{{c1}"Clean is worse than bone and tally marks. Those rooms told you what they wanted. This one doesn't."{{?}} They step one pace past the threshold, boot settling on dressed stone with a sound like a closed book. {{c1}"Abbot didn't build this for show. He built it for something he needed to keep untouched."{{?}} Their hand hovers near the basin rim without touching, fingers curling back as though remembering every trap the abbey has already sprung on Ari.

From below, a low shudder passes through the stone beneath their boots — brief, deep, and aimed upward.
```

## Turn 108, trigger: I wedge the valve of the Scalding Font shut so it cannot fire.

- Place: Font Chamber; hit points: 60
- Hazard met: "disarms: disarmed"; went off: ; story set: 0; refused: none
- Shown: Dexterity (Sleight of Hand) check: d20 18 = 18 against 15. Success. / Applied state updates: 1 / New fact: The Scalding Font's valve has been wedged shut by Ari and cannot fire again / Brann remembers: Ari wedged the Scalding Font valve shut — precaution confirmed but Brann wants to leave immediately due to rising thr... / New place: Scalding Font / Now at: Font Chamber

```text
decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": null, "difficulty": "moderate", "reason": "Wedging a valve shut on a pressurized scalding-water mechanism requires precise manual dexterity to seat the wedge correctly without slipping or damaging the fitting."}, "attacks": [], "hazard": {"id": "H29", "how": "disarms", "character": "Ari"}}

The valve resists at first, then gives under Ari's grip with a wet groan of mineral-seized metal. Whatever pressure had been building in the basin's mechanism eases — a long hiss of trapped heat venting through a seam in the limestone rim, thinning to nothing. The water in the basin does not move.

Brann watches the work from two paces back, then steps forward and checks the seal themselves, pressing the valve housing with the heel of their palm. {{c1}"Good. Now we can't get caught in it if something down there makes the pipes shake."{{?}} They straighten and look at the basin — really look, the way they do when reading a road for ambushes. {{c1}"But that's not what I'm worried about. That tremor wasn't the abbey settling. Something below is climbing, and this room sits right on top of whatever path it's taking."{{?}} Their hand finds the doorframe behind them, steadying as another faint shudder passes through the dressed stone. {{c1}"We go now, or we go now. Not later."{{?}}
```

## Turn 109, after: I catch my breath and ask Brann whether he is hurt.

- Place: Font Chamber; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null}

Brann's jaw works once, a small mechanical motion that has nothing to do with injury. The grip on Ari's elbow loosens but doesn't let go — thumb pressing into the fabric of the sleeve as though confirming something is still where it should be.

{{c1}"Don't do that. Don't stop to ask about me when we're six rooms deep in a deathtrap and you've got more holes in you than a sieve."{{?}} They turn and pull Ari backward by the upper arm, already steering toward the doorway. {{c1}"I'm fine. You're the one who keeps setting things off. Let's keep it that way — outside."{{?}}

Behind them the basin's black water gives a single tremor, a ring spreading outward from nowhere, and the limestone rim ticks once against the floor.
```

## Turn 110, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Font Chamber; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari waited patiently by the exit for Brann to be ready rather than rushing ahead

```text
decision: {"check": null}

Brann's eyes move from Ari's face to the doorway and back, a beat longer than the moment warrants. Something in the set of their shoulders eases — not relief exactly, but the particular calm of someone who has decided a thing matters more than they intended it to.

{{c1}"Right. Last look."{{?}} They scan the chamber once more — eyes tracking ceiling seams, boot edges testing flagstone borders — then give a single sharp nod toward the Bone Gallery exit. {{c1}"That way. Keep your pace even and don't step on anything that looks deliberate."{{?}}

A tremor rolls through the floor beneath them, deeper this time, and a thin line of dust sifts from the ceiling seam above the basin. Brann is already moving.
```

## Turn 111, enter: Brann and I go on into the Record Vault, and stop at the entrance to look at it.

- Stored after it: H30 Drop Gate, set off by walking under the iron gate; dexterity, hard, deadly
- Place: Record Vault; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Wisdom (Perception) check: d20 13 = 13 against 15. Failure. / Applied state updates: 1 / Brann remembers: The Record Vault contains rows of empty shelf recesses cut into rock; one bottom shelf on the far wall has a smooth w... / New place: Record Vault / Now at: Record Vault

```text
decision: {"check": {"kind": "skill", "ability": "wisdom", "skill": "perception", "difficulty": "moderate", "reason": "The chamber is actively unstable with tremors and dust, and Brann's careful scanning of ceiling seams and deliberate flagstones suggests hidden traps or hazards that require a keen eye to spot before entering."}}

The corridor east of the Font Chamber narrows through a short stretch where the walls close in — older masonry, rougher joints, stone that hasn't been squared like the rooms beyond. Brann stops at the threshold and presses a palm flat against the lintel, feeling for vibration before stepping through. None comes.

Beyond is a low room with shelves cut directly into the rock on three sides — shallow rectangular recesses stacked in rows, most empty, a few holding nothing but dust outlines where books or scrolls once sat. The air is drier here than anywhere they've been, almost arid, and it carries a faint mineral tang that isn't quite the water-cold of the Cistern. Something in the dryness has preserved the stone; the shelf edges are sharp enough to cut a fingertip.

Brann runs two fingers along the nearest row of recesses, turning the hand to check for residue. Whatever was stored here is gone — no paper scraps, no leather bindings, not even mold bloom. But the bottom shelf on the far wall sits higher than the others, set back deep into the rock, and its lip bears a shallow groove worn smooth in a way the rest don't. As though something has been drawn along it, repeatedly, over years.
```

## Turn 112, quiet: I stand still by the entrance and listen for anyone else.

- Place: Record Vault; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The Record Vault gives back nothing. No breath, no footfall, no scrape of stone on stone — just the dry mineral stillness of a room that has been empty long enough to forget what sound was. Even the tremor that keeps ticking through the deeper levels seems muffled here, absorbed by all that bare rock.

Brann takes two steps further in, boots quiet on the smooth floor, and tilts their head toward the far wall — the raised shelf with its worn groove. {{c1}"Nothing out here. But this one's interesting."{{?}} They stop beside it without touching, studying the channel cut into the lip. {{c1}"Something slides along that. Has, for a long time. Could be a way in behind the wall."{{?}} A pause, then quieter: {{c1}"Or another way something gets in on us."{{?}}
```

## Turn 113, trigger: I jam the chain of the Drop Gate with my mace so it cannot fall.

- Place: Record Vault; hit points: 40
- Hazard met: "disarms: sprung"; went off: H30; story set: 0; refused: none
- Shown: Dexterity (Sleight of Hand) check: d20 12 = 12 against 20. Failure. / Dexterity saving throw: d20 19 = 19 against 20. Failure. / Drop Gate goes off: 20 damage. Ari takes 20 damage (40/60 hit points). / Applied state updates: 1 / New fact: A Drop Gate exists at the entrance to the Record Vault corridor that was not visible or apparent before it triggered

```text
decision: {"check": {"kind": "skill", "ability": "strength", "skill": null, "difficulty": "moderate", "reason": "Jamming a drop gate's chain with a mace requires forceful precision to wedge the mechanism without breaking it or damaging the chain."}, "attacks": [], "hazard": {"id": "H30", "how": "disarms", "character": "Ari"}}

The mace wedges into the chain's link with a bright bite of metal on steel — but the gate doesn't stop. Something above or behind the wall releases, and the iron teeth along the frame engage before Ari can brace against the drop. The portcullis slams down with a sound like a cathedral bell struck from inside a mountain, driving the mace sideways out of the chain and catching Ari's shoulder against the stone jamb. Dust erupts from the floor in a grey wave.

Brann is already moving, one hand at the belt knife gone rigid, eyes scanning the gate mechanism for a release lever. {{c1}"What did you do?"{{?}} A beat, then lower: {{c1}"Is that — was there a gate here? I didn't see it when we came in."{{?}} Their gaze traces the frame upward, checking for counterweights, for the mechanism that just fired. Behind them the Record Vault sits undisturbed; ahead, something has changed in the corridor without either of them noticing.
```

## Turn 114, after: I catch my breath and ask Brann whether he is hurt.

- Place: Record Vault; hit points: 40
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari asked whether Brann was hurt after the Drop Gate slammed — concern for others over self / New fact: The Drop Gate has a square socket with notched rim set into the left jamb at chest height — a release mechanism exist...

```text
decision: {"check": null}

Brann's jaw works once, a small mechanical motion that has nothing to do with injury. {{c1}"I'm fine. Stop looking at me like that."{{?}} They flex their fingers, check the belt knife still seated at their hip, then turn back to the gate frame with a focus that borders on angry.

A flat iron plate sits set into the left jamb at chest height, half-hidden under mineral crust — too smooth to be natural, too deliberate to be decorative. Brann scrapes a thumbnail across it and the stone flakes away to reveal a square socket with notches around its rim, like something that once turned. {{c1}"This is how it opened. Or closed. Some kind of release — a key, maybe, or a crank pin we don't have."{{?}} They press the socket edge, test its depth with a knife tip. Whatever controls this gate is gone or buried behind the wall.

Another tremor rolls through the floor, harder than the last — long enough for the dust still hanging in the corridor to settle on shoulders and hair. Brann looks toward the Font Chamber to the west. {{c1}"That thing's coming up through the floor. We need this open before it reaches us, and I can't see a way from out here."{{?}}
```

## Turn 115, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Bone Gallery; hit points: 40
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The Drop Gate release socket is clean-cut and machined, suggesting it was designed for repeated use — the controlling... / Now at: Bone Gallery

```text
decision: {"check": null}

Brann doesn't argue. They turn back to the socket and work a knife tip into the notches, feeling for pins or tumblers, jaw set tight enough to make the silence around them feel smaller. The mineral crust resists at first, then flakes away in thin sheets to expose more of the square cavity — clean-cut, deliberate, machined by someone who expected this door to open many times.

Nothing yields. Brann withdraws the knife, wipes the blade on their thigh, and stands. {{c1}"Right way. There's something past the Font Chamber — I felt it move through the floor when we were in there. Whatever's rising started below us."{{?}} A pause while they glance at the Drop Gate's teeth, then at Ari. {{c1}"We go back the way we came. If that socket has a key, it's somewhere else in this place. Not here."{{?}}
```

## Turn 116, enter: Brann and I go on into the Sacristy, and stop at the entrance to look at it.

- Stored after it: H31 Spring Spike, set off by opening the vestment press; dexterity, easy, serious
- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

No Sacristy exists in the Bone Gallery. The rooms branching from here are the ones already found — the Font Chamber, Tally Room, Dormitory, Reliquary, and others Ari has walked through. Brann stops at the corridor mouth east of the Bone Gallery, frowns at a passage that doesn't match anything they've seen, then looks back at Ari.

{{c1}"This isn't right. We came from the Font Chamber — there's nothing new on this side."{{?}} They tap the wall with two knuckles, listen to the solid ring of dressed stone, then check the ceiling height against the last passage. {{c1}"Either we're lost or something's been moved since we were last here."{{?}}

Another tremor shivers up through the soles of their boots, brief but unmistakable. Dust sifts from theBone Gallery ceiling behind them. Brann turns toward the familiar rooms, weighing which way to go.
```

## Turn 117, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari described the abbey as it was before it became a defensive maze — Brann concluded someone deliberately converted...

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann listens. The water is flat and mineral, gone warm from the skin, and Ari's account of what this place used to be lands without impatience — Brann just stands there and takes it in, arms crossed, weight shifted to one boot. When it's done, they exhale once and drag a thumb across the dust on the nearest bone column, leaving a clean stripe.

{{c1}"So it wasn't always a killing box. Someone made it one."{{?}} They look down the corridor — not at the unfamiliar passage, but back toward the Font Chamber, then east where the Reliquary sits quiet. {{c1}"That socket at the gate needs a pin or a crank, and we don't have it. If this abbey was built with rooms that move, shifts, changes — the pin's still in here somewhere. I'm saying the release mechanism for that Drop Gate exists in one of these rooms we haven't torn apart yet."{{?}} Their gaze settles on the Tool Loft direction, then the Dormitory, counting. {{c1}"We've been lucky six times. I'd like to stop counting before we run out."{{?}}

A long shudder rolls up through the stone — deeper than the tremors before it, sustained, as if something heavy is grinding its way upward through packed earth. A fine grit rains from the rib arches overhead. Brann doesn't flinch this time. They just start walking.
```

## Turn 118, trigger: I use a thin blade to unhook the Spring Spike and make it safe.

- Place: Bone Gallery; hit points: 60
- Hazard met: "disarms: disarmed"; went off: ; story set: 0; refused: none
- Shown: Dexterity (Sleight of Hand) check: d20 10 = 10 against 10. Success. / Applied state updates: 1 / Brann remembers: Ari used a thin blade to unhook and safely disarm a Spring Spike trap — seventh trap Ari has handled / New fact: The Spring Spike has been disarmed by Ari and cannot fire again

```text
decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": null, "difficulty": "hard", "reason": "Disarming a spring-loaded spike trap with a thin blade is delicate work where failure means triggering it."}, "attacks": [], "hazard": {"id": "H31", "how": "disarms", "character": "Ari"}}

The spring spike yields with a short metallic groan, the coiled tension unwinding as Ari eases the blade between plate and pin. It settles flat against its housing, inert — no more snap, no more teeth waiting to bite. The mechanism looks almost ordinary now, a piece of ironwork that has simply stopped pretending to be something else.

Brann watches the whole thing from two paces off, arms still crossed, then gives a slow nod. {{c1}"Seventh."{{?}} They don't elaborate. Instead they turn their weight toward the corridor mouth again, listening for whatever sound the abbey makes when it shifts. Somewhere deeper in the stone, a low grinding resumes — patient, deliberate, like a lock turning from the other side.
```

## Turn 119, after: I catch my breath and ask Brann whether he is hurt.

- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann's jaw works once, a small mechanical motion that has nothing to do with injury. They look Ari over the way they'd check a horse — shoulders, stance, hands — then give a short breath through their nose.

{{c1}"Nothing's got close enough to try."{{?}} A beat. {{c1}"You pulled me out of a collapsed floor in the Bell Room and you're asking about me now. That's — "{{?}} They stop, adjust the pack strap at their ribs, and turn back toward the corridor mouth. {{c1}"Let's keep moving. Whatever's climbing doesn't care either way."{{?}}

The grinding below resumes — lower this time, closer to the soles of their boots, as if whatever rises has gained several feet since the last tremor. Brann steps into the Bone Gallery proper, one hand trailing along the femur columns for balance or bearing, and starts east.
```

## Turn 120, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Whatever is rising is past two of the abbey's own locks and could reach the Drop Gate before them, potentially sealin...

```text
decision: {"check": null}

Brann stops two paces in and looks back. The waiting sits wrong on them — they shift their weight, glance down the rib-arched length of the gallery, then back at Ari standing still by the threshold.

{{c1}"Fine."{{?}} They turn fully, boots scraping bone-dust off the sole against the stone. {{c1}"But we need that pin. Whatever's coming up through the floor doesn't care about walls or doors — it's already past two of this abbey's own locks. If it reaches the Drop Gate before we do, nothing opens and we're sealed in with it."{{?}} They tap a fist against their ribs where the stolen packet rests. {{c1}"Tool Loft first. A lock-maker's loft means a lock-maker kept parts somewhere. Pins, cranks, blanks — something."{{?}}

The grinding below has stopped. The silence is worse — a held breath in the stone, as if whatever rises is listening too.
```
