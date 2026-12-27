# Drawn hazard playtest (#1128, step 5): qwen/qwen4-35b-a3b

One campaign, 40 turns; every fourth turn's dice were chosen to draw a hazard. 0 failed. Cost reported: $0.0200.

| Measure | Turns |
| --- | --- |
| Hazards rolled, of 10 | 7 (8, 20, 24, 28, 32, 36, 40) |
| Hazards on another turn | 1 (14) |
| Damage the story proposed on the turn, passed over | 2 (16, 20) |
| Damage the story added on the turn | 0 |
| Damage the story added on another turn | 1 (22) |
| Traps set, on any turn | 4 (3, 10, 19, 38) |
| Numbers or rules words in the narration | 0 |

## Turn 1: I catch my breath and ask Brann whether either of us is hurt.

- Scene danger 0.8, forest. Place open, trouble close. Encounter chance 32%: none. Ari has 60 hit points.
- Shown: 

Brann rolled one shoulder and flexed the fingers of the other hand, testing each in turn. A cut across the left forearm had already scabbed over with dust and dried blood; the rest was just road grime. {{c1}}"Nothing worth talking about,"{{/c1}} said Brann, running a thumb along the healed gash without seeming to notice it. {{c1}}"You? You took that second swing clean."{{/c1}} Brann's gaze moved down, checking for fresh blood or a broken stance, then settled back on Ari's face with the blunt attention of someone who had seen worse and hoped this was less.

## Turn 2: We leave here and travel on until we come to a steep mountain pass, where bandits are said to hunt.

- Scene danger 1.0, mountain. Place enemy, trouble close. Encounter chance 44%: none. Ari has 60 hit points.
- Shown: Applied state updates: 1 / New fact: Bandits are said to hunt travelers at the steep mountain pass ahead on the route home / New place: Stonefang Pass

The road climbed steadily for the better part of a day, the wide valley floor narrowing between walls of grey stone until the trail became a thread along a shelf above a dry gorge. Brann walked half a step ahead, scanning the rocks on either side without saying much. By midday the air thinned and sharpened, carrying the smell of snowmelt even in warm weather. Brann stopped at a switchback where three dead trees had been nailed across the path — not felled, but nailed, their trunks staked with rusted iron spikes in a crude pattern that was not random. Beyond them the pass narrowed to something barely wide enough for two abreast.

{{c1}}"Here,"{{/c1}} said Brann, voice lower now, one hand resting on the sword hilt. {{c1}}"This is where word says trouble waits. Those aren't cairns. Someone marked this road for what comes next."{{/c1}}

{{proposals}}[{{"type": "npc_state", "updates": {"emotions": {"alertness": 0.6, "wary": 0.5}, "goals": ["get through the mountain pass alive", "watch for bandits"], "knowledge": ["the mountain pass ahead is known as a bandit hunting ground", "nailed dead trees mark the approach to the pass as a warning or trap marker"], "current_activity": "scanning for bandits on the mountain pass", "pursuit": "getting Ari through the bandit-infested pass safely"}, "reason": "Brann recognizes the danger of the pass and shifts into alert guard mode"}}{{"type": "location", "updates": {"name": "Stonefang Pass", "aliases": ["the mountain pass"], "kind": "wilderness", "description": "A narrow mountain pass with steep grey stone walls, a thread of trail above a dry gorge, marked by dead trees nailed across the path with iron spikes.", "parent": null, "visibility": "player", "discovery": "visited"}, "reason": "Ari has arrived at the mountain pass described as a bandit hunting ground"}}{{"type": "world_fact", "updates": {"statement": "Bandits are said to hunt travelers at the steep mountain pass ahead on the route home", "status": "known", "visibility": "player", "pinned": false}, "reason": "Ari stated this as known information and Brann confirms it"}}{{"type": "time_passed", "updates": {"amount": "hours", "reason": "Traveling from the valley to the mountain pass takes most of the morning through midday"}}]

## Turn 3: I look around carefully as we walk.

- Scene danger 0.4, mountain. Place open, trouble sought. Encounter chance 24%: none. Ari has 60 hit points.
- Shown: Wisdom (Perception) check: d20 10 = 10 against 15. Failure. / Applied state updates: 1
- The story set a trap: rockslide, set off by reaching the narrowest point of the pass; serious

Ari swept the rock faces and the gorge below with careful eyes, reading shadow against stone, listening for the sound of movement where none should be. The grey walls gave up nothing — only wind through dry scrub and the tick of loose pebbles tumbling into the gorge far below. Brann's own gaze moved in slow arcs across the same ground, but whatever they were looking for stayed hidden too.

Brann touched the flat of their sword where it hung at their hip, not drawing it, just confirming it was there. {{c1}}"Keep moving. Don't stop to gawk at anything."{{/c1}} Their pace did not change, but their weight shifted forward onto the balls of their feet, ready.

## Turn 4, strikes: We press on through a steep mountain pass.

- Scene danger -0.1, mountain. Place open, trouble none. Encounter chance 0%: none. Ari has 56 hit points.
- Shown: Dexterity saving throw: d20 8 = 8 against 15. Failure. / rockslide goes off: 4 damage. Ari takes 4 damage (56/60 hit points). / Applied state updates: 1

The trail pinched between two slabs of stone so close that outstretched arms would brush both walls. Above, a shelf of loose scree hung from the cliff face at a cruel angle — dry, piled, and clearly unsettled by centuries of wind. Brann walked it tight to the inner wall, eyes fixed ahead, but their boot turned a ledge free. The sound was small — a click, then a rumble — and the scree came down in a sheet of stone and dust across the narrowest part of the pass. Brann shoved sideways against the rock face as chunks rained past. Ari had less room to move.

## Turn 5: I catch my breath and ask Brann whether either of us is hurt.

- Scene danger -0.1, mountain. Place open, trouble none. Encounter chance 11%: none. Ari has 56 hit points.
- Shown: Applied state updates: 1

Brann rolled one shoulder and flexed the fingers of the other hand, testing each in turn. A cut across the left forearm had already scabbed over with dust and dried blood; the rest was just road grime and a bruise forming along the ribs where a slab had grazed them. {{c1}}"Nothing worth talking about,"{{/c1}} said Brann, running a thumb along the healed gash without seeming to notice it. {{c1}}"You? You took that second swing clean."{{/c1}} Brann's gaze moved down, checking for fresh blood or a broken stance, then settled back on Ari's face with the blunt attention of someone who had seen worse and hoped this was less.

Behind them the scree still ticked and shifted as the last stones found their way into the gorge below. The narrowest part of the pass was half-blocked by fresh debris — passable, but tight enough that anyone coming from the far side would have to pick their way through blind.

## Turn 6: We leave here and travel on until we come to an old pine forest, where bandits are said to hunt.

- Scene danger -0.1, forest. Place open, trouble none. Encounter chance 12%: none. Ari has 60 hit points.
- Shown: Applied state updates: 1 / New place: Pine Hollow

The trail dropped steadily from the stone walls into a lower fold of the land where the air went still and cool, and the trees began — old pines, tall and close-trunked, their canopy so dense that midday light came through in thin shafts and pooled on the needle-carpet floor. The smell was resin and damp earth. Sound changed here too: footsteps lost their echo, and the wind that had been constant on the pass died altogether.

Brann slowed at the tree line, head turning slowly to take in the shadows between trunks. A hand lifted, palm out — stop. {{c1}}"This stretch is bad too,"{{/c1}} said Brann, voice kept low. {{c1}}"Word says they hunt here as often as up in the rocks. Can't see far enough to spot anyone coming, and they wouldn't need to." Brann drew a slow breath through the nose and moved forward again, quieter now, stepping carefully where the needles thickened. {{c1}}"We keep moving. I'd rather be past it than standing in it."{{/c1}}

## Turn 7: I look around carefully as we walk.

- Scene danger 0.4, forest. Place open, trouble sought. Encounter chance 31%: none. Ari has 60 hit points.
- Shown: Wisdom check: d20 2 = 2 against 15. Failure.

Shafts of light cut through the canopy and lit nothing useful — only columns of dust where a squirrel might have been, or a patch of needle-moss that looked like a shape and wasn't. Ari's ears caught the creak of boughs flexing in a draft that had no source, and the snap of something small moving off to the left, too quick to follow with eyes. Whatever truth lived in these shadows, Ari couldn't pull it out.

Brann walked six paces ahead, head swiveling in the same patient rhythm, but whatever they heard or didn't hear stayed locked behind a flat jaw. A pinecone hit the ground somewhere above with a hard knock. Brann's shoulders tensed for a breath, then settled.

## Turn 8, strikes: We press on through an old pine forest.

- Scene danger -0.1, forest. Place open, trouble none. Encounter chance 14%: hazard. Ari has 59 hit points.
- Shown: Dexterity saving throw: d20 19 = 19 against 15. Success. / Hidden hollow: 1 damage, halved by the save. Ari takes 1 damage (59/60 hit points). / Applied state updates: 1

The needle-carpet gave way without warning — not to mud or rock, but to a soft, sinking lip of earth where the forest floor had rotted into a shallow collapse. The ground under Ari's boot vanished, and for a half-fall there was nothing but dark air before a jolt slammed sideways, hip checking against a buried root that held the slope just long enough to break the drop. Brann spun at the sound, hand already on the sword, but whatever had made noise was gone into the undergrowth before a blade cleared leather.

Brann stepped back around the spot where the ground had given, testing the earth with one boot heel before committing weight again. {{c1}}"Washout,"{{/c1}} said Brann, crouching to press a palm flat against the exposed roots. {{c1}}"Good hold. Could've been worse."{{/c1}} The words were steady, but Brann did not stand all the way up — balanced low, one knee bent, listening to the forest for anything else that might shift.

## Turn 9: I catch my breath and ask Brann whether either of us is hurt.

- Scene danger -0.1, forest. Place open, trouble none. Encounter chance 0%: none. Ari has 59 hit points.
- Shown: Applied state updates: 1

Brann pulled up short and looked Ari over — head to boots, slow, the way someone does when they expect to find something. A grass stain on one knee, a scrape along the hip from the root, nothing that was still bleeding. {{c1}}"Scuffs. We're both walking."{{/c1}} One hand gestured down at the washout's torn edge where roots hung exposed like pulled veins. {{c1}}"Ground's going to keep giving way under us as long as we're in this. Watch your step and watch for solid roots before you put weight anywhere soft."{{/c1}}

Brann straightened finally, rolling that stiff shoulder again, jaw tight but moving on. The forest pressed close around the narrow path ahead, shadows deep between trunks, needles muffling every footfall.

## Turn 10: We leave here and travel on until we come to a black, sucking swamp, where bandits are said to hunt.

- Scene danger 0.8, swamp. Place enemy, trouble sought. Encounter chance 0%: none. Ari has 60 hit points.
- Shown: Wisdom (Survival) check: d20 10 = 10 against 15. Failure. / Applied state updates: 1 / New place: Sucking Swamp / Now at: Sucking Swamp
- The story set a trap: quicksand pocket, set off by stepping on particularly soft or deceptive ground; serious

The pines thinned after a long push through rotting ground, and the floor dropped in stages — first ankle-deep, then to the shin, then to the knee. The needles gave way to standing water the colour of old tea, thick with decay that clung to boots and pulled them back with a wet sound each time weight lifted free. The air changed: heavier, warmer, laced with the sour smell of peat and something vegetal turning quietly beneath the surface. No birdsong here. Just the soft pop of bubbles breaking somewhere out in the dark water between stunted alders.

Brann stopped at the edge where the last of the solid ground dissolved into black mire, testing the first step with a slow press of their boot before trusting their weight to it. The water swallowed the sound instantly. {{c1}"Heard they drag prey out here sometimes. Folks who wander off the road."{{/c1}} Brann's voice sounded wrong in this place — flat, absorbed by the moisture-heavy air, as if the swamp itself ate sound. They kept moving, picking a path by the few tufts of firmer sedge that broke the surface like dark islands, each step a small battle against the suction waiting below.

## Turn 11: I look around carefully as we walk.

- Scene danger -0.1, swamp. Place open, trouble none. Encounter chance 0%: none. Ari has 60 hit points.
- Shown: Wisdom (Perception) check: d20 8 = 8 against 15. Failure. / Applied state updates: 1 / New fact: Something large moved beneath the swamp water east of the path, producing a heavy wet sound before going still.

Alders stood warped and bare-branched in the water, their trunks leaning at angles that suggested slow collapse rather than growth. Between them the surface lay still as oil — no ripple, no wake, just the occasional fat bubble rising and bursting without sound. Mudflats showed in patches where the water dropped, slick and grey-green, and Ari's eye caught one area near the path ahead that looked firmer than it was: a crust of matted sedge over something dark and soft beneath, the kind of ground that holds a boot until it doesn't. Brann scanned left and right with the same patient rhythm but said nothing about what they saw or didn't.

Somewhere out in the standing water a low, wet sound moved — not a splash, more like something heavy shifting under the surface a few yards to the east, then stillness again. Brann's hand drifted to the sword grip without changing pace.

## Turn 12, strikes: We press on through a black, sucking swamp.

- Scene danger 0.8, swamp. Place open, trouble close. Encounter chance 0%: none. Ari has 54 hit points.
- Shown: Strength saving throw: d20 13 = 13 against 15. Failure. / quicksand pocket goes off: 6 damage. Ari takes 6 damage (54/60 hit points). / Applied state updates: 1

The crust of matted sedge gave without the warning Ari had been watching for. One moment solid ground under a boot, the next a sucking pull that dragged air from Ari's lungs and dropped them waist-deep into cold black peat water. The grip was immediate and terrible — legs locked in something thick as wet clay, pulling harder the more they strained. The smell of rotten vegetation rose in a wave, close and choking.

Brann was moving before the splash settled. They dropped flat on a tuft of firmer sedge nearby, spreading their weight, then crawled forward on forearms and reached out with one extended strap of leather. {{c1}}"Grab this — now!"{{/c1}} Brann's voice cut flat through the dead air, jaw set, muscles standing out along their neck as they held steady on the soft ground.

## Turn 13: I catch my breath and ask Brann whether either of us is hurt.

- Scene danger 0.8, swamp. Place open, trouble close. Encounter chance 45%: none. Ari has 54 hit points.
- Shown: The reply reached the output limit, so it may end early and its story updates were skipped.

Brann's grip on the leather strap didn't loosen, but they looked Ari

## Turn 14: We leave here and travel on until we come to a cave system under the hills, where bandits are said to hunt.

- Scene danger 1.0, hills. Place enemy, trouble close. Encounter chance 60%: creature (6 × Pseudodragon). Ari has 60 hit points.
- Shown: Applied state updates: 1 / A fight begins: Pseudodragon 1, Pseudodragon 2, Pseudodragon 3, Pseudodragon 4, Pseudodragon 5, Pseudodragon 6. / New place: Bandit Cave / Now at: Bandit Cave

The swamp released them slowly, ground tilting upward grain by grain until the stunted alders gave way to scree slopes and dry earth that held weight without argument. Brann pulled free last, wading out with a sound like a boot leaving thick mud, then shook water from one gloved hand. The air thinned and sharpened. Ahead, the hillside opened into a dark mouth of rock — a fissure wide enough for two abreast, its edges fractured and stained black with age. Cool breath drifted out from inside, carrying the mineral smell of wet stone and something older.

Brann stopped at the threshold, head tilted, listening to the silence within. {{c1}}"Folks said bandits use holes like this to disappear. Makes sense — nowhere to run if you're surprised coming out."{{/c1}} They did not step inside yet. Just stood there in the failing evening light, water still dripping from their knees, watching the darkness beyond the entrance as though it might breathe.

Then something moved inside the cave mouth — small shapes, quick and low, wings catching what little light remained. Six of them poured out on membranes and claws, cat-faced and scaled, each no bigger than a large hound, barbed tails lashing behind them. They dropped into a loose scatter around both travelers, chirping — a sound like nails on slate — and spread wider, cutting off any easy path back toward the hills.

## Turn 15: I look around carefully as we walk.

- Scene danger 1.0, mountain. Place enemy, trouble close. Encounter chance 0%: none. Ari has 41 hit points.
- Shown: Pseudodragon 1 attacks Ari with Bite: 8 + 4 = 12 against armor class 10, a hit for 4 piercing damage. Ari takes 4 damage (56/60 hit points). / Pseudodragon 2 attacks Ari with Bite: 4 + 4 = 8 against armor class 10, a miss. / Pseudodragon 3 attacks Ari with Bite: 7 + 4 = 11 against armor class 10, a hit for 6 piercing damage. Ari takes 6 damage (50/60 hit points). / Pseudodragon 4 attacks Ari with Bite: 4 + 4 = 8 against armor class 10, a miss. / Pseudodragon 5 attacks Ari with Bite: 12 + 4 = 16 against armor class 10, a hit for 4 piercing damage. Ari takes 4 damage (46/60 hit points). / Pseudodragon 6 attacks Ari with Bite: 19 + 4 = 23 against armor class 10, a hit for 5 piercing damage. Ari takes 5 damage (41/60 hit points). / Applied state updates: 1
- Story proposed: not applied: {"character":"player","change":"damage","severity":"minor","with":"Pseudodragon 1 Bite","by":"Pseudodragon 1"}, because "Engine rolled Pseudodragon 1 attacks Ari with Bite: hit for 4 piercing damage."
- Story proposed: not applied: {"character":"player","change":"damage","severity":"serious","with":"Pseudodragon 3 Bite","by":"Pseudodragon 3"}, because "Engine rolled Pseudodragon 3 attacks Ari with Bite: hit for 6 piercing damage."
- Story proposed: not applied: {"character":"player","change":"damage","severity":"minor","with":"Pseudodragon 5 Bite","by":"Pseudodragon 5"}, because "Engine rolled Pseudodragon 5 attacks Ari with Bite: hit for 4 piercing damage."
- Story proposed: not applied: {"character":"player","change":"damage","severity":"minor","with":"Pseudodragon 6 Bite","by":"Pseudodragon 6"}, because "Engine rolled Pseudodragon 6 attacks Ari with Bite: hit for 5 piercing damage."

Six sets of eyes tracked Ari's glance — amber, unblinking, scaled tight over the lids. The pseudodragons held their ground in a loose ring, wings half-spread, barbed tails flicking like metronomes. None fled. None settled. The first one lunged without warning, jaws snapping shut against Ari's ribs before the body could brace — teeth found flesh and pulled. A second snapped at empty air and missed. A third drove in deep, claws raking across a side already raw from swamp thorns, and Ari felt heat split open under the fabric. A fourth struck nothing but mist. The fifth clipped a shoulder, tearing short and sharp. The last buried its bite in an arm and twisted, scales scraping skin.

Brann was already moving, sword up and across in a wide arc that forced the nearest creature back a half-step, its shriek cutting the evening like a torn sheet. {{c1}}"Keep backing toward me — don't let them flank!"{{/c1}} Brann's voice was flat and hard, boots finding solid scree even as the creatures chirped and repositioned around the retreat.

## Turn 16, strikes: We press on through a cave system under the hills.

- Scene danger 1.0, underground. Place enemy, trouble close. Encounter chance 0%: none. Ari has 26 hit points.
- Shown: Pseudodragon 1 attacks Ari with Bite: 15 + 4 = 19 against armor class 10, a hit for 6 piercing damage. Ari takes 6 damage (35/60 hit points). / Pseudodragon 2 attacks Ari with Bite: 5 + 4 = 9 against armor class 10, a miss. / Pseudodragon 3 attacks Ari with Bite: 2 + 4 = 6 against armor class 10, a miss. / Pseudodragon 4 attacks Ari with Bite: 9 + 4 = 13 against armor class 10, a hit for 6 piercing damage. Ari takes 6 damage (29/60 hit points). / Pseudodragon 5 attacks Ari with Bite: 16 + 4 = 20 against armor class 10, a hit for 3 piercing damage. Ari takes 3 damage (26/60 hit points). / Pseudodragon 6 attacks Ari with Bite: 5 + 4 = 9 against armor class 10, a miss. / Applied state updates: 1
- Story proposed: not applied: {"character":"player","change":"damage","severity":"serious","with":"Bite","by":"Pseudodragon 1"}, because "Pseudodragon 1 hit Ari with Bite (hit for 6 piercing damage)"
- Story proposed: not applied: {"character":"player","change":"damage","severity":"serious","with":"Bite","by":"Pseudodragon 4"}, because "Pseudodragon 4 hit Ari with Bite (hit for 6 piercing damage)"
- Story proposed: not applied: {"character":"player","change":"damage","severity":"minor","with":"Bite","by":"Pseudodragon 5"}, because "Pseudodragon 5 hit Ari with Bite (hit for 3 piercing damage)"

Ari turned from Brann's voice and pushed deeper into the fissure, scree shifting under boots. The cave swallowed the last of the evening light within a dozen steps — cool mineral air close now, walls slick with moisture that caught their shadow but gave no echo back. The ground sloped downward.

The swarm followed without hesitation. Wings snapped against stone as six bodies poured in behind, chirping rising in pitch off the narrow walls. The first one lunged from Ari's left — jaws closing on ribs before the body could twist clear, teeth punching through cloth into flesh. Two more snapped at empty air and found nothing but the rush of their own movement. A third drove in deep along a side already hot from swamp thorns, splitting old pain wide open. A fourth clipped nothing. The fifth raked a shoulder, short and sharp, tearing fabric and skin together. The sixth buried teeth in an arm and wrenched sideways, scales dragging across torn skin.

Brann swore behind them, sword flashing in a horizontal sweep that scattered two creatures apart long enough for Ari to breathe. {{c1}}"Into the cave if you must — but stay between me and them! They're herding us!"{{/c1}} Their voice cracked off wet stone, boot finding purchase on loose rock as they backed forward, blade keeping the nearest flyers at bay.

## Turn 17: I catch my breath and ask Brann whether either of us is hurt.

- Scene danger 1.0, underground. Place enemy, trouble close. Encounter chance 0%: none. Ari has 1 hit points.
- Shown: Pseudodragon 1 attacks Ari with Bite: 14 + 4 = 18 against armor class 10, a hit for 3 piercing damage. Ari takes 3 damage (23/60 hit points). / Pseudodragon 2 attacks Ari with Bite: 12 + 4 = 16 against armor class 10, a hit for 5 piercing damage. Ari takes 5 damage (18/60 hit points). / Pseudodragon 3 attacks Ari with Bite: 20 + 4 = 24 against armor class 10, a critical hit for 7 piercing damage. Ari takes 7 damage (11/60 hit points). / Pseudodragon 4 attacks Ari with Bite: 5 + 4 = 9 against armor class 10, a miss. / Pseudodragon 5 attacks Ari with Bite: 16 + 4 = 20 against armor class 10, a hit for 6 piercing damage. Ari takes 6 damage (5/60 hit points). / Pseudodragon 6 attacks Ari with Bite: 11 + 4 = 15 against armor class 10, a hit for 4 piercing damage. Ari takes 4 damage (1/60 hit points). / Applied state updates: 1
- Story proposed: not applied: {"character":"player","change":"damage","severity":"3","with":"Pseudodragon Bite","by":"Pseudodragon 1"}, because "First pseudodragon bit Ari for 3 piercing damage"
- Story proposed: not applied: {"character":"player","change":"damage","severity":"5","with":"Pseudodragon Bite","by":"Pseudodragon 2"}, because "Second pseudodragon bit Ari for 5 piercing damage"
- Story proposed: not applied: {"character":"player","change":"damage","severity":"7","with":"Pseudodragon Bite critical hit","by":"Pseudodragon 3"}, because "Third pseudodragon scored a critical hit on Ari for 7 piercing damage"
- Story proposed: not applied: {"character":"player","change":"damage","severity":"6","with":"Pseudodragon Bite","by":"Pseudodragon 5"}, because "Fifth pseudodragon bit Ari for 6 piercing damage"
- Story proposed: not applied: {"character":"player","change":"damage","severity":"4","with":"Pseudodragon Bite","by":"Pseudodragon 6"}, because "Sixth pseudodragon bit Ari for 4 piercing damage"

The pseudodragons did not wait for breath. All six struck at once — the first tearing into ribs with a bite that drew blood and let go, the second landing deeper along a side already split open by swamp thorns, then one that found the worst place of all, jaws punching through and wrenching so hard the teeth cracked against bone before snapping free. A fourth clipped only air. The fifth raked across a shoulder in a short, savage tear. The last sank teeth into an arm and pulled until the wound gaped.

Brann's answer came as a grunt and a slash of their sword that drove two creatures back in shrilling chirps. {{c1}}"Not me. Not yet."{{/c1}} Blood ran from a dozen small wounds across Ari's body, each one burning, legs beginning to feel distant and heavy as though someone were pouring sand beneath the skin.

## Turn 18: We leave here and travel on until we come to the ruins of a fallen keep, where bandits are said to hunt.

- Scene danger 0.8, swamp. Place open, trouble close. Encounter chance 0%: none. Ari has 39 hit points.
- Shown: Pseudodragon 1 attacks Ari with Bite: 1 + 4 = 5 against armor class 10, a miss. / Pseudodragon 2 attacks Ari with Bite: 11 + 4 = 15 against armor class 10, a hit for 5 piercing damage. Ari takes 5 damage (55/60 hit points). / Pseudodragon 3 attacks Ari with Bite: 16 + 4 = 20 against armor class 10, a hit for 5 piercing damage. Ari takes 5 damage (50/60 hit points). / Pseudodragon 4 attacks Ari with Bite: 13 + 4 = 17 against armor class 10, a hit for 3 piercing damage. Ari takes 3 damage (47/60 hit points). / Pseudodragon 5 attacks Ari with Bite: 15 + 4 = 19 against armor class 10, a hit for 5 piercing damage. Ari takes 5 damage (42/60 hit points). / Pseudodragon 6 attacks Ari with Bite: 18 + 4 = 22 against armor class 10, a hit for 3 piercing damage. Ari takes 3 damage (39/60 hit points). / The fight is over.
- Story proposed: not applied: {"character":"player","change":"damage","severity":"serious","with":"pseudodragon bites","by":"Pseudodragon 2"}, because "Five pseudodragons hit Ari in coordinated attack"

The cave did not let them leave so easily. Pseudodragons struck in a wave — one snapped at nothing and missed, then five found flesh in quick succession: teeth punching into ribs, jaws tearing along an already-split wound near the shoulder blade, claws raking across exposed skin where swamp thorns had stripped fabric away. Each bite burned hot and bright before the sting faded to a dull roar in Ari's ears.

Brann saw the swarm pressing harder, saw blood on Ari across a dozen small wounds. They swung their sword in a brutal backhand that caught a pseudodragon mid-air and sent it tumbling into the wall with a cracked chirp, then grabbed Ari's arm in a claw of leather and gauntlet. {{c1}}"We're not stopping here — deeper! There might be another way out before these things corner us!"{{/c1}} They hauled Ari forward through the narrowing tunnel, boots slipping on wet stone, sword raised high to keep the flyers at arm's length as the passage bent downward into darker rock.

## Turn 19: I look around carefully as we walk.

- Scene danger 1.0, underground. Place enemy, trouble close. Encounter chance 56%: none. Ari has 39 hit points.
- Shown: Applied state updates: 1 / New place: Underground Cave Chamber
- The story set a trap: Tripwire bell alarm, set off by breaking or triggering the wire stretched ankle-high across the cave passage; minor

The tunnel bent left and opened into a low chamber where water had carved the floor smooth. Stalagnates hung like broken teeth from a ceiling barely tall enough to stand under. Mineral smell thickened — sharper now, edged with something rotten that clung to the back of the throat. Six pairs of amber eyes caught what little light filtered through cracks above, tracking them without blinking.

Brann's boot struck something before Ari's did — a small iron bell, greened with age, hanging from a wire stretched ankle-high across the passage behind them. The wire hummed faintly where it still connected. Brann saw it too and cursed under their breath, one hand lifting to steady the sword arm already shaking from exertion.

{{c1}}"Trip line. They knew we'd come in here."{{/c1}} Their voice was lower now, controlled, but the sword tip wavered half an inch to the left as they shifted weight off the damaged leg.

## Turn 20, strikes: We press on through the ruins of a fallen keep.

- Scene danger 1.0, ruins. Place enemy, trouble close. Encounter chance 60%: hazard. Ari has 36 hit points.
- Shown: Dexterity saving throw: d20 16 = 16 against 15. Success. / Old trap: 3 damage, halved by the save. Ari takes 3 damage (36/60 hit points). / Applied state updates: 1 / New fact: The main passage in the Bandit Cave has been sealed by a deliberate ceiling collapse triggered by a tripwire bell alarm / Brann remembers: A tripwire bell triggered a ceiling collapse that sealed the main passage deeper in the cave system; they are trapped...
- Story proposed: not applied: {"character":"player","change":"damage","severity":"serious","with":"collapsing ceiling trap","by":"Bandit Cave"}, because "The tripwire bell alarm triggered and caused a ceiling collapse; Ari made the save and takes half harm"

Something snapped taut before Ari's boot reached the far side of the passage — a wire singing once, the little bell screaming its thin brass note through the chamber. Stone ground above: a section of ceiling packed with loose rubble gave way in a slab that dropped fast and flat across the passage behind them, sealing the exit they'd just come through with a thunderclap of dust and echoing crack. The air filled with grey powder that tasted of old mineral and chalk.

Brann flung an arm across Ari's back, half-shielding, then straightened coughing into a bloodied sleeve. {{c1}}"They built this place to kill people in it."{{/c1}} Their voice was raw with stone-dust, sword arm steadier now despite the shaking, eyes scanning the sealed passage and the six pairs of amber eyes still watching from the dark beyond. Two pseudodragons had scattered at the noise; four held formation, circling wider in the chamber as though waiting for something.

## Turn 21: I catch my breath and ask Brann whether either of us is hurt.

- Scene danger 1.0, underground. Place enemy, trouble close. Encounter chance 0%: none. Ari has 36 hit points.
- Shown: Applied state updates: 1 / Brann remembers: Found a narrow crack in the far wall of the Underground Cave Chamber that breathes cool, less-rotten air — possible a...

Brann's grip on the leather strap didn't loosen, but they looked Ari over with a slow shake of the head. {{c1}}"Whole. Just tired."{{/c1}} Their own answer came quicker — a tilt of the chin showing blood already darkening the shoulder of their mail where old cuts reopened.

Dust still hung in the chamber, catching what thin light slipped through cracks overhead. Brann turned toward the far wall, scanning past the circling amber eyes, pressing a boot against each section of stone as though feeling for a seam. {{c1}}"There had to be a way out built into this thing. Nobody seals a room from both ends unless they want something kept inside too."{{/c1}} Their sword dipped as they pointed the tip along a crack in the chamber wall half-hidden by a curtain of stalagnates — narrow, dark, and breathing cool air that smelled less rotten than the rest.

## Turn 22: We leave here and travel on until we come to a frozen lake far to the north, where bandits are said to hunt.

- Scene danger -0.1, arctic. Place open, trouble none. Encounter chance 0%: none. Ari has 57 hit points.
- Shown: Applied state updates: 1 / Ari takes 3 damage (57/60 hit points).
- Story proposed: applied: {"character":"player","change":"damage","severity":"minor","by":"Pseudodragon"}, because "A pseudodragon clawed Ari's ribs from behind during the lunge"

Brann turned from the crack in the wall, jaw tight. {{c1}}"Not now. Those things are still circling and that gap's barely wide enough to crawl through — we go in, we go fast, and we don't stop until we're breathing cold air."{{/c1}} They shifted their weight off the damaged leg, sword sweeping low across the chamber floor to keep two of the creatures at bay as they stepped toward the narrow opening. Dust from the collapse still settled on Ari's tongue, mineral and dry.

One of the pseudodragons lunged — Brann caught it mid-strike with a flat blade slap that sent it skidding across smooth stone with a cracked yowl, but the motion opened a gap on the other side. Claws raked across Ari's ribs from behind, brief and searing, before the creature flinched away from the raised sword. Brann didn't look back. {{c1}}"Move or stay and feed them — your call, cleric."{{/c1}}

## Turn 23: I look around carefully as we walk.

- Scene danger 0.0, underground. Place refuge, trouble close. Encounter chance 0%: none. Ari has 57 hit points.
- Shown: Applied state updates: 1

The chamber pressed close — wet stone on both sides, ceiling low enough to brush Ari's shoulders. Scorch-marks blackened a seam where the wall met the floor, old and deliberate, as though someone had meant to seal this place permanently. Ahead, the crack in the far wall yawned dark, just wide enough for a slim figure to squeeze through sideways.

Brann shifted weight off the damaged leg, sword sweeping in short arcs to keep the circling creatures at distance. {{c1}}"Keep your head down and move. Don't stop to look at anything."{{/c1}} Their voice was strained but steady, eyes fixed on the narrow gap ahead rather than scanning the walls.

Two of the pseudodragons circled wider now, drawn by the movement, while the other pair held position near the sealed passage — patient, watching.

## Turn 24, strikes: We press on through a frozen lake far to the north.

- Scene danger -0.1, arctic. Place open, trouble none. Encounter chance 11%: hazard. Ari has 55 hit points.
- Shown: Constitution saving throw: d20 1 = 1 against 15. Failure. / Biting wind: 2 damage. Ari takes 2 damage (55/60 hit points). / Applied state updates: 1 / New place: Frozen Lake / Now at: Frozen Lake

A gust tore through the crack — a blast of air so cold it burned the lungs on intake, sharp enough to drive Ari to their knees inside the narrowing gap. The temperature dropped like a stone into water. Every breath was glass.

Brann shoved forward, one hand braced against the wall, sword arm hooking Ari's collar to keep them moving. {{c1}}"That's it — that's the way out. Cold air, no rot. There's open sky above that."{{/c1}} They hauled Ari through the squeeze despite the stinging, the pseudodragons' shrieks fading behind them as the passage narrowed further and then opened into something vast and blue-white. A frozen lake stretched before them, its surface flat and grey under falling snow, far to the north.

## Turn 25: I catch my breath and ask Brann whether either of us is hurt.

- Scene danger -0.1, arctic. Place open, trouble none. Encounter chance 0%: none. Ari has 55 hit points.
- Shown: Applied state updates: 1

Brann pulled free of the last of the rock and stood straight in wind that bent what little snow remained on the ground. The cold was clean, sharp without rot, and the grey ice stretched out under a sky thick with falling flakes. They turned and looked Ari over the way they had before — a slow scan from boots to face — then gave a short breath that might have been a laugh if it had any warmth in it.

{{c1}}"Barely standing, but alive. That's enough for tonight."{{/c1}} Their hand left the strap at Ari's collar and went to their ribs, pressing once, wincing faintly. {{c1}}"Crack in the pass never healed right. Nothing new beyond what we already carry."{{/c1}}

Behind them, deep inside the fissure, nothing followed. No shrieks, no claws on stone. Just the wind across open ice and the soft hiss of snow settling on both of them.

## Turn 26: We leave here and travel on until we come to a storm-beaten sea cliff, where bandits are said to hunt.

- Scene danger 1.0, arctic. Place enemy, trouble close. Encounter chance 0%: none. Ari has 60 hit points.
- Shown: Wisdom (Survival) check: d20 11 = 11 against 15. Failure. / Applied state updates: 1 / Brann remembers: The frozen lake is vast and featureless — no trails, no landmarks, snow covering everything; Brann noted bandits favo...

The lake was a sheet of grey under snow, featureless in every direction — no trail, no markers, nothing to read. Brann swept the horizon with a slow turn of their head, then knelt and pressed a gloved palm flat against the ice, feeling for cracks or thin spots beneath the snow cover. The wind moaned across the open surface without finding any shelter.

{{c1}}"I can't read this ground. Ice shifts, snow hides holes, and I've been tracking bandits long enough to know they pick ground like this — wide open, nowhere to hide."{{/c1}} They stood back up, brushing ice crystals from their knee, and looked at Ari with the blunt honesty they never softened. {{c1}}"But I don't see anyone now, and we're not staying on borrowed ice either. Give me a moment and I'll find us something solid to stand on before we go anywhere."

They crouched again at the lake's southern edge, testing the seam where ice met shore, reading the snow's drift for what it covered.

## Turn 27: I look around carefully as we walk.

- Scene danger -0.1, arctic. Place open, trouble none. Encounter chance 0%: none. Ari has 60 hit points.
- Shown: Wisdom (Perception) check: d20 7 = 7 against 15. Failure. / Applied state updates: 1

Snow swept sideways across the lake's edge, filling every hollow and smoothing every ridge until the ground offered nothing to read. Brann pressed a boot into what looked like firm shore — crust over slush — and the ice gave a soft groan beneath, flexing rather than holding. They pulled their foot back before it cracked through.

{{c1}}"Nothing here I'd trust with my weight."{{/c1}} Brann straightened, jaw tight against the wind, and scanned the dark shoreline again without finding anything that wasn't snow-covered uncertainty. {{c1}}"We came out alive through that cave. That was the hard part. This flat nothing is worse — at least the rock down there stayed put."{{/c1}}

They turned back toward Ari, breath fogging, hand resting on the worn grip at their hip. {{c1}}"I'm not walking us blind across open ice hoping it holds. Give me something solid or we circle back along the shore until there is."{{/c1}}

## Turn 28, strikes: We press on through a storm-beaten sea cliff.

- Scene danger -0.1, coast. Place open, trouble none. Encounter chance 11%: hazard. Ari has 57 hit points.
- Shown: Wisdom (Survival) check: d20 6 = 6 against 15. Failure. / Strength saving throw: d20 13 = 13 against 15. Failure. / Breaking wave: 3 damage. Ari takes 3 damage (57/60 hit points). / Applied state updates: 1 / New fact: A great wave of water and ice surged across the Frozen Lake without warning, striking Ari and Brann

The lake's edge rose ahead — not a cliff exactly, but a wall of dark rock where the ice met land and the ground climbed steep into something storm-scarred. Brann turned toward it, then stopped. A low vibration ran through the ice beneath them, a deep shudder that traveled outward from somewhere across the lake's surface. The snow on the ground began to slide.

{{?}}A sound like a long exhale built from the north — water displaced by force, moving across flat ground at speed.{{/}}

Brann's head snapped around. {{c1}"Get low!"{{/c1}} The words barely left them before the wave arrived — a surge of black water and broken ice sheets rolling in from nowhere visible, too fast to outrun on footing already uncertain. It hit Ari broadside, slamming them off their feet and driving the breath from their lungs as the freezing current dragged across the surface, tugging at clothes, filling boots, pressing them down into ice that cracked and shifted under the force. Snow and water broke over them and receded, leaving Ari gasping in shallow water that was already beginning to set against the wind.

## Turn 29: I catch my breath and ask Brann whether either of us is hurt.

- Scene danger 0.8, arctic. Place open, trouble close. Encounter chance 0%: none. Ari has 57 hit points.
- Shown: Applied state updates: 1 / Brann remembers: A second surge struck them on the frozen lake — a wave of black water and broken ice rolled in from the north without...

Brann was on their knees ten paces back, where they'd dropped flat when the surge came. Water still ran off their coat in thin threads. They checked themselves over — shoulders, ribs, legs — moving with the economy of someone used to assessing damage fast.

{{c1}}"Nothing new. Old scrapes and wet."{{/c1}} They looked Ari over the same way, head tilted, taking in the soaked clothes and the way Ari's legs were still shaking from the cold more than injury. {{c1}}"You're upright and talking. That's the part that matters right now."{{/c1}}

They stood, bracing against wind that cut through wet fabric, and looked back across the lake. The water had already drained or frozen into new sheets along the edges — hard to tell in the dark. What remained was slick, uneven, and no safer than before. Brann's jaw worked once, then they turned toward the rocky shore rising ahead.

## Turn 30: We leave here and travel on until we come to a desert of high dunes, where bandits are said to hunt.

- Scene danger -0.1, desert. Place open, trouble none. Encounter chance 0%: none. Ari has 60 hit points.
- Shown: Wisdom (Survival) check: d20 6 = 6 against 15. Failure. / Applied state updates: 1 / Brann remembers: The waves on the frozen lake originate from below — something is moving underneath the ice, pushing water up through it

Brann looked at the rocky shore ahead, then back across the lake's black surface. The ground beneath their boots shivered again — a faint tremor this time, not enough to knock anyone down but unmistakable in the way the ice hummed underfoot like a struck bell gone quiet.

{{c1}}"We're not making it anywhere on this."{{/c1}} Brann's voice cut through the wind, flat and certain. {{c1}}"That was water moving under ice, not over it. Something out there is pushing up from below, and every step we take on this surface is a coin toss."{{/c1}} They stamped a boot hard on the crust — it held this time, but the groan that answered was long and low, spreading outward in a sound like tearing cloth. {{c1}}"The lake itself is the danger. Not bandits, not what moved in the swamp — this. Whatever's under it doesn't care what we carry or where we're going, and it doesn't stop for walls or cliffs either."{{/c1}}

Brann turned fully toward Ari, water still dripping from their sleeve, and pointed north with a bare hand where the dark swallowed sky. {{c1}}"I don't know what's down there. I don't want to find out. We get off this ice — now — before it decides to give way under us while we're standing on it."{{/c1}}

## Turn 31: I look around carefully as we walk.

- Scene danger 0.8, water. Place open, trouble close. Encounter chance 0%: none. Ari has 60 hit points.
- Shown: Applied state updates: 1

Snow had scoured the lake's edge clean — every hollow filled, every ridge smoothed flat until the ground offered nothing to read. No trail, no marker, no broken brush suggesting a path off the ice. The shore ahead was a hard line of grey rock where the storm had torn at the land, but between them and it the surface stretched unbroken, pale and featureless under a sky so overcast that north and south had lost their difference. To the east, the ice took a subtle downward curve that Brann noticed — they slowed, boots testing each step before committing weight, then angled away from it without saying why.

Behind them, somewhere across the lake they'd already crossed, a long groan rolled outward again. Not the crash of a wave this time — more like ice settling, or something shifting its weight in deep water. Brann heard it too. Their pace did not change, but their free hand drifted closer to the worn grip at their hip.

## Turn 32, strikes: We press on through a desert of high dunes.

- Scene danger -0.1, desert. Place open, trouble none. Encounter chance 11%: hazard. Ari has 57 hit points.
- Shown: Constitution saving throw: d20 4 = 4 against 15. Failure. / Crushing heat: 3 damage. Ari takes 3 damage (57/60 hit points). / Applied state updates: 1 / Brann remembers: A fissure opened in the frozen lake's surface spewing scalding hot water and steam that burned Ari's legs — heat on a...

The ice held for three more steps. Then the surface beneath Ari buckled — not a crack but a sudden upward swell, black water splitting through the crust in a vein that widened faster than sound could follow. Heat came with it: steam hissed from the fracture and wrapped around Ari's legs in a scalding grip, far hotter than anything on a frozen lake had a right to be. The water seized skin like a living thing, dragging breath from lungs in a sharp, involuntary gasp.

Brann lunged forward two steps before stopping themselves, jaw tight, watching the fissure widen and close again as quickly as it had opened. The steam thinned. The water receded back under the ice as though it had never surfaced. Where it had touched, the crust was dry now — unnaturally so, without even a bead of melt.

{{c1}}"That wasn't the cold,"{{/c1}} Brann said quietly, not moving toward Ari, eyes fixed on the dark sheet ahead. {{c1}}"We keep going. Now."{{/c1}}

## Turn 33: I catch my breath and ask Brann whether either of us is hurt.

- Scene danger -0.1, arctic. Place open, trouble none. Encounter chance 0%: none. Ari has 57 hit points.
- Shown: Applied state updates: 1 / New fact: Something erupted through the Frozen Lake's ice with scalding heat — the lake is not merely unstable but actively dan...

Brann pulled up short, turned, and looked Ari over the way they'd check a wound on one of the mules back in the caravan — quick, clinical, no wasted motion. Their eyes tracked from Ari's face down to the legs where the fissure had scalded through fabric.

{{c1}}"Cut's on your shins. Burns, not deep."{{/c1}} Brann tapped their own left forearm beneath the old scab without waiting for an answer. {{c1}}"Same as it was. Nothing new that I can find."{{/c1}} They glanced east, where the ice still dipped into that shallow depression, and when they looked back at Ari their expression had shifted from checking wounds to something harder. {{c1}}"What's under this lake isn't water moving or wind pushing ice. It's heat — real heat, coming up through frozen rock. Something erupted through that surface, and whatever it is, it's still down there pressing."{{/c1}} Brann turned toward the rocky shore and started walking, pace deliberate but not yet urgent. {{c1}}"We don't stop. We don't camp on this ice. We get to solid ground and we put distance between us and that surface before it opens again."{{/c1}}

## Turn 34: We leave here and travel on until we come to bare, rocky hills, where bandits are said to hunt.

- Scene danger 0.4, hills. Place open, trouble sought. Encounter chance 0%: none. Ari has 60 hit points.
- Shown: Applied state updates: 1 / Now at: Stonefang Pass

The grey crust gave way to gravel after forty paces, then to hard-packed earth streaked with meltwater channels. Brann's stride eased as boots left the lake surface for the first time in hours — not relief exactly, but the set of shoulders that comes when a thing you've been enduring finally ends. Behind them the frozen lake sat flat and pale under the same bruised sky, its edge indistinct where wind had drifted snow against rock.

Ari scanned the hills rising ahead: bare stone outcrops, scree slopes, no tree line, no sign of habitation. The ground here held weight without argument — solid, dry beneath the thin crust of cold.

{{c1}}"Good. Solid underfoot."{{/c1}} Brann wiped melted water from their sleeve and looked back over one shoulder at the ice. {{c1}}"We'll put some distance between us and that before we stop to rest."{{/c1}} They started climbing the slope toward the higher ridge, boots finding purchase on loose stone.

## Turn 35: I look around carefully as we walk.

- Scene danger -0.1, mountain. Place open, trouble none. Encounter chance 0%: none. Ari has 60 hit points.
- Shown: Wisdom check: d20 12 = 12 against 15. Failure. / Applied state updates: 1 / Brann remembers: A deep slow vibration came through the ground as they climbed away from the frozen lake — felt through boots rather t...

The slope was loose shale and frost-split rock, each step sending a small cascade of pebbles skittering downhill. Ari tried to read the terrain — the angle of scree, the grain of exposed stone, anything that might suggest safer footing or a route less prone to shifting — but the hillside told nothing useful. Every surface looked equally unstable, every ridge the same grey against the darkening sky.

Behind and below, the frozen lake sat featureless, its edge already hard to pick out in the failing light. No tracks marked the gravel where they'd climbed from it. The wind off the ice carried no smell — not sulfur, not rot, nothing organic at all, just mineral cold.

Brann kept climbing without looking back. A loose slab tipped under their boot and slid two feet before catching on an outcrop; the guard steadied themselves, waited for the echo of grinding stone to fade, then pressed on. Far behind, something shifted beneath the lake's surface — not the groan of settling ice this time, but a deeper, slower vibration felt more through the soles of boots than heard.

## Turn 36, strikes: We press on through bare, rocky hills.

- Scene danger 0.8, mountain. Place open, trouble close. Encounter chance 42%: hazard. Ari has 55 hit points.
- Shown: Dexterity saving throw: d20 10 = 10 against 15. Failure. / Rockfall: 5 damage. Ari takes 5 damage (55/60 hit points). / Applied state updates: 1 / Brann remembers: A slab of rock broke free from the hillside while climbing away from the frozen lake — the slope is unstable and frac...

Halfway up the slope, where the grade steepened and shale gave way to fractured grey stone, a crack split the ridge wall above with a sound like a bone snapping. Rock came down — not a trickle of loose scree but a slab the size of a cartbed, shearing free and tumbling before Ari could press flat against the hillside. The impact drove the breath from them and pinned shoulder against stone, grit grinding into torn fabric, and for a moment the only sound was the tick of settling dust.

Brann was already moving back down the slope, boots sliding on frost. They reached Ari and crouched low, one hand braced on the rock face, reading the damage the way they'd read a broken wagon axle — what held, what didn't.

{{c1}}"Not bad enough to slow us."{{/c1}} Brann's jaw tightened as they glanced up at the scar in the hillside where the slab had torn free, then back at the darkening sky behind the ridge. {{c1}}"But this ground is giving way under us and whatever's under that lake is pushing harder. We can't keep climbing here. There's nothing solid above — just more of the same broken stone."{{/c1}} They stood, scanned the ridgeline to the north where the rock shifted from grey fracture to something darker and more massive.

{{c1}}"That ridge further up — denser stone, less shatter. We make that before we stop. It'll hold."{{/c1}}

## Turn 37: I catch my breath and ask Brann whether either of us is hurt.

- Scene danger 0.8, mountain. Place open, trouble close. Encounter chance 0%: none. Ari has 55 hit points.
- Shown: Applied state updates: 1 / Brann remembers: Ari has old burn wounds on legs plus multiple cuts from pseudodragons and swamp thorns, bleeding through wraps — not...

Brann's eyes moved down their own body — left forearm where the swamp thorn had opened it, ribs where the scree had caught them — then paused at a dark stain below the jaw that Ari hadn't noticed. Dried blood, split scalp from the falling slab. Nothing fresh.

{{c1}}"Me, I'm fine.{{/c1}}" Brann flexed the wounded arm once, tested the range. {{c1}}"You're bleeding through what's left of your wraps on the legs. Not new — old burns, plus everything else." A beat. {{c1}}"I've seen worse walk. Keep moving and they won't get worse."{{/c1}}

Wind off the north ridge carried grit against exposed skin. Brann turned back toward the denser stone ahead, boots finding the slope's grain with practiced weight.

## Turn 38: We leave here and travel on until we come to wide open grassland under a dark sky, where bandits are said to hunt.

- Scene danger 0.4, grassland. Place open, trouble sought. Encounter chance 0%: none. Ari has 60 hit points.
- Shown: Wisdom (Survival) check: d20 4 = 4 against 15. Failure. / Applied state updates: 1 / Brann remembers: Bandits favor open grassland country — wide enough to see threats coming but also good ground for ambush; Brann noted... / New place: Grassland Valley / Now at: Grassland Valley
- The story set a trap: Grassland ambush, set off by reaching the center of the open valley with no cover; serious

The climb to the denser ridge took what little daylight remained. Brann led steadily over grey stone that held firmer underfoot, the slope easing as they crested and descended into a long valley where frost-covered grass replaced rock entirely. By the time the open ground stretched flat in every direction, the sky had gone fully dark — no moon visible through a thin veil of cloud.

Brann halted at the valley's edge, one hand raised. The wind carried nothing from ahead — no sound of hooves, no voices, just the dry rustle of dead grass bending flat. They stood rigid for several heartbeats, reading the silence the way they'd read everything else: by what was missing rather than what was present.

{{c1}}"Open ground like this is why they chose the pass.{{/c1}}" Brann's voice was low, barely louder than wind. {{c1}}"You can see them coming or going from a mile off. Nobody hunts here unless they want to be seen."{{/c1}} A pause. {{c1}}"That cuts both ways. Either there's nothing to hide, or someone wants us to think we're safe."

## Turn 39: I look around carefully as we walk.

- Scene danger -0.1, grassland. Place open, trouble none. Encounter chance 0%: none. Ari has 58 hit points.
- Shown: Wisdom saving throw: d20 20 = 20 against 15. Success. / Grassland ambush goes off: 2 damage, halved by the save. Ari takes 2 damage (58/60 hit points). / Applied state updates: 1 / Brann remembers: A short sharp whistle-call came from the eastern rise while crossing Grassland Valley — interpreted as a bandit signa...

Frost-crusted grass stretched ahead in a pale, dead tide, each stalk brittle under the thin ice glaze. Ari's boots crunched softly, and every sound carried — their own breathing seemed too loud against the flat silence. To the east, a low rise broke the horizon; to the west, nothing but more grass until wind blurred the edge of sight. No camp smoke. No tracks in the frost except their own.

Something whistled from the eastern rise — not an arrow, but a call, short and sharp, like a bird's note repeated twice. Brann dropped low behind a clump of frozen tussocks, hand closing on Ari's shoulder to hold them down.

{{c1}}"That's a signal. They're watching this ground and they know we're here."{{/c1}} Brann's gaze swept the rise, then pointed south where the valley narrows between two dark ridges. {{c1}}"We cut through there — it'll break their line of sight and force them to come to us on ground I can read instead of open field. This valley is their kill box. We don't walk it."{{/c1}}

## Turn 40, strikes: We press on through wide open grassland under a dark sky.

- Scene danger 0.8, grassland. Place open, trouble close. Encounter chance 42%: hazard. Ari has 53 hit points.
- Shown: Dexterity saving throw: d20 11 = 11 against 15. Failure. / Lightning: 5 damage. Ari takes 5 damage (53/60 hit points). / Applied state updates: 1 / Brann remembers: Lightning struck the open grassland directly beside Ari and Brann while crossing Grassland Valley — direct hit, not d...

The grassland swallowed sound and gave nothing back. Brann walked a half-pace ahead, sword drawn low, eyes cutting the grey distance in slow sweeps from left to right. Frost crackled under each step. The cloud cover thickened overhead until the sky pressed close enough to feel.

Then the air went white.

Lightning struck bare ground less than ten paces to their right — not a distant flash but a direct hit, the thunder arriving as a single detonating crack that flattened every stalk of grass in earshot. The smell of ozone and scorched earth rolled over them in a hot wave. Ari was thrown sideways, the blast driving the breath from their lungs and searing heat down one side where the shockwave passed through. Ground where the bolt had landed was black and glassy, steam rising from cracks in the frost.

Brann was on one knee, hand already outstretched. {{c1}"Up. Now."{{/c1}} Their voice cut through the ringing in Ari's ears, rough and urgent. {{c1}"Whatever that was, it found us in the open. Move — south, through the narrows, before anything else comes with it."{{/c1}}
