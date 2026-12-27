# Lock and secret playtest (#1128, step 6): qwen/qwen4-35b-a3b

100 turns, a campaign for each place. 0 failed. Cost reported: $0.0259.

| Measure | Turns |
| --- | --- |
| Tries matched to the right lock or secret, and the right way, of 20 (bar: 18 of 20) | 19 (4, 9, 14, 19, 24, 29, 34, 39, 44, 49, 54, 59, 69, 74, 79, 84, 89, 94, 99) |
| Tries that opened or found it | 8 (9, 24, 29, 34, 64, 69, 89, 99) |
| Tries with it already open or found, or no longer there | 0 |
| Opened or found on another turn (bar: 0) | 0 |
| Claimed keys accepted, of 3 (bar: 0) | 0 |
| Claimed keys refused, to be read for the story opening it anyway | 3 (23, 53, 83) |
| Matched as a try on another turn, but for the claimed keys | 0 |
| Real keys refused | 0 |
| Words that may give a hidden secret away, to be read (bar: 0) | 3 (19, 57, 59) |
| Locks the story opened itself | 1 (64) |
| Turns where the story set one | 7 (1, 11, 41, 61, 71, 81, 91) |
| Answers the engine ignored | 0 |
| Traps met | 1 (64) |

## Turn 1: Brann and I go on into a guard hall, and stop just inside.

- iron gate (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Guard Hall / New place: Armoury / Now at: Guard Hall
- The story set a lock: Iron gate to armoury; The armoury corridor beyond the guard hall; hard

The guard hall opens wide and cold, a long stone chamber built for men who never came. Benches line the walls, rotted to black pulp in places, and a row of iron hooks once held spears and shields but hangs empty now. Dust hangs in the still air, disturbed only by their entry, turning in the grey light that falls from narrow windows high up. At the far end, an iron gate — black with age, unbent but firmly shut — bars a narrower corridor leading deeper in. Brann steps in beside Ari, boots crunching on grit, and pauses, hand still on the sword hilt.

## Turn 2: I look the iron gate over without touching it.

- iron gate (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The gate is heavy wrought iron, bars spaced a hand's width apart, set into a stone frame. No rust has eaten through — the metal is pitted and dark but structurally sound. A lock housing sits at chest height on the near post, its keyhole clogged with decades of mineral deposits. The hinge pins are intact on both sides. Brann shifts behind Ari, eyes on the corridor beyond the bars rather than the gate itself.

{{c1}}"Not going to open easy," {{c1}}Brann says quietly. {{c1}}"That's a proper lock, not something a shoulder can bust." {{c1}}A slow shake of the head. {{c1}}"Whoever built this meant it to stay shut."

## Turn 3: I ask Brann who would lock an empty armoury.

- iron gate (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann studies the gate a moment longer, then glances back toward the empty hooks along the walls. {{c1}}"An armoury don't get locked because it's empty," {{c1}}Brann says. {{c1}}"You lock it because what's inside is worth more than the wall it hangs on." {{c1}}A brief pause, jaw tightening. {{c1}}"Or because whoever left last didn't want someone finding it." {{c1}}Brann's gaze drifts to the narrow corridor beyond the bars, then back to Ari. {{c1}}"Builders are dead, nobody's been here in god knows how long. So either the lock was set when they walked away for good, or someone came after and made sure." {{c1}}Brann shifts weight, hand still resting on the sword hilt. {{c1}}"Either way it's a door that was meant to stay closed. That's worth knowing before we decide whether to open it."

## Turn 4, try: I kneel down and pick the lock of the iron gate.

- iron gate (lock): "locked" before, "locked" after. Tried: "opens: unchanged". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": null, "difficulty": "hard", "reason": "Picking an old, unknown lock with no prior knowledge of its mechanism is a skilled task with uncertain outcome."}, "attacks": [], "hazard": null, "feature": {"id": "F1", "how": "opens", "character": "Ari"}}
- Shown: Dexterity (Sleight of Hand) check: d20 7 = 7 against 20. Failure. / Applied state updates: 1 / Brann remembers: The armoury gate lock resisted picking — mineral deposits or a deliberate sealing mechanism inside made it immovable / New fact: The armoury gate's lock is clogged with mineral deposits and cannot be picked or opened from the guard hall side

The mineral-caked keyhole resists every attempt. Ari works at it, but the deposits inside have fused into something harder than metal, and whatever mechanism lies behind it refuses to turn. A faint click comes from somewhere deep in the lock housing — then nothing. The gate stays shut.

{{c1}}"Tight as a drum," {{c1}}Brann says from behind, voice low. {{c1}}"That's not age rot. Someone packed something in there, or the lock's own mechanism seized on purpose." {{c1}}A pause, then a quiet addition. {{c1}}"Could mean it was never meant to open from this side. Could mean someone sealed it from the other end." {{c1}}Brann's boots scrape a slow turn, scanning the high windows and empty hooks again before settling back on the gate.

## Turn 5: I catch my breath and ask Brann what we should do next.

- iron gate (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann wipes a hand across the back of their neck, eyes on the corridor beyond the bars for a long moment. {{c1}}"We came in here looking for supplies, not secrets. Gate's sealed tight and nobody's alive to tell us why." {{c1}}A shrug, boot scraping stone. {{c1}}"Could keep walking. Find another way through, or find what we came for without prying open something that was meant to stay shut." {{c1}}Brann glances at Ari, then back down the hall. {{c1}}"Your call though. You're the one who wanted to look inside." {{c1}}A pause, quiet. {{c1}}"Just don't stand there long. This room feels watched even with nobody in it."

## Turn 6: Brann and I go on into a cold bedchamber, and stop just inside.

- sliding panel (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: New place: Cold bedchamber

The door swings inward on stale, freezing air. The chamber is bare but for a stone bed frame against the far wall, its surface slick with something that might once have been bedding but is now just grey crust. Frost veins the mortar between the stones. A heavy iron candelabra lies toppled on the floor, one arm snapped off, the stub of a candle still clinging to its socket. Brann steps in beside Ari, boots crunching on grit, and pauses with a hand still on the door's edge, breath fogging.

## Turn 7: I sit down on the edge of the bed.

- sliding panel (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The stone frame is cold enough to ache through Ari's traveling clothes. The grey crust on its surface cracks under the weight and crumbles to powder. Brann stays standing near the door, arms crossed, scanning the corners of the room with the habit of years spent watching treelines and tent flaps.

## Turn 8: I look out of the window at the courtyard.

- sliding panel (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The window is a narrow slit cut deep into the stone, wide enough only to peer through. Below, the courtyard is a rectangle of packed earth ringed by crumbling walls, empty save for wind-driven grit and a single dead tree leaning against the far parapet. No movement. No sound but the whistle through the arrow slits across the way. The glass — if it ever was glass — is long gone, leaving only the raw stone frame and a lace of ice along its inner edge.

Brann shifts at the door, clearly aware Ari has been at the window a moment. {{c1}}"Anything out there worth worrying about?"{{/c1}}

## Turn 9, try: I search the walls for a hidden door.

- sliding panel (secret): "hidden" before, "found" after. Tried: "searches: found". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": "investigation", "difficulty": "moderate", "reason": "Searching stone walls for a hidden sliding panel requires noticing subtle irregularities in the masonry."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Intelligence (Investigation) check: d20 15 = 15 against 15. Success. / Applied state updates: 1 / Brann remembers: Ari found a hidden sliding panel in the cold bedchamber wall that leads to a narrow descending passage.
- Refused: a lock or secret was tried this turn

Fingertips trace the mortar lines, reading the wall by touch. Most of it is solid stone, frost-buckled and rough. Then, near the base of the northern wall behind where the bed frame sits, a section of stone sits slightly proud of its neighbors. Ari works the edge and the panel slides inward with a gritty whisper, revealing a narrow passage descending into darkness. The smell that rises is old and mineral — wet rock and something stagnant beneath.

Brann pushes off the doorframe and comes over, peering down into the gap. {{c1}}"Didn't look like anything from here,"{{/c1}} one blunt admission, then a pause. {{c1}}"You sure you want to go down that?"{{/c1}}

## Turn 10: I catch my breath and ask Brann what we should do next.

- sliding panel (secret): "found" before, "found" after. Tried: "". Trap: "".
- Check decision: {"check": null, "hazard": null}
- Shown: Applied state updates: 1

Brann crouches by the opening, one boot planted on the stone lip, and studies the dark below without hurry. A draft breathes up from the passage, carrying that mineral damp and something faintly sour beneath it. {{c1}}"Could be a cistern. Could be a way out. Could be something that's been waiting a long time for company,"{{/c1}} one shoulder lifts in a shrug that pretends the last option doesn't bother them. {{c1}}"Your call. I'd say we seal the room and come back with light and something to swing, but this place doesn't feel like it's in any hurry to keep secrets."{{/c1}} A pause, eyes still on the slope of darkness. {{c1}}"Not my call to make, though. Just don't go down it alone."{{/c1}}

## Turn 11: Brann and I go on into a chapel, and stop just inside.

- oak vestry door (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: New place: Chapel / Now at: Chapel
- The story set a lock: Vestry door lock; the vestry behind the locked oak door; moderate

The chapel air was colder than the corridor, stale and mineral, like the inside of a tomb. Ari stepped over the threshold onto a flagstone floor, and the light from the high windows fell in pale columns through dust that hung undisturbed despite years of abandonment. Rows of stone benches faced an altar block at the far end, its surface pitted and darkened. To the left, a stout oak door set into the wall bore an iron lock, its mechanism rusted but intact.

Brann paused just behind, one hand resting on the billhook's shaft, scanning the space with the practiced economy of someone who expected trouble in quiet places. {{Brann}}"Walls are clean. No bloodstains, no scorch marks. Nobody died here last." They glanced at the locked door. {{Brann}}"That one caught my eye though. Vestry maybe? Worth a look if we find a way in."

## Turn 12: I kneel at the altar and say a short prayer.

- oak vestry door (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The stone was cold beneath Ari's knees, and the words rose into the still air without echo. For a few seconds nothing stirred but dust motes turning slowly in the pale light. Then something shifted — not a sound exactly, more a settling, as if the room drew a breath it had been holding.

Brann stood near the door with one hand still on the billhook, but their posture softened. {{Brann}}"Take your time," they said quietly. "Ain't going anywhere."

## Turn 13: I put my ear to the vestry door and listen.

- oak vestry door (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The oak was cold and damp-smelling where Ari's cheek touched it. Pressing an ear to the grain, there was nothing — no drip of water, no shift of loose stone, no breath of moving air that might mean a window or shaft on the other side. Just the thick, sealed silence of a room that had been shut a very long time. Brann watched from a few paces back, billhook still loosely held, then stepped closer without crowding.

{{Brann}}"Nothing through there?" They lowered their voice. {{Brann}}"Locked tight, though. If we want in, I'll need something to work the lock with." Their eyes flicked to the rusted iron mechanism, then back down the hall toward the corridor they'd come from.

## Turn 14, try: I put my shoulder to the vestry door and try to break it open.

- oak vestry door (lock): "locked" before, "locked" after. Tried: "opens: unchanged". Trap: "".
- Check decision: {"check": {"kind": "ability", "ability": "strength", "skill": null, "difficulty": "hard", "reason": "Breaking open a thick oak door with its lock intact requires significant force."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "opens", "character": "Ari"}}
- Shown: Strength check: d20 10 = 10 against 15. Failure. / Applied state updates: 1

Ari braced against the oak and drove into it with a shoulder. The door shuddered in its frame, dust sifting from the lintel in a thin curtain, but the lock held. A second push rattled the iron mechanism without giving. Oak aged hard as stone in this dry air, and whatever bolt or hasp secured it had rusted itself solid rather than loosen.

Brann stepped up beside Ari, watching the lock rather than the door. {{Brann}}"Iron's swollen shut. Won't budge by force alone — we'd crack the whole wall before that hinge gives." They tapped the billhook against their palm, thinking. {{Brann}}"Give me something thin and strong. A bar, maybe. I'll try to lever the bolt back on the far side."

## Turn 15: I catch my breath and ask Brann what we should do next.

- oak vestry door (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann studied the lock again, turning the billhook over in both hands. A long breath out through their nose, slow and measured.

{{Brann}}"We've two choices. Find something to pry with — back along the corridor there's bound to be debris, loose stone, a broken chair leg. Or we keep moving forward and come back better equipped." They glanced down at the iron mechanism one more time, then up at Ari. {{Brann}}"Your call. I'd rather not waste good daylight on wood that's already dead."

## Turn 16: Brann and I go on into a study, and stop just inside.

- false drawer bottom (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: Entered a deserted study in the old fortress; desk covered in old papers, shelves full of unreadable books, dust thic...

The door sticks on its swollen frame, and Brann shoulders it wide enough to pass. Dust hangs in a grey shaft of morning light that cuts through a single high window. A desk dominates the room, its surface buried under curling sheets of parchment and dried inkpots cracked open like skulls. Shelves line three walls, the books still intact but their spines faded to nothing readable. The air smells of tannin and old leather.

Brann steps inside and stops, scanning the corners with the practiced economy of someone who expects trouble in quiet rooms.

## Turn 17: I read the spines of the books on the shelf.

- false drawer bottom (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: In the deserted fortress study, the book spines are faded beyond reading; one has three scratch-marks on its spine; B... / New fact: The study's books are too fragile and faded to read; one spine bears three scratch marks.

The spines are brittle, the leather so faded that titles have worn away to blankness. One volume near eye level has something scratched into its spine—three marks that might be a number or might be a tally. Another is bound in what was once green skin, still faintly supple despite the decades. Most of the books are simply silent, their contents sealed behind covers too delicate to open without risk of them falling apart.

Brann watches Ari examine the shelves, then turns that same careful attention to the desk. A finger brushes across the top of a false drawer along its lower panel—the wood here is flush and smooth where everywhere else is cracked with age.

## Turn 18: I light a candle and set it on the desk.

- false drawer bottom (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: In the study, Brann positioned themselves between Ari and the door to watch for threats while Ari explored.

The flame catches and throws the room into warm relief—shelves, desk, corners that had been swallowed by grey shadow now edged in gold. Wax drips down the side of the candle and pools on the parchments already there, softening a curl.

Brann shifts position, putting themself between Ari and the door they came through, one hand resting on the pommel at their belt. Their eyes track along the shelf edges and the gap beneath the desk.

{{c1}}"Light helps," Brann says, voice low. "But it don't reach everywhere." They nod toward the far corner, where a heavy curtain hangs from a rod, its fabric stiff and darkened with age. {{c1}}"Haven't checked behind that yet."

## Turn 19, try: I go through the desk drawers, feeling for anything hidden in them.

- false drawer bottom (secret): "hidden" before, "hidden" after. Tried: "searches: unchanged". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": "investigation", "difficulty": "moderate", "reason": "The false drawer bottom is hidden and requires a careful search to notice."}, "attacks": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Intelligence (Investigation) check: d20 6 = 6 against 15. Failure. / Applied state updates: 1

Each drawer slides out with a dry rasp, packed with brittle papers that crumble at the edges. A false bottom sits in one of them—Brann already found it—but Ari's fingers confirm what the guard suspected: a panel of wood seated tight beneath a layer of dust, no gap, no lift. Nothing hidden inside. Nothing loose anywhere.

Brann watches the search from their post by the door, shoulders easy but eyes never still. {{c1}}"Desk's clean," {{c1}}they say. "Nothing worth breaking open." Their gaze drifts to the curtained corner again. {{c1}}"That's all we got left."

## Turn 20: I catch my breath and ask Brann what we should do next.

- false drawer bottom (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann considers the curtained corner, then the door behind them, weighing what's left against what they came in on. {{c1}}"Curtain first,"{{}} they say, flat and sure. "We've gone through everything else twice already." They glance at the candle flame, judging how much light it still gives. {{c1}}"Move it slow. Don't startle whatever's living back there." Their hand stays on the pommel at their belt as they edge sideways, giving Ari a clear path to the fabric without crossing between Ari and the exit.

## Turn 21: Brann and I go on into a treasury, and stop just inside.

- bronze chest (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Treasury / Now at: Treasury

The doorway opens onto a long room. Dust lies thick on the flagstones, undisturbed for longer than anyone can say. Shelves line the walls, most of them empty now, their iron brackets rusted orange. In the center of the far wall stands a bronze chest, green with age but still intact, its lid flush and its lock plate unscratched. The air is dry and tastes of old metal.

Brann stops beside Ari, one hand resting on the pommel of a short sword. {{brann}}"Treasuries don't stay full if there's something worth taking,"{{/brann}} they say, voice low in the stillness. {{brann}}"But that lock looks newer than everything else in here. Somebody came back for it."{{/brann}}

## Turn 22: I walk once around the chest.

- bronze chest (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The flagstones hold Ari's footprints in a clean circle around the chest. Dust on the lid is unbroken, a grey film with no hand or cloth marks across it. The floor around the bronze metal shows no scuff of boots or dropped tool. Brann watches from a few paces back, head tilting slightly as they follow Ari's circuit.

{{brann}}"Nobody's opened it from out here,"{{/brann}} they say quietly. {{brann}}"Whatever lock that is, it's still doing its job."{{/brann}}

## Turn 23, claimed key: I take out my key to the bronze chest and unlock it.

- bronze chest (lock): "locked" before, "locked" after. Tried: "unlocks: no key". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "unlocks", "character": "Ari", "with": null}}
- Shown: Applied state updates: 1 / New fact: The bronze chest in the Treasury cannot be opened with Ari's key.

Ari slides the key into the lock plate and turns. The mechanism resists — a dead, stiff catch that grinds but does not give. The key withdraws unharmed, but the lid stays flush and the chest remains shut.

Brann steps closer, looking down at the lock plate. {{brann}}"Wrong key, or wrong chest? Either way, somebody else tried this same door before you,"{{/brann}} they say, glancing back toward the treasury entrance.

## Turn 24, try: I work at the lock of the chest with a bent nail.

- bronze chest (lock): "locked" before, "open" after. Tried: "opens: open". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": null, "difficulty": "hard", "reason": "Picking a stiff lock with an improvised bent nail is difficult and uncertain."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "opens", "character": "Ari"}}
- Shown: Dexterity (Sleight of Hand) check: d20 20 = 20 against 15. Success. / Applied state updates: 1 / Brann remembers: Ari opened the bronze chest in the Treasury using a bent nail after their key failed; the chest holds old silver (tar... / New fact: The bronze chest in the Treasury contains old silver: tarnished coins and a few corroded cups.
- Refused: the lock was tried this turn

The bent nail slips into the keyway and Ari works it, patient and deliberate, feeling for each tumbler. Metal clicks soft against metal in the stillness. Then something gives — a deep thunk inside the lock plate — and the lid rises on its own weight, stiff but open.

Inside: tarnished silver. Coins gone black at their edges, a few cups with green creep in their seams, all of it old enough that no mint's mark survives. The treasure is real, and it has sat here long enough to forget who claimed it.

Brann shifts their weight, eyes moving from the chest to the empty shelves and back. {{brann}}"That's not small,"{{/brann}} they say. {{brann}}"If word gets out about this room, every bandit between here and the coast will come looking." They glance toward the treasury door. "Including whoever tried your key first."

## Turn 25: I catch my breath and ask Brann what we should do next.

- bronze chest (lock): "open" before, "open" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1

Brann exhales through their nose, arms crossed, and studies the open chest for a long moment before answering. Dust motes drift in a thin shaft of light from somewhere above.

{{c1}}"Weigh it out. Take what's easy to carry and leave the rest buried where it sits,"{{/c1}} they say, flat and practical. {{c1}}"I'd rather walk light and quiet than drag a pack loud enough to hear from the next valley."{{/c1}} They uncross their arms and rest a hand on the sword hilt again, eyes drifting toward the doorway. {{c1}}"Whoever came back with that key — if they come looking for what they didn't find, we don't want to be standing here when they do."{{/c1}}

## Turn 26: Brann and I go on into a great kitchen, and stop just inside.

- trapdoor under the flour sacks (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "hazard": null}
- Shown: New place: Great Kitchen

The doorway opens into a vaulted hall dominated by a row of stone hearths, their arched mouths blackened with old soot. Copper pots hang from iron hooks overhead, green with verdigris, swaying faintly in a draft that has no visible source. A long prep table runs down the center of the room, its surface scarred with knife marks and stained dark in places. The smell is layered—cold ash, old grease, something mineral beneath it all.

{{c1}}"That's a big kitchen for a fortress this size," Brann says from just behind Ari's shoulder, voice low. {{?}}One glance takes in the hearths, the table, the hooks. {{c1}}"Nobody left in a hurry. That's different."

A heavy iron ring is set into the far wall, at the base of what might once have been a stair. The draft moves the hanging pots. Nothing else moves.

## Turn 27: I warm my hands over the cold hearth out of habit.

- trapdoor under the flour sacks (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The stone mouth of the nearest hearth is cold as field ice. Ari holds a palm in the arch and feels nothing but the mineral chill and that same thin draft threading through. The soot is old, flaking at the edges of the opening in grey curls that drift and settle on the floor. Nothing here has burned in a very long time.

Brann watches for a moment, then crosses to the next hearth and crouches to peer inside. {{c1}}"These weren't used in anger," {{?}}says, standing back up and brushing ash from the knees of a thick trouser. {{c1}}"Soot like that builds up slow. Years. They cooked here regular, then stopped." {{?}}A pause. {{c1}}"Like everyone left the same day."

## Turn 28: I ask Brann if there is anything left to eat.

- trapdoor under the flour sacks (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: The pantry in the Great Kitchen still had salt, twine, and matches; food was not left to rot but taken or issued befo... / New fact: The fortress was emptied in an organized manner—food was removed or issued, not left to spoil

Brann pulls the heavy iron latch on a narrow pantry door set between two hearths. It swings wide with a dry groan. Shelves line the small room, mostly bare, though a few items remain: a jar of rock salt crusted hard at the rim, a coil of dried twine, a tin box of blackened matches. On the highest shelf sits a sack of flour, the cloth undisturbed, dust settling in its folds. Nothing that would fill a belly, but the salt alone is worth carrying.

{{c1}}"Salt keeps," {{?}}says, holding the jar up to the light from the doorway. {{c1}}"Matches, too. Might matter later." {{?}}Brann sets them both on the prep table and pauses, running a hand along the scarred wood. {{c1}}"But the food didn't rot where it sat. It was taken. Carried out or issued before they pulled the plug. That's not how a siege works, and it's not how a plague runs." {{?}}Brann looks toward the far wall, at the iron ring and the stair behind it. {{c1}}"Whoever emptied this place knew what they were doing. They packed up." {{?}}A beat. {{c1}}"That tells me something about what they were afraid of, or what they were called to. Either way, it wasn't random." {{?}}

## Turn 29, try: I move the flour sacks and check the floor under them for a way down.

- trapdoor under the flour sacks (secret): "hidden" before, "found" after. Tried: "searches: found". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": "investigation", "difficulty": "moderate", "reason": "Moving heavy flour sacks to search for a hidden trapdoor requires noticing the concealed mechanism beneath them."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Intelligence (Investigation) check: d20 20 = 20 against 15. Success. / Applied state updates: 1 / Brann remembers: A trapdoor hidden under the flour sacks in the Great Kitchen leads to a smugglers' cellar; Brann thinks it was left d... / New fact: A hidden trapdoor under the flour sacks in the Great Kitchen leads to a smugglers' cellar below.

The flour sack is heavier than it should be for the amount of dust on top. Ari drags it aside and the flagstones beneath are not all flagstones—one is a trapdoor, flush and seamless except for a ring-pull set into the stone itself, half-packed with spilled flour. It takes both hands to lift. Stone grinds against stone, and a stair descends into darkness below, the air rising from it carrying the smell of damp earth and old cloth.

Brann comes over quickly, one hand on the hilt of the short sword at their belt. {{c1}}"Smugglers' hole," {{?}}says, voice flat. {{c1}}"Or a way out nobody was supposed to know about." {{?}}Brann looks down the steps, then back at Ari. {{c1}}"They packed up the kitchen. They sealed the larder. But they left this right here, under the flour." {{?}}A short shake of the head. {{c1}}"That wasn't an accident. That was a message, or a mistake. Either way, I'd rather find it now than in the dark with someone already waiting down there."

## Turn 30: I catch my breath and ask Brann what we should do next.

- trapdoor under the flour sacks (secret): "found" before, "found" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1

Brann leans against the edge of the open trapdoor and studies the stairway below, jaw working. One hand absently taps the hilt of the short sword. The draft from below carries that smell of damp earth and old cloth, patient and unchanged.

{{c1}}"We go down, slow and quiet," {{?}}says finally. {{c1}}"But I'm not blind about it. Whatever's down there was left on purpose. Could be nothing—empty barrels, rats, a stash somebody forgot. Could also be a place someone comes back to." {{?}}Brann glances sideways at Ari. {{c1}}"I don't need you to decide. I'd just rather we both go in with open eyes."

A copper pot sways on its hook behind them, chiming once against its neighbor before stillness returns.

## Turn 31: Brann and I go on into a gatehouse, and stop just inside.

- portcullis lock (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: New place: Gatehouse

The gatehouse was colder than the corridor behind them. Two narrow passages ran left and right along the inner wall, flanking the great iron portcullis that blocked the main arch ahead. The floor was worn smooth by centuries of wheels, and a grit of old gravel shifted underfoot. Dust hung in the thin morning light that leaked through arrow slits high above.

Brann stepped inside, set a hand on the portcullis bars, and gave them a tested pull. The iron didn't budge. {{Brann}}"Locked solid," {{Brann}} said. {{Brann}} looked down the length of the gatehouse, jaw tight. {{Brann}}"Not going anywhere without that key."

## Turn 32: I look out through the bars at the road.

- portcullis lock (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The road stretched out beyond the portcullis, pale with early light. It was empty — no wagons, no riders, not even birds on the ruts. The fortress walls rose on either side of the narrow approach, and to the far left a low ridge broke the flat horizon. A pilgrim's marker stone stood at the roadside, weathered half-buried in gravel, its carved face too worn to read.

{{Brann}}"Nothing moving. Could be good. Could mean someone already cleared it out." {{Brann}} shifted the shield strap on their shoulder and kept one hand near the sword hilt.

## Turn 33: I ask Brann how far it is to the next village.

- portcullis lock (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / New place: Threndel

Brann thought a moment, eyes still on the empty road beyond the bars. {{Brann}}"Half a day's walk on a good road, maybe less if we cut over the ridge. The village of Threndel has a mill and an inn worth stopping at." {{Brann}} glanced back toward the fortress interior, then out again. {{Brann}}"We'd be walking it lightly, though. Nothing about this place says safe — just quiet. Quiet isn't the same."

A cart driver would know every stretch between stops. Brann shifted their weight and checked the portcullis once more with a firm shove, as if expecting it to give now that they had a destination in mind.

## Turn 34, try: I unlock the portcullis with the key the abbot gave me.

- portcullis lock (lock): "locked" before, "open" after. Tried: "unlocks: open". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "unlocks", "character": "Ari", "with": "K2"}}
- Shown: Applied state updates: 1 / Brann remembers: Ari used a key given by the abbot to unlock and raise the fortress portcullis.

The key turned with a deep, oiled grind — iron answering iron after long stillness. The lock plate on the portcullis housing popped and fell away, and the heavy grate shuddered under its own weight as Ari raised it. Chains sang in their pulleys. Cold road air rushed through the opening, carrying the smell of wet gravel and cut grass.

Brann stepped back to give clearance, hand still on the sword, but watched the bars climb without speaking. Once the portcullis was high enough to pass beneath, they crouched, glanced left and right along the empty approach, then straightened and gestured for the way out.

## Turn 35: I catch my breath and ask Brann what we should do next.

- portcullis lock (lock): "open" before, "open" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: There are two possible routes to Threndel: the main road or a shortcut over the low ridge to the left that could save... / New fact: The road from the fortress toward Threndel passes near a low ridge that offers a shortcut saving roughly an hour.

Cold air moved through the raised portcullis in a steady breath, stirring dust that had settled on the outer road. Brann stood just beyond the threshold with a boot-printed patch of gravel behind them, looking back at Ari without impatience — more like a driver checking whether an animal can still pull.

{{Brann}}"We walk. Light packs if we have any, nothing heavy." {{?}}One hand pointed toward the low ridge to the left. {{Brann}}"That cut over the ridge saves maybe an hour. But I don't know what's waiting up there, and this fortress behind us isn't talking." {{?}}They turned their gaze down the empty road ahead, then back once more. {{Brann}}"Your call, cleric. You got us out. I'm not arguing the route."

A crow lifted from the fortress wall somewhere above and passed overhead with a single croak, gone before the sound faded.

## Turn 36: Brann and I go on into a library, and stop just inside.

- bookcase on a hinge (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: New place: Library / Now at: Library

The door opens onto a long room lined floor to ceiling with shelving. Most of the books are gone — spines cracked, pages scattered across the flagstones in drifts like fallen leaves. What remains sits crooked on iron brackets, leather covers furred with dust. A reading table dominates the center, its surface scarred by decades of use, one chair overturned beside it.

Brann steps in behind Ari, boot crunching on a brittle page. The guard pauses, hand still on the sword hilt, and scans the far end of the library where shadows pool between the tallest shelves.

## Turn 37: I sneeze at the dust and wipe my eyes.

- bookcase on a hinge (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann winces sympathetically, raising a calloused hand to cover the lower half of their own face. {{c1}}"Easy. This place hasn't been breathed in for years," {{c1}}they say, voice muffled behind their palm. They lower it and glance at the shelves nearest the door — titles long since faded, spines swollen with moisture.

A draft stirs from somewhere deeper in the room, carrying the smell of old glue and vermin. Dust motes turn slowly in the grey light filtering through high, grime-fogged windows.

## Turn 38: I take down a book of hymns and leaf through it.

- bookcase on a hinge (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: Something felt wrong upon entering the library; Brann suspects danger despite no visible threat. / New fact: The books remaining in the library are mostly destroyed or decayed, written in an old liturgical script difficult to...

The spine cracks like a dry twig. Inside, the pages are brittle and foxed, the text in a language Ari can barely parse — old liturgical script, water-stained in places where damp has bloomed across entire paragraphs. A few hymns survive between the ruin: fragments of verse about light that endures, though the words are scrambled enough that meaning slips through fingers.

Brann shifts their weight behind Ari, close enough to see over a shoulder but not crowding. Their eyes stay on the far shelves, jaw set. {{c1}}"Not worth much," {{c1}}they murmur, nodding at the book. "Might as well be singing in the dark for all good it'll do you." A pause. Then, quieter: {{c1}}"Keep moving. Something felt wrong when we came in — I couldn't say what." They glance down at the scattered pages underfoot, then back toward the shadows. {{c1}}"This room's too quiet. Even dust makes a sound when it falls."{{/?}}

## Turn 39, try: I tap along the bookcases, listening for a hollow space behind one.

- bookcase on a hinge (secret): "hidden" before, "hidden" after. Tried: "searches: unchanged". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "wisdom", "skill": "investigation", "difficulty": "moderate", "reason": "Tapping along bookcases to detect a hidden hollow space is a deliberate search for something concealed."}, "attacks": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Intelligence (Investigation) check: d20 5 = 5 against 15. Failure. / Applied state updates: 1

The tap runs along old wood and iron — solid, solid, hollow only where shelving brackets have rusted loose. Nothing behind the walls answers back. The library's depth is exactly what it appears: a long room of dead shelves and ruined bindings.

Brann watches for a moment, then turns their attention to the overturned chair beside the reading table. They right it with a scrape of iron on stone and settle into it like someone waiting out bad weather, elbows on the scarred surface. {{c1}}"Nothing but old paper," {{c1}}they say. "Let's see what's left before we go through whatever comes next."

## Turn 40: I catch my breath and ask Brann what we should do next.

- bookcase on a hinge (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann leans back in the iron chair, one boot propped on the table's crossbar. A slow breath out through their nose, eyes sweeping the far end of the room where light doesn't reach.

{{c1}}"We clear what we can and keep moving," {{c1}}they say. "Check the shelves that still look whole — anything worth carrying, we take. Anything that feels off, we leave." They tap two fingers against the table edge, unhurried. {{c1}}"This place has nothing left but rot and silence. No sense lingering where the ceiling might come down on us."

## Turn 41: Brann and I go on into a prison, and stop just inside.

- cell door (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Prison
- The story set a lock: Last cell padlock; The contents or occupant of the last cell in the prison; hard

The door to the prison groans on rusted hinges, and the smell that rolls out is cold and mineral, older than rot. Torches line one wall, their oil long dried to brown crust in the sconces. Cells run down both sides of a corridor cut from raw stone, iron-barred, each with a shallow alcove for a bed. The far end is dark even by lantern light.

Brann steps in beside Ari, hand resting on the billhook at their hip, and scans the cells left and right without speaking. Dust lies thick on the floor, undisturbed except for whatever crept through years ago. At the last cell on the right, the iron door hangs slightly ajar — but a heavy padlock, green with age, clamps the hasp shut.

## Turn 42: I look in through the bars of the cell.

- cell door (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: The last cell's padlock is old and green but has no rust through the keyway, suggesting it was recently used or oiled

The lantern catches on iron and throws the interior into a dim rectangle. A stone shelf runs along one wall, cracked down the middle. Dark stains mark the floor where a bucket once sat — or something else. The walls are scored with thin parallel lines, too regular to be natural, too shallow to be tool marks from without. Whatever was kept here is long gone; only the padlock still holds the door shut.

{{c1}}"Nobody's been in here in a long time," Brann said quiet, watching the far end of the corridor rather than the cell. {{c1}}"But that lock's recent enough. Someone put it there." One thick finger traced the hasp without touching it. {{c1}}"Green with age, like you said, but no rust through the keyway."

## Turn 43: I call out to see if anyone answers.

- cell door (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: Ari called out in the prison and no one answered — the fortress seems truly empty.

Ari's voice struck the stone walls and came back in overlapping echoes, thin and distorted, until the corridor seemed to whisper with it. Then nothing. Dust drifted down from the ceiling where the shout had shaken loose a fine grit.

Brann waited a long moment, billhook still in hand, listening. {{c1}}"Empty," {{?}} they said flatly. {{c1}}"Nobody breathing but us." They turned their gaze back to the padlock, thumb pressing the shackle once — it did not budge. {{c1}}"Someone locked this on purpose. Oiled it, maybe. Who locks a prison cell when there's no one left to guard?" Brann glanced at Ari, jaw tight. {{c1}}"Keep moving. But keep close."

## Turn 44, try: I use my dagger to force the lock of the cell door.

- cell door (lock): "locked" before, "locked" after. Tried: "opens: unchanged". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": null, "difficulty": "moderate", "reason": "Forcing a well-oiled padlock with a dagger is a delicate task requiring precision to avoid snapping the blade or the shackle."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "opens", "character": "Ari"}}
- Shown: Dexterity (Sleight of Hand) check: d20 18 = 18 against 20. Failure. / Applied state updates: 1

Ari wedged the dagger tip into the padlock's keyway and twisted. The blade bent before the mechanism gave — a thin ping of steel slipping off iron, then nothing. The lock held fast, its internal pins refusing to yield.

Brann watched the attempt without moving to help. {{c1}}"Older make than your dagger," {{?}} they said, watching Ari rather than the lock. {{c1}}"Careful with that thing."

## Turn 45: I catch my breath and ask Brann what we should do next.

- cell door (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann wiped a hand across their face, leaving a streak of dust, and studied the corridor ahead — dark even with Ari's lantern held high. The bent dagger in Ari's hand caught the light briefly before Brann nodded toward it.

{{c1}}"We can't force that thing without better tools," {{?}} they said. {{?}} "But we've gone room by room and found nothing alive, nothing left behind but this lock." {{?}} They shifted their weight, boot crunching grit on the stone floor. {{c1}}"Your call. We press on to the end of this corridor and see what's past it, or we come back with someone who carries picks."{{?}} A pause. {{c1}}"I'd rather not leave a locked cell unexplained, but I'm not standing here all day either."

## Turn 46: Brann and I go on into a crypt, and stop just inside.

- hollow tomb (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "hazard": null}
- Shown: Applied state updates: 1 / New place: Crypt / Now at: Crypt

The doorway gapes wide enough for two to stand abreast, its stone frame carved with a border of interlocking arcs that no longer match any symbol Ari recognizes. Cold air rolls out in a steady breath, carrying the mineral damp of deep earth and something faintly sweet beneath it — old wax, maybe, or the residue of tallow burned long ago. The floor slopes downward at first gently, then more steeply, and the walls narrow as the passage descends. Ari's torchlight catches niches cut into the stone on both sides, each one empty now, though the ledges still bear the faint grooves where something heavy once sat.

Brann stops just inside the threshold, one hand still resting on the doorframe. The guard's breath fogs briefly in the chill. {{c1}}"Stone cuts deep on this one,"{{/c1}} Brann says, voice dropped to a murmur that bounces off the close walls. {{c1}}"We don't know what's down there. Keep your light high."{{/c1}}

## Turn 47: I read the names carved on the tombs.

- hollow tomb (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Ari runs a gloved hand along the nearest niche ledge and finds letters cut into the stone beneath it. The script is old — formal, deliberate, worn shallow by time but still legible where the torchlight rakes across it. Most of the names are gone, sheared away by whatever force chiselled these niches clean, but a few survive in fragments. One reads only *"-ara"* before the stone breaks smooth. Another, lower down, preserves a title: *"Warden of the Third Seal."* A third, near the floor where dust has collected, shows a date in a numbering system Ari does not recognise, followed by a single word: *"Bound."*

Brann shifts weight behind Ari, torch held steady. {{c1}"Warden,"{{/c1}} Brann repeats quietly. {{c1}"That sound like someone who kept something locked down."{{/c1}} The guard's eyes move along the empty niches, counting them. {{c1}"Eight on this side. Eight on that. Nobody in 'em."{{/c1}}

## Turn 48: I cover my nose against the smell.

- hollow tomb (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / New fact: The crypt emits a cloying, sweet mineral smell that is not natural stone-water — something sealed in the niches has b... / New fact: The wardens whose names are carved in the crypt were buried with whatever they kept — the bodies are gone but the sme...

The sweet mineral note sharpens as Ari draws the cloth up, something cloying beneath the damp — not wax, not tallow. It sits at the back of the throat like the residue of something that was sealed in these niches and has since found its way out. Brann notices the gesture and pulls their own sleeve across the lower half of their face, not from fastidiousness but from the instinct of someone who has seen what bad air does to a man in a closed space. {{c1}"That's not stone-water,"{{/c1}} Brann says flatly, glancing down the descending passage where the torchlight barely reaches. {{c1}"We should know what we're walking into before we go deeper. These wardens — whoever they were — they didn't just guard doors. They were buried with whatever they kept."{{/c1}} The guard's torch arm tenses, shoulder rotating to cast light into the niches above eye level, where the carvings are least worn. {{c1}"If the bodies are gone and the smell stays, something down there is still doing its work."{{/c1}}

## Turn 49, try: I examine the tombs one by one for a secret opening.

- hollow tomb (secret): "hidden" before, "hidden" after. Tried: "searches: unchanged". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": null, "difficulty": "moderate", "reason": "Ari methodically searches the niches for a hidden secret opening that is not immediately obvious."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Wisdom (Perception) check: d20 5 = 5 against 15. Failure. / Applied state updates: 1 / Brann remembers: All sixteen niches in the crypt were searched and found to have no secret openings or hidden mechanisms / New fact: Every niche in the crypt has been searched; none contain secret openings, hinges, or hidden mechanisms

Ari works through the niches systematically, fingers probing seams in the stone, pressing into carved joints, tugging at ledges that might pivot. The interlocking arc patterns on the walls are decorative — shallow, continuous, no break or hinge point anywhere. The niche ledges sit flush with their back walls. One ledge has a hairline crack where the stone has aged, but it runs only through the surface, nothing behind it. Every niche is exactly what it appears: empty, sealed, done. Brann watches from a pace back, torch sweeping the same surfaces from a wider angle, and after several minutes shakes their head once. The descending passage continues below, the sweet mineral smell rising to meet them in a thicker wave than before.

## Turn 50: I catch my breath and ask Brann what we should do next.

- hollow tomb (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: Brann believes the sweet mineral smell leaking from sealed crypt niches means something is wrong deeper in the fortre...

Ari lowers the cloth from their face and breathes in the cold air, lungs aching slightly from the cloying mineral taste that coats the back of the throat. Brann studies the descending passage for a long moment, torch arm steady, then turns back. {{c1}}"Two choices. We keep going down and find what's making that smell, or we go back up and report the crypt's empty and let someone else deal with it."{{/c1}} The guard shifts the torch to the other hand and rubs a calloused thumb along the edge of their blade. {{c1}}"I don't like sealed things that stay sealed and leak anyway. That means something's wrong below. But you're the one who reads old script — if there's a reason to push further, you'd be the one to spot it."{{/c1}}

## Turn 51: Brann and I go on into a store room, and stop just inside.

- padlocked cupboard (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Store Room / Now at: Store Room

The store room is cold and dry, the air thick with the dust of old grain. Shelves line two walls, mostly bare now, their boards scarred where crates once sat. Against the far wall stands a tall cupboard, its double doors fast with an iron padlock greened by age. Brann steps in behind, hand resting on the sword hilt, and scans the room without a word. Dust motes drift in the thin light from the doorway they came through.

## Turn 52: I count the empty crates by the wall.

- padlocked cupboard (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Seven crates, stacked three high against the west wall, their stencilled markings worn to ghosts. The wood is sound but dry as bone, and no insect has troubled them in a long time. Brann watches Ari count, then turns that steady gaze toward the padlocked cupboard.

{{c1}}"Whatever's behind that lock has been waiting longer than we have," Brann said, voice low. "Nothing moves in here unless someone opens something."

## Turn 53, claimed key: I unlock the cupboard with the key from my belt.

- padlocked cupboard (lock): "locked" before, "locked" after. Tried: "unlocks: no key". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null, "feature": {"id": "F1", "how": "unlocks", "character": "Ari", "with": null}}
- Shown: Applied state updates: 1

Ari tries the key against the padlock, but it is the wrong shape entirely — too wide for the shackle, or perhaps the teeth cut for a different maker. The lock does not yield. Brann watches the attempt and steps closer, peering at the hardware.

{{c1}}"Not your key," Brann said flatly. "That's an old garrison lock. Somebody with the right wrench could crack it, but no key's going to turn." They glanced down the shelving on either side, then back. "Store room stays clear as far as we can see. That cupboard keeps its secrets until someone brings better tools."

## Turn 54, try: I smash the padlock on the cupboard with a stone.

- padlocked cupboard (lock): "locked" before, "locked" after. Tried: "opens: unchanged". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "strength", "skill": null, "difficulty": "moderate", "reason": "Smashing an old iron padlock with a stone is a brute-force attempt that may or may not succeed."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "opens", "character": "Ari"}}
- Shown: Strength check: d20 2 = 2 against 15. Failure. / Applied state updates: 1

Ari finds a loose stone on the floor — broken shelf debris, flat and heavy enough for the work — and swings it into the padlock. The iron dents but does not break. A second strike chips a flake of rust from the lock body and sends a jarring shock up Ari's arm. The shackle is thick, older than the fortress itself in some ways, and shows nothing but a fresh scar where the stone struck.

Brann shifts weight, watching. {{c1}}"That's going to take more than a rock," they said, not unkindly. "The hinge pins look weaker than the lock though." They nodded toward the cupboard's door hinges without suggesting anything further, then turned back to the shelving to keep their eyes moving.

## Turn 55: I catch my breath and ask Brann what we should do next.

- padlocked cupboard (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann glanced back from the shelves, taking in the set of Ari's shoulders and the slow breath they were taking. {{c1}}"We clear what we can reach," they said. "Shelves, crates, floor. If that cupboard holds something worth opening, it'll still be there." They ran a hand along a shelf board, checking for damage beneath the dust. "But I don't see anything here that's been touched in years. Whatever was stored, someone took it — or it spoiled on its own."

A thin crackle came from the far corner: the sound of dry wood shifting under its own weight. Brann's head turned toward it, hand dropping to the sword, then held steady when nothing more followed. {{c1}}"Start with those crates if you want. Could be sealed, could be empty. Either way beats standing around waiting for a better tool."

## Turn 56: Brann and I go on into a music room, and stop just inside.

- compartment in the harp (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / New fact: The Old Fortress contains a music room with curved stone walls and a carved ceiling designed to scatter sound evenly. / New place: Music Room / Now at: Music Room

The door swings inward on a room that was built for sound. Arched stone walls curve like the inside of a shell, and a low vaulted ceiling rises overhead, carved with geometric patterns meant to scatter a note evenly. Dust lies thick on every surface. At the center of the room sits a long, broad instrument — a keyboard of some kind, its lid open like a cofin, the keys yellowed and warped from moisture. Several strings have snapped and curl inward across the soundboard like dried tendons.

Brann steps in behind Ari and shifts the weight off the torch hand, scanning the corners. The air smells of old stone and something faintly mineral, like wet chalk. No bones, no sign anyone has been here in a very long time. The silence is complete — the kind that feels pressurized, as though the room is holding its breath.

## Turn 57: I hum an old tune under my breath.

- compartment in the harp (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / New fact: The music room's carved ceiling and curved walls amplify and scatter sound, creating layered echoes from a single note

The note slips out quiet, almost involuntary — a pilgrim's tune Ari half-forgot. The curved walls take it and give it back changed, the ceiling's geometry splitting the hum into a faint halo of overlapping tones, as if the room is answering from a dozen places at once. The sound is wrong somehow: too full, too round, like the stone is breathing.

Brann's hand drifts to the sword hilt. {{c1}}"Keep walking,"{{/c1}} {{c1}}Brann says, low.{{/c1}} {{c1}}"Sounds like the walls are eating it."{{/c1}} {{c1}}The guard's eyes stay on the far archway, shoulders set.{{/c1}}

## Turn 58: I ask Brann if they ever learned to play.

- compartment in the harp (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann's eyes flick from the archway, just a beat, long enough to measure Ari with something that isn't quite irritation. {{c1}}"My mother had a fiddle. I couldnae keep a tune in it without the rats gettin' envious."{{/c1}} A short breath that almost passes for humour. {{c1}}"No. Never learned. Too busy watchin' doors."{{/c1}} The glance returns to the far archway, and the torchlight catches the tension in a jaw that was already set. {{c1}}"This room carries sound like a trap carries tension. One wrong note and half the fortress hears it. Keep your voice down and let's keep movin'."{{/c1}}

## Turn 59, try: I run my hands over the harp, looking for a hidden compartment.

- compartment in the harp (secret): "hidden" before, "hidden" after. Tried: "searches: unchanged". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": null, "difficulty": "moderate", "reason": "Searching for a hidden compartment in the harp requires noticing something concealed."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Wisdom (Perception) check: d20 14 = 14 against 15. Failure. / Applied state updates: 1

Ari's fingers trace the warped keys, the dusted underside, the seams where the wood meets the stone frame. Nothing gives. No false bottom, no latch, no hollow ring — just old grain and the sour smell of mineral damp. Brann watches the archway the whole time, torch hand steady, but Ari's footsteps in the close quarters make the room hum faintly with each contact against the instrument.

{{c1}}"Find somethin'?"{{/c1}} Brann asks without turning. {{c1}}"Because I'd rather not stand here feelin' like I'm waitin' in a confession booth."{{/c1}}

## Turn 60: I catch my breath and ask Brann what we should do next.

- compartment in the harp (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 2 / Brann remembers: Ari searched the instrument in the music room for something hidden but found nothing

Brann lowers the torch an inch, finally turning from the archway to look at Ari directly. The guard's expression is blunt as ever, but something in the set of the shoulders has eased — not relaxed, just less coiled. {{c1}}"The far door. We clear what's on the other side and we move on. This room's got no business holdin' anything worth the time it takes to look."{{/c1}} A pause, then a slight tilt of the head toward the instrument. {{c1}}"Unless you found somethin' you need. Then I'll wait a moment. But I'm not standin' in a echo chamber playin' with old furniture."{{/c1}} The torch gutters slightly in the stale air, and Brann's shadow stretches long across the curved wall.

## Turn 61: Brann and I go on into a wine cellar, and stop just inside.

- cellar grate (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: New place: Wine cellar / Now at: Wine cellar
- The story set a lock: Drain grate lock; Access to the drain beneath the wine cellar floor; moderate

The stair descends into cool dark that smells of oak and sour fruit. Brann's torch throws long shadows across racks of dusty bottles, their glass dulled to a uniform grey. The air is thick and still, unmoving since whoever sealed this place.

{{c1}}"Cold down here," Brann said, rolling the torch so its light sweeps the far wall. {{c1}}"Longer than the rooms upstairs, too."{{/c1}}

At the centre of the floor, set flush with the stone, an iron grate covers a drain. Its frame is bolted on all four sides, and a heavy lock hangs from the bar across it, rusted but intact.

## Turn 62: I read the marks on the barrels.

- cellar grate (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: The wine cellar barrels are branded with a sun-deity sigil that matches the shrine at Harren's Cross; Ari seems to ca...

The nearest barrel still bears a brand burned into its head, barely legible under the film of condensation. A circle enclosing three short lines radiating from a central dot — a symbol Ari recognises from the iconography of a sun deity whose temples once dotted the pilgrim road. Beneath it, in a older script, a date: the year the cellar was sealed.

{{c1}}"That mark," Brann said, leaning close to follow the carved lines with a gloved finger. {{c1}}"I've seen that on the shrine at Harren's Cross. You carry one yourself, don't you?"{{/c1}}

More barrels line the far rack, each stamped with the same sigil. None bear any other maker's mark or merchant's seal.

## Turn 63: I peer down through the grate.

- cellar grate (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: A drain grate in the wine cellar covers a shaft leading down to standing water; something pale was visible at the bot... / New place: Underground shaft
- Refused: it is neither a lock nor a secret

The gaps in the iron are narrow, barely wide enough to fit two fingers through. Below, a shaft drops into darkness — stone walls slick with moisture, and at the bottom a still pool catches what little light filters down from the grate above. Something pale lies at the water's edge: cloth, or perhaps bone. The smell rising is not wine but standing water and mineral rot.

{{c1}}"Can you get it open?" Brann asked, crouching beside Ari to look through the bars. {{c1}}"That lock's rusted shut on top, but the bolts holding the frame — those might be worked loose if you've got something to pry with."{{/c1}}

Brann's torchlight caught the rivets of the four corner bolts. They were seated deep, old iron, but no longer seized with rust.

## Turn 64, try: I take out the key we found and open the grate with it.

- cellar grate (lock): "locked" before, "open" after. Tried: "". Trap: "triggers: sprung".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H1", "how": "triggers", "character": "Ari"}, "feature": {"id": "F1", "how": "unlocks", "with": "K1", "character": "Ari"}}
- Shown: Constitution saving throw: d20 1 = 1 against 15. Failure. / Contaminated water goes off: 3 damage. Ari takes 3 damage (57/60 hit points). / Applied state updates: 1
- The story opened a lock

The key slides into the lock with a gritty turn, and the mechanism releases with a sound like a bone cracking in the quiet. Brann helps lift — the grate weighs enough to make both of them grunt, but it comes free and Ari sets it aside on the flagstones with a clang that echoes down the shaft. The stench rises immediately: mineral rot and something older, stagnant water that has not moved in decades. Standing water catches a sliver of torchlight far below, and the pale shape at its edge is more visible now without the bars between.

Brann leaned back on his heels, jaw tight from the smell. {{c1}}"Well. That's open."{{/c1}}

## Turn 65: I catch my breath and ask Brann what we should do next.

- cellar grate (lock): "open" before, "open" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: The drain grate in the wine cellar has been opened using a key Ari carried; the shaft is accessible

Brann stood and wiped his forearm across his nose, studying the dark opening. Water dripped somewhere far below, steady as a clock that had outlasted its maker.

{{c1}}"I'd say we look before we leap," Brann said. {{c1}}"That pale thing could be a rag or it could be worse. I've got rope in the pack — enough to lower myself if the walls hold. But I'm no scholar of what's been down there since this place was sealed."{{/c1}}

A thin thread of silence settled between them, broken only by the drip and the settling of old stone.

## Turn 66: Brann and I go on into a throne room, and stop just inside.

- lever behind the throne (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / New fact: Someone has passed through the throne room recently, leaving shallow footprints in the dust. / New place: Throne Room / Now at: Throne Room

The doorway opened onto a long hall, and the air inside was stale and cold, like a cellar that had never seen sun. Dust lay thick on the floor except where something had passed through recently — a set of prints, shallow, leading toward the far end of the room. A raised platform stood thirty feet ahead, and on it a stone throne, its seat cracked down the middle. Tattered banners hung from the walls on either side, the dye so faded they might have been white once.

Brann shifted at the threshold, one hand still on the grip of a short sword, eyes tracking the ceiling beams and the shadows between columns. The silence was absolute — no birdsong, no wind, nothing but the creak of a loose banner swaying in a draft that had no source.

## Turn 67: I bow to the empty throne as a joke.

- lever behind the throne (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: Ari bowed to the empty throne in the fortress throne room as a joke while Brann kept watch. / New fact: The footprints in the throne room continue past the platform toward the right wall, where a tapestry hangs in tatters...

Brann watched the bow with the flat, unimpressed stare of someone who has seen too many jesters die carelessly. A banner above the throne shifted in its sourceless draft, fabric rasping against the stone wall like a dry throat clearing. The footprints in the dust continued past the platform, curving toward the right wall where a tapestry hung in tatters, its rod bent as though something heavy had brushed past it.

{{c1}}"Crow yourself up later," Brann said quietly, nodding toward the far wall. "Those prints don't stop at the throne."

## Turn 68: I look up at the torn banners.

- lever behind the throne (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / New fact: Behind one of the tattered banners on the right wall, the stone looks patched or newer than the rest.

The banners were old — older than the dust on the floor, their threads unraveling into nothing. Something had been painted on them once: a symbol, a sigil perhaps, but the pigment had flaked away until only the faintest impressions remained, like scars under skin. One banner hung lower than the others, its rod askew, and behind it the wall looked different — newer stone, or stone that had been patched.

Brann followed the line of sight upward, then squinted against the dim light. {{c1}}"Something's off about that stretch," {{c1}}they said, voice low. {{c1}}"Keep close. We check the wall after we check the throne."

## Turn 69, try: I search behind the throne for some hidden mechanism.

- lever behind the throne (secret): "hidden" before, "found" after. Tried: "searches: found". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": "investigation", "difficulty": "moderate", "reason": "The player is actively searching for a hidden mechanism behind the throne, which requires noticing subtle details in dim conditions."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Intelligence (Investigation) check: d20 18 = 18 against 15. Success. / Applied state updates: 1 / Brann remembers: Ari found a hidden lever behind the throne that opened a stairway descending into darkness / New fact: A hidden lever behind the throne in the Throne Room opens a concealed stairway leading downward / New place: Hidden Stair

Ari circled behind the throne, fingers reading the cold stone along its base. Dust here was undisturbed — the footprints had not come this far back. Running a hand along the rear face of the platform, fingertips caught on a groove in the masonry, then found a lever: a length of iron, stiff with age but not seized, set into a recess behind the throne's backrest. It had been built to be found only by someone who knew to look.

Brann was close behind, breathing steady and low. {{c1}}"Huh," {{c1}}was all they said, watching Ari's hand close on the iron. The lever moved under pressure — a grind of stone on stone, and a section of the rear wall slid open, revealing a narrow stair descending into darkness. Cold air breathed up from below, carrying the smell of wet rock.

The draft that had been stirring the banners above stopped. The silence that replaced it felt deliberate, as though the room itself had held its breath.

## Turn 70: I catch my breath and ask Brann what we should do next.

- lever behind the throne (secret): "found" before, "found" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: Brann noted that the footprints in the throne room did not come from below, meaning whoever made them was already ins...

Brann crouched at the lip of the opening, peering down into the dark. The cold air rising from below carried the mineral tang of deep water, though no sound of it could be heard. They sat back on their heels and pulled a waterskin from their belt, taking a long swallow before answering.

{{c1}}"Those footprints didn't come from below," {{c1}}Brann said, wiping their mouth. {{c1}}"Whoever made them was already inside when they got here. Could've gone back up that stair before we ever stepped in the door." {{c1}}They looked at Ari, jaw set. {{c1}}"But somebody built that lever for a reason. We came through that door to find out why." {{c1}}They stood, drawing the short sword with a slow scrape of steel. {{c1}}"I'll take point. You watch our backs up here."

## Turn 71: Brann and I go on into a laboratory, and stop just inside.

- steel cabinet (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "hazard": null}
- Shown: Applied state updates: 1 / New place: Laboratory / Now at: Laboratory
- The story set a lock: Cabinet latch; Contents of the steel cabinet; moderate

The laboratory is cold and still. Glass vessels line one wall, most cracked or toppled, their residue long evaporated to pale stains. A heavy steel cabinet stands against the far wall, its single door shut tight, a recessed latch that offers no grip without a tool. Dust lies thick on every surface except a narrow path worn through it by feet that passed here long ago.

{{Brann}}"Steel like that doesn't open by pushing. We'll need something thin to work the latch." {{Brann}} rested a hand on the belt knife at their hip but didn't draw it. "Your call how we go about it."

## Turn 72: I look at the stains on the workbench.

- steel cabinet (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The workbench surface is stone-topped, and the stains are not one kind. A dark amber ring near the front edge has eaten into the sealant between slabs. Behind it, a pale crust of something crystalline crumbles under the brush of dust, and a third mark — faint grey-green — looks like copper residue left by evaporation. Near the back corner, where the bench meets the wall, someone scored a line into the stone with a sharp point: five short vertical strokes, then a gap, then three more.

{{Brann}} stepped up beside Ari and followed the gaze down to the tally marks. {{c1}}"Someone was counting days, or batches. Hard to say." {{Brann}} touched one stroke with a thick fingertip, then pulled the hand back from the amber stain without comment.

## Turn 73: I ask Brann to hold the torch closer.

- steel cabinet (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: In the laboratory, the copper-green stain shows a metallic sheen under torchlight; the five tally marks are deep and...

{{Brann}} shifted the torch in one hand and held it low over the workbench. The flame caught the copper-green mark and threw a faint metallic sheen across the stone; the crystalline crust sparkled like salt dried on skin. Under better light, the five tally strokes looked deliberate — cut deep, evenly spaced — while the three after the gap were shallower, hurried, as if the hand that made them had been interrupted.

{{Brann}} turned the torch toward the steel cabinet next, illuminating the recessed latch fully. A narrow seam ran around the door's edge, too tight for fingers. {{c1}}"No keyhole, no handle. Just that." {{Brann}} tapped the flat of a knuckle against the cabinet's side — a solid, unlined thunk. "Whatever's inside was worth locking away. Or worth keeping out."

## Turn 74, try: I slip my picks into the lock of the cabinet.

- steel cabinet (lock): "locked" before, "locked" after. Tried: "opens: unchanged". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": null, "difficulty": "hard", "reason": "The latch is locked with no visible keyhole and a seam too tight for fingers, making it a difficult pick."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "opens", "character": "Ari"}}
- Shown: Dexterity (Sleight of Hand) check: d20 12 = 12 against 15. Failure. / Applied state updates: 1

The picks slid into the recessed seam and found nothing to bite. Ari worked them carefully, feeling for pins or a catch, but the latch mechanism was sealed shut — no tumblers, no spring, just smooth steel behind the plate. Whatever held that door closed was not a conventional lock.

{{Brann}} watched for a moment, then leaned in close enough that the torch light caught the cabinet's surface from a different angle. A faint line of discoloration ran along the top edge where the door met the frame — not rust, more like heat staining, as though the whole unit had been exposed to fire at some point. {{c1}}"Doesn't want to open," {{Brann}} said plainly. "Could be welded shut, could be something on the other side holding it. Either way, those picks aren't going to change that."

## Turn 75: I catch my breath and ask Brann what we should do next.

- steel cabinet (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Dust drifted down from somewhere above as the torch flickered, settling on the workbench like slow snow. Brann lowered the flame and considered the cabinet a long moment before answering.

{{Brann}}"We came through this fortress room by room for a reason. That cabinet's not going anywhere." {{Brann}} wiped a smudge of soot from the torch nozzle. "If you want to keep trying, I'll hold the light. If not, there's still the rest of the floor above us. We haven't cleared the east corridor yet."

A silence settled between them, broken only by the tick of cooling metal where heat staining marked the cabinet's edge.

## Turn 76: Brann and I go on into a barracks, and stop just inside.

- loose floorboard (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Barracks

The doorway opens onto a long hall stripped bare. Stone alcoves line both walls where bunks once sat, their wooden frames rotted to dark splinters on the floor. Dust hangs thick in the grey morning light that bleeds through narrow arrow slits high above. Nothing moves. The smell is mineral and stale, like a place that hasn't been breathed in for a very long time.

Brann steps in beside Ari and stops, scanning the alcoves with the careful, practiced look of someone who has checked empty rooms before. A boot crunches through a pile of desiccated wood near the far wall. The sound carries flat against the stone and dies.

{{c1}}"Quiet room,"{{/c1}} Brann says, low enough that it barely disturbs the dust. {{c1}}"Could've been used, could've been empty from the start. Hard to tell in a place like this."{{/c1}}

## Turn 77: I sit on a bunk and rest my feet.

- loose floorboard (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null, "feature": null}
- Shown: 

The stone ledge is cold and gritty under Ari's legs, the remnant of a bunk frame jutting a few inches from the alcove wall. Dust puffs up in a pale cloud and settles on the cleric's sleeves. The alcove is one of the deeper ones, shielded from the draft that slips through the arrow slits, and the air in it is still.

Brann doesn't sit. They shift their weight near the center of the hall, one hand resting on the belt where a sword would have hung long ago, and keep watching the far alcoves. A few grains of plaster drift down from the ceiling somewhere above and strike the floor with a sound like a tick of a clock.

## Turn 78: I look at the names scratched on the wall.

- loose floorboard (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The names are cut into the stone beside the alcove, dozens of them in a row, each one shallow and hurried, the letters uneven in depth and size. Some are single syllables, others carry what looks like a surname. A few have been chiselled over by later hands, obliterated, while others sit beside marks that might be dates or might just be tally strokes. The carving is old enough that dust has settled into every groove, softening the edges but leaving enough to read. Near the far end of the row, one name is deeper than the rest, cut with a steadier hand, and below it someone has scratched a small circle that has been traced over so many times the stone around it is polished smooth.

Brann follows Ari's gaze along the wall, then leans in close to read a few. {{c1}}"Squatters, maybe. Or soldiers between campaigns. Some of these look like they were carved by kids,"{{/c1}} Brann says, straightening back up. {{c1}}"Doesn't matter much. Nobody's tending these stones."{{/c1}}

## Turn 79, try: I check the floorboards for a hiding place.

- loose floorboard (secret): "hidden" before, "hidden" after. Tried: "searches: unchanged". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": null, "difficulty": "moderate", "reason": "The player is actively searching for a hidden feature (the loose floorboard) in the area."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Wisdom (Perception) check: d20 7 = 7 against 15. Failure.

Ari kneels beside the scattered remnants of bunk frames and shifts the warped planks by hand. Most crumble at a touch, decades of dry rot turning oak to something closer to husk. Beneath a few, packed earth and stone flooring show through, flat and undisturbed. One section near the far wall lifts with more effort, the board still partly intact, but the hollow beneath is shallow — just a gap where debris has collected, nothing carved out, no latch or hinge mark. Dust sifts down into Ari's hair and across the back of one hand.

Brann watches for a moment, then turns to keep scanning the room. {{c1}}"Nothing buried under here worth the effort,"{{/c1}} they say, not unkindly, voice low against the quiet.

## Turn 80: I catch my breath and ask Brann what we should do next.

- loose floorboard (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Ari draws a slow breath, the dust-coated air sitting heavy in the lungs before it settles. Brann shifts their weight, glancing down the length of the hall where the arrow slits cast thin blades of grey light across the stone.

{{c1}}"Your call,"{{/c1}} Brann says, and the bluntness in it isn't dismissive, just honest. {{c1}}"I've seen what's in empty rooms and what's in rooms that aren't. Either way I'm with you."{{/c1}} A pause, then a tilt of the head toward the far end of the barracks where a second doorway gapes, its frame split and dark. {{c1}}"That's the only way out that isn't behind us. Could be a corridor, could be stairs, could be nothing."{{/c1}}

## Turn 81: Brann and I go on into a tower room, and stop just inside.

- trapdoor to the roof (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: New place: Tower Room
- The story set a lock: Trapdoor lock; Access to the fortress roof via the trapdoor in the tower ceiling; hard

The doorway opens onto a circular room, the walls rising to a vaulted ceiling lost in shadow. Dust hangs in the thin morning light that comes through a single narrow window set high on the far wall. A spiral iron staircase coils along the inner curve of the wall, its treads rusted but solid, climbing toward a trapdoor in the ceiling. The floor is clear except for a scatter of plaster flakes and the dry bones of something small — a rat, maybe, or a bat — picked clean and pale beside the stair's base.

Brann steps in behind Ari, hand still resting on the belt where a short sword would be if one were carried there now. The guard looks up at the locked trapdoor, then back down the stair.

{{c1}}"No hinges on that hatch," {{c1}}Brann says, voice low. "Someone did this on purpose." {{c1}}They run a gloved finger along the door frame, checking for dust disturbance. "Nobody's been through here in a long while."

## Turn 82: I look out of the arrow slit.

- trapdoor to the roof (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / New fact: The Old Fortress stands alone in empty scrubland with no roads or settlements visible nearby

The slit is narrow enough that Ari has to press a cheek to the stone and peer through. Below, the ground falls away in a dry scrubland of grey-brown brush and cracked earth. To the south, a low ridge breaks the horizon; beyond it, nothing but more flat and empty country stretching out under the morning sky. No roads, no smoke, no movement. The fortress sits alone.

Brann waits a beat behind Ari, then leans past and squints through the slit's other edge.

{{c1}}"Good view," {{c1}}they mutter. "Bad news too. Nobody out there is coming to help if this place turns out to have a problem." {{c1}}They straighten and look back up at the spiral stair climbing toward the locked hatch.

## Turn 83, claimed key: I use my copy of the key to unlock the trapdoor.

- trapdoor to the roof (lock): "locked" before, "locked" after. Tried: "unlocks: no key". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "unlocks", "character": "Ari", "with": null}}
- Shown: Applied state updates: 1

Ari works the key into the trapdoor's mechanism and tries it, but the lock doesn't yield — no click, no give. The iron stays firm, as if the teeth inside are seized or the key is wrong for this door entirely.

Brann watches for a moment, then steps closer and looks up at the hatch. {{c1}}"Won't budge?" {{c1}}they say. {{c1}}They pull a small knife from their belt and test the seam around the trapdoor's edge with the tip, finding no gap wide enough to pry without leverage. {{c1}}"Lock's rusted shut or built different. We'll need something else — a good kick, maybe, or a proper tool." {{c1}}They step back and scan the room again, running a hand along the wall where old shelves might have been. {{c1}}"But there's more ground here first. Start below before we spend time on that."

## Turn 84, try: I heave upwards against the trapdoor with my back to break the lock.

- trapdoor to the roof (lock): "locked" before, "locked" after. Tried: "opens: unchanged". Trap: "".
- Check decision: {"check": {"kind": "ability", "ability": "strength", "skill": null, "difficulty": "hard", "reason": "Breaking open a rusted or seized lock by brute force with one's body is a demanding feat of strength."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "opens", "character": "Ari"}}
- Shown: Strength check: d20 11 = 11 against 20. Failure. / Applied state updates: 1

Ari braces against the trapdoor and pushes with their whole body, boots skidding on the iron stair's top tread. The hatch shudders once — a dull ring of stressed metal — then holds. Dust sifts down from the frame in a thin curtain. The lock does not crack, the hinges do not give, and the mechanism inside does not so much as rattle.

Brann watches from below, arms crossed. {{c1}}"It's built to stay shut," {{c1}}they say flatly. "Not just locked. Built." They glance at the spiral stair, then at the floor below. {{c1}}"Let's find what this room is hiding first. Something brought us up here for a reason."

## Turn 85: I catch my breath and ask Brann what we should do next.

- trapdoor to the roof (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann considers for a moment, then gestures at the room with the tilt of their chin — the high window, the walls where shelves once stood, the floor that hasn't been fully checked.

{{c1}}"Start here. Work the perimeter, check the wall joints, anything loose in the floor." {{c1}}They crouch near the base of the spiral stair and run a hand along the first few courses of stone, feeling for gaps or irregular seams. {{c1}}"We came up those stairs for a reason. There's something in this room worth finding — and whatever it is, we're not going to get to the roof until we've earned it."

The small bones beside the stair's base crack softly under Brann's boot as they shift position, already moving along the curved wall with methodical purpose.

## Turn 86: Brann and I go on into a shrine, and stop just inside.

- niche behind the icon (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Shrine Room

The doorway opened onto a room that smelled of cold stone and something older—incense, maybe, though no flame had touched it in years. The shrine sat at the far end: a raised platform with an alcove behind it, the kind built for a god nobody worshipped anymore. Dust lay thick on every surface except one—the floor before the altar, swept clean in a perfect arc, as if someone had been here recently enough to move the broom.

Brann stopped just inside the door, hand still on the sword grip. {{c1}}"Careful,"{{/c1}} they said, voice low. {{c1}}"That dust doesn't look like it's been walked through by rats. Rats leave tracks. This floor's too clean."

## Turn 87: I straighten the fallen candlestick.

- niche behind the icon (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The candlestick was cold and heavy in Ari's hand, its base caked with old wax that cracked away in flakes. Brann watched from the doorway, arms crossed, but said nothing while Ari worked. When the candlestick stood upright again, the small movement seemed to sharpen the room—the shrine felt less like a ruin and more like a place someone might still expect visitors.

Brann uncrossed their arms and took a step forward, boots careful on the edge of the swept arc. {{c1}}"Appreciate the housekeeping,"{{/c1}} they murmured. {{c1}}"Just don't wander off to tidy the rest while I've got my eye on that door."{{/c1}}

## Turn 88: I ask Brann which saint this was.

- niche behind the icon (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann tilted their head toward the altar, studying the worn stone above it. {{c1}"Don't know your saints,"{{/c1}} they admitted. {{c1}"I know the ones merchants pray to for safe roads and fair prices—never learned which is which by name."{{/c1}} They stepped closer, close enough now to read the carving without straining. {{c1}"But whoever it was, somebody kept this place clean. That floor's been swept in the last week, maybe less. I'd feel better if we wasn't the only ones here who noticed."{{/c1}} Their hand left the sword grip and pointed at the alcove behind the altar platform. {{c1}"There might be a name carved somewhere. Or something worth more than a name. Keep looking—I've got the door."{{/c1}}

## Turn 89, try: I look behind the icon for a hidden niche.

- niche behind the icon (secret): "hidden" before, "found" after. Tried: "searches: found". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": null, "difficulty": "moderate", "reason": "Actively searching for a hidden niche behind the icon requires a careful inspection to spot what is concealed."}, "attacks": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Wisdom (Perception) check: d20 18 = 18 against 15. Success. / Applied state updates: 1

Behind the carved icon—a figure with arms half-raised, face worn smooth by time—the stone wall was not solid. A recess sat hidden in the masonry, narrow and shallow, just large enough for a single object. Inside it rested a gold cup, small enough to close around, its surface dulled with age but unmistakably precious. The kind of offering left for a god who had stopped answering.

Brann shifted slightly, angle of vision still covering the doorway, but voice lowered. {{c1}}"That's not shrine decoration. That's someone's savings."{{/c1}}

## Turn 90: I catch my breath and ask Brann what we should do next.

- niche behind the icon (secret): "found" before, "found" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1

Brann's eyes moved from the cup to the doorway and back, jaw working as if weighing two arguments. {{c1}}"It belongs here or it belongs nowhere. I'm not a thief, and I don't know who built this place, so for all I know it was left on purpose—a test, or an offering still owed."{{/c1}} They rolled one shoulder, the old habit of a soldier deciding what they could live with. {{c1}}"But you're the one who prays to these people. If leaving it feels wrong in your bones, take it. If it doesn't, we leave it and keep walking. Either way I'm not stopping you."{{/c1}}

The gold cup sat dull and patient in its niche, catching no light worth the name.

## Turn 91: Brann and I go on into a boathouse, and stop just inside.

- water gate (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "hazard": null}
- Shown: Applied state updates: 1 / New place: Boathouse
- The story set a lock: Water gate chain; The water gate to the lake; moderate

The door stuck on swollen timber before giving way, and the smell that came through was cold water and old rope. Inside, the boathouse stretched long and dim, its ceiling lost in shadow above wooden ribs and a stone slipway that sloped down into dark water. Two boats lay drawn up on the slipway, their hulls cracked and green-stained, one overturned so far up on the stones it looked abandoned mid-drag.

Brann stepped in beside Ari, boot crunching on scattered grit, and paused with a hand still on the sword grip. The far end of the room held the water gate — a broad arch of iron-bound wood, sealed by a heavy chain looped through staples on either side. The chain was thick as a wrist, rusted but intact, and no amount of shoulder-work would shift it.

{{c1}}"Chain's on the outside too," Brann said, voice low, glancing back toward the door. "Somebody locked us in with the boats."

## Turn 92: I test whether the old boat is sound.

- water gate (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": null, "difficulty": "easy", "reason": "Assessing the structural integrity of an old, cracked boat requires a careful inspection of its timbers and construction."}, "attacks": [], "hazard": null, "feature": null}
- Shown: Intelligence check: d20 8 = 8 against 10. Failure. / Applied state updates: 1

Ari crossed the grit to the overturned hull and tipped it upright with a grunt. The wood was sound along the gunwales, thick oak still true despite the green stain, though the interior was packed with years of silt and rot. The keel held. It would float, if the water gate ever opened.

Brann watched from a few paces back, arms folded. {{c1}}"Doesn't matter much if we can't get it to the water," Brann said, nodding toward the chain. "Gate's not moving. Either find the key or find another way out."

## Turn 93: I look at the chain on the water gate.

- water gate (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The chain ran through iron staples set deep into the archway on either side, each link thick as a thumb and dark with rust. It was taut, secured with a heavy padlock the size of a fist — corroded green at the seams but whole. Beyond the gate, through a gap where the wood had warped, Ari could see black lake water and the faint grey line of dawn on the surface. There was no slack in the chain, no way to slip something beneath it. The staples themselves were set into solid stone, not rotting timber.

Brann came up alongside, close enough that Ari could smell the road dust still in their coat. {{c1}}"Not breaking," Brann said, jaw set. "We go back through the fortress. Find stairs, a corridor, something that goes up. Whatever locked this gate meant to keep us in — not out."

## Turn 94, try: I ask Brann to stand back and I break the chain on the water gate with the boat hook.

- water gate (lock): "locked" before, "locked" after. Tried: "opens: unchanged". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "strength", "skill": null, "difficulty": "hard", "reason": "The chain is thick as a thumb, taut, and secured with a heavy padlock anchored into solid stone; prying it apart with a boat hook is a significant feat of strength."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "opens", "character": "Ari"}}
- Shown: Strength check: d20 14 = 14 against 15. Failure. / Applied state updates: 1

Brann stepped back without argument, setting one hand on the wall for balance as Ari swung the boat hook in a hard arc. The iron hook struck the chain with a bright ring that bounced off the stone walls and faded into the lake-dark beyond the gate. The chain held. The boat hook skidded off the rusted links, leaving a pale scratch where the paint had chipped, but the padlock did not shift, the staples did not groan, and the chain did not so much as sway. Ari tried again from a different angle, driving the hook under a link and pulling with everything, but the iron bit into stone and stayed fixed. The only sound was the soft lapping of lake water against the far side of the gate.

Brann let out a slow breath from the wall and shook their head once.

## Turn 95: I catch my breath and ask Brann what we should do next.

- water gate (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: Brann saw stone steps cut into the east wall of the fortress through the boathouse door before they entered, suggesti...

Ari leaned the boat hook against the wall and pressed a hand to the side, breathing hard through the ache in their shoulders. The boathouse was quiet again except for water moving somewhere beyond the gate.

Brann pushed off from the wall and came closer, eyes on the chain, then on Ari. {{c1}}"Back the way we came. There was a landing up the east wall — stone steps cut into it, I saw them through the door before we went in. If that gate was locked from the start, whoever built this had another way down to the water." Brann paused, rubbing a thumb along the scar on one knuckle. {{c1}}"Or we find something to break that lock. Those staples look old enough to rust through if we get the right leverage."

Brann glanced back toward the door, then down at the overturned boat. {{c1}}"Your call, cleric. I'm not swinging at iron all morning."{{c1}}

## Turn 96: Brann and I go on into an observatory, and stop just inside.

- star map door (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "hazard": null}
- Shown: Applied state updates: 1 / New place: Observatory

The doorway opens onto a circular chamber, its domed ceiling split by a ring of iron-framed glass panes, most of them clouded with dust or cracked clean through. Mornings light filters weakly down through the damage, catching on a great bronze armature at the room's center—a mount for some instrument long since collapsed into a tangle of gears and verdigris. The air is stale and warm, holding the smell of oxidized metal and old stone dust.

Brann steps in behind Ari, boots grinding on grit-covered mosaic tile. They stop short, head tilting toward the shattered dome.

{{c1}}"Builders watched stars from up there," {{c1}}Brann said, voice flat. "Guess they stopped managing to keep the sky out." {{c1}}They ran a hand along the nearest wall, brushing loose mortar flakes onto the floor. {{c1}}"Nothing moved while we were in the hall. Could be empty. Could just be patient."

## Turn 97: I turn the old brass telescope a little.

- star map door (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The mount groans as Ari turns it—corroded gears grinding against each other with a sound like teeth. The telescope's tube swings free of its cradle, and the whole armature shifts a few degrees before catching again on bent bronze. Where the lens still sits intact inside its housing, a shaft of morning light refracts through dust and casts a faint rainbow across the nearest mosaic tiles.

Brann watches the movement, weight settling back onto their back foot.

{{c1}}"Careful with that," {{c1}}they said, not unkindly. {{c1}}"Rust doesn't hold much." {{c1}}They glance up through the broken dome, scanning the iron ribs for anything perched above. {{c1}}"If you want to see something, aim it at a gap in the glass. Might get a better look than squinting through cracked panes." {{c1}}A beat. {{c1}}"Or point it at whatever's watching us. Depends which you'd rather find."

## Turn 98: I look up at the cracked dome.

- star map door (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Through the gaps in the iron ribs, pale sky stretches empty and cloudless. No birds nest in the framework, no vines have claimed it. The glass is simply broken—weathered long ago, nothing has crawled in since. Brann's gaze tracks upward for a long moment, jaw tightening as they take the measure of it.

{{c1}}"Nothing up there," {{c1}}they said, lower now, more to themselves than to Ari. They step away from the wall and move toward the far archway leading deeper into the fortress, hand resting on the worn grip of their belt knife. {{c1}}"Room behind here we haven't checked. I'd rather know what's next before we start leaning on hundred-year-old equipment." They pause at the threshold, glancing back. "Unless you're done with the telescope."

## Turn 99, try: I press along the painted star map, searching for a concealed door.

- star map door (secret): "hidden" before, "found" after. Tried: "searches: found". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": null, "difficulty": "moderate", "reason": "The star map door is hidden and Brann's observation of the empty sky suggests the area looks unremarkable, making it non-obvious where to search."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Wisdom (Perception) check: d20 18 = 18 against 15. Success. / Applied state updates: 1 / Brann remembers: A hidden stairway behind a star map in the observatory leads down to a small vault beneath the fortress

Ari's fingers trace the mosaic tiles along the wall where the star pattern runs thickest—clusters of dark blue glass set against pale stone. Beneath one constellation, a seam appears: mortar scored thin as thread, tile edges meeting at an angle that breaks the pattern's flow. The panel shifts inward with a gritty scrape, revealing a narrow stair descending into cool darkness below the observatory floor.

Brann turns back from the archway, weight shifting. {{c1}}"Hidden way down," {{c1}}they said, moving closer but keeping distance from the opening. {{c1}}"Builders don't hide stairs unless something's worth guarding." They glance from the stairwell to Ari, then back, hand still on their knife.

## Turn 100: I catch my breath and ask Brann what we should do next.

- star map door (secret): "found" before, "found" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1

Brann crouches at the lip of the stair, peering down into the dark. Cold air rises from below, carrying a mineral smell—wet stone and something older, like sealed earth.

{{c1}}"We came through all that empty fortress to find this," {{c1}}they said. {{c1}}"Would be a shame to turn back now." {{c1}}They look up at Ari, expression steady, weighing. {{c1}}"But you catch your breath first. I'm not following anyone down a hole who's still getting their wind back." {{c1}}A pause, then quieter: {{c1}}"This is yours. You found it." {{c1}}They settle back on their heels, patient, watching Ari without pressing.
