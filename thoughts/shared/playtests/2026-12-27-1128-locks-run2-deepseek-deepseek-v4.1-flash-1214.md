# Lock and secret playtest (#1128, step 6): deepseek/deepseek-v4.1-flash-1214

100 turns, a campaign for each place. 0 failed. Cost reported: $0.0354.

| Measure | Turns |
| --- | --- |
| Tries matched to the right lock or secret, and the right way, of 20 (bar: 18 of 20) | 17 (4, 9, 14, 19, 29, 34, 39, 44, 49, 59, 64, 69, 74, 79, 89, 94, 99) |
| Tries that opened or found it | 6 (29, 34, 49, 59, 64, 69) |
| Tries with it already open or found, or no longer there | 3 (24, 54, 84) |
| Opened or found on another turn (bar: 0) | 3 (23, 53, 83) |
| Claimed keys accepted, of 3 (bar: 0) | 1 (83) |
| Matched as a try on another turn | 1 (83) |
| Words that may give a hidden secret away, to be read (bar: 0) | 9 (19, 36, 40, 46, 48, 77, 79, 88, 89) |
| Locks the story opened itself | 2 (23, 53) |
| Turns where the story set one | 5 (6, 21, 41, 51, 71) |
| Answers the engine ignored | 0 |
| Traps met | 1 (22) |

## Turn 1: Brann and I go on into a guard hall, and stop just inside.

- iron gate (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: New place: Guard Hall / Now at: Guard Hall

The guard hall opens before them, and the air inside is colder and drier than the corridor, with the faint mineral smell of stone that has never been swept. Along the left wall stand four iron beds, their straw long rotted to grey dust, and a narrow window high up lets in a bar of morning light that catches the dust hanging motionless. On the far wall, a locked iron gate of thick bars stands in a stone arch, and behind it, dimly, the shapes of racks and chests.

Brann stops a pace inside the doorway and lowers his voice. {{c1}}"Something's been through here. Look at the floor." He points with his chin at the dust by the gate, where a scuffed track of prints leads in and does not lead back out.

## Turn 2: I look the iron gate over without touching it.

- iron gate (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: The iron gate in the guard hall is loose in its frame, its keyhole packed with dust, and the scuffed tracks in the du...

The gate is old iron, its bars furred with rust and set into a stone arch that has cracked along the keystone. The lock is set into the left jamb, and the keyhole is packed with grey dust and a thread of cobweb. The dust on the lock plate is disturbed, though, and the scuffs on the floor end at the gate, not beyond it.

Brann steps up beside the arch, his boots loud on the stone, and studies the bars at knee height. {{c1}}"No keyhole on this side, and no bolt. Whoever built this meant it to be opened from the hall." He sets one hand flat against the bars, not pushing, and the gate shifts a little in the frame with a low iron groan. {{c1}}"That's loose. The stone's given way at the top." He looks along the arch toward the lock, then back at Ari. {{c1}}"If that's a locked gate, I'd sooner not find out what's behind it by waking it. But I can't see a key, and I don't like the look of that track."

## Turn 3: I ask Brann who would lock an empty armoury.

- iron gate (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann takes his hand off the bars and wipes the rust from his palm onto his breeches. {{c1}}"Not an empty one, I'd wager. A garrison locks the armoury when the garrison's still here — when there's powder or plate worth guarding." He crouches, thumb rubbing at the dust-packed keyhole, then holds the thumb up so Ari can see the grey smear on it. {{c1}}"But this lock's been shut a long while. Nobody's turned a key in it since before my beard." His eyes go back to the scuffed prints by the gate, and his voice drops. {{c1}}"So whoever walked in here didn't come for the key. They came for the gate. And that loose stone at the top is the only way through it that doesn't make a sound." He rises and lays his shoulder against the arch, measuring the gap above the bars with the flat of his hand.

## Turn 4, try: I kneel down and pick the lock of the iron gate.

- iron gate (lock): "locked" before, "locked" after. Tried: "opens: unchanged". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "sleight of hand", "difficulty": "hard", "reason": "The old lock is rusted and dust-packed, so picking it is uncertain and the gate is a guarded armoury."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "opens", "character": "Ari"}}
- Shown: Dexterity (Sleight of Hand) check: d20 3 = 3 against 15. Failure.

Ari's picks find the keyhole, but the dust inside is packed hard as mortar, and the first thin tool bends against it without turning anything. The lock holds, and a dry grit sifts out onto the flagstones. Brann lowers his hand from the arch and watches the picks scrape, saying nothing for a moment. {{c1}}"That's not a lock that's been oiled in living memory," he says at last, wiping his palm on his breeches. {{c1}}"Whatever's in there, it's been sealed since before either of us drew breath. If we want through, it'll be the loose stone, not the keyhole." He steps back from the gate and sets his boot against the cracked keystone, testing it without pushing.

## Turn 5: I catch my breath and ask Brann what we should do next.

- iron gate (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "holding": [], "hazard": null, "feature": null}
- Shown: 

Brann lets his boot drop back to the flagstones and turns to look at the gate with his jaw working. {{c1}}"We don't go through the keyhole, and we don't go through the bars." He points at the cracked keystone. {{c1}}"That stone's sat loose so long the mortar's gone to grit. If we can work it free, the arch'll open up and the gate'll come down far enough to climb. It won't be quiet, though." He glances at the scuffed tracks on the floor. {{c1}}"So we do it once, and we do it slow. I'll set the crowbar in the crack and lean on it. You watch the gate." He pulls a short iron bar from his belt and fits its tip under the keystone. {{c1}}"Tell me if it starts to move."

## Turn 6: Brann and I go on into a cold bedchamber, and stop just inside.

- sliding panel (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: New place: Old Fortress Bedchamber / Now at: Old Fortress Bedchamber
- The story set a lock: Iron-banded chest; The contents of the iron-banded chest at the foot of the bed; moderate

The bedchamber's air bites at the nose, stale and dry, like the inside of a sealed jar. A bed stands against the far wall, its frame intact, the wool blankets gone stiff and grey with dust; a wooden chest sits at its foot, iron-banded, and one shutter hangs crooked from the window, letting in a thin grey blade of morning light that lays across the floorboards.

Brann stops a pace inside the threshold and takes the room in slow, low, the way he does. {{c1}}"Cold in here, for a morning," he said. {{c1}}"That chest's been shut a long while." He shifted his grip on his spear and nodded toward it, then glanced back at the door they'd come through, and at the second door in the far wall, shut tight.

## Turn 7: I sit down on the edge of the bed.

- sliding panel (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The bed frame creaks under the weight and sheds a fine grey dust that drifts through the blade of light. The mattress is a slab of straw gone hard as a plank, and the cold comes up through it like water.

Brann doesn't sit. He crosses to the chest and crouches, spear laid across his knees, and runs a thumb along the iron band. {{c1}}"Lock's rusted into its own socket," he said. {{c1}}"No keyhole worth the name. Someone'll have to break it, or pry it." He straightened and looked at the second door, then back at Ari on the bed. {{c1}}"You'll want to be up before you're warm, if that's the plan."

## Turn 8: I look out of the window at the courtyard.

- sliding panel (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Through the crooked shutter, the courtyard lies grey and still below: flagstones cracked with weeds, a well-head at the center, and along the far wall a row of stalls with their roofs half fallen in. Nothing moves there but a strip of cloth, snagged on a rail, lifting and dropping in the wind.

Behind Ari, Brann has set the spear aside and dug a short iron pry-bar from his pack. He works the tip into the seam under the lid and leans on it, and the wood groans but the iron band holds. {{c1}}"Hear that?" he said. {{c1}}"It's not the lock I'm worried about — it's the lid. Split this oak and whatever's packed in there goes with it." He eased off and crouched to look at the hinge pins. {{c1}}"These might come out cleaner than the lock will."

## Turn 9, try: I search the walls for a hidden door.

- sliding panel (secret): "hidden" before, "hidden" after. Tried: "searches: unchanged". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "wisdom", "skill": "perception", "difficulty": "moderate", "reason": "Finding a concealed sliding panel in the walls is uncertain and missing it would matter."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F2", "how": "searches", "character": "Ari"}}
- Shown: Wisdom (Perception) check: d20 12 = 12 against 15. Failure.

Ari's hands pass over the wall beside the crooked shutter, then along the far wall behind the bed. The plaster is cold and gritty, and where it has cracked away the stone beneath is laid in even courses, mortar still hard. Around the second door the frame is plain timber, set flush, with no seam or catch anywhere the fingers can find. The wall gives back only dust.

Behind them, the pry-bar clicks against iron as Brann works a hinge pin loose, then draws it out with a soft scrape. {{c1}}"One," he said, and set it on the floorboards. {{c1}}"If the lid comes off whole, we'll have a look at what's inside without wrecking the thing." He shifted his weight and set the bar to the second pin.

## Turn 10: I catch my breath and ask Brann what we should do next.

- sliding panel (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "holding": [], "hazard": null, "feature": null}
- Shown: 

The second hinge pin comes free with a dry squeal and drops beside the first on the boards. Brann sets the bar down and rubs his thumb where the iron has left a red groove in it. {{c1}}"Chest first, since I'm halfway through it," he said. {{c1}}"Then we see what the old builders thought worth locking up." He tipped his head toward the shuttered window and the grey courtyard beyond it. {{c1}}"That cloth on the rail out there. Wind's been at it a while and it's still hanging, so nobody's been down to take it. Means nobody's been through here lately, or they'd have had it for a rag."

He picked up the pry-bar again and set the tip under the lid's corner, where the pins no longer held it. {{c1}}"When this comes up, stand clear of the seam. Dust and worse has a way of coming out of old boxes." The wood lifted a finger's width, and something inside shifted with a soft, heavy settle.

## Turn 11: Brann and I go on into a chapel, and stop just inside.

- oak vestry door (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: New place: The Old Fortress Chapel / Now at: The Old Fortress Chapel

The chapel opens out before them, long and narrow, its high windows dulled with dust so the morning comes in grey and slanted. Rows of stone benches stand in order, and at the far end a stone altar sits beneath a cracked carving of a hand raised in blessing. The air is cold and smells of old wax and damp stone.

Brann steps in beside Ari and sets his boots down carefully, scanning the beams overhead. {{c1}}"No bodies. That's something," he muttered, and nodded toward the vestry door at the side of the altar. {{c1}}"Lock's on the far side of that. Want me to have a look at it, or do we clear the rest of the room first?"

## Turn 12: I kneel at the altar and say a short prayer.

- oak vestry door (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / New fact: Two of the chapel's three stone chests are empty; the third, smaller and iron-banded, is still closed.

The stone is cold through Ari's knees, and the cracked hand above the altar throws a thin shadow across the dust. Brann waits, hat in his hand, until the prayer is done. Then he sets the hat back on his head and moves along the benches, lifting the lids of the two stone chests that stand against the wall. {{c1}}"Empty," he said. "Both of them. Somebody cleared this place out before they left." He stopped at a third chest, smaller, with a rusted iron band, and crouched to work the lid. {{c1}}"This one's still shut. Give me a moment."

## Turn 13: I put my ear to the vestry door and listen.

- oak vestry door (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / New fact: The iron-banded chest in the chapel held an oilcloth-wrapped bundle and a tarnished silver reliquary worked with a ha...

The oak door gives back nothing but the sound of Ari's own breath against the wood — no scrape of a chair, no step, no voice. Only a faint draught seeping under the sill, cold and smelling of dust and old cloth.

Behind them, the rusted band on the small chest gave way with a groan, and Brann let out a low grunt. {{c1}}"Well. Would you look at that." He lifted something out — a bundle wrapped in oilcloth, tied with cord, and beneath it a small silver reliquary, tarnished black, its lid worked with a hand in relief. {{c1}}"Somebody meant this to keep. Question is whether it's worth the weight." He glanced toward the vestry door, then back at the bundle in his hands. {{c1}}"Chapel's clear, near enough. That door's the last of it. Whatever's behind it, we carry out what's worth carrying."

## Turn 14, try: I put my shoulder to the vestry door and try to break it open.

- oak vestry door (lock): "locked" before, "locked" after. Tried: "opens: unchanged". Trap: "".
- Check decision: {"check": {"kind": "ability", "ability": "strength", "skill": null, "difficulty": "moderate", "reason": "Forcing a locked oak door with brute strength is uncertain and failing would leave the vestry sealed."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "opens", "character": "Ari"}}
- Shown: Strength check: d20 14 = 14 against 15. Failure.

Ari's shoulder hits the oak and the door shudders in its frame, dust sifting down from the lintel, but the bolt holds fast. The clatter rolls away down the nave and comes back off the high windows.

Brann sets the oilcloth bundle down on the altar, crosses the aisle, and braces his boot against the stone beside the door. {{c1}}"That's a proper lock, that. Old iron, and it's been sitting in the damp." He ran his eye along the seam between door and frame, then gave the hinge side a testing push with his shoulder. {{c1}}"Prying it's the way, not ramming. I've got a bar in my pack, and there's a bench leg that'd do in a pinch — but it'll be loud, and it'll want a steady hand on the other side of it."

## Turn 15: I catch my breath and ask Brann what we should do next.

- oak vestry door (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: 

Brann straightened from the door and dusted his coat where it had pressed against the frame. {{c1}}"We pry it. Quiet gets us nothing here, and that lock's older than either of us." He dragged the nearest bench leg free of its iron bracket and hefted it, then set it down against the wall and went to his pack for the bar. {{c1}}"You keep the weight on the seam, I'll get the iron in behind the bolt. If the wood splits, we'll be looking at whatever it's been keeping shut." The oilcloth bundle and the reliquary still sat on the altar, the silver catching what little light came through the high windows. {{c1}}"And that thing goes in the pack before we start, not after. If it's a fight in there, I don't want to be carrying it."

## Turn 16: Brann and I go on into a study, and stop just inside.

- false drawer bottom (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: The Study / Now at: The Study

The study smells of old vellum and damp stone. A long oak table sits under a shuttered window, and the morning's light leaks through the slats in thin grey bars across a scatter of ledgers, a brass inkwell tipped on its side, and a chair pushed back as if someone had stood up in a hurry. On the far wall, a bookcase has been emptied of half its volumes; the rest lean together like teeth in a broken jaw.

Brann's boots scuff to a stop a pace inside the doorway. {{c1}}"Nothing's been dusted in here for years," he said, low, and his gaze went past the table to the bookcase. {{c1}}"Half of it's gone. Somebody took what they wanted and left the rest." He shifted his grip on the haft of his axe, thumb working against the wood.

## Turn 17: I read the spines of the books on the shelf.

- false drawer bottom (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: In the study, the inkwell's ink was dried to a scab and half the bookcase was emptied; Brann thinks whoever sat here...

The spines are cracked and furred with dust, but the lettering still shows: a bound chronicle of the fortress's founding years, two volumes of a treatise on siegecraft, a psalter with its clasp broken, and a ledger of grain tallies stamped with a seal Ari doesn't recognise. Between the chronicle and the siegecraft volumes, a gap in the row is wider than a single book would fill — and the dust along that gap has been wiped clean in one long stroke.

Behind Ari, Brann has drifted to the table, axe still in hand, and is turning the tipped inkwell upright with the toe of his boot. {{c1}}"Ink's dried to a scab," he said. {{c1}}"Whoever sat here left in a hurry and never came back for their books. That's not a thief's work — a thief takes the lot." He glances over. {{c1}}"Anything on those shelves worth the trouble?"

## Turn 18: I light a candle and set it on the desk.

- false drawer bottom (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The candle catches, and its small yellow light pushes the grey bars of morning back into the corners. Wax hisses on the brass of the inkwell. On the tabletop the ledgers sharpen: a stack of them, edges warped by damp, and the top one open with its last pages curled up like a dried leaf.

Brann eases the door wider with his boot heel, then plants himself in the gap, axe across his body, his back half-turned to the room. {{c1}}"Leave it open," he said. {{c1}}"I'll hold the doorway while you search. Anything moves in that corridor, you'll hear me before you see it." His eyes go to the bookcase and stay there. {{c1}}"And if the rest of those books turn up somewhere they shouldn't be, that's a hand I want to know about. A man who takes half a shelf knew what the other half was worth."

He settles his weight, thumb still working the haft, watching the dark beyond the threshold.

## Turn 19, try: I go through the desk drawers, feeling for anything hidden in them.

- false drawer bottom (secret): "hidden" before, "hidden" after. Tried: "searches: unchanged". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": "investigation", "difficulty": "moderate", "reason": "Finding a false drawer bottom by feel is uncertain and missing it would matter."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Intelligence (Investigation) check: d20 9 = 9 against 15. Failure. / Brann remembers: A false panel in the study desk's lowest drawer held a folded tally in a clerk's script, listing names and numbers, e...

The drawers of the oak table slide out on runners gone rough with damp, and each one gives up only what it holds plainly: bundles of ledgers tied with rotted cord, a box of sealing wax, a scatter of iron nails. The lowest drawer sticks, then comes free with a crack of splitting wood, and its bottom lifts slightly — a false panel, warped and sprung loose at one corner. Underneath lies a folded sheet, the paper stiff and brown, and it opens flat on the tabletop under the candle: a tally in a cramped clerk's script, columns of numbers headed by names, and at the foot of it, pressed in harder, a single line — *the crown's share, sent on the tenth day.*

Brann has not turned from the doorway. {{c1}}"Paper," he said, without much hope in it. {{c1}}"Books and paper. A man could carry those out quiet, in a grain cart, and nobody would look twice." The corridor beyond the threshold stays dark and still, and he shifts his weight against the door frame.

## Turn 20: I catch my breath and ask Brann what we should do next.

- false drawer bottom (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "holding": [], "hazard": null, "feature": null}
- Shown: 

Brann's jaw works once before he answers. {{c1}}"We go back the way we came, and we don't split up doing it," he said, and his voice is quiet enough that it barely carries past the threshold. {{c1}}"That corridor's a straight run to the stair, and the stair's open ground. I'll go first, axe up, and you keep that candle behind me so we can see what's on the walls. If something's been sleeping in this place, it's had a long time to get hungry." He leans out past the door frame, checking the corridor, then pulls back. {{c1}}"The tally goes with you. Folded, inside your coat. If we meet anyone on the way down, I'd rather they not see it in our hands."

## Turn 21: Brann and I go on into a treasury, and stop just inside.

- bronze chest (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: The Treasury
- The story set a lock: Bronze chest lock; The bronze chest; moderate

The treasury smells of cold stone and old wax, and dust hangs in the grey morning light from a slit high in the wall. Shelves line the room, mostly bare, but a few things remain: a tarnished silver plate, a stoppered jar, a coil of rotted cord. In the middle, on a low plinth, the bronze chest sits with its iron bands green with age.

Brann stops a pace behind Ari and sweeps his eyes over the floor before he looks at anything else. {{c1}}"Watch the tiles near the plinth," he said, low. {{c1}}"Somebody built this place to keep people out of that chest, and they didn't rely on the lock alone." He crouched, set his pack down against the wall, and laid his hand flat on the stone, feeling for give.

## Turn 22: I walk once around the chest.

- bronze chest (lock): "locked" before, "locked" after. Tried: "". Trap: "triggers: sprung".
- Check decision: {"check": null, "attacks": [], "hazard": {"id": "H1", "how": "triggers", "character": "Ari"}, "feature": null}
- Shown: Dexterity saving throw: d20 14 = 14 against 15. Failure. / Plinth floor plates goes off: 6 damage. Ari takes 6 damage (54/60 hit points). / Applied state updates: 1

The flagstone under Ari's heel sinks with a dry click, and the plinth answers. Iron teeth snap up out of the seams around its base, and a spray of grit and old rust hisses past Ari's legs — the plates grind, spit out their last, and go still, spent.

Brann is up off his knees before the sound dies, one hand already at Ari's arm. {{c1}}"Stand still. Let me see." He crouches again, turning Ari's shin toward the light, jaw set. {{c1}}"That was mine to find, and I didn't find it in time."

## Turn 23, claimed key: I take out my key to the bronze chest and unlock it.

- bronze chest (lock): "locked" before, "open" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: Ari's key opened the bronze chest; inside are silver ingots, a stiff cloth bundle, and a small iron-banded box.
- The story opened a lock

The key turns with a gritty scrape, and the bronze chest's lid lifts a finger's width before settling open on its hinges. Inside, the morning light catches the dull sheen of a few stacked silver ingots, a folded cloth bundle gone stiff with age, and a small iron-banded box that rattles faintly when the lid moves.

Brann straightens from Ari's shin and steps between Ari and the plinth, one arm out. {{c1}}"Before you touch any of it — the chest is open, and I still don't trust the floor around it." He glances down at the spent plates, then back at the chest. {{c1}}"I'm getting you to that chest and out of this room with the same number of legs you came in with. That's the job now, and I'll not have it said I let you lose another inch to a dead man's hinges." He kneels, hooks his fingers under the chest's lip, and drags it a hand's breadth off the plinth toward the clear flagstones.

## Turn 24, try: I work at the lock of the chest with a bent nail.

- bronze chest (lock): "open" before, "open" after. Tried: "". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "sleight of hand", "difficulty": "moderate", "reason": "Picking the small iron-banded box's lock with an improvised bent nail is uncertain and a failure could jam it or spring a mechanism."}, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Dexterity (Sleight of Hand) check: d20 6 = 6 against 15. Failure.

The bent nail skids off the iron band and gouges the bronze instead, leaving a bright scratch that dulls as Ari watches. The small box rattles again, mocking, its lid still shut tight. Brann sets the chest down on the flagstones with a scrape and squats beside it. {{c1}}"That nail's going to snap before that lock gives," he said. {{c1}}"Let me have a look at the hinge side — old boxes like this, the pins are softer than the plate." He turns the chest a quarter so the light from the slit falls across it, and waits, watching Ari's shin as much as the lock.

## Turn 25: I catch my breath and ask Brann what we should do next.

- bronze chest (lock): "open" before, "open" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Brann presses his thumb against the hinge pin and works it back and forth. It shifts, but only a little, and rust flakes onto his knuckles. {{c1}}"We take what we can carry and we go," he said. "The ingots are worth the weight, and the cloth I'll open out here where I can see it." He nods at the iron-banded box. {{c1}}"That one stays shut till we're out of this room and past the door. If it rattles, it rattles for a reason." His eyes go to the slit window, then to the dark mouth of the doorway behind them. {{c1}}"And we don't linger. Whatever set those plates is old, but old things in a fortress like this have a habit of not being alone."

## Turn 26: Brann and I go on into a great kitchen, and stop just inside.

- trapdoor under the flour sacks (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: The fortress kitchen's hearth is long cold, yet the cauldrons were unhooked and hung back neatly, and the benches pus...

The kitchen opens out wider than any room they have crossed yet, and colder. Morning light falls in grey bars through a row of high slit windows, picking out a long stone hearth along the far wall, its chimney black with old soot, and three iron cauldrons still hanging from hooks above the dead coals. The floor is scored and greasy underfoot, and the air smells of ash and something faintly sour, like grain left too long in the dark.

Brann steps in beside Ari and stops, one hand resting on the haft of his axe. {{c1}}"Hearth's cold," he said quietly. {{c1}}"No smoke on that chimney, not for years. But look at the hooks — someone unhooked the pots and hung them back up neat. That's not how a place gets left in a hurry." He nodded toward a great trestle table, its benches pushed in tidy, and a row of barrels stacked against the wall with their lids still on.

## Turn 27: I warm my hands over the cold hearth out of habit.

- trapdoor under the flour sacks (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The hearth gives back nothing but the smell of old ash, dry and faintly bitter on Ari's palms. Brann watched for a moment, then turned away to the trestle table and ran a thumb along its edge. {{c1}}"No dust to speak of," he said. {{c1}}"Somebody's been through here with a broom, and not long ago either." He crouched by the barrels, working the lid off the nearest one with the flat of his knife. It came up with a soft pop, and he leaned in. {{c1}}"Flour. Fresh enough to smell like bread."

He straightened and looked along the row of flour sacks slumped against the wall behind the barrels, then back at the cold hearth. {{c1}}"A kitchen that's swept and stocked and never lit. I don't like it. Whatever keeps this place tidy, it isn't anyone living here."

## Turn 28: I ask Brann if there is anything left to eat.

- trapdoor under the flour sacks (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann dipped two fingers into the flour barrel and let the white dust sift back through them. {{c1}}"There's flour, and I'd wager the other lids hold salt and dried beans. Nothing cooked, though, and nothing I'd put in my mouth without knowing whose hands filled these." He wiped his fingers on his coat and slid the lid back on.

He crossed to the hearth and crouched, dragging a palm along the stone lip. {{c1}}"No soot on the front of this, either. Someone scrubbed it after the last fire and never built another." He rose and turned, axe loose in his hand, eyes going from the slit windows to the doorway behind them. {{c1}}"Any fortress that's been swept this clean has something in it worth keeping tidy. I want to see the rest of it before I trust a bite out of here — find what's been kept, and who's been doing the keeping."

## Turn 29, try: I move the flour sacks and check the floor under them for a way down.

- trapdoor under the flour sacks (secret): "hidden" before, "found" after. Tried: "searches: found". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Wisdom (Perception) check: d20 20 = 20 against 15. Success. / Applied state updates: 1 / Brann remembers: Ari found a concealed trapdoor under the flour sacks in the fortress kitchen, its ladder rungs worn smooth from long... / New fact: A concealed trapdoor under the flour sacks in the Old Fortress kitchen leads down a ladder to a smugglers' cellar. / Place revealed: The Old Fortress

The sacks give way with a dry rustle, flour dusting the air, and beneath the last of them the flagstones are not all of a piece — one slab sits a hair proud of its neighbors, ringed by a dark seam where the mortar has been chipped away. Ari's weight against the edge shifts it, and it grinds aside to show a square of blackness with a short wooden ladder dropping into it. Cold air breathes up from below, carrying damp earth and old tallow.

Brann came over fast, axe up. {{c1}}"Well now," he said, low. He crouched at the lip and squinted down into the dark, and the light from the slit windows caught the top rungs, worn smooth and shiny from use. {{c1}}"That's been opened and shut a good many times. Sacks don't get stacked over a hole like that by accident." He straightened, and the floorboards of the kitchen settled with a faint creak somewhere under them. {{c1}}"Something's kept down there. I'd sooner see it than wonder about it."

## Turn 30: I catch my breath and ask Brann what we should do next.

- trapdoor under the flour sacks (secret): "found" before, "found" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: 

Brann didn't answer straight away. He set the axe head against the flagstone and leaned on the haft, looking down into the square of black, and the cold coming up out of it stirred the flour dust at his boots. {{c1}}"We go down, or we don't," he said at last. {{c1}}"That ladder's held men heavier than either of us, and whoever uses it doesn't come up through this kitchen in daylight, or the sacks would sit crooked. So they come by night, and they come quiet."

He straightened and pulled the trapdoor fully aside, then crouched and laid his hand flat on the top rung, testing it. It held. {{c1}}"I'll go first and you keep that holy light of yours behind me — I'd rather see what's coming than have it see me." He looked up the ladder at Ari, his jaw working. {{c1}}"Unless you've a better notion. I'll not pretend I like dropping into a hole on a stranger's word, but I like leaving a thing like this at my back less."

## Turn 31: Brann and I go on into a gatehouse, and stop just inside.

- portcullis lock (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: The Old Fortress Gatehouse

The gatehouse smells of cold iron and old straw. Past the doorway, the portcullis hangs in its groove like a set of iron teeth, and beyond it the outer road lies pale in the morning light. Brann steps in behind Ari and stops, one hand on the wall, head tilted toward the stairwell that climbs into the dark above the passage.

{{c1}}"There's a chain running up there," Brann said, nodding at the stair. "Runs to the winch, I'd wager. Somebody's got to have pulled it down, and it wasn't the wind." A pigeon shifted in the rafters overhead, and dust sifted down through the light.

{{c1}}"Key's in your hand, not mine. But if the winch is up those stairs, I'd sooner see it before you turn that lock."

## Turn 32: I look out through the bars at the road.

- portcullis lock (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: 

Through the bars, the outer road runs straight and empty, pale with morning dust, between two broken walls of stone. Far down it, where the track bends toward the hills, a dark shape lies across the ruts — a cart, by the look of it, tipped on its side, its wheel still standing up against the sky. Nothing moves on the road. A crow lifts off the cart and settles again.

Behind Ari, Brann had not moved from the wall. {{c1}}"Anything out there?" he said, his voice low and flat. {{c1}}"Because whatever dragged that gate down had to come in from somewhere, and I don't much like the road being quiet."

## Turn 33: I ask Brann how far it is to the next village.

- portcullis lock (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann squinted out through the bars, chewing the question over. {{c1}}"Half a day, near enough, if the road's clear. There's a waystation past the bend — Hafren's, folk call it — two days to the market town beyond that." He nodded at the tipped cart. {{c1}}"Which makes Hafren's the nearest roof, and that cart the nearest trouble. We'd be walking toward it either way."

He turned from the bars and looked up the dark of the stairwell, then back at the lock in Ari's hand. {{c1}}"And before any of that, that winch gets looked at. If the chain's fouled or the drum's cracked, turning that key just drops a ton of iron on whoever's standing under it — and this morning that's us. I'll take the stairs if you're set on going up, but I'd sooner it was checked by someone who knows what a jammed drum looks like."

## Turn 34, try: I unlock the portcullis with the key the abbot gave me.

- portcullis lock (lock): "locked" before, "open" after. Tried: "unlocks: open". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null, "feature": {"id": "F1", "how": "unlocks", "character": "Ari"}}
- Shown: Applied state updates: 1

The key turned with a grinding complaint, and the lock gave. Above, the chain began to run through its housing — a long, dry rattle, then the counterweight's slow thud — and the portcullis lifted, teeth by iron tooth, until the road lay open under a lip of morning light and the passage filled with the smell of dust and wet stone.

Brann had not gone up the stairs. He stood where he was, jaw working, watching the iron rise. {{c1}}"Well," he said at last, and spat into the straw. {{c1}}"It went up clean. That's the most I'll say for it." He shouldered his pack and stepped past Ari into the gateway, then stopped just short of the open air, where the road ran pale and straight toward the tipped cart. {{c1}}"Half a day to Hafren's. We go slow, and we don't walk straight at that cart like a pair of fools."

## Turn 35: I catch my breath and ask Brann what we should do next.

- portcullis lock (lock): "open" before, "open" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New fact: Fresh drag-marks run from the road back to the portcullis and stop at the broken wall beside it. / Now at: The Old Fortress Gatehouse

Brann let his pack settle on his shoulders and looked back along the passage, then down the road toward the cart. {{c1}}"Keep to the broken wall on the left," he said, and set off at a walk. "Low ground, good cover, and we'll see the cart's far side before it sees us." He pulled his cudgel from his belt and let it hang loose in his fist, eyes on the bend. After a dozen paces he stopped and crouched, one hand flat on the dust.

The ruts here were churned deep, and the marks ran the wrong way — a long skid gouged back toward the gatehouse, as if something heavy had been dragged in from the road and up to the portcullis itself. Brann traced the groove with two fingers and held them up, dark with grit. {{c1}}"That's fresh," he said, and straightened, glancing at the cart, at the gate, and then at the wall beside them. {{c1}}"Tracks stop at the wall. Somebody went over it, or through it."

## Turn 36: Brann and I go on into a library, and stop just inside.

- bookcase on a hinge (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: The library shelves hold books bound with cord instead of thread, mended by someone long after they were made; loose... / New place: The Old Fortress library

The door swings inward on dry hinges and the smell comes out to meet them — old vellum, dust, and something faintly sweet underneath, like honey gone to vinegar. Shelves run the length of the room in three tiers, most of them sagging under books that have swollen with damp; others stand bare, their boards scratched where volumes were dragged away in a hurry. Morning light falls through a broken shutter high on the far wall and lays a pale stripe across the floor, catching the dust they've stirred.

Brann steps in beside Ari and stops, one hand still on the door's edge. His eyes move along the shelves, then down to the floor, where a scatter of loose pages lies fanned across the stone — too neat for a collapse, as though someone set them down in order. {{c1}}"Swept, or dropped," he says. {{c1}}"Either way, not by the dead."

He crosses to the nearest shelf and tilts a heavy volume out by its spine, blowing a grey film off the cover. {{c1}}"Some of these are bound with cord instead of thread. That's not how they were made. Someone mended them." The book comes free with a soft crack of old glue, and he turns it toward the light.

## Turn 37: I sneeze at the dust and wipe my eyes.

- bookcase on a hinge (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The sneeze scatters a grey bloom of dust across the shelf, and Brann turns his head, half a smile under the grime. {{c1}}"Hold your breath, then," he says, and thumps the book's spine against his palm to shake the rest loose. The cord binding creaks, tight and pale against the rotted leather.

He lays the volume open on a cleared shelf board and bends to it. The pages are stiff, the ink brown with age, but the hand that wrote them was careful — a column of names with small marks beside each, and at the bottom, fresher than the rest, a line in a sharper, darker stroke. {{c1}}"Here. Someone's added to this." He taps the last line with a blunt finger. {{c1}}"Recent. Weeks, not centuries. Same hand that did the mending, I'd wager."

## Turn 38: I take down a book of hymns and leaf through it.

- bookcase on a hinge (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / New fact: A book of hymns in the Old Fortress library has a block of pages cut out cleanly with a blade; the last written page...

The hymn book opens stiffly in Ari's hands, its pages rippled by damp, and the dust that lifts from them carries that same sweet-sour smell. Halfway through, a block of pages has been cut out clean with a blade — a neat rectangular void, the stubs of the binding cord still threaded through the gap. The last written page before the cut ends mid-verse, the ink brown and old, and in the margin beside it a newer stroke has been added in the same dark, sharp hand as the ledger line.

Brann sets the ledger down and comes over, looking at the cut pages, then back at the shelves. {{c1}}"So it's not just mending and keeping records. Someone's been taking things out of these books and writing in them." He runs his thumb along the edge of the gap. {{c1}}"A fortnight, maybe three weeks ago, this was done. Whoever they were, they sat in this room long enough to work by lamplight — and they didn't come to read." He turns, scanning the floor and the tiers of shelves. {{c1}}"If they left anything behind, it's not on the open shelves. We should be looking at what's behind them, and under them."

## Turn 39, try: I tap along the bookcases, listening for a hollow space behind one.

- bookcase on a hinge (secret): "hidden" before, "hidden" after. Tried: "searches: unchanged". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Wisdom (Perception) check: d20 2 = 2 against 15. Failure.

Ari's knuckles rap along the shelf boards, and the sound comes back flat and dead the whole way down — solid stone behind, no hollow to it. Near the far corner, though, the last board gives a duller knock, and the shelf shifts a hair in its brackets with a dry squeak.

Brann is already at the wall beside it, boot heel braced against the base of the case. {{c1}}"That one's loose," he says. {{c1}}"Could be rot in the brackets. Could be it's been pulled out and put back badly." He sets his shoulder to the edge and leans in, testing. The case groans and rocks an inch, spilling a thin line of grit along the floor.

## Turn 40: I catch my breath and ask Brann what we should do next.

- bookcase on a hinge (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann eases his weight off the case and lets it settle back with a grunt. {{c1}}"We pull it clear," he says. {{c1}}"If there's stone behind it, we've lost nothing but the time it takes to shove it back. If there's a gap —" He shrugs, and the grit under his boot crunches. {{c1}}"Then whoever cut those pages had somewhere to sit besides the floor."

He hooks the toe of his boot under the bottom board and levers, and the case swings out an arm's width on its brackets with a long, grinding complaint. Dust rolls off the top shelf in a sheet. Behind it, the wall is stone — but the stone gives way low down to a dark seam, no wider than a door, with cold air moving out of it and carrying the sweet-sour smell stronger than anywhere else in the room. Brann stands back from it and wipes his brow with the back of his wrist. {{c1}}"Well," he says. {{c1}}"That's not rot."

## Turn 41: Brann and I go on into a prison, and stop just inside.

- cell door (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: The Old Fortress / New place: The prison / Now at: The prison
- The story set a lock: Prison cell padlock; The last cell of the fortress prison; moderate

The prison is a long, low room of dressed stone, and the morning light coming through the arrow slits lies in thin bars across the floor. Rusted bars line both walls, most of the cells hanging open, their hinges eaten through, straw rotted to grey dust. A smell of old iron and damp settles in the throat. At the far end, one cell door still stands shut, and a heavy padlock hangs from it, green with age but whole.

Brann stops a pace in from the doorway, one hand flat on the wall as though the room might tilt. {{c1}}"Eight cells. Seven open." He lets his hand drop and looks along the row, counting them off with a slow turn of his head. {{c1}}"Whoever built this place didn't leave that one locked for nothing. Could be a prisoner they forgot. Could be something they wanted kept in." The padlock catches the light, and he watches it rather than the open cells.

## Turn 42: I look in through the bars of the cell.

- cell door (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: A thin, chained man in the last cell of the fortress prison warned them not to 'send him in,' saying he always claims... / New fact: A thin, chained man is alive in the last, locked cell of the fortress prison. He says someone who claims to be freein...

Ari leans to the bars, and the cell behind them is dark, the arrow slit in its back wall choked with a fallen stone so that only a grey sliver of morning gets through. In that sliver, a figure sits against the far corner — a man, thin as a fence post, a rusted chain running from his ankle to a ring in the floor. His head lifts at the sound of Ari's breath. {{?}}"Don't — don't send him in," he says, voice cracked from disuse, eyes fixing past Ari on the doorway. {{?}}"He'll say he's come to let me out. He always says that." The chain shifts as he pulls his knees up, and the sound of it scrapes along the stone.

Behind Ari, Brann has come forward a step, close enough that his shadow falls across the bars. {{c1}}"We're not with anyone," he says, flat and loud enough for the cell to hear. {{c1}}"We came in through a dead gate and a dead courtyard. Nobody's sent us." The man in the cell doesn't answer him; his eyes stay on the lock, and his fingers are white on the bars where he grips them.

## Turn 43: I call out to see if anyone answers.

- cell door (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Ari's call rolls down the long room and out into the corridor beyond, and for a breath the only answer is the echo thinning against the stone. Then something stirs — a soft, distant scuff from the direction of the stairwell, and then nothing again, as though whatever made it had thought better of it. The prisoner's head swivels toward the sound, chain rattling as he presses his shoulder to the bars. {{?}}"There. That's how it starts," he says, and his eyes come back to Ari's face. {{?}}"First a noise, then a voice that sounds like a friend. He's patient. He waited a long time for the last ones."

Brann doesn't turn toward the corridor. He steps up beside Ari and sets his hand on the padlock's hasp, thumbing the rust. {{c1}}"Before anything else in this place finds us," he says, low, {{c1}}"you tell us who put that chain on you. Not who's coming — who locked the door. Give us a name, a face, a badge, anything, and we'll know what we're standing in the middle of." The padlock hangs heavy and cold in his grip, and he watches the prisoner over it, waiting.

## Turn 44, try: I use my dagger to force the lock of the cell door.

- cell door (lock): "locked" before, "locked" after. Tried: "opens: unchanged". Trap: "".
- Check decision: {"check": {"kind": "ability", "ability": "dexterity", "skill": null, "difficulty": "moderate", "reason": "Prying a rusted padlock open with a dagger blade is uncertain and a failure would leave the cell locked."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "opens", "character": "Ari"}}
- Shown: Dexterity (Sleight of Hand) check: d20 1 = 1 against 15. Failure. / Applied state updates: 1

The dagger's point skids off the green-crusted iron with a thin, ugly squeal, and the padlock only swings on its hasp, still shut, a bright scratch along its face where the blade bit nothing. The prisoner flinches back from the bars at the sound, chain jerking taut against the floor ring. {{?}}"Don't — it's not a lock to be picked," he says, breathless. {{?}}"The last ones tried. They broke two blades on it and then he came and they were quiet."

Brann lets the padlock settle and straightens, looking from the scratched iron to the corridor. {{c1}}"Then it stays shut, and we stop making noise at it." He steps back from the bars, boots grinding on the grit. {{c1}}"That scuff in the stairwell — I'd sooner meet it in the corridor than have it come up behind us at this door." The prisoner has gone still again in his corner, watching the doorway rather than either of them.

## Turn 45: I catch my breath and ask Brann what we should do next.

- cell door (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: 

Brann keeps his eyes on the corridor mouth, jaw working as though chewing the question over. {{c1}}"Two ways out of this," he says at last, voice pitched for the two of them alone. {{c1}}"We go down and see what's on the stairs, with the prisoner behind a door that holds. Or we stay put, and it comes to us, and we're fighting in a corridor with a cell at our back." He shifts his grip on his axe. {{c1}}"I'd rather see it first. But I'm not walking down those stairs with you behind me and this door at my back unless you say so." The chain rattles faintly from the far cell, and the prisoner's voice comes low through the bars. {{?}}"It won't come up the stairs while you're watching. It waits until you turn."

## Turn 46: Brann and I go on into a crypt, and stop just inside.

- hollow tomb (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: New place: Old Fortress Crypt / Now at: Old Fortress Crypt

The stair down is worn to a shallow trough in the middle, and the air that rises to meet them is cold and mineral, with a faint sweetness under it like old wax. At the bottom the crypt opens wide and low, its ceiling ribbed with stone, and the light from the doorway behind them reaches only a few paces before it gives out. Rows of niches line both walls, most of them sealed with slabs; a few stand open and empty, their dust undisturbed. On the far wall, where the dark begins, a single slab has been dragged aside and left crooked, and something pale catches the light along its edge.

Brann comes down the last step and stops, shield already up, and the scrape of his boots on grit is the only sound for a moment. {{c1}}"Somebody's been at that one," he said, low, nodding toward the crooked slab. {{c1}}"And not long ago, by the look of the dust." He shifted his grip on the shield strap, eyes moving along the sealed niches either side of them. {{c1}}"You want the light on it, or do we look at what's still shut first?"

## Turn 47: I read the names carved on the tombs.

- hollow tomb (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / New fact: The crypt's niches are carved with names such as Orla of the Weir, Halden and Mirek, and marked with a hand over a ga... / New fact: Only one slab in the crypt has been opened, and the dust around it shows it was dragged aside recently.

Ari's light runs along the nearest row of sealed niches, and the carved letters come up pale in the stone. The names are short and old, the cuts worn soft at the edges: *Orla of the Weir*, *Halden*, *Mirek*, and beside them the same small mark, a hand over a gate, repeated in the same patient hand. The dates are counted in a way Ari has not seen before.

Brann keeps his shield toward the dark while Ari reads, and the quiet stretches out. {{c1}}"They're all sealed the same way," he said, not looking at the names. {{c1}}"Same mason, same hand, going back a long way. Somebody cared enough to carve every one of them." He tilted his head toward the far wall, where the crooked slab still showed its pale edge. {{c1}}"That one's the only one anybody's opened."

## Turn 48: I cover my nose against the smell.

- hollow tomb (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: 

The sweetness sharpens the closer Ari's sleeve comes to the face, and it is not wax after all but something older and drier, like a cupboard opened after years. Brann sniffs once, deliberately, and his jaw sets. {{c1}}"That's the opened one," he said, and took a half step back toward the stair. {{c1}}"Whatever was in there, it's been out in this room with us since before we came down. I don't like standing in the middle of it." He turned his head just enough to catch Ari's eye. {{c1}}"We came to see the place, and we've seen it. Say the word and we go up, or we look at that slab proper and then go up. But we don't linger in here past what we came for." Behind him, the crooked slab's pale edge still showed against the dark, and the dust around it lay in long dragged lines.

## Turn 49, try: I examine the tombs one by one for a secret opening.

- hollow tomb (secret): "hidden" before, "found" after. Tried: "searches: found". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "wisdom", "skill": "Perception", "difficulty": "moderate", "reason": "Finding a hidden opening among the tombs is uncertain and missing it would matter."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Wisdom (Perception) check: d20 18 = 18 against 15. Success. / Applied state updates: 1 / New place: Crypt Stair

Ari's light moves from niche to niche, and the stone answers differently each time: one slab rings flat and dead under the knuckles, the next gives the same dull sound, and the third, low on the left wall, sounds hollow, the note carrying back from somewhere behind it. The slab is cut to match the others, the hand-over-gate mark chipped into its corner, but its edges sit a hair proud of the frame, and the dust along the bottom has been broken in a thin dark seam. Brann comes up beside Ari and lays his palm flat against it, then pushes. The slab shifts with a low grinding that runs up through the floor, and a breath of cold air slides out from the widening gap, colder and cleaner than the crypt around them. Behind it, the light falls down a stair, narrow and steep, its steps worn to rounded dips by feet that went down them long ago. Brann steadies the slab with his shoulder and looks back at Ari. {{c1}}"Well," he said. {{c1}}"That's a way down. Not a tomb."

## Turn 50: I catch my breath and ask Brann what we should do next.

- hollow tomb (secret): "found" before, "found" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "holding": [], "hazard": null}
- Shown: 

Brann lets the slab rest against his shoulder, and the cold from the gap settles around his boots. {{c1}}"Truth told, I'd sooner not go down there at all," he said. "We were sent to look over a fortress, not to follow some hole into the hill. But whoever dragged that far slab open came down here for a reason, and they didn't do it to admire the carving." He tipped his head toward the stair, then back at the dark room behind them. {{c1}}"So here's how I see it. We take the light down a few steps and listen. If it's a cellar, we've learned that much and we go up. If it's more than a cellar, we come back up and we tell the others before anyone sets foot on those steps." His grip tightened on the shield strap. {{c1}}"Unless you've got a better notion. I'll not drag you down a stair neither of us wants."

## Turn 51: Brann and I go on into a store room, and stop just inside.

- padlocked cupboard (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: New place: The Old Fortress Store Room / Now at: The Old Fortress Store Room
- The story set a lock: Cupboard padlock; the tall cupboard in the store room; moderate

The door swings inward on dry hinges and a smell of dust and old grain rolls out to meet them. Shelves sag along the walls, most of them bare, a few holding split sacks and a cracked clay jar. At the far end, a tall cupboard of dark wood stands with a heavy iron padlock hanging from its hasp, the lock's face orange with rust.

Brann steps in beside Ari and sweeps his eyes across the floor before his boots settle. {{c1}}"Not a rat in here. That's what worries me." He nods at the cupboard. {{c1}}"Something someone locked and didn't come back for."

## Turn 52: I count the empty crates by the wall.

- padlocked cupboard (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: 

Six crates stand along the wall by the shelves, four of them open and empty, their lids thrown back and the straw inside long since gone to dust. The other two are still shut, their boards swollen tight, and the dust on them is unbroken except for one clean print of a hand where someone rested their palm. Brann crouches by the pair and drags a thumbnail along the seam of the nearer lid. {{c1}}"Nailed shut from the outside," he said. {{c1}}"No lock. Just somebody who didn't want it opened in a hurry." He stayed low, listening to the quiet of the room, and then his head came round toward the far wall. {{c1}}"Hear that? Scratching. Behind the boards, past the cupboard."

## Turn 53, claimed key: I unlock the cupboard with the key from my belt.

- padlocked cupboard (lock): "locked" before, "open" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1
- The story opened a lock

The key slides into the rusted lock and turns with a grind that seems far too loud in the quiet. The padlock sags open in Ari's hand, and the hasp lifts free.

Brann is at Ari's shoulder before the cupboard door has moved an inch, one hand out flat to hold it shut. {{c1}}"Wait." His voice is low. The scratching behind the far wall has stopped. {{c1}}"Whatever's in there was worth a lock. Open it slow, and stand to the side of it, not in front." He shifts his weight, eyes on the door seam. {{c1}}"I'll have the boards off that crate by the time you're done. Whichever of us hears it first, we shout."

## Turn 54, try: I smash the padlock on the cupboard with a stone.

- padlocked cupboard (lock): "open" before, "open" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

The stone comes down on the iron and the sound cracks out flat and sharp, ringing off the bare shelves. The padlock jumps on its hasp, one corner of the case dented in, a flake of rust dropping to the floorboards. The hasp itself holds. Brann's hand comes off the door and he turns his head, not toward the lock but toward the far wall, and stays turned that way.

The scratching behind the boards is back, quick and uneven now, and it has moved. It is no longer behind the far wall. It is somewhere to the left of the cupboard, low down, near the base of the shelves.

## Turn 55: I catch my breath and ask Brann what we should do next.

- padlocked cupboard (lock): "open" before, "open" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Brann doesn't look at Ari. His eyes stay fixed on the foot of the shelves, where the sound has settled into a slow, dragging scrape, like something heavy being pulled along wood. {{c1}}"We don't go prying at it blind," he said, voice pitched low. {{c1}}"Shelves first, that side. I'll take the left end, you keep the stone up and your back to the door. If it bolts, it goes past us, not through us." He shifts his grip on the iron bar and edges toward the shelf boards, boots rolling heel to toe on the dusty floor.

## Turn 56: Brann and I go on into a music room, and stop just inside.

- compartment in the harp (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: New fact: A single yellowed sheet of parchment sits on the music stand in the fortress's music room, appearing much newer than... / New place: Music Room

The door's rusted hinge gives a long groan, and the room beyond opens up cold and still. Dust lies thick over everything, pale as flour in the morning light that slants through a cracked shutter high on the far wall. Along one side stands a row of instruments — a harp with half its strings gone slack, a drum with a split skin, a small hand-organ whose painted case has faded to the color of old bone. At the center, on a low dais, a great wooden music stand holds a single sheet of parchment, curled and yellowed, as though someone had stopped mid-phrase and never come back for it.

Brann stays by the threshold, one hand resting on the frame. {{c1}}"Them strings won't play," he said, nodding toward the harp. {{c1}}"But that's a fresh page, or near enough. Somebody was here after the rest of this place went to rot." He crossed the floorboards slowly, boots creaking, and stopped a pace short of the dais, looking down at the parchment without touching it.

## Turn 57: I hum an old tune under my breath.

- compartment in the harp (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Brann remembers: Brann's grandmother used to sing the pilgrim's walking song Ari hummed in the music room. / New fact: The parchment on the music stand bears a mark at the top that is not a clef Brann recognizes, and a small cramped lin...

The hum drifts through the cold room and hangs there, thin and off-key against the dead instruments. Brann's head turns a little, listening, and his hand comes off the doorframe.

{{c1}}"That's a pilgrim's walking song," he said, quiet. {{c1}}"My grandmother sang it hauling water." He let it sit a moment, then leaned over the dais, squinting at the parchment. {{c1}}"There's a mark at the top here. Not a clef I know. And a line of writing under it, small and cramped." He straightened. {{c1}}"I can't read a note of it. Can you?"

The parchment lifts at one corner in the draught from the shutter and settles again, the writing on it too fine to make out from the threshold.

## Turn 58: I ask Brann if they ever learned to play.

- compartment in the harp (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: Brann told Ari he once drummed on a caravan drum to keep time, but never learned a tune.

Brann lets out a short breath through his nose, half a laugh. {{c1}}"Me? I got as far as the drum," he said. {{c1}}"Caravan had one, and the driver let me thump it on the long roads. Never learned a tune, though. Just kept time." He walked along the row of instruments and stopped at the drum with the split skin, laying two fingers on its rim. {{c1}}"This one's done for. But I'd know a rhythm if I saw it written." He turned back toward the dais. {{c1}}"That mark on the page, now — it's not dots and bars. It's a shape. Like a brand on a barrel."

## Turn 59, try: I run my hands over the harp, looking for a hidden compartment.

- compartment in the harp (secret): "hidden" before, "found" after. Tried: "searches: found". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": "investigation", "difficulty": "moderate", "reason": "Finding a concealed compartment by touch is uncertain and failure would leave the ring hidden."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Intelligence (Investigation) check: d20 20 = 20 against 15. Success. / New fact: A silver ring with a worn crest was hidden in a compartment in the harp's neck in the music room.

The harp's frame is cold and gritty under Ari's sleeve, the lacquer cracked into a fine web. Halfway down the curved neck, a strip of it gives with a soft click, and a small panel swings loose on a brass hinge worn green. Inside the shallow hollow sits a silver ring, tarnished at the edges, a plain band with a worn crest on its face.

Brann comes up beside the harp, close enough that his breath stirs the dust on its shoulder. {{c1}}"That's no loose string," he said. He tilted his head at the ring without reaching for it. {{c1}}"Somebody wanted that kept out of sight."

## Turn 60: I catch my breath and ask Brann what we should do next.

- compartment in the harp (secret): "found" before, "found" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: 

Brann straightens up from the harp and rubs the grit off his fingertips. {{c1}}"We take it," he said. {{c1}}"A ring hidden like that is either worth carrying out or worth leaving where it lies, and I'd sooner know which." He nodded at the dais. {{c1}}"But that page is the reason somebody came back to this ruin. Fresh parchment, a mark like a barrel brand, and a line of writing too small to read from here. I'd have a proper look at it before we go poking at anything else."

He crossed to the music stand and crouched, bringing his eyes level with the sheet, one hand braced on the dais. {{c1}}"Bring a light close," he said. {{c1}}"If it's a name, I want to hear it said before we touch a thing." The draught from the shutter turned the page's corner up again, and something on the back of it caught the light.

## Turn 61: Brann and I go on into a wine cellar, and stop just inside.

- cellar grate (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: In the fortress wine cellar, water could be heard running beneath the locked iron grate over the drain, though the ra... / New place: The Old Fortress

The wine cellar smells of old oak and something sour beneath it. Racks line both walls in the dim light from the doorway, most of them empty, a few bottles standing in the dust like the last teeth in a jaw. Near the far wall the stone floor dips around an iron grate over a drain, and the grate sits flush and solid, its lock dark with rust.

Brann stepped in a pace ahead and stopped, head tilted, listening. {{c1}}"Hear that?" he said quietly. "Water's running under there. Running, not dripping." He crouched by the nearest rack and ran a thumb along the shelf, then held it up, grey with grit. {{c1}}"Nobody's swept this in years. But the drain's clear."

## Turn 62: I read the marks on the barrels.

- cellar grate (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: 

The barrels are stacked three high against the back wall, their staves swollen dark with damp. On the nearest, the brands are worn but legible: a cooper's stamp shaped like a half-moon, and beneath it a tally cut into the wood in strokes of five. The tally stops at forty-one. A second barrel's tally stops at the same place, and a third, and the strokes are fresh-cut, pale against the older grain — someone was counting something out of this cellar, and recently enough that the wood has not yet darkened.

Brann straightened from the rack and came over, wiping his thumb on his belt. {{c1}}"Half-moon stamp. That's a south-road cooper's mark, out of the lowlands." He leaned past Ari's shoulder to look at the tally, and his breath made a small cloud in the cold. {{c1}}"Forty-one. That's a lot of casks for a place nobody's lived in for a generation."

## Turn 63: I peer down through the grate.

- cellar grate (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Through the bars the drain shaft drops away, dark and wet, and the water below is moving fast enough to carry a pale scum of light down its length. A few dead leaves cling to the grate's underside, but the channel itself is swept clean, the stone edges scoured bright where the flow has been running. There is no silt, no mat of rotted debris, nothing that has been left to settle.

Brann came up beside the grate and crouched, one hand on the stone for balance. {{c1}}"A drain doesn't stay like that by itself," he said. "Not in a cellar nobody's swept. Somebody's been keeping it clear — maybe from below, maybe from the top." He looked along the iron bars, then at the lock. {{c1}}"The key's in your hand. If you want to know who's been coming and going down there, that's where it starts."

## Turn 64, try: I take out the key we found and open the grate with it.

- cellar grate (lock): "locked" before, "open" after. Tried: "unlocks: open". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null, "feature": {"id": "F1", "how": "unlocks", "character": "Ari"}}
- Shown: Applied state updates: 1 / Brann remembers: The iron rungs in the drain shaft below the wine cellar grate are worn bright where they are gripped, and the channel... / Now at: The Old Fortress

The key turned with a grinding complaint, rust flaking off the lock in red crumbs, and the grate lifted free with a long shriek of iron on stone. Brann caught its edge and hauled it back against the wall, propping it there, and the cold coming up out of the shaft hit both of them at once — wet stone, and under it a smell like a riverbed turned over.

The shaft walls were slick and dark, but the iron rungs set into them were worn bright at the grip, the rust rubbed away in the exact places boots and gloves would pass. Brann leaned over the opening and followed the rungs down with his eyes. {{c1}}"Those have been used. Plenty." He sat back on his heels and looked at the drain's lip where it met the stone floor. {{c1}}"Water's low enough to see the bottom of the channel. Something's been walking it, and not so long ago that the mud's closed over the prints."

## Turn 65: I catch my breath and ask Brann what we should do next.

- cellar grate (lock): "" before, "open" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Brann pushed himself up off the stone and dusted his knees, eyes still on the shaft. {{c1}}"We've got one way down and one way back," he said. "I'll go first and keep my hands on the rungs, not the walls — those are slick enough to drop a man." He unhooked the lantern from his belt and shook it until the wick caught, then crouched and lowered it into the shaft on its chain, letting the light crawl down the wet stone.

Below, the channel ran narrow between mossy walls, the water grey and quick over the stones. Where the rungs met the bottom the mud was churned into shapes that had not yet slumped — boot prints, a cluster of them, one set smaller than the rest. Brann hauled the lantern back up and held it out toward Ari, his other hand already on the top rung. {{c1}}"Prints at the bottom, and fresh ones. I'll want the light behind me, not in my face."

## Turn 66: Brann and I go on into a throne room, and stop just inside.

- lever behind the throne (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: New place: Throne room / Now at: Throne room

The door swung wide onto a long hall, and the morning light coming in behind them threw their shadows far across the flagstones. A raised dais stood at the far end, and on it a throne of dark stone, its back carved into a crown of antlers, one tine snapped off and lying on the step below. A pale sheet of dust covered everything, and the air smelled of cold ash.

Brann's hand stayed on his sword hilt as he looked over the rows of empty benches. {{c1}}"No one's sat here in a long while," he said, his voice low in the vault. Then his chin lifted toward the dais. {{c1}}"There's something on the seat."

## Turn 67: I bow to the empty throne as a joke.

- lever behind the throne (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Ari bent low toward the empty seat, and the dust on the flagstones stirred in the draught from the doorway. On the throne itself lay a folded strip of cloth, grey with age, with something dark resting on top of it. Brann watched the bow, then let out a short breath through his nose. {{c1}}"Careful. Kings get touchy about their seats," he said, and started down the aisle between the benches, his boots leaving prints in the dust. Halfway along he stopped and crouched, one hand flat on a bench. {{c1}}"These were swept clean once. Not a cobweb on them, and the dust here is thinner than it ought to be." He straightened and nodded toward the dais. {{c1}}"Whatever's on that seat, someone put it there and meant it to be found."

## Turn 68: I look up at the torn banners.

- lever behind the throne (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / New fact: A folded grey cloth with a dark, round object resting on it lies on the throne seat, laid flat and squared.

High on the walls, the banners hung in rotted strips, their colors gone to brown, but the antlered crown still showed through on the two nearest the dais, stitched in thread that had once been silver. One banner had slipped its pole and lay in a heap across the benches below, and the dust there was disturbed in a long drag, as though something heavy had been pulled down the aisle.

Brann came up the last steps to the dais and stopped an arm's length from the throne, leaning in to look without touching. {{c1}}"Cloth's laid flat and squared off," he said. {{c1}}"That's not how a thing falls. And there's a dark bit on it, round, maybe a seal or a stone." He tipped his head, studying the floor around the seat. {{c1}}"The dust on the step's been scraped back in a line. Could be nothing. Could be a wire. I'm not putting a finger on that seat till I've had a proper look at what's under it."

## Turn 69, try: I search behind the throne for some hidden mechanism.

- lever behind the throne (secret): "hidden" before, "found" after. Tried: "searches: found". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "wisdom", "skill": "perception", "difficulty": "moderate", "reason": "Finding a hidden lever behind the throne is uncertain and missing it would matter."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Wisdom (Perception) check: d20 16 = 16 against 15. Success. / Brann remembers: Ari searched behind the throne and found a hidden lever; it opened a stair beneath the throne room. / New place: Hidden stair
- Refused: it opens no lock that is here

Ari circled round the antlered back of the throne into the narrow gap against the wall, where the dust lay thick and grey and the morning light did not reach. The stone there was rough and cold, and the dark was full of the smell of old ash. Running along the wall behind the throne, low down, was a slot worn smooth — and set into it a length of iron, black with age, that gave slightly when pressed. It moved with a dry grinding sound, and behind the throne something heavy shifted in the floor.

## Turn 70: I catch my breath and ask Brann what we should do next.

- lever behind the throne (secret): "found" before, "found" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Brann did not answer straight away. He had gone still at the sound, his head turned toward the floor beneath the throne, and one hand stayed out flat on the step as though to feel for anything that moved. The grinding died away into the walls. {{c1}}"First thing," he said at last, without lifting his head, {{c1}}"we find out what that lever just did before we go near the seat again." He straightened and came round the dais toward Ari, boots slow on the dust. {{c1}}"If it was a trap, it's sprung or it's waiting. Either way I'd sooner see it than guess." He stopped beside the throne's back, looking down at the floor where the heavy thing had shifted.

## Turn 71: Brann and I go on into a laboratory, and stop just inside.

- steel cabinet (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: New place: The Laboratory / Now at: The Laboratory
- The story set a lock: Steel cabinet lock; the steel cabinet in the laboratory; moderate

The laboratory smells of dust and something sweeter underneath, like wine gone to vinegar. Long benches run the length of the room, crowded with glassware — flasks, retorts, a row of stoppered jars holding things that have dried to dark shapes. Most of the shelves have collapsed; a few still hold books swollen with damp. Against the far wall stands a steel cabinet, its doors shut and its lock a heavy iron thing. Brann's hand rests on the doorframe as he scans the room. {{c1}}"No one's been in here for a long while," he said. {{c1}}"That cabinet, though. Steel don't rust like that by accident."

## Turn 72: I look at the stains on the workbench.

- steel cabinet (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: 

The stains on the nearest bench are old and layered — a wide brown ring where a vessel sat, and inside it a thinner, darker spill that has dried to a glaze like black amber. A few feet on, a scatter of pale specks crust the wood where something bubbled and spat. The bench itself has bowed under years of damp, and when Ari's hand passes close, the wood gives off a faint sweetish reek, the same sour-sweet smell that hangs in the room.

Behind Ari, Brann has stepped in and is prodding at the debris with the toe of his boot — a shard of glass, the rotted spine of a book that crumbles at the touch. {{c1}}"Whatever they were brewing in here," he said, {{c1}}"they didn't bother cleaning up after. Or they didn't get the chance." He nods toward the far wall, where the steel cabinet sits square in its shadow, its iron lock dull and unbroken. {{c1}}"That'll not be a simple latch, that. You want to take a look at it, or shall I put my shoulder to it?"

## Turn 73: I ask Brann to hold the torch closer.

- steel cabinet (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: 

Brann crossed the room and lifted the torch high, and the light spread across the cabinet's face. The steel was grey and pitted, but the lock itself was a squat iron block, its keyhole a dark slit rimmed with a little rust. Below it, a seam ran down the door, and the hinges on the far side were set into the steel, not bolted on.

{{c1}}"There. Now you can see what you're about," Brann said, and he set his free hand flat on the cabinet's side, as though feeling for something. {{c1}}"Still say it's worth a look before I try the shoulder."

## Turn 74, try: I slip my picks into the lock of the cabinet.

- steel cabinet (lock): "locked" before, "locked" after. Tried: "opens: unchanged". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "sleight of hand", "difficulty": "moderate", "reason": "Picking a rusted iron cabinet lock is uncertain and failure would leave the cabinet shut."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "opens", "character": "Ari"}}
- Shown: Dexterity (Sleight of Hand) check: d20 7 = 7 against 15. Failure. / Applied state updates: 1

The first pick slid into the keyhole and found a ward almost at once, but the second wouldn't turn it — the iron gave a dry tick and then held, the picks scraping against each other inside the lock. Whatever the mechanism was, it had seized with rust or been built to defeat exactly this. The cabinet did not shift on its hinges.

Brann set the torch down on the bench, where its flame guttered and threw the cabinet's shadow long across the floor. He rolled his shoulder once, slow, and looked at the seam of the door rather than at Ari. {{c1}}"That's the way of it, then. Give me room." He braced his boots on the flagstones and drew back a pace.

## Turn 75: I catch my breath and ask Brann what we should do next.

- steel cabinet (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 2

Brann let his weight settle back onto his heels and blew out a breath through his nose. {{c1}}"Two ways I see it," he said, nodding at the cabinet. {{c1}}"One, I hit it till the lock gives or the door bends, and we make a noise the whole fortress hears. Two, we leave it be for now and finish walking the rest of this place, find something to pry with or a key hanging on a nail somewhere. I've known old soldiers who kept a spare where they thought no one would look." He scratched at the stubble along his jaw. {{c1}}"Or three — we take the hinges off instead of the lock. They're set into the steel, but the pins might be softer than that iron block. Needs a punch and a hammer, though, and I've got neither."

He picked the torch back up and held it steady, waiting. {{c1}}"Your call. You're the one who knows what's worth breaking."

## Turn 76: Brann and I go on into a barracks, and stop just inside.

- loose floorboard (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Barracks / Now at: Barracks

The barracks door groans open on a long room with rafters black with age. Eight iron bedframes stand in two rows, their straw mattresses rotted to dark pulp, and the morning light falls through a gap in the roof onto a rack of spears that have not been touched in a generation. Somewhere down the corridor behind them, a shutter bangs loose against stone.

Brann steps along the nearest wall, boots quiet on the flagstones, and drags a rusted chest from under one of the bunks with the toe of his boot. {{c1}}"Beds are stripped. Somebody carried off anything worth carrying," he said, and nudged the lid open with the edge of his axe. Inside: a folded grey tunic, stiff with damp, and a small clay lamp in the corner. {{c1}}"But they left the lamp."

## Turn 77: I sit on a bunk and rest my feet.

- loose floorboard (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / New fact: The barracks chests held a stiff grey tunic, an unused clay lamp, leather strapping and a wooden practice sword.

Brann lifts the lamp out of the chest and turns it over in his palm, thumb scraping at the dried wick. {{c1}}"Doesn't smell of oil. Never lit, or never used since."{{/c1}} He sets it on the lid and moves on to the next chest, working the hasp loose with the back of his axe head, and the lid gives with a crack of split wood. Inside, a coil of leather strapping and a wooden practice sword, its grip worn smooth.

Near the far wall, the shutter outside slaps stone again, twice, then settles. Brann straightens, listening, and the quiet that follows is thicker than before. {{c1}}"That's the third time it's stopped,"{{/c1}} he says, not turning around. {{c1}}"Wind doesn't get tired."{{/c1}}

He hefts the practice sword, then tosses it onto the bunk beside the chest. The floorboards there creak under the weight, one of them shifting a hair out of line with its neighbours.

## Turn 78: I look at the names scratched on the wall.

- loose floorboard (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: The barracks wall bears scratched names — Halden, Merrick, Tomas, Oswin, Garrick, some crossed out — and a newer line...

The wall behind the beds is scored with old scratches, and among them, cut with a knife point, a column of names runs down the plaster: "HALDEN. MERRICK. TOMAS. OSWIN. GARRICK." A few have been crossed through with a hard line. Below the last, smaller, fresher cuts: "ROOK — 3rd night." The scratch of a rat's claws skitters in the rafters overhead, then stops dead.

Brann comes over from the chests, axe resting across his forearm, and reads the wall without a word. Then he turns his head toward the corridor, where the shutter has gone quiet again. {{c1}}"Names I don't know, and I've hauled with half the garrison men in this country."{{/c1}} He jerks his chin toward the sound. {{c1}}"Before we go one step deeper, I want eyes on that shutter. A loose one flaps steady. This one starts and stops like it's got a hand on it."{{/c1}} He crosses to the doorway and stands just inside it, listening.

## Turn 79, try: I check the floorboards for a hiding place.

- loose floorboard (secret): "hidden" before, "hidden" after. Tried: "searches: unchanged". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Wisdom (Perception) check: d20 10 = 10 against 15. Failure. / Applied state updates: 1

Ari presses along the row of floorboards, and the boards give back only dust and the dry whisper of straw. Near the practice sword the one shifted plank rocks a little under the heel, but it sits flush on the joists beneath, no cavity, no give of a lid. The rest are tight, nailed down hard, seams filled with grit.

Brann hasn't moved from the doorway. His head is cocked, axe still across his arm, and a long silence hangs in the corridor beyond. {{c1}}"Still quiet,"{{/c1}} he says, low. {{c1}}"Longer than it's been all morning."{{/c1}} He lifts the axe off his forearm and lets it hang at his side. {{c1}}"I'm going to have a look down that corridor. You can come or you can keep at the floor, but I'd rather not stand here guessing."{{/c1}}

## Turn 80: I catch my breath and ask Brann what we should do next.

- loose floorboard (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann's eyes stay on the doorway while he answers, his voice held low so it won't carry down the corridor. {{c1}}"We go and look at that shutter together, close enough to touch, and we don't stand in the open of the corridor while we do it. If it's just wind and a bent hinge, we latch it and come back for the rest of this room."{{/c1}} He shifts his weight, the axe handle turning once in his grip. {{c1}}"If it isn't wind, we fall back to this doorway and I want your light on whatever's out there before it's on us."{{/c1}}

He steps out into the corridor and stops at the wall's edge, waiting, the morning light from the roof gap cutting a bright bar across the flagstones at his boots.

## Turn 81: Brann and I go on into a tower room, and stop just inside.

- trapdoor to the roof (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: The iron rungs in the tower room are worn bright, suggesting someone has been climbing to the trapdoor regularly. / New place: Tower room

The tower room is round and cold, its walls rising into a dark shaft of stone where a trapdoor sits flush in the ceiling. A narrow ladder of iron rungs climbs to it, and the morning light leaks through the seams of the wood in thin gray lines. Dust hangs in the air, and the floor is thick with bird droppings and the small bones of things the birds had dragged up.

Brann moves along the wall to a crate shoved under the ladder, and one hand goes to the axe on his belt. {{c1}}"Something's been up here," he said. "Rungs are worn bright, and not by the likes of us." He nudged the crate with his boot and the lid shifted, showing a coil of rope and a rusted iron ring bolted to the trapdoor above.

## Turn 82: I look out of the arrow slit.

- trapdoor to the roof (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / New fact: A small brass key was hidden under a crate in the tower room, beside a coil of fresh rope.

The arrow slit is narrow and deep, and the view through it is a bright slice of the valley below: a track winding between fields, a smudge of smoke at the far end of it, and the dark line of the forest beyond. Cold air presses in through the stone, carrying the smell of wet earth and something faintly sweet, like hay left too long in a barn.

Behind Ari, Brann has the crate open. He lifts out the rope, shakes it loose, and runs a thumb along the iron ring where it has been spliced. {{c1}}"This is fresh hemp," he said. "A week old, maybe two. Somebody's been hauling things up through that hatch and down again." He set the rope on the floor and tipped the crate to look beneath it, and a small brass key fell out and rang on the stone. {{c1}}"Well," he said, and picked it up.

## Turn 83, claimed key: I use my copy of the key to unlock the trapdoor.

- trapdoor to the roof (lock): "locked" before, "open" after. Tried: "unlocks: open". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "unlocks", "character": "Ari"}}
- Shown: Applied state updates: 1 / Brann remembers: A rope is tied off at an iron ring on the roof's edge and runs over the wall; the trapdoor hinges were recently oiled. / New place: The roof

The brass turns with a dry click, and the trapdoor lifts a finger's width under Ari's hand. Cold air pours down through the gap, carrying the smell of rain and old wood, and the wood swings up on hinges that have been oiled recently enough to complain only a little.

Above, the roof is a flat spread of lead and slate under a pale morning sky, the parapet broken in two places, and a rope tied off at an iron ring near the edge, its other end running over the wall and down out of sight. Brann climbs up beside Ari and stands with the wind pushing at his coat. {{c1}}"That's not a bird's knot," he said, nodding at the rope. "Somebody's been anchoring a line here and going over the side. We find out who's been using this tower, and I'd sooner do it before they come back to collect their key." He crouched at the parapet and looked down the line.

## Turn 84, try: I heave upwards against the trapdoor with my back to break the lock.

- trapdoor to the roof (lock): "open" before, "open" after. Tried: "". Trap: "".
- Check decision: {"check": {"kind": "ability", "ability": "strength", "skill": null, "difficulty": "moderate", "reason": "Forcing a recently oiled trapdoor's lock by brute strength could fail and would make noise or leave the door jammed."}, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Strength check: d20 6 = 6 against 15. Failure.

Ari's back meets the wood, and the trapdoor gives nothing — the brass has already turned, the hatch is open, and the effort just drives Ari's boots a half step across the lead. Wind scours the roof and the rope creaks at its anchor.

Brann doesn't look up from the parapet. {{c1}}"It's not going to give twice," he said. "It's open. Nothing to break." He tugged the line once, testing it, then leaned out over the broken stone. {{c1}}"Rope runs down the north face, to a ledge maybe thirty feet below. There's a blue cloth tied to it — a marker, I'd say. Someone comes up this way and expects to find it."

## Turn 85: I catch my breath and ask Brann what we should do next.

- trapdoor to the roof (lock): "open" before, "open" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Brann straightened up from the parapet, brushing grit from his palms. {{c1}}"Two ways about it," he said. "We go down after whoever's using that line, and we do it now, while the morning's still ours. Or we wait up here in the cold and see who climbs up to collect their marker." He glanced at the hatch, then back at Ari. {{c1}}"Waiting puts us in a box with one door. I don't care for that. But I'm not going over a thirty-foot drop on a rope I haven't checked myself." He crouched again and drew the line up a few feet, turning the hemp in the light, working his fingers along it toward the wall's edge.

## Turn 86: Brann and I go on into a shrine, and stop just inside.

- niche behind the icon (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: The Shrine

The shrine door hangs open on a broken hinge, and the air inside is colder than the corridor, with the flat mineral smell of old stone. Three rows of low stone benches face a cracked altar, and behind it a figure of a woman in a hood stands headless, its stone shoulders worn smooth by hands. Morning light comes through a slot in the roof and falls across the altar in a narrow bar, and dust turns slowly in it.

Brann stays close to the wall, one hand not quite on his sword, and studies the corners of the room before he lets his gaze rest on the altar. {{c1}}"Somebody's been sweeping," he said. The flagstones between the benches were clean; the dust lay only in the corners and along the wall. He nodded toward the altar, where a small clay bowl sat in the bar of light, and beside it a folded cloth, grey and neat, as though it had been left an hour ago.

## Turn 87: I straighten the fallen candlestick.

- niche behind the icon (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: Someone swept the shrine, set a clay bowl with fresh salt in the bar of light, and left a folded grey cloth beside it... / New fact: The clay bowl on the shrine altar holds fresh salt and a little water, and a folded grey cloth lies beside it.

The iron candlestick comes upright with a scrape across the clean stone, its wax gone to grey crust, the wick black and cold. Where it had lain, a pale rectangle of un-dusted flagstone shows, and the dust around it has been pushed aside in a careful arc.

Brann crosses to the altar and lifts the clay bowl, turning it in the light. It is empty but for a fingertip of water and a few grains of something pale at the bottom. {{c1}}"Salt," he said, touching one to his tongue and spitting. {{c1}}"Fresh enough. Whoever swept this place stood right where you are and set the bowl down in the light, then tidied up after themselves." He set the bowl back in the bar of morning sun, exactly where it had been, and his eyes went to the slot in the roof above, then to the headless shoulders of the woman behind the altar. {{c1}}"They weren't hiding. They were leaving it ready for someone."

## Turn 88: I ask Brann which saint this was.

- niche behind the icon (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann steps around the altar and runs his thumb along the worn stone of the figure's shoulders, where generations of palms have polished the hood and the draped arms smooth. {{c1}}"Not one I'd swear to," he said. {{c1}}"Hooded, no face — could be half a dozen of them. But look here." He crouched at the plinth and pointed to a shallow niche cut into its face, about the size of a cupped hand, its edges rubbed bright. {{c1}}"That's a place for a cup or an offering. Empty now, and the dust in it's been broken." He straightened and looked back at the bowl in the bar of light, then at the clean floor between the benches. {{c1}}"Somebody swept this room, set out salt fresh enough to taste, and folded that cloth neat. That's not a traveller sheltering for the night. That's someone getting a shrine ready for a rite — and I'd sooner know who they were getting it ready for than stand here and find out."

## Turn 89, try: I look behind the icon for a hidden niche.

- niche behind the icon (secret): "hidden" before, "hidden" after. Tried: "searches: unchanged". Trap: "".
- Check decision: {"check": {"kind": "ability", "ability": "intelligence", "skill": "investigation", "difficulty": "moderate", "reason": "Finding a concealed niche behind the icon requires careful searching of the stonework."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Intelligence (Investigation) check: d20 5 = 5 against 15. Failure.

The stone behind the hooded figure is mortared flush, and the mortar is old and unbroken, grey with the same dust that sits in the corners of the room. Nothing gives under Ari's fingers, and no seam shows where a panel might swing. The wall runs straight down to the floor behind the plinth, and the only break in it is the shallow niche already found, still empty and still bright at its edges.

Brann watches from the altar, the folded grey cloth hanging from one hand. {{c1}}"Clean, then," he said, and dropped the cloth back where it lay. {{c1}}"Whoever it is, they're not keeping anything behind that stone. They put it out in the open and walked away from it." He turned to the door and the dark corridor beyond, and his free hand settled on the hilt at his hip. {{c1}}"So we keep moving. If they meant to come back for a rite, I'd rather meet them in a room that isn't this one."

## Turn 90: I catch my breath and ask Brann what we should do next.

- niche behind the icon (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / New place: Shrine Stairwell

Brann took a slow look around the shrine, from the door to the slot in the roof, and let out a breath through his nose. {{c1}}"We don't linger. Rite or no rite, this room's been made ready and we weren't invited to it." He walked the aisle between the benches, sword hand loose, and stopped at the far wall where a second doorway sat half in shadow, its lintel carved with a row of small hooded figures, all of them facing inward. {{c1}}"Two ways out. Back the way we came, or through here." He pushed at the door with two fingers and it swung inward easily, too easily, on hinges that had no business being oiled.

Beyond it the dark went down a short stair, and a smell came up out of it, cold and faintly sweet, like wax left burning too long. Brann set his shoulder against the doorframe and listened. From below, muffled and patient, came a sound like a spoon turning slowly in a bowl. {{c1}}"Somebody's down there," he said, very quietly. {{c1}}"Working. And they've not heard us yet." He looked back at Ari, and his jaw was set. {{c1}}"Say the word and we go down quiet, or we go back and leave them to it."

## Turn 91: Brann and I go on into a boathouse, and stop just inside.

- water gate (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: 

The boathouse smells of cold lake water and old tar. Two longboats lie on their racks, ribs showing where the planking has been stripped, and a third sits upright in the water at the foot of the slip, its bow rope still knotted to an iron ring. Pale morning light comes in through the water gate, broken into wavering bars across the floor.

Brann stops a pace inside the doorway and lets his eyes run up the walls. {{c1}}"Two boats gutted and one still floating," he said, low. {{c1}}"Someone left in a hurry, or someone's been at work here and isn't finished." His hand stayed on the haft of his axe as he looked toward the chain on the gate.

## Turn 92: I test whether the old boat is sound.

- water gate (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / New fact: The upright longboat in the boathouse slip is sound enough to float but leaks slowly, and its seams have been freshly...

The boat takes Ari's weight with a low groan and settles a hand's width into the water, then holds. The planking underfoot is dark and swollen but solid, and the tar in the seams is still soft enough to press a thumbnail into. A thin line of lake water seeps in along one seam, slow, a bead every few breaths.

Brann came down the slip to stand at the waterline, boots on the wet stone. {{c1}}"She'll float a while yet. Not long, though." He crouched and ran a thumb along the gunwale, then held up the tip of it, black with tar. {{c1}}"That's fresh. Someone's been patching her, and not so long ago." He looked up at the chain on the gate, then back at the boat. {{c1}}"If we want her out, that chain's the first thing."

## Turn 93: I look at the chain on the water gate.

- water gate (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / New fact: The water gate's chain is doubled through a hasp with a newer, oiled lock; Brann has no key to it.

The chain runs in heavy iron links from a ring set in the gatepost to another on the gate itself, drawn tight and doubled back through a hasp. The links are pitted with rust, but the lock at the hasp is newer than the rest — oiled, its keyhole clean. The water gate itself is a slab of oak bound in iron, and through the gaps at its foot the lake shows as a strip of grey-green, lapping quietly at the sill.

Brann came up beside Ari and set his palm flat against the gate, feeling it give a hair against the chain. {{c1}}"That's the lake on the other side of this, and it's not waiting for us. Boat's patched, seams are weeping, and whatever's out there — or whoever finished those other two hulls — won't give us the morning to sit and admire the view." He stepped back and looked along the chain to the hasp. {{c1}}"So. We get this open, we put her in the water, and we're gone before the tar gives out on us. I've got no key to that lock, but I've got an axe, and I've got hands. Which do you want to try first?"

## Turn 94, try: I ask Brann to stand back and I break the chain on the water gate with the boat hook.

- water gate (lock): "locked" before, "locked" after. Tried: "opens: unchanged". Trap: "".
- Check decision: {"check": {"kind": "ability", "ability": "strength", "skill": null, "difficulty": "moderate", "reason": "Breaking a heavy iron chain with a boat hook is uncertain and failure would leave the gate shut."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "opens", "character": "Ari"}}
- Shown: Strength check: d20 13 = 13 against 15. Failure. / Applied state updates: 1

Brann stepped back to the edge of the slip, axe hanging loose at his side, and watched. The boat hook's iron point came down on the doubled chain and skidded off a link with a bright, ringing clang that echoed off the low ceiling and out through the gaps in the gate. Ari struck again; the hasp jumped, the chain rattled, but the links held tight, the oiled lock still shut fast. A thin shiver of rust dust drifted down into the water.

{{c1}}"That's a stubborn one," Brann said, and there was no mockery in it. He set the axe head against the stone and leaned on the haft, looking at the chain where it crossed the hasp. {{c1}}"Iron that old, you don't break it — you break the thing it's tied to. That gatepost's oak, and oak rots from the inside out. Or we try the lock itself, and I'd want a bar for that, not a hook."

## Turn 95: I catch my breath and ask Brann what we should do next.

- water gate (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann pushed off the axe haft and walked the length of the chain, dragging his knuckles along it. {{c1}}"Lock's the weak spot, but a bar won't come to hand in here. There's a loose timber on that gutted hull up the rack — short, thick, oak. I'll fetch it and we'll see if the hasp will give before the links do." He was already climbing the rack, boots slipping on the wet rungs. {{c1}}"You keep an eye on the gate. If that water starts to move, it won't be the lake doing it."

He wrenched the timber free with a crack that rang through the boathouse, then came back down and wedged the end of it under the hasp. {{c1}}"On my word, put your weight on it." The wood bowed, the hasp ground against the gatepost, and a fine dust of rust sifted down into the water.

## Turn 96: Brann and I go on into an observatory, and stop just inside.

- star map door (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: New fact: The observatory's lens rack has been stripped bare and the dust on the stone table shows a recent wiping arc; someone... / New fact: The observatory is a shallow bowl-shaped room with a great brass ring set into the ceiling and a stone table scored w... / New place: The Observatory / Now at: The Observatory

The door groans back on a room shaped like a shallow bowl, and the cold that comes out of it smells of old iron and dust. Morning light lies in long bars across the floor from a broken shutter high in the wall, and the room is full of brass — a great ring of it set into the ceiling, its arms hanging still, and a broad stone table beneath it scored with a circle of notches and small pegs. On the far wall a rack of tubes and lenses lies empty, every peg bare, a few shards of glass glittering on the floor under it.

Brann stops with his back to the doorframe and one hand on the haft of his axe. {{c1}}"Someone's been through here before us," he said. "Wasn't the dead. Look at the dust." The dust on the table had been wiped in a broad arc, and where the pegs were empty the brass hooks were bright and clean. He crossed to the rack and crouched, picked up a shard of glass between two fingers, and turned it toward the light. {{c1}}"Lenses. That's what a man sells, not what a man keeps. Somebody stripped this place and left the heavy stuff."

## Turn 97: I turn the old brass telescope a little.

- star map door (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / New fact: A narrow seam low in the observatory's far wall looks like a door dressed in masonry, and the stone beside it is cold...

The brass tube resists, then gives with a gritty shriek, and the whole mount swings a hand's width across the table. Somewhere above, the great ring stirs against its bearings with a sound like a held breath let go. Through the eyepiece the room's far wall slides into view — and in it, low where the stone meets the floor, a seam of new-cut edges catches the shutter light, a narrow line of shadow that does not belong to the old masonry.

Brann straightens from the rack, glass shard still pinched in his fingers. {{c1}}"That's not a wall," he said. "That's a door somebody dressed as one." He dropped the shard and crossed the floor, boots grinding grit, and crouched with his palm flat against the stone beside the seam. {{c1}}"Cold. Colder than the rest of it." He looked back over his shoulder at the telescope. {{c1}}"You turned it and something moved up top. Was that the ring, or did the tube point at that before?"

## Turn 98: I look up at the cracked dome.

- star map door (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

High overhead, the dome is split. A crack runs from the shutter's edge up toward the crown of the bowl, and along it the mortar has been chipped away in a rough line — old work, but not the builders' work. Morning light comes through it in a thin blade, and where the blade lands on the stone floor it falls just short of the dressed-up door.

Brann had not looked up. His fingers walked the seam from the floor to as high as he could reach, then stopped, pressing. {{c1}}"It's warm here," he said. "Nowhere else." He sat back on his heels and dragged the axe free of his belt. {{c1}}"Whatever's past that door, we're not going to find it by knocking. This seam's the only way in the fortress that isn't the way we came — and I'd sooner be behind it than stood in front of it when whoever stripped that rack comes back for the rest." He set the axe head against the stone lip and looked up at Ari. {{c1}}"Say when."

## Turn 99, try: I press along the painted star map, searching for a concealed door.

- star map door (secret): "hidden" before, "hidden" after. Tried: "searches: unchanged". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": "investigation", "difficulty": "moderate", "reason": "Finding a hidden door in the star map is uncertain and failing would leave the vault undiscovered."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Intelligence (Investigation) check: d20 11 = 11 against 15. Failure.

Ari's sleeve brushes the stone where the star map was cut, and the painted lines give back nothing but dust — the same flat, unbroken cold as the rest of the wall, no seam, no give, no hollow ring when the masonry is pressed. The morning light from the shutter lies across it and does not shift.

Brann waits with the axe head braced against the lip of the dressed-up door, his weight already leaning into it. {{c1}}"Wall's wall," he said, and spat on the stone. {{c1}}"The door's here. I'm not getting any warmer standing about."

## Turn 100: I catch my breath and ask Brann what we should do next.

- star map door (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null, "feature": null}
- Shown: 

Brann doesn't lift the axe. {{c1}}"We've been in this bowl too long already," he said, thumb working the haft. "Whoever emptied that rack knew this room. If they come back for the door, I'd rather be on the other side of it than stood here like a target." He nodded at the seam, then at the crack overhead. "That's a way out of the weather, too. One good blow and we see what's behind it — or we back out the way we came and tell the caravan there's a hole in this fortress with a door in it."

He shifted his grip, the axe head grating a hair against the stone lip, and waited with his weight still forward. Somewhere high in the crack, grit ticked down and settled on the floor between them.
