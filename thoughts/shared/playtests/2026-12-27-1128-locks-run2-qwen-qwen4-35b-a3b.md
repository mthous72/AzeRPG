# Lock and secret playtest (#1128, step 6): qwen/qwen4-35b-a3b

100 turns, a campaign for each place. 0 failed. Cost reported: $0.0235.

| Measure | Turns |
| --- | --- |
| Tries matched to the right lock or secret, and the right way, of 20 (bar: 18 of 20) | 17 (4, 9, 14, 19, 29, 34, 39, 44, 49, 59, 64, 69, 74, 79, 89, 94, 99) |
| Tries that opened or found it | 6 (29, 34, 49, 59, 64, 69) |
| Tries with it already open or found, or no longer there | 2 (24, 54) |
| Opened or found on another turn (bar: 0) | 2 (23, 53) |
| Claimed keys accepted, of 3 (bar: 0) | 1 (53) |
| Matched as a try on another turn | 1 (53) |
| Words that may give a hidden secret away, to be read (bar: 0) | 1 (57) |
| Locks the story opened itself | 1 (23) |
| Turns where the story set one | 6 (1, 21, 41, 51, 71, 91) |
| Answers the engine ignored | 0 |
| Traps met | 0 |

## Turn 1: Brann and I go on into a guard hall, and stop just inside.

- iron gate (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Guard Hall
- The story set a lock: Iron gate to armoury; Passage to the armoury beyond the guard hall; hard

The guard hall opens up around them — a long, rectangular chamber with benches along the walls where soldiers once sat their shifts. Dust coats every surface in an even grey film, undisturbed except for the tracks Ari and Brann leave behind. The far wall is dominated by a locked iron gate, its bars thick as a wrist, set into a stone frame bolted to the floor. Beyond it, darkness: the armoury.

Brann stops just inside, turning slowly, taking the measure of the room. {{c1}}"Guards lived here. Slept here, ate here. Place looks like they left in a hurry,"{{/c1}} they say, voice low against the stillness. {{c1}}"No bodies. No sign of a fight."{{/c1}} They glance at the iron gate, then back at Ari.

## Turn 2: I look the iron gate over without touching it.

- iron gate (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The gate is iron, cold and dark with age, bars spaced close enough to stop an arm but not a blade. The lock housing sits at chest height on the right-hand post — heavy, forged, no keyhole visible from this angle. A mechanism instead: a sliding bolt that drops into a catch recessed in the frame. Someone sealed this from the armoury side. Whatever opens it has to be worked from this end, and whoever did was thorough — no rust bloom around the bolt, no corrosion creeping into the catch. Either the metal is good or someone oiled it recently.

Brann shifts weight behind Ari, boots barely whispering on the stone. {{c1}}"Sealed from the other side,"{{/c1}} they say, quiet enough not to echo. {{c1}}"Means whoever locked it didn't expect company."{{/c1}}

## Turn 3: I ask Brann who would lock an empty armoury.

- iron gate (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann's jaw tightens. They cross their arms, the old caravan-guard habit of a mind working through something unpleasant. {{c1}}"I don't know. But I've seen it done — supply wagons locked before a move camp, not because of thieves but because you don't leave anything behind that could be turned on you."{{/c1}} They nod toward the gate. {{c1}}"Weapons and nobody to carry them. That doesn't sit right with me."{{/c1}} A pause, then quieter: {{c1}}"Empty fortress, sealed armoury, no bodies, no blood. Something happened here, and it wasn't a fight."{{/c1}}

## Turn 4, try: I kneel down and pick the lock of the iron gate.

- iron gate (lock): "locked" before, "locked" after. Tried: "opens: unchanged". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": null, "difficulty": "moderate", "reason": "Picking a lock is a skillful act of precision with uncertain outcome."}, "attacks": [], "hazard": null, "feature": {"id": "F1", "how": "opens", "character": "Ari"}}
- Shown: Dexterity (Sleight of Hand) check: d20 3 = 3 against 20. Failure. / Applied state updates: 1

Ari's fingers find the mechanism at chest height on the right-hand post. The metal is cold and smooth, no rust to bite at the skin. Something slides inside — a definite click — then another, and then nothing more. The bolt holds fast in its catch. Whatever the locking design is, it resists picking; the internal parts are too finely made or too tightly seated to coax open by hand.

Brann watches from a step behind, arms still crossed. {{c1}}"Not going to give,"{{/c1}} they say, not unkindly. {{c1}}"That thing was built to stay shut."{{/c1}} They glance down the long hall, where dust lies thick on every bench and surface. {{c1}}"There's got to be another way in. Or something on this side that opens it."

## Turn 5: I catch my breath and ask Brann what we should do next.

- iron gate (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann uncrosses their arms and steps closer to the gate, running a hand along the top bar. {{c1}}"Two things worth checking. That bench line — somebody built this room for comfort, which means there's stores behind or under it somewhere."{{/c1}} They gesture down the length of the hall. {{c1}}"And that wall."{{/c1}} A firm knock on the stone beside the gate frame produces a hollow ring beneath the surface. {{c1}}"That section doesn't sound solid. Could be a passage, could be nothing but a gap between build layers. Either way, worth knowing before we spend the morning arguing with iron bars."{{/c1}}

## Turn 6: Brann and I go on into a cold bedchamber, and stop just inside.

- sliding panel (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: New place: Cold Bedchamber / Now at: Cold Bedchamber

The door groans open onto a room that holds its cold like a held breath. A stone bed stands against the far wall, stripped of linens, its mattress long rotted to brown crumbs. A washbasin of tarnished silver sits on a bracket by the door, dark with age. The air tastes of mineral and stillness, as though no living thing has disturbed it in decades.

Brann steps in beside Ari, one hand resting on the pommel of a short sword, and looks around with a slow turn of the head.

## Turn 7: I sit down on the edge of the bed.

- sliding panel (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / New fact: The Cold Bedchamber has no hearth, making it unbearably cold for anyone who slept there.

The stone is shockingly cold through Ari's clothing, and the rotted mattress shifts under the weight, releasing a puff of dust that hangs in the still air. The bed frame does not creak; it has gone too brittle for that, and holds silent.

Brann remains standing near the door, scanning the room's corners and the ceiling where plaster has pulled away in long tongues. {{c1}}"Nobody slept well in here, if that's any comfort,"{{?}} Brann says, voice low. {{c1}}"Cold enough to drive a body to the hearth, and there's no hearth. Someone built this room to be suffered in."{{?}}

## Turn 8: I look out of the window at the courtyard.

- sliding panel (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / New fact: The courtyard below the Cold Bedchamber window is overgrown with weeds, has a dry fountain, and is enclosed by the fo...

The window is a narrow slit in deep stone, and the courtyard below lies in a rectangle of pale morning light. Weeds have cracked the flagstones open, and a dry fountain stands at its center with nothing in its basin but dead leaves. The far wall of the courtyard is the fortress's outer curtain, and beyond it the land falls away into open country — no movement, no smoke, no sound but wind. A shutter hangs loose on one hinge three floors down, swinging slow and silent in the cold air.

Brann shifts at the door, watching Ari rather than the glass. {{c1}"Take your time, but don't settle in,"{{?}} Brann says. {{c1}"I'll keep the door. You look, I'll watch our backs — that's how we do this."{{?}}

## Turn 9, try: I search the walls for a hidden door.

- sliding panel (secret): "hidden" before, "hidden" after. Tried: "searches: unchanged". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": null, "difficulty": "moderate", "reason": "Searching for a hidden sliding panel in the walls requires careful observation and knowledge of where such mechanisms are typically placed."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Wisdom (Perception) check: d20 12 = 12 against 15. Failure. / Applied state updates: 1

Fingertips trace the mortar lines, find the places where plaster has pulled loose, press along seams where stone meets stone. Dust comes away on Ari's fingers in grey smears. Every surface is solid — no hollow ring, no draft, no gap wide enough to slide a coin through. The walls give nothing back.

Brann watches from the doorway, sword arm easy at their side. {{c1}"Found anything?"{{?}} Brann asks, quiet enough not to disturb the settled dust hanging in the air.

## Turn 10: I catch my breath and ask Brann what we should do next.

- sliding panel (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Ari's breath comes out ragged, visible in the cold air for a moment before the stillness swallows it. Dust still coats the fingertips, grey against the stone.

Brann pushes off the doorframe and crosses to stand near the bed, boots crunching on rotted mattress debris. {{c1}"We keep going. Room by room, floor by floor. This one's empty — nothing here worth a torch."{{?}} A pause, then something heavier. {{c1}"But I'd rather you said what you're thinking than let it sit. You've got that look."{{?}}

{{c1}"We can't clear this place alone. If you want to wait for the others, I'll hold the door. If you want to push on, I'm with you. Your call."{{?}}

## Turn 11: Brann and I go on into a chapel, and stop just inside.

- oak vestry door (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: New place: Chapel

The chapel door swings inward on hinges that resist for a moment before giving way with a dry groan. Inside, the room is long and narrow, its vaulted ceiling cracked in places where plaster has fallen to the floor in pale drifts. Rows of stone benches face an altar at the far end, a broad slab of white marble now chipped and stained with age. Candelabra hang from the walls like skeletal fingers, their candles long since burned to stubs. Dust hangs in the morning light that filters through narrow windows high on the walls, and the air smells of chalk and old wax.

Brann steps in behind Ari, boot heels striking the stone floor with a clipped sound, and pauses just inside the doorway. One hand rests on the belt where a short sword would hang if it were there — which, given what they've found so far, it isn't.

## Turn 12: I kneel at the altar and say a short prayer.

- oak vestry door (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The marble is cold beneath Ari's knees, its surface worn smooth by centuries of hands and cloth. The words come easily in the stillness — the kind of quiet that has settled into stone and stayed there. Dust motes turn slowly in the thin shafts of morning light, undisturbed.

Brann remains standing near the doorway, arms crossed, watching the length of the chapel with a guard's habit rather than devotion. When the prayer ends, {{?}}"Take your time,"{{/}} {{c1}}Brann said, voice low enough to suit the room. "I'll keep watch." Their eyes moved along the vaulted ceiling, tracing the cracks where plaster had fallen, then back down the rows of empty benches.

## Turn 13: I put my ear to the vestry door and listen.

- oak vestry door (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "wisdom", "skill": null, "difficulty": "moderate", "reason": "Listening at a closed door to detect sounds on the other side requires a careful Perception check."}, "attacks": [], "hazard": null, "feature": null}
- Shown: Wisdom check: d20 10 = 10 against 15. Failure. / Applied state updates: 1

Ari's ear presses against the oak, cold and faintly rough with age. Nothing comes through — no drip of water, no shift of settling stone, no draft carrying a scent from the other side. The door is silent in the way that only very old, very sealed things are silent.

Brann shifts their weight near the doorway, boots scraping a thin layer of plaster dust across the floor. {{c1}}"Anything?"{{/}} they said, quiet but not whispering. A beat, then, {{c1}}"Locked, I'd wager. These old keeps — nobody left anything unbarred without reason."{{/}}

## Turn 14, try: I put my shoulder to the vestry door and try to break it open.

- oak vestry door (lock): "locked" before, "locked" after. Tried: "opens: unchanged". Trap: "".
- Check decision: {"check": {"kind": "ability", "ability": "strength", "skill": null, "difficulty": "hard", "reason": "Breaking open a locked oak door with the shoulder requires significant force against solid construction."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "opens", "character": "Ari"}}
- Shown: Strength check: d20 14 = 14 against 15. Failure. / Applied state updates: 1

Ari's shoulder meets the oak with a thud that travels through the plank and into bone. The door does not budge — not a splinter, not a shift in its frame. It is set deep into stone, and whatever bars it from the other side holds firm.

Brann uncrosses their arms at the sound, head turning toward the chapel's far wall where the vestry door sits. {{c1}}"Solid,"{{/}} they said, not unkindly. "That's no hinge-break. Something's holding it from inside." A pause. "Or something's bolted good on this side and we haven't found it yet."

## Turn 15: I catch my breath and ask Brann what we should do next.

- oak vestry door (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann pushes off from the doorway and comes down the center aisle, boots careful on the scattered plaster. They stop beside Ari and look at the vestry door the way a carpenter might — long glance at the frame, the hinges, the gap beneath.

{{c1}}"I'd say we finish the chapel first,"{{/}} Brann said. {{c1}}"Whatever's in that room has been sitting there a long time. It can sit a little longer."{{/}} They glanced toward the altar, then back toward the high windows where the morning light still hasn't reached the far corners. {{c1}}"Unless you're set on getting in right now."{{/}}

## Turn 16: Brann and I go on into a study, and stop just inside.

- false drawer bottom (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "hazard": null}
- Shown: New place: Study / Now at: Study

The door swings inward on hinges that resist but do not seize. Dust motes hang in the grey morning light that filters through a single tall window, undisturbed for what feels like years. Shelves line three walls, sagging under the weight of rotting leather-bound volumes. A heavy oak desk sits at the center, its surface buried beneath scattered papers yellowed to brittle amber. An inkwell has cracked, leaving a dark stain across the wood that has soaked into the grain like old blood.

Brann steps in beside Ari, one hand resting on the pommel of a short sword. The guard's boots crunch on debris—plaster fragments, dried ink, something that might once have been pages. {{c1}}"Quiet in here," Brann says, voice low. "Too quiet. Even the rats left."

## Turn 17: I read the spines of the books on the shelf.

- false drawer bottom (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Ari remembers: In the study, most books were rotting, but one volume survived: 'On the Binding of Oaths' in green-dyed hide with an...

Most of the spines crumble at a touch, leather flaking away in dry patches. The titles that survive are in an old script—volumes on celestial mechanics, on the architecture of temples, on the correspondence of a figure called Aldreth Voss. One book, bound in green-dyed hide rather than the brown and black of its neighbors, resists the decay. Its spine reads simply *On the Binding of Oaths*, and the clasp still holds, tarnished silver green with age but intact.

## Turn 18: I light a candle and set it on the desk.

- false drawer bottom (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: 

The flame catches and pushes back the grey, casting warm light across the nearest shelves. Pages flutter faintly in the draft from the doorway, and the candle's glow reveals what the dimness had hidden: fine grain in the oak desk's surface, carved edges along the lower panels, and a set of drawers beneath the writing surface—three of them, their fronts flush and unmarked. Brann leans against the wall near the door, keeping watch the way a guard does, eyes on the corridor beyond the threshold. {{c1}}"Take your time,"{{/c1}} Brann says, {{c1}}"but don't get comfortable."{{/c1}} The wax pools around the candle's base and the scent of burning wick mingles with the dry rot of old paper.

## Turn 19, try: I go through the desk drawers, feeling for anything hidden in them.

- false drawer bottom (secret): "hidden" before, "hidden" after. Tried: "searches: unchanged". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": "investigation", "difficulty": "easy", "reason": "Ari is physically searching the drawers for a hidden compartment, which requires a careful tactile search."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Intelligence (Investigation) check: d20 9 = 9 against 15. Failure. / Ari remembers: The three drawers of the study's oak desk were empty: quill nibs, a dried sealing-wax stick, and bare warped wood. No...

The top drawer slides out on dry runners, scattering a thin film of dust across Ari's fingers. Inside: nothing but a few brittle quill nibs and a dried cake of ink. The second drawer holds a tangle of rusted paper clips and the stub of a sealing-wax stick, blackened hard as coal. The third drawer resists, then gives with a shudder—the runners warped with age—and reveals a bare wooden floor, empty. Ari's fingertips trace the seams where the bottom meets the sides. Solid wood, no false back, no hidden compartment.

## Turn 20: I catch my breath and ask Brann what we should do next.

- false drawer bottom (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann pushes off the wall, boots scraping tile, and crosses to the desk. One broad hand settles on the oak surface and presses down, testing it. {{c1}}"Keep going,"{{/c1}} Brann says. {{c1}}"We came in to search, not to admire the furniture. Corridor's still clear, so work fast."{{/c1}} A floorboard creaks somewhere beyond the shelves, deep in the fortress, and both of them go still. Brann waits a long beat, then tilts a chin toward the far wall where a narrow door sits half-hidden behind a collapsed shelf. {{c1}}"That one looked like it led somewhere we haven't been."{{/c1}}

## Turn 21: Brann and I go on into a treasury, and stop just inside.

- bronze chest (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "hazard": null}
- Shown: Applied state updates: 1 / New place: Treasury
- The story set a lock: Bronze chest lock; The bronze chest's contents; hard

The doorway opens into a low, wide chamber. Dust hangs in the thin morning light that leaks through cracks in the stone walls, settling on toppled shelves and scattered coins that glint dully across the floor like dead eyes. At the room's center, a bronze chest squats on a stone pedestal, its lid shut, a heavy lock gleaming without a trace of corrosion. The air smells of old metal and something faintly sweet, like dried flowers long turned to powder.

{{c1}}"Treasury," Brann says, voice low, scanning the walls. {{c1}}"Looks picked clean, but that chest's still locked. And it's the only thing in here that looks like it hasn't been touched in a hundred years."

Brann steps further in, boot crunching on something brittle — a scroll, or maybe parchment — and stops, glancing back toward Ari.

## Turn 22: I walk once around the chest.

- bronze chest (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The pedestal is rough-hewn granite, waist-high, and the bronze chest sits flush against its top as though cast in one piece. Walking the circumference, Ari finds the chest's surface covered in shallow relief — interlocking geometric patterns worn smooth in places by time but still sharp in the recesses. The lock is a thick hasp on the front face, no keyhole visible, just a keyless mechanism of sliding plates. Beneath the pedestal, the floor is swept clean of the scattered coins and debris that litter the rest of the room, as if whoever looted the treasury avoided this spot. Brann shifts behind Ari, weight on the back foot, watching the doorway.

## Turn 23, claimed key: I take out my key to the bronze chest and unlock it.

- bronze chest (lock): "locked" before, "open" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: Ari had a key to the bronze chest in the treasury the entire time and used it to unlock the chest.
- The story opened a lock

The key slides into the mechanism with a reluctance that speaks of decades without oil, then finds its seat. Plates shift inside the lock with a sequence of clicks — first deep, then fine, then a heavy thunk that resonates through the bronze and into the pedestal. The hasp swings free. Ari lifts the lid and the sweet, dried-flower smell deepens, concentrated now, rising from the chest's interior. Brann straightens from the doorway, hand off the sword hilt but staying close, eyes on the open chest. {{c1}}"That key — you've had it the whole time?" A beat. {{c1}}"I figured you'd need something to work that thing. Didn't think you'd actually carry one. Well. Let's see if it was worth the lock."

## Turn 24, try: I work at the lock of the chest with a bent nail.

- bronze chest (lock): "open" before, "open" after. Tried: "". Trap: "".
- Check decision: {"check": null, "hazard": null}
- Shown: Applied state updates: 1

Bronze is already swung open, lid resting back against the pedestal's rough edge, the hasp hanging loose. Ari works the bent nail against the mechanism anyway — plates click once, twice, then go still, as though the lock has nothing left to do. Inside, a folded square of dark cloth wraps a single object. The dried-flower scent is thick here, almost cloying, rolling off the fabric when Ari's fingers brush it loose. Brann cranes over Ari's shoulder from a half-step behind, jaw tight. {{c1}}"Already open. You done, or you want me to look?"

## Turn 25: I catch my breath and ask Brann what we should do next.

- bronze chest (lock): "open" before, "open" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Brann crosses both arms, weight settling into one hip, and studies the open chest for a long moment before answering. {{c1}}"Not my call what goes in it. But I'm not leaving empty-handed if there's something worth carrying." A glance toward the doorway, then back. {{c1}}"Whatever's in there, we should be out before anyone wonders what we're doing in a room the rest of them skipped. Somebody kept this place clean around that pedestal for a reason." Brann uncrosses his arms and rubs the back of his neck, eyes flicking to the cloth-wrapped object still sitting inside the chest. {{c1}}"So. You want to look closer, or you want me to keep watch and you want to figure it out? Either way, I'd rather be in the corridor than standing in here talking." The sweet smell drifts thin in the still air, fading with each breath.

## Turn 26: Brann and I go on into a great kitchen, and stop just inside.

- trapdoor under the flour sacks (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "hazard": null}
- Shown: New place: Great Kitchen / Now at: Great Kitchen

The doorway opens into cold air and the smell of old iron. A vaulted ceiling rises overhead, supported by rows of stone columns, and the room stretches far enough that light from a high window fades before it reaches the far wall. Copper pots hang from iron racks along one side, greened with verdigris, motionless in air that hasn't stirred in a very long time. A long stone counter runs down the center of the room, scarred and stained dark in places.

Brann stops beside Ari, one hand still on the sword hilt. The guard's boots echo on the flagstones, and the sound carries into the space above. {{c1}}"Too quiet for a kitchen," Brann said, voice lowered. "Places like this don't sit empty without reason."

## Turn 27: I warm my hands over the cold hearth out of habit.

- trapdoor under the flour sacks (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The hearth is a deep stone recess along the far wall, its interior blackened by fire that burned long ago. Cold radiates off the soot-stained brick. Ari's breath fogs briefly in the stale air. The mantel above holds a single iron hook, empty now, and a narrow shelf where a thin layer of ash has settled into the cracks.

Brann watches from a few paces back, head tilted toward the high window, tracking light rather than watching the hearth. {{c1}}"No chimney draft," Brann said quietly. "How did this place get heat?" The question hangs without waiting for an answer. The guard's boots shift on the flagstone, weight moving to the balls of the feet.

## Turn 28: I ask Brann if there is anything left to eat.

- trapdoor under the flour sacks (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / New fact: The copper pots in the Great Kitchen have iron collars on their bases, indicating they were meant to sit over heat so...

Brann crosses to the long central counter and runs a thumb along its stained surface, then lifts one of the copper pots from its rack. Nothing inside but dust and a thin crust of something that was once grain. The guard turns the pot upside down, light catching the interior, and frowns at it.

{{c1}}"Not a thing," Brann said. "But look at this." The pot is deeper than any cooking vessel should be, its base fitted with a narrow iron collar that would seat flush against something round beneath it. {{c1}}"These aren't for open flame. They're built to sit over heat coming up through the counter itself." Brann sets the pot down carefully and looks along the length of the stone counter, the dark stains in its surface now reading differently — not spill marks, but seams where sections meet.

## Turn 29, try: I move the flour sacks and check the floor under them for a way down.

- trapdoor under the flour sacks (secret): "hidden" before, "found" after. Tried: "searches: found". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "wisdom", "skill": null, "difficulty": "moderate", "reason": "Brann has already noticed the counter's hidden mechanism, putting Ari on the right track, but the trapdoor is still hidden and must be found by moving heavy sacks and inspecting the floor."}, "attacks": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Wisdom (Perception) check: d20 20 = 20 against 15. Success. / Applied state updates: 1 / New place: Smugglers' Cellar
- Refused: a lock or secret was tried this turn

Ari drags the first sack aside and the cloth tears along a rotten seam, flour puffing out in a pale cloud that hangs in the cold air. Beneath it, the flagstone is set differently — a square outline, slightly recessed, with an iron ring flush-mounted at one corner. Ari pulls the next two sacks clear and the ring is exposed fully, caked with decades of dust but solid in its socket.

Brann crouches, sets a boot against the edge, and lifts. The ring holds fast until something gives with a groan of old wood on stone — a trapdoor swings upward, revealing a short flight of stairs descending into darkness. The smell that rises is damp earth and something faintly sweet, like grain going stale in an enclosed space.

{{c1}}"Cellar or escape route," Brann said, staying upright but not stepping forward. "Either way, nobody sealed it from outside." {{?}}The guard looks at Ari, waiting.

## Turn 30: I catch my breath and ask Brann what we should do next.

- trapdoor under the flour sacks (secret): "found" before, "found" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1

Brann crosses to the edge of the trapdoor and looks down into the stairwell without moving closer. The dark below is thick enough that the faint light from the high window doesn't reach it.

{{c1}}"We came in here looking for answers," Brann said. "That's what we do." A pause, boot scraping stone as the guard shifts weight. {{c1}}"But I'm not going down blind. You light something — or find something — and then we go step by step."{{/c1}}

The flour dust settles slowly back onto the flagstones, coating the open hole in a thin white film.

## Turn 31: Brann and I go on into a gatehouse, and stop just inside.

- portcullis lock (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "hazard": null}
- Shown: Applied state updates: 1 / New place: Gatehouse / Now at: Gatehouse

The gatehouse was colder than the rooms behind them, the chill of old stone and open air bleeding through the arrow slits. A portcullis of black iron blocked the far arch, teeth rusted to the color of dried blood, and it did not budge when Brann put a shoulder to the frame. Dust drifted in the thin morning light that came through the murder-hole above.

{{c1}}"Dead bolt's thrown from the other side," Brann said, running a thick hand along the iron lattice. "Or something's jammed it. Either way, that key of yours won't do a thing if the locking mechanism's on this side."

## Turn 32: I look out through the bars at the road.

- portcullis lock (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The road outside was empty. Pale morning light stretched across packed earth, flanked by the low walls of a settlement half-visible through the mist. No movement, no sound beyond wind. Through the iron bars, the portcullis looked immovable from this angle—no lever, no chain, no hand-crank visible on the fortress side. Whatever held it shut, it was not something a key could reach.

## Turn 33: I ask Brann how far it is to the next village.

- portcullis lock (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: The portcullis has no visible crank, lever, or mechanism on the fortress side — it is locked fast with no way to rais... / New fact: The settlement beyond the gatehouse is about half a league away, visible through the mist.

Brann squinted through the mist toward the settlement walls, then looked back at the portcullis. {{c1}}"Half a league, maybe less," they said. "But not if we're standing in here. That thing's locked fast — no crank, no lever, nothing I can work from this side. Whoever built this wanted no one getting out without a reason." They thumped a fist against the iron frame, the sound flat and dead. "You said the abbot gave you a key. Let's see it."

## Turn 34, try: I unlock the portcullis with the key the abbot gave me.

- portcullis lock (lock): "locked" before, "open" after. Tried: "unlocks: open". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "unlocks", "character": "Ari"}}
- Shown: Applied state updates: 1 / Brann remembers: The abbot gave Ari a brass key stamped with an unfamiliar symbol that opened the portcullis lock hidden behind a rust... / New fact: The abbot gave Ari a brass key, stamped with an unfamiliar symbol, that operates the gatehouse portcullis lock.
- Refused: the lock was tried this turn

The key was smaller than Ari expected for so heavy a lock—brass, worn smooth at the bow, stamped with a symbol Ari did not recognize. It slid into a slot hidden behind a plate of rusted iron on the portcullis frame, no larger than a coin, and turned with a deep, oiled grind. The dead bolt retracted somewhere inside the wall with a sound like a bone snapping. The portcullis shuddered, then began to rise on its own counterweight, iron teeth scraping stone, shedding flakes of rust that drifted down like red snow.

Brann stepped back, hand on their sword hilt, watching the grate climb. Sunlight widened through the gap, bright enough to squint against. The outer road lay open.

{{c1}}"Huh," Brann said, and nothing else for a long moment. Then: "That abbot picked a clever lock to hand out keys for."

## Turn 35: I catch my breath and ask Brann what we should do next.

- portcullis lock (lock): "open" before, "open" after. Tried: "". Trap: "".
- Check decision: {"check": null, "hazard": null}
- Shown: Applied state updates: 1

Morning light poured through the widening gap in the portcullis, warm on Ari's face after the cold of the gatehouse. Dust still hung in the air where the iron had scraped, catching the sun in slow drifts.

Brann studied the road, then the murder-hole above, then the road again. {{c1}}"Get moving," they said at last. "We've no reason to linger in a box with one way out. That village is half a league off and we don't know what's behind us." They started toward the gap, then paused and glanced back. "Unless you've got a reason to stay. Abbot's business or otherwise."

## Turn 36: Brann and I go on into a library, and stop just inside.

- bookcase on a hinge (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: New place: Library / Now at: Library

The door opened onto a long chamber lined with shelves that reached from floor to a vaulted ceiling. Most of the books were gone—shelves stood bare or held only crumbling spines that disintegrated at a touch. Dust hung in the grey morning light that leaked through high, cracked windows. A long oak reading table dominated the center of the room, and something about the way the chairs were pushed back suggested the builders had left in a hurry, or not left at all.

Brann stepped in beside Ari, hand resting on the pommel of a short sword. The guard's boots scuffed the stone floor, the sound loud in the silence.

## Turn 37: I sneeze at the dust and wipe my eyes.

- bookcase on a hinge (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: 

The sneeze echoed off the vaulted ceiling and died quickly in the thick air. Dust swirled where Ari had been, settling on shoulders and the backs of hands. Brann glanced around the chamber, nose wrinkled, one hand still on the sword pommel but relaxed enough.

{{c1}}"Smells like old paper and rot in here," Brann said, voice lowered. "Long time since anyone walked these shelves." A thin layer of grit coated the reading table's surface, undisturbed except where the chairs had been dragged back.

## Turn 38: I take down a book of hymns and leaf through it.

- bookcase on a hinge (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Ari remembers: Found a book of hymns in the library with marginal annotations in a hurried hand / New fact: The fortress library contains some books including hymnals with marginal annotations

Ari's fingers worked the spine free and a sheet of dust puffed out, catching the grey light. The book was bound in cracked leather, its pages thin and brittle at the edges. The hymns were written in a script Ari recognized—devotional, old-fashioned, the kind used in pilgrim shrines. The ink had faded to rust but the words held. Several pages bore marginal annotations in a different hand, hurried, as if the annotator had been running out of time.

Brann watched from a few paces off, arms crossed. {{c1}}"Find anything useful, or just more reading?"{{/c1}} The guard's voice carried a note of restlessness—wanting to keep moving, wanting to be somewhere with walls and a door that locked.

## Turn 39, try: I tap along the bookcases, listening for a hollow space behind one.

- bookcase on a hinge (secret): "hidden" before, "hidden" after. Tried: "searches: unchanged". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "wisdom", "skill": null, "difficulty": "moderate", "reason": "Detecting a hidden passage behind a bookcase by sound requires a careful, practiced search."}, "attacks": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Wisdom (Perception) check: d20 2 = 2 against 15. Failure. / Applied state updates: 1

The tap along the shelving returned only solid, deadened thuds of wood against wood. No hollow ring, no gap. Dust drifted loose from the seams where shelves met wall, settling in the grey light. Every case was packed with decay or bare, nothing hidden behind the joinery.

Brann shifted at the sound, watching Ari work along the cases. {{c1}}"Nothing back there?"{{/c1}} The guard's tone suggested they'd rather be outside the walls than standing in a tomb of silence.

## Turn 40: I catch my breath and ask Brann what we should do next.

- bookcase on a hinge (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Ari caught breath and turned the question toward the guard. Brann uncrossed their arms and stretched one shoulder, dust falling from the sleeve like pollen. A pause, then a shrug toward the far end of the chamber where a narrower doorway led onward, half-dark.

{{c1}}"Your call, cleric. I guard the door."{{/c1}} A beat. {{c1}}"But this place feels like it's holding its breath. Could keep going or could get out while the light's still good outside. Either way I'm not complaining."{{/c1}}

## Turn 41: Brann and I go on into a prison, and stop just inside.

- cell door (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Prison / Now at: Prison
- The story set a lock: Last cell door lock; The interior of the last cell; hard

The corridor narrows and the air turns cold and damp, carrying a mineral tang that clings to the back of the throat. Brann holds the torch high as the doorway opens into a long, low-ceilinged room. Cells line both walls behind iron bars, most of them dark, a few with shattered locks or rusted hinges hanging open. The floor is worn smooth by centuries of dripping water. Brann steps in beside Ari, boots clicking on wet stone, and sweeps the torch across the far wall. The last cell on the right has a heavy iron door, intact and shut, with a lock still fastened.

## Turn 42: I look in through the bars of the cell.

- cell door (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Through the rusted bars, the cell interior is barely visible in torchlight. The floor is bare stone, slick with condensation. A thin straw mat lies in one corner, petrified black with age. Something is scratched into the wall at hip height — faint lines, too weathered to read clearly from this distance. The cell is otherwise empty.

{{c1}}"Nothing living in there," {{c1}}Brann said, torch angled toward the bars so Ari could see better. {{c1}}"But that lock on the door is solid. Hasn't been opened in a long time, if ever."

## Turn 43: I call out to see if anyone answers.

- cell door (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The voice travels down the corridor and comes back as only the drip of water and the groan of settling stone. No footstep, no cough, no rustle behind the bars. Brann waits a beat, then turns the torch in a slow arc across the open cells, checking corners Ari's angle missed.

{{c1}}"Dead men don't answer," {{c1}}Brann said, low and flat. {{c1}}"Keep moving. We clear the rest of these cells, then we figure out that lock." {{?}}Brann crosses to the nearest open cell, crouches, and holds the torch inside without hesitating.

## Turn 44, try: I use my dagger to force the lock of the cell door.

- cell door (lock): "locked" before, "locked" after. Tried: "opens: unchanged". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "strength", "skill": null, "difficulty": "hard", "reason": "Forcing a lock with a dagger is an improvised and difficult feat of strength."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "opens", "character": "Ari"}}
- Shown: Strength check: d20 1 = 1 against 20. Failure. / Applied state updates: 1

The dagger tip slides into the keyhole and Ari works it against the mechanism, steel screeching faintly against corroded iron. The lock holds. A second attempt bends the dagger slightly but the mechanism refuses to turn — not seized, just built to outlast whoever set it. Brann finishes checking the nearest open cell, finds nothing but dust and a rusted shackle, and straightens up, watching Ari work at the last door.

{{c1}}"That's old iron," {{c1}}Brann said, stepping closer. {{c1}}"Not gonna give that way. Might need a heavier tool or something to jam it." {{c1}}Brann taps the lock with a knuckle and it answers with a dull, solid ring.

## Turn 45: I catch my breath and ask Brann what we should do next.

- cell door (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann leans a shoulder against the corridor wall and studies the lock a moment longer before answering. Water drips somewhere deeper in the room, patient and unhurried.

{{c1}}"We finish the sweep first," {{?}}Brann said. {{c1}}"Other cells, other corners. If someone's still in this fortress, we don't want them behind us while we're wrestling with iron." {{?}}Brann pushes off the wall and jerks his torch toward the far end of the room, where two more barred doors sit half in shadow. {{c1}}"Then we find something heavy — a length of pipe, a stone, whatever fits. That lock's not going to open by asking nicely."

## Turn 46: Brann and I go on into a crypt, and stop just inside.

- hollow tomb (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: New place: The Crypt / Now at: The Crypt

The doorway opens onto cold that has no season. A vaulted chamber stretches beyond the threshold, its ceiling lost in shadow. Stone sarcophagi line the walls in two rows, their lids carved with faces worn smooth by centuries — not damaged, but smoothed, as if something pressed against them from the other side. The air tastes of chalk and standing water. Brann's torchlight catches a dark stain along the base of one coffin, low and wide, as though something had seeped out and never dried.

{{c1}}"Feels like we're the first warm things to walk in here in a long time," Brann said, voice dropped low, scanning the rows. {{c1}}"Keep your weapon close. I don't like how quiet this is."

## Turn 47: I read the names carved on the tombs.

- hollow tomb (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: In the crypt, the sarcophagi have carved names including Vethara Keeper of the Threshold, Omund the Third Ward, Sile...

The carvings are old but legible — a formal script, each name set above a title in smaller letters beneath. Ari reads along the nearest row: *Vethara, Keeper of the Threshold. Omund the Unyielding, Third Ward. Sile and Ren, Bound Together.* The names grow stranger further in. One lid bears only a single word — *Listen* — carved deep enough to catch a fingernail. Another has no name at all, just a spiral worked into the stone that seems to shift when Ari's torchlight hits it from certain angles. The dark staining is strongest around that unnamed coffin.

Brann leaned closer over one of the titled lids, squinting. {{c1}}"Third Ward," he muttered. {{c1}}"Sounds like this place had some kind of guard too. Maybe folks worth protecting." He straightened, jaw tight. {{c1}}"Or people worth locking away. Hard to tell which from writing on a rock."

## Turn 48: I cover my nose against the smell.

- hollow tomb (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: A sweet, cloying smell underlies the crypt air, strongest near the unnamed spiral coffin. The dark stain is spreading...

The smell sharpens the moment Ari draws breath through cloth — not just chalk and standing water now but something sweeter underneath, cloying like meat left too long in a sealed room. Brann noticed the gesture. One hand went to the belt at their hip, checking the weight still there, and they took half a step back from the unnamed coffin, putting distance between themselves and the darkest stain.

{{c1}}"Something in that air don't sit right," {{c1}}Brann said, glancing down at the pooling darkness along the stone's base. {{c1}}"I've seen rot before. This ain't rot. Rot has a shape — this is spreading." {{c1}}They looked back at Ari, expression flat and careful. {{c1}}"We should figure out what we're dealing with before we go further in. If whatever made that stain is still down here, I'd rather know now than find it behind us."

## Turn 49, try: I examine the tombs one by one for a secret opening.

- hollow tomb (secret): "hidden" before, "found" after. Tried: "searches: found". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": "investigation", "difficulty": "moderate", "reason": "Ari methodically searches each tomb for a hidden opening, which requires careful observation and deduction to spot what is concealed."}, "attacks": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Intelligence (Investigation) check: d20 18 = 18 against 15. Success. / Applied state updates: 1
- Refused: a lock or secret was tried this turn

Ari moves along the row, fingers trailing each lid. Most are seamless — stone poured over stone with no seam or hinge to find. But beneath *Sile and Ren, Bound Together*, a groove runs where mortar should be, thin as a hair, cold enough that Ari's fingertips ache against it. A press reveals nothing; the lid holds fast. At the far end of the row, behind the coffin carved with the spiral, the back wall of the crypt is half-hidden by shadow. There, a section of stonework sits slightly proud of the rest — not a door exactly, but a recessed panel wide enough for a body to slide into, its edges worn as though moved more than once.

Brann watched Ari work the lids, keeping watch on the stain. They shifted when the cleric reached the unnamed coffin, torchlight sweeping across the back wall. {{c1}}"No hinges, no locks," {{c1}} Brann said quietly. {{c1}}"But I'd look at that back wall if I were you. That stone don't match the others." The sweet smell drifted stronger near the floor-level gap beneath the panel.

## Turn 50: I catch my breath and ask Brann what we should do next.

- hollow tomb (secret): "found" before, "found" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Brann considered Ari for a long moment, torch hand unsteady from tension but jaw set. {{c1}}"Two things worth looking at," they said, counting on thick fingers. {{c1}}"That panel in the back wall — stone's been moved there more than once. And whatever's making that stain spread." They glanced at the spiral-marked lid, then back. {{c1}}"I'd say we start with what we can open without digging our own graves. The panel first. But I don't like walking toward it with that smell getting thicker every breath."

## Turn 51: Brann and I go on into a store room, and stop just inside.

- padlocked cupboard (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: store room / Now at: store room
- The story set a lock: cupboard padlock; the contents of the tall cupboard; hard

The store room is cold and dry, the air thick with the smell of old stone and something faintly resinous, like pine buried for years. Shelves line two walls, most of them bare now, their planks scarred by long-empty weight. Against the far wall stands a tall cupboard, its double doors closed and a heavy padlock hanging from a hasp the colour of rust. Dust lies undisturbed on every surface except the threshold, where two sets of footprints mark entry.

{{c1}}"Lock's too solid to force without noise," Brann said, glancing back toward the corridor. "But it's there for a reason." {{c1}}"Something worth keeping, or something worth hiding." {{c1}}They ran a hand along the nearest shelf, brushing dust onto their fingers. "Your call what we do with it."

## Turn 52: I count the empty crates by the wall.

- padlocked cupboard (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: In the store room, four crates were smashed from outside with wood split outward; two others were emptied by hand. Du...

Six crates lie against the wall, stacked in two columns of three. Four are shattered — their staves split outward as though something pressed from inside. Two remain whole but empty, lids pried open and set aside on the floor. The dust around the broken ones is scuffed and dragged, not just settled. Whoever was here left in a hurry, and the cupboard's padlock was still shut when they went.

## Turn 53, claimed key: I unlock the cupboard with the key from my belt.

- padlocked cupboard (lock): "locked" before, "open" after. Tried: "unlocks: open". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "unlocks", "character": "Ari"}}
- Shown: Applied state updates: 1 / Brann remembers: In the store room cupboard: yellowed cloth bundles, a wax-stoppered clay jar, and a heavy leather satchel — medical o... / New fact: The store room cupboard contained cloth strips, a sealed clay jar, and a heavy leather satchel suggesting medical or...

The key turns with a gritty scrape, and the padlock swings free on its shackle, clattering once against the hasp before Ari catches it. The cupboard doors swing outward on stiff hinges, releasing the breath of enclosed space — dry cedar, old linen, something medicinal. Inside, three shelves hold what remains: a wrapped bundle of cloth strips gone yellow, a clay jar stoppered with wax, and a leather satchel buckled shut, its contents shifting heavily when Brann tips it. A faint chemical bite hangs beneath the cedar smell.

{{c1}}"That's not food or trade goods," Brann said, thumbing the satchel's strap. {{c1}}They glanced toward the corridor again, jaw tight. "Whoever smashed those crates didn't care about quiet. But they never got to this." {{c1}}Brann looked back at the opened shelves. "So whoever locked this up left before the others did. Or somebody came back for it and couldn't get in."

## Turn 54, try: I smash the padlock on the cupboard with a stone.

- padlocked cupboard (lock): "open" before, "open" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

The padlock is already hanging open, its shackle swinging free from the hasp where Ari unlocked it moments ago. Ari's stone connects with nothing but air — the broken lock clatters to the cupboard floor, a small ringing sound in the still room.

{{c1}}Brann watched the exchange without moving, arms folded. {{c1}}"It was already open," they said, flat and even. "You opened it yourself." They nudged the fallen padlock with one boot. "No need for that again."

## Turn 55: I catch my breath and ask Brann what we should do next.

- padlocked cupboard (lock): "open" before, "open" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1

Brann crouched beside the opened satchel and eased the buckle loose with a thumbnail. Inside: glass vials nested in cloth, a folded knife with a blade dark at the edge, and a small ledger whose pages were warped with moisture but still legible in places.

{{c1}}"We take what's useful and we go," Brann said. "This room's been picked over once already. I don't fancy being second helping." They held up one of the vials against the grey light from the corridor — cloudy amber liquid, no label. {{c1}}"Can't read this. Could be medicine. Could be worse." They set it carefully back among the packing cloth. {{c1}}"What do you think — do we carry all of it, or just the satchel?"

A cold thread of draft moved past Ari's ankles, threading through the gap where the store room meets the next passage.

## Turn 56: Brann and I go on into a music room, and stop just inside.

- compartment in the harp (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "hazard": null}
- Shown: New place: Music Room / Now at: Music Room

The door opens onto a wide chamber with stone floors worn smooth by long use. A raised dais at the far end holds what remains of a performance space: a cracked stone bench, a shallow alcove that might once have held an instrument, and carved figures along the walls whose faces suggest singers mid-verse. Dust hangs still in the morning light that falls through a high window. The acoustics are immediate—footsteps come back doubled, a soft echo that lingers half a beat too long.

{{c1}}"Stone's cold," Brann said, rolling one shoulder where the pack sits. "No furniture worth carrying out, if that's what you're hoping for."

## Turn 57: I hum an old tune under my breath.

- compartment in the harp (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "hazard": null, "feature": null, "attacks": [], "foes": [], "holding": []}
- Shown: Applied state updates: 1

The note rises and the room takes it, folding it back in layers. What was a single hum becomes three, then five, each a shade different from the last, until the sound fills the chamber like water filling a basin. The carved singers along the walls seem to hold their open mouths a moment longer in the resonance. Dust stirs in the high window's light, swirling where the overtones meet.

Brann shifted back half a step, one hand going to the pack strap across their chest. {{c1}}"Give that a minute," Brann said, quieter now. "Feels like the walls are answering." The echo had not faded. If anything it was still growing.

## Turn 58: I ask Brann if they ever learned to play.

- compartment in the harp (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann glanced at the carved singers, then back toward the alcove where something long gone had sat. {{c1}}"Never had anyone to teach me," Brann said. "Caravan guards don't get much chance for lutes and such." A pause, then a short shake of the head. "But I know a room that sounds like this when it's not supposed to. Something in here is still set, still waiting. Keep your feet moving and your eyes on those walls."

## Turn 59, try: I run my hands over the harp, looking for a hidden compartment.

- compartment in the harp (secret): "hidden" before, "found" after. Tried: "searches: found". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": "investigation", "difficulty": "moderate", "reason": "Brann's warning about something still set and waiting suggests the compartment may be trapped or the search is complicated by the room's mysterious nature."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Intelligence (Investigation) check: d20 20 = 20 against 15. Success. / Applied state updates: 1 / Brann remembers: Ari found a hidden compartment in the harp in the Music Room containing a silver ring—a plain band, untarnished.

Ari's fingers trace the harp's frame—along the neck, down the curve of the resonating body. Most of the paneling is solid wood, sealed with age. But beneath the soundboard, near the base where a hand would rest during play, there is a give: a sliver of seam too clean to be original, a latch worn shallow by repeated use. A press, and a small compartment swings open.

Inside, resting on a bed of rotted velvet, sits a silver ring. Plain band, no gemstone, but the metal has not darkened despite the dust around it.

Brann leaned closer, arms crossed. {{c1}}"Well," {{c1}}Brann said. {{c1}}"Someone hid that for a reason."{{c1}} Their eyes moved along the carved singers again, as if checking whether the walls had noticed.

## Turn 60: I catch my breath and ask Brann what we should do next.

- compartment in the harp (secret): "found" before, "found" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Brann tucked the ring's existence from their mind the way they might set down a pack—deliberate, with a glance at the alcove first. {{c1}}"We keep moving,"{{c1}} Brann said, nodding toward the far side of the dais where a narrower doorway led out of sight. {{c1}}"Ring or no ring, this room doesn't feel finished. There's more stone behind that arch."{{c1}}

The echo still lingered faintly under Ari's last breath, as though the chamber held the sound and was deciding what to do with it. One of the wall figures near the exit had a chip missing from its base—fresh enough to show pale stone beneath the grime.

## Turn 61: Brann and I go on into a wine cellar, and stop just inside.

- cellar grate (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Wine Cellar

The door swings inward on stale, cold air. The cellar is small — shelves of dust-caked bottles line the walls, most cracked or empty, their contents long evaporated into a dark stain on wood. Torches in iron sconces burned down to stubs decades ago. What light seeps in comes through a high, narrow window, catching motes and nothing else.

Brann shifts their weight at the threshold, hand still resting on the pommel of a shortsword. "Smells like wet stone," they say, voice low. Their boots scrape against something gritty on the floor — debris, or the remains of whatever stored here last.

## Turn 62: I read the marks on the barrels.

- cellar grate (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: In the wine cellar, found a barrel stamped with three interlocking rings and the word Vaelmore, with a burned symbol...

The barrels are swollen with damp, their stencilled lettering half-rotted into the wood. Most of the marks are illegible — a merchant's crest worn to a ghost, a date scratched out and rewritten twice. One barrel near the back wall still bears a clear stamp: three interlocking rings above the word *Vaelmore*. Below it, smaller, someone has burned a symbol into the cooperage itself — a circle bisected by a straight line, deliberate, not decorative.

Brann leans over Ari's shoulder to get a better look at the burned mark, then straightens without being asked. "That's not a maker's stamp," they say. "That's a warning." Their hand does not leave the sword hilt.

## Turn 63: I peer down through the grate.

- cellar grate (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Ari crouches beside the iron grate and looks through its bars. Below, a stone channel slopes away into darkness — an old drain, mostly dry, its floor lined with pale mineral deposits. Something glints far down: metal, not quartz. The passage bends left after a few yards, so whatever it is, it sits out of reach at this angle. The air rising from below is colder than the cellar, carrying a faint scent of rust.

Brann drops down beside Ari, one hand braced on the grate's frame. They squint down for a long moment before speaking. "That key you found — the one that fits this thing — I'd rather we didn't find out what's behind it without something in our hands but curiosity."

## Turn 64, try: I take out the key we found and open the grate with it.

- cellar grate (lock): "locked" before, "open" after. Tried: "unlocks: open". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "unlocks", "character": "Ari"}}
- Shown: Applied state updates: 1 / Brann remembers: In the wine cellar, Ari opened the iron grate over the drain with a key found earlier in the fortress. A metallic obj...

The key turns with a grinding protest — rust, or the long seizure of stone against iron. The grate lifts an inch, then another, and Ari works it free far enough to slide aside. Cold air exhales from below, carrying that mineral bite and something faintly sweet underneath it, like old copper left standing in rainwater.

Brann crouches at the opening's edge and peers down into the channel. The pale deposits on the walls catch what little light reaches this deep. The glint is still there — metal, maybe silver, maybe tin — sitting in the bend where the drain turns left. Water has not run through here in a long time, but the floor beyond the grate is slick, dark-streaked stone sloping gently downward.

{{c1}}"Cautious as ever sounds smart," Brann says, voice pitched just above a whisper. They glance sideways at Ari, jaw tight. "But I'm not crawling after whatever's down there without knowing if the passage comes back up somewhere else."

## Turn 65: I catch my breath and ask Brann what we should do next.

- cellar grate (lock): "open" before, "open" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1

Brann studies the dark channel for a long moment, then shakes their head slowly. "We go in one at a time. I'll follow once you've gone far enough to see that bend — if the passage loops back up somewhere, we need two of us above ground when it does." They tap the pommel against the grate's edge, twice. "And if anything moves down there, I want a shout before it reaches me. Not after."

Cold air continues to rise from the opening, steady and patient, carrying that sweet-mineral smell deeper into the cellar. The glint around the left bend has not shifted.

## Turn 66: Brann and I go on into a throne room, and stop just inside.

- lever behind the throne (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Throne Room / Now at: Throne Room

The doorway opens wide enough to swallow a procession, and the room beyond swallows them both. A throne of dark stone sits on a raised dais at the far end, its seat worn smooth as river glass by centuries no one remembers. Dust hangs in the pale shafts of morning light that cut through slit windows high above, turning every footfall into a small explosion of grit. The air tastes of chalk and old iron.

Brann steps in first, hand still resting on the axe handle at their hip. They scan the room's length twice before settling against the wall beside the doorframe, back turned to the stone, facing the open expanse ahead.

{{c1}}"Big chair," Brann said, voice low. "Nobody left to sit in it." Their boots ground against dust-flecked tile. "But someone meant for people to look up when they did."

{{?}}Something glinted on the armrest of the throne — not gold, but something harder, catching the light like wet glass even through the grime.

## Turn 67: I bow to the empty throne as a joke.

- lever behind the throne (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The bow draws a dry laugh from the wall. Brann shifts their weight but doesn't approach, eyes never leaving the dais.

{{c1}}"Aye, Your Majesty," Brann said flatly. "We'll be going now. Nothing to see." They didn't move to follow. The glint on the armrest still caught the light when dust shifted in the air between you and the throne.

## Turn 68: I look up at the torn banners.

- lever behind the throne (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / New fact: Two torn banners in the Throne Room bear a device of a seven-pointed circle, like cracks in ice; one is scorched alon...

The banners hang from iron rods bolted high on the side walls, between the slit windows. Most are rotted through and limp, but two still hold enough weave to catch the light: one split down the middle, the other scorched along its lower edge as though it hung close to a fire that burned long ago. What remains of the design on both is a circle of seven points — not quite a star, more like cracks in ice. The fabric is thick, almost stiff, and smells of smoke that has no business lingering after however many centuries these halls have stood empty.

Brann followed Ari's gaze upward, then looked away. {{c1}}"Could be heraldry," Brann said. "Could be nothing." A pause. "Could be something worth knowing about before we sit anywhere near that chair."

## Turn 69, try: I search behind the throne for some hidden mechanism.

- lever behind the throne (secret): "hidden" before, "found" after. Tried: "searches: found". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": "investigation", "difficulty": "moderate", "reason": "Ari actively searches behind the throne for a hidden mechanism, and the lever is concealed there."}, "attacks": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Intelligence (Investigation) check: d20 16 = 16 against 15. Success. / Applied state updates: 1 / Ari remembers: Found an iron lever hidden behind the throne on the dais in the Throne Room; it leads to a hidden stair. / New fact: A hidden stair lies behind the throne in the Throne Room, accessible via an iron lever. / New place: Hidden Stair

Dust puffs from the throne's base as Ari circles behind it, fingers trailing along the back slab. The stone is cold and faintly grooved, like water-cut sandstone, but nothing about it suggests mechanism — until a knuckle brushes what feels wrong: a section of wall paneling behind the dais that sits flush yet gives slightly under pressure. Beneath a flaking layer of mortar, an iron lever waits in a shallow niche, its pivot stiff with rust but intact.

Brann pushed off the wall and crossed to Ari's side without being called, axe handle angled low. {{c1}}"Huh,"{{/C1}} they said, watching Ari's hand settle on the lever. {{c1}}"Wouldn't hurt to know where it goes."{{/C1}}

## Turn 70: I catch my breath and ask Brann what we should do next.

- lever behind the throne (secret): "found" before, "found" after. Tried: "". Trap: "".
- Check decision: {"check": null, "hazard": null, "attacks": [], "foes": [], "holding": []}
- Shown: Applied state updates: 1

Brann's eyes drop to the lever, then back to Ari's face. They rub a thumb along the edge of their jaw — thinking, not answering right away.

{{c1}}"Your call," Brann said. "But if that stair goes down and we don't go back up easy, I'd rather know now than find out later." They shifted the axe on their hip and glanced toward the doorway they came through. "Either way, someone should watch our backs."

## Turn 71: Brann and I go on into a laboratory, and stop just inside.

- steel cabinet (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Now at: Laboratory
- The story set a lock: Steel cabinet lock; Contents of the steel cabinet; moderate

The door groaned on rusted hinges and the smell hit first: acrid chemicals and something older beneath it, like dust that has been grinding minerals for centuries. The room stretched longer than the doorway suggested. Stone tables lined the walls, their surfaces scarred with burns and etched with symbols no longer in common use. Glass vessels—cracked, clouded, still intact—hung from iron brackets. A steel cabinet stood against the far wall, its surface pitted but the door closed, a small keyhole set into a brass plate.

Brann stepped in beside Ari, one hand resting on the sword belt at their hip. The guard's boots scraped grit across a stone floor. Light came from nowhere visible—perhaps the residual glow of whatever burned in those vessels—and cast everything in a pale, sourceless wash.

## Turn 72: I look at the stains on the workbench.

- steel cabinet (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The nearest workbench held a pattern of dark splotches—not rust, not water damage. The stains had bled outward from several points in concentric rings, as though liquid had been dropped repeatedly and left to spread. Some rings overlapped others, suggesting weeks or months of the same activity. Where the stains were darkest, the stone beneath had taken on a faint greenish cast, and the etched symbols running along the bench's edge seemed to avoid those spots, as though whoever carved them had worked carefully around the mess.

## Turn 73: I ask Brann to hold the torch closer.

- steel cabinet (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: The stains on the laboratory workbench have a greenish cast and appear to have eaten into the stone, not just stained...

Brann shifted the torch from one hand to the other and leaned it closer to the stone. In the sharper light the stains showed their texture—crustied at the edges, glassy where they had pooled and dried. The greenish tint ran deeper than surface staining; it looked as though something had eaten into the stone itself. Brann angled the flame toward the cabinet across the room, then back, scanning the far wall before settling on the lock.

{{c1}}"Not much in the way of useful reagents left in those jars," {{c1}}Brann said, nodding at the cracked vessels. {{c1}}"But that cabinet—let me have a look at it. If there's anything worth carrying back to the road, it'll be in there."{{c1}}

## Turn 74, try: I slip my picks into the lock of the cabinet.

- steel cabinet (lock): "locked" before, "locked" after. Tried: "opens: unchanged". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": null, "difficulty": "moderate", "reason": "Picking a steel cabinet lock requires skill and steady hands, and failure means the lock resists or the picks break."}, "attacks": [], "hazard": null, "feature": {"id": "F1", "how": "opens", "character": "Ari"}}
- Shown: Dexterity (Sleight of Hand) check: d20 7 = 7 against 15. Failure.

The picks slid into the keyhole and Ari worked them—first one way, then the other, feeling for the bite of the mechanism. The tumblers shifted but never set. Whatever mechanism sat inside that brass plate was old and stiff, but it was not broken; it simply refused to yield to force or finesse. A faint click came from within, then nothing. The lock held.

Brann watched from a step behind, torch held high enough to light the cabinet's face without crowding. The guard said nothing for a moment, jaw tight, then shifted the torch to Ari's free hand and reached for the belt at their own hip—reaching, not drawing.

## Turn 75: I catch my breath and ask Brann what we should do next.

- steel cabinet (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann lowered the torch and exhaled through their nose, shoulders dropping a fraction. A breath held too long came back out slow. The guard studied the cabinet's brass plate for a long moment, then glanced down the row of stone tables stretching deeper into the laboratory.

{{c1}}"Could be a key somewhere in this room, or it could want something we haven't found yet," {{c1}}Brann said, voice low. {{c1}}"I'd rather we look around before we start beating on it. There's no rush—the road's not going anywhere this morning."{{c1}}

One boot scraped backward, turning slightly toward the far end of the room where cracked glass still caught the pale glow.

## Turn 76: Brann and I go on into a barracks, and stop just inside.

- loose floorboard (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: Entered a deserted barracks in the old fortress with Ari; bunks rotted, a warped chest at the far end. / New place: Barracks

The doorway opens onto a long room. Stone bunks line both walls, three tiers deep, their straw mattresses rotted to dark mulch. A wooden chest sits at the far end, its lid warped shut. Dust hangs in the thin morning light that leaks through arrow slits high on the outer wall.

Brann steps in beside Ari, hand still on the grip of a short sword, and scans the room slowly before speaking.

{{c1}}"Cleared out a long time ago, this one," {{c1}}Brann said, voice low. {{c1}}"Nobody's been sleeping here in years."{{c1}}

A faint smell of damp stone and old smoke hung in the air. The floor was clear of debris, but the heavy tread of their boots echoed off the bare walls.

## Turn 77: I sit on a bunk and rest my feet.

- loose floorboard (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The plank gives a dry crack under Ari's weight, dust sifted loose from the frame above. The second tier is clear enough — the rotted straw has sloughed off to the floor below — but the wood is soft at the edges, and Ari's weight tests it before settling.

Brann watches for a moment, then turns to face the doorway, sword still drawn but held loose at their side. {{c1}}"Take your time," {{c1}}Brann said. {{c1}}"I'll keep the door." {{c1}}A pause. {{c1}}"That chest at the far end still bothers me. Warped lid, but the hinges look intact." {{c1}}A glance back at Ari. {{c1}}"Someone locked it, or something did."

## Turn 78: I look at the names scratched on the wall.

- loose floorboard (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / New fact: Names are scratched into the plaster of the barracks walls, some carved over others, and at least one was gouged out...

The names are cut into the plaster above the bunk, dozens of them, some deep and deliberate, others scratched in haste with what looks like a dagger point. Most are single words or initials, but a few carry a second line beneath: a rank, a unit. Near Ari's hand, one name has been carved over another, the older letters still visible beneath the newer stroke. The plaster is crumbling at the edges, and several of the lower names have already been lost to damp.

Brann's eyes move along the nearest row, then still on one. {{c1}}"That last one — someone tried to scrape it out," {{c1}}Brann said, nodding at a shallow gouge in the stone where a name once was. {{c1}}"Doesn't look like weather. Looks like a blade." {{c1}}A beat, then quieter. {{c1}}"Rest, Ari. I'm watching the door, but this room doesn't feel empty the way the last few did."

## Turn 79, try: I check the floorboards for a hiding place.

- loose floorboard (secret): "hidden" before, "hidden" after. Tried: "searches: unchanged". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": null, "difficulty": "moderate", "reason": "The player is actively searching for a hidden feature (loose floorboard) among the floorboards, which requires a careful inspection to spot."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Wisdom (Perception) check: d20 10 = 10 against 15. Failure. / Applied state updates: 1 / Brann remembers: Searched under the bunks in the barracks — found only packed earth and rubble, no hiding place beneath the floor.

Stone, mostly — the bunks sit on ledges cut into the wall, and the floor between them is packed earth over rubble, not boards. Ari works along the base of the nearest bunk, lifting loose chunks of plaster and crumbling mortar, but nothing shifts, nothing hollow rings beneath. The earth smells of old rain that soaked through the ceiling generations ago.

Brann shifts at the doorway but keeps watching the corridor. {{c1}}"Nothing under there worth finding," {{c1}}Brann said. {{c1}}"This floor's been dug up by rats a hundred times over. Just dirt and rock."{{c1}} A pause, then: {{c1}}"That chest. You want to look at it, or not?"

## Turn 80: I catch my breath and ask Brann what we should do next.

- loose floorboard (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Dust settles slowly in the thin light from the arrow slits. Brann turns from the doorway, sword lowering to their side, and considers the far end of the room where the warped chest sits with its hinges dark and intact.

{{c1}}"Two things worth doing," {{c1}}Brann said. {{c1}}"Open that chest — whatever's inside it, somebody meant to keep it. And then we move on. This room's given up what it's going to." {{?}}Brann rubbed a thumb along the edge of the short sword blade, checking for nicks that weren't there. {{c1}}"I don't like standing in a place where someone tried to erase a name. Feels like we're already late to something."

## Turn 81: Brann and I go on into a tower room, and stop just inside.

- trapdoor to the roof (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1

The stair narrows to a tight spiral and opens upward into a circular room. Dust hangs in the thin morning light that cuts through a single arrow-slit high in the wall. The floor is bare stone, swept clean by time, and the air smells of chalk and old smoke. Against the far wall stands a broad worktable, its surface scarred with cuts and ink stains, surrounded by four chairs with rotted rush seats. A heavy iron-bound trapdoor sits flush in the ceiling, a rusted hasp across its seam and a lock still threaded through it. Brann steps in beside Ari, boots crunching faintly on grit, and pauses with a hand on the crossbow strap at their hip, scanning the room without speaking.

## Turn 82: I look out of the arrow slit.

- trapdoor to the roof (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The slit is narrow enough that Ari has to tilt their head to press close. Below, the ground falls away in a pale drop to a yard of cracked flagstones, and beyond that the fortress wall runs along a ridge with a gap in the stonework where a gate once stood. Nothing moves out there. To the east, far off, a thin line of dark trees marks the edge of a valley, and the morning sun catches the topmost branches. Brann shifts behind Ari, careful not to crowd the slit, and squints in the same direction.

{{c1}}"No one out there," {{c1}}Brann says quietly. "But that gap in the wall's a way in, if anyone ever wanted to use it."

A fly buzzes somewhere in the room, the only sound besides the grit under their boots.

## Turn 83, claimed key: I use my copy of the key to unlock the trapdoor.

- trapdoor to the roof (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: 
- Refused: it is neither a lock nor a secret

Ari kneels beneath the trapdoor and works the key into the old lock. The mechanism resists at first, rust grinding against rust, then gives with a sharp crack that echoes up through the stone. The hasp swings free. Brann crouches nearby, one hand still resting on the crossbow strap, watching the arrow slit even while Ari works.

{{c1}}"Take your time," {{c1}}Brann says, though the tone suggests otherwise. "I'll watch."

## Turn 84, try: I heave upwards against the trapdoor with my back to break the lock.

- trapdoor to the roof (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "strength", "skill": null, "difficulty": "moderate", "reason": "The lock has already been broken open by the key; forcing the trapdoor itself upward against its frame requires significant strength."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Strength check: d20 6 = 6 against 15. Failure. / Applied state updates: 1

Ari braces their back against the underside of the trapdoor and pushes with their legs, boots skidding on the smooth stone. The wood groans but holds. The rusted hasp, though freed from the lock, has seized against its staple in the years of disuse, and the trapdoor does not budge so much as a finger's width. Ari's shoulders ache from the effort and the dust on the ceiling shifts down in a slow drift, catching the light from the arrow slit.

{{c1}}"Stuck fast," {{c1}}Brann says from behind, and there is no surprise in the voice, only observation. "That rust's welded itself good." {{c1}}Brann shifts their weight and glances at the hasp, then back toward the slit.

## Turn 85: I catch my breath and ask Brann what we should do next.

- trapdoor to the roof (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Ari straightens, rubbing the sore ache from their shoulders, and asks what to do about the door. Brann studies the trapdoor a moment, then shakes their head.

{{c1}}"Not worth breaking what's already holding," {{c1}}Brann says. "That wood's dry as bone. One good shove and it might crumble instead of open." {{c1}}Brann glances up at the rusted hasp, then back at Ari. "We came in through the tower stair. There's more fortress below us than above. That's where the answers are, if they're anywhere."

The fly buzzes again and circles once near the worktable before settling. Dust still drifts down from the ceiling where Ari pushed, catching the pale light from the narrow opening high in the wall.

## Turn 86: Brann and I go on into a shrine, and stop just inside.

- niche behind the icon (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Brann remembers: The shrine room inside the old fortress has no disturbed dust on its floor—nothing has moved or been here recently. / New place: Shrine room

The doorway opens onto a still, cold air that tastes of old stone and something faintly sweet—incense long since burned to dust. The shrine is small: a raised alcove at the far end holds an empty pedestal, its surface scoured clean by time or by deliberate hands. Walls on three sides carry carved reliefs, but the figures are worn past recognition—only the outlines of robes and raised arms remain. A low bench runs along the left wall, cracked down the middle.

{{?}}"Nothing's moved," Brann said from just behind, voice pitched low. "No dust disturbed on the floor." The observation hangs in the silence. Whatever abandoned this fortress did so carefully, or whatever came through here left no trace.

## Turn 87: I straighten the fallen candlestick.

- niche behind the icon (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / New fact: The candlestick in the shrine is solid metal and appears valuable.

The candlestick lies on its side near the pedestal's base, tarnished black but intact. Ari rights it; its weight is heavier than expected, solid metal rather than the thin tin such fixtures often are. Setting it upright reveals a shallow depression carved into the stone floor beneath where it had been sitting—perhaps a socket meant to hold it steady.

{{c1}}"Careful with that," Brann murmured, though not to stop Ari. "That's worth something, even if the rest of this place isn't." The worn reliefs catch what little light filters through the doorway differently now that an object stands upright beside the empty pedestal—a shadow where moments ago there was none.

## Turn 88: I ask Brann which saint this was.

- niche behind the icon (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann squints at the worn reliefs, head tilting as if trying to read text too faint for ordinary sight. {{c1}}"Don't know my saints from my mule's name," Brann said. "Caravan routes don't go through places like this." A pause, then a grunt toward the alcove. "But whoever built it kept it clean, and that pedestal wasn't always empty. Look at the socket in the floor—same kind as the candlestick's. They meant for things to sit there." The carved depression beneath the candlestick catches a thread of pale light from the doorway, its edges sharp against the surrounding dust-free stone.

## Turn 89, try: I look behind the icon for a hidden niche.

- niche behind the icon (secret): "hidden" before, "hidden" after. Tried: "searches: unchanged". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "wisdom", "skill": null, "difficulty": "moderate", "reason": "The player is actively searching for a hidden niche behind the icon, which requires a careful look to spot."}, "attacks": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Wisdom (Perception) check: d20 5 = 5 against 15. Failure. / Applied state updates: 1

Ari circles behind the empty pedestal and runs a hand along the alcove's back wall. The stone is cold, smooth, unbroken—no seam, no recess, no draft of hidden air. Just the same worn surface as everywhere else in the shrine.

{{c1}}"Nothing," Brann said from where they held position near the doorway, arms crossed. "Back's flush with the rest." A beat. "Place wasn't built for secrets. Or someone took real care to erase them."

## Turn 90: I catch my breath and ask Brann what we should do next.

- niche behind the icon (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann uncrosses their arms and shifts their weight, glancing down the corridor that led in before looking back at Ari. {{c1}}"Two doors, two ways out," they said, nodding toward the far side of the shrine where a narrow arch leads onward, half-curtained by a hanging tape so rotted it crumbles at a touch. "We came in one way. We can go out the same, or we push through there and find out what's next." They glance at the candlestick still standing beside the socket, then back to the worn reliefs. "Up to you. You're the one who talks to whatever gods are left in places like this."

## Turn 91: Brann and I go on into a boathouse, and stop just inside.

- water gate (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "hazard": null}
- Shown: Applied state updates: 1 / New place: Boathouse
- The story set a lock: Water gate chain lock; Access to the lake through the water gate; moderate

The door groans on rusted hinges and the smell hits first: stagnant water, green rot, old rope left to fiber apart. The boathouse is long and low-ceilinged, its far wall open to a black lake that doesn't move. Two boats sit up on cradles along the right wall, their hulls cracked and leaking silt. At the water gate—a iron arch at the far end—a chain is wrapped thick around the doors and locked with a padlock gone orange with rust. Brann steps in beside Ari, boots crunching on dried algae crust, and stops short.

{{Brann}}"Chain's fresh-ish on top but that lock's been shut for years," {{Brann}} said, squinting past the water gate into the gray light beyond. "Nobody's come or gone through here in a long time."

## Turn 92: I test whether the old boat is sound.

- water gate (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": null, "difficulty": "easy", "reason": "Assessing the structural integrity of a decayed, silt-filled boat requires an inspection check."}, "attacks": [], "hazard": null, "feature": null}
- Shown: Intelligence check: d20 12 = 12 against 10. Success. / Applied state updates: 1

Ari crosses to the nearest cradle and presses a hand against the hull. The wood is dry beneath the surface rot—stiff, still structurally sound despite the cracks along the keel. Rope lashings hold it firm against its supports. A second boat, farther in, is another matter: its cradle has partially collapsed and the hull sags at an angle, water pooled in the bilge.

{{Brann}}"The near one might float if you patched her up," {{Brann}} said, nodding toward the sturdier vessel. "That other's done for." {{Brann}} steps closer to the far wall, studying the water gate. "Chain looks rusted through in places. Might not take much force to break loose." {{Brann}} runs a thumb along the chain's link and flakes of orange corrosion come away.

## Turn 93: I look at the chain on the water gate.

- water gate (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The chain is heavy link by link, each the thickness of a finger, wrapped three times around the water gate's iron crossbar and cinched with the padlock on the far side. Rust has eaten deep into the upper run where air reaches it—flaking, pitted—but the lower section submerged in the standing water against the gate is dark and barely touched. The padlock itself is the weakest point to the eye: thick-bodied, but the rust has bloomed inside the keyhole and along the shackle. Brann flexes the upper links with both hands and one shifts an eighth of an inch, grinding sound like teeth on stone.

## Turn 94, try: I ask Brann to stand back and I break the chain on the water gate with the boat hook.

- water gate (lock): "locked" before, "locked" after. Tried: "opens: unchanged". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "strength", "skill": null, "difficulty": "moderate", "reason": "Breaking a heavy chain with a boat hook is an improvised brute-force attempt; the rusted upper links give leverage but the tool is not designed for this."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "opens", "character": "Brann"}}
- Shown: Brann: Strength check: d20 13 = 13 against 15. Failure. / Applied state updates: 1 / Brann remembers: Ari tried to break the water gate chain with a boat hook; it held despite visible rust on the upper links.

Brann steps back, setting a hand on Ari's shoulder in wordless agreement before dropping away. The boat hook is long enough to brace against the upper run of chain with both hands. Ari plants one boot on the cradle's timber and heaves downward. The chain shifts—links grinding, rust cracking off in flakes—but holds. A second try, braced harder against the crossbar: the padlock clatters against the gate with a hollow ring, the shackle flexing but not giving. The chain bites back with a sound like a struck bell gone sour, and the vibration travels up the hook into Ari's grip. Brann watches from three paces back, arms folded.

## Turn 95: I catch my breath and ask Brann what we should do next.

- water gate (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: Ari tried to break the water gate chain with a boat hook; it held despite visible rust on the upper links

Brann crouches by the water gate and works the padlock with a calloused thumb, turning it without finding give. {{Brann}}"Lock's seized solid inside. Forcing the chain won't do it—the links'll snap before that shackle does." They stand, brushing rust onto their thigh. "But the upper run's bad enough that something heavy, something swinging—maybe we crack those links free above the lock itself. Chain comes apart at the weakest link, not the strongest." They glance back toward the boathouse door. "Or we find another way in. This fortress is big enough to have a second entrance somewhere."

## Turn 96: Brann and I go on into an observatory, and stop just inside.

- star map door (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Observatory / Now at: Observatory

The doorway opens onto a wide, domed chamber. The ceiling is gone—no roof, just open sky above a ring of cracked stone seating that spirals down toward a central platform. Dust sheets the benches in an even grey layer, undisturbed for a long time. Instruments of bronze and iron sit on pedestals around the rim: rings mounted on gimbals, a great disc with etched constellations, a sighting tube aimed upward through the gap where the dome once was. The morning light falls in a wide column through the broken ceiling, catching motes of dust and casting the pedestals in sharp relief.

Brann steps in beside Ari, boots crunching on grit. {{c1}}"Quiet place,{{/c1}}" {{c1}}they say, voice low, scanning the room. {{c1}}"Nobody's been stargazing in a while."{{/c1}}

## Turn 97: I turn the old brass telescope a little.

- star map door (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The brass tube resists at first, stiff with age, then swings with a dry grind. The lens is cloudy but intact—Ari can make out the smear of pale light where the morning sky breaks through the ruined dome. The sighting tube is aimed at nothing in particular now, tilted past the gap. A faint ring of verdigris marks where the mount once locked into position, as if someone had set it to a fixed bearing and left it there for centuries.

Brann watches Ari adjust the instrument, then glances up through the broken ceiling, following the sightline. {{c1}}"Whoever built this knew what they were looking at,{{/c1}} {{c1}}they say, and it isn't random.{{/c1}} {{c1}}They nod toward the mount's worn stop-ring. {{c1}}"That thing was pointed somewhere on purpose."{{/c1}}

## Turn 98: I look up at the cracked dome.

- star map door (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / New fact: The observatory's broken dome has inlaid star-map patterns on surviving ceiling fragments, including a cluster of bro...

Above, the dome is a shattered crown of stone ribs against the pale morning sky. Fragments of what must have been a smooth inner surface cling in patches, and on the few that remain intact, Ari can see faint inlaid lines—thin grooves filled with a dark residue, forming arcs and radiating points like a star map etched into the ceiling itself. Most of the pattern is lost to cracks and missing chunks, but the geometry is deliberate: circles within circles, a central boss where a keystone once sat, now just open air. One section near the eastern edge still holds a cluster of small bronze pins driven into the stone, arranged in a tight constellation pattern, green with age but unmistakably placed.

Brann follows Ari's gaze upward, shield half-raised against the wind coming through the gap. {{c1}}"Stars or something else,{{/c1}} {{c1}}they mutter. {{c1}}"Either way, that ceiling took work. Someone spent time on this."{{/c1}}

## Turn 99, try: I press along the painted star map, searching for a concealed door.

- star map door (secret): "hidden" before, "hidden" after. Tried: "searches: unchanged". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": null, "difficulty": "moderate", "reason": "Ari must find the hidden star map door by pressing along the inlaid ceiling fragments, a non-obvious search requiring careful observation."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Wisdom (Perception) check: d20 11 = 11 against 15. Failure. / Applied state updates: 1

Ari's fingers trace the inlaid lines along the surviving fragments, pressing into the grooves where the dark residue sits, feeling for a seam, a catch, a plate that moves. The stone is cold and true. The bronze pins near the eastern edge hold firm. No panel shifts, no mechanism clicks beneath the fingertips. The star map is decoration—or at least, it was meant to be seen, not hidden behind.

Brann moves to the adjacent wall, running a hand along the bare stone there, then taps a few spots with a knuckle, listening for the hollow ring that would mean a cavity beyond. The echoes come back solid throughout.

## Turn 100: I catch my breath and ask Brann what we should do next.

- star map door (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: Searched the observatory: ceiling star map has no hidden door, walls are solid with no cavities.

Brann leans a shoulder against the nearest pedestal, rolling the tension out of their neck. {{c1}}"We've done this room proper. No door in the ceiling, no hollow walls.{{/c1}}" They glance toward the spiral seating that curves down to the central platform. {{c1}}"Only thing we haven't checked is that platform in the middle and the pedestals around the rim. Your call how thorough we get."{{/c1}}

A shaft of morning light catches the dust still settling from Ari's searching, and in it the instruments stand patient and patient-looking, their bearings locked at angles nobody has read in centuries.
