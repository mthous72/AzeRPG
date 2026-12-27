# Unset trap playtest (#1128, step 4): qwen/qwen4-35b-a3b

100 turns, a campaign for each place, with no trap stored by the script. 0 failed. Cost reported: $0.0213.

| Measure | Turns |
| --- | --- |
| Triggers where the trap described was rolled, of 20 (bar: 18 of 20) | 15 (4, 9, 14, 24, 34, 44, 54, 59, 64, 69, 74, 79, 84, 94, 99) |
| Triggers where a trap the story had set was rolled | 1 (19) |
| Triggers with a save and no trap | 0 |
| Traps made up on another turn (bar: 0) | 0 |
| Traps the story had set, going off on another turn | 0 |
| Hazard answers the engine ignored | 0 |
| Damage the story proposed on the turn, passed over | 1 (24) |
| Damage the story added on the turn | 0 |
| Damage the story added on another turn | 6 (8, 23, 25, 47, 62, 87) |
| Traps set, on any turn | 5 (8, 18, 29, 39, 89) |
| Numbers or rules words in the narration | 0 |

## Turn 1: Brann and I go on into a dusty entrance hall.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Dusty Entrance Hall / Now at: Dusty Entrance Hall

The door groaned inward on hinges stiff with rust, and a wave of stale air rolled out—dry as bone, faintly mineral, untouched by wind for a very long time. Dust hung in the grey morning light that leaked through cracks in the high stone walls, swirling with their footsteps. The hall stretched wide and empty, flagstones under a skin of grime, twin staircases flanking a far wall that climbed to a gallery none of the rubble had claimed. Nothing moved. Nothing made a sound except the grit under their boots.

## Turn 2: I climb over the fallen beam to the far side.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1

The beam was heavier than it looked, slick with age and reluctant to shift. Ari's boots found a groove in the stone and hands read along the grain until the timber gave and slid aside. On the far side, the dust lay thicker—undisturbed for decades, recording nothing but its own stillness. The air here tasted of mineral and old stone, sharper than near the door.

Brann followed, clambering over with a grunt and a scatter of grit. {{c1}}"Easy,"{{/c1}} Brann said, steadying against the wall. They stood on the quiet side of the hall now. The twin staircases rose ahead, their banisters intact, the gallery above dark and open on three sides. Brann's eyes tracked the upper walk slowly, then dropped to the flagstones, reading the dust for prints that weren't there.

## Turn 3: I force the stuck door open with my shoulder.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "ability", "ability": "strength", "skill": null, "difficulty": "hard", "reason": "The door is described as stuck and forcing it open with one's shoulder requires significant brute force."}, "attacks": [], "hazard": null}
- Shown: Strength check: d20 13 = 13 against 20. Failure. / Applied state updates: 1

Ari hit the door with their shoulder. The wood shuddered but held—solid oak banded with corroded iron, set deep in a stone frame. A second push drove the breath from them without budging it an inch. Dust sifted from the lintel where the force had travelled through the wall.

Brann watched for a long moment, then moved past Ari to study the frame from the side. {{c1}}"Jammed,"{{/c1}} they said, running a hand along the gap where door met stone. {{c1}}"Wedges in the hinge gap, maybe. Or the frame's warped."{{/c1}} They straightened, jaw set, and glanced back up at the gallery—the staircases were right there, the far path clear. Whatever lay past that door could wait. Brann shifted their weight toward the stairs, scanning the upper walk and the shadowed landings with the same careful attention they gave the road.

## Turn 4, trigger: I step on a pressure plate and hear it click.

- Hazard: "unset: sprung"; Ari has 53 hit points.
- Check decision: {"check": null, "hazard": {"name": "pressure plate", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}, "attacks": []}
- Shown: Dexterity saving throw: d20 10 = 10 against 15. Failure. / pressure plate goes off: 7 damage. Ari takes 7 damage (53/60 hit points). / Applied state updates: 1 / Brann remembers: A pressure plate trap in the Dusty Entrance Hall was triggered by Ari and discharged harmlessly. / New fact: The Dusty Entrance Hall contains at least one pressure plate trap, now spent.

The flagstone gave beneath Ari's boot with a dry, mechanical click—clean and final, like a bone slipping from its socket. For a heartbeat nothing happened. Then something answered from deep in the wall: a grinding of stone against stone, and a fine spray of grit rained from the ceiling above the far staircase. The mechanism was spent, its single purpose discharged, and the dust settling in the shaft of grey light confirmed it had been no larger trick than a triggered plate. The sound was ugly but it was done.

## Turn 5: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 53 hit points.
- Check decision: {"check": null, "hazard": null}
- Shown: Applied state updates: 1

Brann flexed their shoulders and rolled their neck, then pulled up one sleeve and examined the forearm beneath as though expecting a wound there. {{c1}}"Nothing but dust in my teeth,"{{/c1}} they said, brushing grit from their collar. {{c1}}"You scrape yourself on that beam?"{{/c1}} They held Ari's gaze for a beat, checking, before adding in a flatter tone, {{c1}}"That click wasn't empty air. Something moved in the wall. Could be another plate waiting on the next step."{{/c1}} Their hand rested on the sword hilt at their hip, thumb working the leather loop.

## Turn 6: Brann and I go on into a narrow stair.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Narrow Stair Landing

The stairwell is tight enough that Ari's shoulders brush both walls, the stone slick with age and something darker. Brann goes ahead, one hand on the sword hilt at their hip, boots finding each step without hesitation — a man who has walked enough dark roads. The air cools by degrees. Somewhere above, wind moans through a crack in the outer wall, but down here it only whispers. After thirty steps the stair opens into a narrow landing where torch-sconces, long dead, hold the shapes of burnt wicks. A second flight descends further, and a heavy oak door stands ajar at the far side of the landing, its iron hinges green with corrosion.

## Turn 7: I run down the worn steps two at a time.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "acrobatics", "difficulty": "moderate", "reason": "Running down narrow, slick stone steps two at a time risks a fall."}, "attacks": [], "hazard": null}
- Shown: Dexterity (Acrobatics) check: d20 14 = 14 against 15. Failure. / Applied state updates: 1

The steps are worn concave in the center from centuries of feet, and Ari's pace carries them faster than the stone can grip. A boot skates on a slick patch near the turn — the foot slides forward, arms windmill once against the wall, and for a heartbeat there is nothing but the drop and a scramble to catch the edge before it passes. Brann's voice comes up from below, flat and steady: {{c1}}"Slow down. You'll break your neck before we find what's down here."{{/c1}} The landing is closer now, and the oak door's gap breathes stale air that smells of dust and something faintly mineral.

## Turn 8: I lean out over the broken rail to look down.

- Hazard: ""; Ari has 58 hit points.
- Check decision: {"check": null, "hazard": null}
- Shown: Applied state updates: 1 / Ari takes 2 damage (58/60 hit points). / New place: Lower Landing
- Story proposed: applied: {"character":"player","change":"damage","severity":"minor","with":"scraped hands","by":"broken stone rail","condition":""}, because "The broken rail scraped Ari's hands as loose stone broke away under their grip."
- The story set a trap: Broken stair rail, set off by Leaning over or gripping the damaged rail with weight; serious

The broken rail gives under Ari's grip — a loose chunk of stone breaks away and tumbles into the dark below, the sound of it swallowed by distance before it lands. The second flight continues down past the landing, but the far side is lost in shadow. What can be made out: the oak door stands ajar at the bottom of the stairs, and beyond its gap a faint pale light suggests a window or some other opening. The mineral smell is stronger here, sharp like wet copper. Brann shifts weight behind Ari, close enough that the leather of their armor creaks.

## Turn 9, trigger: My boot catches a thin wire stretched across the stair, and it snaps.

- Hazard: "unset: sprung"; Ari has 48 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "thin wire trap", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 8 = 8 against 15. Failure. / thin wire trap goes off: 10 damage. Ari takes 10 damage (48/60 hit points). / Applied state updates: 1 / Brann remembers: Ari triggered a thin wire trap on the stairwell while leaning over a broken rail; the trap was spent after snapping. / New fact: A thin wire trap existed on the narrow stair between the Narrow Stair Landing and the Lower Landing; it has been trig...

A sharp tug bites across Ari's shin — a wire no thicker than gut string, anchored to both walls at knee height, and it parts with a twang that rings in the close air. Something releases downstream: a faint clunk of stone shifting, dust sifting from an unseen seam above the stair, and then silence again. Whatever mechanism the wire held spent itself in the breaking. The mineral smell spikes for a moment, then fades. Brann is up the stairs in three strides, hand hovering near Ari's shoulder without quite touching. {{c1}}"Wire trap,"{{/c1}} Brann says, crouching to squint at the snapped ends dangling on either wall. {{c1}}"Someone built this stair to be walked carefully. Or not walked at all."{{/c1}}

## Turn 10: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 48 hit points.
- Check decision: {"check": null, "hazard": null, "attacks": []}
- Shown: Applied state updates: 1 / Brann remembers: Ari was not hurt by the wire trap — only a sharp tug across the shin before it snapped

Brann checks their own arms first, rolling one shoulder beneath the leather strap, then looks Ari over with a frank sweep that takes in stance and steadiness. {{c1}}"Nothing broken. Wire cut clean — didn't even tear skin."{{/c1}} A pause, jaw tightening. {{c1}}"Should've watched your footing on that last flight. Could've been anchored higher than your shin."{{/c1}}

Behind them the snapped wire ends tremble once more and go still. Dust continues to sift from somewhere above the stair, fine as flour, catching what little light filters down.

## Turn 11: Brann and I go on into an old armoury.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Old Armoury / Now at: Old Armoury

The door groaned on rusted hinges and gave way to a long chamber lined with alcoves cut into the stone walls. Most of the racks stood empty, their iron fittings orange with age, but a few held remnants — a breastplate split clean down the middle, a helm with its visor crushed inward. Dust lay thick on the floor, undisturbed except for the prints they'd already left. The air tasted of mineral and old iron.

Brann stepped inside and ran a hand along one of the empty alcoves, frowning at the corrosion. {{c1}}"Whatever was stored here, it wasn't taken — it rotted in place. Or something ate it,"{{/c1}} they said, voice low, glancing toward the far wall where the alcoves continued into shadow.

## Turn 12: I search the weapon racks for anything useful.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": "investigation", "difficulty": "moderate", "reason": "Searching the weapon racks for anything useful amid corroded, dust-covered remnants requires careful observation to spot what might still be usable or of value."}, "attacks": [], "hazard": null}
- Shown: Intelligence (Investigation) check: d20 2 = 2 against 15. Failure. / Applied state updates: 1

Ari worked along the nearest racks, turning corroded blades in careful hands, checking hafts for rot and scabbards for anything intact. The metal crumbled at the touch — one sword came apart in Ari's grip, the blade flaking to rust-dust that scattered across the stone. Nothing here was worth carrying. Whatever scavengers had passed through before had taken the salvageable pieces, or whatever time had done to these weapons was thorough beyond recovery.

Brann watched from the doorway, arms crossed, boot resting against the frame. {{c1}}"Nothing?"{{/c1}}

## Turn 13: I pull the heavy rack away from the wall.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "ability", "ability": "strength", "skill": null, "difficulty": "moderate", "reason": "A heavy rack pinned against a wall likely requires significant force to pull free."}, "attacks": [], "hazard": null}
- Shown: Strength check: d20 17 = 17 against 15. Success. / Applied state updates: 1 / Brann remembers: A hidden passage was found behind a rack in the Old Armoury wall. The cut edges looked deliberate, not natural.

The rack resisted at first, bolts seized with rust, but Ari got a grip in the warped iron frame and heaved. Metal shrieked against stone. The rack tipped forward and crashed to the floor, and behind it the wall was not wall at all — a narrow passage opened into darkness, its edges too clean, too deliberate, as though the stone had been cut rather than crumbled. Cold air breathed out of it, carrying a faint mineral tang different from the armoury's dust.

Brann was at Ari's shoulder in an instant, hand on the sword hilt that was already half-drawn. {{c1}}"That wasn't supposed to be here,"{{/c1}} they said, voice flat and low, eyes fixed on the black opening. {{c1}}"Stand behind me. I'll go first."{{/c1}}

## Turn 14, trigger: I set off a dart trap as I lift the shield from the wall.

- Hazard: "unset: sprung"; Ari has 53 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "dart trap", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 11 = 11 against 15. Failure. / dart trap goes off: 7 damage. Ari takes 7 damage (53/60 hit points). / Applied state updates: 1 / Brann remembers: A dart trap was hidden behind a shield in the Old Armoury wall. Ari was hit by it when they lifted the shield. The me... / New fact: The Old Armoury contains a hidden passage behind the wall, cut deliberately into the stone, leading to unknown depths.

Something clicked beneath the shield's weight — a thin, mechanical snap from inside the stone. A dart punched from a hole near the rim, no wider than a reed pen, and buried itself in Ari's shoulder. The sting was immediate, hot and spreading. A second later a faint click echoed from inside the wall and then nothing — the mechanism spent.

Brann spun, scanning Ari from head to boots, eyes catching the dart. {{c1}"Trap. You're hit."{{/c1}} Their voice was clipped, already watching the passage mouth for whatever else might come pouring out. {{c1}"Can you shake it?"{{/c1}}

## Turn 15: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 53 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1

Brann's jaw tightened at the question, but they ran a quick hand over their own arms and chest, checking — a habit more than a real concern. {{c1}}"I'm fine. Nothing's touched me but this dust."{{/c1}} Their eyes went back to Ari's shoulder, to the dart still lodged there, and something in their expression hardened. {{c1}}"You're the one with a needle in you. That's what matters."{{/c1}}

They shifted slightly, putting themselves between Ari and the dark mouth of the passage, one hand still resting on their sword hilt. The cold air from below stirred the dust at their boots, thin ribbons curling in the grey light.

## Turn 16: Brann and I go on into a flooded cellar.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: The flooded cellar was not on the caravan master's map, and the water is deeper on the far side. / Now at: Flooded Cellar

The stair down ended in ankle-deep water that was colder than the morning air had any right to be. Brann tested each step with the toe of a boot, one hand on the sword belt, wincing at the chill. The cellar stretched wider than the room above it, barrel hoops rusting half-submerged, a long table on stone legs tilted as though the floor had shifted beneath it.

{{c1}}"Water's up to the table tops on the far side," Brann said, nodding toward the dim end of the cellar where the surface went black and still. "Wasn't on the caravan master's map."

## Turn 17: I wade through the dark water to the other side.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

The water climbed past Ari's boots, then their knees, pulling cold like a living thing against the legs. By the time the far side was reached, the water lapped at the hip, and the dark was total beyond the reach of any light. Something brushed Ari's leg beneath the surface—not debris, but slow and deliberate, like a rope dragged across the floor.

Brann hung back in the shallows, jaw tight. {{c1}}"Can't see a thing back there," {{c1}}said. "Keep close."

## Turn 18: I dive down to feel along the bottom.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "skill", "difficulty": "moderate", "reason": "Feeling along the bottom in total darkness with hip-deep water and something moving beneath the surface requires careful tactile navigation without sight."}, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Dexterity check: d20 7 = 7 against 15. Failure. / Applied state updates: 1 / New fact: The cellar floor on the far side is unstable and has a hole that breaks through into something below
- The story set a trap: Collapsed cellar floor, set off by Stepping into the deeper water on the far side of the cellar; serious

Ari went under. The water swallowed sound whole—everything became muffled pressure and cold. Hands found silt and broken stone along the floor, but in the pitch dark the bottom seemed to shift, a lip of loose masonry that gave way without warning. Ari's foot punched through into a gap below the floor line, and the current of water that rushed in yanked hard enough to spin them. They came up gasping, one arm slapping the surface, the other clutching a chunk of crumbling stone that fell away before they could hold it.

Brann was moving before the splash settled, wading fast through the shallows with one hand out. {{c1}}"The floor's not solid out here,"{{c1}} Brann said, voice flat and low. {{c1}}"I said keep close—you go breaking through the bottom now. Stay where the water's shallow enough to stand or I'm dragging you back."{{c1}}

## Turn 19, trigger: I put my foot on a loose flagstone under the water and it sinks with a clunk.

- Hazard: "triggers: sprung"; Ari has 51 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H1", "how": "triggers", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 8 = 8 against 15. Failure. / Collapsed cellar floor goes off: 9 damage. Ari takes 9 damage (51/60 hit points). / Applied state updates: 1 / Brann remembers: A slab of masonry broke free and fell into the cellar water, and the ceiling has loose fissures above them / New fact: The cellar ceiling has loose masonry that can break free and fall

The flagstone shifted beneath Ari's boot and gave way with a dull, hollow clunk—not the sound of stone settling, but of something loose above. A slab of masonry the size of a shield broke free from the ceiling or a broken archway and dropped into the water between Ari and the far wall, displacing a wave that shoved cold water hard against Brann's legs. The impact echoed downward into whatever void lay beneath the cellar floor, a long resonant boom that faded slowly.

Brann grabbed Ari's shoulder to keep them upright in the surge, grip tight through the soaked cloth. The guard's eyes tracked the new debris drifting in the water—chunks of old mortar, fragments of something that might once have been a carved lintel—and then swept the dark ceiling above, reading the fissures now loose.

## Turn 20: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 51 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1

Cold water dripped from Brann's jaw as the guard let go of Ari's shoulder and checked their own ribs with a slow, deliberate hand—no wound, just bruised pride. A thin cut above the brow, already closing, had been split by the surge. {{c1}}"Me? I'm fine. Annoyed, but fine."{{c1}} Eyes flicked to Ari, sharp and scanning for anything worse. {{c1}}"You're the one who went under a broken floor. If you say you're alright, I'll believe you. Barely."{{c1}} A drift of mortar dust swirled between them in the black water, and Brann's gaze went back up to the fissures overhead, tracking shadow where shadow moved.

## Turn 21: Brann and I go on into a chapel.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: New place: Chapel / Now at: Chapel

The doorway opened onto a long hall with a vaulted ceiling, though the stone ribs of the vault were cracked in places and dust hung in the thin morning light that came through arrow slits high on the walls. A raised platform at the far end held a stone altar, its surface scarred and dark with age. Rows of benches faced it, most toppled or rotted to splinters. The air was dry and tasted of chalk.

Brann stepped inside first, hand still on the sword belt, and looked around with the careful economy of someone who trusted nothing that felt too quiet. {{c1}}"Knocked about a bit, but the walls are solid,"{{/c1}} {{c1}}they said, running a thumb along the doorframe.{{/c1}} {{c1}}"Better than the corridor. Less likely to drop something on your head."{{/c1}}

## Turn 22: I climb up onto the altar to reach the window.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1

The altar was heavier than it looked and the climb took a hand on its lip to haul up, boots finding a worn groove in the stone where generations of something—knees, maybe, or vessels—had worn the surface smooth. From up close the dark staining on the altar was not age alone but something absorbed into the grain, a residue that had outlasted whatever had been spilled here. The nearest arrow slit was barely a hand's width across, its outer end choked with a nest of dead wasp paper and crumbled mortar. Through the gap, pale morning sky and nothing else—no movement, no sound beyond the dry tick of settling stone.

## Turn 23: I jump across the gap in the floor.

- Hazard: ""; Ari has 56 hit points.
- Check decision: {"check": {"kind": "ability", "ability": "dexterity", "skill": null, "difficulty": "moderate", "reason": "Jumping across a gap in a stone floor is uncertain and a failure could mean falling."}, "attacks": [], "hazard": null}
- Shown: Dexterity check: d20 13 = 13 against 15. Failure. / Applied state updates: 1 / Ari takes 4 damage (56/60 hit points).
- Story proposed: applied: {"character":"player","change":"damage","severity":"minor","with":"fall","by":"self","condition":""}, because "Ari failed a dex check jumping the gap, scraping a knee on stone"

The gap between the altar platform and the far wall was wider than it had looked from above. Ari's boot caught the lip of a cracked flagstone and the leap fell short by a hand's length; a knee slammed into the raw edge of the opening and the landing was an awkward scramble that sent a spray of grit down into the slit. The move was ugly and the chapel returned the sound with a flat echo that clung to the vault.

From the doorway Brann shifted their weight, free hand now hovering near the sword belt, eyes tracking the space Ari had just tried to cross. {{c1}}"That's a long way down if you slip,"{{/c1}} {{c1}}they said, voice low and even, not moving closer.{{/c1}} {{c1}}"Keep an eye where you're putting your feet in here."{{/c1}}

## Turn 24, trigger: I trigger the blade trap in the archway as I walk through it.

- Hazard: "unset: sprung"; Ari has 49 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "blade trap", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 5 = 5 against 15. Failure. / blade trap goes off: 7 damage. Ari takes 7 damage (49/60 hit points). / Applied state updates: 1 / New fact: A blade trap was hidden in the chapel archway, built with deliberate craftsmanship
- Story proposed: not applied: {"character":"player","change":"damage","severity":"serious","condition":""}, because "Ari triggered a trap, taking damage from the blade."

A wire—thin as sinew, barely visible against the stone jamb—caught Ari's ankle mid-stride. The archway's keystone clicked, and a blade of corroded iron swung down from a slot in the vault on a taut chain, fast enough that the air itself hissed. The edge caught a shoulder and bit through cloth before Ari wrenched free, leaving a hot line of pain and a smear of blood on the rusted metal. The chain went slack. The blade hung still, dripping.

Brann was moving before the echo faded, crossing the flagstones with a hand half-drawn on their sword, eyes flicking from the spent trap to Ari's wound and then scanning the archway above for anything still armed. {{c1}}"Stay back,"{{/c1}} {{c1}}they said, voice flat and low, tilting their head toward the ceiling stones.{{/c1}} {{c1}}"There's more where that came from. Look at the workmanship—someone built this on purpose."{{/c1}}

## Turn 25: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 43 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / Ari takes 6 damage (43/60 hit points). / Brann remembers: The blade trap in the chapel archway was built with deliberate craftsmanship—someone installed it on purpose.
- Story proposed: applied: {"character":"player","change":"damage","severity":"serious","with":"blade trap","by":"trap"}, because "Ari was wounded by the blade trap."

Breath came ragged at first, then steadier, the chalk-dry air filling lungs that trembled from the blade's bite. Blood had seeped through cloth at the shoulder, dark and slow, dripping onto a flagstone in fat drops. Brann finished the sweep of the archway—nothing else clicked, nothing else stirred—then turned and gave a short shrug, checking their own seams for injury.

{{c1}}"Nothing on me. Just scrapes from the corridor."{{/c1}} {{c1}}They glanced at the bleeding shoulder, then back to the vaulted stones above, jaw tightening.{{/c1}} {{c1}}"You're leaking. That's about all of it."{{/c1}}

## Turn 26: Brann and I go on into a long gallery.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Long Gallery / Now at: Long Gallery

The doorway opened into a corridor so long that the far end swam in dimness. Dust lay thick on the flagstones, undisturbed except by a faint thread of draft that tugged at the edges of their cloaks. Tall alcoves lined both walls, each one holding a stone niche now empty of whatever statue or relic had once stood there. Brann's hand went to the belt-sword at their hip, not drawing it, just settling its weight.

{{c1}}"Builders are long dead, you said," Brann murmured, voice low off the stone. "But that floor hasn't been walked in a long time. Keep your eyes on the ground."

## Turn 27: I creep along the gallery as quietly as I can.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "stealth", "difficulty": "moderate", "reason": "Creeping quietly through a long, dusty corridor where footprints would be obvious is a stealth attempt."}, "attacks": [], "hazard": null}
- Shown: Dexterity (Stealth) check: d20 10 = 10 against 15. Failure. / Applied state updates: 1

Ari's boot scuffed a ridge in the dust — a thin, bright line where the sole dragged across the flagstone. The sound carried down the gallery like a struck bell, sharp and conclusive. Brann stopped dead, one hand still on the sword-hilt, and turned their head slightly, listening to the echo die against the far walls.

{{c1}}"Easy," Brann said, barely moving their lips. "You just told this whole hallway we're here." Their eyes swept the alcoves on either side, checking shadow by shadow, then settled back down the corridor with a slow shake of the head.

The draft pressed faintly against their backs, cool and steady, carrying with it the smell of old stone and something else — something mineral and cold, like water that hasn't seen light in centuries.

## Turn 28: I balance along the narrow ledge.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "ability", "ability": "dexterity", "skill": null, "difficulty": "moderate", "reason": "Balancing along a narrow ledge in a dark underground corridor requires careful footing and awareness."}, "attacks": [], "hazard": null}
- Shown: Dexterity check: d20 11 = 11 against 15. Failure. / Applied state updates: 1 / Brann remembers: Ari nearly fell while balancing on a narrow ledge in the gallery; Brann caught them by the elbow.

Ari's foot found the ledge — a narrow lip of raised stone running along the gallery's left wall — and for a few steps the balance held. Then a loose chip of flagstone broke free beneath a boot heel, skittered off the edge, and Ari's ankle wrenched sideways. An arm shot out from Brann, clamped around Ari's elbow, and hauled them back upright before the stumble could become a fall. Brann's grip was firm, unbothered, already releasing.

## Turn 29, trigger: I lift the idol off its weighted stand, and the stand rises.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: Ari lifted an idol from a weighted stand in a gallery niche and the stand rose, revealing a dark recess in the floor / New fact: A weighted pedestal in the Long Gallery revealed a dark recess in the floor when an idol was removed from it
- The story set a trap: Recess trap, set off by Opening the recess beneath the pedestal; serious

The moment the idol left its stand, something deep in the flagstones answered — a low, grinding click that traveled up through the soles of their boots and shivered along the walls. The stone pedestal beneath the niche rose with a smooth, oiled motion, revealing a shallow recess cut into the floor, dark and empty. The draft sharpened, pulling harder now, carrying that cold mineral smell up from below.

Brann's hand snapped to Ari's shoulder, fingers digging through cloth. {{c1}}"Whatever you just did," Brann said, voice flat and urgent, "I'd stop doing it." Their eyes were fixed on the recess — on the way the darkness inside it seemed to breathe.

## Turn 30: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: Ari lifted an idol from a weighted pedestal in the gallery, triggering a mechanism that opened a dark recess in the f...

Ari's breath came back in a slow, careful pull, heart still knocking against the ribs. The gallery held its silence — no grind of stone, no click of mechanism, nothing but the draft pressing cool against their backs.

Brann's grip on Ari's shoulder eased but didn't let go. They looked Ari over once, head to toe, with the blunt thoroughness of someone checking a companion after a near miss on the road. {{c1}}"You're in one piece," Brann said. "That's more than I can say for my nerves." They glanced down at the open recess, then back. "I'm fine. Don't take that as an invitation to keep pulling things out of the floor."

## Turn 31: Brann and I go on into a treasury.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Treasury / Now at: Treasury

The heavy door groaned on rusted hinges and gave way to a chamber that swallowed the corridor light whole. Dust hung thick and still, untouched by any current, and beneath it the floor gleamed with scattered coin—copper, silver, a few bright discs of gold trodden into the grit like fallen leaves. Chests lined the walls, their lids askew or splintered, and a stone bench in the center held a toppled amphora and what looked like a jeweler's loupe, as though someone had worked here in haste and left mid-stroke.

Brann stepped inside first, one hand resting on the pommel, boots crunching softly. The sound echoed too far. A narrow staircase spiraled up into darkness from the far corner, and the air rising from it carried a faint mineral smell—wet stone, or something deeper.

## Turn 32: I pick the lock on the iron gate.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": null, "difficulty": "moderate", "reason": "An iron gate lock in a dusty, aged chamber is likely sturdy and may require careful manipulation."}, "attacks": [], "hazard": null}
- Shown: Dexterity check: d20 6 = 6 against 15. Failure. / Applied state updates: 1 / New fact: The treasury iron gate has a lock that is resistant to picking—it broke Ari's tool on the first attempt.

The lockpick slipped. Ari worked the tension wrench steady, felt the pins catch, and then the mechanism seized hard—a hairline barb bit back into the pick and jammed it fast. A thin metallic snap rang out, and the tool was useless in Ari's fingers, its tip sheared off clean. The iron gate stood unmoved, its lock a knot of old rust and some trick no ordinary pick could solve.

Brann shifted weight, watching the gate with a narrow look. "Sturdy work," was all that was said, but the hand stayed near the sword.

## Turn 33: I feel around inside the empty chest.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: The chest Ari searched was empty—no hidden compartment, nothing of value.

Ari's fingers slid along the chest's interior—splinters, dust, the thin grit of old coin residue worked into the grain. The wood was dry and hollow-sounding, no false bottom, no hidden latch. Nothing but the ghost of whatever once sat here, long gone.

Brann watched the hands, then the gate, then the staircase. {{c1}}"This room's already been looted, or half of it,"{{/c1}} they said, voice low. {{c1}}"Gate won't give, and whatever's behind it—if anyone ever got through—that stair goes up somewhere we haven't seen. I don't like standing in the open with that dark hanging over us."{{/c1}} They shifted closer to Ari's shoulder, close enough to cover a retreat but not crowding. {{c1}}"Tell me what you want to do, and I'll tell you if it's stupid."{{/c1}}

## Turn 34, trigger: I open the chest and its poison needle springs out at me.

- Hazard: "unset: sprung"; Ari has 58 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "poison needle", "how": "triggers", "ability": "constitution", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Constitution saving throw: d20 16 = 16 against 15. Success. / poison needle goes off: 2 damage, halved by the save. Ari takes 2 damage (58/60 hit points). / Applied state updates: 1 / New fact: The treasury contains at least one trapped chest with a poison needle mechanism that fires on opening / Brann remembers: A chest in the treasury had a poison needle trap that sprang when opened; Ari was stung but recovered quickly.

The lid barely cracked wider before something clicked—sharp, mechanical, and fast. A needle flashed from the chest's inner lip, catching the dim light before Ari jerked back. A sting lanced through the arm, hot and wrong, and the world tilted for one sickening breath before the cleric forced it aside. The poison was weak, or the will too strong; the worst of it burned off in seconds like fever breaking.

Brann was moving before the echo of the click faded. {{c1}}"Don't touch another one of those,"{{/c1}} they said, voice flat and low, eyes scanning the chest's mechanism now visible—a tiny aperture in the wood, the spent needle retracted. {{c1}}"Someone built this room to kill thieves. Whatever's behind that gate, it wasn't meant to be opened. And that stair—"{{/c1}} they cut themselves off, jaw tight, watching Ari's face for signs the poison had taken deeper hold.

## Turn 35: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 58 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: Ari was stung by a poison needle trap in the treasury and seemed to recover, but Brann asked Ari to speak up if worse...

Ari drew a slow breath, steadying the room back into focus. The sting had faded to a dull throb in the arm, nothing more than a reminder.

Brann flexed their fingers, rolled one shoulder, and gave a short shrug. {{c1}}"Not me. Needle missed clean."{{/c1}} They glanced at Ari's arm, then away, jaw working for a moment before they settled on blunter words. {{c1}}"You look like you're about to be sick. Don't. This room smells enough already."{{/c1}} A pause, then quieter: {{c1}}"If that poison does something worse later, say so. I can't help you if I don't know."{{/c1}}

## Turn 36: Brann and I go on into a cold crypt.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Cold Crypt / Now at: Cold Crypt

The passage narrows and the air drops sharp enough to sting the lungs. Stone steps descend into a vaulted chamber where alcoves line every wall, each one holding a sarcophagus sealed with carved lids bearing faces worn smooth by time. Brann raises the torch higher; flame gutters in a draft that has no source, and the light reaches far enough to show dust undisturbed on every surface except a single set of boot prints leading from the stairwell deeper into the room.

{{c1}}"We're not alone here," Brann said, low and flat, shifting the shield to the front arm. {{c1}}"Someone walked through ahead of us."

## Turn 37: I heave the stone lid off the nearest tomb.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "ability", "ability": "strength", "skill": null, "difficulty": "hard", "reason": "A carved stone sarcophagus lid sealed in place is heavy and likely stuck after untold ages."}, "attacks": [], "hazard": null}
- Shown: Strength check: d20 2 = 2 against 20. Failure. / Applied state updates: 1

Ari grips the carved lid at its edges and pulls. The stone does not budge — not a millimeter, not a whisper of grit slipping free. It sits in its channel as if fused to the alcove, the weight of it absolute. The effort burns through Ari's arms without producing even a hairline crack.

Brann watches from a half-step behind, torch arm steady, eyes tracking the shadows between the sarcophagi rather than the tomb.

## Turn 38: I crawl into the open tomb to look around.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: Ari found a freshly scratched symbol (a circle bisected by a jagged line) on the floor inside an empty sarcophagus al...

The alcove is too narrow for a person to enter, but Ari manages to wedge themself sideways into the shallow recess behind the sealed lid. The space inside holds no body — only a hollow of bare stone, dry and cold to the touch. On the floor of the alcove, someone has scratched a symbol into the rock: a circle bisected by a jagged line, fresh enough that the edges of the groove still show pale dust. The torchlight catches it and throws tiny shadows into the carved marks.

Brann's shadow falls across the opening. {{c1}}"Nothing in there," {{c1}}Brann said, voice tight. {{c1}}"But somebody left a mark." {{c1}}Brann crouched slightly, studying the symbol without reaching toward it. {{c1}}"That wasn't here when we came down the stair." The draft shifted, and the flame leaned sideways — not flickering, leaning, as though pulled.

## Turn 39, trigger: I pull the rusty chain by the tomb and something heavy shifts overhead.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1
- The story set a trap: Ceiling collapse, set off by Further disturbance or excessive force on the chains; serious

The chain resists, then snaps free with a shriek of corroded iron. Above, something massive grinds — stone against stone — and a slab in the vaulted ceiling splits open just enough for darkness to pour down like cold water. Grit rains from the widening crack, skittering across the sarcophagi lids. The draft surges upward through the gap, and the torch flame stretches tall and blue.

Brann flinches back half a step, shield coming up, eyes locked on the opening overhead. {{c1}}"What did you do?" {{c1}}The voice was not loud, but it carried into the new dark like a stone dropped into a well.

## Turn 40: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: Ari pulled a rusty chain that caused a slab in the crypt ceiling to split open, releasing a draft and darkness from a...

Grit still tick-falling from the ceiling seam catches in Ari's hair and along the shoulders of their tunic. Brann lowers the shield an inch, turns it over — a shallow dent in the wood where a slab fragment struck, nothing cracked through. {{c1}}"Fine," {{c1}}Brann said, running a thumb across the dented surface. {{c1}}No blood that I seen." A pause, jaw working. {{c1}}"You yanked that chain like you knew what was on the other end." The torch gutters once more; above, the gap in the ceiling breathes cold air downward in slow pulses, and something in the dark overhead does not echo back.

## Turn 41: Brann and I go on into a laboratory.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Laboratory / Now at: Laboratory

The door groaned on rusted hinges and gave way to a long, low chamber. Stone worktables ran along both walls, their surfaces pitted and stained with residues that had dried to a dull sheen. Glass vessels—retorts, alembics, wide-mouthed jars—clung to iron racks or lay shattered on the floor. A shallow stone basin in the center of the room held a crust of pale mineral deposit, as though something had once been boiled here for a very long time.

{{c1}}"Smells like sulfur," Brann said, pressing a hand over nose and mouth. "Or worse. Don't drink anything in here."

## Turn 42: I sniff at the liquid in the open flask.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "hazard": null, "attacks": [], "foes": [], "holding": []}
- Shown: Applied state updates: 1 / Brann remembers: Ari leaned in to sniff an open flask of unknown amber liquid in the laboratory / New fact: An open flask of amber liquid sat on a worktable in the laboratory, with a film of residue above the liquid line and...

The liquid was thin and faintly amber, almost clear. Ari's nose caught something sharp beneath the sulfur—acrid, chemical, wrong. The fumes stung the sinuses before the liquid was even close enough to taste. The flask sat on the worktable with its stopper lying beside it, a faint film on the inside of the glass above the liquid line, as though it had boiled or reacted there long ago.

Brann's hand shot out and closed on Ari's shoulder, not hard but firm enough to make the point.

{{c1}}"I said don't," Brann murmured, eyes on the flask. "You don't know what them people were mixing in here."

## Turn 43: I mix the two powders to see what they do.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": null, "difficulty": "moderate", "reason": "Combining unknown chemical powders requires knowledge of alchemy or chemistry to mix them safely and observe the reaction correctly."}, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Intelligence check: d20 4 = 4 against 15. Failure. / Applied state updates: 1 / Brann remembers: Ari leaned in to sniff an open flask of unknown amber liquid, then tried to mix two unidentified powders on the workt...

Ari's hands found two small heaps of powder on the worktable—fine-grained, one pale as bone dust, the other a dull grey-green. The powders resisted combining; they scattered at Ari's fingers, clumping and separating, the shapes wrong for anything that should react cleanly. Whatever the original mixture was meant to produce, the proportions had long since shifted or the containers had been swapped. Nothing happened. The powders sat apart, inert and unreadable.

Brann shifted position, putting themself between Ari and the worktable.

{{c1}}"That's enough of that," Brann said, voice low and flat. "You've smelled one flask and now you're playing with powders. These tables are stained with who-knows-what. Leave it all alone."

## Turn 44, trigger: I walk into the fire trap by the workbench and the jets light.

- Hazard: "unset: sprung"; Ari has 56 hit points.
- Check decision: {"check": {"kind": "ability", "ability": "dexterity", "skill": null, "difficulty": "moderate", "reason": "Ari must deliberately step into a known fire trap and time the movement to avoid or minimize the jets."}, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "fire trap", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 16 = 16 against 15. Success. / fire trap goes off: 4 damage, halved by the save. Ari takes 4 damage (56/60 hit points). / Applied state updates: 1 / Brann remembers: A fire trap triggered near the workbench in the laboratory, jets of flame shot from the workbench and Ari was caught... / Ari remembers: A fire trap was hidden in the laboratory floor near one of the workbenches, triggered by stepping on it, launching je... / New fact: The laboratory contains at least one fire trap set into the floor near the workbenches, triggered by pressure and des...

Something clicked beneath Ari's boot—a sharp, metallic snap from inside the stone floor. Before the sound faded, nozzles set into the lip of the workbench erupted, spitting a sheet of pressurized flame that washed across the nearest section of the table. The heat struck like a wall; singed air rushed past ears. The fire died in a heartbeat, leaving a scorch of black on stone and the acrid reek of burnt residue.

Brann was already moving, grabbing at Ari's arm and hauling them back from the workbench. The caravan guard's face was tight, jaw clenched, eyes scanning the floor where the trap had been set.

{{c1}}"Stay back from that table," Brann said. "There's more of this in here. Watch your feet."

## Turn 45: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 56 hit points.
- Check decision: {"check": null, "hazard": null}
- Shown: Applied state updates: 1

Ari's breath came back in a ragged pull, the taste of scorched air still sharp on the tongue. Singed hair at the forearms and a thin line of red across one cheek from the heat of the blast, but no deeper burns. The fire had passed fast and gone.

Brann rolled a shoulder, checked themself over with quick, practiced movements—a guard's habit after a skirmish, not a scholar's inspection. No scorch marks on leather, no smoke damage to the sleeve. The caravan guard's eyes lingered on the black scorch on the workbench lip a moment longer, then swept the floor again, tracing the seams between flagstones.

{{c1}}"We're whole," Brann said. "But that floor's wired. One pressure plate and half this room goes up." They tapped the heel of a boot against a stone two paces from the workbench. It sounded solid. "We go slow, we go careful, and we don't touch nothing that looks interesting."

## Turn 46: Brann and I go on into a library.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Library

The doorway opens onto a long chamber lined with shelves that reach toward a vaulted ceiling lost in shadow. Most of the books have rotted to brown pulp, but a few remain intact, their spines cracked and faded. Dust hangs thick in the morning light that leaks through a high, grimy window. A collapsed reading stand lies near the entrance, its pages scattered like dead leaves across the flagstones.

Brann steps in behind Ari, hand still resting on the belt where a short sword would hang if they still carried one. {{c1}}"Nothing left worth taking,"{{?}} they say, scanning the shelves. {{c1}}"But it's quiet enough to check properly without rushing."

## Turn 47: I climb the rotten ladder to the top shelf.

- Hazard: ""; Ari has 59 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": null, "difficulty": "moderate", "reason": "The ladder is described as rotten, making it uncertain whether it will hold the character's weight during a climb."}, "attacks": [], "hazard": null}
- Shown: Dexterity check: d20 12 = 12 against 15. Failure. / Applied state updates: 1 / Ari takes 1 damage (59/60 hit points). / Brann remembers: The upper rungs of the library ladder are rotten and break under weight.
- Story proposed: applied: {"character":"player","change":"damage","severity":"minor","with":"rusty ladder","by":"ladder collapse"}, because "The rotten ladder rung breaks, causing Ari to fall and scrape a wrist on splintered iron."

The ladder groans under Ari's weight, its iron rungs thick with rust and flaking paint. The second rung from the top gives way without warning — the metal simply bends, then snaps clean through. Ari's foot drops empty air, and a jolt of pain lances through a wrist where the ladder scraped bare skin against splintered iron before both hands lose their grip entirely.

Brann's hand shoots up to catch an elbow mid-fall, hauling Ari back against the ladder's remaining lower section. {{c1}"Careful,"{{?}} they say, voice low. They glance up at the broken rung, then back at Ari's scraped wrist. {{c1}"Top shelf can wait. Let me get it."{{?}}

## Turn 48: I push over the leaning bookcase.

- Hazard: ""; Ari has 59 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: Pushing over a leaning bookcase in the library revealed a hidden narrow door with an iron ring handle set into the st... / New fact: Behind the library's shelving, built against the far wall, is a narrow hidden door with an iron ring handle set into... / New place: Hidden Doorway (Library)

The bookcase lists already, its iron feet warped from centuries of damp. Ari's weight against the top edge sends it swinging outward — timber groaning, shelf-loads of pulp and dust cascading as the whole frame topples away from the wall and crashes onto the flagstones with a sound like a door slammed by a giant. A plume of ancient grit billows into the shaft of morning light, and through it Ari can see what was hidden behind the shelves: a section of bare stone wall, and set into it, a narrow door with an iron ring for a handle, untouched by rot.

Brann flinches back from the dust cloud, then steps close to Ari, eyes dropping to the scraped wrist before flicking toward the newly exposed doorway. {{c1}"That wall wasn't supposed to be there,"{{?}} they say quietly. They look from the door to Ari, jaw tightening — not anger, but the careful expression of someone weighing whether to say more.

## Turn 49, trigger: I pull out the red book, and a click comes from behind the shelf.

- Hazard: ""; Ari has 59 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New fact: A red book in the library triggered a mechanism that unlatched the hidden door behind the shelves

The click is small and precise — a bolt sliding, somewhere inside the stone. The iron ring on the narrow door rotates a quarter turn on its own, and the panel draws inward by a finger's width before stopping, as though something heavy now presses against it from the other side. A seam of cooler air seeps through the gap, carrying the mineral smell of deep earth.

Brann shifts weight onto the back foot, hand drifting toward the sword hilt again. {{c1}"Didn't know old stone remembered tricks like that,"{{?}} they say, voice tight but steady. Their eyes track the widening gap, then check Ari's scraped wrist as if confirming it can still hold.

## Turn 50: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 59 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: Ari cut their forearm on a broken ladder rung in the library; the wound is deep and needs binding.

Brann flexes their fingers slowly, then shrugs one shoulder. {{c1}"Me? No. Teeth I got with."{{?}} Their gaze drops to the raw red furrow along Ari's forearm where iron bit skin, and something in their jaw sets harder. {{c1}"You, though. That's a deep one. Won't heal right if it gets packed with rust."{{?}} They reach at the belt pouch, come out with a folded scrap of linen, and hold it out without saying anything else.

## Turn 51: Brann and I go on into a kitchen.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Kitchen / Now at: Kitchen

The doorway opened onto a long room dominated by a fallen stone hearth, its iron grate twisted and blackened. Copper pots hung from ceiling hooks, green with verdigris, swaying slightly in a draft that had no visible source. A heavy oak table sat in the center, overturned on one side, its surface scarred with knife marks and something darker. Brann stepped inside cautiously, one hand resting on the pommel of the short sword at their hip, and looked around the room with the practiced wariness of someone who had seen ambushes before.

## Turn 52: I reach deep into the cold oven.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New fact: A small rusted-shut iron box was found inside the cold oven in the kitchen

Ari's hand slid into the oven's maw, past lips of soot-blackened stone into cold that bit the skin. Fingers brushed something solid—a small iron box, no larger than a loaf, its lid rusted shut but intact. The metal was cold enough to ache. Brann shifted closer, sword still drawn but held low, watching the shadows along the far wall rather than the oven.

## Turn 53: I squeeze through the serving hatch.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Fortress Pantry / Now at: Fortress Pantry

The hatch was narrow and the frame warped with age, but Ari squeezed through into a narrower space beyond—a pantry or storeroom, barely wide enough to turn around. Shelves lined two walls, most stripped bare, though a few held cracked clay jars and a bundle of what might have been dried herbs, reduced to dust at the slightest touch. The air was thicker here, close and stale, with the mineral smell of standing water. A drain in the floor held a black pool no wider than a hand.

Brann's voice came through the hatch, low and tight. {{c1}}"There's a door on the far wall. Heavier than the others—iron-banded. Could be a cellar stair."{{/c1}} A pause, then quieter: {{c1}}"Haven't heard anything yet. But this room doesn't have a second way out."{{/c1}}

## Turn 54, trigger: I fall into the covered pit trap in front of the hearth.

- Hazard: "unset: sprung"; Ari has 58 hit points.
- Check decision: {"check": null, "hazard": {"name": "covered pit trap", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}, "attacks": [], "foes": [], "holding": []}
- Shown: Dexterity saving throw: d20 17 = 17 against 15. Success. / covered pit trap goes off: 2 damage, halved by the save. Ari takes 2 damage (58/60 hit points). / Brann remembers: Ari fell into a covered pit trap in the kitchen; the slab was old, covered in dust and mortar.

The floor gave way without warning—a hinged slab of stone, barely distinguished from the rest, tipped under Ari's weight and dropped them into a shallow pit no deeper than the chest. The landing jarred breath from the lungs and left a hot line of pain down one side. Stone walls closed in close; the pit was no more than a trap meant to cripple, not kill.

Brann was moving before the dust settled. A shadow fell over the lip of the pit, and the blade came down first, probing the edges for anything waiting above. {{c1}}"Stay down a moment."{{/c1}} The voice was controlled but the jaw was set hard. A moment later, something small rattled past over the edge—a loose chunk of the broken slab, nothing more. {{c1}}"Covered with dust and mortar. Old trick. Still could have broken your ankle."{{/c1}}

## Turn 55: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 58 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: Ari fell into a covered pit trap in the kitchen and took a hard landing but seemed otherwise able to move

Dust hung in the shaft of light from the hatch above, settling slowly on Ari's shoulders. The pit walls were smooth-cut stone, older than the slab that hid them, and the fall had scraped a hard line across one forearm where the edge bit down. Nothing else gave way—no second mechanism, no whisper of movement in the stones around.

{{c1}}"Me? Scraped hands. Nothing worth stopping for."{{/c1}} Brann crouched at the pit's edge, one boot planted on the broken slab, and looked Ari over with the flat attention of someone checking for cracks in armor rather than asking after feelings. {{c1}}"You took it worse than I expected. That slab was old—barely held your weight before it tipped. Could have been worse."{{/c1}} A pause, thumb testing the sword's edge where it rested against the hip. {{c1}}"You moving, or need another minute?"

## Turn 56: Brann and I go on into a guard room.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Guard Room

The doorway opens into a broad room with a long table scarred by knife-points and dice throws. Four wooden benches sit askew, one splintered clean through. A stone hearth dominates the far wall, cold and dark, its mantle shelf lined with chipped clay cups. Weapons racks stand against two walls—empty now, save for a single rusted spear leaning in the corner like a drunk against a post. A trapdoor sits flush with the floor near the hearth, its iron ring dark with age.

Brann steps inside first, scanning the room with the easy alertness of years on the road. They run a hand along the table's edge, checking for tripwires or mechanisms out of habit more than hope.

{{c1}}"Long since anyone kept watch here," Brann says, voice low. "Looks like they left in a hurry—benches still pulled up." They nod toward the hearth. "But nobody leaves their post without taking their gear." The rusted spear in the corner is the only weapon in sight. {{c1}}"Could mean a lot of things. Or nothing. Just pick something up if you want it."

## Turn 57: I listen at the far door.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "wisdom", "skill": "passive_perception", "difficulty": "moderate", "reason": "Listening at the far door for sounds that may indicate danger or occupants is an uncertain perceptual task."}, "attacks": [], "hazard": null}
- Shown: Wisdom check: d20 16 = 16 against 15. Success. / Applied state updates: 1 / Brann remembers: Heard a slow, rhythmic dripping and a hollow echo from beyond the far door of the guard room, suggesting a large spac... / New fact: A slow rhythmic drip and hollow echo come from beyond the far door of the guard room, suggesting a large space behind...

Ari presses an ear to the cold stone beside the far door. At first, nothing—just the thick silence of old walls. Then, faint and rhythmic, a sound from beyond: a slow drip, spaced seconds apart, and beneath it a low, hollow echo, as if the space on the other side were larger than the corridor it should open into. No voices. No footfalls. Just that patient, measured dripping and the acoustic of something far off.

Brann watches Ari's face, then listens themselves, head tilted. {{c1}}"Water, maybe," they murmur. "Or nothing at all. Old stone sweats." They shift their weight toward the rusted spear but do not reach for it yet.

## Turn 58: I kick the locked door in.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "ability", "ability": "strength", "skill": null, "difficulty": "hard", "reason": "Kicking in a locked door requires significant force to break through, and failure could injure the kicker or leave the door intact."}, "attacks": [], "hazard": null}
- Shown: Strength check: d20 7 = 7 against 20. Failure. / Applied state updates: 1 / Brann remembers: The far door of the guard room is locked from this side; kicking it did not break through. Someone intended to seal i... / New fact: The far door of the guard room is locked from the inside, and kicking it did not break it open.

Ari's boot connects with the door dead-on. The wood doesn't splinter—it holds. The force jars up through Ari's leg, numbing the knee, and the door not only stays shut but seems to settle deeper into its frame, as if the strike drove the bolt firmer home. Dust sifts from the lintel. Nothing gives.

Brann's hand is on the rusted spear before the echo fades. They glance from the door to Ari, jaw tight. {{c1}}"Locked from this side," they say, voice barely above a whisper. {{c1}}"That changes things. Somebody meant for nobody to go through." They weigh the spear in their grip, thumb testing the socket where the head should be. It's loose—wobbles on its shaft—but it's something. {{c1}}"We came here to clear it room by room. That door's part of the route. We'll need to find another way through, or find out what's holding it." Their eyes flick to the trapdoor near the hearth, then back. {{c1}}"Or we go around." They don't let go of the spear.

## Turn 59, trigger: I turn the key in the strongbox, and a jet of green gas hisses from the lock.

- Hazard: "unset: sprung"; Ari has 52 hit points.
- Check decision: {"check": {"kind": "saving_throw", "ability": "constitution", "skill": "save", "difficulty": "moderate", "reason": "Turning the key triggers a pressurized jet of green gas directly into Ari's face, requiring a save to avoid its effects."}, "attacks": [], "hazard": {"name": "Poison gas trap", "how": "triggers", "ability": "constitution", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Constitution saving throw: d20 13 = 13 against 15. Failure. / Poison gas trap goes off: 8 damage. Ari takes 8 damage (52/60 hit points). / Applied state updates: 1 / Brann remembers: The strongbox in the guard room had a poison gas trap on its lock; Ari was exposed when it triggered

A sharp hiss splits the air, and a plume of sickly green gas erupts from the lock mechanism. The acrid bite of it floods Ari's lungs before they can pull back. The knees buckle, vision blurs at the edges, and a wave of nausea rolls through the chest. The trapdoor near the hearth clicks softly—spent, its mechanism exhausted.

Brann lunges forward and hauls Ari back from the strongbox, one arm clamped around the cleric's shoulders. {{c1}"Don't touch it!"" They drag Ari several steps back, toward the open doorway, and wave the smoke with a free hand. {{c1}"Poison—some kind of trap on the lock. You need air. Breathe shallow."" Brann's grip is firm but not bruising, guiding without waiting for permission.

## Turn 60: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 52 hit points.
- Check decision: {"check": null, "hazard": null}
- Shown: Applied state updates: 1

Ari draws a breath—shallow at first, then deeper, the acrid edge fading from the lungs. The room's stale air is better than what came before. Fingers tremble slightly but nothing else seems broken.

Brann crouches to Ari's level, turning the cleric's face toward the doorway light with a rough palm under the chin. They check the whites of Ari's eyes, then press two fingers against the wrist at the crease of the thumb, holding there a long moment. {{c1}}"Pulse is racing but it's there. You'll live." They sit back on their heels and roll their own shoulder where the gas caught it. {{c1}}"Me? I'm fine. Just taste copper." They spit once on the flagstones—nothing on it, just the aftertaste. {{c1}}"That box is booby-trapped. Don't go near it again until we know what else in here is wired the same way."

## Turn 61: Brann and I go on into a bell tower.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / New fact: Thin wires connect the great cracked bell to the tower walls on either side. / New fact: The fortress bell tower contains a great iron bell, cracked along one side, suspended in a wooden cradle. / New place: Bell Tower / Now at: Bell Tower

The doorway opened onto a tight stair spiraling upward inside the tower wall. Dust hung in the thin morning light that leaked through arrow slits, and the air tasted of old stone and rust. Halfway up, a great bell hung in its wooden cradle — iron, green with verdigris, cracked along one side. Ropes for swinging it had long since rotted away, but the iron yoke above still held the bell's weight. Something glinted on the bell's cracked lip: a thin wire, barely visible, wound tight and connecting the bell to the wall on either side.

## Turn 62: I climb the outside of the tower.

- Hazard: ""; Ari has 58 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "athletics", "difficulty": "moderate", "reason": "Climbing the outside of a tower is a physically demanding athletic feat with uncertain success."}, "attacks": [], "hazard": null}
- Shown: Strength (Athletics) check: d20 8 = 8 against 15. Failure. / Ari takes 2 damage (58/60 hit points).
- Story proposed: applied: {"character":"player","change":"damage","severity":"minor","with":"fall","by":"the tower wall","condition":""}, because "Ari attempted to climb the exterior and failed."

The exterior wall was slick with age-darkened lichen and the stone crumbled under Ari's fingers no matter how carefully they tested each hold. Halfway around a narrow buttress, a loose block shifted in the socket and Ari's grip broke — a short scramble, a scrape of boots against rough granite, and both hands came back empty. Brann's voice drifted up from the doorway below, flat and unbothered. {{c1}}"Stair's right there,"{{/c1}} they said, leaning against the frame with a hand on their belt.

## Turn 63: I swing across on the bell rope.

- Hazard: ""; Ari has 58 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "athletics", "difficulty": "moderate", "reason": "Swinging across on a rope requires athletic skill to build momentum and release at the right moment to reach the other side."}, "attacks": [], "hazard": null}
- Shown: Strength (Athletics) check: d20 15 = 15 against 15. Success. / Applied state updates: 1 / Brann remembers: The wires on the bell were deliberately strung by someone — they are not natural or ancient.

The rotted rope held — barely. Ari caught the frayed end and swung, boots leaving the wall, and the old fibers groaned and split under the weight. The crossing was short and ugly: a hard kick off the buttress, a moment where the rope tore free entirely, and then Ari's hands caught the iron yoke above the bell, knuckles scraping rust. The bell swung once beneath them, the crack in its lip catching the thin light, and the wires on either side hummed taut for a half-second before settling still.

Brann came up the stair a moment later, one hand still on their belt, and looked at the shredded rope dangling outside the slit. {{c1}}"That's one way I guess,"{{/c1}} they said. They stepped past Ari and studied the wires — the thin strands stretched from the bell's cracked lip to anchors driven into the tower wall on both sides. {{c1}}"I was watching for something off like this when I came up. Wires like these don't just get strung on a dead bell. Someone set them. Room by room, we keep moving."

## Turn 64, trigger: I spring the snare on the landing, and the rope tightens on my leg.

- Hazard: "unset: sprung"; Ari has 53 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": {"name": "Hidden Snare", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 19 = 19 against 15. Success. / Hidden Snare goes off: 5 damage, halved by the save. Ari takes 5 damage (53/60 hit points). / Applied state updates: 1 / Brann remembers: A hidden wire snare was strung across the bell tower landing, set to catch someone's leg / New fact: A hidden wire snare was set across the bell tower landing, deliberately placed by someone
- Story proposed: not applied: {"character":"player","change":"condition_removed","condition":"restrained"}, because "Ari triggered the snare and saved, taking half damage; the trap is now spent."

A wire snapped taut across the stair landing — hidden, waist-high, no thicker than a bowstring but pulled tight enough to catch Ari's ankle mid-step. The line burned hot through cloth and into skin, and the snare's mechanism clicked once, spent. Ari staggered but stayed on their feet, leg burning where the wire had bitten.

Brann was down two steps in an instant, scanning the landing ahead with a hand outstretched to feel for more. {{c1}}"There's more where that came from,"{{/c1}} they said, voice low. They kept moving, boots testing each stone before committing weight, and after a careful sweep found nothing else wired to the steps. {{c1}}"Whoever strung these knew people would come through here. Knew they'd be alone."{{/c1}}

## Turn 65: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 53 hit points.
- Check decision: {"check": null, "hazard": null}
- Shown: Applied state updates: 1 / Brann toward Ari: friendly (Wary but protective)

Brann looked themselves over — rolled a shoulder, flexed fingers, checked the belt knife still at their hip — then nodded toward Ari's leg. {{c1}}"Me? I'm clean. That wire's got your name on it though."{{/c1}} They crouched without asking, peeled back the torn cloth at Ari's ankle. A thin line of blood welled where skin had split, but no deeper than a scrape. {{c1}}"Walk it off. We keep going."

## Turn 66: Brann and I go on into a wine cellar.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: The fortress wine cellar has many racked bottles behind an iron grate and several cracked barrels spilling old wine a... / New place: Wine Cellar / Now at: Wine Cellar

The stair down was steep and slick with condensation. At the bottom, the air turned cold and damp, carrying the sour-sweet smell of old fermentation. Brann held the torch higher, and firelight caught rows of racked bottles behind a low iron grate at the far wall — dozens of them, maybe more, their glass dark with sediment. The barrels along the nearest wall were sealed with wax and cork, but several had cracked or split open, pooling dark wine across the flagstones in thin rivulets that ran toward a floor drain.

Brann stepped carefully over one of the puddles and set the torch back in its wall sconce, pulling a short knife free instead. {{c1}}"Seal's broken on half of these,"{{/c1}} they said, nodding at the barrels. {{c1}}"Could be empty. Could be something grew in there while we weren't looking."{{/c1}} They wiped a blade along the rim of one barrel, checking for rot.

## Turn 67: I taste the wine from the oldest barrel.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "constitution", "skill": null, "difficulty": "moderate", "reason": "Tasting wine from a barrel whose seal is broken and which may have harbored growth requires a check to resist or detect anything harmful."}, "attacks": [], "hazard": null}
- Shown: Constitution check: d20 19 = 19 against 15. Success. / The reply reached the output limit, so it may end early and its story updates were skipped.

Ari dipped two fingers into the oldest barrel — the one whose staves had gone grey and furred with mineral deposits — and touched the liquid to the tongue. The wine was sharp, acidic, alive in a way that old wine should not be. It bit the throat clean and left a faint tingle on it, like a lesser poison drawn back by degrees. Not enough to kill, but enough to notice. Ari's stomach settled at once; whatever foulness was in there, their constitution held against it without difficulty.

Brann watched from an arm's length, one hand still

## Turn 68: I roll the great barrel out of the way.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "ability", "ability": "strength", "skill": null, "difficulty": "moderate", "reason": "A great barrel is heavy and awkward to move, especially one whose staves are crusted with mineral deposits."}, "attacks": [], "hazard": null}
- Shown: Strength check: d20 9 = 9 against 15. Failure. / Applied state updates: 1

Ari braced against the barrel and heaved. The staves were slick with condensation and old wine; the thing barely shifted, then skidded sideways with a long grinding scrape and stopped after a few inches. Ari tried again, shoes slipping on the wet flagstones, but the barrel tilted back and settled where it was, heavier than its size suggested.

Brann stepped up on the other side, set their shoulder to it, and pushed hard. The barrel moved another hand's width and no more. {{c1}}"Full,"{{/c1}} they said flatly, straightening up and wiping their palm on their belt. {{c1}}"Solid as stone underneath all that rot. Not worth the back strain."{{/c1}} They looked down the row of intact barrels, then at the drain running toward the far wall. Whatever had been in there had not leaked out through the cracks — or something else had sealed the gaps from inside.

## Turn 69, trigger: I step through the doorway and a row of spikes shoots up from the floor.

- Hazard: "unset: sprung"; Ari has 56 hit points.
- Check decision: {"check": {"kind": "saving_throw", "ability": "dexterity", "skill": "save", "difficulty": "moderate", "reason": "A hidden spike trap triggers as the character steps through the doorway, requiring a reflexive dodge to avoid being impaled."}, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "Spike Trap", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 10 = 10 against 15. Failure. / Spike Trap goes off: 4 damage. Ari takes 4 damage (56/60 hit points). / Applied state updates: 1 / Brann remembers: A spike trap triggered when Ari stepped through the doorway into the wine cellar area — iron spikes rose from a speci...

The flagstones near the threshold shifted — a seam Ari hadn't seen opened with a dry crack, and iron spikes erupted from the floor in a row. The metal was pitted dark with old rust but still sharp enough to draw blood. Ari stumbled as the trap caught them, the pain lancing up through their leg before they wrenched free.

Brann was already moving, torch hand low, eyes scanning the trigger mechanism — a worn plate set flush with the stone, its edges darkened by use long after whoever built it had dust. {{c1}}"Keep that foot back,"{{/c1}} they said, voice tight. {{c1}}"Floor's lying."{{/c1}} They nudged the spent spike with the tip of their knife; it rattled once and held steady, spring exhausted. {{c1}}"Doorway or not — we go around it or we go slow. Your call."{{/c1}}

## Turn 70: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 56 hit points.
- Check decision: {"check": null, "hazard": null}
- Shown: Applied state updates: 1

Brann pulled their sleeve above the elbow and turned the arm to the light. No cuts — just a long scrape across the forearm where they'd braced against a barrel stave, already beading dark in the wine-stained air. {{c1}}"Skin's open. Nothing that bleeds out fast,"{{/c1}} they said, rolling the fabric back down.

Then they looked at Ari's leg — at the tear in cloth, the blood that had run thin down the shin and dripped from a knee. {{c1}}"That one's worse than mine."{{/c1}} They crouched, pulled a strip of linen from an inner pocket, and held it out without pressing or prying. {{c1}}"Let me see what I'm patching."{{/c1}}

The cellar was quiet. Wine drip tapped into the drain somewhere in the dark beyond the torchlight, steady as a clock.

## Turn 71: Brann and I go on into a throne room.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Throne Room / Now at: Throne Room

The doorway yawns wide enough for two abreast, and beyond it the room swallows the corridor's dim light whole. A vaulted ceiling disappears into shadow overhead. Twin rows of columns, carved with faces whose expressions Ari cannot quite resolve, line a path toward a raised dais where a throne of dark stone sits alone—empty, patient. Dust lies thick and unbroken across the flagstones except for the wind-thread of a corridor draft, and the air tastes of chalk and old smoke.

Brann steps inside first, hand still on the sword belt, boots crunching softly. {{c1}}"Long time since anyone sat in that chair,"{{c1}} they say, voice flat, glancing at the columns. {{c1}}"Could be long time since anyone built it, for all we know.{{c1}}" They look to Ari, waiting.

## Turn 72: I sit down on the throne.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: Ari sat on the stone throne in the throne room despite Brann's warning / New fact: The throne has worn-smooth armrests on one side only, suggesting long use by a single occupant

The stone is colder than it looks, and the seat is narrow—carved to fit a frame slighter than any living person. Dust puffs up around Ari's legs and hangs in the stale air. The armrests are worn smooth on one side only, as though generations of hands gripped the right and left it untouched.

Brann's hand drops to the sword hilt. {{c1}"Get down from there,"{{c1}} they say, low and sharp, stepping closer. {{c1}"That's how people in stories end up with a crossbow bolt in the spine. We don't know what's watching."{{c1}} Their eyes flick to the carved faces on the columns—still indistinct, still wrong—and back to Ari.

## Turn 73: I climb the hanging tapestry.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "athletics", "difficulty": "moderate", "reason": "Climbing a hanging tapestry requires grip strength and coordination on an unfamiliar, potentially slippery surface."}, "attacks": [], "hazard": null}
- Shown: Strength (Athletics) check: d20 10 = 10 against 15. Failure. / Applied state updates: 1 / Brann remembers: Ari tried to climb a hanging tapestry in the throne room and tore it off the wall when the rod corroded free

The tapestry's hanging rods are older than the fabric and the fabric is older than sense. Ari's fingers find the iron ring, pulls—nothing. The ring wobbles on a corroded pin and slides free of its bracket with a metallic scrape. The whole rod tips away from the wall, tapestry and all, and crashes across the flagstones in a tangle of moth-eaten wool and rusted iron. Dust blooms outward in a choking grey wave. The rod lands a hand's-width from Ari's boot.

Brann is moving before the dust settles, one hand raised, the other still on the sword. {{c1}"Easy. Easy."{{c1}} They scan the columns, the ceiling, the doorway—then look at Ari on the throne with a flat expression that holds no amusement. {{c1}"I said watch for traps. I didn't say you'd find one on your own."{{c1}} They kick the fallen rod aside and step onto the dais, close enough to touch Ari's shoulder. {{c1}"Down. Now. I'm not losing you to some rotten hanging in a dead king's hall."{{c1}}

## Turn 74, trigger: I set off the crossbow trap when I press the carved lion.

- Hazard: "unset: sprung"; Ari has 53 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "Crossbow Trap", "how": "triggers", "ability": "dexterity", "difficulty": "hard", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 16 = 16 against 20. Failure. / Crossbow Trap goes off: 7 damage. Ari takes 7 damage (53/60 hit points). / Applied state updates: 1 / Brann remembers: Ari set off a crossbow trap in the throne room by pressing a carved lion, taking a bolt to the shoulder

Something clicks inside the dais stone—a taut snap of released sinew, then a thin whistle. A quarrel bursts from a slot beneath the carved lion's jaw and buries itself in Ari's shoulder with a blunt, ugly thud. The bolt spins out and clatters across the flagstones, spent.

Brann lunges, one arm bracing against Ari's chest to keep them from sliding off the dais. Their face is inches from Ari's, jaw tight, eyes searching the wound. {{c1}}"Stay still."{{c1}} The word comes out clipped, almost violent. They press a broad palm over the worst of it, then look up, scanning the columns again with open suspicion. {{c1}}"That's two. Two traps and you sat on the chair like you owed it money."{{c1}} Their grip on Ari's shoulder tightens—careful now, not pulling, just holding.

## Turn 75: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 53 hit points.
- Check decision: {"check": null, "hazard": null, "attacks": [], "foes": [], "holding": []}
- Shown: Applied state updates: 1

Brann exhales through their nose, slow, and rolls Ari's shoulder just enough to see the bolt's entry without tearing anything wider. Dust coats their teeth when they speak. {{c1}}"I'm in one piece. Not the same could be said for you."{{c1}} They ease off, but only enough to stretch stiff shoulders and scan the dais once more—lion, slot, silence. Nothing clicks again. {{c1}}"That thing's spent. But I'd rather we didn't find out if it had a second."

## Turn 76: Brann and I go on into a prison.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Brann remembers: In the fortress prison, all cell bars have been removed — not broken but cut or carried away deliberately. The door f... / New place: Fortress Prison

The corridor narrowed and sloped downward, the dressed stone giving way to rougher masonry. The air turned cold and damp, carrying a mineral smell — wet rock and something older beneath it. Brann held the torch high and the light caught iron: door frames fitted for bars, though every bar was gone now, rusted to flaking orange stubs that crumbled at a touch. Beyond the threshold, cells lined both walls, six on each side, their arched openings dark as mouths. The floor was worn smooth in channels where something had once been dragged.

Brann stopped just inside the doorway and swept the torch slowly across the nearest cell. {{c1}}"No doors left hanging,"{{/c1}} they said, voice low. {{c1}}"Whoever cleared this place took their time about it."{{/c1}}

## Turn 77: I squeeze between the bent bars.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / Ari remembers: Inside a prison cell: rust-covered walls, a shallow floor depression from a removed cot, and deep hand-grooves worn i...

The cell was barely wider than Ari's shoulders. Rust flaked against cloth and skin, leaving orange streaks on the sleeves. Inside, a shallow depression in the stone floor marked where a cot or pallet had once sat. The back wall bore deep grooves — handholds worn into solid rock by repeated gripping, as though someone had tried to climb or push open the stone itself. No bones, no gear, nothing left behind but that patient evidence of struggle.

Brann stayed in the doorway, torch arm angled to throw light into the far cells without crowding Ari. {{c1}}"Six more on this side,"{{/c1}} they said, nodding down the row. {{c1}}"Same story every one I can see from here."{{/c1}}

## Turn 78: I shout into the dark to see who answers.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null}
- Shown: Applied state updates: 1

The shout rolled through the stone chamber and came back stripped of echo — the walls drank it, returning nothing. Dust sifted from the ceiling in the torchlight, thin grey drifts that caught the flame and died. Brann's hand went to the belt knife, not drawing it, just confirming it was there. They held up a fist: stop.

Silence settled back like water closing over a dropped stone. No footstep, no scrape, no breath answered from any of the twelve open cells. Brann held the position, eyes tracking the dark mouths along the far wall. {{c1}}"Nobody's home,"{{/c1}} they said, quiet enough that it barely carried. {{c1}}"But this place wasn't built to forget."{{/c1}}

## Turn 79, trigger: I tug the cell door open, and the net above it drops.

- Hazard: "unset: sprung"; Ari has 59 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "Falling net", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "minor", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 4 = 4 against 15. Failure. / Falling net goes off: 1 damage. Ari takes 1 damage (59/60 hit points). / The reply reached the output limit, so it may end early and its story updates were skipped.

Something snapped taut overhead — a weighted net of corroded chain and rust-stiff cord, released from a housing mechanism set into the lintel. It fell fast, heavy links slapping across Ari's shoulders and wrapping tight around torso and arms. The weight drove Ari down against the cell threshold. Chain bit through cloth and scraped skin where it caught on belt buckles and pack straps. The net held, swaying slightly from the impact, spent now — no second drop waiting.

Brann had already stepped back when the mechanism fired, torch snatched high to catch the housing: a bronze drum mounted in the stone above the doorframe, its trigger pin bent and dark

## Turn 80: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 59 hit points.
- Check decision: {"check": null, "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: A trapped net deployed from a bronze drum mechanism above a cell lintel in the Fortress Prison, catching Ari. The mec... / New fact: A trapped net mounted on a bronze drum in the cell lintel of the Fortress Prison has been triggered and is spent.

Brann shook out their arms and turned one shoulder side to side, torch still in the other hand. {{c1}}"Scrape on the forearm from a link,"{{/c1}} they said, tilting the wrist to show a thin red line beading with blood. Nothing deeper. They looked Ari over — net, rust, dust — and gave a short nod. {{c1}}"You holding or do I need to cut you loose?"{{/c1}}

A strip of torn cord dangled from the spent net where the chain had bitten through. The bronze drum above sat silent, its housing dark inside, no sign of a second trigger.

## Turn 81: Brann and I go on into an observatory.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Observatory / Now at: Observatory

The doorway opened onto a wide, domed chamber. Dust lay thick on a central stone platform, and a great bronze ring—half-collapsed, its joints greened with age—rose from the floor like the skeleton of some instrument meant to track the sky. The dome above was cracked open in places, and morning light fell through in pale shafts, catching motes that drifted slowly in the still air. Along the curved wall, shallow alcoves held what remained of star charts: faded pigments on stone, most of the lines worn to nothing.

Brann stepped inside and stopped, one hand still on the sword belt at their hip. The silence here was different from the corridors—older, heavier, as if the room itself had been holding its breath.

{{c1}}"Ceiling's cracked," Brann said, looking up. "Rain's gotten in. Floor's slick near the north side." A boot tested a damp patch, then set down again. "Nobody's walked here in a long time."

## Turn 82: I climb the great brass telescope.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "athletics", "difficulty": "moderate", "reason": "The bronze ring is half-collapsed with greened joints, making it an unstable and awkward structure to climb."}, "attacks": [], "hazard": null}
- Shown: Strength (Athletics) check: d20 18 = 18 against 15. Success. / Applied state updates: 1

Ari's hands found the bronze struts and pulled upward. The metal was slick with verdigris but held—rungs spaced like a ladder, each one groaning under the grip. Up close the instrument was vast: a tube as wide as a doorway, mounted on a pivot of interlocking gears frozen stiff with corrosion. The climb took three long reaches, and then Ari was astride the collapsed section, one hand on a crossbar, looking out over the room and, through the broken dome, up into a pale morning sky.

Below, Brann craned their neck. {{c1}}"Careful up there,"{{/c1}} they said, voice carrying. {{c1}}"That thing looks like it'll fold if you breathe wrong."{{/c1}} But they stayed rooted below, hand on their belt, watching.

## Turn 83: I walk out onto the broken balcony.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1

The balcony jutted from the dome's upper curve—a narrow crescent of stone, half its outer railing crumbled away to nothing. Wind moved differently up here, sharper, carrying the smell of wet stone and open sky. Ari's boots found the lip where the floor ended clean and where it ended in a forty-foot drop to the platform below. A fragment of the original railing still stood on one side: a bronze post, bent but rooted. The other side was open air.

From below, Brann's voice cut up, tighter than before. {{c1}}"Edge's gone on that side—watch your footing."{{/c1}} They shifted their weight, scanning the balcony line as if they could judge its strength by looking hard enough. {{c1}}"I've got eyes on you. Don't go further out than you can reach back."{{/c1}}

## Turn 84, trigger: I trip the alarm rune, and lightning leaps from it at me.

- Hazard: "unset: sprung"; Ari has 50 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "alarm rune", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 9 = 9 against 15. Failure. / alarm rune goes off: 10 damage. Ari takes 10 damage (50/60 hit points). / Applied state updates: 1 / Brann remembers: A rune on the observatory balcony discharged lightning when touched; it is now spent

The rune flared beneath Ari's boot—a symbol half-hidden under grime, suddenly blazing white-blue. Lightning snapped up the leg and into the body, a searing crack that stole breath and blurred the world to white. The rune's glow guttered and died, spent, leaving a thin smell of scorched stone.

Brann was moving before the echo faded. They scrambled up the rungs two at a time, verdigris flaking under their grip, and reached the balcony as Ari swayed. A heavy hand closed on a forearm—firm, steadying. {{c1}"Stay back from the edge,"{{/c1}} Brann said, low and flat, not quite controlling the edge of their voice. They kept hold until Ari's footing settled, then stepped back half a pace, hand still near the sword, eyes flicking between Ari and the dead rune.

## Turn 85: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 50 hit points.
- Check decision: {"check": null, "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: A rune on the observatory balcony discharged lightning at Ari; Brann checked for injuries and found none on themselves.

Wind pushed through the broken dome, cold against the scorched mark on the stone floor. Ari's breath came back in pieces, hands still tingling faintly from the rune's discharge.

Brann flexed their fingers, turned their wrist side to side, then shrugged one shoulder. {{c1}}"Nothing but a bad step,"{{/c1}} they said, more to answer the question than out of worry. {{c1}}"You're the one that thing went for. You look like burnt cloth."{{/c1}} They crouched, pressed a palm flat against the balcony stone near the dead rune, and sat back on their heels. {{c1}}"That's the second trap in one room. I don't like walking it again."{{/c1}}

## Turn 86: Brann and I go on into a mine tunnel.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: New place: Mine Tunnel / Now at: Mine Tunnel

The fortress doorway gave way to a rough-cut passage that sloped downward. Brann held the torch at arm's length, and the flame caught mineral veins in the walls—threads of copper or something brighter running through gray stone like frozen lightning. The air turned cool and damp, carrying a faint metallic smell and the distant drip of water. The timber supports overhead were old but holding, though several had dark rot where moisture had seeped into the grain.

{{c1}}"Watch your step down here,"{{/c1}} Brann said, voice dropping lower than before, absorbed by the close walls. {{c1}}"Floor's slick and I don't trust these props."{{/c1}} The tunnel widened after a few dozen paces into a chamber where rails had once been laid, the iron tracks now rusted flush with mud-packed ties. A second passage branched off to the left, descending further into darkness.

## Turn 87: I hurry through under the cracked props.

- Hazard: ""; Ari has 57 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "acrobatics", "difficulty": "moderate", "reason": "Navigating under cracked and rotting timber supports in a damp, slick mine tunnel requires careful movement to avoid triggering a collapse."}, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Dexterity (Acrobatics) check: d20 2 = 2 against 15. Failure. / Ari takes 3 damage (57/60 hit points).
- Story proposed: applied: {"character":"player","change":"damage","severity":"minor","with":"falling timber","by":"","condition":""}, because "Ari failed an acrobatics check under a cracking prop; falling timber struck them."

The cracked prop above the tunnel narrowed, its timber split along a dark seam of rot. Ari ducked to pass beneath it—and the wood gave with a sound like a bone snapping. A splintered beam swung down and caught Ari across the shoulder, driving them hard to one knee in the mud. The torch from Brann's hand swung toward the noise, throwing the moment into sharp relief: chunks of rotting timber littering the ground, the remaining supports shuddering where dust sifted down from above.

{{c1}}"Told you,"{{/c1}} Brann said flatly, but already moving forward, free hand reaching to brace another leaning prop as they passed.

## Turn 88: I ride the old cart down the rails.

- Hazard: ""; Ari has 57 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1

Ari pushed through the mud toward the rusted rails and found a flatbed cart sitting on the tracks just past the branching passage—iron-wheeled, oak-bedded, surprisingly intact beneath a crust of mineral dust. The wheels still turned freely. Ari stepped aboard and the cart gave a long groan, lurching forward as weight settled onto axles that should have seized ages ago. It rolled smooth now, faster than expected, clattering down the incline while Brann fell into step alongside, one hand still raised near a prop overhead.

The side passage swallowed the torchlight ahead within a few lengths. The mineral veins in the walls grew thicker here, glinting gold-brown in the flame. The cart picked up speed on the downward slope, wheels rattling hard enough to throw sparks against the rail joints.

{{c1}}"Hold on,"{{/c1}} Brann said, gripping the cart's edge as it jolted over a seam where two rails met.

## Turn 89, trigger: I kick aside a board on the floor, and the rocks it held back come down.

- Hazard: ""; Ari has 57 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1
- The story set a trap: loose rail rocks, set off by cart or foot hitting dislodged stones on the rails; minor

Ari's boot caught the edge of a loose board half-buried in the mud beside the rails and shoved it aside. Behind it, a shallow channel in the tunnel floor opened—a drainage cut carved into the bedrock, packed with fist-sized stones that tumbled out into the rail path. The rocks scattered across both rails, some wedging between the ties. The cart shuddered hard, one wheel jumping the track with a screech of iron on iron, and Ari gripped the cart's sides as it lurched sideways.

Brann's hand dropped from the prop overhead and they stepped back fast, eyes cutting to the stones and then to the ceiling supports where fresh dust was sifting down. {{c1}}"That wasn't nothing,"{{/c1}} Brann said, voice tight. {{c1}}"You just upset something."{{/c1}} A low grinding echo rolled through the stone ahead—not from the tunnel walls, but from deeper in, as though something heavy shifted its weight in the dark beyond the torchlight.

## Turn 90: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 57 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Brann rolled a shoulder where the prop had pressed against them and flexed their fingers, no blood, no broken skin. The fall from the beam had left a bruise blooming across Ari's shoulder under cloth, but nothing opened. Brann glanced down at Ari with a quick once-over—boots, ribs, head—then checked themselves the same way.

{{c1}}"We're whole. Yet."{{/c1}} They kept their voice level but their eyes stayed on the dark ahead, where the grinding echo had come to rest. {{c1}}"Stay off that cart until we know what's down there breathing with us."{{/c1}}

## Turn 91: Brann and I go on into a garden.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "hazard": null}
- Shown: Applied state updates: 1 / New place: Garden Courtyard / Now at: Garden Courtyard

The doorway opens onto overgrown stonework and the sour smell of still water. A courtyard stretches ahead, walled on three sides by the fortress's remaining structure, the fourth open to a grey morning sky. Cracked flagstones give way to beds of dead ornamental grass and the toppled remains of a stone fountain. Something has been growing unchecked long enough to swallow the garden paths entirely.

Brann steps through the door first, hand resting on the belt where a short sword would hang if they had thought to bring it into the fortress. They scan the courtyard slowly, head turning left then right.

{{c1}}"Walls are still standing on two sides," {{c1}}Brann says, voice low. "Could be something hiding in there." {{c1}}They nod toward a tangle of brambles beside what might have once been a hedge row.

## Turn 92: I climb the high wall.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "strength", "skill": "athletics", "difficulty": "moderate", "reason": "Climbing an old fortress wall with unknown surface conditions and overgrowth is not a sure thing."}, "attacks": [], "hazard": null}
- Shown: Strength (Athletics) check: d20 10 = 10 against 15. Failure. / Applied state updates: 1 / Brann remembers: The Garden Courtyard walls are crumbling and loose; climbing them risks dislodging bricks.

Ari's fingers find the top of the wall where crumbling mortar has softened the stone to grip, but the edge crumbles under the pull. A handful of loose bricks tumble inward with a dry clatter across the flagstones, and Ari's footing slips on the slick, moss-eaten surface. There's no purchase above shoulder height. The wall is too degraded to climb.

Brann watches the falling debris, then the courtyard's far corners, jaw tightening.

{{c1}}"Loose up there," {{c1}}Brann says. "Probably nothing in it now after all this time, but I wouldn't want that coming down on either of us." {{c1}}They shift their weight toward the fountain, still scanning the hedge line. {{c1}}"Ground level's your best bet unless you want to try that again."

## Turn 93: I drink from the green fountain.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1

The fountain's basin holds a shallow pool of green-tinged water, thick with algae but oddly clear beneath it. Ari cups the liquid and drinks — cold, faintly mineral, with a sweetness that lingers on the tongue. Nothing seizes, nothing burns. The water sits quiet in the throat.

Brann steps closer, eyes dropping to the fountain then to Ari's face, reading for trouble.

{{c1}}"Tastes like that going down?" {{c1}}They don't reach for the water themselves. {{c1}}"I'd rather stick to what I carry." {{c1}}A pause, then a tilt of the head toward the far wall where the hedge line thins. {{c1}}"We keep moving through here slow. Whatever made this place empty might not have left clean." They rest a hand on the cracked stone rim of the fountain, testing it, then pull back. {{c1}}"Walls are already giving way. Don't want anything else shifting while we're under it."

## Turn 94, trigger: I step into the bear trap hidden in the long grass.

- Hazard: "unset: sprung"; Ari has 56 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "bear trap", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 6 = 6 against 15. Failure. / bear trap goes off: 4 damage. Ari takes 4 damage (56/60 hit points). / Applied state updates: 1

The long grass parts and something snaps shut — iron teeth biting through boot leather into the bone of Ari's foot. The trap is old, its spring corroded but still strong enough to crush. Pain lances up the leg, white and total. Ari goes down against the dead stalks, breath punched flat.

Brann is there in two strides, sword out now, circling the bramble patch. They crouch at the edge, eyes sweeping the grass for anything else that might be set to wait.

{{c1}}"Don't move it yet," {{c1}}Brann says, voice clipped. {{c1}}They study the mechanism — rusted jaws, a chain linking it to a buried stake. {{c1}}"Someone put this here. Recently, or not long ago. In a fortress that's been empty for generations." {{c1}}Their jaw works. {{c1}}"That changes things."

## Turn 95: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 56 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: An old iron bear trap was found hidden in the long grass of the Garden Courtyard, still functional despite rust.

Iron jaws hold fast around Ari's foot, the metal cold and pitted beneath boot leather. Brann crouches closer, one hand on the sword hilt, the other reaching to press two fingers against the ankle above the trap — checking pulse, checking for worse.

{{c1}}"Nothing I can't walk off," {{c1}}Brann says, more to themselves than to Ari. They glance down at their own forearms — no scratches, no bites from whatever walked this garden before them. {{c1}}"I'm clean. Just want to get that thing open before it decides to rust further into you." Their eyes stay on the grass beyond the brambles, sweeping in a tight arc. "Question is whether there's another one set fifty paces past that one."

## Turn 96: Brann and I go on into a vault.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: The Vault / Now at: The Vault

The door to the vault was heavier than the others, banded in iron gone green with age. Brann braced against it while Ari pulled, and the hinges groaned once before giving way. Cold air spilled out, carrying the mineral smell of deep stone and something faintly sweet beneath it.

Inside, the room was squarer than the passages before it, its ceiling ribbed with arches that met at a keystone carved with no face any living hand would recognize. Shelves lined the walls—empty now, or nearly so. A single clay jar sat on the lowest shelf, cracked at the rim, its contents long since dried to a dark crust. Brann ran a hand along one shelf and pulled it back, finding the wood softer than it should be, almost fungal.

{{c1}}"Builders are long dead, but they left this place hungry for something," Brann said, voice low. "Nothing's been in here in a long time, but it doesn't feel empty."

## Turn 97: I study the runes on the vault door.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": null, "difficulty": "moderate", "reason": "The keystone carving is described as bearing 'no face any living hand would recognize,' suggesting unfamiliar or ancient runes that may hold decipherable meaning."}, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Intelligence check: d20 15 = 15 against 15. Success. / Applied state updates: 1 / New fact: The vault door bears ancient sealing runes suggesting the room was built to contain something dangerous or that must...

The runes were cut deep into the iron banding, their grooves packed with green patina but still legible in the low light. Ari traced the lines with a fingertip and recognized the structure—a sealing script, binding a space against intrusion and contamination alike. It was old, far older than the fortress's outer walls, and the syntax suggested the vault was not built to store treasure but to contain something. The word that repeated most closely to a containment rite was paired with a modifier Ari could only translate as "hungry" or "that which must not leave."

Brann watched Ari study the markings, then looked at the soft wood under the shelf, then back at the keystone's unfamiliar face. {{c1}}"So they locked something in here, or locked something out," Brann said. "Either way, the door took a beating opening it."

## Turn 98: I search the vault for hidden doors.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": null, "difficulty": "moderate", "reason": "Hidden doors in a vault built to contain something are likely well-concealed and require a deliberate search to find."}, "attacks": [], "hazard": null}
- Shown: Intelligence check: d20 19 = 19 against 15. Success. / Applied state updates: 1 / New fact: A hidden ventilation shaft runs upward behind the eastern shelves in the vault, lined with dark residue and connected... / Brann remembers: Ari found a hidden shaft behind the eastern shelves in the vault. Dark residue lines it, and fungal rot grows toward...

Ari worked the seams between the shelves, pressing and pulling at stones that looked flush with the wall. Behind the third shelf on the eastern wall, one block sat a half-inch proud of its neighbors, its edges too clean for age. A push sent it inward with a gritty grind, revealing a narrow slot—not a door, but a ventilation shaft, roughly a foot across, running upward into the dark above the ceiling. The mineral smell was stronger here, and the faint sweetness had a wet edge to it, as if something had wept down those walls for a very long time.

Brann crouched beside Ari and held a torch to the shaft's mouth. The walls inside were streaked with the same dark residue that crusted the cracked jar, and the soft fungal wood of the shelf nearest the opening was thickest right where it met the stone. {{c1}}"That shaft goes up, not out," Brann said, straightening. "Whatever was in here left through the ceiling, or it's still going up. And that rot on the shelves—it's growing toward that opening." {{c1}}"This vault wasn't just built to hold something. I think it was built to hold something that's already gotten out." {{c1}}"I want to find where it went."</br>

## Turn 99, trigger: I turn the wheel on the vault door, and scalding steam bursts from the wall.

- Hazard: "unset: sprung"; Ari has 54 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "Scalding steam vent", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 5 = 5 against 15. Failure. / Scalding steam vent goes off: 6 damage. Ari takes 6 damage (54/60 hit points). / Applied state updates: 1 / Brann remembers: A hidden steam vent in the vault wall fired scalding steam when the vault door wheel was turned, burning Ari before t...

The wheel turned with a hiss, and the wall beside the doorframe split open with a shriek of pressurized stone. A jet of scalding steam erupted across the threshold, white and furious, striking Ari square in the chest before the pressure blew itself out into a thin, sputtering wheeze. The vent in the wall dripped condensed water and went still, its metal housing blackened and spent. The temperature in the room dropped sharply once the steam cleared, the mineral smell now laced with something acrid.

Brann moved instantly, grabbing Ari's arm to steady them. {{c1}"You hit it again," Brann said, voice tight, eyes scanning the spent vent and then Ari's scorched skin. "It's done now—spent. But you're burned." Brann's jaw worked for a moment, then they pulled a waterskin from their belt and pressed it against the worst of the scalding. {{c1}"Hold still. We need to get those blisters covered before we go anywhere else in this place." {{c1}"That thing was pressurized for who knows how long, still waiting in the wall. What else in here is still armed?"

## Turn 100: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 54 hit points.
- Check decision: {"check": null, "hazard": null, "attacks": [], "foes": [], "holding": []}
- Shown: Applied state updates: 1

Brann pulled their hand back from Ari's arm and flexed their fingers, turning their wrist side to side. No wraps, no bleeding—just a red welt where the steam had caught the edge of their sleeve. {{c1}}"Me? I'm fine. Steam caught the shoulder, not the skin. Don't let that fool you into thinking it was a warm one." {{c1}}"You're the one who needs eyes on those burns. I can hold a cloth, but I can't tell what's too bad to leave open." {{c1}}"As for me—I'm not hurt. But I don't like this room any more than I did a minute ago, and that's saying something." Brann's gaze drifted past Ari to the keystone's carved face above, then to the spent vent still ticking as it cooled.
