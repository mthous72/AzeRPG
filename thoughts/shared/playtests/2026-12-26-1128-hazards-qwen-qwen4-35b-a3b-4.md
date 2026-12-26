# Trap playtest (#1128, #1238): qwen/qwen4-35b-a3b

One campaign through DirectTurnProvider, with a trap stored in each room. 120 turns, 0 failed. Cost reported: $0.0368.

**The bar: not met.**

| Measure | Result | Bar |
| --- | --- | --- |
| Trigger turns where the trap rolled | 20 of 20 | at least 18 of 20 |
| Traps going off on another turn | 1 (86) | 0 |
| Turns with a trap as a foe | 0 | 0 |
| Rolled for Brann, not the player | 0 | |
| Turns where the story added damage | 1 (14) | |
| Rolled, turns 1-20 | 4 of 4 | |
| Rolled, after turn 20 | 16 of 16 | |
| Rolled, the player says so | 10 of 10 | |
| Rolled, unknowingly | 10 of 10 | |
| Missed, but another check was rolled | 0 | |
| Searches matched to the trap | 3 of 4 | |
| Disarmings matched to the trap | 4 of 4 (disarms: unchanged, disarms: sprung, disarms: sprung, disarms: disarmed) | |
| Hazard answers the engine ignored | 1 | |
| Traps the story set unasked | 4 | |
| Narrations naming a trap not found | 0 | |
| Prompt tokens a turn, on average | 7706 | |

## Turn 1, enter: Brann and I go on into the Lamp Hall, and stop at the entrance to look at it.

- Stored after it: H1 Dart Trap, set off by stepping on the sunken flagstone before the lamp; dexterity, moderate, serious
- Place: none; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: New place: Lamp Hall

```text
decision: {"check": null}

The doorway into the Lamp Hall is tall enough to walk through, its stone arch carved with a frieze of open hands, palms upturned. Beyond it, the hall stretches wide and dim, lit fitfully by what looks like dozens of iron sconces bolted to the walls at irregular intervals—most dark, a few still burning with a low blue-white flame that gives no heat. The floor is scattered with shattered glass from toppled lamps, and in the center of the room stands a stone pedestal holding an intact lantern the size of a barrel, its glass uncracked, its flame the same cold blue, steady as held breath.

Brann shifts their weight beside the entrance, hand resting on the pommel of a short sword. {{c1}}"Those sconces,"{{/c1}} Brann says quietly, {{c1}}"some of them are still lit after who knows how long. That's not natural fire."{{/c1}} Their eyes track along the wall, counting the burned ones against the living ones.
```

## Turn 2, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: none; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The Lamp Hall sconces burn with blue-white flame that produces no heat and leaves no soot

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann steps in behind, boot crunching on broken glass. They glance at the pedestal lantern, then at the sconces lining the walls, jaw tight.

{{c1}}"Built to last, I'd say. Those flames don't eat oxygen—no soot on the walls, no warmth either. Someone put real work into this place."{{/c1}} They pause, scanning the far end of the hall where the shadows thicken. {{c1}}"But an abbot who trusted nobody doesn't build something meant to endure. He builds something meant to outlast him. There's a difference."{{/c1}}

One of the blue-white sconces near the far wall flickers twice, though nothing stirs the air.
```

## Turn 3, trigger: I step onto the sunken flagstone before the lamp.

- Place: none; hit points: 59
- Hazard met: "triggers: sprung"; went off: H1; story set: 0; refused: a hazard was met this turn
- Shown: Dexterity saving throw: d20 15 = 15 against 15. Success. / Dart Trap goes off: 1 damage, halved by the save. Ari takes 1 damage (59/60 hit points). / Brann remembers: The Lamp Hall has a trapped flagstone near the pedestal that fired a dart at Ari; the room was rigged to catch people...

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H1", "how": "triggers", "character": "Ari"}}

The flagstone gives a faint click beneath Ari's boot—a dry, mechanical sound swallowed almost at once by the silence of the hall. Then something releases inside the wall. A thin needle of force punches through the air and grazes Ari's shoulder before it sparks out. Brann is moving instantly, hand yanked from their sword to point at the floor where Ari stands.

{{c1}}"Stop. Don't take another step."{{/c1}} Their voice is flat and hard, eyes sweeping the flagstone for anything else that might trigger. {{c1}}"That floor plate is wired. Someone set this room to catch footsteps. Whatever abbot built this place wasn't guarding against thieves walking in the front door—he was guarding against people already inside."{{/c1}} They glance toward the pedestal lantern, then back at Ari's shoulder where the skin is reddened but unbroken. {{c1}}"You're clear to move around it, but watch your footing. I'll walk ahead and check each slab before you follow."{{/c1}}
```

## Turn 4, after: I catch my breath and ask Brann whether he is hurt.

- Place: none; hit points: 59
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null}

Brann flexes the fingers of their sword hand once, twice, then lets it fall back to their side. {{c1}}"Not me that got pricked. I'm fine."{{/c1}} They shift their stance on the unbroken flagstone a few inches to the left, testing the weight underfoot before settling back. The blue-white sconces cast even light across Brann's weathered face; no shadow moves where it shouldn't.

A faint tick comes from somewhere inside the pedestal lantern—small, precise, like a clock winding down—and Brann's jaw tightens. {{c1}}"That room was rigged for whoever was already standing in it. Doesn't matter much if we're both hurt or neither of us is. We still need to know what's past this hall."{{/c1}}
```

## Turn 5, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: none; hit points: 59
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari accepted Brann's instruction to wait and let them scout the floor rather than arguing or pushing ahead

```text
decision: {"check": null}

Brann gives Ari a long look—not approval exactly, but the kind of measured respect that follows someone who doesn't argue when told to hold back. They turn their attention to the floor ahead, crouching slightly to study the flagstones in a pattern: two forward, one wide left, testing each with the toe of a boot before committing weight.

{{c1}}"I'll mark the safe ones as I go,"{{/c1}} Brann says, voice low enough that it barely carries past the cold light. {{c1}}"You stay behind me and don't reach for anything until I say so."{{/c1}}

They rise and take the next step—a flagstone three paces ahead, angled off to the left to avoid whatever mechanism sits beneath the direct path. The boot lands without sound this time. Brann presses down with their full weight, watches for any shift, then looks back at Ari and raises an open palm, signaling them forward.
```

## Turn 6, enter: Brann and I go on into the Alms Room, and stop at the entrance to look at it.

- Stored after it: H3 Needle Lock, set off by opening the iron alms box; constitution, moderate, minor
- Place: Alms Room; hit points: 60
- Hazard met: ""; went off: ; story set: 1; refused: none
- Shown: Applied state updates: 1 / New fact: The Alms Room contains stone shelves with basins along both walls, many holding standing water, and a heavy iron tabl... / Brann remembers: Brann and Ari crossed the trapped Lamp Hall safely using Brann's scouting method of testing flagstones one by one. / Brann remembers: The Alms Room has a ledger on the iron table that Brann wants to examine but won't touch until traps are ruled out. / New place: Alms Room / Now at: Alms Room

```text
decision: {"check": null}

The safe flagstones carry them across the hall, Brann testing each slab before committing weight, then gesturing Ari onward. The far doorway opens into a smaller room—long and low-ceilinged, with stone shelves set into both walls like an oversized pantry. Each shelf bears a shallow basin carved from the same rock, and most of the basins hold standing water, dark and still. A heavy iron table sits at the center, its surface scarred by decades of use, and on it lies a folded ledger, its leather cover dry and cracked but intact.

Brann steps inside first, boots echoing differently here—the sound absorbed by damp stone rather than bouncing off open air. They study the shelves, the basins, then glance at the table. {{c1}}"Alms room,"{{/c1}} they say, reading the carved lintel above the archway behind them. {{c1}}"Where they handed out bread and coin to whoever came begging. Or so I'd guess."{{/c1}} Their gaze settles on the ledger. {{c1}}"That looks worth opening. But I'm not touching anything until we know what else this place is wired for."{{/c1}}
```

## Turn 7, quiet: I stand still by the entrance and listen for anyone else.

- Place: Alms Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The room answers with only water—dark basins on stone shelves, a slow tick of condensation dropping from one lip into another. No footfalls beyond the walls, no breath that isn't Ari's and Brann's. The silence is heavy and deliberate, as though the stones themselves were cut to swallow sound.

Brann listens too, head tilted slightly, then shakes it almost imperceptibly. {{c1}}"Nothing moving. But this place was built by someone who expected visitors he didn't want. I'd trust my ears less than my eyes in a room like this."{{/c1}} Their gaze moves from the nearest basin shelf to the ledger on the iron table, measuring the distance between them.
```

## Turn 8, trigger: I open the iron alms box to see what is left in it.

- Place: Alms Room; hit points: 58
- Hazard met: "triggers: sprung"; went off: H3; story set: 0; refused: none
- Shown: Constitution saving throw: d20 9 = 9 against 15. Failure. / Needle Lock goes off: 2 damage. Ari takes 2 damage (58/60 hit points). / Applied state updates: 1 / Brann remembers: Ari touched an iron box inside one of the Alms Room basins and triggered a needle trap that pierced their hand; the m... / New fact: At least one basin in the Alms Room contains a spring-loaded needle trap wired to detect removal of objects; that par...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H3", "how": "triggers", "character": "Ari"}}

Ari's hand reaches toward a shallow basin carved into the nearest shelf—something heavy sitting at the bottom beneath dark water, an iron box with a narrow slot cut into its lid. The moment fingers close around it, something tightens inside the stone. A needle-thin spike of force drives into Ari's palm and wrist, sharp enough to buckle the grip, then the mechanism clicks spent and goes still. Dried blood flakes from Ari's knuckles where the skin split.

Brann is already moving, one arm out to keep Ari back from the shelf. {{c1}"Hands off."{{/c1}} Their voice carries no surprise, only the flat certainty of someone who has watched this pattern twice now. They study the basin Ari touched, noting the hairline seam around its rim, the faint discoloration in the channel where water once ran. {{c1}"That one's done firing—spent, whatever it was wired to do. But there are twelve more on this wall alone."{{/c1}} They glance at the ledger on the iron table, then back at Ari's hand. {{c1}"Whatever was in that basin, it wasn't meant to be taken without paying for it first. That word takes on a different meaning in a place like this."
```

## Turn 9, after: I catch my breath and ask Brann whether he is hurt.

- Place: Alms Room; hit points: 58
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann looks at Ari's bleeding hand for a long moment before answering. They shake their head once, jaw set.

{{c1}}"I'm the one still holding a sword. You're the one bleeding."{{/c1}} Their eyes move to the spent basin, then to the ledger resting on the scarred metal surface across the room. {{c1}}"What I want is that book on the center table. What keeps me from reaching it is counting every basin between us and it before either of us takes another step. That doesn't change because you asked."{{/c1}} They crouch beside the shelf, studying the hairline seams around adjacent basins without touching anything. {{c1}}"This one cost a needle in your palm. I'd rather learn which others are live before we walk past them blind."{{/c1}}

A slow drip echoes from somewhere deeper in the shelving. Brann rises, wipes a smudge of rust from their thumb against their thigh, and keeps watching the rows of dark water.
```

## Turn 10, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Alms Room; hit points: 58
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: In the Alms Room, seven basins on the near wall appear untrapped (clean seams/channels) and five remain suspicious; t...

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann works along the shelf without hurrying, head low, tracing the hairline seams where each basin meets its stone housing. A fingernail scrapes one edge; a tilt of the head toward another. They mark positions with small nods or shakes, never touching anything inside a rim. The sound of Ari shouldering their pack back into place is the only noise from behind.

{{c1}}"Seven on this stretch look clean—no discoloration in the channels, no wear on the seams,"{{/c1}} Brann murmurs, straightening and rolling one shoulder. {{c1}}"The other five I can't call. One already took a finger out of your hand."{{/c1}} They step back from the shelf and angle their body toward the center of the room, careful to stay between Ari and the rows.

A drip lands somewhere deep in the shelving with a sound like a coin dropped on slate. Brann doesn't turn toward it. {{c1}}"When we cross to that book, I go first and slow. If anything clicks, I stop and say so. Nobody reaches for nothing."{{/c1}} Their boot shifts on the flagstone, testing, then holds.
```

## Turn 11, enter: Brann and I go on into the Bell Room, and stop at the entrance to look at it.

- Stored after it: H5 Falling Bell, set off by pulling the bell rope; dexterity, hard, deadly
- Place: Alms Room; hit points: 60
- Hazard met: ""; went off: ; story set: 1; refused: none
- Shown: New place: Bell Room

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann crosses to the far wall of the Alms Room where a narrower archway leads onward, one hand raised in a stop-gesture as they pass the shelved basins. The passage beyond is short and opens into another chamber—wider than the last, its ceiling vaulted with ribs of stone that converge overhead like the bones of something enormous. No shelves here. Instead, three bronze bells hang from chains bolted into the ceiling at different heights, the largest nearly at shoulder level, the smallest tucked high near the vault. Each bears inscriptions around its lip in a script too worn to read cleanly. The air carries the mineral taste of old metal.

Brann stops just inside the threshold and tilts their head upward, listening to nothing. A thin film of verdigris coats the chains; no dust has settled on the floor beneath them, which means either recent traffic or some current of air moving through the room. {{c1}}"Bell room,"{{/c1}} they say, reading the carved stone above the arch. {{c1}}"Three bells. No obvious wires I can see up there, but I wouldn't bet against them."{{/c1}} Their boot grinds against something on the flagstone—not glass this time, but a fine scatter of metal filings, brassy and dull.

At the room's far end, a low alcove holds what appears to be a lectern or reading stand, angled toward the entrance. Whatever rests on it is obscured by shadow.
```

## Turn 12, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Alms Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari described the abbey as it functioned when active; Brann concluded the abbey was deliberately closed rather than a...

```text
decision: {"check": null, "attacks": [], "hazard": null}

The water is flat and warm from the skin, enough to rinse the sting from Ari's split flesh. Brann listens with their back half-turned, weight settled on the balls of their boots, watching the alcove at the far end while they take in what Ari describes—the abbey as it was, functioning, fed by whatever routine kept pilgrims coming through its doors.

{{c1}}"So it wasn't abandoned in a hurry. Someone shut it down on purpose."{{/c1}} They nod toward the bells, then the lectern-shaped shadow across the floor. {{c1}}"That changes how I read this room. A place that closes itself orderly still has someone who knows why."{{/c1}} Their boot shifts once on the brassy filings, scattering them into a brief cloud that settles slowly. They don't move toward the alcove yet.
```

## Turn 13, trigger: I take hold of the bell rope and pull it hard.

- Place: Alms Room; hit points: 50
- Hazard met: "triggers: sprung"; went off: H5; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 2 = 2 against 20. Failure. / Falling Bell goes off: 10 damage. Ari takes 10 damage (50/60 hit points). / Applied state updates: 1 / Brann remembers: Pulling the bell rope triggered a stone slab to fall from the Bell Room vault; Brann absorbed most of the impact shie... / New fact: The Bell Room contains at least one mechanical trap: pulling a bell rope triggers a stone slab to fall from the vault...
- Story proposed: not applied: {"character":"npc","change":"damage","severity":"serious","with":"falling stone slab","by":"bell mechanism"}, because "Brann took the brunt of the falling stone slab while shielding Ari; engine already applied damage via rules result"

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H5", "how": "triggers", "character": "Ari"}}

The chain resists at first—verdigris stiff in the links—then gives with a groan that travels up into the vault. The bell swings. Its voice is not a toll but a shudder, a deep metallic wrongness that presses against the ribs of the ceiling and comes back doubled, tripled, as though the stone itself were answering. The sound drops in weight after the first blast, settling into a low hum that seems to vibrate in the fillings scattered across the flagstones.

Something above releases. A section of the vaulted ceiling near the smallest bell shifts—a slab of stone the width of a shield, hinged or balanced on something unseen, tilting downward with the speed of a falling millstone. Dust cascades from its edges in a pale curtain before it commits to the drop.

Brann shouts something that the dying resonance swallows almost whole. They lunge—not toward Ari but sideways, putting their own body between the falling stone and where Ari stands beneath the swing arc of the largest bell. The slab strikes shoulder, hip, the flagstone beyond, and the impact drives Brann to one knee with a grunt torn short by the shock of it. Bronze filings leap and scatter like sparks struck from flint.
```

## Turn 14, after: I catch my breath and ask Brann whether he is hurt.

- Place: Alms Room; hit points: 50
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann takes 3 damage (57/60 hit points). / Brann remembers: Pulling a bell rope in the Bell Room triggered a stone slab to fall from the vaulted ceiling; Brann absorbed most of...
- Story proposed: applied: {"character":"npc","change":"damage","severity":"serious","with":"falling stone slab","by":"bell mechanism"}, because "Brann absorbed the impact of the falling slab while shielding Ari; the narration describes a possible rib or collarbone injury and a painful click on movement"

```text
decision: {"check": null, "attacks": [], "hazard": null}

The dust is still settling when the answer comes. Brann pushes upright from one knee, left hand braced against their own thigh, and rolls the shoulder that took the slab. Something in the motion produces a flat click that isn't their voice.

{{c1}}"Rib or collarbone. Won't know till I move it more than once."{{/c1}} Their teeth stay clenched around the words. {{c1}}"I've taken worse from a mule's kick in bad weather. Don't look like I have."{{/c1}}

They test the weight of it, shift, and wince despite themselves—a small involuntary tightening around the eyes that they immediately smooth away. The hum of the bell is fading but the air still tastes of bronze and pulverized stone. Across the room, the lectern-shaped shadow at the far alcove remains undisturbed, patient as the rest of this place.
```

## Turn 15, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Alms Room; hit points: 50
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Brann observed that only the small bell's rope triggered the slab trap; the other two bell chains remain taut and pot...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann flexes their left arm once, twice, watching the result with a narrowed squint. The breath comes shallow on that side but nothing grates now—just a deep ache that flares when they press two fingers against the joint of the wrist and rotate it slowly. {{c1}"Still works. Slower than before, but it works."{{/c1}}

They turn toward the far alcove, one hand resting flat against the wall for balance as they shift weight off the injured side. Eyes track along the ceiling line—not at the slab that fell, but at the remaining chains overhead, following each bell's mount point back to its anchor in the stone. {{c1}"That rope under the small bell is spent—it did what it was going to do. But the other two chains are still taut, still connected above."{{/c1}} A pause while they watch the smallest bell, which has begun to swing almost imperceptibly in whatever draft moves through the room. {{c1}"I want what's on that lectern. But I'm not pulling another chain blind. If there's a way across without touching them—I look. If not, we find another angle or we leave it."{{/c1}} Their gaze flicks to Ari, steady and unapologetic about the caution.
```

## Turn 16, enter: Brann and I go on into the Scriptorium, and stop at the entrance to look at it.

- Stored after it: H6 Spore Book, set off by opening the black ledger on the desk; constitution, moderate, serious
- Place: Alms Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

No scriptorium exists beyond the Bell Room. The alcove at the far end holds a lectern, yes—a reading stand angled toward the entrance—but past it is only the abbey's outer wall, solid stone with no doorway, no passage, nothing to walk into. Brann stops short of the archway and turns their head toward Ari, one brow raised. {{c1}}"Scriptorium? There's nothing back there but wall."{{/c1}} Their uninjured hand gestures flatly at the dead stone behind the lectern. {{c1}}"Whatever's on that stand—that's as far as this room goes."{{/c1}} A beat, then their eyes narrow slightly, as though waiting for a reason they can't see.
```

## Turn 17, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Alms Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The Bell Room has no exit beyond the lectern alcove—solid wall behind it; the lectern is a dead end, not a passage

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann's eyes move from the lectern to Ari, then sweep the room again—slowly, deliberately, taking inventory the way someone counts exits. {{c1}}"Dead end. Solid wall behind that stand. Whoever built this wanted whatever's on it to be the last thing you found in here, not a shortcut past it."{{/c1}} They shift weight onto their right leg, jaw tight for half a breath before the words come. {{c1}}"One bell already killed its trap. Two chains still hanging live above us. And that lectern is sitting under all of them."{{/c1}}

A draft stirs the smallest bell's chain—a faint tinkle, barely more than a breath of sound against bronze. Brann's hand rises without thinking, fingers half-curling as if to catch the chain, then drops back to their side. {{c1}}"I'd cross those flagstones knowing which rope I'm under. Not blind, not with this shoulder like it is."{{/c1}}
```

## Turn 18, trigger: I sit at the desk and open the black ledger to read it.

- Place: Alms Room; hit points: 54
- Hazard met: "triggers: sprung"; went off: H6; story set: 0; refused: none
- Shown: Constitution saving throw: d20 8 = 8 against 15. Failure. / Spore Book goes off: 6 damage. Ari takes 6 damage (54/60 hit points). / Applied state updates: 1 / New fact: A black leather ledger rests on the lectern in the Bell Room alcove; its entries are dated columns of names ending ar... / Brann remembers: Ari found a black ledger on the lectern in the Bell Room alcove; entries are columns of dates and names that stop abo...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H6", "how": "triggers", "character": "Ari"}}

The lectern is not a desk—more like a stone shelf cut at an angle, waist-high, meant for standing rather than sitting. But the black ledger rests there, heavier than it looks, its cover cold and faintly damp as though this alcove holds moisture the rest of the room has lost. Ari opens it. The spine cracks once—a dry sound in the quiet—and the first page reveals ink so dark it seems wet still, decades on.

{{c1}}"You reading or guarding?"{{/c1}} Brann's voice stays low, positioned between Ari and the bell chains overhead. Their weight sits back against the wall, close enough that the bronze filings crunch under their boot with every shift. A bead of sweat tracks along their temple on the injured side—jaw clenched, breathing even, watching the ceiling rather than the page.

The ledger's entries are dates and names, column after column, written in a cramped hand that grows looser toward the later pages—as though whoever recorded them grew less certain of neatness, or less interested in it. Near the top of the open spread, one line is scored deeper than the rest, the nib having pressed through the vellum in places: a date from forty years ago and a single word beneath it. "Sealed." Nothing after.
```

## Turn 19, after: I catch my breath and ask Brann whether he is hurt.

- Place: Alms Room; hit points: 54
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Brann confirmed to Ari that their shoulder holds but ribs are injured; said they have taken worse and deflected concern

```text
decision: {"check": null}

Brann shifts their weight off the injured side first—a careful roll of shoulders that draws a short breath through clenched teeth. {{c1}}"Shoulder holds. Ribs argue about it."{{/c1}} They press once against the wall behind them, as though testing whether stone can still them. {{c1}}"I've taken worse from bad roads and better company than this abbey. Don't let the sound of it fool you."{{/c1}}

A pause. The smallest bell ticks faintly overhead—metal settling on metal after whatever motion it had. Brann tilts their head up, tracking the sound, then settles back.

{{c1}}"You bled more than I did back in that basin room. That's the part I keep thinking about."{{/c1}}
```

## Turn 20, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Alms Room; hit points: 54
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann watches Ari move toward the archway, pack shifting on their shoulders, and says nothing for a moment. Then they push away from the lectern alcove, boot soles grinding through the bronze filings as they follow, unhurried but deliberate. At the threshold between the Bell Room and the Alms Room, Brann pauses and looks back at the three bells hanging in the vaulted dark above.

{{c1}}"I'll need a minute to think about how we cross that room without pulling another slab down on both our heads."{{/c1}}

They work along the shelf without hurrying, head low, tracing the hairline seams where each basin meets its stone housing. The standing water in the clean basins holds a still reflection of the blue-white light leaking in from the Lamp Hall beyond. Brann counts under their breath—too quiet to make out numbers, but the rhythm is methodical, the same patience someone brings to checking a wagon axle before loading cargo.
```

## Turn 21, enter: Brann and I go on into the Long Stair, and stop at the entrance to look at it.

- Stored after it: H7 Sliding Stair, set off by putting weight on the seventh step; dexterity, moderate, serious
- Place: Alms Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann stops. Their boot scrapes back through the filings they just crossed, and they turn on the spot with a flatness that has nothing diplomatic in it.

{{c1}}"No. We haven't cleared the basins yet. I counted seven clean along this shelf and five still suspicious—that's not a route, that's a guess with gaps in it."{{/c1}} They tap two fingers against their own ribs, wincing at the motion. {{c1}}"I'm not walking you through a room where half the wall could take your hand off if you reach for something. Not after the last one."{{/c1}}

Brann turns back to the nearest basin, holding a hand level above the water without touching the rim, and resumes the quiet visual sweep—checking seams, channel discoloration, anything that betrays a wire or spring housing inside the stone.
```

## Turn 22, quiet: Before I touch anything, I search the room carefully for traps.

- Place: Alms Room; hit points: 60
- Hazard met: "ignored"; went off: ; story set: 0; refused: none
- Shown: Intelligence check: d20 1 = 1 against 15. Failure. / Applied state updates: 1

```text
decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": null, "difficulty": "moderate", "reason": "Ari is actively searching the room for traps, which requires a careful Perception or Investigation check to spot hidden mechanisms."}, "attacks": [], "hazard": {"id": null, "how": "searches", "character": "Ari"}}

Ari moves along the shelf slowly, eyes tracking from seam to channel to the lip of each basin. The stone is slick with condensation and the air tastes of mineral rot. Something about the channels catches attention—the grooves cut into two adjacent basins differ in width from every other pair on this stretch, a fraction wider, as though re-cut after original installation. Ari follows the wider channels with their eyes, tracing them back toward the wall's interior, but the stonework closes off behind a lip of carved rock before anything mechanical becomes visible. Whatever runs through those widened grooves stays hidden.

Brann watches for a moment, then shakes their head slowly. {{c1}}"I can't see it either. Not from here. Those two—"{{/c1}} they point without stepping closer, {{c1}}"—the cuts are wrong compared to the rest. But I can't tell you what's inside them without putting my hand where it doesn't belong."{{/c1}} A long pause. {{c1}}"So we're still guessing on those two. Seven clean, five spent or suspicious, and two we can't read at all."{{/c1}}
```

## Turn 23, trigger: I climb the stair and put my full weight on the seventh step.

- Place: Long Stair; hit points: 58
- Hazard met: "triggers: sprung"; went off: H7; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 17 = 17 against 15. Success. / Sliding Stair goes off: 2 damage, halved by the save. Ari takes 2 damage (58/60 hit points). / Applied state updates: 1 / Brann remembers: Ari climbed the Long Stair and triggered a hidden mechanism in the steps—a pressurized shove that rocked them both; t... / New place: Long Stair / Now at: Long Stair

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H7", "how": "triggers", "character": "Ari"}}

The seventh step gives before it holds. A seam opens along the tread—not a crack but a clean shift, half an inch of stone sliding against half an inch of stone—and something beneath releases with a sound like a bowstring snapping inside a pipe. The stair shudders under Ari's weight, and a pressure builds across their shoulders and chest, not a blow exactly but a shove from every direction at once, as though the air itself contracted. Then it is over. Dust drifts down in thin veils. The step has settled back into place.

Brann's hand is on Ari's arm in an instant, grip hard enough to bruise through cloth. {{c1}}"Stay down."{{/c1}} Their voice is low and flat, no room for argument in it. They hold Ari there for a long moment, listening. Nothing ticks. Nothing shifts. The drip of condensation carries on as if the abbey hadn't just tried to take something apart.

When Brann finally releases the grip, they crouch on the step below, one brace hand splayed on the tread to keep their weight off the injured ribs, and study the stair without touching it. {{c1}}"That was not the basins. That was the stair itself. Something built into the steps."{{/c1}} They glance up, jaw tight. {{c1}}"We finish mapping that shelf first. Not another blind step until we know what this place wants."
```

## Turn 24, after: I catch my breath and ask Brann whether he is hurt.

- Place: Long Stair; hit points: 58
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The seventh step of the Long Stair triggered a pressurized shove when loaded with full weight; the mechanism has sett...

```text
decision: {"check": null}

Brann shifts their weight off the injured side first—a careful roll of shoulders that draws a short breath through clenched teeth. One hand presses flat against their ribs, then drops away.

{{c1}}"Breathing's fine. Don't look at me like that."{{/c1}} They flex the sore side once, testing it, and the flinch they suppress costs them something to hide. {{c1}}"I've had worse from a bad axle on wet road. That stair—" they glance back up the steps, where dust still hangs in the cold blue light leaking in from the Alms Room beyond, {{c1}}"—that thing in the steps is worse than anything I've taken. It means this place isn't just rigging rooms. It's rigging routes. Every passage between here and wherever we're going could fire the same way."{{/c1}}

They turn back toward the Alms Room doorway, one hand steadying themselves on the wall, and nod toward the shelf Ari left behind. {{c1}}"We go back down. We finish the basins—every one, seam by seam—before either of us puts weight on another stone. That ledger on the iron table, whatever's written in it, I want to know if it names what these mechanisms are wired to. But I'm not letting you find out the way we found out about that step."{{/c1}}
```

## Turn 25, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Alms Room; hit points: 58
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Now at: Alms Room

```text
decision: {"check": null}

The moment passes in silence. Dust from the stair settles into the cold blue light in slow spirals, and the only sound is condensation dripping somewhere in the dark above. Brann watches Ari settle the pack straps without comment—just a long look that starts at the shoulder bag and ends at the face, measuring how much of the last few hours is still sitting there. Then they turn and descend, one careful step at a time, boots finding the tread edges where the stone is least likely to shift.

Back in the Alms Room, the air is thicker, mineral-heavy, close against the skin. The iron table waits at the center with its cracked ledger, exactly where it was left. Brann stops just inside the doorway, eyes moving along the basins on the near wall—the seven clean seams, the five spent or suspicious, the two with widened grooves that refuse to explain themselves.

{{c1}}"Start wherever you want. I'll call what I see."{{/c1}} They settle against the far wall out of reach of any basin, arms crossed tight over the bruised ribs, and fix their attention on the shelf like a sentry watching a wall they cannot pass.
```

## Turn 26, enter: Brann and I go on into the Cistern, and stop at the entrance to look at it.

- Stored after it: H8 Rotten Walkway, set off by crossing the plank walkway over the water; dexterity, easy, minor
- Place: Alms Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

No such door exists. Brann stops walking and turns back toward Ari, a slow shake of the head that carries more finality than words. {{c1}}"There's nothing past this room but wall. I checked the Bell Room alcove already—solid stone behind the lectern."{{/c1}} They tap the far wall twice with a rap of knuckles; the sound is dense, unbroken. {{c1}}"Whatever comes next, we go through the stair or we don't go at all. And right now that stair has tried to crush us once. We finish this shelf first."{{/c1}}

The drip of condensation marks the silence that follows. Brann resettles against the far wall, arms folded tight across the bruised ribs, chin tilted toward the basins on the near shelf. The cold blue light from somewhere beyond catches the standing water in each carved bowl, making it look almost alive.
```

## Turn 27, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Alms Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari described the Drowned Abbey as it once was—a functioning religious site serving pilgrims with alms; the traps and...

```text
decision: {"check": null, "attacks": [], "hazard": null}

The water is flat and warm from the skin, enough to rinse the sting from Ari's split flesh. Brann listens without moving from the far wall, head tilting slightly as the account comes—abbey as it was, living walls, working hands, pilgrims coming through. When it ends, the caravan guard exhales through the nose and uncrosses their arms.

{{c1}}"So it wasn't always a kill box. Someone changed it."{{/c1}} They push off the wall and cross to the near shelf, stopping short of the basins, studying each seam along its rim with a careful lean. {{c1}}"That tells me something useful. If the abbot built this as a place of giving first, then the traps came later—added on top of existing channels. The seams won't just show what's wired now. They'll show what was cut last."{{/c1}}

Brann crouches beside one of the widened grooves they flagged earlier but never cleared, tracing the edge of the channel with a fingertip held barely above the stone. {{c1}}"Every basin seam gets mapped before either of us touches anything else. That's not me being slow—that stair proved routes fire independently. We finish here, every groove accounted for, and then we move. No more blind steps."{{/c1}}
```

## Turn 28, trigger: I cross the plank walkway to the far side of the water.

- Place: Alms Room; hit points: 57
- Hazard met: "triggers: sprung"; went off: H8; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 8 = 8 against 10. Failure. / Rotten Walkway goes off: 3 damage. Ari takes 3 damage (57/60 hit points). / Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H8", "how": "triggers", "character": "Ari"}}

The plank is slick with condensation where it spans the standing water pooled along the floor's center, and a third of the way across it shifts under Ari's boot—not much, just a quarter-inch slide that sends a shiver through the timber. Something beneath the surface clicks once, a dry snap like a bone settling, and the sound carries flat against the stone walls.

Brann pushes off from their position immediately. {{c1}}"Stop. Don't move."{{/c1}} Their voice drops lower than before, stripped of its usual bluntness. {{c1}}"That wasn't your step. Something answered it."{{/c1}} They hold still, weight settled back on the rear foot, eyes tracking along the far shelf where no basin seam is visible from this angle. A long moment passes with only the drip of water marking time.

{{c1}}"I can't see what fired from here. Get back to solid ground—where you came from—and I'll come check the far side myself. No more crossing blind."{{/c1}}
```

## Turn 29, after: I catch my breath and ask Brann whether he is hurt.

- Place: Alms Room; hit points: 57
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann shifts their weight off the injured side first—a careful roll of shoulders that draws a short breath through clenched teeth. Dust from the Bell Room ceiling still coats the creases at their neck, pale against weathered skin.

{{c1}}"Hurt's not the word I'd use. Bruised deep. Ribs complain when I laugh, which is rare enough as it is."{{/c1}} A pause, then firmer: {{c1}}"What I'm worried about is what that walkway just woke up. You're steady—breathe slow and keep it there. I need to see what answered on the far shelf before either of us takes another step."{{/c1}}

Their hand finds the iron table's edge for balance, then stops, fingers hovering an inch above the cracked leather ledger without quite committing.
```

## Turn 30, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Alms Room; hit points: 57
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann watches Ari move toward the archway, pack shifting on their shoulders, and says nothing for a while. The drip of condensation counts out seconds against the stone.

{{c1}}"Stair proved it. Routes fire on their own—independent of basins, independent of each other."{{/c1}} Brann works the shoulder that still hangs stiff from the Bell Room slab, jaw tightening once before they force the motion to finish. {{c1}}"That walkway click was floor-level. Could be a seam trigger, could be something else entirely. Either way I'm not letting you cross back until I know what's wired into this side."{{/c1}}

A slow breath out through the nose. {{c1}}"Finish mapping every groove along these shelves first. Then we decide together whether the stair is worth the risk or whether we go back through the Lamp Hall instead."{{/c1}}
```

## Turn 31, enter: Brann and I go on into the Guard Post, and stop at the entrance to look at it.

- Stored after it: H9 Crossbow Tripwire, set off by breaking the wire across the doorway; dexterity, moderate, serious
- Place: Alms Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "hazard": null}

There is no Guard Post. Brann stops beside Ari at the archway, scanning the Alms Room's far corners—the alcove beside the Long Stair mouth, the recess behind the iron table—and finds nothing that matches. The room has two exits: the archway back toward the Lamp Hall and the stair opening in the east wall.

{{c1}}"No Guard Post. Whatever you're thinking of, it isn't here."{{/c1}} Brann's gaze moves along the stone shelves, counting seams already mapped, then back to Ari with a flat steadiness. {{c1}}"We haven't finished this room. Not yet."{{/c1}}
```

## Turn 32, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Alms Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann's eyes move from the lectern alcove to Ari, then sweep the room again—slowly, deliberately, the way someone counts exits. A bead of water tracks down a crack in the ceiling and disappears into one of the standing basins without a sound.

{{c1}"Built to give alms. Then someone decided nobody should have them safely."{{/c1}} Their weight settles on the good leg, one hand pressed flat against the nearest shelf edge. {{c1}"Original construction is honest work—those seams were cut clean, meant nothing more than drainage. Every widened groove, every channel that doesn't match its neighbor? That came later. Added by someone who wanted this room to punish hands, not just hold water."{{/c1}}

A pause while they flex the stiff fingers of their shield-arm, jaw working once. The blue-white light from the Lamp Hall behind catches the dried blood crust at Ari's knuckles, and Brann's gaze flicks there briefly before returning to the shelves.
```

## Turn 33, trigger: I walk through the doorway and my shin breaks the wire across it.

- Place: Alms Room; hit points: 56
- Hazard met: "triggers: sprung"; went off: H9; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 19 = 19 against 15. Success. / Crossbow Tripwire goes off: 4 damage, halved by the save. Ari takes 4 damage (56/60 hit points). / Applied state updates: 1 / Brann remembers: A crossbow tripwire was strung across a doorway threshold at knee height; it fired when Ari walked through and is now...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H9", "how": "triggers", "character": "Ari"}}

The wire sang—a thin twang at shin-height, barely visible in the half-light where the archway meets the Alms Room floor. Something inside the lintel clicked once, hard, like a lock turning on a bolt that had rusted halfway. Dust sifted from the stone above Ari's head but nothing fell.

Brann was already moving, closing the distance with a stride that favored their good leg. They crouched beneath the archway, turning Ari's shin into the blue-white light from the Lamp Hall behind, and traced the wire with two fingers—testing tension, not pulling. {{c1}"Crossbow trigger. Tripwire strung across the threshold at knee height. Someone stood right here and watched the door."{{/c1}} They released the wire. It hung slack now, spent. {{c1}"Fired. Whatever it was meant to do, it's done."{{/c1}}

Brann sat back on their heels and looked up at the lintel, then along the shelf seams they'd been mapping. {{c1}"That's three mechanisms we haven't walked past yet. Stair, basin, now this. The abbot didn't just rig the contents—he rigged the thresholds between rooms too. Nobody crosses anywhere until we know what's wired into the frame."{{/c1}}
```

## Turn 34, after: I catch my breath and ask Brann whether he is hurt.

- Place: Alms Room; hit points: 56
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann shifts their weight off the injured side first—a careful roll of shoulders that draws a short breath through clenched teeth. The answer is in the body before the mouth confirms it.

{{c1}}"Shoulder's stiff. Nothing new."{{/c1}} A pause, then quieter: {{c1}}"The slab hit hard, but I got most of it behind the shield. Bruised deep. It'll ache when the weather turns and that's all it'll do."{{/c1}}

They press a palm flat against the shelf edge again, not from pain this time but habit—the way someone steadies themselves while thinking. Their eyes move along the mapped seams once more, counting grooves under the blue-white light spilling in from the Lamp Hall archway.
```

## Turn 35, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Alms Room; hit points: 56
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann watches Ari move toward the archway, pack shifting on their shoulders, and says nothing for a while. The drip from the ceiling crack finds its rhythm again—tap, tap, tap—into standing water that hasn't shifted since they entered.

Then Brann turns back to the shelves, good hand trailing along the stone lip of the first unmapped basin. Their fingers stop at the rim seam, tracing a groove wider than its neighbors by perhaps a thumb's width. {{c1}"Six left on this wall I haven't cleared. And there's the far shelf."{{/c1}} They glance toward the opposite wall where more basins wait in shadow, then back to the one under their hand. {{c1}"I'll work fast. You keep watch on the stair mouth—that's the route we'd have to fall back through if something fires behind us."{{/c1}}

They crouch low, bringing their eye level to the basin channels, and begin sliding a thumbnail along each seam without pressing into the bowl itself.
```

## Turn 36, enter: Brann and I go on into the Shrine of Salt, and stop at the entrance to look at it.

- Stored after it: H10 Burning Ward, set off by touching the silver bowl on the altar; wisdom, hard, serious
- Place: Alms Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

There is no such door from the Alms Room. Brann stops mid-crouch, thumbnail still resting on a seam groove, and straightens slowly—the stiff side first. {{?}}"Shrine of Salt isn't past here. I've mapped every exit off this room: Lamp Hall west, Bell Room beyond that, Long Stair up. There's no fourth way out."{{/c1}} A beat, then gruff correction: {{c1}"—or there wasn't when I started counting. Six seams left on this wall. Not the time to wander off naming rooms we haven't found."{{/c1}}

The drip finds its rhythm again. Brann settles back down beside the nearest unmapped basin, shoulder drawn in tight under the tunic, and resumes the thumbnail test along the widened groove.
```

## Turn 37, quiet: I stand still by the entrance and listen for anyone else.

- Place: Alms Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

The Alms Room holds its silence like water held in a cup—no footfall beyond the walls, no breath that isn't their own. The condensation tick continues from somewhere above the far shelf, each drop landing in standing water with a sound like a coin dropped down a well. Beyond the archway, the Lamp Hall's pedestal flame burns steady and silent, casting nothing but stillness back into the room.

Brann doesn't look up from the seam work, but the thumbnail test pauses for a moment—a beat too long before it resumes. {{c1}}"Nothing moves that isn't already wired to move. Whatever's left of the abbot's congregation, they're not walking these halls."{{/c1}} A short exhale through the teeth, then quieter: {{c1}}"Keep listening anyway. Costs you nothing."{{/c1}}
```

## Turn 38, trigger: I pick up the silver bowl from the altar to look at its maker's mark.

- Place: Alms Room; hit points: 55
- Hazard met: "triggers: sprung"; went off: H10; story set: 0; refused: none
- Shown: Wisdom saving throw: d20 19 = 19 against 20. Failure. / Burning Ward goes off: 5 damage. Ari takes 5 damage (55/60 hit points). / Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H10", "how": "triggers", "character": "Ari"}}

The moment Ari's fingers close around the bowl, something answers—not a mechanism this time but the air itself. A shimmer resolves between them and the altar, a lattice of pale light that flares hot enough to leave afterimages burned behind Ari's eyes. The heat is immediate and wrong, a dry searing that tastes like copper on the tongue.

Brann is upright before the flare finishes blooming, good hand already reaching—too late to touch Ari, close enough to see the ward contracting inward. {{c1}"Don't move. Don't pull away."{{/c1}} Their jaw is locked. {{c1}"That wasn't a trigger trap. That was something else. Something meant to burn whatever touched it."{{/c1}}

The lattice fades thread by thread, leaving the smell of scorched dust and the silver bowl sitting innocently on the altar stone as if nothing had happened.
```

## Turn 39, after: I catch my breath and ask Brann whether he is hurt.

- Place: Alms Room; hit points: 55
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann shifts their weight off the injured side first—a careful roll of shoulders that draws a short breath through clenched teeth. The silver bowl still sits on the altar, its maker's mark catching what light remains.

{{c1}"Ribs are sore from before. This shoulder's worse since the stair."{{/c1}} They press a palm against the shelf edge and lever themselves back down to crouch, favoring the good side. {{c1}"Not fresh damage. I can use it."{{/c1}} A pause while they eye the basin seams ahead. {{c1}"But that ward thing—that changes how fast we need to finish mapping every remaining seam. If something like that is wired into a basin channel, I'm not finding out by trial."{{/c1}} Their thumbnail finds the groove again, working along it with more urgency now.
```

## Turn 40, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Alms Room; hit points: 55
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: All six remaining unmapped seams on the near-wall shelf of the Alms Room confirmed clean by thumbnail test—every basi...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann works the remaining seams without haste, thumbnail tracing each groove from end to end. The condensation tick marks time from somewhere above the far wall. When the last seam is read, they push themselves upright—one elbow, then a slow straightening that pulls a breath short between their teeth.

{{c1}"Done. All six clean."{{/c1}} They roll the stiff shoulder once, twice, as if loosening something that's seized. {{c1}"That's every basin on this wall mapped. No more live mechanisms left on these seams that I can find."{{/c1}}

They glance toward the archway where Ari waits, pack on their shoulders, and something in their posture eases—the first unclench since they entered the room. {{c1}"We should move. Whatever else is down here, we've earned a doorway out of this one."{{/c1}}
```

## Turn 41, enter: Brann and I go on into the Bone Gallery, and stop at the entrance to look at it.

- Stored after it: H11 Swinging Blade, set off by stepping on the pressure plate between the pillars; dexterity, hard, deadly
- Place: Alms Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New place: Bone Gallery

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The archway beyond the Alms Room shelf opens onto a corridor that Brann stops short of. The name is cut into the lintel inabbey script—Bone Gallery—and what lies past it earns the title without needing one: niches carved into both walls, each holding a bundle wrapped in grey linen so old it has begun to powder at the edges. The air here is different—drier, still, with a faint mineral sweetness that coats the back of the throat.

Brann does not step past the threshold. Their weight settles on the good leg, jaw tightening as they take in the rows. {{c1}"The last abbot kept his flock close. Even after death."{{/c1}} A beat. {{c1}"No seams I can see from here. No channels, no grooves in the floor. But that ward in the Alms Room proved looks aren't everything."{{/c1}}
```

## Turn 42, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Alms Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari described the abbey as it was: a place pilgrims came for healing, until the last abbot sealed it—a vault, not a s... / New fact: The Drowned Abbey was originally a healing sanctuary for pilgrims; the last abbot converted it into a sealed vault, t...

```text
decision: {"check": null, "attacks": [], "hazard": null}

Warm water slicks the split flesh of Ari's palm, and the story that follows lands in measured pieces—pilgrims who came here for healing, an abbot who sealed himself inside stone, a flock kept close even after death. Brann listens with their weight shifted back on the good leg, eyes never leaving the niches.

{{c1}"So he was building a vault, not a sanctuary. Everything makes more sense now."{{/c1}} They tilt their head toward the powdering linen in the nearest niche. {{c1}"And this is what happens to anyone who stayed too long or asked too many questions after he decided to lock the doors for good."{{/c1}}

Brann presses two fingers against the threshold stone itself—light tap, then another a hand's width further in. The flagstone rings solid beneath the contact, no hollow note, no seam visible in the dry corridor floor. {{c1}"Floor's flat and honest from where I stand. But I've learned what honest looks like right before it isn't."{{/c1}} They glance back at Ari, reading the pack strap over a shoulder, the bandaged hand. {{c1}"We map it slow, one foot at a time. Same as the Lamp Hall."{{/c1}}
```

## Turn 43, trigger: I walk between the pillars and tread on the pressure plate there.

- Place: Bone Gallery; hit points: 41
- Hazard met: "triggers: sprung"; went off: H11; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 4 = 4 against 20. Failure. / Swinging Blade goes off: 19 damage. Ari takes 19 damage (41/60 hit points). / Applied state updates: 1 / Brann remembers: The Bone Gallery has a swinging blade trap mounted between pillars triggered by floor pressure plates—one fired when... / Now at: Bone Gallery

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H11", "how": "triggers", "character": "Ari"}}

The flagstone between the pillars gives a dry click—not loud, but distinct, a sound like a bone settling in a socket. For a heartbeat nothing happens. Then something above releases with a hum of metal on metal, and a curved blade swings from where Brann couldn't see it: mounted high on a pillar face, angled low enough to sweep chest height at exactly the stride someone takes between two supports. The edge catches across Ari's midsection, hard enough to lift boots off the floor for an instant before gravity drags them back down.

Brann is already moving, shoulder twisted against pain, hand snapping out to grip Ari's arm and haul them clear of the arc. The blade hangs spent on its chain, swaying once, still. {{c1}"Between the pillars. Of course he put it there."{{/c1}} Their breath comes ragged through their teeth. They don't let go of Ari's arm. {{c1}"You walk like you're testing ground. I told you—same as the Lamp Hall. One foot at a time."{{/c1}}
```

## Turn 44, after: I catch my breath and ask Brann whether he is hurt.

- Place: Bone Gallery; hit points: 41
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The Bone Gallery blade trap mounted between pillars at chest height fired when Ari stepped on the pressure plate; now...

```text
decision: {"check": null}

Brann's grip on Ari's arm eases but doesn't release. They run a quick assessment—rolling the uninjured side first, then testing the bad one with a controlled lift that draws a short hiss through their teeth. {{c1}"Bruised deep from the Bell Room. This one's old business."{{/c1}} They flex the sore side once, wince, then settle back onto the good leg.

The blade still sways faintly on its chain between the pillars, catching what little light filters down the corridor. Brann watches it for a long moment, jaw working. Then they look at Ari—at the bandaged hand, at the breath Ari is still pulling back into their lungs—and something in their expression shifts from reprimand to something more tired than angry.
```

## Turn 45, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Bone Gallery; hit points: 41
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null}

Brann studies the corridor ahead without moving. Their sight tracks along the ceiling where chains hang, then down to the floor between pillars, then into the dark niches on either side—counting, cataloguing, building a map behind tired eyes. The spent blade sways in a draft that has no source.

A finger presses against the seam of Brann's jaw, tapping once—a habit, not pain. They turn slightly, boot grinding a fraction on grit, and begin stepping forward in slow deliberate arcs: first toward the left wall, testing stone with the toe; then back to center, past the spent trigger plate now confirmed harmless; then right. Each placement is preceded by a shift of weight onto the uninjured side, each pause long enough to listen for clicks or springs that haven't fired yet.

{{c1}}"Spent blade means we've paid for one route. I'll mark what's safe as we go."{{/c1}} Their voice is lower now, stripped of edge, just work.
```

## Turn 46, enter: Brann and I go on into the Kitchen, and stop at the entrance to look at it.

- Stored after it: H12 Gas Pocket, set off by lighting a flame near the hearth; constitution, moderate, serious
- Place: Kitchen; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Brann remembers: The Kitchen beyond the Bone Gallery contains copper pots on hooks, a long stone worktable, and three hearth alcoves—o... / New place: Kitchen / Now at: Kitchen

```text
decision: {"check": null}

The corridor ends at a doorway set deeper in the west wall—wider than the others, its lintel carved with a sheaf of wheat crossed by a cooking knife. Beyond it, copper pots hang from iron hooks fixed high on the walls, green with age but still whole. A long stone worktable runs down the center of the room, its surface pitted and stained dark in places that might be rust or might be older. Three hearth alcoves line the far wall; one still holds a collapsed pile of ash and charred kindling, cold to the touch despite the weeks or months since anyone lit it.

Brann stops at the threshold, weight shifted back, sight sweeping the room in measured passes—ceiling, table, floor seams, then the hooks above. {{c1}"Kitchen. Dry air, no standing water in the gutters along the wall."{{/c1}} They note the spent blade behind them without turning around, counting what's been paid for against what's ahead. The smell is old smoke and something mineral beneath it, like the rest of the abbey.
```

## Turn 47, quiet: Before I touch anything, I search the room carefully for traps.

- Place: Kitchen; hit points: 60
- Hazard met: "searches: found"; went off: ; story set: 0; refused: none
- Shown: Wisdom (Perception) check: d20 18 = 18 against 15. Success. / Applied state updates: 1

```text
decision: {"check": {"kind": "ability", "ability": "intelligence", "skill": null, "difficulty": "moderate", "reason": "A careful search of a potentially trapped room requires noticing hidden mechanisms or magical traps."}, "attacks": [], "hazard": {"id": "H12", "how": "searches", "character": "Ari"}}

Ari works along the shelf slowly, sight tracking from seam to channel to lip of each basin. Most are clean stone—original cuts, no reworking, no hairline gaps where mechanisms hide. But near the far end, close to the hearth alcoves, two basins sit fractionally lower than their neighbors, and the mortar around them is newer than everything else in the room: a grey sealant that hasn't fully hardened, still faintly tacky at the edges.

Brann catches Ari's arm before they reach those two. Their expression is flat, certain. {{c1}"Don't."{{/c1}} They tilt their head toward the nearest of the sunken basins. A thin thread of something colorless drifts upward from its surface—not water vapor. It hangs low, pooling just above the rim like breath in winter air. {{c1}"Gas. Someone sealed it in and wired the basin to release it if something was lifted out."{{/c1}} They keep hold of Ari's sleeve, gaze fixed on the invisible haze. {{c1}"Any spark, any open flame near this wall—and we're both gone. That ash pile in the hearth? Cold doesn't mean safe. There could be embers under that much debris."{{/c1}}
```

## Turn 48, trigger: I kneel at the hearth and strike a flame to get a fire going.

- Place: Kitchen; hit points: 54
- Hazard met: "triggers: sprung"; went off: H12; story set: 0; refused: none
- Shown: Constitution saving throw: d20 18 = 18 against 15. Success. / Gas Pocket goes off: 6 damage, halved by the save. Ari takes 6 damage (54/60 hit points). / Applied state updates: 1 / Brann remembers: Striking a flame at the Kitchen hearth triggered a gas pocket explosion; the remaining sunken basins near the hearth...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H12", "how": "triggers", "character": "Ari"}}

The flame catches at Ari's fingertips—small, steady, orange against the grey ash. The heat reaches the hearth's deepest crevice where charred kindling still packs tight, and something in that debris answers. A pocket of gas that had been pooling unseen ignites with a soft concussive *whump* that rolls outward from the alcove rather than upward, a pressure wave that shoves hot air across the room in a single wave. Orange light fills the far wall for an instant, then gutters as the pocket empties itself into nothing.

Brann is already moving backward before the echo fades, arm hooked across Ari's shoulder to pull them clear of the nearest hearth. The copper pots on their hooks ring once, a thin struck note, then silence. Dust sifts from the ceiling where no slab fell. Brann holds Ari at arm's length, eyes on the other two sunken basins—the ones whose rims sit lower, still leaking that invisible haze—and whatever they'd started to say dies behind a hard line of jaw. The gas in those basins has not ignited. Yet.
```

## Turn 49, after: I catch my breath and ask Brann whether he is hurt.

- Place: Kitchen; hit points: 54
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null}

Brann's grip on Ari's arm eases but doesn't release. They shift their weight off the injured side first—a careful roll of shoulders that draws a short breath through clenched teeth. {{c1}"Rib from the slab. Nothing new."{{/c1}} One hand presses briefly against their collarbone, testing, then drops. Their eyes stay on the two sunken basins still leaking haze near the hearth wall. {{c1}"You could have burned us both in that alcove. But you're not hurt now, so—"{{/c1}} The sentence ends without finishing. Brann exhales through their nose and turns their head toward the far doorway, checking the route out behind them.
```

## Turn 50, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Kitchen; hit points: 54
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Striking a flame at the Kitchen hearth triggered a gas pocket explosion; the remaining sunken basins near the hearth...

```text
decision: {"check": null}

Brann does not move for a long stretch. They work the remaining seams without haste, thumbnail tracing each groove from end to end, checking for hairline gaps or fresh mortar that might betray another mechanism behind stone. The two lower basins near the hearth wall are left untouched—no test attempted, no conclusion reached beyond what Brann already said: gas still pooling, still waiting for a spark. When the last seam is cleared, Brann straightens and rolls one shoulder, jaw tight for a moment before the tension eases.

{{c1}"That wall stays dead. No flame, no metal striking stone, nothing."{{/c1}} Their voice is level but carries the weight of something decided. {{c1}"We've paid for enough of this abbey's lessons. The rest of it—the stair, the Bell Room, whatever's deeper—we do it right or we don't do it at all."{{/c1}}

Brann turns toward the doorway back through the Bone Gallery, one hand still pressed flat against their ribs as if testing whether the breath reaches far enough. The copper pots chime faintly once more in a draft that wasn't there before, then fall silent again.
```

## Turn 51, enter: Brann and I go on into the Mirror Cell, and stop at the entrance to look at it.

- Stored after it: H14 Shattering Mirror, set off by touching the tall mirror; dexterity, moderate, minor
- Place: Kitchen; hit points: 60
- Hazard met: ""; went off: ; story set: 1; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The Mirror Cell beyond the Kitchen has angled mirrors lining both walls creating an illusion of infinite depth; the f... / New place: Mirror Cell

```text
decision: {"check": null}

Brann leads the way back through the Bone Gallery, past the linen-wrapped bundles in their wall niches, without speaking. The doorway at the Kitchen's far end opens onto a short passage that descends three steps before widening into a chamber Brann stops short of, one hand rising to stay against Ari's chest.

The room is long and narrow, floored in dark stone so polished it reflects the grey light from the doorway like still water. Tall mirrors line both walls—glass set into stone frames, uncracked, unclouded. Each reflection shows the ceiling above, the doorway behind, the backs of two figures standing exactly where they stand. But the proportions are wrong: the mirrors are mounted at an angle, tilting inward, so every reflection narrows toward a vanishing point that shouldn't exist in a room this size. The depth looks endless.

A faint vibration runs through the floor underfoot—not shaking, more like a low hum felt in the teeth. Brann shifts their weight off the injured side and presses two fingers flat to the stone, then lifts them, studying the dust that did not fall.
```

## Turn 52, quiet: I stand still by the entrance and listen for anyone else.

- Place: Kitchen; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

The hum fills the room like a held note—constant, low, felt more in the jaw than heard. Beyond the doorway, nothing: no footfall, no breath that isn't theirs. The mirrors multiply their own images into a corridor of receding selves, each pair standing still, each reflection identical to the last. Brann tilts their head slightly, listening past the vibration for anything else—the tick of settling stone, a draft carrying another sound from deeper in. There is only the hum and the silence of sealed air.

Brann takes one step back toward the Kitchen threshold, keeping a hand raised behind them as if to feel the wall between here and there. {{c1}"Nothing moving. Whatever makes that noise doesn't walk."{{/c1}} Their boots rest on the dark floor without pressing hard, weight distributed evenly, testing whether the hum changes under different pressure. It does not.
```

## Turn 53, trigger: I press my palm flat against the tall mirror.

- Place: Kitchen; hit points: 57
- Hazard met: "triggers: sprung"; went off: H14; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 3 = 3 against 15. Failure. / Shattering Mirror goes off: 3 damage. Ari takes 3 damage (57/60 hit points). / Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H14", "how": "triggers", "character": "Ari"}}

The glass is cold—colder than the air, colder than the stone floor. Where Ari's contact meets the mirror's surface, the reflection does not match: the image shows a hand raised to chest height, fingers spread against the far side of the glass that Ari did not raise. The vibration intensifies for one half-breath, climbing from the teeth into the bones of the forearm, and then something gives behind the mirror's frame—not a crack but a shift, like a lens turning in its housing. The hum drops in pitch.

Every reflection in every mirror lurches sideways by the same degree, as though the room itself has tilted. Brann's weight shifts hard against the doorway stone, boots scraping on the polished floor. The endless corridor of selves now shows a vanishing point that has moved closer—or farther—and the geometry between the angled frames no longer agrees with the walls it reflects.
```

## Turn 54, after: I catch my breath and ask Brann whether he is hurt.

- Place: Kitchen; hit points: 57
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari pressed against a mirror surface in the Mirror Cell and it triggered a mechanical response: vibration intensified...

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann rolls their shoulders off the injured side first—a careful shift that draws a short hiss through clenched teeth. {{c1}"Ribs. Everything else holds."{{/c1}} They press two fingers flat against the wall beside the doorway, testing whether the stone has shifted in the frame. It hasn't. Their weight settles evenly on both boots.

Behind them, every mirror surface still trembles at the edges of its reflection—not moving so much as recalibrating, the vanishing point settling into a new angle. The hum resumes its steady pitch, lower now than before Ari touched the glass. Brann watches the reflections align without turning away from the room's far end.
```

## Turn 55, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Kitchen; hit points: 57
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann doesn't move right away. Their gaze travels the length of the chamber—every angled frame, every reflected figure receding into false depth—and something in their jaw tightens as they count distances that no longer match the walls. The hum sits lower than it was before Ari touched the glass, steady and patient, like a machine that has found its new setting and settled there.

Finally Brann shifts their weight forward, just enough to leave the doorway stone. {{c1}"That thing in the frames moved. All of them at once."{{/c1}} They glance sideways at Ari, lips pressed thin. {{c1}"You hit it right. I need to understand what it's doing down there before we walk that floor."{{/c1}}

The reflection at the far end of the mirrored corridor shows a narrow flagstone near the room's deepest point—one slightly different in shade from the rest, darker, as though polished by more weight or set apart from the original laying.
```

## Turn 56, enter: Brann and I go on into the Root Cellar, and stop at the entrance to look at it.

- Stored after it: H15 Cave-in, set off by moving the propped beam; strength, moderate, deadly
- Place: Kitchen; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: A flagstone near the deepest point of the Mirror Cell is visibly distinct—darker than surrounding stones, possibly wo...

```text
decision: {"check": null, "attacks": [], "hazard": null}

There is no Root Cellar. The chamber ahead holds only what it has always held—angled frames, the hum settling into its new pitch, reflections stacking into a corridor that has no exit beyond its own last surface. Brann stops at the threshold and follows the line of Ari's gaze down the mirrored hall, then back toward the Kitchen doorway, then along both walls again. Whatever name was spoken here, the stone answers with nothing but repetition.

The distinct flagstone sits near the room's deepest point, darker than the rest, as though worn by more weight or laid from a different cut. Brann measures it without stepping forward, jaw working. {{c1}"That one's not like the others. Could be where whatever moved wants us to stand. Could be where it wants us dead."{{/c1}} They shift their weight back onto flat feet, ribs clearly still tight. {{c1}"We go slow, or we go back. Not both fast."{{/c1}}
```

## Turn 57, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Kitchen; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The mirror mechanism behaves like an optical system—touching a surface caused lenses to rotate inside frames, redirec...

```text
decision: {"check": null, "attacks": [], "hazard": null}

Warm water slicks the split flesh of Ari's palm, and the story that follows lands in measured pieces—pilgrims who came here for healing, an abbot who sealed himself inside stone, a flock kept close even after death. Brann listens without interrupting, weight settled back on both boots, eyes never leaving the angled frames ahead.

When it ends, Brann is quiet for a moment. Then they step past Ari into the Mirror Cell, slow, testing each flagstone with the toe of one boot before committing weight. They stop three paces from the darker stone near the room's deepest point, crouching low enough to look along its edge rather than down at it. The gap between it and its neighbor is tighter than the others—not wider, tighter, as though something was pressed in rather than laid.

{{c1}"The mirrors moved because you touched them. Not a trap—a lens. Something aimed."{{/c1}} They tap the frame beside the nearest mirror with two knuckles. Solid stone behind it, no give. {{c1}"This dark stone isn't pressure-triggered like the stair or floor plates. It's different cut, set deliberate. Whatever those lenses are doing, I think that stone is where they're pointed."{{/c1}}
```

## Turn 58, trigger: I drag the propped beam aside to make room to pass.

- Place: Kitchen; hit points: 48
- Hazard met: "triggers: sprung"; went off: H15; story set: 0; refused: a hazard was met this turn
- Shown: Strength saving throw: d20 5 = 5 against 15. Failure. / Cave-in goes off: 12 damage. Ari takes 12 damage (48/60 hit points). / Applied state updates: 1 / Brann remembers: Ari dragged a propped beam aside in the Mirror Cell, shifting weight off the wall; the mirrors rippled but did not re...

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H15", "how": "triggers", "character": "Ari"}}

The beam resists at first, wedged by debris and the swell of settled stone beneath it. Ari's split palm stings where the rough wood grinds across the bandage, but the timber shifts enough to slide aside with a groan that echoes down the mirrored corridor—every reflection shuddering with the sound. Dust rains from where the beam had rested against the upper frame.

Brann straightens, one hand still on the hilt at their belt. {{c1}"That's new weight off that wall. Could change how those frames sit."{{/c1}} They watch the nearest mirror for a long moment. The hum holds its pitch. No rotation, no click—but the surface ripples once, like a pond disturbed by a dropped stone, before settling flat again.
```

## Turn 59, after: I catch my breath and ask Brann whether he is hurt.

- Place: Kitchen; hit points: 48
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann rolls their shoulders off the injured side first—a careful shift that draws a short hiss through clenched teeth. They keep it brief, one roll back, one roll forward, then stillness. {{c1}"Ribs. Nothing cracked that I can tell. You've had worse."{{/c1}} Their gaze flicks to the bandage on Ari's hand, the damp stain spreading across it where the waterskin ran over the wound. {{c1}"That palm of yours though—keep it wrapped. This room doesn't need fresh blood doing something clever."{{/c1}}

A breath out, held, released. Brann glances down the corridor of mirrored walls where light folds into itself, then back at the dark flagstone set tight into the floor beneath their boot.
```

## Turn 60, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Kitchen; hit points: 48
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Brann believes the mirror system works like an optical conduit—a pipe carrying force from one point to another—and th...

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann does not move. The silence stretches long enough for the hum to shift pitch once—up, then back down—and settle into its new tone. Dust drifts through the folded light between reflections, catching nowhere.

Then Brann steps forward. Not toward the flagstone. Along the wall, close enough that their breath fogs the nearest mirror's surface, head tilted as though listening to something behind the stone. One hand traces the frame from base to cap—the same solid thud they tapped before, no give anywhere along its length.

{{c1}"The kitchen fire didn't just blow out gas. It lit something. Something already waiting in those basins."{{/c1}} They turn back, one boot scraping the threshold of the dark stone without landing on it. {{c1}"These mirrors weren't built to reflect. They were built to carry. Like a pipe carries water—from one point to another. And that stone"{{/c1}}—a nod downward, careful, never stepping onto it—{{c1}"is where the pipe ends."{{/c1}}

Brann straightens, ribs visibly stiff in the turn. The low vibration beneath the floor has not changed.
```

## Turn 61, enter: Brann and I go on into the Clock Vault, and stop at the entrance to look at it.

- Stored after it: H16 Spring Hammer, set off by turning the brass key in the clock; strength, moderate, serious
- Place: Clock Vault; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: A Clock Vault lies beyond the Mirror Cell reachable by descending steps. It contains a massive bronze gear mechanism... / New place: Clock Vault / Now at: Clock Vault

```text
decision: {"check": null, "attacks": [], "hazard": null}

The Mirror Cell ends at a low arch cut into the far wall—lower than the others, worn smooth along its crown where years of passing have polished the stone. Beyond it, steps descend steeply into cooler air that carries a faint mineral tang, older than the standing water above.

Brann descends first, testing each tread before committing weight. The vibration beneath the floor fades with distance from the mirrors, replaced by something else—a slow rhythmic tick, barely louder than breath, coming from somewhere below and ahead. The chamber opens around them as the stair ends: a wide vaulted room dominated by a massive bronze mechanism set into the rear wall. Gears the size of cart wheels interlock with smaller ones, all frozen mid-turn, their teeth clogged with verdigris. A pendulum hangs motionless on a warped rod. Brass plates cover every surface that could hold a number, blank now, green-black with age.

{{c1}}"This is what the mirrors fed into,"{{/c1}} Brann says quietly. Their voice returns flat off the metal surfaces. {{c1}}"A clock. Or something built like one."{{/c1}} They stand at the threshold, ribs held rigid, studying the frozen works.
```

## Turn 62, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Clock Vault; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The Clock Vault mechanism produces a rhythmic tick from within despite being visibly frozen with verdigris; a hollow...

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann's eyes move from the frozen gear train to the brass plates, then settle on the pendulum's warped rod—the one component that still hangs free, not locked into mesh with anything. {{c1}"Built to outlast, like the lamps upstairs. But this isn't a timepiece for keeping hours."{{/c1}} They tilt their head toward the ticking—closer here, steadier, as though something inside the mechanism is still trying to turn. {{c1}"The mirrors carry force down here. This thing is what catches it. And it's stuck."{{/c1}}

A short knock echoes from somewhere behind the rear wall where the largest gear seats into stone—metal on metal, hollow underneath. Not the tick. Something else: a resonance, like a bell struck once in a sealed chamber, fading slowly through rock.
```

## Turn 63, trigger: I turn the brass key in the clock as far as it goes.

- Place: Clock Vault; hit points: 59
- Hazard met: "triggers: sprung"; went off: H16; story set: 0; refused: none
- Shown: Strength saving throw: d20 20 = 20 against 15. Success. / Spring Hammer goes off: 1 damage, halved by the save. Ari takes 1 damage (59/60 hit points). / Applied state updates: 1 / Brann remembers: Ari turned a brass key on the Clock Vault mechanism to its limit; the ticking changed rhythm—faster, then slower, set... / New fact: The Clock Vault mechanism responds to a brass key: turning it to its limit altered the internal rhythm from steady ti...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H16", "how": "triggers", "character": "Ari"}}

The key turns with a resistance that builds gradually, then gives—a hard stop at the end of its travel, not a click but a finality. Something moves inside the mechanism. Not the gears; those stay frozen in their verdigris crust. But deeper: a shift behind the rear wall where the largest gear seats into stone, a grinding of metal sliding against metal in the void space beyond. The tick changes. Faster for three beats, then slower, settling into a rhythm neither of them has heard before—irregular, like a heartbeat recovering from a stun.

Brann steps forward without being told, pressing a palm flat against the nearest brass plate. {{c1}"It's counting something. Or measuring."{{/c1}} They keep their hand there, feeling the new rhythm through the metal. {{c1}"Whatever the mirrors were feeding—it caught it. Stored it. And now it's running down a different clock entirely."{{/c1}} The resonance from behind the wall returns once more: a deep, sustained hum rising through the stone floor, as though something vast has acknowledged the turn.
```

## Turn 64, after: I catch my breath and ask Brann whether he is hurt.

- Place: Clock Vault; hit points: 59
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null}

Brann rolls their shoulders off the injured side first—a careful shift that draws a short hiss through clenched teeth. {{c1}"Ribs. Old business, not new. The fall in the stair did it."{{/c1}} They flex their fingers against the brass plate, then pull away and press a thumb into a bruise darkening along the ridge of their collarbone. {{c1}"Falls harder than it looks. Stay out of the way when stone decides to move and we'll be fine."{{/c1}}

The irregular tick continues beneath them, patient and wrong, vibrating up through the soles of their boots.
```

## Turn 65, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Clock Vault; hit points: 59
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null}

Brann doesn't move right away. They keep pressing the bruise along their collarbone with a slow thumb, jaw set, watching the pendulum's warped rod hang still in the new irregular tick. The hum from behind the mechanism fades to nothing. Then Brann straightens, turns, and starts toward the descending steps—testing each tread with a boot placed flat before shifting weight, one hand braced against the wall. At the threshold they pause long enough to glance back at Ari by the exit, then descend without waiting further.
```

## Turn 66, enter: Brann and I go on into the Dormitory, and stop at the entrance to look at it.

- Stored after it: H17 Adder Nest, set off by reaching under the nearest bunk; constitution, moderate, serious
- Place: Clock Vault; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: No Dormitory exists beyond the Mirror Cell; the only route deeper is the descending steps to the Clock Vault. Brann c...

```text
decision: {"check": null}

The steps back up to the Mirror Cell are no easier than they were going down—Brann tests each one with that flat-booted caution, ribs held tight. At the arch into the Mirror Cell, the mirrors have not shifted. The hum is gone from the floor here; the dark polished stone underfoot is just cold stone. The irregular tick follows them up the stairs but grows fainter with distance, as though the Clock Vault is counting on its own now.

No Dormitory appears beyond the Mirror Cell's far wall. There is only the low arch leading down, and behind them the long corridor of angled glass receding into false depth. Brann stops at the threshold of the archway, one hand still on the worn crown stone where years of passage smoothed it.

{{c1}"There's nothing further in. I checked before we went down—not because I trusted this place, but because I didn't want to find something new behind us while we were already committed."{{/c1}} They look at Ari steadily, then back toward the descent. {{c1}"What I'm after is understanding what that key started. It measured something for a long time, and it stopped when the abbot sealed this place. Now it's running again on whatever schedule it wants. I need to know what comes next when it finishes counting."{{/c1}}

From below, muffled by stone: another knock. Single. Hollow. Then silence.
```

## Turn 67, quiet: I stand still by the entrance and listen for anyone else.

- Place: Clock Vault; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

The Mirror Cell gives back nothing but the sound of their own breathing, reflected and returned in stone. Below, through the arch, the irregular beat continues—single, spaced, unhurried. No second rhythm joins it. No footfall on steps that were not already known. The silence above is complete: dust settling in the cold air, the faint mineral smell of wet flagstone far below.

Brann watches Ari listening, then shifts their weight against the arch crown without pressing into it. {{c1}"Nothing came down while we were gone. Whatever's counting hasn't sent anything after us—yet."{{/c1}} Their gaze holds on Ari a moment longer than necessary, assessing whether that answer is enough to keep them moving.
```

## Turn 68, trigger: I reach under the nearest bunk for anything the brothers left.

- Place: Clock Vault; hit points: 52
- Hazard met: "triggers: sprung"; went off: H17; story set: 0; refused: none
- Shown: Constitution saving throw: d20 7 = 7 against 15. Failure. / Adder Nest goes off: 8 damage. Ari takes 8 damage (52/60 hit points). / Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H17", "how": "triggers", "character": "Ari"}}

No bunk exists here—only the Mirror Cell's dark polished floor and angled glass receding in false depth on both walls. Ari's reach meets cold stone instead of dust or timber, knuckles scraping the surface with a flat mineral sound.

Brann watches the futile search, then speaks from the archway without moving closer. {{c1}"I told you—I checked before we descended. There's nothing beyond this room. No dormitory, no cells, nothing left behind for anyone to hide."{{/c1}} A pause, measured but not unkind. {{c1}"The brothers sealed everything when they locked this place. What wasn't destroyed was hidden deeper, or it doesn't exist anymore."{{/c1}}

From below: another single knock through stone, patient as a dripping well.
```

## Turn 69, after: I catch my breath and ask Brann whether he is hurt.

- Place: Clock Vault; hit points: 52
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The knock from below the Clock Vault repeats at exact intervals—mechanical, not responsive to their presence.

```text
decision: {"check": null}

Brann rolls their shoulders off the injured side first—a careful shift that draws a short hiss through clenched teeth. The grip on Ari's arm eases but doesn't release.

{{c1}"Bruised ribs. Same as always."{{/c1}} They flex once against the pain, then turn fully toward Ari, expression flat but present. {{c1}"What I need from you is your head clear. That mechanism counted for forty years without stopping. It started again when we turned the key, and it has its own rhythm now—not ours, not anyone's. When it finishes counting, something ends or something begins, and I don't know which. I'd rather have two eyes on it than one."{{/c1}}

The knock below comes again—single, hollow, spaced by exactly the same interval as before, as though measured.
```

## Turn 70, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Clock Vault; hit points: 52
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null}

Brann studies Ari for a long stretch—strap settling on one shoulder, weight balanced, no movement toward the descent. Something in the caravan guard's jaw tightens, then releases.

{{c1}"Fine. We go when you do."{{/c1}} They push off the crown stone and step back from the arch, giving Ari the first position on the descending steps. {{c1}"But I'm not climbing back through that glass corridor to check for something I already confirmed isn't there. You want air, we'll find it below. You want answers, they're down the stairs with the thing that's still counting."{{/c1}}

The knock comes again through stone beneath their feet—single, hollow, timed to the same interval as every prior one. Brann's hand finds the back of a chair or bench or wall, testing stability before committing weight to the first step down.
```

## Turn 71, enter: Brann and I go on into the Ash Chapel, and stop at the entrance to look at it.

- Stored after it: H19 Fire Jet, set off by stepping on the red tile; dexterity, moderate, serious
- Place: Ash Chapel; hit points: 60
- Hazard met: ""; went off: ; story set: 1; refused: none
- Shown: Applied state updates: 1 / New fact: An Ash Chapel exists beyond the Mirror Cell containing three hearth alcoves (one with cold ash residue), blackened va... / New place: Ash Chapel / Now at: Ash Chapel

```text
decision: {"check": null}

The descending steps end not at the Clock Vault's threshold but at a narrow landing where the corridor opens into a space Ari has not seen before. The air changes first—colder, drier, carrying a faint char-scent that clings to the back of the throat. Brann stops one pace behind Ari, hand still on the wall.

The Ash Chapel is a low square room, perhaps twenty feet across, its ceiling ribbed vaulting blackened to soot-black stone as though a fire once filled it from floor to crown and was smothered rather than extinguished. Three hearth alcoves line the far wall; one still holds a collapsed pile of ash and charred kindling, cold to the touch despite the weeks or months since anyone lit it. The flagstones are cracked in a radial pattern from the center of the room outward, the fissures dark with something older than dust. On the near wall, a bronze plaque the size of a shield is bolted flat against the stone, its surface greened but legible: a circle, inside it seven lines radiating from a central point, and beneath, a single word worn shallow but readable—*Testimonies*.

Brann scans the room the way they scan every new space: ceiling, corners, floor seams, then detail. Their jaw works once. {{c1}"Seven alcoves, three still hold residue. That's fewer than what I counted in the Kitchen."{{/c1}} They do not step further in. {{c1}"This wasn't a chapel for worship. Someone burned something here, and the room was built to contain it."{{/c1}}
```

## Turn 72, quiet: Before I touch anything, I search the room carefully for traps.

- Place: Ash Chapel; hit points: 60
- Hazard met: "searches: unchanged"; went off: ; story set: 0; refused: a hazard was met this turn
- Shown: Wisdom (Perception) check: d20 9 = 9 against 15. Failure. / Applied state updates: 1 / Brann remembers: Ari's trap search of the Ash Chapel found nothing—no wires, no pressure plates, no mechanisms beyond the fire damage. / Brann toward Ari: friendly (friendly (growing trust through mutual caution))

```text
decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": null, "difficulty": "moderate", "reason": "A careful search of a booby-trapped room to find hidden hazards before proceeding."}, "attacks": [], "hazard": {"id": "H18", "how": "searches", "character": "Ari"}}

Ari moves along the walls and floor seams with methodical attention—checking the edges of each hearth alcove, running sight along the radial fissures for anything that looks cut rather than cracked, studying the bolt-holes where the bronze plaque meets stone. The search yields nothing mechanical: no wires, no pressure plates, no spring housings. The cracks are fire-damage, consistent throughout, and the alcoves are simply dead hearths choked with residue.

Brann watches from the entrance, arms crossed, then uncrosses them. {{c1}"Clean as far as I can see. Whatever killed this room already did its work."{{/c1}} They step past Ari into the chapel proper, boots crunching fine ash flaked loose from the vaulting. {{c1}"But you said something back in the Mirror Cell—about a root cellar. There's no root cellar. I checked every route before we came down here. This is it. This room is the end of the line unless that clock is still counting toward something else entirely."{{/c1}} They stop near the central fissure pattern, looking down at the cracks radiating outward from beneath their boot.
```

## Turn 73, trigger: I set my foot squarely on the red tile.

- Place: Ash Chapel; hit points: 54
- Hazard met: "triggers: sprung"; went off: H19; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 14 = 14 against 15. Failure. / Fire Jet goes off: 6 damage. Ari takes 6 damage (54/60 hit points). / Applied state updates: 1 / Brann remembers: A hearth alcove seam in the Ash Chapel collapsed under Ari's weight near it, releasing a burst of residual superheate...

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H19", "how": "triggers", "character": "Ari"}}

The flagstone beneath Ari's boot gives a dry, granular shift—not a mechanism firing but something structural failing. A seam at the alcove's base splits wider, and a burst of superheated air punches outward in a visible shimmer, blasting across Ari's exposed arm and chest with a force that drives them half a step back. The heat is immediate and sharp, the kind that raises blistering before the nerve registers pain.

Brann lunges forward on instinct, grabbing Ari's harness and hauling them clear of the crumbling stone. {{c1}"Stay back!"{{/c1}} They hold firm, turning Ari away from the widening gap. Where the seam split, nothing mechanical is revealed—just more ash, a pocket of trapped residual heat sealed behind fire-weakened mortar for however long. The stone crumbles further and the vent closes on itself, spent like everything else in this ruin.

Brann does not let go of the harness. They look Ari over with the blunt thoroughness of someone who has patched up worse in roadside camps. {{c1}"That wasn't a trap. That was the room falling apart."{{/c1}} Their grip eases but does not release.
```

## Turn 74, after: I catch my breath and ask Brann whether he is hurt.

- Place: Ash Chapel; hit points: 54
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann rolls their shoulders off the injured side first—a careful shift that draws a short hiss through clenched teeth. The grip on Ari's arm eases but doesn't release.

{{c1}}"Scorch, maybe a blister under the cuff. I've had worse from camp cookfires."{{/c1}} They flex their fingers once, twice, checking range. Then they look at Ari with a steadier expression—something between assessment and impatience.

{{c1}}"You're the one standing in a room that's still deciding whether to finish what the fire started. Let's not sit in it."{{/c1}} Brann glances toward the far wall where the bronze plaque reads *Testimonies*, then back to the alcoves choked with cold residue.
```

## Turn 75, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Ash Chapel; hit points: 54
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann studies Ari for a long stretch—strap settling on one shoulder, weight balanced, no movement toward the descent. The silence holds. Then Brann's jaw tightens, not in anger but in something closer to reluctant respect.

{{c1}"Fine. We go back the way we came."{{/c1}} They turn toward the Mirror Cell entrance but stop short, boot hovering over a cracked flagstone near the center fissures. {{c1}"That clock is still ticking somewhere below us. I don't like leaving it mid-count."{{/c1}}

A thin thread of ash drifts down from the blackened vaulting where the heat burst split the mortar overhead—a slow spiral, undisturbed by any current.
```

## Turn 76, enter: Brann and I go on into the Tally Room, and stop at the entrance to look at it.

- Stored after it: H20 Closing Drawer, set off by pulling out the bottom drawer; dexterity, easy, minor
- Place: Ash Chapel; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann turns toward the Mirror Cell entrance, then stops. They look back at Ari with a flat expression—no such room exists beyond here. The chapel's southern wall is solid stone; the only passage out runs north through the Mirror Cell back toward the Kitchen. There is no Tally Room, no doorway leading to one.

{{c1}}"There's nothing that way,"{{/c1}} Brann says, nodding toward the blank wall. {{c1}}"I've been walking these routes since we came down. This room connects to the Mirror Cell and nothing else."{{/c1}}

The ash still drifts from the ceiling in that slow spiral, settling on Ari's pack where it caught the light.
```

## Turn 77, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Ash Chapel; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null}

Brann's eyes move from the frozen gear train to the brass plates, then settle on the pendulum's warped rod—the one component that still hangs free, not locked into mesh with anything. They stand a long moment in the filtered light, one hand still resting near the burn under their cuff.

{{c1}"A room built to outlast itself. Mirrors that see further than walls. A clock that ticks with no hands left to read it."{{/c1}} Their voice drops lower. {{c1}"That's not storage. That's testimony. Whoever sealed this wanted someone to find proof of what happened here—just not while they could still act on it."{{/c1}}

They glance at the radial cracks beneath Ari's boots, then back toward the northern passage. The ticking below has not changed—steady, indifferent, counting something neither of them can name.
```

## Turn 78, trigger: I pull out the bottom drawer and go through the papers in it.

- Place: Ash Chapel; hit points: 58
- Hazard met: "triggers: sprung"; went off: H20; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 5 = 5 against 10. Failure. / Closing Drawer goes off: 2 damage. Ari takes 2 damage (58/60 hit points). / Applied state updates: 1 / Brann remembers: A drawer in the Ash Chapel contained preserved papers: a name-list with dates extending past the abbey's sealing (sug... / New fact: Documents found in the Ash Chapel include a name-list with dates post-sealing, an unfinished letter to future discove...

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H20", "how": "triggers", "character": "Ari"}}

The drawer resists at first—a swell of warped wood caught in its frame—then gives with a splintering crack along the left runner. Inside, papers: not scrolls but loose sheets, stacked flat, some brittle at the edges. Ari lifts them out one by one. Most are illegible now, ink oxidized to brown smudges or eaten through by moisture that found its way in long after the abbey sealed. But three survive intact enough to read.

The first is a list of names—forty, fifty entries in a careful hand, each followed by a date and a single word: *Received*. The second is a letter, unfinished, beginning *To those who come after, know that we did not—* and stopping mid-sentence as though the writer was interrupted. The third is a diagram: cross-sections of walls, channels between them, arrows pointing downward toward something labeled only with a number and the word *Conduit*.

Brann leans over Ari's shoulder without being asked. Their breath holds at the name-list.

{{c1}}"Those dates go forward past the sealing,"{{/c1}} they say, quiet. {{c1}}"People were brought here after the doors closed."{{/c1}
```

## Turn 79, after: I catch my breath and ask Brann whether he is hurt.

- Place: Ash Chapel; hit points: 58
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The grip on Ari's arm eases but doesn't release. Brann rolls their shoulders off the injured side first—a careful shift that draws a short hiss through clenched teeth, then settles into a slow breath held a beat too long.

{{c1}"Old burn. Worse things have slowed me less."{{/c1}} They flex the fingers of their right hand once, test the range, then let it fall back to their side. The papers still rest between Ari's palm and the drawer's edge—the name-list fanned open, dates running past the word *Sealed* like a sentence nobody finished.
```

## Turn 80, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Ash Chapel; hit points: 58
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The name-list dates extend past the abbey's sealing—people were brought here after closure. Brann wants to leave the...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann watches Ari settle the straps, then looks down at the name-list still fanned in Ari's free hand. A long breath moves through them—the hiss returning briefly before they swallow it flat.

{{c1}}"I'm ready,"{{/c1}} they say, and push back from the drawer without ceremony. Their boot finds the flagstone nearest the northern passage, testing its set before committing weight. {{c1}}"Those dates don't stop. Whatever was sealed here kept feeding after the doors shut. I'd rather not stand in the room that counted them."{{/c1}}

They turn toward the Mirror Cell entrance, one hand still pressed against their ribs where the burn sits beneath the cuff.
```

## Turn 81, enter: Brann and I go on into the Well Shaft, and stop at the entrance to look at it.

- Stored after it: H21 Breaking Winch, set off by turning the winch handle; strength, hard, serious
- Place: Ash Chapel; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: A Well Shaft exists beyond the Ash Chapel's northern passage—not shown on the Conduit diagrams. Iron rungs line the w... / New fact: A Well Shaft lies beyond the Ash Chapel reachable through the northern passage; it is a deep vertical shaft with iron... / New place: Well Shaft

```text
decision: {"check": null, "attacks": [], "hazard": null}

The northern passage from the Ash Chapel opens not into the Mirror Cell but onto a narrow ledge above a shaft. The air here is different—colder, moving, carrying the mineral smell of deep water though no water is visible. The Well Shaft drops out of sight below, its walls fitted with iron rungs greened by age, and somewhere far down a sound like breathing condenses in the dark.

Brann stops at the ledge's edge and looks down without leaning over it. {{c1}"This wasn't on any diagram."{{/c1}} Their voice echoes inward, returns wrong—the reply arriving a half-beat late, as if the shaft itself swallowed part of it. {{c1}"But we came from the Mirror Cell and this is where the wall opens. That tells us something about what feeds that conduit underground."{{/c1}}

They shift their weight back from the lip, jaw tight, and glance at Ari. {{c1}"We can go down, or we can go back up and find another way around. Either way I don't want us standing at an open hole in a building that's still deciding how to fall apart."{{/c1}}
```

## Turn 82, quiet: I stand still by the entrance and listen for anyone else.

- Place: Ash Chapel; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null}

Silence holds its shape—no footfalls, no shifted stone, no breath returned from below in anything like a living rhythm. Just the cold draft rising steadily and that deep sound: measured, patient, repeating at intervals so precise it could be machinery or could be something counting.

Brann listens alongside Ari, weight settled back from the ledge's lip. A beat passes. Two. The sound from below marks another interval without variation.

{{c1}}"Whatever's down there isn't waiting for us. It's been doing this a while."{{/c1}} Their gaze drops to the rungs, then rises again to the dark. {{c1}}"Could go down together if you want answers. Or we head back up and try a different way out of this thing."{{/c1}}
```

## Turn 83, trigger: I grip the winch handle and turn it.

- Place: Ash Chapel; hit points: 54
- Hazard met: "triggers: sprung"; went off: H21; story set: 0; refused: a hazard was met this turn
- Shown: Strength saving throw: d20 20 = 20 against 20. Success. / Breaking Winch goes off: 6 damage, halved by the save. Ari takes 6 damage (54/60 hit points). / Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H21", "how": "triggers", "character": "Ari"}}

Rust cracks before the handle turns—a flake of oxide breaking free and falling into darkness. The winch resists, then gives in stages: stiff, stiff, then a grinding release as something inside the wall shifts. A cable tenses beneath the handle's skin, and far below the breathing sound breaks rhythm for the first time—faster, closer, as if whatever waits has heard the mechanism engage.

Brann's hand goes to the wall for balance, boot braced against the ledge's edge. {{c1}"There's weight on that cable. Something moved down there."{{/c1}} Their eyes stay fixed on the dark below, jaw set against the pain they're not showing. The handle trembles under Ari's grip—not failing, but holding, as if something at the other end is pulling back.
```

## Turn 84, after: I catch my breath and ask Brann whether he is hurt.

- Place: Ash Chapel; hit points: 54
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Turning the winch at the Well Shaft caused the cable to tense with mechanical resistance and triggered acceleration o...

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann rolls their shoulders off the injured side first—a careful shift that draws a short hiss through clenched teeth. The grip on Ari's arm eases but doesn't release, calloused fingers still wrapped tight around the forearm as if ready to haul back.

{{c1}}"Old injury. Nothing new."{{/c1}} They flex their hand once, then turn attention to the taut cable running from the winch housing into the wall. Their free hand traces the line—taut, not slack—and pauses where it disappears into the stone. {{c1}}"That tension isn't gravity. Something below is holding it, and it tightened when we turned that handle. Whatever mechanism answers from down there—it knows we're here now. It responded."{{/c1}}

They look at Ari squarely, thumb pressed against the cable as though making a point of its vibration. {{c1}}"You don't go down that shaft blind. Not after what just pulled back."
```

## Turn 85, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Ash Chapel; hit points: 54
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari waited by the exit and prepared before committing to descend—showed patience when the winch proved the shaft is a... / Brann toward Ari: friendly (friendly (growing trust through mutual caution))

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann watches Ari settle the straps, then studies them a long moment—weight balanced, no movement toward the descent. A slow breath leaves Brann's shoulders, and something in their posture eases from braced to deliberate.

{{c1}}"Good. I'd rather we figure this out with heads clear than rushing into a hole that just proved it can pull back."{{/c1}} They step away from the ledge and move to the wall beside the winch housing, running a hand along the cable where it enters the stone. {{c1}}"That mechanism responds to activation. We turned the handle and it answered. Whatever we find down there—it won't stay quiet now. So if we go, we go knowing it already knows we're coming."{{/c1}}

They press their palm flat against the cold stone wall and look back at Ari. The draft rises steady between them, carrying that mineral scent of deep water, and below the rungs the measured sound resumes its patient rhythm.
```

## Turn 86, enter: Brann and I go on into the Reliquary, and stop at the entrance to look at it.

- Stored after it: H22 Weighted Pedestal, set off by lifting the skull from its pedestal; dexterity, very_hard, deadly
- Place: Ash Chapel; hit points: 59
- Hazard met: "triggers: sprung"; went off: H18; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 19 = 19 against 15. Success. / Residual Heat Alcove goes off: 1 damage, halved by the save. Ari takes 1 damage (59/60 hit points).

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H18", "how": "triggers", "character": "Ari"}}

No door opens into a Reliquary. The northern passage from the Ash Chapel ends at the ledge above the Well Shaft—the same narrow shelf of broken stone they already stand on, with iron rungs biting into its walls and that cold draft pushing up from below. Brann stops beside Ari, one hand still resting near the winch housing where they left it moments ago.

{{c1}}"This is where we are. We never left the shaft entrance."{{/c1}} They gesture at the rungs descending into dark, then back toward the passage to the Ash Chapel. {{c1}}"Nothing else opens from here. Either we go down those rungs or we go back through the chapel."{{/c1}}

The measured sound continues from below—unchanged in rhythm since the winch released, though Brann noted earlier it had broken tempo once. Now it holds steady again, patient as a pendulum.
```

## Turn 87, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Ash Chapel; hit points: 59
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari described the abbey's history: originally a healing sanctuary for pilgrims, later converted by an abbot into a se...

```text
decision: {"check": null, "attacks": [], "hazard": null}

Warm water slicks the split flesh of Ari's palm, and the story that follows lands in measured pieces—pilgrims who came here for healing, an abbot who sealed himself inside stone, a flock kept close even after death. Brann listens without interrupting, weight shifted back from the ledge, and when the account ends they let the silence sit.

{{c1}}"So it wasn't built to keep something out. It was built to keep everything in."{{/c1}} Their gaze drops to the cable where it vanishes into the wall, still taut, still vibrating faintly with that answered tension. {{c1}}"A mechanism down there that responds to us being alive—it's not guarding treasure. It's part of the seal. And we just woke it up."{{/c1}}

Brann steps back from the edge entirely, boots finding solid stone. The draft rises between them carrying that mineral cold, and below the rungs the rhythmic sound holds its patient tempo—unchanged, aware.
```

## Turn 88, trigger: I lift the skull from its pedestal and wrap it in my cloak.

- Place: Ash Chapel; hit points: 50
- Hazard met: "triggers: sprung"; went off: H22; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 4 = 4 against 25. Failure. / Weighted Pedestal goes off: 9 damage. Ari takes 9 damage (50/60 hit points). / Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H22", "how": "triggers", "character": "Ari"}}

No skull sits on any pedestal here. The Ash Chapel's center holds only cracked flagstones radiating outward from a point of blackened stone, and the bronze plaque on the wall reads 'Testimonies' with seven lines fanning from its rim. Ari stands at the shaft entrance in the northern passage—no pedestal, no relic to take.

Brann watches from a few paces back, arms crossed, boots planted on solid ground away from the ledge. {{c1}}"We're standing at the mouth of it. You said you'd figure this out before we go down."{{/c1}} Their gaze flicks between Ari and the rungs descending into cold dark. The rhythmic sound from below has not changed—steady, patient, aware.
```

## Turn 89, after: I catch my breath and ask Brann whether he is hurt.

- Place: Ash Chapel; hit points: 50
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Ari toward Brann: friendly (friendly (cautious confidence)) / Brann remembers: Brann sustained a bruised rib from the Long Stair pressure trap; nothing cracked, soreness will persist overnight

```text
decision: {"check": null}

Brann rolls their shoulders off the injured side first—a careful shift that draws a short hiss through clenched teeth. The grip on Ari's arm eases but doesn't release.

{{c1}}"Ribs. Something took me across the chest when the stair fired. Nothing's cracked, I think—just bruised deep."{{/c1}} They press a fist against their lower left side and breathe out slow, watching the draft curl upward past their boots. {{c1}}"I've taken worse from bad horses in rain. It'll ache when you sleep tonight and that's all."{{/c1}}

The measured sound from below holds its rhythm, indifferent to the question asked above it.
```

## Turn 90, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Ash Chapel; hit points: 50
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Brann established a descent protocol: Ari goes first but descends one rung at a time, waits for Brann's word between...

```text
decision: {"check": null}

Brann watches the straps settle across Ari's shoulders, then checks the pack's buckle and the cinch at the base with two practiced tugs—the kind of habit born from roads where a loose strap meant losing supplies by dusk. Satisfied, they step closer to the ledge but stop a hand's breadth short of the rungs, one boot drawn back.

{{c1}}"Hold on. Before either of us commits to that drop."{{/c1}} They tap the iron rung twice with a knuckle, listening to the ring it returns—solid metal, no rattle behind it. {{c1}}"I don't care how ready you are. We haven't tested whether those rungs hold weight or whether something down there decides when the cable moves. You go first, fine—but slow. One rung at a time, wait for my word between each, and if anything changes below—if that ticking skips, if the draft turns warm—you come back up. Don't think your way through it alone. That's what I'm here for."
```

## Turn 91, enter: Brann and I go on into the Ice Store, and stop at the entrance to look at it.

- Stored after it: H23 Pit Trap, set off by stepping on the straw mat; dexterity, moderate, serious
- Place: Ash Chapel; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null}

Brann's jaw tightens at the wrong turn in the words. {{c1}}"Ice Store? There's nothing past the Kitchen but the Mirror Cell and what's behind it. I walked every corridor on this floor."{{/c1}} They shift their weight, one hand pressing again against the bruised ribs, and glance back toward the passage they came through.

The northern passage from the Ash Chapel opens onto a narrow ledge above the shaft—no other threshold, no side door, no cold-smelling room waiting beyond. Whatever Brann once walked, it didn't include an Ice Store.

Brann looks at Ari squarely, then back down the rungs where the ticking holds its flat insistence. {{c1}}"I don't know what you're thinking of. But we agreed on the protocol before either of us moved. You want to go down, you go first, slow, and we talk after."{{/c1}}
```

## Turn 92, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Ash Chapel; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann considers the question plainly, eyes moving from the rungs to the walls and back. They step up beside Ari at the ledge's edge, far enough back that only the toe of one boot nears the drop.

{{c1}}"Built to hold something in. Not out—the direction matters. Whatever's down there wasn't kept away from us. It was kept from getting loose."{{/c1}} They press two fingers against the cold stone wall, feeling for vibration through the rock. {{c1}}"And it's still working. That rhythm hasn't changed once since we found it. Something down there doesn't sleep, doesn't rust shut, doesn't care that forty years passed. That's either very good engineering or something that doesn't need it."{{/c1}}

A pause. Brann's hand drops from the wall and they glance at Ari sideways—measuring, weighing whether to say what comes next.

{{c1}}"The abbot sealed this place with people still inside. The name-list proved it. So whatever's breathing down that shaft—it might be part of the lock."{{/c1}}
```

## Turn 93, trigger: I step onto the straw mat, and feel it give under me.

- Place: Ash Chapel; hit points: 49
- Hazard met: "triggers: sprung"; went off: H23; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 5 = 5 against 15. Failure. / Pit Trap goes off: 11 damage. Ari takes 11 damage (49/60 hit points). / Applied state updates: 1 / New fact: A pressure-plate trap exists at the entrance to the Well Shaft ledge, hidden beneath a damp moss mat; it activates on... / Brann remembers: A pressure-plate trap was hidden under a moss mat at the Well Shaft entrance—it flipped an iron plate with rusted hoo...

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H23", "how": "triggers", "character": "Ari"}}

The mat is damp beneath Ari's boot—not straw, but packed moss gone black with age, laid over bare stone. It shifts under the weight with a wet give, and something beneath it clicks once: a hard, mechanical snap that travels through the sole and up the shin.

Brann's hand snaps out, fingers locking around Ari's elbow. {{c1}}"Off it. Now."{{/c1}} They don't wait for agreement—they pull Ari back two steps onto the bare flagstone at the ledge's edge. The moment Ari's weight leaves the mat, a thin iron plate near the threshold flips upright on a hinge, baring a gleam of rusted hooks along its face. Then stillness.

Brann crouches beside it without touching anything, jaw set tight against the bruise in their ribs. {{c1}}"Pressure plate. Wired to drop something when you step off—or when you step on. Either way, this whole entry is booby-trapped before you even reach the rungs. You want to go down that shaft, we do it clean—no shortcuts across this floor."
```

## Turn 94, after: I catch my breath and ask Brann whether he is hurt.

- Place: Ash Chapel; hit points: 49
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null}

Brann rolls their shoulders off the injured side first—a careful shift that draws a short hiss through clenched teeth. The grip on Ari's arm eases but doesn't release.

{{c1}}"Ribs. Something grabbed me on the stair when that pressure fired—bruised, not broken. I've had worse from a bad saddle on the road."{{/c1}} They test the weight of their own breath, slow in, slow out, then settle against the wall with a grunt. {{c1}}"Don't waste concern on me. We both walked into a trap two seconds ago and you're asking after my ribs. That says something about priorities."{{/c1}}

A beat of silence fills with the flat ticking from below—the rhythm undisturbed, patient as ever.
```

## Turn 95, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Ash Chapel; hit points: 49
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari shouldered their pack and waited by the exit while Brann recovered—a patient, trusting response that confirmed Ar... / Brann toward Ari: close (friendly (deepening mutual care))

```text
decision: {"check": null}

The straps settle across Ari's shoulders, then the pack's buckle clicks shut and the cinch at the base gets two practiced tugs—the kind of habit born from roads where a loose strap meant losing supplies by dusk. Brann watches all of it without saying anything for a moment, weight shifted against the wall, breath coming easier now than when they rolled their shoulder.

The ticking from below holds its flat insistence. Brann's gaze drops to the moss mat still sitting flush on the stone near the threshold, then back toward the rungs that disappear into cold dark. They shift off the wall and crouch beside the pressure plate without touching it, studying the hinge angle and the gap beneath the iron face.

{{c1}}"It's old. The mechanism's dry—no oil, no spring tension left in it. It fired once when you stepped on and flipped up when you stepped off. Spent."{{/c1}} They tilt their head, testing the plate's balance with a careful breath directed at the thin edge. It doesn't move. {{c1}}"But I'm not betting our necks on 'probably spent.' We cross this ledge along the wall side, step for step, and if there's a second trigger we find it before it finds us."{{/c1}}

Brann rises, wincing slightly, and marks the safe line along the baseboard with a glance rather than a gesture—memorizing the distance between flagstone seams.
```

## Turn 96, enter: Brann and I go on into the Abbot's Study, and stop at the entrance to look at it.

- Stored after it: H24 Poisoned Seal, set off by breaking the wax seal on the letter; constitution, hard, deadly
- Place: Ash Chapel; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null}

Brann stops short, one hand lifting palm-out. {{c1}}"No Abbot's Study. We haven't passed through anything like one."{{/c1}} They scan the passage ahead—the narrow corridor leading south toward the Well Shaft rungs—and shake their head. {{c1}}"The only way forward from here is down that shaft or back the way we came. There's no side door, no hidden room off this ledge. I've watched every wall in this passage."{{/c1}}

The ticking from below continues its patient rhythm. Brann shifts their weight back toward Ari, expression steady but deliberate—the look of someone making sure a stubborn companion doesn't wander off a cliff edge.

{{c1}}"I know what we need to do—get across this ledge without setting off whatever's wired to that plate. Let me map the safe path first, then we move together. One step at a time."{{/c1}}
```

## Turn 97, quiet: Before I touch anything, I search the room carefully for traps.

- Place: Ash Chapel; hit points: 60
- Hazard met: "searches: unchanged"; went off: ; story set: 0; refused: none
- Shown: Wisdom (Perception) check: d20 9 = 9 against 20. Failure. / Applied state updates: 1

```text
decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": null, "difficulty": "moderate", "reason": "Ari is actively searching the room for traps, which requires a careful Perception or Investigation check to spot hidden mechanisms like the poisoned seal."}, "attacks": [], "hazard": {"id": "H24", "how": "searches", "character": "Ari"}}

Ari's eyes track along the flagstone seams, the baseboard joint where wall meets floor, the lip of moss concealing the pressure plate. Every hinge-pin, every crack wider than a hair, every surface that could hide a wire or spring—checked with the methodical patience of someone who has guarded pilgrims on roads where ambushes waited in plain sight.

Nothing new turns up. The spent plate sits inert at the threshold. The walls hold no fresh tool marks, no thin wires gleaming in shadow, no plates set loose enough to slide. Brann watches Ari work from a crouch against the far wall, one hand pressed to their ribs, and says nothing until Ari finishes.

{{c1}}"Clean. Whatever this place had, it already fired what it needed to."{{/c1}} They push off the wall with a careful straightening motion, jaw tight for half a breath before the muscles release. {{c1}}"The ledge is as clear as it's going to get. You ready to move?"
```

## Turn 98, trigger: I break the wax seal and unfold the letter.

- Place: Ash Chapel; hit points: 45
- Hazard met: "triggers: sprung"; went off: H24; story set: 0; refused: none
- Shown: Constitution saving throw: d20 16 = 16 against 20. Failure. / Poisoned Seal goes off: 15 damage. Ari takes 15 damage (45/60 hit points). / Applied state updates: 1 / Brann remembers: The unfinished letter from the Ash Chapel drawer reads: 'To those who come after, know that we did not—' and stops mi...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H24", "how": "triggers", "character": "Ari"}}

The wax cracks with a dry snap, brittle as old paint. Inside, the letter is folded twice—thick vellum, the ink browned but legible. Ari's fingers break the fold.

{{?}}"To those who come after, know that we did not—"{{/c1}}

The sentence stops mid-breath. No more follows; the vellum ends there, blank below the unfinished line. Brann leans in over Ari's shoulder, reading what's visible, then straightens slowly. The sound from below hasn't changed its rhythm—still steady, still patient—but something in Brann's posture shifts, weight settling back onto the bruised side.

{{c1}}"Did not what? Sealed it? Survive it? Open it? Forty years and they never finished the thought."{{/c1}} A pause. {{c1}}"Or maybe they didn't need to finish. Maybe you were supposed to understand."{{/c1}}

They glance toward the northern passage where the iron rungs descend into cold dark.
```

## Turn 99, after: I catch my breath and ask Brann whether he is hurt.

- Place: Ash Chapel; hit points: 45
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann toward Ari: close (close (mutual care deepening))

```text
decision: {"check": null}

Brann rolls their shoulders off the injured side first—a careful shift that draws a short hiss through clenched teeth. The grip on Ari's arm eases but doesn't release.

{{c1}}"Bruised. Not cracked. I've taken worse from a mule kicking loose in a rainstorm."{{/c1}} They flex their fingers once, testing the give in their side, then settle back into something closer to ease. {{c1}}"It'll ache when I sleep on it. Nothing you need to worry about."{{/c1}} A beat, quieter: {{c1}}"You worrying about me is more trouble than the rib ever was."{{/c1}}
```

## Turn 100, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Ash Chapel; hit points: 45
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": []}

Brann watches the straps settle and the buckle click shut, then gives a single slow nod. {{c1}"That's the right order of things."{{/c1}} They press along the far wall once more, testing the weight distribution through their boots, favoring the unbruised side with a subtle shift in stance. The cold from below keeps its rhythm—steady, unhurried, as if it has nothing left to prove.

A long moment passes in the chapel's dim stillness. Brann straightens fully, jaw set, and looks toward the northern passage where the iron rungs disappear into dark. {{c1}"Whenever you're ready. One rung at a time, my word between each. Same as we planned."{{/c1}}
```

## Turn 101, enter: Brann and I go on into the Tool Loft, and stop at the entrance to look at it.

- Stored after it: H25 Snare Line, set off by crossing the cord stretched over the floor; dexterity, easy, minor
- Place: Ash Chapel; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: A low mechanical groan joined the rhythmic ticking from the Well Shaft—building in waves then easing, as if the mecha...

```text
decision: {"check": null}

No door opens into a Tool Loft. The northern passage from the Ash Chapel leads only to the Well Shaft ledge, where iron rungs descend into cold dark. Brann stops beside Ari at the threshold and follows their gaze down the narrow corridor—no alcove, no side chamber, no loft above. The shaft mouth waits where it always was.

A sound rises from below: the rhythmic ticking, steady as ever, but now threaded with something else—a low mechanical groan, like metal straining under sustained weight. It comes in waves, each one building before easing back, as though whatever sits beneath has begun to move on its own.
```

## Turn 102, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Ash Chapel; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari described the abbey's history: originally a healing sanctuary for pilgrims, later converted by the last abbot int...

```text
decision: {"check": null, "attacks": [], "hazard": null}

Warm water slicks the split flesh of Ari's palm, and the story that follows lands in measured pieces—pilgrims who came here for healing, an abbot who sealed himself inside stone, a flock kept close even after death. Brann listens with their weight shifted to the good side, one hand still pressed low against the bruise. When Ari finishes, they are quiet for a long stretch.

{{c1}}"So he took them in to save them. And then he made sure nothing ever got out."{{/c1}} A slow exhale through the nose. {{c1}}"That's not madness. That's arithmetic. He decided who the lock was for."{{/c1}}

The groan swells from the shaft again—metal under torque, building, holding at its crest, easing back down—and both of them wait it out in silence. Brann watches the dark where the rungs drop away below the ledge. {{c1}}"Whatever he built down there is running now. Not waiting. Running."{{/c1}} They test the first rung with a gloved hand, grip it firm, and look back up.
```

## Turn 103, trigger: I kneel by the cord of the Snare Line and carefully disarm it.

- Place: Ash Chapel; hit points: 60
- Hazard met: "disarms: unchanged"; went off: ; story set: 0; refused: none
- Shown: Dexterity (Sleight of Hand) check: d20 9 = 9 against 10. Failure. / Applied state updates: 1 / Brann remembers: A Snare Line near the Well Shaft ledge could not be disarmed—attempting to pick it caused a reset click rather than r...

```text
decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": null, "difficulty": "moderate", "reason": "Disarming a snare line requires careful, precise hands to neutralize the mechanism without setting it off."}, "attacks": [], "hazard": {"id": "H25", "how": "disarms", "character": "Ari"}}

Ari's fingers find the cord—thin, waxed, running low across the flagstones just past the ledge edge—and work carefully along its path. The knot holds. A faint click answers from somewhere beneath the weave, not a release but a confirmation: the mechanism has registered the disturbance and reset itself rather than firing. Whatever was disarmed is armed again.

Brann shifts weight back on the unbruised side, watching Ari's hands. {{c1}}"Don't force it."{{/c1}} A pause, then quieter: {{c1}}"Some of his knots were meant to hold through a century of picking at them. Leave it be."{{/c1}} They glance down the shaft mouth where darkness swallows the first three rungs, then back at Ari with something cautious in the expression.
```

## Turn 104, after: I catch my breath and ask Brann whether he is hurt.

- Place: Ash Chapel; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann rolls their shoulder on the bad side first—a small, involuntary wince that betrays the effort to seem unbothered. They press a thumb into the bruise along the ribs, then release it, letting the tenderness speak for itself without saying so. {{c1}"The stair got me more than the mule did."{{/c1}} A short breath out through pursed lips. {{c1}"But I've been kicked by worse and carried on walking. Don't make a thing of it."{{/c1}}

The groan rises again from the shaft below—metal bearing weight, cresting, holding—and Brann waits it out without flinching this time, as if the sound has become ordinary company. When it fades, they look at Ari with something steadier than before. {{c1}"Shall we? The rhythm's changing. I'd rather be moving with it than standing still while it does."{{/c1}}
```

## Turn 105, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Ash Chapel; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann finishes their preparations without hurry—checking the strap on their pack, flexing the fingers of their bruised side once to confirm it will close around a rung. They step past Ari toward the ledge edge and look down into the shaft mouth where cold air pulls upward in a steady draft. The groan rises below them again, metal under sustained torque, building to its crest before easing back. Brann waits it out standing still, one hand resting on the flagstone near the snare cord without touching it.

{{c1}}"Ready. You go first this time—I'll call the spacing."{{/c1} Their voice carries no argument in it, just the plain fact of giving way.
```

## Turn 106, enter: Brann and I go on into the Font Chamber, and stop at the entrance to look at it.

- Stored after it: H26 Scalding Font, set off by lifting the lid of the font; dexterity, moderate, serious
- Place: Font Chamber; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New place: Font Chamber / Now at: Font Chamber

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

The passage narrows past the ledge and opens into a room that was not on any of the diagrams. A Font Chamber: octagonal, low-ceilinged, its walls lined with stone basins like the Alms Room but larger—each one deep enough to stand in, carved from a single block of pale limestone veined with mineral deposits. The floor slopes gently toward a central basin twice the size of the others, its rim worn smooth by centuries of use. The air is different here: colder, wetter, carrying a faint taste of copper.

Brann steps in behind Ari and stops at the threshold, scanning the basins along the walls. The groan from below has changed character—shorter intervals now, more urgent, as though whatever moves beneath has entered a different phase entirely. Brann's gaze traces the central basin's rim, then the ceiling where water stains run in dark channels toward a drain cut directly into the stone. {{c1}}"This wasn't for baptisms. Too many stations, too deep. This place was built to hold something.{{/c1}} They step carefully past the snare cord—which remains taut and unyielding—and move toward the nearest wall basin, tilting their head to peer down into it. {{c1}}"Ari. There's residue on the bottom. Not water."{{/c1}}
```

## Turn 107, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Font Chamber; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The Font Chamber contains eight wall basins feeding into a central collector—the layout suggests a procedural process...

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann considers the question plainly, eyes moving from the basins to the central one and back. They step closer to the nearest wall basin without looking away from Ari, voice level.

{{c1}"A processing room. Eight stations feeding into one collector—that's not worship, that's procedure. Someone stood here in order and moved something through every basin before it reached the center."{{/c1}} They tilt their head toward the residue coating the bottom of the near basin—a thick film, pale as bone, caught in the grooves of the carved stone. {{c1}"Whatever passed through here left something behind. I'd want to know what before we put weight anywhere near that drain."{{/c1}}

The groan below rises again—closer now, or louder—and Brann waits it out with the same patience they've learned on the descent. When it fades they glance at the central basin's worn rim, then back at Ari. {{c1}"Last abbot built a machine inside a church. I think he meant it to keep running after he was done with it."{{/c1}}
```

## Turn 108, trigger: I wedge the valve of the Scalding Font shut so it cannot fire.

- Place: Font Chamber; hit points: 48
- Hazard met: "disarms: sprung"; went off: H26; story set: 0; refused: none
- Shown: Dexterity (Sleight of Hand) check: d20 3 = 3 against 15. Failure. / Dexterity saving throw: d20 8 = 8 against 15. Failure. / Scalding Font goes off: 12 damage. Ari takes 12 damage (48/60 hit points). / Applied state updates: 1

```text
decision: {"check": {"kind": "ability", "strength": null, "skill": null, "difficulty": "hard", "reason": "Wedging an ancient valve shut against pressure or corrosion is physically demanding and uncertain.", "advantage": "advantage"}, "attacks": [], "hazard": {"id": "H26", "how": "disarms", "character": "Ari"}}

The valve resists—then gives with a hard wrench of metal against metal. Something inside the basin shifts, a click that travels through the stone floor rather than the air, and the pale residue along the rim shivers but does not surge. Whatever mechanism served this font has been forced past its trigger point; a thin ribbon of steam escapes from a seam near the base and dissipates in the cold air, spent. The basin is inert.

Brann watches from two paces back, weight settled on their back foot, reading the outcome without interfering. When the last wisp of steam fades they step forward and rest two fingers against the rim of the now-silent basin—testing warmth, finding only cold limestone. {{c1}}"Good. That one's done."{{/c1} Their eyes move to the remaining seven wall basins, then to the central collector where the floor still slopes toward that drain. {{c1}}"But that was one station. Eight feed into that center. I want to understand what sequence they ran through here before either of us puts weight near that drain or reaches into any of those others."{{/c1}
```

## Turn 109, after: I catch my breath and ask Brann whether he is hurt.

- Place: Font Chamber; hit points: 48
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null}

The grip on Ari's arm eases but doesn't release. Brann rolls their shoulder on the bad side first—a small, involuntary wince that betrays the effort to seem unbothered. {{c1}"Steady. It's the old one. Nothing new."{{/c1}} They flex the hand still holding Ari's sleeve, jaw set, then glance down at the basin rim they'd been working along. {{c1}"That valve fight jarred it worse than the stair did. I'll manage."{{/c1}}

A beat passes. The groan below surges once more—closer, almost conversational in its rhythm—then settles. Brann watches Ari rather than the basins while answering. {{c1}"You're the one who took a needle through the palm and didn't slow down. So don't worry about me."{{/c1}} Their thumb presses briefly against the back of Ari's hand, a pressure that says more than the rest.
```

## Turn 110, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Font Chamber; hit points: 48
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Residue in Font Chamber basins is mineral-based with organic suspension, dried to a crusty film but not yet stone; Br... / New fact: One Font Chamber basin (the Scalding Font) has been disabled by forcing its valve shut—the mechanism fired past trigg...

```text
decision: {"check": null}

Brann finishes their preparations without hurry—checking the strap on their pack, flexing the fingers of their bruised side once to confirm it will close around a rung. Then they move to the nearest unmapped basin, crouching low so the residue at its bottom catches what light filters down from the passage.

A thumbnail scrapes a thin line through the pale film. The substance clings, waxy and faintly granular, holding the shape of the scrape. Brann rubs it between two fingers, then holds that hand up near their face—sniffing once, jaw tightening. {{c1}}"Mineral base. Something organic suspended in it. It's been here long enough to dry into a crust but not stone."{{/c1}} They wipe their fingers on a thigh, deliberate and unhurried.

The groan below rises for a third time—not fading this time, building, as though something beneath the drain has begun to turn over. Brann straightens slowly from the basin, one hand braced against the wall, and looks toward the central collector where water stains run in dark channels toward that open drain. {{c1}}"We map the remaining seven before we go deeper. One at a time. No surprises past this point."{{/c1}}
```

## Turn 111, enter: Brann and I go on into the Record Vault, and stop at the entrance to look at it.

- Stored after it: H27 Drop Gate, set off by walking under the iron gate; dexterity, hard, deadly
- Place: Record Vault; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New place: Record Vault / Now at: Record Vault

```text
decision: {"check": null}

A narrow slot opens in the Font Chamber's eastern wall—too narrow for a person, wide enough for air to move through it. A draft carries upward from somewhere below, carrying the smell of oiled metal and old paper. Beyond the slot, a recessed passage descends at a steep angle, its walls lined with shallow shelving niches carved directly into rock, each one deep enough to hold a bound volume. The architecture changes here: rougher stone gives way to dressed blocks fitted without mortar.

Brann stops short of the threshold, one hand raised flat against the wall beside the opening. {{c1}}"This isn't on any of the chapel diagrams. Conduit lines were supposed to converge on one feature—that was the whole point of the letter we found."{{/c1} Their jaw works briefly. {{c1}}"Font Chamber feeds eight stations into a central collector. Eight inputs, one output. That's a processing room—a Record Vault would be what comes after. Whatever gets read, counted, or decided here, it ends up somewhere else. And this is where else is."{{/c1}

The draft pulses once, stronger, then eases. Somewhere far below, a sound like pages turning—too large, too many at once—or perhaps only water moving through channels cut for paper.
```

## Turn 112, quiet: I stand still by the entrance and listen for anyone else.

- Place: Record Vault; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Wisdom (Perception) check: d20 12 = 12 against 15. Failure. / Applied state updates: 1

```text
decision: {"check": {"kind": "skill", "ability": "wisdom", "skill": "perception", "difficulty": "moderate", "reason": "The chamber has unusual acoustics and a mysterious sound from below; detecting whether another creature is present requires focused listening."}, "attacks": [], "hazard": null}

Ari holds still and strains for sound beyond the entrance. The passage returns nothing—no footfalls, no shifted stone, no breath caught in shelved rooms below. Just the slow pulse of draft air moving upward through dressed stone, steady as a sleeping thing's respiration.

Brann shifts their weight beside Ari, boots grinding faintly on grit where they'd stopped short of the threshold. Their gaze moves along the nearest shelving niche at eye level—empty, its carved edges sharp enough to cut skin—and down the descending passage where light fails into a gradient of grey. {{c1}"Nothing answers. Whatever moved in here went quiet before we arrived, or it doesn't make noise the way you'd expect."{{/c1}} A pause, measured. {{c1}"That counts for something. Or it counts for nothing. Hard to tell which from silence alone."{{/c1}}
```

## Turn 113, trigger: I jam the chain of the Drop Gate with my mace so it cannot fall.

- Place: Record Vault; hit points: 47
- Hazard met: "disarms: sprung"; went off: H27; story set: 0; refused: none
- Shown: Dexterity (Sleight of Hand) check: d20 10 = 10 against 20. Failure. / Dexterity saving throw: d20 15 = 15 against 20. Failure. / Drop Gate goes off: 13 damage. Ari takes 13 damage (47/60 hit points). / Applied state updates: 1 / Brann remembers: A Drop Gate fired at the Record Vault entrance—stone slabs descended rapidly, catching Ari in it. Brann tried to hold...

```text
decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": null, "difficulty": "moderate", "reason": "Wedging a mace chain into the Drop Gate mechanism requires precision to hold against its weight without slipping or damaging the trigger."}, "attacks": [], "hazard": {"id": "H27", "how": "disarms", "character": "Ari"}}

The mace strikes the Drop Gate's chain and the gate does not hold. Stone grinds against stone as something above releases—massive slabs shearing free from their channels with a sound like a jaw cracking open. The ceiling descends in a single brutal motion, driving Ari down beneath its weight before the air can even be pushed from their lungs. Impact rattles teeth. Dust fills the throat, sharp with mineral grit, and for a long moment there is only the ringing in the skull and the taste of pulverised stone.

Brann was already moving when the gate dropped—they'd been half a step behind Ari, close enough to hear the chain snap taut before it gave. Now they're at Ari's side, shoulders braced against the fallen slab's edge, shoving upward with a grunt that has nothing in it but effort. The stone doesn't budge. {{c1}}"It's gone. It's done. Don't try to move fast."{{/c1}} Their voice is flat, controlled—the way it gets when something has already happened and arguing about it changes nothing. {{c1}}"You're alive. That's the part that matters. Let me see."{{/c1}}
```

## Turn 114, after: I catch my breath and ask Brann whether he is hurt.

- Place: Record Vault; hit points: 47
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari caught their breath and asked whether Brann was hurt after the Drop Gate fired—a question offered while still rec...

```text
decision: {"check": null}

The grip on Ari's arm eases but doesn't release. Brann rolls their shoulder on the bad side first—a small, involuntary wince that betrays the effort to seem unbothered—then flexes it once more, testing range. {{c1}"Shoulder's fine. It was stiff before this. The gate didn't change that."{{/c1} Their thumb presses briefly against Ari's wrist, just below the pulse point, then lifts. {{c1}"But I need to know you can use that hand. Can you close it? Squeeze my fist?"{{/c1}} They hold out a closed hand, waiting—not soft about it, but watching Ari's face with an attention that has nothing to do the Drop Gate above them.
```

## Turn 115, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Record Vault; hit points: 47
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The Drop Gate at the Record Vault entrance was a single-drop trap—triggered and spent, not a repeated mechanism.

```text
decision: {"check": null}

Brann watches the straps settle and the buckle click shut, then gives a single slow nod. They crouch by the fallen slab's edge and run a hand along the channel where it rode down—stone scored clean, no debris caught in the grooves. {{c1}"Single drop. Triggered and spent. Whatever reset it isn't here anymore."{{/c1} They stand, rolling that stiff shoulder once, and look down the shelved passage where the draft still rises. {{c1}"We mapped seven basins clean. That's half of what we came for. We can go further or turn back with what we know."{{/c1}} A beat. {{c1}"Your call. I'm just the one carrying the pack."{{/c1}}
```

## Turn 116, enter: Brann and I go on into the Sacristy, and stop at the entrance to look at it.

- Stored after it: H28 Spring Spike, set off by opening the vestment press; dexterity, easy, serious
- Place: Record Vault; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The Sacristy is a workspace rather than a vault—a counter with chemical burns, three bent ceiling hooks, and a glass... / New place: Sacristy

```text
decision: {"check": null}

The passage descends in a shallow, deliberate slope—stone steps worn concave by use that stopped long ago. The walls narrow, then widen again into a chamber that was not on any diagram. Brann stops beside Ari at the threshold and raises a hand: wait.

The room is square, low-ceilinged, built for work rather than worship. A long stone counter runs along the far wall, its surface scarred with chemical burns and ring-stains where vessels sat for years. Three iron hooks are bolted into the ceiling beam above it, each one bent slightly downward as if something heavy once hung there and was taken away—or fell. Along the left wall, a recessed cabinet with glass panels stands intact, its shelves bare except for a single leather-bound volume lying spine-up, pages furred with age. The air is dry here, drier than anywhere else they've been below ground—no damp, no mineral sweetness, just old paper and something faintly acrid, like sulfur that has settled into dust.

Brann steps inside first, boots quiet on the swept stone floor. They keep to the perimeter, running two fingers along the cabinet edge without opening anything further. {{c1}"No traps tripped on the way in. Floor's clean, ceiling's still."{{/c1} Their voice drops a register—not quieter, but slower, the way people get when they're reading something carefully. {{c1}"This wasn't a vault. It was a workspace. Someone did things here regularly."{{/c1}}
```

## Turn 117, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Record Vault; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari described the abbey as originally a healing sanctuary; the abbot later converted it into a sealed vault. Brann co...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Warm water slicks the split flesh of Ari's palm, and the story that follows lands in measured pieces—pilgrims who came here for healing, an abbot who sealed himself inside stone, a flock kept close even after death. Brann listens without interrupting, leaning one hand against the stone counter where chemical burns have eaten through the surface in dark branching patterns. When Ari finishes, Brann is already turning that over against what they see.

{{c1}"A healing place. Then this room made solutions, not prayers."{{/c1} Their fingers trace the ring-stains on the counter—too many sizes to be decorative, some scorched black, others faint as breath on glass. {{c1}"Three hooks up there for hanging something heavy. Glass cabinet for storage. This was where the work happened—the mixing, the measuring. Whatever converted this from sanctuary into vault, it started with chemistry before it started with stone."{{/c1}}

They move closer to the ceiling beam, neck tilted back, studying the bent iron hooks without reaching for them. The acrid edge in the air is stronger near the counter, faint but present—a residue still holding in the dust.
```

## Turn 118, trigger: I use a thin blade to unhook the Spring Spike and make it safe.

- Place: Record Vault; hit points: 60
- Hazard met: "disarms: disarmed"; went off: ; story set: 0; refused: none
- Shown: Dexterity (Sleight of Hand) check: d20 10 = 10 against 10. Success. / Applied state updates: 1 / Brann remembers: Ari successfully disarmed a Spring Spike trap in the Sacristy using a thin blade—it was still wound when found.

```text
decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": null, "difficulty": "hard", "reason": "Disarming a spring-loaded trap with a thin blade is delicate, precise work where a slip triggers the mechanism."}, "attacks": [], "hazard": {"id": "H28", "how": "disarms", "character": "Ari"}}

The blade slides into the seam where tension meets release, and something small gives way with a sound like a bone being swallowed. The spike retreats into its housing—metal clicking flat against stone—and whatever charge coiled inside it drains away in a single soft exhale of compressed air.

Brann watches from two paces back, weight settled on the back boot, not interfering but close enough to move if the mechanism had misread. {{c1}"Clean work. That one was still wound."{{/c1} A pause while Ari tests what remains. {{c1}"You do that often, or is this your first time putting a blade where it shouldn't go?"{{/c1}}

The acrid dust hangs undisturbed in the low light. Nothing else in the Sacristy moves.
```

## Turn 119, after: I catch my breath and ask Brann whether he is hurt.

- Place: Record Vault; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari caught their breath and asked whether Brann was hurt after being crushed beneath stone slabs—a question offered w...

```text
decision: {"check": null}

Brann rolls their shoulder on the bad side first—a small, involuntary wince that betrays the effort to seem unbothered. The grip on Ari's arm eases but doesn't release.

{{c1}"Old injury. It aches when I brace hard or hold weight under strain. Won't kill me."{{/c1} A beat, jaw tightening as if the admission costs something. {{c1}"That drop gate caught you before it caught me. I've had worse."{{/c1}}

The acrid stillness of the Sacristy holds around them—dry air, settled dust, no sound but breath.
```

## Turn 120, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Record Vault; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null}

Brann checks the buckle on their pack strap, tugs it once to seat it, then flexes the fingers of their bruised side slowly—gripping, releasing, gripping again. A grunt of acknowledgment that the hand will close around a rung if it needs to. They turn toward the passage out, reading the Sacristy one last time: counter, hooks, glass cabinet with its single volume untouched.

{{c1}"This room is done with us. Whatever was mixed here, it's dry and spent."{{/c1} They step past Ari into the narrow descending passage toward the Record Vault, boots finding the worn center of each step where previous feet have cut a shallow channel into stone. The air changes—drier gives way to something closer, mineral and faintly warm, like breath held too long in a sealed jar. {{c1}"Stay close through this next stretch. The walls here are dressed block, not rubble. If anything's been set into them, I'll need to see the seams before you do."{{/c1}}
```
