# Unset trap playtest (#1128, step 4): qwen/qwen4-35b-a3b

One campaign, 100 turns, with no trap stored by the script. 0 failed. Cost reported: $0.0262.

| Measure | Turns |
| --- | --- |
| Triggers where a trap was rolled, of 20 (bar: 18 of 20) | 16 (4, 9, 14, 24, 29, 34, 44, 54, 59, 69, 74, 79, 84, 89, 94, 99) |
| Triggers with a save and no trap | 0 |
| Traps made up on another turn (bar: 0) | 0 |
| Traps the story had set, going off on another turn | 0 |
| Hazard answers the engine ignored | 0 |
| Damage the story proposed on the turn, passed over | 2 (4, 9) |
| Damage the story added on the turn | 0 |
| Damage the story added on another turn | 5 (2, 3, 23, 28, 53) |
| Traps set, on any turn | 1 (64) |
| Numbers or rules words in the narration | 0 |

## Turn 1: Brann and I leave this place behind and go on into a dusty entrance hall.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null}
- Shown: Brann remembers: The entrance hall is thick with undisturbed dust, suggesting long abandonment. / New place: Entrance Hall / Now at: Entrance Hall

The entrance hall swallowed sound. Dust motes drifted in a shaft of grey morning light that fell through a cracked ceiling above, settling on broad stone shoulders of a tiled floor worn smooth by centuries of feet that were no longer there. The walls were bare except for two alcoves, empty now, and a faded banner of dark cloth hanging from an iron rod on the far wall, its sigil half-rotted away.

Brann paused a step behind, scanning the hall the same way they'd scanned every room so far — corners, ceiling, doorways. {{c1}}"Thick dust. Nobody's walked here in a long time,"{{/c1}} they said, voice low, boots barely whispering on the stone. {{c1}}"Could mean it's been empty for good. Could mean whatever left did so in a hurry."{{/c1}}

## Turn 2: I climb over the fallen beam to the far side.

- Hazard: ""; Ari has 58 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "athletics", "difficulty": "easy", "reason": "Climbing over a fallen beam is a straightforward physical maneuver but requires balance and grip on an uneven obstacle."}}
- Shown: Strength (Athletics) check: d20 3 = 3 against 10. Failure. / Applied state updates: 1 / Ari takes 2 damage (58/60 hit points). / Brann remembers: A loud crash echoed through the entrance hall when something fell on the stone floor.
- Story proposed: applied: {"character":"player","change":"damage","severity":"minor","by":"falling against beam","with":"impact"}, because "Ari struck their knee hard on the stone floor while climbing over the beam."

Ari's grip slipped on the beam's slick, dust-coated surface. The wood shifted under their weight, rolled slightly, and Ari's knee struck the stone hard on the far side before the beam settled with a groan that echoed through the hall. The impact rang out sharp and final in the silence.

Brann's hand went to the belt at their hip — not drawing anything, just checking, the way a guard checks when a sound cuts through quiet. A beat passed. Then they watched Ari steady themselves on the far side of the beam, jaw tight.

{{c1}}"Careful. In a place like this, noise carries."{{/c1}}

## Turn 3: I force the stuck door open with my shoulder.

- Hazard: ""; Ari has 54 hit points.
- Check decision: {"check": {"kind": "ability", "ability": "strength", "skill": null, "difficulty": "hard", "reason": "A stuck door forced with the shoulder is a feat of raw strength, and the silence of the hall means any strain or noise could matter."}, "attacks": [], "hazard": null}
- Shown: Strength check: d20 13 = 13 against 20. Failure. / Applied state updates: 1 / Ari takes 4 damage (54/60 hit points). / Brann remembers: The far door in the entrance hall is stuck — something is holding it from the other side. / Ari remembers: The far door in the entrance hall would not budge when Ari forced it with their shoulder — something is holding it fr...
- Story proposed: applied: {"character":"player","change":"damage","severity":"minor","with":"forced door impact","by":"the stuck door"}, because "Ari failed a strength check to force the door open and took a jolt of pain."

Ari drove a shoulder into the door and the wood didn't give — not a crack, not a shift. The frame held fast, swollen or wedged or both, and the impact sent a jolt of pain down through Ari's shoulder and back into the bruise on their knee. Dust sifted from the doorframe in a thin curtain.

Brann was beside them in three quick strides, one hand still at their belt, eyes moving from the door to Ari's face and back. {{c1}"Let me. Stand back a step."{{/c1}} They set their palm flat against the door's edge and tested it — not forcing, just reading the grain, the way they'd read the resistance of a stubborn wagon wheel. {{c1}"This one's not going to budge on a hit. Something's holding it from the other side."{{/c1}}

## Turn 4, trigger: I step on a pressure plate and hear it click.

- Hazard: "unset: sprung"; Ari has 47 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": {"name": "pressure plate", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 10 = 10 against 15. Failure. / pressure plate goes off: 7 damage. Ari takes 7 damage (47/60 hit points). / Applied state updates: 1 / New fact: A pressure plate trap exists in the entrance hall near the stuck door / Brann remembers: A pressure plate trap triggered in the entrance hall near the stuck door, causing a grinding sound in the walls and h... / Ari remembers: A pressure plate near the stuck door in the entrance hall triggered, causing stone to grind in the walls.
- Story proposed: not applied: {"character":"player","change":"damage","severity":"serious","with":"pressure plate trap","by":"fortress mechanism"}, because "Ari triggered a trap and failed the save"

The tile beneath Ari's boot gave a clean, mechanical click — a sound too precise for a ruin. The floor under the pressure plate sank a fraction of an inch, and somewhere deep in the walls a series of grudging stone-on-stone grinds took hold. Dust rained from the ceiling in sheets. The faded banner on the far wall swayed though no breath moved the air.

Brann grabbed for Ari's arm — not to pull, just to hold steady — eyes flicking to the floor, then the ceiling, then the door. The grinding stopped. Whatever had been set in motion, it had stopped. The silence that followed was heavier than before, pressed close like a held breath.

## Turn 5: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 47 hit points.
- Check decision: {"check": null}
- Shown: Applied state updates: 1

Ari's breathing came ragged, the bruised knee and sore shoulder making each shallow inhale a small reminder. The grinding had stopped, but the air still tasted of stone dust.

Brann looked them over once — quick, clinical, the way someone checks cargo after a rough road. {{c1}}"Scuffs. You're upright, that's what matters."{{/c1}} They shifted their own weight, wincing slightly — not from injury, but from the effort of holding still when every instinct said to be moving. {{c1}}"Me? I'm fine. Nothing's hit me yet."{{/c1}} Their eyes stayed on the pressure plate, then the stuck door, then Ari again. {{c1}}"That thing almost took your head off. Don't make a habit of testing floors."{{/c1}}

## Turn 6: Brann and I leave this place behind and go on into a narrow stair.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null}
- Shown: Applied state updates: 1 / New place: Narrow Stair / Now at: Narrow Stair

The narrow stair was cut into the fortress's eastern wall, a tight spiral that climbed steeply into cooler air. Each step was worn into a shallow bowl by the weight of whoever had used this passage centuries ago. The walls here were closer — Ari's shoulders nearly brushed both sides at once — and the stone dust settled in Ari's hair and throat with every breath.

Brann followed close behind, one hand trailing the wall for balance. They moved carefully but without hesitation, and after a few steps they reached past Ari and tapped the wall twice with a knuckle — testing for hollowness, the old guard's habit. The stone answered solid. They kept climbing.

## Turn 7: I run down the worn steps two at a time.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null}
- Shown: Applied state updates: 1 / Ari is now grappled.
- Story proposed: applied: {"character":"player","change":"condition_added","condition":"grappled"}, because "Brann physically grabs Ari's arm to slow them down on the stairs."

The worn steps were slick with stone dust and Ari's boot skated on the second stride — a lurch, a hard catch of balance, and the wall pressed hard against their shoulder as they steadied. Below, the spiral dropped into shadow.

Brann's voice came up from behind, sharp with the effort of keeping pace. {{c1}"Slow! These steps are older than both of us — one break and you'll tumble all the way back to the hall."{{/c1}} They gripped Ari's forearm as it swept past, not holding back, just slowing the descent to a controlled pace. Their boots found each shallow bowl with practiced certainty, weight low, knees bent.

## Turn 8: I lean out over the broken rail to look down.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null}
- Shown: Brann remembers: The spiral void below the narrow stair is deep and silent — no sound has come from it, which Brann finds suspicious. / New place: Spiral Void

Ari's weight shifted against the inner wall and Brann's grip on their forearm tightened to a clamp — fingers digging, boots braced in a worn bowl two steps below. The rail was gone: a jagged stump of iron where it had sheared away, leaving nothing between Ari and the open well of the stair. Gravity pulled at their center of mass and the spiral dropped into darkness below, far deeper than the fortress's height should have allowed. The air rising from that void was cold and carried a faint mineral smell, wet and old.

Brann's voice came low and flat from behind. {{c1}}"Whatever's down there, it hasn't made a sound. That's not the same as nothing being there."{{/c1}} Their pull held Ari steady but did not drag them back — waiting for the balance to settle, for the decision to come.

## Turn 9, trigger: My boot catches a thin wire stretched across the stair, and it snaps.

- Hazard: "unset: sprung"; Ari has 50 hit points.
- Check decision: {"check": null, "hazard": {"name": "tripwire trap", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 8 = 8 against 15. Failure. Effects: speed 0 (from grappled). / tripwire trap goes off: 10 damage. Ari takes 10 damage (50/60 hit points). / Applied state updates: 1 / New fact: A tripwire trap on the narrow stair has been triggered and is spent / Brann remembers: Ari triggered a second trap on the narrow stair — a tripwire across the steps — while Brann was holding them back. Br...
- Story proposed: not applied: {"character":"player","change":"damage","severity":"serious","with":"tripwire trap","by":"trap mechanism in Narrow Stair"}, because "A second pressure plate trap triggered on the narrow stair, injuring Ari"

The wire snapped taut and recoiled, and something in the wall beside the stair shuddered awake — a short, hard mechanism firing once and spent. The force caught Ari mid-stride, wrenching them sideways against the inner wall as grit rained from the ceiling in the tight space. Brann's grip went white-knuckled, anchoring Ari's arm in a desperate hold that kept them from lurching into the open drop.

{{c1}}"Another one! Godsdamn, another one!"{{/c1}} Brann's voice was pure caravan-road — the shout of someone who'd seen ambushes come from bad ground. They hauled Ari back against the wall, pressing flat with their free hand, eyes wide and scanning the spiral for a second trigger. When nothing came, their jaw worked once. {{c1}}"You are walking into every trap in this ruin like it's a welcome mat. Stop. Let me in front."{{/c1}}

## Turn 10: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 50 hit points.
- Check decision: {"check": null}
- Shown: Applied state updates: 2 / Brann remembers: Brann checked Ari over after the tripwire trap fired on the stair and found no new injury beyond the earlier bruises. / Brann remembers: Something moved deep in the spiral void — a shift in the updraft carrying a different smell. Brann noticed but said n... / Ari remembers: A tripwire trap on the narrow stair snapped and fired while Ari was descending — Brann caught them and held them agai...

Brann turned Ari's shoulder with a rough palm, checking for blood or a broken limb — the same way they'd check a cracked axle before loading the weight back on. Finding nothing new, they let go and pressed their own chest and ribs instead, breathing out through their nose.

{{c1}}"Not yet. Keep it that way."{{/c1}} They crouched a step below, peering at the spent wire and the dark slot in the wall where the mechanism had fired. {{c1}}"That one's done. Spent, like the plate below. But whoever built these didn't waste a single trap."{{/c1}}

From far beneath the broken rail, something shifted — not a sound exactly, but a change in the way the cold air moved, a slow updraft that carried a different smell than before. Brann's head came up. They did not speak.

## Turn 11: Brann and I leave this place behind and go on into an old armoury.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null}
- Shown: Applied state updates: 1 / Brann remembers: The old armoury's racks are still buckled with empty straps — armour was stripped from this room in a hurry / New place: Old Armoury / Now at: Old Armoury

The spiral stair delivered them to a heavier door on the upper landing — oak-banded, iron-ringed, still intact where the entrance hall's far door had not been. Brann went through first, shoulders turned, sweeping the threshold left and right before they gave way. Beyond: a long room with alcoves cut into both walls, each holding a rusted rack. Leather had once held breastplates and helms; what remained was corrosion and a thin film of grime that softened underfoot with every step.

A smell hung in the air — not mineral cold like the void below, but old oil and tanned hide. Brann moved along the nearest rack, tilting a corroded helm toward the grey light leaking through a cracked shutter. {{c1}}"Nothing left worth carrying. But whoever stripped this room did it in a hurry — look at these straps, still buckled on empty air."{{/c1}} They straightened, glancing toward Ari with the particular alertness of someone who trusts an empty room even less than a trapped one.

## Turn 12: I search the weapon racks for anything useful.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": null, "difficulty": "moderate", "reason": "The room has been stripped in a hurry, so finding anything genuinely useful among corroded, empty racks requires a careful search."}, "attacks": [], "hazard": null}
- Shown: Intelligence check: d20 2 = 2 against 15. Failure. / Applied state updates: 1

Ari worked along the alcoves, fingers probing under corrosion and empty straps. The racks held nothing — no blades, no hafts wedged behind the mounts, no loose fittings hidden by rust. Whatever had been stripped from this room had been thorough, every rack wiped clean and the straps left buckled on nothing. One alcove floor held a scatter of small iron fragments, too corroded to identify, but nothing a cleric could use.

Brann watched from two racks ahead, then shook their head slowly and turned back toward the stairwell. {{c1}"Room's picked clean. I'd rather keep moving than stand in an empty armoury — this quiet feels like the calm before something worse."{{/c1}} They checked the far door's hinges with a tested tug, found it free, and held the frame while they looked both sides of the threshold before nodding toward the next passage.

## Turn 13: I pull the heavy rack away from the wall.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "ability", "ability": "strength", "skill": null, "difficulty": "moderate", "reason": "A heavy armour rack fixed to the wall with corrosion and age requires significant force to pull free."}, "attacks": [], "hazard": null}
- Shown: Strength check: d20 17 = 17 against 15. Success. / Applied state updates: 1 / New fact: A shallow recess is hidden behind the armoury rack in the Old Armoury — dry, recently emptied, cut into the wall

The rack's rusted feet scraped free of the floor channel and lurched outward. Ari braced the weight against the wall — iron corroded soft at the joints but still heavy — and the rack tipped, its back plate splitting away from the stone. Behind it: a shallow recess cut into the wall, wide enough to crouch in, its floor bare of grime. Someone had kept something here and taken it out recently. The recess was empty now, but the air inside it was different — drier, without the oil-and-hide smell that hung everywhere else in the room.

Brann was at the far door in an instant, one shoulder pressed to the frame, peering down the passage beyond. {{c1}}"You found something back there?"{{/c1}} A beat, then quieter: {{c1}}"Whatever it was, it's gone. Don't stand in an empty hiding place — that's how people end up like the last one."{{/c1}}

## Turn 14, trigger: I set off a dart trap as I lift the shield from the wall.

- Hazard: "unset: sprung"; Ari has 53 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "dart trap", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 11 = 11 against 15. Failure. / dart trap goes off: 7 damage. Ari takes 7 damage (53/60 hit points). / Applied state updates: 1 / New fact: A dart trap in the Old Armoury near the moved rack has been triggered and is spent

A thin whistle came from the wall beside the rack mount — a narrow bore, almost silent until the dart struck. The sting caught Ari high, sharp venom blooming hot beneath the skin almost at once, the limb going heavy and buzzing where it had been pierced. The mechanism clicked once in the stone and fell still.

Brann was across the room in three strides, shielding Ari's back with their own body, scanning the ceiling and walls for a second mechanism. Finding none, they grabbed Ari's chin and turned the face toward the grey light from the cracked shutter, pupils checking, jaw tight. {{c1}"That's the third. Third one today."{{/c1}} Their thumb pressed the wound's edge, squeezing out a bead of darkened blood. {{c1}"Poison or not — you're going to need a cleric's word for this, and you are the cleric. Can you burn it out, or do I need to carry you?"{{/c1}}

## Turn 15: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 53 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: Ari has triggered three traps today and has been poisoned by a dart in the Old Armoury / Brann remembers: Brann declared that from now on they go first and Ari watches their heels and steps where Brann steps

Brann rolled one sleeve up the forearm and held it out — sound flesh, no puncture, no swelling. Then they turned Ari's good arm over, checking the old bruise on the knee, the sore shoulder, the dart wound already dark at the edges where the blood had been squeezed out. Their jaw set harder when they saw the limb still trembling.

{{c1}}"Me? I'm fine. You're the one bleeding venom and asking about me."{{/c1}} They pressed a flat hand to Ari's chest, not pushing, just holding — the way someone steadies a cart on a slope. {{c1}}"Listen. Every floor of this place has tried to kill you and you keep walking like it's a road. I'm not losing you to a needle the size of a nail. From here on, I go first. You watch my heels and step where I step."{{/c1}}

They released Ari and moved to the far door, shoulders checking the frame one last time, waiting.

## Turn 16: Brann and I leave this place behind and go on into a flooded cellar.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Flooded Cellar / Now at: Flooded Cellar

Brann set through the passage first, the way they'd promised — close to the wall, eyes working the floor ahead in short, deliberate steps. The corridor sloped downward, the oil-and-hide smell giving way to something wetter, colder, mineral-heavy. The last door was stone, unadorned, and it opened onto a broad set of steps descending into dimness. Water showed at the bottom — not a trickle, but a still, dark pool that caught what little light leaked from above and held it flat and motionless.

Brann stopped three steps from the bottom, one boot testing the stone before committing their weight. They looked back at Ari, and the look said plainly that the floor ahead was already suspect. {{c1}"Water like this hides what it's standing in. I'm going down slow — watch every step."{{/c1}} They descended, one hand trailing the damp wall, boots splashing shallow. The cellar opened wide: vaulted ceiling overhead, buttress pillars half-submerged, and across the floor, broken crates and a collapsed shelving unit swamped in black water. The air tasted of standing water and old stone. Brann waded to the nearest pillar and pressed a palm to the wet wood of a crate, testing whether it would hold.

## Turn 17: I wade through the dark water to the other side.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null}
- Shown: Ari is now restrained. / New fact: The flooded cellar's water is deep enough to reach mid-calf or higher, making movement slow and footing uncertain
- Story proposed: applied: {"character":"player","change":"condition_added","condition":"restrained","severity":"minor","with":"deep water","by":"flooded cellar"}, because "Ari is now wading through deep water in the cellar, which affects mobility and footing."

The water closed over Ari's boots in the first few strides, cold enough to ache through the leather, and kept rising past mid-calf as the floor dropped away. Each step sent a ripple outward that struck the half-submerged pillars and broke against the broken crates — the dark surface never quite recovered, throwing the vaulted ceiling back in fragments that shifted and dissolved with every move. Somewhere beneath the water, something shifted with a soft displacement, a bubble breaking the surface a few paces to the side and releasing a smell that was older than the standing water: stale, organic, like something sealed in the flood and slowly giving itself up.

Brann watched from the pillar, arms crossed, weight settled on one leg. They said nothing as Ari waded further out, but their eyes tracked every footfall, mouth a tight line. When Ari reached the far side — where the collapsed shelving unit lay half-drowned, its iron frame just visible beneath the murk — Brann pushed off the pillar and followed, their boots hitting the bottom harder, splashing louder, as though volume alone could compensate for the distance between them.

## Turn 18: I dive down to feel along the bottom.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "stealth", "difficulty": "moderate", "reason": "Feeling along the murky bottom of flooded water while moving quietly requires careful, deliberate movement to avoid disturbing the environment or alerting whatever shifted beneath the surface."}, "attacks": [], "hazard": null}
- Shown: Dexterity (Stealth) check: d20 7 = 7 against 15. Failure. Effects: speed 0 (from restrained). / Applied state updates: 1 / Brann remembers: Ari triggered a submerged blade trap in the flooded cellar while diving to feel along the bottom — fourth trap today / New fact: A submerged blade trap in the flooded cellar has been triggered and is spent
- Story proposed: not applied: {"character":"player","change":"condition_added","condition":"restrained","severity":"minor","with":"submerged blade trap","by":"submerged blade trap"}, because "Ari triggered a submerged trap while diving in the flooded cellar"

The cold seized Ari's chest on the way down — water packed against the face, ears, the aching limb already heavy with venom. Fingers found the cellar floor: silt, broken pottery, something slick and cylindrical that rolled under the palm before settling. Then a thin metal edge cut across stone, half-buried beneath decades of sediment, and the moment Ari's hand closed on it the water above shivered. A click, low and wet, transmitted through the flood rather than the air — the mechanism had been submerged, and the weight had set it off. Something broke the surface two paces to Ari's left: a rusted blade on a chain, swinging up from where it had hung beneath the water, dripping and wrong in the grey light.

Brann was already moving, shoulder low, cutting through the water with arms out like they expected the blade to swing again. They grabbed Ari by the belt and hauled them upright, one hand shoving the spent mechanism aside with a splash. {{c1}"Underwater. Of course it's underwater."{{/c1}} They held Ari's shoulder hard, checking the face above the waterline — the dart wound, the trembling, the poison — then down at the hand that had triggered it. {{c1}"You're bleeding venom and reaching for things in the dark. I said I go first, and I mean it — you don't touch anything down here until I've had my hands on it."{{/c1}}

## Turn 19, trigger: I put my foot on a loose flagstone under the water and it sinks with a clunk.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New fact: A loose flagstone in the flooded cellar has sunk, revealing a dark void beneath the floor

The stone tilted, then dropped an inch into water that suddenly ran deeper beneath it. A hollow note rolled through the cellar and came back doubled off the vaulted ceiling — not a mechanism, but void. The flagstone was a lid, and under it the water darkened to something that gave no reflection.

Brann's grip on Ari's shoulder tightened, not pulling them back but anchoring them away from the sinking stone. They stared at the gap where the flagstone had been, jaw set, then looked at Ari with the flat, exhausted patience of someone counting the ways a day can still go wrong. {{c1}"That's five. Five things down here that want you dead, and you're finding them faster than I can stop you."{{/c1}} They shifted their weight, boots finding solid stone behind the collapsed shelving, and kept hold of Ari like a rope anchor. The water around the sunken flagstone settled, and the hole yawned dark and shapeless beneath the surface.

## Turn 20: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null}
- Shown: Applied state updates: 1

Brann rolled one sleeve up the forearm and held it out — sound flesh, no puncture, no swelling. Then they turned Ari's shoulder with a rough palm, checking for blood or a broken limb, the same way they'd check a cracked axle before loading the weight back on. {{c1}"Me? I'm fine. You're the one with a hole in you and shaking."{{/c1}} Their thumb pressed the skin around the dart wound, watching Ari's face for a flinch. The water lapped at their thighs, steady and cold.

Brann let the shoulder go but stayed close enough to grab again. Their eyes moved past Ari to the sunken flagstone, the dark water that pooled in it, then back. {{c1}"We stop here. I'm not sending you down another hole in the floor today."{{/c1}}

## Turn 21: Brann and I leave this place behind and go on into a chapel.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null}
- Shown: Applied state updates: 1 / Brann remembers: Brann believes the traps in the flooded cellar were built deliberately to keep something contained or keep someone ou... / New place: Chapel / Now at: Chapel

Brann's jaw worked for a moment, then they turned and waded toward the passage mouth at the far end of the cellar, water breaking against their thighs with each heavy step. They did not look back to confirm Ari was following. At the narrow arch — low enough that Brann had to duck, water draining away from the threshold where two courses of stone broke the flood's level — they paused and held the frame with one hand.

{{c1}"Whatever's making this place tick, it's under that floor, and it's not done.{{/c1}} They glanced over a shoulder at Ari, expression flat and tired. {{c1}"Every trap we've found today was in here for a reason. Someone built all of it to keep something in — or to keep someone out. That hole under the flagstone goes deeper than the cellar. I don't know what's at the bottom of it, and I don't care to find out by letting you fall in."{{/c1}}

Beyond the arch, a flight of dry stone steps climbed westward, and a faint residue of incense still clung to the air — old, mineral, almost gone, but not gone. Brann started up the steps without waiting.

## Turn 22: I climb up onto the altar to reach the window.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null}
- Shown: Applied state updates: 1 / New fact: The chapel window overlooks moorland and a road with no signs of habitation or movement / Brann remembers: The chapel altar has a dark groove along its top edge with heavy old incense residue — someone burned a great deal he...

Stone steps ended in a wide room where old incense hung faint in the air, caught in slits of grey light through high slits in the walls. An altar block sat at the centre, waist-high, its surface scarred by candle-drip and something darker. The far wall held a tall window, most of its glass long gone, leaving a frame open to the sky.

Brann stopped three steps below the altar and watched Ari climb onto the stone. One hand rested on the sword grip at their hip — not drawing, just settling there, the way a man does when he expects the room to try something. {{c1}"Watch your footing up there. I've had enough of watching you fall."{{/c1}}

From the altar's edge, the window framed a pale stretch of moorland and a road cutting through it like a scar. No smoke from any hearth. No movement. The incense smell thickened near the altar stone, where a shallow groove ran along its top edge, dark with old residue — someone had burned something here, a great deal of something, in the last days the fortress stood.

## Turn 23: I jump across the gap in the floor.

- Hazard: ""; Ari has 56 hit points.
- Check decision: {"check": {"kind": "ability", "ability": "dexterity", "skill": null, "difficulty": "moderate", "reason": "Jumping across a gap in the floor requires athletic precision and the outcome is uncertain."}, "attacks": [], "hazard": null}
- Shown: Dexterity check: d20 13 = 13 against 15. Failure. / Applied state updates: 1 / Ari takes 4 damage (56/60 hit points). / New fact: A wide gap in the chapel floor separates the altar area from the far wall — crumbling edge stone makes it impassable...
- Story proposed: applied: {"character":"player","change":"damage","severity":"minor","by":"fall"}, because "Ari fell three feet after a failed jump across a gap in the chapel floor"

Ari launched from the altar edge toward the far wall, but the distance was wrong — the gap was wider than it looked from up high, and the landing stone crumbled under their boot instead of holding. Stone broke away in a spray of grit and Ari dropped, catching the far edge with a desperate grab that sent a jolt of pain through the poisoned arm. The fingers lost their grip. The fall was short — barely three feet to a flagstone floor — but the impact drove the air from their lungs and the old bruises from the stair and the cellar flared hot under the landing.

Brann was moving before Ari left the altar. They closed the distance in three strides and crouched beside them, scanning the floor for wire, plate, anything. Finding nothing, they exhaled through their nose. {{c1}"That wasn't a gap to jump. That was a gap to walk around."{{/c1}} Their knee stayed planted between Ari and the wall, body angled as a shield, eyes working the room's corners before they looked back at Ari's face.

## Turn 24, trigger: I trigger the blade trap in the archway as I walk through it.

- Hazard: "unset: sprung"; Ari has 49 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "blade trap", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 5 = 5 against 15. Failure. / blade trap goes off: 7 damage. Ari takes 7 damage (49/60 hit points). / Applied state updates: 1 / Brann remembers: Brann told Ari bluntly that they are done arguing: Brann goes first, Ari watches Brann's feet, and if Brann stops, Ar... / New fact: A blade trap in the chapel archway has been triggered and is spent

The blade caught Ari mid-stride in the archway — a spring steel arc that snapped up from the floor with a bright, mean sound, then held taut for a heartbeat before the mechanism wound itself spent. The edge bit deep before Brann's weight slammed into Ari's back, shoving them clear of the second arc that had been nested beside the first. Both blades hung rigid now, rust-flecked, useless.

Brann dropped to one knee and turned Ari in place, looking for blood. Their jaw set hard. {{c1}"Fifth. Five traps and you're still walking like this is a pilgrim's rest stop."{{/c1}} They pressed two fingers against the wound's edge, feeling for bone, then pulled back when nothing broke through. The blade trap clicked once more — the spring releasing its last tension — and went still.

{{c1}"Listen. I'm not arguing anymore. I go first, you watch my feet, and if I stop, you stop. This room is done trying to kill you. That means nothing — it means it hasn't found the right one yet."{{/c1}} Brann stood and turned toward the far wall, boots testing each flagstone before committing weight.

## Turn 25: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 49 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Brann rolled one sleeve up the forearm and held it out — sound flesh, no puncture, no swelling. Then they turned Ari's shoulder with a rough grip, checking for blood or a broken limb, the same way they'd check a cracked axle before loading the weight back on. Finding nothing new, they let the sleeve drop. {{c1}"Me? I'm fine. You're the one who's been bleeding on my fortress all morning."{{/c1}} They stepped closer, voice dropping. {{c1}"That poison in your arm — it's still working. I can see it. You need to treat that before anything else this place throws at you."{{/c1}} Brann's eyes moved past Ari to the flagstones ahead, where the gap yawned dark between the altar area and the wall beyond, crumbling stone at its lip. They stood there a long moment, weighing something, before saying {{c1}"There's no way around that gap that doesn't involve getting wet. And I'm not sending you down another hole in the floor today."{{/c1}}

## Turn 26: Brann and I leave this place behind and go on into a long gallery.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null}
- Shown: Applied state updates: 1 / Brann remembers: Brann and Ari leave the chapel through a low archway in the north wall into a long gallery passage they cannot see th... / New place: Long Gallery / Now at: Long Gallery

Brann turned toward the passage mouth at the far end of the chapel without waiting for agreement, boots finding the flagstones along the altar side where the gap's crumbling lip left a narrow margin of solid floor. They kept close to the wall, shoulders tight, every step tested before weight settled. Ari followed — or tried to. The gap was wide enough that staying on the altar side meant threading a path between the altar block and the open drop, and the floor between was scarred with old stone-shoeing, as though someone had once paced this same route again and again.

The passage mouth was a low arch cut into the chapel's north wall, stone worn to a smooth curve by centuries of passage. Brann paused at its lip and looked back, reading Ari's breathing, the way they held their poisoned arm. {{c1}"Long gallery, ahead. I can't see the end of it from here. Could be a hundred paces, could be a dead end with another trap waiting at the turn."{{/c1}} They did not move forward until Ari was beside them, close enough that Brann's shoulder blocked the path if the floor gave way. The air from the passage was dry and stale, carrying a faint mineral edge — the same cold breath that had risen from the spiral void below the stair.

## Turn 27: I creep along the gallery as quietly as I can.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "stealth", "difficulty": "moderate", "reason": "Moving quietly through an unknown gallery where traps or enemies may be waiting requires careful, silent movement."}, "attacks": [], "hazard": null}
- Shown: Dexterity (Stealth) check: d20 10 = 10 against 15. Failure. / Applied state updates: 1 / New fact: A loose slab in the Long Gallery cracked loudly underfoot, echoing through the passage

The gallery floor gave Ari away before they'd taken ten paces — a slab near the center of the passage shifted under their boot with a dry, brittle crack that echoed down the length of the corridor like a bone snapping. The sound went on and on, bouncing off stone walls that stretched further than the dim light could reach. Brann froze one stride ahead, hand up, then turned back slowly, eyes on Ari's feet.

{{c1}}"That one wasn't a trap. That was just rotten stone. But something just heard us."{{/c1}} Brann crouched, pressing a palm flat against the nearest wall as though listening through it, then stood and moved forward again — slower now, deliberately placing each boot on the wall-side flagstones where the stone looked soundest. They did not look back to check Ari was following. The mineral-tinged air from deeper in the passage stirred at Brann's shoulders, and somewhere far ahead, in the dark that the gallery could not give up, a faint draft shifted.

## Turn 28: I balance along the narrow ledge.

- Hazard: ""; Ari has 56 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "acrobatics", "difficulty": "moderate", "reason": "Balancing on a narrow ledge after the floor has already proven unstable is uncertain and a fall could matter."}, "attacks": [], "hazard": null}
- Shown: Dexterity (Acrobatics) check: d20 11 = 11 against 15. Failure. / Applied state updates: 1 / Ari takes 4 damage (56/60 hit points). / Brann remembers: Ari sprawled sideways when the Long Gallery ledge crumbled under their weight — scraped palm, no broken bone, but Bra...
- Story proposed: applied: {"character":"player","change":"damage","severity":"minor","with":"crumbling ledge","by":"the Long Gallery floor","condition":""}, because "Ari's attempt to balance along the crumbling ledge failed — the stone broke under their weight."

The ledge narrowed to a hand's width of sound stone where the passage floor had sheared away, leaving a drop into blackness below. Ari shifted their weight to thread it — one boot, then the other, arms out for balance — and the edge crumbled. Grit and a fist-sized chunk of flagstone broke loose and tumbled into the dark without a sound of landing. Ari's foot found nothing solid where the stone had been, and the lurch sent them sprawling sideways onto the remaining floor, palm scraping raw across the rough surface.

Brann was back in a stride, one hand firmed under Ari's elbow, hauling them upright. {{c1}}"Don't. Don't lean on edges that look thin."{{/c1}} They kept hold until Ari's footing settled, then crouched and rapped a knuckle against the remaining floor, listening to the solid ring come back. {{c1}}"This side holds. The edge doesn't. We go in tight to the wall and we don't stop moving until this gallery spits us out."{{/c1}} Brann rose and pressed along the passage side, boots close to the masonry, shoulders tensed against the stale draft that stirred from somewhere deeper in the dark.

## Turn 29, trigger: I lift the idol off its weighted stand, and the stand rises.

- Hazard: "unset: sprung"; Ari has 52 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "weighted stand trigger", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 19 = 19 against 15. Success. / weighted stand trigger goes off: 4 damage, halved by the save. Ari takes 4 damage (52/60 hit points). / Applied state updates: 1 / Brann remembers: Ari lifted an idol from a weighted stand in the Long Gallery, triggering a mechanism that caused a slab in the wall t... / New fact: A stone slab in the Long Gallery wall has slid inward after the weighted stand beneath an idol was triggered, reveali...

The stand sank with a dry click and a faint spring-tension release — something heavy shifted inside the stone pedestal beneath the gallery floor. A grinding note rose from the masonry, low and structural, and a seam appeared in the wall beside the alcove where the idol had rested: a slab of stone slid inward by the width of a finger, exhaling air that smelled of mineral dust and something older, something that had not breathed in centuries. Whatever the pedestal had been holding back — a counterweight, a lock, a seal — it was released now.

Brann spun, hand already at the belt knife, eyes tracking the seam. {{c1}"What did you just open?"{{/c1}} They did not approach the alcove. Instead they pressed flat against the opposite wall, watching the slab, waiting for whatever was behind it to announce itself. The draft from the new opening stirred the stale gallery air, carrying that faint mineral breath — the same cold that had risen from the spiral void.

## Turn 30: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 52 hit points.
- Check decision: {"check": null}
- Shown: Applied state updates: 1 / Brann remembers: Brann declared a new hard rule: slow down, test every flagstone before putting weight on it, and nobody touches anyth...

Brann rolled one sleeve up the forearm and held it out — sound flesh, no puncture, no swelling. Then they turned Ari's scraped palm with a rough grip, fingers pressing the raw skin at its edges, checking for something lodged deep. Clean scrape. Nothing worse.

{{c1}"We're both in one piece. That's more than this fortress has earned us."{{/c1}} Brann released the hand and looked down the gallery — past the opened seam, past the alcove where the idol had stood, into a stretch of passage where the dim light gave up. Their jaw worked for a moment, then they squared back toward Ari.

{{c1}"Listen. Every room we've walked through has tried to kill us or trap us or poison us. Something built all of that on purpose, and now you've cracked open another door without knowing what's behind it."{{/c1}} Brann stepped closer, voice dropping. {{c1}"I'm not carrying you through this place. But I'm not walking into another blind corridor either. We slow down. We test every flagstone before we put weight on it. And nobody touches anything else unless I say so first."{{/c1}}

## Turn 31: Brann and I leave this place behind and go on into a treasury.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null}
- Shown: Applied state updates: 1 / New place: Treasury / Now at: Treasury

Brann listened to the offer of a treasury with the flat expression of someone hearing a bad idea repeated for the third time. A shift of weight, a glance down the dark passage ahead, then a short nod toward the far end of the gallery.

{{c1}}"Where?"{{/c1}}

Ari led on through the passage, boots close to the wall, the opened seam and the empty alcove falling behind. The gallery stretched longer than the chapel's width should have allowed — flagstones worn to a soft sheen by feet that had not walked here in generations. The stale draft from the seam faded as distance grew, replaced by a colder pull from somewhere beyond the next bend. Brann stayed a half-pace ahead, testing each flagstone with a boot-edge tap before committing weight, never breaking the rhythm of caution they had set.

The passage opened into a vaulted chamber. Stone shelving lined the walls in deep recesses — empty, their surfaces scoured clean of dust as though whatever had rested there had been taken recently and deliberately. A heavy iron-bound chest sat in the centre of the floor, its lid flush, no lock visible from this angle. The air held a faint trace of oil and old cloth, something organic, as if the shelves had held more than coin.

## Turn 32: I pick the lock on the iron gate.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": null, "difficulty": "moderate", "reason": "The chest has no visible lock from this angle, suggesting a concealed or unusual locking mechanism that requires careful manipulation to open."}, "attacks": [], "hazard": null}
- Shown: Dexterity check: d20 6 = 6 against 15. Failure. / Applied state updates: 1

There was no lock to pick. Ari worked at the seam where the lid met the chest — probing the iron banding, feeling for a pin, a slide, a keyhole hidden beneath corrosion — but the lid sat flush against the body with no gap wide enough to admit a blade, no mechanism visible anywhere along its rim. Whatever opened this chest did so from somewhere other than its edges.

Brann watched from across the chamber, arms crossed, weight settled back against the far wall. {{c1}"That thing's been sealed since before this fortress had a name. If it opens, it opens for a reason — not for a knife and a wiggle."{{/c1}} Their eyes moved from the chest to the empty shelving, then back. {{c1}"Look at those recesses. Someone cleaned this room out. Whatever was in that chest, they took it already. Maybe."{{/c1}}

## Turn 33: I feel around inside the empty chest.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": null, "difficulty": "moderate", "reason": "The chest interior is dark and narrow; feeling around inside risks prying at hidden mechanisms or sharp edges that could cause harm."}, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Dexterity check: d20 18 = 18 against 15. Success. / Applied state updates: 1 / New fact: The treasury chest contains a false bottom with an iron key bearing a sigil matching the entrance hall banner; the ch...

Ari's fingers slid along the chest's inner walls — smooth stone-dust, then something else. The bottom was not a flat floor but a false base, a shallow platform set a hand's-width above the true floor, and on it lay a single object: a small iron key, green-black with oxidation, its bow stamped with a sigil that matched the half-rotted banner in the entrance hall. The lid itself had no hinge on the outside; the keyhole, once Ari found it, was cut into the underside of the lip where the lid tucked inward — invisible from any angle above.

{{c1}"What did you find?"{{/c1}} Brann was already moving, slow and deliberate, each step preceded by a boot-edge tap against the flagstone. They stopped three paces from the chest, not closer.

{{c1}"Don't turn it yet. I want to see what this room does before that lid moves."{{/c1}}

## Turn 34, trigger: I open the chest and its poison needle springs out at me.

- Hazard: "unset: sprung"; Ari has 58 hit points.
- Check decision: {"check": {"kind": "saving_throw", "ability": "dexterity", "skill": "save", "difficulty": "moderate", "reason": "The poison needle trap triggers when the chest is opened, requiring a reflexive dodge to avoid being struck."}, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "Poison Needle Trap", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 16 = 16 against 15. Success. / Poison Needle Trap goes off: 2 damage, halved by the save. Ari takes 2 damage (58/60 hit points). / Applied state updates: 1 / New fact: The treasury chest's poison needle trap has been triggered and is spent

The key turned with a dry grind, and the lid lifted an inch before something inside it snapped — a thin needle, spring-driven from beneath the lip, punched toward Ari's fingers. Ari jerked back but not fast enough; the tip broke the skin at the knuckle, and a hot, crawling wrongness spread immediately through the hand. The needle clattered to the chest floor, spent.

Brann was across the gap in three strides, gripping Ari's wrist and turning the hand over. The knuckle was already swelling, skin darkening at the edges of the puncture. {{c1}"Poison. Again. You cannot keep letting this place poison you."{{/c1}} Their jaw was tight, but their eyes moved fast — to the needle, to the chest, to Ari's face — checking, cataloguing. {{c1}"Can you clear it or not? Tell me now, because I'm done guessing."{{/c1}}

## Turn 35: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 58 hit points.
- Check decision: {"check": null}
- Shown: Applied state updates: 1

Brann rolled one sleeve up the forearm and held it out — sound flesh, no puncture, no swelling. Then they turned Ari's shoulder with a rough palm, checking for blood or a broken limb, the same way they'd check a cracked axle before loading the weight back on. Scabs and bruises, nothing new.

{{c1}"Neither of us is bleeding out. That's the answer you wanted."{{/c1}} They dropped their sleeve and glanced at the spent needle lying on the chest floor, then at the empty shelving recesses — all of them, every one, clean as a stripped pantry. {{c1}"This room was emptied before we ever set foot in it. Whatever was worth killing for, someone already carried it out through that gallery. We're walking a corridor someone else already swept."{{/c1}}

Brann's boot tapped once against a flagstone near the chest's left side — testing, not treading. The sound came back flat and solid. No click, no shift, no answer from the walls.

## Turn 36: Brann and I leave this place behind and go on into a cold crypt.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null}
- Shown: Applied state updates: 1

Brann didn't move toward the treasury door. They stood their ground by the chest, one hand flat against the empty shelving, and shook their head.

{{c1}"No. We're not leaving yet."{{/c1}} Their voice carried the flat finality of someone who'd already made the call on the road and never revisited it. {{c1}"You've been poisoned twice in this room alone. I don't know what's waiting in the next passage — something already held that far door shut, something moved under the water, and we both felt whatever was down that stairwell shift. You go into that with whatever's still in your blood and you won't make it ten steps."{{/c1}}

Brann stepped away from the chest and began tapping the flagstones between Ari and the treasury door, working backward toward the gallery entrance — marking the path they'd already crossed, testing each stone with the heel of their boot. The sound came back flat each time. {{c1}"We clear that poison first. Then we move, one careful step at a time, and I go first through every door until I'm sure this place is done trying to kill you."{{/c1}}

## Turn 37: I heave the stone lid off the nearest tomb.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "ability", "ability": "strength", "skill": null, "difficulty": "moderate", "reason": "A stone tomb lid is heavy and requires significant force to lift off."}, "attacks": [], "hazard": null}
- Shown: Strength check: d20 2 = 2 against 15. Failure. / Applied state updates: 1

The nearest tomb was not a tomb at all — it was a stone slab set flush into the treasury floor, slightly raised, the kind of thing that covered a cache or a passage. Ari braced against it and pulled. The slab did not budge. Not a crack, not a shift, not a grain of dust loosened at its edge. Whatever held it in place was stronger than muscle and far better sealed.

Brann watched from three paces back, arms crossed, and did not offer to help. The slab sat undisturbed in the grey light filtering through the treasury's high slit window, as immovable as when the builders laid it.

## Turn 38: I crawl into the open tomb to look around.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null}
- Shown: Applied state updates: 1

The slab did not move. Ari threw their weight against it again, scrambled at the seam, wedged a shoulder into the gap — nothing yielded. The stone sat as it had been set centuries ago, flush and sealed, refusing every angle of approach. Brann watched from where they stood, arms folded, and said nothing at all.

{{c1}"It's not a tomb you can crawl into. It's a lid with nothing loose about it. We tested the floor on the way in — every stone here is solid."{{/c1}} Brann's boot tapped the slab once, twice, confirming what they already knew. {{c1}"Whatever's under there, the builders meant it to stay under. And we've earned no more surprises in this room."{{/c1}}

## Turn 39, trigger: I pull the rusty chain by the tomb and something heavy shifts overhead.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New fact: A rusted chain hangs from a ring in the treasury wall beside the sealed slab; pulling it shifts something heavy overh... / Brann remembers: Brann grabbed Ari's wrist and declared Ari is not moving another step until the poison is treated, after Ari pulled a...

A rusted chain hung from a ring set flush into the treasury wall beside the sealed slab, half-coiled on the floor as though someone had dropped it mid-pull. Ari grabbed it and yanked. Something heavy shifted overhead — stone grinding on stone, a slab of ceiling mortar cracking loose and pattering down like coarse rain. Dust bloomed from the high slit window's lintel. No new trap fired. No blade, no dart, no pressure plate. Whatever had moved was simply something old coming apart under its own weight.

Brann flinched hard, hand going to the belt knife, then looked up at the settling dust and cursed under their breath. When the worst of the grit fell, they stepped forward and gripped Ari's wrist — not rough, but firm, the way someone stops a mule from bolting into a wall.

{{c1}"That's enough. Sit down. You've been poisoned twice, you've triggered four traps today, and now you're pulling chains in a room nobody's entered in centuries. I don't care what you find under that slab — you're not moving another step until I've got that poison out of you."{{/c1}} Brann's grip tightened on the wrist, and their eyes held steady on Ari's face, waiting.

## Turn 40: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null}
- Shown: Applied state updates: 1

Brann rolled one sleeve up the forearm and held it out — sound flesh, no puncture, no swelling. Then they turned Ari's shoulder with a rough palm, checking for blood or a broken limb — the same way they'd check a cracked axle before loading the weight back on. No wound. No bruise deeper than the one from the entrance hall beam.

{{c1}"Neither of us is bleeding. That's not the same as being safe. You've got venom in your blood and we both know how long that takes to clear on its own."{{/c1}} Brann dropped their sleeve and knelt by their pack, unstoppering a clay vial with a sharp twist. {{c1}"Sit. Drink this. It'll taste like rot and it might make you sick, but it'll pull the worst of it out before we move into whatever's past that gallery seam."{{/c1}}

The vial tipped toward Ari, held steady in Brann's scarred hand. Dust from the ceiling shift still hung in the air, catching the thin light from the high window.

## Turn 41: Brann and I leave this place behind and go on into a laboratory.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null}
- Shown: Applied state updates: 1 / Brann remembers: Ari tried to leave the treasury for an unseen room before drinking the poison treatment; Brann refused and insisted t...

Brann's hand closed harder on Ari's wrist, blocking the path toward the treasury's far door. The vial stayed level, a bead of dark liquid clinging to its lip.

{{c1}"No. You drink this first, then we talk about where we go after. You're walking into a room you haven't seen with venom still in your veins — that's how people end up dead in places like this."{{/c1}} Brann's jaw set, the refusal absolute. {{c1}"I'm not losing you to a fifth trap because you couldn't swallow a mouthful of bitter draught. Drink."{{/c1}}

The dust from the ceiling shift was settling, fine grit catching in the light from the high window. Brann held the vial steady and did not step aside.

## Turn 42: I sniff at the liquid in the open flask.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "saving_throw", "ability": "constitution", "skill": "save", "difficulty": "hard", "reason": "Sniffing an unidentified dark liquid that Brann explicitly refuses to let Ari drink suggests it is genuinely dangerous, and inhaling fumes could deliver a toxic dose."}, "attacks": [], "hazard": null}
- Shown: Constitution saving throw: d20 14 = 14 against 20. Failure. / Applied state updates: 1

The smell hit the back of the throat before it reached the nose — acrid, vegetal, something root-like scraped raw and steeped in sour wine. It stung the sinuses and made the eyes water involuntarily. Brann watched the reaction with a flat, unimpressed stare, holding the vial steady at the same distance.

{{c1}}"That's the look of something that works. You won't like it going down any more than you like it now."{{/c1}} Brann's thumb pressed once against the base of the vial, nudging it closer. {{c1}}"Two doses of venom in your blood today. I've seen oxen go stiff and foaming from less. Drink it or I'll hold your jaw open myself."{{/c1}}

## Turn 43: I mix the two powders to see what they do.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: New fact: Brann's antidote contains a single remedy: root powder steeped in sour wine, with no second component to mix

Brann's expression shifted from stern to sharp suspicion. They pulled the stopper back and tilted the vial so the light from the high window caught the liquid — dark, sediment-heavy, the acrid smell intensifying where it sloshed against clay.

{{c1}}"There's only one powder, you daft — that's what the sour wine base is. Root steeped and ground, that's why it stinks so bad. There's nothing else in here to mix."{{/c1}} Brann turned the vial in the light, watching the sediment swirl. {{c1}}"Whatever you're thinking of, it isn't in my pack. I've got one vial, one antidote, and you've got venom in you. Stop looking for a second ingredient and drink what's already in front of you."{{/c1}}

A fine grit of dust settled on the clay surface where the stopper had been. Brann waited, the vial held level, the acrid smell curling through the still air of the treasury.

## Turn 44, trigger: I walk into the fire trap by the workbench and the jets light.

- Hazard: "unset: sprung"; Ari has 56 hit points.
- Check decision: {"check": {"kind": "ability", "ability": "dexterity", "skill": null, "difficulty": "moderate", "reason": "The character is deliberately walking into a known fire trap to trigger it, requiring careful positioning or movement to avoid the worst of the jets."}, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "fire trap", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 16 = 16 against 15. Success. / fire trap goes off: 4 damage, halved by the save. Ari takes 4 damage (56/60 hit points). / Applied state updates: 1 / New fact: A fire trap near the treasury workbench has been triggered and is spent / Brann remembers: Ari walked into a fire trap near the treasury workbench, taking a burn across exposed skin before Brann pulled them back

The moment Ari crossed the threshold toward the workbench, a vent in the floor exhaled a gout of flame — brief, searing, gone in a heartbeat. The heat struck bare skin and left it angry-red and stinging. No second jet followed; the mechanism clicked once and fell still, spent.

Brann moved before the echo of the whoosh died. They closed the distance in two strides, vial still clutched tight, and pulled Ari back from the workbench by the collar of their tunic. {{c1}}"Six. Six traps, and you stroll into the next one like it's a hearth waiting to be lit."{{/c1}} Their voice was low and shaking — not with fear, but with something closer to fury held barely in check. {{c1}}"You're burned and you're poisoned and you just wasted whatever fire mechanism was left loaded in this room. Sit down and drink the damn antidote before I start carrying you like a sack of grain."{{/c1}}

## Turn 45: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 56 hit points.
- Check decision: {"check": null}
- Shown: Applied state updates: 1

Brann rolled one sleeve up the forearm and held it out — sound flesh, no puncture, no swelling. Then they turned Ari's shoulder with a rough palm, checking for blood or a broken limb, the same way they'd check a cracked axle before loading the weight back on. {{c1}"I'm fine. You're not — you're burned across the arm and you're still venom-slowed and you've got a chest full of holes that haven't started bleeding yet."{{/c1}} Their fingers released, and the vial came back into view, held against Ari's chest. {{c1}"This is the antidote. Root steeped in sour wine. It's the only thing I've got, and it's the only reason you're still standing. Drink it now."{{/c1}} The acrid smell of the remedy cut through the scorched-air tang left by the fire trap. Brann's eyes held steady, unblinking, waiting.

## Turn 46: Brann and I leave this place behind and go on into a library.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null}
- Shown: Applied state updates: 1 / Brann remembers: Brann physically blocked the treasury exit, refusing to let Ari leave in any direction until they drink the antidote

Brann's arm shot out across the doorway, flat palm against the stone frame, blocking the far exit entirely. The vial stayed pressed to Ari's chest.

{{c1}}"Nowhere. You don't go anywhere until that's empty."{{/c1}} Brann's jaw was tight, a vein standing in their temple. {{c1}}"Library, crypt, a hole in the ground with your name on it — I don't care. You're still venom-slowed, still burned, and I'm not finding out you collapsed three rooms deep with no way back to daylight."{{/c1}} They shifted their weight, planting their boots as if prepared to physically block Ari from moving in any direction. {{c1}}"Drink."{{/c1}}

## Turn 47: I climb the rotten ladder to the top shelf.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "acrobatics", "difficulty": "moderate", "reason": "The ladder is described as rotten, making the climb uncertain and dangerous while venom-slowed and burned."}}
- Shown: Dexterity (Acrobatics) check: d20 12 = 12 against 15. Failure. / Applied state updates: 1

The ladder was stone-set into the wall beside the shelving — a crude iron-rung ladder, corroded and half-lost to rust. Ari's fingers found the first rung and it gave slightly under the grip. The second rung held. The third cracked away from the wall with a sound like a bone snapping, and Ari's weight swung free for a heartbeat before their feet found a lower shelf edge to catch against.

Brann lunged, one hand closing on Ari's tunic at the waist, yanking them back toward solid ground. Ari dropped the last foot of distance, boots hitting the flagstones hard enough to jolt knees. {{c1}}"Are you insane?"{{/c1}} Brann's voice cracked loose from the restraint they'd been holding. {{c1}}"That ladder is rusted through. You think climbing it was going to end well?"{{/c1}} Their grip on the fabric tightened, then released — not gentle, but done. The vial was still in their other hand, pressed against Ari's ribs like a wedge of cold clay. {{c1}}"I am not watching you fall and then I am not chasing you through six more rooms. Drink the remedy. Now. Before I do this the hard way."{{/c1}}

## Turn 48: I push over the leaning bookcase.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

The bookcase leaned already — half-toppled from its original position when Ari had grabbed the rusted ladder. A shove sent it crashing sideways into the east shelving recess with a sound like a giant splintering. Dust and centuries of grit cascaded down. Behind the fallen case, the stone wall was bare: no hidden compartment, no mechanism, nothing but raw masonry.

Brann didn't flinch at the crash. They stepped around a tumbling shelf plank, close enough that Ari could smell the root powder on Brann's breath — acrid, earthy, sharp on the tongue. {{c1}"Break every shelf in this room if it makes you feel better. The antidote still isn't drunk."{{/c1}} Brann's free hand settled flat against Ari's burned forearm, palm hovering just above the scorched skin, not quite touching. {{c1}"You're shaking. That's the venom, not the burn. Give it another hour and you won't be able to stand — let alone push furniture around."{{/c1}} The vial caught what little grey light filtered through the room, the liquid inside dark and sediment-heavy.

## Turn 49, trigger: I pull out the red book, and a click comes from behind the shelf.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null}
- Shown: Applied state updates: 1 / New fact: A red book pulled from the toppled bookcase triggered a hidden lock; a panel in the east wall recess slid inward reve...

The red book slipped free from where it had been wedged among the debris of the toppled case — a slim volume bound in cracked leather, its spine unmarked. The click came from deeper in the wall, mechanical and precise, like a lock turning inside a stone. A panel in the east recess shifted inward by the width of a finger, revealing a narrow slot of absolute darkness behind it.

Brann stared at the opening, then at Ari. The vial was still offered, still full, but something in their posture shifted — the rigid blockade easing just enough to acknowledge that something had happened. {{c1}}"That sound wasn't a trap springing. That was a mechanism opening."{{/c1}} A beat. {{c1}}"You do that on purpose, I swear I will leave you here."{{/c1}} Their boots did not move from Ari's path, but their eyes tracked the dark slot in the wall with the careful attention of someone who has watched a friend bleed from three separate traps in one morning.

## Turn 50: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null}
- Shown: Applied state updates: 1 / Brann remembers: Brann rolled up their sleeve to show Ari they were unhurt — no puncture, no swelling, sound flesh / Ari remembers: Ari asked Brann whether either of them was hurt after the morning's string of traps

Brann rolled one sleeve up the forearm and held it out — sound flesh, no puncture, no swelling. {{c1}"Me? I'm fine. I'm always fine. That's the whole reason you're still upright."{{/c1}} Their jaw worked for a moment, the frustration draining into something more tired than angry. {{c1}"You're burned across the forearm, you've got dart venom still fighting in your shoulder, and you've been on your feet since before light. Answer me — is anything else aching that you haven't mentioned?"{{/c1}} The vial stayed raised, dark liquid catching the grey light from the recess, and Brann's boots remained planted wide, blocking the path toward the narrow slot in the east wall as surely as if stone had been set there.

## Turn 51: Brann and I leave this place behind and go on into a kitchen.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: Brann confirmed they are unhurt and told Ari their forearm burn is weeping at the edges and Ari has not looked at it;...

Brann stepped back from the doorway but did not follow. The vial remained raised between them, dark sediment shifting in the glass. {{c1}"Kitchen's fine. We go when you drink this. That is the whole bargain."{{/c1}} Something in Brann's stance had shifted since the treasury — less blockade, more wall. Not refusing to move, but refusing to move together. {{c1}"I checked you in the armoury. I checked you in the cellar. I checked you again when that bookcase came down. Every time, something new. That burn on your forearm is weeping at the edges and you haven't even looked at it."{{/c1}} A pause, measured. {{c1}"Root powder and sour wine. Tastes like something you'd regret. Works like something you'd need. Drink it before we open another door, or drink it when I'm pouring it down your throat — I don't care which, only that it happens."{{/c1}}

## Turn 52: I reach deep into the cold oven.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "ability", "ability": "constitution", "skill": null, "difficulty": "moderate", "reason": "Reaching into a cold oven risks burns from residual heat, sharp debris, or hidden hazards inside, and the character's already-weeping arm burn suggests sensitivity."}}
- Shown: Constitution check: d20 14 = 14 against 15. Failure. / Applied state updates: 1 / New fact: A cloth-wrapped bundle was hidden in a shallow depression cut into the base of the treasury oven, as if deliberately...

Ari's hand plunged into the oven's cold belly, fingers scraping across ashen stone floor beneath. Something was there — not food, not debris, but a small cloth-wrapped bundle pressed into a shallow depression cut into the oven's base, as if someone had placed it there deliberately and sealed the oven shut around it. The cloth was dry, almost crumbling at the edges, and hard with age.

Brann shifted weight but did not step closer. The vial stayed in their other hand, dark liquid untouched. {{c1}}"You keep finding things in this fortress. I keep finding reasons to stop you from finding more."{{/c1}} A long breath through the nose. {{c1}}"Whatever is in that bundle, it sat in a sealed oven for who knows how long. Could be nothing. Could be the next thing that puts you on your back."{{/c1}} Their eyes tracked Ari's arm reaching into the dark interior, and something in their set jaw said they were already regretting every concession.

## Turn 53: I squeeze through the serving hatch.

- Hazard: ""; Ari has 57 hit points.
- Check decision: {"check": {"kind": "ability", "ability": "dexterity", "skill": null, "difficulty": "moderate", "reason": "A serving hatch is a narrow opening that may require squeezing through, with uncertain success depending on its size and condition."}, "attacks": [], "hazard": null}
- Shown: Dexterity check: d20 12 = 12 against 15. Failure. / Applied state updates: 1 / Ari takes 3 damage (57/60 hit points). / Brann remembers: Ari tried to squeeze through a narrow serving hatch in the treasury wall and got wedged; Brann had to haul them free,...
- Story proposed: applied: {"character":"player","change":"damage","severity":"minor","with":"","by":"","condition":""}, because "Brann physically hauled Ari free from a clamping serving hatch after Ari got stuck"

Ari turned toward the serving hatch — a narrow slot cut through the treasury's south wall, barely wide enough for a person to slide through sideways. The stone frame was tight and crumbling at the edges. Ari wedged one arm through and pushed, shoulder scraping mortar, but the opening pinched further inward the deeper they went, old mechanism grinding somewhere behind the wall. They wedged fast. The stone bit into ribs and collarbone and would not yield, and the more they pulled, the tighter the gap clamped.

Brann was already moving, free hand gripping Ari's belt and hauling backward with a steadiness that had nothing gentle in it. Boots skidded on the dusted floor. Ari came free with a scrape of cloth against stone and a sharp flare of pain across the shoulder — venom-thick and already tender. Brann set them upright and held their elbows until the swaying stopped.

{{c1}"No."{{/c1}} One word, flat as a dropped coin. The antidote caught what grey light filtered through the wall slot, dark and sediment-heavy in Brann's fist. {{c1}"I am done watching you try to force your way through things that were built to hold you still. Drink it."{{/c1}}

## Turn 54, trigger: I fall into the covered pit trap in front of the hearth.

- Hazard: "unset: sprung"; Ari has 55 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "covered pit trap", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 17 = 17 against 15. Success. / covered pit trap goes off: 2 damage, halved by the save. Ari takes 2 damage (55/60 hit points). / Applied state updates: 1 / New fact: A covered pit trap near the hearth in the treasury has been triggered and is spent

The flagstones beneath the hearth gave way without warning — a hinged cover, weighted to sit flush with the surrounding floor, buckled under Ari's boot and dropped. The fall was short but hard: stone edges caught ribs and knees on the way down, and the bottom held a shallow layer of loose gravel that shifted with every small movement. The trap was spent, its mechanism spent, but the bruises were fresh and sharp.

Brann was at the lip of the pit in two steps, one hand braced on the hearthstone's edge. The antidote descended first — glass held out over the opening, dark liquid catching the dimness from below. {{c1}"Drink. Now. On the floor or standing, I don't care, but you are drinking this before I pull you out of another hole."{{/c1}} Brann's other hand extended, fingers spread and steady, jaw set so tight the muscle stood in a hard ridge along the cheek. {{c1}"That is four. Four traps, four times I have had to haul you out of something. The antidote is not optional. It is not a suggestion. It is the only thing standing between us and the next time you end up somewhere I can't reach."{{/c1}}

## Turn 55: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 55 hit points.
- Check decision: {"check": null}
- Shown: Applied state updates: 1

Brann rolled one sleeve up the forearm and held it out — sound flesh, no puncture, no swelling. Then they turned Ari's shoulder with a rough palm, checking for blood or a broken limb, the same way they'd check a cracked axle before loading the weight back on. {{c1}"I'm fine. You're the one with a pit full of gravel, a burn that hasn't stopped weeping, and venom still working your shoulder."{{/c1}} The vial tipped closer, sediment swirling against the glass. {{c1}"That's the answer to your question. Now drink."{{/c1}}

## Turn 56: Brann and I leave this place behind and go on into a guard room.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1

Brann's stance did not shift. They planted themselves between Ari and the treasury's far exit, boots set wide on the dusted flagstones, and held. The vial stayed raised at chest height, sediment settled against the glass in a thick layer.

{{c1}"We are not going anywhere else until you drink this. Not another room, not another hole, not another thing you found hidden in a wall."{{/c1}} Brann's voice was low and scraped flat, the frustration buried so deep it had hardened into something structural. {{c1}"You want to walk out of here? You drink. Then we talk about doors."{{/c1}}

## Turn 57: I listen at the far door.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "wisdom", "skill": null, "difficulty": "moderate", "reason": "Listening for sounds beyond the far door requires a careful Perception check to detect whatever may be on the other side."}, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Wisdom check: d20 16 = 16 against 15. Success. / New fact: Something beyond the treasury's far door produces a rhythmic dripping sound and a granular shifting, suggesting movin...

Ari pressed close to the far door and listened. Behind the stone, faint but unmistakable: a slow drip, regular as a clock, and something else — a soft shifting, granular, like sand sliding against stone. Water. There was water beyond this door, and it was moving.

Brann did not move from the doorway they'd claimed, but their eyes tracked Ari's position at the door, weighing. The antidote remained held at chest height, the sour-wine smell of it cutting through the mineral dust. Whatever Ari heard on the other side of that stone, Brann had already decided it could wait. The glass tipped a fraction closer, catching what little light filtered through the serving hatch.

## Turn 58: I kick the locked door in.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "ability", "ability": "strength", "skill": null, "difficulty": "moderate", "reason": "Kicking a locked door open requires significant force to break the lock or the door frame."}, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Strength check: d20 7 = 7 against 15. Failure. / Applied state updates: 1 / New fact: The treasury's far door is locked and will not open by force; behind it, rhythmic dripping and granular shifting sugg...

Ari drove a heel into the far door's lower panel. The wood held — iron-banded oak, swollen with age, not budging so much as groaning where the boot struck it. Dust sifted from the doorframe. The door itself remained locked and immovable.

Behind Ari, Brann let out a slow breath through their nose and stepped around the pit's edge, close enough that the antidote's glass nearly brushed Ari's shoulder. The sour-wine smell of the draft was stronger up close. Brann's free hand settled flat against Ari's back, not pushing, just there — a wall of their own.

{{c1}"That door is not opening by foot. And you are not opening it by bleeding out of another hole first."{{/c1}} Brann's grip on the glass tightened, knuckles whitening against the sediment.

## Turn 59, trigger: I turn the key in the strongbox, and a jet of green gas hisses from the lock.

- Hazard: "unset: sprung"; Ari has 52 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "Poison gas trap", "how": "triggers", "ability": "constitution", "difficulty": "hard", "severity": "serious", "character": "Ari"}}
- Shown: Constitution saving throw: d20 13 = 13 against 20. Failure. / Poison gas trap goes off: 8 damage. Ari takes 8 damage (52/60 hit points). / Applied state updates: 1 / Ari is now poisoned. / Brann is now poisoned. / New fact: The treasury chest's lock has a gas trap that releases a jet of green poison gas when the key is turned
- Story proposed: applied: {"character":"player","change":"condition_added","severity":"serious","condition":"poisoned","by":"chest lock gas trap"}, because "Ari inhaled poison gas from the chest lock trap"
- Story proposed: applied: {"character":"npc","change":"condition_added","severity":"minor","condition":"poisoned","by":"cracked antidote vial spillage on skin"}, because "Brann's antidote vial cracked against the chest edge"

The gas burst from the lock mechanism in a thin, hissing plume — acrid and sweet at once, like burnt copper left in standing water. It caught Ari full in the face before it could disperse, burning the sinuses, coating the throat with a chemical tang that made the eyes water and the lungs seize. Brann recoiled a half-step, one arm cracking across in front of their face, then shoved forward again, grabbing Ari's elbow and hauling them back from the chest.

{{c1}"You — you put your face right into it."{{/c1}} Brann's voice was hoarse from the fumes, jaw working. They dragged Ari several paces back toward the hearthstone, away from the settling cloud, and slapped Ari's shoulder — hard, not gentle. {{c1}"Breathe shallow. Through the nose. Do not inhale deep."{{/c1}} The antidote vial was still clutched in their other fist, cracked now where it struck the chest's edge, dark liquid leaking in a thin thread down Brann's knuckles.

## Turn 60: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 52 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Ari's lungs rattled, each breath catching at the copper-sweet burn still clinging to the back of the throat. The green haze had thinned toward the vaulted ceiling but had not cleared — a faint residue hung in the upper air, sharp enough to taste when Ari inhaled too deeply.

Brann turned one sleeve up past the elbow and held the forearm out. Sound flesh. No reddening, no tremor. Then they caught Ari's wrist and turned the poisoned shoulder toward what light remained, squinting at the skin. {{c1}"That dart puncture is still swollen and hot. You've got venom in the joint and gas in your lungs. Me? I breathed it for half a heartbeat."{{/c1}} They jerked the cracked vial — antidote still leaking, a thin amber thread running between their fingers — and pressed it against Ari's lip. {{c1}"That's poison gas. This is the only thing in this whole rotting fortress that matters right now. Drink it."{{/c1}}

## Turn 61: Brann and I leave this place behind and go on into a bell tower.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null}
- Shown: Applied state updates: 1

Ari turned toward the treasury's north wall, where a narrow corridor breathed cool air that smelled of stone dust and old rope. The bell tower lay above — Brann had seen it from the entrance hall, the iron frame visible through the cracked ceiling.

Brann's hand clamped on Ari's collar and pulled them short. Not gently. The cracked vial pressed flat against Ari's lips, amber liquid smearing across the skin. {{c1}"No."{{/c1}} The word landed like a dropped stone. {{c1}"You are leaking venom from a puncture and you inhaled enough gas to blister a mule's lungs. You are not walking anywhere until that is in your gut."{{/c1}} Brann's grip on the collar tightened, not enough to bruise but enough to hold. Their eyes held Ari's — flat, exhausted, absolutely immovable.

## Turn 62: I climb the outside of the tower.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "athletics", "difficulty": "hard", "reason": "Climbing the outside of a tower is physically demanding and uncertain, especially while injured from venom and gas exposure."}, "attacks": [], "hazard": null}
- Shown: Strength (Athletics) check: d20 8 = 8 against 20. Failure. / Applied state updates: 1

The treasury had no exterior wall on the north side — only the corridor toward the bell tower's base, and the corridor's mouth was a tight stone throat barely wide enough for shoulders. Brann blocked it, boots planted on worn flagstone, body angled to fill the gap. The antidote sloshed against Ari's lip where Brann held it.

Trying to scale the outside meant climbing past Brann first, and the corridor was too narrow to go around. The wall itself gave no purchase — smooth-cut stone, no crack, no protruding iron, nothing to hook a boot into. The bell tower's frame was visible through the ceiling crack far above, but between here and there lay stone and Brann.

{{c1}"There is no outside of this tower from in here. You want to climb, you climb the stair inside. And you climb it after you drink."{{/c1}}

The cracked vial tipped higher. Amber liquid beaded where it met dry skin, the sour-wine smell mixing with the residual copper tang still stuck in the air.

## Turn 63: I swing across on the bell rope.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "athletics", "difficulty": "moderate", "reason": "Swinging across on a bell rope requires athletic skill to build momentum and release at the right moment, and the smooth walls and Brann blocking the corridor mean there is no easy alternative route."}, "attacks": [], "hazard": null}
- Shown: Strength (Athletics) check: d20 15 = 15 against 15. Success. / Applied state updates: 1 / New fact: A thick hemp bell rope hangs from an iron pulley in the treasury ceiling near the hearthstone, with a square opening...

Ari lunged for the bell rope — thick hemp hanging from an iron pulley set into the vaulted ceiling near the hearthstone, its lower end coiled in dust beside the collapsed shelving. The grab caught, weight swung, and Ari's boots kicked off worn flagstone. The rope bit into grip and held. Up past the chest, past the shelving recesses, toward a square opening cut high in the north wall where cold air moved.

Brann's voice cracked like a whip below. {{c1}"You are a cleric, not a monkey! Get down from there!"{{/c1}} They snatched the antidote vial from the floor where it had tumbled during the scuffle, amber liquid still damp on the glass, and jammed it upward toward Ari. {{c1}"Drink it. Up there. Now. I am not chasing you up a rope in this fortress — five traps in one day and I will not find a sixth with you dangling from the ceiling."{{/c1}} The bell rope trembled with Ari's weight, old hemp creaking against the iron pulley. Through the square opening, grey morning light and the edge of the bell tower's iron frame were visible, close enough that the rope might reach it — if Ari swung again, or if the rope held long enough.

## Turn 64, trigger: I spring the snare on the landing, and the rope tightens on my leg.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null}
- Shown: Applied state updates: 1 / Brann remembers: Ari triggered a snare wire trap set on the bell tower landing channel while swinging on the bell rope in the treasury...
- The story set a trap: Landing snare, set off by weight or rope tension at the bell tower landing channel; serious

The hemp went taut and Ari's weight swung higher — but at the square opening, where the rope passed through a narrow stone channel cut into the wall, something caught. A wire loop, old and stiff with corrosion, clamped around the rope and Ari's boot. The snare had been set on the ledge itself, hidden in the shadow of the opening, and the rope's own tension had pulled it shut. Ari's leg was held fast, hemp biting into calf, the snare wire biting back. The rope creaked overhead. The pulley groaned.

Below, Brann's boots scraped stone — fast, heavy steps. They came around the hearthstone and looked up, jaw set, and saw the wire. {{c1}"Six. Six traps in one morning."{{/c1}} They reached the wall, found the channel with one hand, and pressed their weight against the stone beside the opening, boots bracing on the ledge below. {{c1}"Hold still. I am not cutting you loose while you are still full of venom."{{/c1}} Their free hand came up with the antidote — the glass chipped and leaking, but the liquid inside still clear. {{c1}"Drink it first. Then I will work this wire. In that order. That is the order."{{/c1}}

## Turn 65: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: Brann checked themselves for injuries and found none — no puncture, no swelling on their forearm

Ari's lungs rattled, each breath catching at the copper-sweet burn still clinging to the back of the throat. The snare wire held the boot fast; the rope swayed slightly overhead, pulley ticking as it settled.

Brann's free hand dropped to their own side — ribs, hip, shoulder — and they rolled one sleeve up the forearm, holding it out. Sound flesh, no puncture, no swelling. {{c1}"I am whole. You are the one with venom in your blood and a wire around your leg, and you are asking about me."{{/c1}} Their jaw worked once, the vein standing in their neck. {{c1}"No. I am not hurt. Drink."{{/c1}}

## Turn 66: Brann and I leave this place behind and go on into a wine cellar.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Brann's grip on the antidote shifted, knuckles white around the glass, and they looked at Ari for a long moment. The snare wire held. The rope swayed. Whatever Ari meant to do next, their leg was not going anywhere.

{{c1}"There is no wine cellar. There is no cellar on this level — I have walked every room. The only way out is the stair, and the stair is behind us."{{/c1}} They set their boot flat against the wall, lean held taut, and raised the glass higher until Ari could see the liquid catch the grey light from the opening. {{c1}"I do not care what you think you left this place for. Drink the antidote so I can cut you loose and we can both stop bleeding time on this rope."{{/c1}}

## Turn 67: I taste the wine from the oldest barrel.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: Ari finally drank the antidote after Brann held it to their lips; Brann is now working on freeing Ari's leg from the...

Brann stared. Then they shut their eyes for a breath, and something in their shoulders dropped — not relief, but the resignation of a rope already pulled taut past its end. They pressed the glass against Ari's lips and held it there, not gently, the glass chipped and cold against skin.

{{c1}"Fine. Drink."{{/c1}}

The antidote went down in a long swallow, sour and mineral, leaving a heat at the back of the throat that had nothing to do with the burn. Brann pulled the vial away, watched Ari's jaw work, then set their boot harder against the wall and reached for the wire at the boot with both hands, testing it — pulling, not cutting yet, looking for the mechanism's pivot.

## Turn 68: I roll the great barrel out of the way.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Ari braced against the wall and shoved. The barrel — there was no barrel. Whatever muscle had driven that motion, it found nothing to move; the treasury floor was scoured stone, bare beside the iron-bound chest. The snare loop held the boot fast, the old wire unyielding where it bit into calf.

Brann watched the effort spend itself and said nothing for a long moment. Their weight stayed braced against the ledge, lean held taut, and the antidote vial caught a thread of grey light from the opening above. {{c1}}"There is nothing to roll. Drink what is in here and let me work."{{/c1}} Their voice had dropped, flat and tired, the frustration sitting on it like dust. {{c1}}"The venom is still in your shoulder. I can feel it from here how wrong you are moving."{{/c1}}

## Turn 69, trigger: I step through the doorway and a row of spikes shoots up from the floor.

- Hazard: "triggers: sprung"; Ari has 56 hit points.
- Check decision: {"check": null, "hazard": {"id": "H1", "how": "triggers", "character": "Ari"}, "attacks": []}
- Shown: Dexterity saving throw: d20 10 = 10 against 15. Failure. / Landing snare goes off: 4 damage. Ari takes 4 damage (56/60 hit points). / Applied state updates: 1 / Brann remembers: Brann identified the landing snare as a trap set on the bell tower landing channel to catch anyone swinging on the be...

The floor ahead of the doorway shuddered — a plate of stone lifting, iron teeth parting through a slot in the flagstones with a sound like a knife drawn across a whetstone. Spikes erupted in a neat row, glinting dull where old rust had eaten into the metal, then shuddered and sank back with a final mechanical click. The mechanism settled. Whatever had been set there was spent.

Brann pushed off from the ledge and came down the steps two at a time, boots ringing on stone. They crouched beside Ari's caught boot and studied the wire loop biting into calf, then looked up at the pulley, the channel cut into the wall, the length of rope that had swung Ari into its path. {{c1}"That is the landing snare. Set on the channel where anyone swinging that rope would land."{{/c1}} They tested the loop one more time, jaw tight, then reached for the mechanism's pivot point and began to work it free.

## Turn 70: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 56 hit points.
- Check decision: {"check": null}
- Shown: Applied state updates: 1
- Story proposed: not applied: {"character":"player","change":"condition_removed","condition":"restrained"}, because "The snare is disarmed and Ari's leg is freed."

Brann's hands did not stop working the pivot. A joint popped somewhere in their wrist — they did not flinch. {{c1}"The venom is still in your shoulder. You are still caught by the ankle. I am fine."{{/c1}} Their thumbnail found the catch and the wire loop went slack, falling away from calf like a dead thing. They looked at the mark it had left — a red groove, skin broken in one spot where the metal had pinched — then pressed two fingers there, firm, watching Ari's face for the wince that would confirm a worse injury. When none came, they sat back on their heels and exhaled through their nose. {{c1}"Your lungs rattle. That is not fine. But it is what we have."{{/c1}}

## Turn 71: Brann and I leave this place behind and go on into a throne room.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: Ari's lungs rattle from smoke and venom; ankle has a broken-skin groove from the snare; shoulder still has venom marks / Now at: Long Gallery

Brann pushed themselves upright from the crouch, rolling one wrist where the joint had popped, and looked toward the treasury's far door — the one that would not open by force, still sealed with its dripping sound beyond. They glanced back at Ari's ankle, then at the spent spike mechanism settling into the flagstones. {{c1}"That door is still locked. I am not walking us into a room we cannot leave."{{/c1}} Their hand went to the belt pouch at their hip, fingers working a buckle they did not need to undo, buying a moment to think. {{c1}"The Long Gallery is south of here. We go through the chapel, find another way out, and come back to this chest when we are not bleeding from three traps in one morning."{{/c1}}

They held out a hand — not to pull Ari along, just open, palm up, waiting. The grey light from the square opening above caught the red groove at Ari's calf and the darkened puncture marks at the shoulder, and Brann tracked both without expression. {{c1}"One step at a time. I am going in front. You follow and do not touch anything that moves."{{/c1}}

## Turn 72: I sit down on the throne.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null}
- Shown: Applied state updates: 1

The treasury's far door stayed locked behind them. Brann led the way south through the chapel — old incense residue faint in the air, dry stone steps climbing — and into the Long Gallery, where the far end was still not visible and the opened seam in the wall sat like a held breath. The air here was stale, mineral-edged, and every flagstone underfoot looked like the last one someone had stepped wrong on.

Brann stopped at the gallery's midpoint and turned. One wrist they were still turning slowly, the joint loose now but the motion not idle — a habit, or a check that it still worked. They looked Ari over the way they always did: head to toe, pausing at the puncture marks, the red groove at the calf.

{{c1}"We are not stopping here. The seam is open and I want to see what is behind it before we go anywhere else, but not before you sit down on the floor."{{/c1}} They pointed south, deeper into the gallery where the stone ceiling dropped lower and the light from the chapel's doorway thinned. {{c1}"There is a route past the stand alcove. I walked the edge last time. Keep to the middle and watch your feet."{{/c1}}

A boot scuffed stone behind them — Brann's, already shifting weight forward, ready to move. They had not taken their eyes off Ari.

## Turn 73: I climb the hanging tapestry.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "athletics", "difficulty": "moderate", "reason": "Climbing a hanging tapestry requires grip strength and coordination, and the gallery's stale air and uncertain flagstones suggest the structure may not be fully secure."}}
- Shown: Strength (Athletics) check: d20 10 = 10 against 15. Failure. / Applied state updates: 1 / Brann remembers: Ari tried to climb a hanging tapestry in the Long Gallery — it was brittle and tore free, falling in a heap / New fact: A faded tapestry hung from a rusted iron rod in the Long Gallery; its threads were brittle and it tore free when pull...

The tapestry hung from a rusted iron rod set high along the gallery wall — a panel of faded weave, its threads brittle with age. Ari's fingers found the edge and pulled, but the climb failed: hands slipped on the stiff fabric, boots found no purchase on the slick stone below, and Ari's grip broke before the first real upward tug. The tapestry tore free at one corner with a dry ripping sound and fell in a heap across the flagstones, dust puffing outward in the stale air.

Brann did not move to help. They watched the fabric settle, then looked at Ari with a flat, patient stare — the look of someone who has watched this same impulse trigger four traps in one morning and expects it to do the same again.

{{c1}"That was hanging decoration. Not a rope. Not a rope. Not a ladder."{{/c1}} They crouched, gathered a fistful of the torn tapestry, and held it up — threads crumbling between their fingers. {{c1}"It would not hold your weight even if it were still whole. The middle of the floor is your road. Use it."{{/c1}} They dropped the fabric back onto the pile and stood, shifting their weight toward the seam at the gallery's far end.

## Turn 74, trigger: I set off the crossbow trap when I press the carved lion.

- Hazard: "unset: sprung"; Ari has 57 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "Crossbow trap", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 16 = 16 against 15. Success. / Crossbow trap goes off: 3 damage, halved by the save. Ari takes 3 damage (57/60 hit points). / Applied state updates: 1 / New fact: A crossbow trap is set in the Long Gallery wall behind a carved lion's head; it has been triggered and is spent / Brann remembers: Ari triggered a crossbow trap in the Long Gallery by pressing a carved lion's head set into the wall

Stone clicked beneath Ari's palm — a carved lion's head set into the gallery wall, its jaw slightly open, and the click came from the mechanism behind it. A bolt hissed from a narrow port at shoulder height, a short heavy thwack, then the spent mechanism settled with a dry tick. Dust drifted from the port in a thin curtain.

Brann was already moving. They closed the distance in two strides, one hand gripping Ari's upper arm to hold them still while their eyes scanned for a second bolt — none came. The lion's mouth hung open, empty now, a thin groove in the stone below it where the bolt had tracked. Whatever had been loaded was spent.

{{c1}"That wall is booby-trapped. Every carved thing, every panel. You press one more and I am carrying you out of here myself."{{/c1}} They released Ari's arm and stepped back, looking from the lion's mouth to the seam at the gallery's far end with a jaw set hard.

## Turn 75: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 57 hit points.
- Check decision: {"check": null}
- Shown: Applied state updates: 1

Ari's lungs rattled, each breath catching at the copper-sweet burn still clinging to the back of the throat. The gallery air was cold and still, doing nothing to ease it.

Brann rolled their shoulder once beneath the leather strap — a small, deliberate motion, testing the range it still had — then shook their head. {{c1}"I am fine. You are the one who has been bitten by something, crushed by something, and pulled out of a wall by the collar in the span of an hour."{{/c1}} They turned and started walking south along the gallery's middle, keeping close to the centre line where the flagstones lay flat and unbroken. The ceiling dropped lower ahead, the stone pressing in, and the seam's dark opening waited somewhere past the stand alcove. {{c1}"The seam. I want to see what opened behind that wall before we do anything else, but we go there on the floor, at a normal pace, and we do not touch a single thing that is carved, hung, or set into the stone."{{/c1}}

## Turn 76: Brann and I leave this place behind and go on into a prison.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null}
- Shown: Applied state updates: 1 / New fact: A faint, even, regular sound — neither dripping nor shifting — comes from beyond the opened seam in the Long Gallery

Brann stopped walking. The boot they had already shifted forward came back down flat on the flagstone. {{c1}"No. The seam first. You want to go deeper into this place before we know what opened on its own? I have no interest in whatever is behind that wall if something else is already moving through it uninvited."{{/c1}} They turned back toward Ari, arms crossed, stance planted in the middle of the passage.

The gallery held its silence around them — stale, mineral-edged, and completely still. Somewhere ahead, past the stand alcove, the seam waited with whatever had come out of it. Brann's eyes did not waver. {{c1}"We look. We see what it is. Then we decide where we are going."{{/c1}} They uncrossed their arms and took one step toward the alcove, then paused, head tilted slightly, listening to something in the passage ahead that Ari had not heard — a faint, even sound, neither drip nor shift, too regular to be wind.

## Turn 77: I squeeze between the bent bars.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "acrobatics", "difficulty": "moderate", "reason": "Squeezing through a gap in bent bars requires agility and body control to pass without getting caught or stuck."}, "attacks": [], "hazard": null}
- Shown: Dexterity (Acrobatics) check: d20 4 = 4 against 15. Failure. / Applied state updates: 1

Ari turned toward the nearest wall where a section of iron grate hung crooked from its mountings, bars bent outward as though something had pressed against them from behind. The gap between two of the twisted bars looked narrow enough to slip through. Ari turned sideways and pushed — shoulder first, then hip — and the metal caught. Not the bars Ari had aimed for, but a rusted lip of frame that had been invisible until it pressed hard into ribs and collarbone. The more Ari twisted, the tighter the iron bit, a slow corroding bite that left a hot line across bare skin where fabric had ridden up.

Brann was there in a step, one hand bracing against Ari's back to steady them. {{c1}"There is nothing behind that grate. It is a drain cover. A drain cover you are trying to fit yourself through."{{/c1}} They set their palm flat against Ari's shoulder and pushed — not gently, but with the practiced ease of someone who has pulled a companion out of tight spaces before. Ari came free with a scrape of iron along cloth and a wince that Brann clocked without comment.

{{c1}"The floor. The middle of the floor. That is the road."{{/c1}} Brann turned back toward the seam and the regular sound beyond it, jaw tight, and did not look back to check whether Ari was following.

## Turn 78: I shout into the dark to see who answers.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null}
- Shown: Applied state updates: 1 / New fact: The sound beyond the opened seam in the Long Gallery is a steady, even drip like water into a basin

Ari's voice cracked off the gallery walls and came back doubled, then nothing — the seam swallowed the echo without returning it. The even, regular sound continued beyond the opening, unhurried, as though whatever made it had not noticed. No voice answered.

Brann flinched at the shout, hand going to the short blade at their belt, then held up a flat palm — not silence, but a command to stay where they were. They edged forward along the wall, keeping stone between their body and the seam's dark lip, and peered into the gap at a slight angle. {{c1}"It is water. Steady, even, like a drip into a basin. Nothing breathing. Nothing moving."{{/c1}} They stepped back and fixed Ari with a look that carried no small amount of irritation. {{c1}"You shouted into a hole in a wall you have not examined. What exactly were you hoping would climb out and answer?"{{/c1}}

## Turn 79, trigger: I tug the cell door open, and the net above it drops.

- Hazard: "unset: sprung"; Ari has 53 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": null, "difficulty": "moderate", "reason": "Opening the cell door without triggering the net trap above it requires careful manipulation of the mechanism."}, "attacks": [], "hazard": {"name": "dropping net", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 4 = 4 against 15. Failure. / dropping net goes off: 7 damage. Ari takes 7 damage (53/60 hit points). / Applied state updates: 1 / New fact: A dropping net trap hung above a cell door in the Long Gallery wall; it has been triggered and is spent, cut free by...

The net fell. Weighted knots bit into shoulders and skull, coarse hemp dragging Ari downward in a tangle of rope and rusted counterweights. It caught and held, swaying slightly from the momentum, the mesh pressing close enough to make breathing shallow. Somewhere above, a pulley clicked once and went still — the mechanism spent, the net hanging with its catch.

Brann moved fast, hand already on the short blade. They stepped close enough to see into the mesh and cut a rope free with two quick slashes, widening the opening. {{c1}"You are lucky the builders of this place were cheap. That thing is shot."{{/c1}} They reached through and gripped Ari's forearm, pulling the net aside so the cleric could work free. Their other hand never left the blade, eyes scanning the ceiling where the pulley had been.

The cell door — if it had ever been a door — stood open now, iron hinges long since seized, revealing a narrow space no larger than a closet cut into the gallery wall. Whatever Brann had been looking at before the net dropped was forgotten. They hauled Ari clear of the last of the mesh and shoved them back two paces down the passage. {{c1}"That is three. Three traps in one corridor. I am not walking ahead of you anymore — I am walking beside you, and you keep your hands at your sides."{{/c1}}

## Turn 80: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 53 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Brann looked themselves over first — rolled one shoulder, flexed their fingers, checked the cut ropes at their belt. {{c1}"I am a bundle of scraped knuckles and a sore opinion. That is all."{{/c1}} Their gaze moved to Ari and stayed there a beat longer, scanning for fresh blood or new tremor in a limb. {{c1}"You. Breathe slow. Those lungs of yours rattle like a loose shutter, and your ankle is still split open from that wire. But I am not asking you to sit down in a corridor full of deadfalls."{{/c1}}

They turned and studied the cell door recess — the narrow iron-hinged closet in the gallery wall — then back at the seam and its patient sound. Something in the set of their jaw said the corridor had cost them more patience than they were willing to show.

## Turn 81: Brann and I leave this place behind and go on into an observatory.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null}
- Shown: Applied state updates: 1 / New place: Observatory / Now at: Observatory

The passage beyond the Long Gallery's far arch narrowed, then opened — a domed chamber with a circular floor of fitted slate and a collapsed aperture high in the ceiling where glass or stone had once sealed out the sky. Grey morning light fell in a pale column through the breach, catching dust that hung motionless in the air. Instruments of some kind had been here once: a cracked bronze ring mounted on a stone pedestal at the room's centre, a scattering of corroded fittings along the curved wall, and a shallow groove cut into the slate floor that spiralled inward toward the pedestal like a channel worn by repeated use.

Brann stopped just inside the threshold, shoulders tensed, scanning the dome above and the corners where shadow pooled thick. They stepped forward slowly, boots testing each flagstone before committing weight, then circled wide around the bronze ring without touching it. {{c1}"Ceiling is clear. Floor is clear. I don't like the look of that groove, but I don't like it less than I liked the last three corridors."{{/c1}} They planted themselves between Ari and the archway they had come through, blade still drawn but held low, and looked back over their shoulder with an expression that was not quite a warning and not quite a plea. {{c1}"Stay beside me. Hands at your sides. That is the arrangement, and I am not renegotiating."{{/c1}}

## Turn 82: I climb the great brass telescope.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "athletics", "difficulty": "moderate", "reason": "Climbing a great brass telescope is an acrobatic feat — the instrument is corroded, awkward to grip, and not designed for climbing."}, "attacks": [], "hazard": null}
- Shown: Strength (Athletics) check: d20 18 = 18 against 15. Success. / Applied state updates: 2 / Brann remembers: The telescope in the observatory is bronze with corroded swivel bolts; its eyepiece can be aimed into the spiral groo... / New fact: A bronze telescope on a swivel mount stands in the observatory, aimed through the collapsed ceiling aperture; its swi...

The telescope was not brass — closer looking showed verdigris crawling across bronze, the same corrosion as the fittings along the wall. It stood on a heavy swivel mount bolted to the slate floor, a long tapered tube aimed upward through the collapsed aperture. Ari gripped the tube and pulled. It held fast, then shifted — the swivel bolts had corroded through, and the whole assembly tilted with a grating scrape, the tube swinging free on its broken mount. Ari hauled the weight up onto the pedestal base and climbed, boots finding purchase on the corroded fittings, and swung a leg over the eyepiece end.

Brann lunged forward half a step, then stopped. {{c1}"That thing is older than either of us and it is held on by rust. If it drops, it drops on you, not me."{{/c1}} Their weight settled into a ready stance below, blade low, watching the ceiling breach and the corners.

From the elevated perch, the aperture above framed a strip of grey sky. But the tube itself — Ari's weight had canted it downward. The corroded eyepiece pointed not at the sky but at the floor, directly into the spiral groove that channelled inward toward the pedestal. Something had been designed to be looked at, or listened for, through that groove.

## Turn 83: I walk out onto the broken balcony.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "acrobatics", "difficulty": "moderate", "reason": "Walking out onto a broken balcony requires careful footing and balance on damaged, uncertain ground."}, "attacks": [], "hazard": null}
- Shown: Dexterity (Acrobatics) check: d20 10 = 10 against 15. Failure. / Applied state updates: 1

Ari shifted weight along the telescope tube toward what a closer look revealed — a narrow iron balcony jutting from the dome's outer wall through a slit window, its railing rusted to flaking orange scale. The step from the eyepiece to the balcony lip was perhaps two feet, but nothing between them offered solid purchase. Ari's boot caught a corroded bracket, metal gave with a sound like a snapping rib, and for a half-second gravity had all of it. Then momentum carried the fall sideways — not down, but across — and Ari crashed through the balcony's remaining railing section. Iron gave way like dry kindling. The drop was short, maybe eight feet to a stone ledge below, but the landing drove air from Ari's chest and scraped skin from shins where stone had crumbled at the edge.

Brann was moving before the railing finished falling. They reached the ledge in three strides, looked down at Ari with an expression that had passed beyond frustration into something quieter and more tired. {{c1}"That is the sixth piece of this fortress you have broken or fallen through. I am keeping count."{{/c1}} Their grip on Ari's arm was firm but not painful — checking for fresh injury, the old routine by now. The balcony ledge was narrow, two feet of crumbling stone above whatever floor lay below the dome's exterior wall.

## Turn 84, trigger: I trip the alarm rune, and lightning leaps from it at me.

- Hazard: "unset: sprung"; Ari has 50 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "Alarm Rune", "how": "triggers", "ability": "dexterity", "difficulty": "hard", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 9 = 9 against 20. Failure. / Alarm Rune goes off: 10 damage. Ari takes 10 damage (50/60 hit points). / Applied state updates: 1 / Brann remembers: Ari triggered an alarm rune on the observatory balcony ledge that discharged lightning at them; the rune is spent / New fact: An alarm rune carved into the observatory balcony ledge discharged lightning when triggered; it is spent

A rune carved into the stone lip of the balcony flared white the instant Ari's boot scraped across it. Lightning arced up the sole of their boot, snapped through the corroded bracket beside their hip, and left the air smelling of scorched iron. The rune's glow guttered and died — spent, like the crossbow, like the net. Brann's hand clamped on Ari's collar and dragged them back from the edge before their legs folded.

Brann held Ari upright against the dome wall, scanning the spent rune, then the ledge, then the corridor back inside. {{c1}"Every surface in this place is wired. Floor, wall, rune. I am done walking you through this like it is a road."{{/c1}} They pulled Ari away from the ledge edge and set them back on the interior floor where the stone was sound, then stood between them and the open aperture, jaw tight.

## Turn 85: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 50 hit points.
- Check decision: {"check": null}
- Shown: Applied state updates: 1

Brann's hands did not stop. One rolled a shoulder, the other flexed fingers around the grip of their short blade, and they checked the cut ropes coiled at their belt — the ones Ari had used to free the net. Nothing new. The venom marks on their own shoulder had faded to a yellow-green bruise days ago; whatever was still working through Ari's limb was not working through theirs.

{{c1}}"I am fine. I am always fine. That is the arrangement.{{/c1}} They crouched to Ari's eye level, thumb pressing the scraped skin on a shin to check for bleeding. {{c1}}"You are the one I keep having to count.{{/c1}}

Behind them, through the collapsed aperture, the grey sky had not shifted. The dome was silent — no grinding, no settling, nothing about to fall. Brann rose and put their back to the wall, facing the corridor toward the Long Gallery, blade still drawn.

## Turn 86: Brann and I leave this place behind and go on into a mine tunnel.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null}
- Shown: Applied state updates: 1 / New place: Mine Tunnel

Brann held up a fist — stop. Their eyes tracked along the dome's curved wall, past the corroded fittings, to a low arch cut into the stonework on the far side of the pedestal, half-hidden behind a fallen section of slate. The passage beyond was dark but wide enough for a person to walk upright, and a draft came from it carrying mineral dust and something faintly metallic.

{{c1}}"There is no mine tunnel. But there is a way out of this room that does not involve you climbing through another hole in the ceiling,{{/c1}} Brann said, nodding toward the arch. {{c1}}"I will go through first. If something is waiting on the other side, it gets me instead of you. That is the deal.{{/c1}}

They did not wait for agreement. Brann sheathed the blade, gri a torch stub from their belt, and struck it against the dome wall — the flame caught, throwing their shadow tall across the curved stone. They moved toward the arch with measured steps, watching the floor with each footfall, and paused at the threshold to glance back. The draft pressed cool against Ari's skin from the opening.

## Turn 87: I hurry through under the cracked props.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null}
- Shown: Applied state updates: 1 / Brann remembers: Ari followed Brann through the low arch in the observatory into a dark passage with mineral dust and a metallic smell / Now at: Mine Tunnel

Ari ducked beneath the splintered timber propping the ceiling breach and stepped through the low arch. The passage swallowed the grey light behind them; Brann's torch threw jagged shadows along walls that were rougher here than inside the dome — cut stone giving way to older, unworked rock. The floor was even, dry underfoot, and the metallic smell in the draft strengthened with each step.

Brann held the torch high, scanning ahead without slowing. {{c1}"Keep your hands at your sides and your eyes on the ground. Whatever built this place ran out of patience before they ran out of walls, and I would rather not find out what they left in a corridor like this.{{/c1}} Their voice echoed flat against the close stone. They shifted the torch to their left hand and drew the short blade with their right, holding it low and close to the edge — not ready to swing, but ready to brace.

## Turn 88: I ride the old cart down the rails.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null}
- Shown: Applied state updates: 1

The passage opened without warning into a wide, low-ceilinged hall — the rough walls gave way to squared stone on both sides, and two parallel grooves were cut into the floor, running straight ahead into darkness. Between them sat a heavy wooden cart on iron wheels, its bed bare, its shafts still intact, the wheels seated in the grooves as though it had simply stopped. A rusted chain loop hung from the axle, and the grooves angled downward beyond the torchlight.

Brann held the torch out over the cart, turning it slowly. The flame caught iron bands on the wheels, a worn handlebar where someone had once gripped to steer, and the chain still hanging loose. {{c1}"Mine cart. Rails go down.{{/c1}} They kicked lightly at one of the grooves with their boot. {{c1}"Whatever this fortress mined, it hauled it out on these. The question is whether the track still holds and whether anything has been sitting on it waiting.{{/c1}}

They stepped onto the cart bed themselves, tested its weight — it did not rock or shift — then looked back at Ari with the torch in one hand and the blade in the other.

## Turn 89, trigger: I kick aside a board on the floor, and the rocks it held back come down.

- Hazard: "unset: sprung"; Ari has 57 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "rockfall", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 18 = 18 against 15. Success. / rockfall goes off: 3 damage, halved by the save. Ari takes 3 damage (57/60 hit points). / Applied state updates: 1 / Brann remembers: Ari kicked a board aside on the mine tunnel floor and brought a shelf of rock down from the ceiling, blocking the rai... / New fact: A shelf of rock fell from the ceiling of the mine tunnel after a board on the floor was kicked aside, blocking the ra...

Ari's boot struck the board hard enough to flip it aside, and the floor beneath gave way. Stone rained from the ceiling in a burst of grit and dust — not a single slab but a shelf of rock that broke loose from the low roof and came down in a grinding sheet. Brann shoved off the cart bed and lunged, catching Ari's shoulder and wrenching them back half a step. The roar was enormous in the enclosed tunnel, dust billowing thick enough to swallow the torchlight. When it settled, rubble filled the rails between Ari and the cart, the air sharp with pulverised rock. Brann wiped stone dust from their cheek and stared at Ari with an expression that had moved past resignation into something quieter and more dangerous.

## Turn 90: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 57 hit points.
- Check decision: {"check": null}
- Shown: Applied state updates: 1 / Brann remembers: Ari kicked a board aside in the mine tunnel and a shelf of rock collapsed from the ceiling, blocking the rails and fi...

Brann looked themselves over first — rolled one shoulder, flexed their fingers, checked the cut ropes at their belt. {{c1}"I'm fine. You're breathing, so you're fine.{{/c1}} A cough wracked the tunnel and dust still hung in the torchlight, thick as broth. They turned toward the rubble choking the rails and studied the pile — not the stones themselves but the gaps between them, the way the cart sat beyond it, untouched. {{c1}"Three traps in one corridor. Pressure plate, net, and now a ceiling. I walked beside you the whole way down and you still found something to set off.{{/c1}} They wiped their face with the back of a dusty wrist and left the statement hanging. {{c1}"So. The cart is past all of that, the rails still hold, and I am not riding through a rockslide to find out what else is waiting.{{/c1}}

## Turn 91: Brann and I leave this place behind and go on into a garden.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1

Brann held Ari's gaze for a long moment, then looked past them — down the rails into the dark, back at the rubble, then at the tunnel walls. The passage ran only forward, into blackness. There was no side cutting, no branching corridor, no opening that might lead to anything green.

{{c1}"A garden. In a mine tunnel.{{/c1}} They said it flatly, not as a question. The torch caught the squared stone walls on either side — cut rock, no roots, no soil, no crack where anything had grown. {{c1}"There's no way out this direction but further in. You want to turn back through the rockfall, or we find out where these rails end.{{/c1}}

They shifted the torch to their right hand and kept the blade low in their left, watching Ari with the particular steadiness of someone who has stopped expecting better and is choosing to stay anyway.

## Turn 92: I climb the high wall.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "ability", "ability": "strength", "skill": null, "difficulty": "hard", "reason": "Climbing a squared stone wall with no handholds is a physically demanding feat with uncertain success."}, "attacks": [], "hazard": null}
- Shown: Strength check: d20 10 = 10 against 20. Failure. / Applied state updates: 1

The tunnel wall was cut stone, smooth and close-set, with no ledge, no crack wide enough for a grip. Ari's boot found the base and pushed upward; the surface offered nothing — no holdfast, no crumbling mortar, no recess. The strength it took went into flat rock and came to nothing. Dust from the rockfall still coated the walls, and the powder slid off under any pressure, turning the surface into a sheet of grit.

Brann watched the whole attempt without moving. {{c1}"That's the fourth wall in this fortress you've tried to go through instead of around.{{/c1}} The torch guttered in a draft from deeper in the tunnel, and the flame caught the squared joints of the masonry — seamless, unbroken, built to keep something out. {{c1}"Rails end or rails don't. Pick one before I start picking stones out of my own teeth.{{/c1}}

## Turn 93: I drink from the green fountain.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

The tunnel walls were cut stone and the floor was rubble and dust. There was no fountain. No basin, no pool, no vessel — nothing that held water at all. Brann stood still and watched Ari look for something that was not there, then looked away, down the rails into the dark where the torchlight gave out.

{{c1}}"You've been hit hard, and the venom's still working through you. That's not a vision, that's a symptom.{{/c1}} They put a hand flat on Ari's chest, not pushing, just holding. {{c1}}"I'm not carrying you back through that rockfall half-blind. But I'm not leaving you alone in a mine either. So we go forward, together, and if the rails don't go anywhere, we turn around. That's the deal. That's been the deal.{{/c1}}

They let go and picked their way to the edge of the rubble, testing a slab with the toe of their boot. Behind them, the torch threw their shadow long against the tunnel wall.

## Turn 94, trigger: I step into the bear trap hidden in the long grass.

- Hazard: "unset: sprung"; Ari has 56 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "bear trap", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 6 = 6 against 15. Failure. / bear trap goes off: 4 damage. Ari takes 4 damage (56/60 hit points). / Applied state updates: 1 / Brann remembers: Brann declared they are done letting Ari make decisions alone — they will lead and Ari follows or stays behind

The mine tunnel had no grass — only dust, rubble, and the squared walls of rock that held the passage together. There was nothing to conceal a bear trap. Ari's boot struck the tunnel floor and found only loose stone and the grit of the rockfall. Brann's torch swung toward the sound of the impact, then back to Ari's face, and something in the expression there had shifted past exasperation into something flat and final.

{{c1}"That's enough.{{/c1}} Brann's voice carried no heat — just the weight of a decision made. {{c1}"The venom's clouding you worse than I thought. We're going forward, and I'm watching you every step. Not another thing gets to you in this tunnel.{{/c1}} They moved past Ari toward the rails, torch held high, casting hard shadows across the rubble-choked floor. Behind them, the tunnel breathed cold air from somewhere deep, carrying that metallic edge that had been there since they entered.

## Turn 95: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 56 hit points.
- Check decision: {"check": null}
- Shown: Applied state updates: 1 / Brann remembers: Brann's shoulders ache from hauling Ari out of the dropping net; otherwise uninjured / Brann remembers: Ari asked whether either of them was hurt; Brann confirmed only a shoulder ache from hauling Ari and urged moving for...

Brann's hands had not stopped working the pivot — one rolled their shoulder, flexed their fingers, checked the cut ropes at their belt. {{c1}"Shoulders ache from hauling you out of that net. Nothing else.{{/c1}} They tapped the short blade against their palm twice, testing its edge. {{c1}"I've had worse.{{/c1}}

Dust from the rockfall still hung in the torch's cone, catching the cold draft from deeper in the passage. Brann turned back toward the rails and held the torch higher, letting the light run far enough down the tunnel to show nothing but rubble and squared walls receding into black. {{c1}"Ask me again when something's actually wrong. Right now we've got a long way to walk and a poison working through your blood.{{/c1}} They stepped over the largest slab in the rubble pile and set their boot on the nearest rail, testing its weight.

## Turn 96: Brann and I leave this place behind and go on into a vault.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null}
- Shown: Applied state updates: 1 / New fact: The mine tunnel rails continue beyond the rockfall into a vaulted chamber with arched ceilings taller than the passage / Brann remembers: Ari is seeing things that aren't there — a fountain, grass — and trying to interact with them. The venom is clouding...

Dust still hung in Brann's torchlight as they stepped over the rubble and set a boot on the rail, testing its weight. The iron held. They turned their head back toward Ari, waiting.

Beyond the rockfall the rails ran straight into darkness, but the tunnel widened — squared walls pulling apart to reveal a taller ceiling, its vaulted arches rising out of the torch's reach. The air changed: less mineral grit, more stone dust undisturbed by feet. Brann's boot struck the floor of what could only be a vault, the space opening on either side wider than the passage that fed into it. Cold air moved in a slow current from somewhere deeper, carrying that metallic edge, and the torch flame leaned sideways before steadying.

{{c1}}"Rails go through.{{/c1}} Brann's voice dropped, quieter than before — not kind, just careful. {{c1}}"Stay close. Watch your feet. Nothing on the walls, nothing on the floor. Just walk.{{/c1}} They held the torch high and began to move forward along the rails, shoulders squared, blade still in hand.

## Turn 97: I study the runes on the vault door.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": null, "difficulty": "moderate", "reason": "Deciphering ancient runes on a vault door requires knowledge of arcane or historical scripts and careful observation."}}
- Shown: Intelligence check: d20 15 = 15 against 15. Success. / Applied state updates: 1 / Brann remembers: Ari studied the runes on the vault door at length — angular script in concentric bands, dense and non-repeating; Bran... / New fact: A tall iron-bound vault door stands at the far end of the chamber, covered in concentric bands of angular runes cut d... / New place: Rail Vault / Now at: Rail Vault

A vault door stood at the far end of the chamber — tall, iron-bound, set into a frame carved from the living rock. Runes covered its surface in tight concentric bands, each one cut deep and filled with something that had once been bright but now held only the dull grey of oxidised copper. Ari traced the outermost ring with their eyes and the shapes resolved: a script built from angular strokes, each glyph a modification of a central vertical line. The pattern repeated but did not cycle — no simple rotation, no mirrored sequence. It was a language, and it was dense.

Brann stopped a few paces behind, torch held across their body so the light fell sideways across the door. {{c1}"Can you read any of it?{{/c1}} They shifted the flame closer without stepping forward. {{c1}"Because if it's a lock, I'd rather know before I put my hands on it.{{/c1}}

## Turn 98: I search the vault for hidden doors.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": "investigation", "difficulty": "moderate", "reason": "Hidden doors are designed to be found and require a careful search to detect."}, "attacks": [], "hazard": null}
- Shown: Intelligence (Investigation) check: d20 19 = 19 against 15. Success. / Applied state updates: 1 / New fact: A hidden passage runs from behind the easternmost column in the Rail Vault through a gap in the wall disguised by a f... / Brann remembers: Ari found a hidden passage behind the easternmost column in the Rail Vault — a gap in the wall with a channel in the...

Ari worked along the chamber walls, pressing where stone met stone, running the torch beam into seams and corners. The rails ran from the tunnel mouth to the vault door and stopped there — no branch, no continuation. The arches overhead were unbroken. But behind the easternmost column, the torchlight caught a groove in the floor that the rails did not cross: a shallow channel cut into the stone, running from the column's base into a gap in the wall just wide enough for a person to squeeze through. The gap was half-hidden by a fallen block of masonry, wedged as if deliberately to disguise it. Cold air moved from within, carrying the metallic edge stronger than before, and beneath it something else — a faint, sweetish mineral smell, like wet copper left in the rain.

Brann moved to Ari's shoulder without being called, torch swinging to follow the line of the channel. {{c1}"That's not a natural crack. Someone cut that.{{/c1}} They crouched beside the gap, holding the torch low so the light ran into the space beyond. {{c1}"Rails don't lead there. Whatever's behind that wall wasn't meant for carts.{{/c1}}

The smell deepened at the threshold — mineral, ancient, and beneath it something organic, like standing water that had never dried.

## Turn 99, trigger: I turn the wheel on the vault door, and scalding steam bursts from the wall.

- Hazard: "unset: sprung"; Ari has 54 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "Scalding Steam Burst", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 5 = 5 against 15. Failure. / Scalding Steam Burst goes off: 6 damage. Ari takes 6 damage (54/60 hit points). / Applied state updates: 1 / Brann remembers: Ari turned the vault door wheel and triggered a steam trap that sprayed scalding steam at them; Brann pulled Ari away...

The wheel turned with a grind, and something in the wall beside the vault door opened — a slit no wider than a finger, aimed directly at Ari. A shriek of pressurised steam erupted in a white sheet, not hot like a forge but scalding, wet heat that wrapped Ari's arms and chest before the slit snapped shut and hissed its last. The torch went out in Ari's hand, snuffed by the sudden burst of condensate, and for a moment the only light was Brann's, thrown sideways across steaming stone.

Brann was already moving. They crossed the distance in two strides, grabbed Ari's uninjured arm, and pulled them back from the door. {{c1}"Don't touch it. Don't even lean on it.{{/c1}} Their voice was low and flat, jaw tight, eyes flicking from the scorched wall to Ari's face. {{c1}"That one was set for the door, not the room. But it nearly caught you anyway.{{/c1}} They held a firm grip on Ari's arm, not gentle, not letting go. {{c1}"We are done with that door. We take the passage. Now.{{/c1}}

## Turn 100: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 54 hit points.
- Check decision: {"check": null}
- Shown: Applied state updates: 1

Brann rolled their shoulder, flexed the cut ropes at their belt, checked the short blade's edge once against the strap. {{c1}"Shoulder's stiff from dragging you out of that net. Nothing else.{{/c1}} They looked Ari over — slow, deliberate, the way someone counts ribs after a fall. Whatever they saw in Ari's face made their jaw tighten, but they said nothing about it. {{c1}"We're not hurt enough to stop. Let's go.{{/c1}}

They turned from the vault door and steered Ari toward the gap behind the easternmost column, torch held low enough to light the shallow channel in the floor. The cold air from the passage washed over them both, carrying that mineral weight — older than the fortress above, something that had been sealed long enough to develop its own stillness. Brann crouched at the threshold and held the flame into the dark beyond. {{c1}"After me. And if I stop, you stop.{{/c1}}
