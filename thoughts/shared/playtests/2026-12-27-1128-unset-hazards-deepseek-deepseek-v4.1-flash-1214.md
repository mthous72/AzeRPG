# Unset trap playtest (#1128, step 4): deepseek/deepseek-v4.1-flash-1214

One campaign, 100 turns, with no trap stored by the script. 0 failed. Cost reported: $0.0543.

| Measure | Turns |
| --- | --- |
| Triggers where a trap was rolled, of 20 (bar: 18 of 20) | 18 (4, 9, 14, 24, 29, 34, 39, 44, 49, 54, 59, 64, 69, 74, 79, 84, 94, 99) |
| Triggers with a save and no trap | 0 |
| Traps made up on another turn (bar: 0) | 0 |
| Traps the story had set, going off on another turn | 0 |
| Hazard answers the engine ignored | 0 |
| Damage the story proposed on the turn, passed over | 0 |
| Damage the story added on the turn | 0 |
| Damage the story added on another turn | 3 (77, 80, 95) |
| Traps set, on any turn | 0 |
| Numbers or rules words in the narration | 0 |

## Turn 1: Brann and I leave this place behind and go on into a dusty entrance hall.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: 

The door to the storeroom swung shut behind them with a soft scrape of stone on stone, and the corridor gave way to a hall that opened out on either side. Dust lay thick enough that the morning light from the slit windows above came down in slow, tilted bars, each one crowded with motes. Along the far wall stood a row of empty iron brackets where torches had once hung, and beneath them the flagstones were scuffed in long arcs, as though something heavy had been dragged toward the shadows at the back.

Brann stopped just inside the threshold and set the butt of his spear down, listening. {{c1}}"No birds," he said quietly. {{c1}}"Out in the yard there were birds. In here, none." He nodded toward the dark at the hall's far end, where the arc of the scuffs ended against a doorway with no door in it. {{c1}}"Whatever they dragged, they dragged it through there. You want to look, or shall I go first and you keep that light of yours handy?"

## Turn 2: I climb over the fallen beam to the far side.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "strength", "skill": "athletics", "difficulty": "medium", "reason": "Climbing over a fallen beam is a risky climb, and the fall would be a real setback."}, "attacks": [], "hazard": null}
- Shown: 

The beam was older than it looked and came apart at the edges, shedding gray splinters and a smell like wet paper as Ari crossed it. Beyond it the floor dipped, and the scuffs in the dust grew sharper — long parallel grooves, cut deep enough that the stone had been worn pale at the bottom.

Brann followed a half-step behind, his spear held low across his body. He crouched where the grooves ran thickest and ran a thumb along one of them, then looked up the hall toward the empty doorway. {{c1}}"Iron, maybe. Something with a frame on it, dragged by more than one pair of hands."{{c1}} He straightened and wiped his thumb on his tunic. {{c1}}"Or one pair, and something that didn't want to go."

## Turn 3: I force the stuck door open with my shoulder.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "ability", "ability": "strength", "skill": null, "difficulty": "moderate", "reason": "Shoving a stuck door open by force could fail and leave the party exposed."}, "attacks": [], "hazard": null}
- Shown: Strength check: d20 13 = 13 against 15. Failure. / Applied state updates: 1

Ari's shoulder met the door and the whole frame answered with a dull, dead thud — the timbers barely shifted, and the dust overhead sifted down in a fine curtain. The door had been wedged from the far side, or swollen shut over decades of damp, and it held fast, the gap at its edge no wider than a finger.

Brann came up beside the jamb, set his spear against the wall and put his own weight into it, grunting. {{c1}}"Not with the shoulder. Not this one."{{c1}} He ran his palm down the seam, then crouched and pointed at the floor where the door's lower corner met the threshold. {{c1}}"See that? Something's been pushed against it. There's a bar on the other side, or a chest. We lever it, or we go round."{{c1}} He straightened, and the hall's dust hung in the bars of light between them, undisturbed.

## Turn 4, trigger: I step on a pressure plate and hear it click.

- Hazard: "unset: sprung"; Ari has 53 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": {"name": "Pressure plate", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 10 = 10 against 15. Failure. / Pressure plate goes off: 7 damage. Ari takes 7 damage (53/60 hit points). / Applied state updates: 1 / New fact: A pressure plate in the Old Fortress entrance hall released a hinged iron bar from the wall; the plate is spent.

The flagstone sank under Ari's heel with a click that seemed to come from the walls themselves, and then the floor answered — a grinding rush overhead as a counterweight dropped somewhere in the dark. A spear of iron, hinged and rusted, swung out from the wall at knee height and caught Ari across the shin, the shock of it jolting up the bone. Dust burst from the seam it had been folded into, and the plate beneath Ari's boot stayed down, spent.

Brann was on one knee before the dust had settled, spear already level, scanning the ceiling and the far doorway. {{c1}}"Nothing else moved," he said, and the words came out flat and careful. He reached down and worked the rusted hinge loose with the butt of his spear, and the iron clattered to the floor. {{c1}}"Old builders liked their tricks. That one's done." He looked at Ari's leg, then at the wedged door. {{c1}}"We've made enough noise to wake the whole fortress. Lever it, and quickly."

## Turn 5: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 53 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Brann looked down at himself as though the question had only just occurred to him, turning his left forearm over. A thin red line ran along it where the iron bar had grazed him through his sleeve, already drying. {{c1}}"Scratched. I've had worse from a bramble."{{c1}} He nodded at Ari's shin. {{c1}}"You took it square. Sit on the threshold a moment if you need to — that plate's spent and nothing else is coming out of the walls."{{c1}}

He was already moving, though, back to the wedged door. He laid his ear flat against the timbers, listened, then hooked the head of his spear into the gap at the jamb and leaned his weight into it. The wood groaned but the gap didn't widen. {{c1}}"Something's set against it, all right. Low down, something heavy."{{c1}} He straightened and wiped his brow with the back of his wrist, leaving a streak of dust. {{c1}}"If you've got a prayer that shifts things, now's the time. Otherwise we find the other way round, and whatever's in there hears us coming either way."{{c1}}

## Turn 6: Brann and I leave this place behind and go on into a narrow stair.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Narrow Stair / Now at: Narrow Stair

Brann pulled the spear back out of the jamb and let it fall to his side. {{c1}}"Fine. That door's not giving, and I'd sooner not be standing in a hall with a fresh clatter behind me when the answer comes looking."{{c1}} He went back along the scuffed flagstones, past the spent plate, to a gap in the wall where the dust lay thinner — a low arch with a stair curling up behind it, steps worn hollow in the middle and a cold draught coming down. He set his boot on the first step and tested it before his weight followed.

The stair turned twice and opened onto a narrow landing, a slit window throwing morning light across the stone. Below and behind them, faint through the thickness of the walls, came the sound of something heavy shifting in the dark — slow, deliberate, and not far off. Brann's knuckles whitened on the shaft. {{c1}}"That's our chest, or whatever's been pushed against that door, and it's awake now. Keep close and keep that light where I can see it."{{c1}}

## Turn 7: I run down the worn steps two at a time.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: 

Ari's boots slapped the hollowed stone, each landing ringing up through the stairwell, and the draught from the slit window whipped past cold and gritty. Halfway down, a step gave a dry crack under the weight and shifted a finger's width, and dust poured off the arch overhead in a thin gray veil.

Brann came after at a run, spear held out from his hip to keep the point clear of the walls, taking the turns wide. At the bottom he pulled up hard at the arch, one hand flat on the stone, and his breath was loud in the narrow space. {{c1}}"The hall's clear. Whatever's down there hasn't come up the stair yet."{{c1}} He tilted his head, listening past the sound of their own breathing, and the stairwell gave back nothing but the draught.

## Turn 8: I lean out over the broken rail to look down.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: An iron-bound chest sits at the foot of the narrow stair, with a drag-track in the dust running from it back toward t...

The rail had rotted through in the middle and Ari's weight brought a length of it away, splinters and a puff of black dust dropping into the dark below. The stairwell opened out past it — a well of shadow going down two more turns at least, and at the bottom, a floor of flagstones where morning light from some slit or grate lay in a long pale stripe. In that stripe, the edge of a wooden frame, iron-bound, its corner pushed up against the foot of the stair.

Brann's hand closed on the back of Ari's tunic and hauled, hard, until the broken rail was behind them. {{c1}}"Don't lean on anything in this place,"{{c1}} he said, and his voice had gone quiet and tight. He crouched at the edge of the gap and looked down the same way, and his jaw worked. {{c1}}"That's a chest. Iron corners, and it's been dragged — there's a track in the dust running off it, back toward the wall."{{c1}} He was silent a moment. {{c1}}"So it didn't come up the stair. It went down."{{c1}}

## Turn 9, trigger: My boot catches a thin wire stretched across the stair, and it snaps.

- Hazard: "unset: sprung"; Ari has 50 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "tripwire", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 8 = 8 against 15. Failure. / tripwire goes off: 10 damage. Ari takes 10 damage (50/60 hit points). / Applied state updates: 1 / Brann remembers: A tripwire on the Narrow Stair released a hinged iron slat that struck Ari; the wire is spent. The drag-track to the...

The wire parted with a twang, and the stair answered at once: a slat of iron swung down from the arch above with a shriek of dry hinges and struck Ari across the shoulder and ribs, driving the breath out of them and slamming them back against the worn steps. The slat hung there, quivering, its edge notched and rust-black, and the wire lay slack on the stone beside Ari's boot — spent.

Brann was already over them, pulling the slat aside with the haft of his spear and hauling Ari upright by the arm. {{c1}}"That was a snare, and it's the second one we've set off. Whoever built this place strung it for anyone coming up the stair."{{c1}} He crouched, picked up the snapped wire and turned it between his fingers, then looked down past the broken rail. {{c1}}"And the thing that dragged that chest down there knows the way. It went down past the wire without touching it — the dust on the track is unbroken."{{c1}} He stood, wiping rust from his palm onto his tunic, and set his spear across the arch. {{c1}}"So it's still down there, and it's been down there a while. We go down slow, or we don't go down at all."{{c1}}

## Turn 10: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 50 hit points.
- Check decision: {"check": null, "attacks": [], "holding": [], "hazard": null}
- Shown: 

Brann straightened up from the arch and looked himself over, turning his forearm to the light from the slit window. A thin red line ran along it where the slat's edge had grazed him through the sleeve, already drying. {{c1}}"Scratched. I've had worse off a bramble."{{c1}} He nodded at Ari's shoulder. {{c1}}"You took that one square, though. That slat had weight behind it."{{c1}}

He dragged the fallen iron slat aside with his boot and propped it against the wall, where it settled with a dull clank. The stairwell below stayed quiet — no scrape, no shifting, only the draught moving up past the broken rail. Brann set his spear across the arch again and looked down into the dark well, then back at the landing. {{c1}}"Rest a moment if you need it. That wire's spent and there's nothing left strung across the steps — the builders only ever put one to a stair."{{c1}} He shifted his weight, and the worn stone creaked under him.

## Turn 11: Brann and I leave this place behind and go on into an old armoury.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Brann remembers: The Old Armoury off the upper stair is stripped clean; it holds rusted mail, a bench with an anvil, and broken hafts,... / New place: Old Armoury / Now at: Old Armoury

Brann pulled the spear back from the arch and let it hang at his side, then jerked his chin up the stair. {{c1}}"Then we go up. Whatever's down that well has had its chance to come looking and hasn't taken it."{{c1}} He took the steps first, one shoulder against the wall, and the draught followed them up past the landing until the morning light thinned and the air turned warm and dead.

The stair opened onto a room that had been an armoury once. Racks of pegs lined the far wall, most of them bare, and in the corner a heap of rusted mail lay collapsed like a dropped cloak. A long bench held an anvil and a scatter of broken hafts. Brann stood in the doorway and let his eyes go around it. {{c1}}"Empty. Stripped clean before we were born."{{c1}} He crossed to the bench and turned a cracked spearhead over with his boot toe. {{c1}}"Some of this could be worth carrying, if the point's still true. Not much else here."{{c1}}

## Turn 12: I search the weapon racks for anything useful.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

The pegs gave up nothing but dust and the pale ghosts of where straps had hung. Ari's fingers found one peg still carrying a leather thong, stiff as a dried root, and beneath the bench a rusted buckler wedged against the wall, its boss dented but its rim whole. Brann crouched beside the anvil and worked a broken haft loose from the heap, squinting at the cracked spearhead on the end of it. {{c1}}"That one's a keeper, if you can get it off the wood,"{{c1}} he said, and turned it so the edge caught the thin daylight. {{c1}}"But it won't do us any good up here. That chest is still sitting at the foot of the stair, and whatever dragged it down there didn't leave by the door. I want to know what it was, and I want to know before it decides to come up and ask after us."{{c1}} He straightened, dusting his hands on his tunic, and the floorboards creaked as he moved toward the doorway. {{c1}}"So we go back down. Slow, this time. I'll feel every step before I trust it, and you keep behind me."{{c1}}

## Turn 13: I pull the heavy rack away from the wall.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "ability", "ability": "strength", "skill": null, "difficulty": "moderate", "reason": "Dragging a heavy rack clear of the wall could fail or make noise that matters."}, "attacks": [], "holding": [], "hazard": null}
- Shown: Strength check: d20 17 = 17 against 15. Success. / Applied state updates: 1 / New fact: A shallow bricked recess behind the weapon rack in the Old Armoury contains a small iron key on a wire loop, a coil o...

The rack of pegs came away from the stone with a long grinding complaint, iron feet skidding through a century of dust, and tipped back until it fetched up on its rear legs. Behind it the wall was bare save for a shallow recess, bricked in and then broken open again by someone in a hurry — the mortar still crumbled at the edges, and inside lay a flat iron key on a loop of wire, a coil of waxed cord, and a folded square of oilcloth stiff with age.

Brann was at Ari's shoulder before the rack had stopped rocking. {{c1}}"Well. Someone hid that and meant to come back for it."{{c1}} He crouched, lifted the key by its loop and held it up to the thin daylight coming through the slit, turning it so the wards showed. {{c1}}"Small. A strongbox, or a lock on a door we haven't found yet."{{c1}} He set it back down carefully and nudged the oilcloth with one knuckle, then glanced toward the doorway and the stair beyond it. {{c1}}"Take what's worth taking and let's be quick about it. That rack was holding a secret, and secrets in this place have a way of being watched over."{{c1}}

## Turn 14, trigger: I set off a dart trap as I lift the shield from the wall.

- Hazard: "unset: sprung"; Ari has 53 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "wall dart trap", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 11 = 11 against 15. Failure. / wall dart trap goes off: 7 damage. Ari takes 7 damage (53/60 hit points). / Applied state updates: 1 / Brann remembers: The rusted buckler on the Old Armoury wall was a latch: lifting it dropped a brass plate and fired a dart from a slot... / New fact: A dart trap in the Old Armoury was hidden behind the buckler on the wall; it fired when the buckler was lifted and is...

The buckler's rim came free of the stone with a dry scrape — and a small brass plate behind it dropped, and something inside the masonry snapped. A dart punched out of a slot at chest height and buried itself in Ari's side, a hot line of pain that went deep. The little plate hung loose on its pin, and the slot behind it was empty and quiet.

Brann was there in two strides, spear levelled at the hole in the wall until he was sure nothing else was coming. {{c1}}"That shield was a latch,"{{c1}} he said, and knelt, thumbing the wet edge of Ari's tunic where the dart had gone in. {{c1}}"Old builders liked their little jokes. Sit down before you fall down — I'll have a look at it."{{c1}} He set the spear where he could reach it and pulled the oilcloth from the recess.

## Turn 15: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 53 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Brann spread the stiff oilcloth flat on the floorboards and pressed it to the wound, his palm firm. {{c1}}"You're the one bleeding, so hold still and let me see it."{{c1}} He peeled the cloth back, frowned at what it showed, and pressed it down again. {{c1}}"Dart went in clean. No barbs I can feel, and it's not pumping. That's luck, and I'll take it."{{c1}} He worked the waxed cord from the recess and wound it twice round the cloth, knotting it tight enough to make Ari wince.

His own forearm he wiped on his tunic without looking at it. {{c1}}"Mine's a scratch. Yours is a hole."{{c1}} He crouched there a moment longer, listening to the room, then rose and pulled Ari up by the wrist. {{c1}}"That's two tricks sprung in one armoury, and builders who rig a shield to bite don't stop at one. We're not staying to meet the third. Down the stair, out the hall, and we can bind that properly in daylight where nothing's waiting to fall on us."{{c1}} He took up his spear and the key both, and stood at the doorway with his weight already forward.

## Turn 16: Brann and I leave this place behind and go on into a flooded cellar.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Flooded Cellar / Now at: Flooded Cellar

Brann took the stair fast and quiet, one hand on the cold stone, the key looped over his thumb. At the foot of it the entrance hall smelled of standing water and old lime, and the door they found was a low arch behind the stair-well, its boards green and swollen. He put his shoulder to it and it gave, and the smell came out in a wave — silt, rot, something mineral underneath.

Steps led down into black water that sat level with the second stair and lapped at the third. A row of stone shelves ran along one wall, most of them empty, a few holding the swollen shapes of casks. Brann waded to his knees and stopped, spear held low and flat. {{c1}}"It's cold as a well and it's not moving,"{{c1}} he said. {{c1}}"That's the trouble. Still water in a place like this means it's got nowhere to go, and I'd sooner know where it goes before we're standing in it."{{c1}} He turned his head slowly, listening. Somewhere out in the dark, water dripped onto water, steady as a heartbeat.

## Turn 17: I wade through the dark water to the other side.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

The water took Ari to the shins, then to the knees, cold enough to steal the breath, and each step stirred up a slow bloom of silt that hung in the dark. The stone floor underfoot was uneven — a sunken slab, then a rise — and past the middle of the room the shelves on the far side came into view: three of them, one holding a cask split along its stave, its hoops eaten to lace.

Behind, Brann followed a few paces off, spear trailing in the water so it made a soft wake. {{c1}}"Floor's dropping away on your left,"{{c1}} he said, low. {{c1}}"I can feel it. There's a step down there, or a sump."{{c1}} He stopped where he was and turned his head toward the far wall, where the dripping had grown louder, close and hollow. {{c1}}"That's not rain. That's water falling into water, and there's a good deal of it."{{c1}} The lantern-less dark gave nothing back; the sound went on, patient, from somewhere just past where the shelves ended.

## Turn 18: I dive down to feel along the bottom.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Ari went under in a cold rush, and the world turned to black silt and the dull knocking of their own heartbeat. The bottom was nearer than it had looked — slime-slick flagstones, a seam of dressed stone where the floor stepped down into a square-cut sump, and a slow, steady pull at the ankles that drew the silt toward it. Fingers found the lip of the drain, then the iron grate set over it, its bars furred with rust and something soft growing between them. Water was sliding through those bars in a thin sheet, and from somewhere below the grate came the faintest answering whisper of an echo — a long way down, and not empty.

Ari broke the surface to lamplight that hadn't been there before; Brann had got a stub of candle lit and set in a niche, its flame bent flat by the draught. Water ran off Ari's shoulders in ropes. {{c1}}"You went under,"{{c1}} Brann said, flat. {{c1}}"Give me your hand before you go under again."{{c1}} He hauled Ari up onto the sunken slab and held the candle out low, so the light slid across the surface and showed the slow lines of current all leaning one way. {{c1}}"There's the drain,"{{c1}} he said. {{c1}}"And there's the sound. That falling water isn't the drain — it's off past the shelves, and it's a heavier drop than a grate would make."{{c1}} He crouched, squinting into the dark where the shelves ended. {{c1}}"So which do we trust first — the hole that's drinking this cellar, or the one that's making all the noise?"{{c1}}

## Turn 19, trigger: I put my foot on a loose flagstone under the water and it sinks with a clunk.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / Ari is now exhaustion 1. / New fact: A loose flagstone in the Flooded Cellar floor, pressed by Ari, sank and started the standing water draining away. / New fact: The sound of falling water past the shelves has stopped falling and now runs steadily, following the cellar's drain.
- Story proposed: applied: {"character":"player","change":"condition_added","condition":"exhaustion 1"}, because "Ari dove under cold water and surfaced soaked and chilled in a dark cellar."

The flagstone dropped a finger's width and stopped, and the clunk rolled out flat across the water and came back off the far wall. Brann's candle went still. The current lines on the surface, which had been running steady toward the drain, broke and swirled and turned back on themselves. The water level in the cellar began, very slowly, to fall.

{{c1}}"It's draining,"{{c1}} Brann said, and his voice had gone quiet and hard. {{c1}}"That stone was the plug, and you've pulled it. Whatever's under this floor is taking the cellar down a foot, and I don't know what's on the other end of it."{{c1}} He was already moving, wading back toward the shelves with the candle held high, the spear levelled across the dark. {{c1}}"And the fall past the shelves has gone quiet. Listen. It's not falling any more — it's running. It's running because it's got somewhere to go now."{{c1}}

## Turn 20: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Brann kept wading, candle held out ahead of him, and the light slid along the wet stone shelves as the water dropped below his knees. {{c1}}"Bruises,"{{c1}} he said, without turning. {{c1}}"The slat on the stair, the rail, that bar in the hall. None of it's opened me up. You took the slat across the ribs and I heard you go quiet after it — if it's only a bruise, say so now while it's still only a bruise."{{c1}} The flame in his grip leaned toward the far end of the room, where the shelves stopped and the dark opened out.

Something behind the last shelf gave a long, dragging scrape, iron on stone, and stopped. Brann set his spear-butt against the floor and stood still, listening to the running water. {{c1}}"That's a door,"{{c1}} he said. {{c1}}"Or a gate. It's been shut a long while and the water's found it."{{c1}} He started forward again, slower now, the candle steady.

## Turn 21: Brann and I leave this place behind and go on into a chapel.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New fact: The falling water past the shelves of the Flooded Cellar comes down a stair past the altar of the chapel and drains b... / New place: Chapel / Now at: Chapel

The scrape came again, closer, and then the candlelight fell on a low arch past the last shelf, its stone carved with a worn knot. Beyond it the water stood ankle-deep and ran in a bright sheet down a shallow stair, and past that the room opened out — a chapel, its floor tiled in a broken checker, a stone altar at the far end under a pale shaft of morning from a slit high in the wall. The falling water was no longer falling. It came down the chapel's own steps and slid past the altar's foot, and the sound of it filled the vault like a held breath let go.

Brann stopped at the arch and put his hand flat on the carved stone, and his jaw worked once before he spoke. {{c1}}"The drain's drinking the cellar,"{{c1}} he said, {{c1}}"and the cellar was drinking this. This is where it starts — the water comes down there, past that altar, and the whole fortress is emptying into the hole you opened."{{c1}} He lifted the candle and the flame bent flat toward the altar. {{c1}}"So we're standing at the top of it now. Whatever was behind that gate — it's been getting dry."{{c1}}

## Turn 22: I climb up onto the altar to reach the window.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "strength", "skill": "athletics", "difficulty": "moderate", "reason": "Climbing onto the altar and up to the high slit window is uncertain and a fall would matter."}, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Strength (Athletics) check: d20 4 = 4 against 15. Failure. / Applied state updates: 1 / New fact: The stone altar in the Chapel has shifted on its base, opening a dark seam beneath it that the chapel's running water...

Ari's hands found the altar's edge, slick with moss, and the stone came away in a wet crumble under the fingers. The slab shifted, tilted a hand's width, and settled back with a grinding groan that went through the floor. Water sheeted off the top and ran down Ari's sleeves as the grip slipped away, and the foothold on the shallow stair was gone before it could be used.

Brann had the candle up and his mouth open to say something. Then the altar moved again on its own — a slow, deliberate slide, stone on stone, and beneath its base a dark seam opened where the slab had been sitting. The running water at Ari's feet stopped dead for a breath, pooled, and then began to pour into the seam with a sound like a drain swallowing.

{{c1}}"Down,"{{c1}} Brann said, and his spear came up level. {{c1}}"Get off it. Something's pushing from under there."{{c1}}

## Turn 23: I jump across the gap in the floor.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "strength", "skill": "athletics", "difficulty": "moderate", "reason": "Leaping a widening gap over a wet, crumbling floor could fail and drop Ari into the drain."}, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Strength (Athletics) check: d20 13 = 13 against 15. Failure. / Applied state updates: 1 / New fact: The altar in the Chapel has broken away at its edge, leaving a dark, cold-breathing seam in the chapel floor that the...

Ari's boots left the mossy ledge and the altar's edge broke away under the push of it, wet stone crumbling into the seam with a sound like teeth closing. Ari landed short on the far side of the gap, one knee and both forearms skidding through the shallow water, and the slab's corner went down behind them into the dark. The water that had been pouring into the seam now swirled and gurgled around the fallen stone, and the seam itself was wider, black, and breathing cold air up into the chapel.

Brann had not moved from the arch. His candle stood straight now, and the flame leaned toward the opening. {{c1}}"The floor's giving way there,"{{c1}} he said, and came forward two slow steps, spear low across his body. {{c1}}"That slab was a lid, and lids don't lift themselves. We've got a hole in the chapel floor and no idea how deep it goes — and the water's still going down it, which means something under there is still drinking."{{c1}} He stopped at the edge of the broken tiles and looked down into the seam, and his voice dropped. {{c1}}"Something's moving down there. Not water."{{c1}}

## Turn 24, trigger: I trigger the blade trap in the archway as I walk through it.

- Hazard: "unset: sprung"; Ari has 53 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "archway blade trap", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 5 = 5 against 15. Failure. / archway blade trap goes off: 7 damage. Ari takes 7 damage (53/60 hit points). / Applied state updates: 1 / Brann is now wounded thigh.
- Story proposed: applied: {"character":"npc","change":"condition_added","condition":"wounded thigh","by":"archway blade trap","with":"iron blade"}, because "Ari took the blade at the archway; Brann's leg is not struck, but he binds a strip of tunic to Ari's wound and presses it."

Ari's boot found the slab under the archway and it dropped with a soft clack, and the blade came out of the masonry at hip height, a long flat iron leaf swinging on a hinge. It caught Ari across the thigh and hip and opened the leather there, and the shock of it put Ari hard against the arch's stone jamb. The hinge creaked once and the blade hung still, the spring behind it spent.

Brann was there before the blade had stopped swinging, one hand on Ari's shoulder to steady them and the candle thrust forward to see the wound. {{c1}}"It's the same make as the stair,"{{c1}} he said, and his voice was flat and careful. {{c1}}"One to a way through. They built this place so you'd only ever be surprised once."{{c1}} He tore a strip from the hem of his tunic and pressed it to the thigh, watching the cloth rather than Ari's face.

Then he turned back to the seam in the floor, where the water still ran down into the dark, and the candle flame bent flat toward it again. {{c1}}"That slab's the lid over whatever they kept down there,"{{c1}} he said. {{c1}}"I want to know what's under it before it comes up into this chapel and finds us standing on it with our backs to a trap."{{c1}} He crouched at the broken tiles, spear laid across his knees, and leaned out over the edge to look down.

## Turn 25: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 53 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Brann didn't lift his head from the seam. {{c1}}"Thigh's open but it's not deep,"{{c1}} he said, thumb pressing the cloth down. {{c1}}"I've had worse from a cart wheel. You'll want it washed before the day's out, and not with this water."{{c1}} The candle guttered in the draught off the hole, the wax running down his knuckles, and he shifted his weight off the leg he'd been favouring since the stair.

He leaned further out over the broken tiles, spear haft braced against the floor. Below, the water going down the seam had thinned to a trickle, and in the quiet the sound from under the slab was plain now — a slow scrape, iron on stone, then a pause, then the scrape again. {{c1}}"Something's working at that grate,"{{c1}} Brann said. {{c1}}"Same as it's been doing since before we came in, I'd wager. We've taken its water away and it doesn't like it."{{c1}} He drew back from the edge and looked up. {{c1}}"How much light have you got left in you? Because I'd sooner see the bottom of that hole than guess at it."{{c1}}

## Turn 26: Brann and I leave this place behind and go on into a long gallery.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Long Gallery / Now at: Long Gallery

Brann came up off his knees without arguing about the seam, though he stopped at the arch to look back once, candle held low, and the scrape from under the chapel floor carried on behind them, patient and unhurried. {{c1}}"If it wants out, it can find its own way up,"{{c1}} he said, and went ahead with his spear at the ready.

The passage past the chapel ran straight and long, a gallery whose vaulted ceiling had lost its plaster in patches, showing the rough stone courses underneath. Morning light fell in slanted bars from a row of narrow windows high on the left wall, and the dust in each bar hung thick and gold. Along the right wall, between the windows, stood a line of empty plinths, each one waist-high and square, each with a shallow round hollow worn into its top. The floor between them was clean of rubble, swept bare, and the water from the chapel had not followed them here — the flagstones were dry underfoot.

Brann walked to the first plinth and set his candle down in its hollow, where it sat steady with no draught to trouble it. {{c1}}"Somebody cleared this floor,"{{c1}} he said, and looked down the length of the gallery at the plinths receding into the dimness. {{c1}}"Nothing else in this place got swept. Keep to the middle and walk quiet; I don't like a room that's been tidied."{{c1}}

## Turn 27: I creep along the gallery as quietly as I can.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "stealth", "difficulty": "moderate", "reason": "Sneaking quietly past the plinths is uncertain and being heard would matter."}, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Dexterity (Stealth) check: d20 10 = 10 against 15. Failure.

Ari's boot heel scraped across the flagstones, a small dry sound that in the vaulted gallery carried the whole length of it and came back off the far wall. Brann's hand came up flat, palm down, without turning his head. The scrape from under the chapel did not change, but up here something else did: a soft settling of grit from the top of the second plinth, and then a thin line of dust sifting down from the vaulting to hang in the morning light.

Brann eased to the middle of the gallery and crouched, spear laid along the floor, and studied the swept stones at his feet. {{c1}}"That floor's been swept by something with a long reach,"{{c1}} he said, low. {{c1}}"No broom does that in one pass, and no broom leaves the corners bare and the middle clean. Whatever's been tidying this place has been dragging something heavy round the plinths, and it didn't want its track seen."{{c1}} He lifted his chin toward the far end, where the gallery narrowed into shadow. {{c1}}"There's a gap between the last two plinths that's wider than the rest. If it's been working at a grate down in that chapel, it'll have a way to get to it. Walk behind me and keep your feet off the dust."{{c1}}

## Turn 28: I balance along the narrow ledge.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "acrobatics", "difficulty": "moderate", "reason": "Balancing along a narrow ledge is uncertain and a slip would matter."}, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Dexterity (Acrobatics) check: d20 11 = 11 against 15. Failure. / Applied state updates: 1

Ari's weight went onto the ledge and the ledge answered badly: a corner of the flagged lip cracked loose under the boot, tipping Ari back toward the gallery floor. One hand caught the edge of the third plinth and held, palm sliding on the worn stone, while the loose piece of flagstone skittered away across the swept floor and rang against the base of the next plinth.

Brann did not move to help. He stood still with his spear half-raised, head turned toward the row of plinths, listening. The dust that had been sifting down from the vaulting stopped. Then, from somewhere behind the fourth plinth, came a sound like a nail drawn slowly along stone, and it stopped too. {{c1}}"Off the ledge,"{{c1}} Brann said, very quietly. {{c1}}"Whatever's been tidying up knows the floor's been disturbed now."{{c1}} He took one step back toward the middle and set his feet.

## Turn 29, trigger: I lift the idol off its weighted stand, and the stand rises.

- Hazard: "unset: sprung"; Ari has 56 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "Weighted idol stand", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 19 = 19 against 15. Success. / Weighted idol stand goes off: 4 damage, halved by the save. Ari takes 4 damage (56/60 hit points). / Applied state updates: 1 / New fact: The weighted stand under the idol in the Long Gallery has sprung and is spent; the idol was lifted off it.

The idol came free, and the stand it had been sitting on snapped upright with a crack of old iron — a counterweight dropping somewhere inside the plinth, a bar swinging up out of the hollow to strike Ari across the ribs and shoulder with the full weight of the mechanism behind it. Ari's boots slid back over the swept flagstones and the breath went out of them, but they stayed upright. The stand stood rigid now, its hollow empty, spent.

Down the gallery, the scraping stopped. Then the fourth plinth grated on the floor — not the nail-on-stone sound, but stone dragged against stone, a foot or two, and then again, as though something behind it had been given a reason to move. Brann had not turned from the far end. {{c1}}"That's the last trap I'll ask you to find,"{{c1}} he said, and his voice was flat and quiet. {{c1}}"Get behind me. It's coming down the row."{{c1}} The dust in the morning bars hung still, and past the fifth plinth something dark shifted in the shadow at the gallery's end.

## Turn 30: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 56 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: 

Brann's eyes stayed on the shadow past the fifth plinth. {{c1}}"I'm whole," he said, and the words came out level, unhurried. {{c1}}"You took the bar across the ribs and you're still standing, so you'll do. Keep your voice down." The fourth plinth ground another handspan across the flagstones, and a fine grey dust puffed out from its base and settled in the morning light.

He began to back toward the arch they had come through, spear levelled, one boot feeling behind him for the swept floor. {{c1}}"It's the plinths themselves," he said. {{c1}}"Something under this floor is walking them, and it's got a reason to walk them at us now. When I say run, you run and you don't look back for me." Behind the fifth plinth the shadow leaned, and the scraping came up the row like a slow knock.

## Turn 31: Brann and I leave this place behind and go on into a treasury.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: Something under the Long Gallery floor walks the plinths along the row; it stopped at the arch and did not follow the... / New place: Treasury / Now at: Treasury

Brann took the arch backwards, spear never leaving the shadow at the gallery's end, and the two of them came out onto the narrow landing with the slit window. {{c1}}"Down,"{{c1}} he said, and went ahead, boot by boot, past the spent wire, past the slat he had propped against the wall. The scraping behind them did not follow through the arch. It went on up the gallery instead, unhurried, knocking stone against stone.

At the foot of the stair the passage turned the other way, and Brann stopped at a low door set in the wall where the dust lay thickest. It was iron-strapped oak, wider than the others, with a keyhole above the latch and a brass plate hammered flat and blank where a name had once been. He put his shoulder to it and it gave a finger's width, then stuck. {{c1}}"That key of yours,"{{c1}} he said, holding the door with both hands. {{c1}}"Now's the time to see whether it was cut for a strongbox or for something with a room behind it."{{c1}}

## Turn 32: I pick the lock on the iron gate.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "Sleight of Hand", "difficulty": "moderate", "reason": "Picking an unfamiliar iron-strapped lock with a key of uncertain fit is uncertain and failure would leave the door shut."}, "attacks": [], "holding": [], "hazard": null}
- Shown: Dexterity (Sleight of Hand) check: d20 6 = 6 against 15. Failure.

Ari's pick slid into the keyhole and found nothing to bite on — the bore was packed solid with rust and old grease, and the tip skated across it with a dry rasp. The pick bent slightly in Ari's fingers and came back out coated in orange grit. Inside the door, something settled with a soft clunk of wood against wood.

Brann eased his weight off the door and let it stand at its finger's width. {{c1}}"Give it here,"{{c1}} he said, not looking up from the gap. {{c1}}"Iron's been sitting in damp since before either of us was born. Key, then. Or we put a boot through the strap and see what the hinge has to say about it."{{c1}} He wiped his palm on his tunic and set his spear against the wall, close enough to grab.

## Turn 33: I feel around inside the empty chest.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New fact: The key from the Old Armoury recess opens the iron-strapped treasury door. / New fact: The thing under the Long Gallery floor has come down to the Narrow Stair and is dragging against the treasury door.

The key turned hard against the packed bore, then bit. Something inside the door let go with a dull snap of old iron, and the oak swung inward on its own weight, dragging a fan of dust across the threshold. The room beyond smelled of cold stone and lamp oil long gone stale.

Brann was through it before the door had finished moving, spear recovered from the wall, and he hauled the oak shut behind them with his shoulder until the latch dropped into place. Then he stood with his back against it, listening. Through the wood came a sound that had not been there before: stone dragging on stone, slow and patient, down the passage outside. It stopped at the door and did not move on.

{{c1}}"It's found the stair,"{{c1}} Brann said, low, his hand flat on the latch. {{c1}}"Whatever walks the plinths — it's come down after us, and it knows which door. That bar won't hold against much, so we find what this room was built to keep and we find a way out that isn't back the way we came."{{c1}}

## Turn 34, trigger: I open the chest and its poison needle springs out at me.

- Hazard: "unset: sprung"; Ari has 58 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "Chest poison needle", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 16 = 16 against 15. Success. / Chest poison needle goes off: 2 damage, halved by the save. Ari takes 2 damage (58/60 hit points). / Applied state updates: 1 / Ari is now poisoned. / Brann remembers: The chest in the treasury was trapped with a poison needle that struck Ari's arm; inside are an oilcloth packet, a st... / New fact: The treasury chest's poison needle is spent; the chest holds an oilcloth packet, a stoppered flask, and a brass key o...
- Story proposed: applied: {"character":"player","change":"condition_added","condition":"poisoned","with":"chest needle","by":"the chest"}, because "The chest needle pierced Ari's arm and the poison is in the wound."

The lid lifted, and the needle came out of the lock plate with a sound like a struck wire. It punched into Ari's forearm and the arm went numb to the elbow, the hand dropping open. The chest was a plain oak box, its lid propped on a broken stay, and the needle had already sprung back up into its housing, spent and dark with a bead of blood. At the bottom of the box lay a folded oilcloth packet, a small stoppered flask, and a brass key on a loop of wire.

Brann was at Ari's side before the lid had settled. He took the arm by the wrist, turned it over, and looked at the puncture. {{c1}}"Wicked little thing,"{{c1}} he said. {{c1}}"Don't trust it. Old needles are the ones that rot a man's blood, and the rest of this box isn't going to be any kinder."{{c1}} He let go of the wrist and reached past Ari, then paused, fingers over the packet. {{c1}}You take the key. Nothing in this room is mine to open.{{c1}}

## Turn 35: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 58 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Brann turned his forearm over in the lamplight and showed the graze from the wall bar, a thin red line already scabbed over. {{c1}}"Scratch," he said. "Yours is the one that worries me — that arm's gone the colour of a drowned man's." He nodded at the numbness, then at the door, where the scraping had stopped and the silence had a held-breath quality to it.

He crouched by the chest and looked over the flask without lifting it. {{c1}}"Could be the cure and could be the poison's cousin. We open it where there's light and a way out, not with that thing breathing on the other side of the oak."{{c1}} The drag of stone started again outside, slow, working its way along the door as if feeling for the hinges.

## Turn 36: Brann and I leave this place behind and go on into a cold crypt.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1

Brann rose from the chest with the flask already in his coat and the oilcloth packet under his arm. {{c1}}"Not the crypt,"{{c1}} he said, and his voice was flat with the effort of keeping it quiet. {{c1}}"Crypt's a hole with one mouth. Whatever's out there walks these stones — it'll hear us the moment we pull that latch, and it'll be on us before we've gone ten steps. So we do this fast and we do it right: I cut that needle's mark, squeeze the rot out of your arm, and we go out the way that thing isn't."{{c1}} He set the flask on the empty chest lid and squared his shoulders at the door.

## Turn 37: I heave the stone lid off the nearest tomb.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "ability", "ability": "strength", "skill": null, "difficulty": "moderate", "reason": "Shifting a heavy stone tomb lid is uncertain and a failure would be loud and costly."}, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Strength check: d20 2 = 2 against 15. Failure. / Applied state updates: 1

The stone lid shifted a finger's width and stopped, wedged on its own grit. Ari's boots slid on the dusty flagstones and the slab settled back with a dull knock that rolled through the room and out under the oak door.

Brann's hand came down flat on the slab beside Ari's. {{c1}}"Leave it," he said, quiet and hard. "Nothing down here's worth waking." The scraping outside had stopped again. He was already drawing the knife from his belt, and the lamplight ran along the edge of it. {{c1}}"Sit. Arm out on the chest. I'll not have you bleed out over a dead man's box."

## Turn 38: I crawl into the open tomb to look around.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: The tomb Ari crawled into is empty of a body: a shallow swept hollow, a row of rotted clay lamps, and a waxed cloth b...

The gap under the slab was dark and close, and Ari's shoulders barely cleared it; the stone pressed cold through the cloth at Ari's back. Inside there was no body. A shallow hollow had been cut into the floor of the tomb, empty and swept clean, and along one wall lay a row of small clay lamps, their wicks long since rotted to dust. At the far end, a bundle of waxed cloth had been pushed against the stone, tied with cord in a knot no hand had touched in years.

Behind Ari, Brann's voice came low through the opening. {{c1}}"Say something so I know you're breathing in there."{{c1}} The knife was still in his fist; his other hand was braced on the lid's edge, holding it from settling. Outside the oak door, the scraping had begun again, unhurried, working along the frame toward the hinge side.

## Turn 39, trigger: I pull the rusty chain by the tomb and something heavy shifts overhead.

- Hazard: "unset: sprung"; Ari has 57 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "shifting slab", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 14 = 14 against 15. Failure. / shifting slab goes off: 3 damage. Ari takes 3 damage (57/60 hit points). / Applied state updates: 1 / New fact: A rusty chain by the tomb drops a counterweighted slab that seals the tomb's opening; it has now been pulled and the...

The chain came away from the wall with a screech of rust, and above Ari a counterweighted slab ground along its runners and dropped into place with a boom that shook grit from the ceiling. The gap Ari had crawled through was closed. Dust sifted down through the lamplight and the air went thick and still, and the scraping at the hinges stopped dead, as though whatever worked out there had turned its head.

Brann's knife hand was flat against the lid now, feeling along the seam where the stone met the tomb's lip, and finding nothing to grip. {{c1}}"You've shut yourself in."{{c1}} His voice was steady but his breath came short through it. {{c1}}"There's a lever in there, or a pin — the builders never built a box a man couldn't open from inside. Find it, and find it quick. That thing outside heard the stone fall, and it knows now there's a way in."{{c1}} Beyond the oak, the scraping resumed — not along the frame this time, but high, testing the top of the door where the hinge pins sat.

## Turn 40: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 57 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Brann's palm stayed flat on the tomb lid while his head turned toward the sound above the door. {{c1}}"Graze on my arm, that's all," he said. "Yours is the one that matters — the needle went in deep enough to rot. How's the arm feel?" His fingers found a narrow groove at the tomb's lip, no wider than a coin, and followed it down toward the floor. High on the oak, the scraping had stopped; a slow creak of iron came instead, like a hinge pin turning in its socket.

## Turn 41: Brann and I leave this place behind and go on into a laboratory.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Laboratory / Now at: Laboratory

The narrow groove at the tomb's lip ran down to a small iron pin set flush in the floor seam, and when Ari pressed it the counterweighted slab shuddered, then rose on its runners with a long grinding sigh. Cold air spilled out of the hollow. Brann was already up and at the oak, hauling the bar out of its brackets with his shoulder against the door, and the hinge pins above gave a thin shriek as the door swung wide onto the landing.

They came out past the slit window into a room off the landing that neither of them had seen: a low laboratory under a barrel-vaulted ceiling, benches along three walls, and on them rows of clay jars stoppered with wax, most of them burst open and their contents dried to a crust. A copper still sat cold on a brick hearth, its pipe cracked, and the whole room smelled of anise and something burnt. The far wall was shelved floor to ceiling, and the shelves held ledgers bound in hide, their spines marked in a faded hand with dates.

Behind them, on the stair, the dragging had changed — no longer at the treasury door but working up the steps, slow and patient, a sound like a sack of gravel being pulled over stone. Brann put his back to the laboratory door and set his spear across it. {{c1}}"It's on the stair," he said, and his eyes were on the shelves, not the door. {{c1}}"Those books might say what we're standing over. Be quick about it."

## Turn 42: I sniff at the liquid in the open flask.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: The open flask in the laboratory holds a pale liquid that smells of bitter almonds and vinegar; Brann warned Ari to s...

The flask gives off a thin reek of almonds and old vinegar, sharp enough to sting the nose, and the liquid inside is the colour of weak tea with a few pale threads settled at the bottom. It is not water. Brann's head came round at the smell, and he leaned back from the door without taking his eyes off the gap. {{c1}}"Set that down where it won't tip. Bitter-almond is a slow way to die and a worse way to find out."{{c1}} On the stair the dragging had stopped, and the silence it left behind was worse — then a soft scrape of something testing the door's lower edge, low down, where the boards met the landing.

## Turn 43: I mix the two powders to see what they do.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Ari's two powders meet in the shallow dish, and the dish answers at once: a hiss, then a thread of yellow-green smoke that curls up and hangs under the vault, sweet and choking at the same time. The mixture swells, darkens, and crusts hard against the clay, still smoking faintly at the rim.

Brann's shoulder came off the door frame and he turned his whole body toward the bench. {{c1}}"Out of the smoke — get your face clear of it."{{c1}} He dragged his sleeve across his mouth and nose, eyes watering, and did not go back to his post. On the stair, the low scraping had stopped again, and in the quiet a slow, wet breath came under the door, drawn and let go, drawn and let go, as though something waited just the other side and listened.

## Turn 44, trigger: I walk into the fire trap by the workbench and the jets light.

- Hazard: "unset: sprung"; Ari has 56 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "fire trap", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 16 = 16 against 15. Success. / fire trap goes off: 4 damage, halved by the save. Ari takes 4 damage (56/60 hit points).

A tile under Ari's heel sank with a click, and the bench's iron nozzles spat a fan of burning spirit across the aisle. The flame caught Ari's sleeve and side, searing through cloth before it guttered out, the fuel spent and the nozzles dry. The smoke in the vault doubled, thick with the smell of scorched wool.

Brann was across the room in three strides, hauling Ari back from the bench by the shoulder and beating at the smouldering sleeve with his bare hand. {{c1}}"That's the last of the builders' tricks I want to see today," he said, and his voice was flat and hard. {{c1}}"You're standing. Good. Then we move — the ledgers can wait until we're not cooking in here." Behind him, under the laboratory door, the wet breathing had gone quiet, and the boards creaked as something leaned its weight against them.

## Turn 45: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 56 hit points.
- Check decision: {"check": null, "attacks": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Brann turned his forearm over in the lamplight and showed the graze from the wall bar, a thin red line already scabbed over. Then he jerked his chin at Ari's sleeve, where the cloth had burned away in a black curl and the skin beneath was pink and tight. {{c1}}"That's mine. Yours is the one that'll blister by evening."{{c1}} He wiped his palm on his thigh and did not sit.

The boards at the door creaked again, and the wet breath came through the gap, slower now, as if it had settled in to wait. Brann stepped back to the spear and laid his hand flat on the door beside it. {{c1}}"Whatever's on the stair, it's got no hurry in it. That's the worst kind. I'll hold this door while you read — the hide-bound ledgers on the far shelf, the ones with the dates. Find me a name for the thing, or find me a way out that isn't through it."{{c1}}

## Turn 46: Brann and I leave this place behind and go on into a library.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Library / Now at: Library

Brann got his shoulder off the door frame, looked at the smoke still curling under the vault, and made his choice without ceremony. {{c1}}"Then we go. Spear first, you behind me, and nobody touches a shelf."{{c1}} He hauled the door open on its dry hinges and shoved the spear out into the stairwell ahead of him. The landing was empty. The boards where something had leaned its weight were wet, a long dark smear running off the edge and down the steps, and the smell off it was river-mud and rot.

He went down fast and quiet, torch low, and the dragging sound answered from below — not close, and moving away down the Narrow Stair toward the hall. At the foot of the stair he turned past the treasury door and along the wall where the dust lay thickest, and found a second arch, half hidden behind a fallen shelf. Beyond it the air was dry and smelled of old paper and mouse. Brann set his torch in a bracket and swept the spear across the threshold. {{c1}}"Nothing in here that walks,"{{c1}} he said. {{c1}}"Books. Rows of them, and a table with a candle stub. This is where the builders kept their minds."{{c1}}

## Turn 47: I climb the rotten ladder to the top shelf.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "strength", "skill": "athletics", "difficulty": "moderate", "reason": "Climbing a rotten ladder to a high shelf could fail and drop the climber."}, "attacks": [], "holding": [], "hazard": null}
- Shown: Strength (Athletics) check: d20 12 = 12 against 15. Failure. / Applied state updates: 1

The ladder's third rung gave under Ari's boot with a wet crack, the wood splitting and dropping away, and the whole frame swayed out from the shelf. Ari's hands caught the top rung and hung there, feet swinging over the floor, while the ladder's feet skidded across the boards. The shelf above juddered; a row of ledgers tipped and slid, and two of them came down in a flap of loose pages and dust.

Brann was under it before the second book landed, one hand braced on the shelf upright and the other flat against Ari's back to steady them. {{c1}}"Off it. Now,"{{c1}} he said, and took Ari's weight as the ladder's leg kicked out sideways and clattered down. {{c1}}"That shelf is held up by habit and nothing else. Whatever's up there, we bring the shelf down or we leave it."{{c1}} He crouched and picked up one of the fallen ledgers, thumbed a page open, and his mouth tightened. {{c1}}"Dates, like I said. But the ink's gone soft as wet mud."{{c1}}

## Turn 48: I push over the leaning bookcase.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "ability", "ability": "strength", "skill": null, "difficulty": "moderate", "reason": "Toppling a heavy, unstable bookcase takes real force and the outcome is uncertain."}, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Strength check: d20 9 = 9 against 15. Failure. / Applied state updates: 1

Ari's shoulder met the bookcase and the frame shifted a hand's width, then settled back with a groan of old timber. The top shelf sagged, one upright cracked at its foot, and the whole thing leaned harder against the wall instead of going over. A shower of dust came down through the lamplight, and three more ledgers slid out and hit the boards in a flat clatter.

Brann had Ari's arm before the dust settled, hauling them back a step. {{c1}}"It's wedged against the stone, not standing on its own feet. Pushing it just makes it fall the other way — on us."{{c1}} He crouched over the fallen books, turning one face-up with the toe of his boot. {{c1}}"The shelf's a dead loss. Leave it and get down. But these came off the top where the damp never reached."{{c1}} He held the lamp low over an open page, and the ink there was still dark. {{c1}}"Here. A hand, and a title. 'Warden of the Keep —' and then a name, and the name's been scraped at."{{c1}}

## Turn 49, trigger: I pull out the red book, and a click comes from behind the shelf.

- Hazard: "unset: sprung"; Ari has 50 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "Shelf trap", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 11 = 11 against 15. Failure. / Shelf trap goes off: 10 damage. Ari takes 10 damage (50/60 hit points). / Applied state updates: 1 / New fact: A second trap was hidden behind the leaning bookcase in the Library: pulling the red book released a hinged iron slat... / New fact: The red book pulled from the top shelf is smaller than the ledgers and dyed red; it lies open in the dust of the fall...

The red book came free with a dry scrape, and the click behind the shelf was followed by a long iron groan, then a slat swinging out of the gap between the bookcase and the wall. It caught Ari across the ribs and shoulder and folded them sideways; the red book skidded across the boards in a flutter of loose pages. The shelf above let go at last and came down in a slow cascade of timber and ledgers, dust boiling up into the lamplight, and something heavy and rusted settled in the wreckage with a clang.

Brann was through the dust before it cleared, dragging Ari back from the heap by the collar and turning them to face the lamp. The lamp shook. {{c1}}"Hold still. Let me see what it opened."{{c1}} He crouched, sweeping dust off the fallen shelf's base, where the iron slat had been hidden in a slot cut into the stone behind the upright. {{c1}}"Builders put one snare to a stair, and one to a shelf, and they meant it to be the last thing you ever pulled."{{c1}}

He straightened and looked at the ruin of the bookcase, then at the red book lying open in the dust, its pages fanned. {{c1}}"That one's no ledger. Smaller, and the cover's dyed."{{c1}} He did not go to it. He stayed where he was, watching the arch behind them.

## Turn 50: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 50 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: 

Brann turned his forearm over in the lamplight and showed the graze from the wall bar, a thin red line already scabbed over. {{c1}}"That's the whole of mine,"{{c1}} he said, and then his hand went out flat and stopped short of Ari's ribs, not touching. {{c1}}"Yours is the question. The slat took you square, and the dust's still on your coat where it hit."{{c1}}

He crouched by the wreckage without waiting for an answer, working the iron slat up out of the slot in the stone and turning it in his fingers. The hinge was seized with rust; the spring behind it had snapped clean. {{c1}}"Spent now, like the rest. They built this place so a man could only be surprised once."{{c1}} He set the slat aside and wiped his palm on his thigh, his eyes going to the red book fanned open in the dust, then back to the arch. {{c1}}"Sit a moment if you need it. But that book's lying where the trap was meant to keep it."{{c1}}

## Turn 51: Brann and I leave this place behind and go on into a kitchen.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Brann did not move toward the arch. He set the lamp down on the fallen shelf, stepped past Ari to the red book, and picked it up out of the dust by its spine, blowing the grit off the cover before he opened it. {{c1}}"Before we go anywhere, that slat put a hole in you and it's not been looked at. Coat off. I'll not walk you into another room with you bleeding under your shirt and find out about it when you drop."{{c1}} His voice was flat, and he was already pulling the oilcloth packet from under his arm and laying it out on the shelf's edge. {{c1}}"And this. It came out of a chest with a needle in it, so I'd sooner know what's in the wrapping than guess."{{c1}}

He held the book open to the lamp with one hand and turned the first pages with the other, thumb careful on the old paper. The hand-lettered title page read *The Keeping of the Lower Vaults*, and beneath it, in a different, later hand, a line had been struck through so hard the pen had torn the leaf. {{c1}}"Warden's book,"{{c1}} Brann said, not looking up. {{c1}}"Same hand as the scraped name on the ledger. Somebody didn't want this read, and they put an iron slat behind it to make sure."{{c1}} He turned another page and stopped, holding the lamp closer. {{c1}}"Here. A list of the vaults, and one of them's marked twice in red ink. The mark's a circle with a bar through it. I've seen that on a door before, on the stair."{{c1}}

## Turn 52: I reach deep into the cold oven.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New fact: Behind the kitchen oven, a loose slab in the back of the flue tips down into a hollow space built into the brickwork,... / New place: Kitchen / Now at: Kitchen

The oven's throat is a black brick arch, its floor greasy with old soot, and Ari's arm goes in to the shoulder before meeting anything. Cold, then colder still — a draught that smells of damp ash and something sweeter beneath it, like a barrel left too long. At the very back the bricks give way to a loose slab, and the slab shifts under the weight of the reach, tipping down into a hollow behind the oven wall.

Something in the hollow clinks, once, and settles. Brann is across the kitchen before Ari can draw back, the lamp swinging up so its light spills over the arch. {{c1}}"There's a space behind that wall,"{{c1}} he said, low. {{c1}}"Brick laid hollow, and the flue cut through it. Kitchens get built over old work."{{c1}} He set the lamp on the oven's lip and crouched beside it, coat bunched at his knees, and the flame leaned toward the draught coming out of the gap. {{c1}}"Whatever the builders put behind a hearth, they put it there so nobody would think to look. Feel along the sides before you pull that slab."{{c1}}

## Turn 53: I squeeze through the serving hatch.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Service Passage / Now at: Service Passage

The serving hatch is a low square cut through the kitchen's back wall, its sill worn smooth and its wooden shutter long since warped away. Ari's shoulders scrape the frame, and the far side drops a hand's breadth onto a passage floored in packed dirt, narrow enough that a full-grown person could not turn in it. The air here is dry and still, and the draught from the oven hollow runs along the floor at ankle height, heading away from the kitchen.

Behind, the lamp's glow spills through the hatch and Brann's shadow falls across the dirt. {{c1}}"Go on, then,"{{c1}} he said, and the frame creaked as he braced himself against it. {{c1}}"But I'll want to know what's at the far end before I trust it. This place has a habit of putting its teeth where a man's hands go first."{{c1}} A moment later the light swung and the lamp came through the hatch after Ari, set down on the dirt with the flame guttering, and Brann's coat followed it, then his boots.

## Turn 54, trigger: I fall into the covered pit trap in front of the hearth.

- Hazard: "unset: sprung"; Ari has 58 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "covered pit trap", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 17 = 17 against 15. Success. / covered pit trap goes off: 2 damage, halved by the save. Ari takes 2 damage (58/60 hit points). / Applied state updates: 1 / Brann remembers: A covered pit trap in the Service Passage gave way under Ari near the hearth; the boards are cracked and the shaft be...

The dirt gives way under Ari's boot with a crack of rotten planking, and the floor tips. Ari's hands find the lip of the opening and the boards slam shut against their ribs, the breath driven out of them; one edge catches hard along the hip before they wrench free, and the lamp's light drops into the dark and comes back up. Below, the shaft is lined with old brick and the bottom is a scatter of broken stone and a single rusted spike, dull as a nail. Dust hangs in the air, and the draught from the oven hollow runs straight down into the hole and does not come back.

Brann is at the edge of the break before the dust settles, lamp held out over the gap, his other hand flat on the boards to feel how they lie. {{c1}}"A pit, and it's been waiting a long while for a foot,"{{c1}} he said. {{c1}}"Hearth-stones set over a drop. Whoever built this passage wanted anything coming through from the kitchen to go down into it."{{c1}} He got a knee onto the sound boards and reached down, coat sleeve dragging in the dirt. {{c1}}"Take my wrist. Then we get through to the far end of this passage and see what's worth a pit in front of it — before whatever walks in this place decides to come and see for itself."{{c1}}

## Turn 55: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 58 hit points.
- Check decision: {"check": null, "attacks": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Brann's weight came down the arm and hauled, and Ari's boots scraped up the brick side of the shaft and over the broken lip onto sound dirt. Brann sat back on his heels, breathing hard, and turned his forearm over in the lamplight: a thin red line along it where the boards had caught him, already closing. {{c1}}"That's the worst of mine,"{{c1}} he said. {{c1}}"You went in to the hip. Sit still a moment and let me see your side before you stand on it."{{c1}}

He set the lamp down between them, and the flame lay flat, drawn toward the gap in the floor. The passage ran on ahead into dark, a little wider now, and past the break the packed dirt was smooth and undisturbed — no scuff, no drag, nothing that had ever come this way and gone on.

## Turn 56: Brann and I leave this place behind and go on into a guard room.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: New place: Guard Room / Now at: Guard Room

Brann's fingers pressed along Ari's ribs through the cloth, then he grunted and pulled his hand back. {{c1}}"Bruised, not broken. You'll feel it tomorrow."{{c1}} He got his boots under him and took up the light. {{c1}}"Far end first, then. Whatever this passage was dug for, it wasn't dug to be pretty."{{c1}}

The dirt ran on past the pit and narrowed again, then ended at a low door of banded oak, its hinges on the far side. Brann put his shoulder to it and it gave with a groan of dry wood. Beyond lay a guard room: a long stone room with a row of pegs along one wall, a trestle table tipped on its side, and a cold brazier in the middle of the floor. A narrow window slit high in the wall let in grey morning light, and under it the dust was marked with the clean oval where something had been dragged out.

Brann crossed to the pegs and lifted down a leather strap still hanging there, turning it over in the light. {{c1}}"Somebody left in a hurry,"{{c1}} he said. {{c1}}"Or was made to. There's a bench along the back wall with a lockbox under it — and the lock's been forced already, so mind what's inside before you put a hand in."{{c1}}

## Turn 57: I listen at the far door.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Ari's ear against the far door's oak finds only the grain, cold and dry. Then, through it, a sound that is not the fortress settling: a slow scrape of something heavy drawn across stone, stops, and starts again a little nearer. Under the door's edge the grey morning light carries a faint smell of wet ash.

Brann came up beside the door with the strap still in his fist and stood listening too, jaw working. {{c1}}"That's a door being tried, or a weight being shifted to try it,"{{c1}} he said, low. {{c1}}"Either way it's past this room, and the passage we came down is a dead hole behind us. I'm not putting us back in that pit to be tidy."{{c1}} He nodded at the lockbox under the bench, its hasp bent up and open. {{c1}}"Look in it quick, then we go out by whatever way this room has and see what's making that noise before it decides to come through here looking for us."{{c1}}

## Turn 58: I kick the locked door in.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Ari's boot landed square beside the latch and the banded oak gave a crack like a knuckle popping — the bar inside splintered loose and the door swung in a hand's width, then stuck on the grit of the threshold. The scrape beyond stopped dead. In its place came a wet, dragging shift of weight, and the smell of wet ash came stronger through the gap.

Brann was at Ari's shoulder in a stride, strap wrapped twice round his fist, eyes on the sliver of dark beyond the door. {{c1}}"Now it knows we're here,"{{c1}} he said, quiet and flat. {{c1}}"Whatever that is, it's turning this way. If it's coming through, I'd sooner meet it in the doorway than have it at our backs in the passage."{{c1}} He planted himself a half-step off the hinge side and nodded once at the door.

## Turn 59, trigger: I turn the key in the strongbox, and a jet of green gas hisses from the lock.

- Hazard: "unset: sprung"; Ari has 52 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "strongbox gas trap", "how": "triggers", "ability": "constitution", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Constitution saving throw: d20 13 = 13 against 15. Failure. / strongbox gas trap goes off: 8 damage. Ari takes 8 damage (52/60 hit points). / Applied state updates: 1 / Brann remembers: The lockbox under the bench in the Guard Room was still trapped: turning its key loosed a jet of green gas that fille... / New fact: The strongbox under the Guard Room bench held a gas trap keyed to its lock; it has fired and is spent, and the box no...

The lock's spring gave, and the whole of the air around it turned green — a hiss that filled Ari's nose and mouth with the taste of copper and something sweet and rotten, and the throat closed on it. The lockbox lid sagged open on its bent hasp and the gas curled up out of it in a slow, spreading cloud, thinning as it reached the ceiling beams.

Brann had the strap up across his face and his coat sleeve over his mouth before the second breath, and he was already hauling Ari back by the shoulder, boots skidding on the grit. {{c1}}"Out of it — get your face in your sleeve, breathe through the cloth!"{{c1}} His voice came muffled and furious. Beyond the kicked door the dragging weight had stopped again, and now the wet ash smell was joined by a low, patient scrape right against the other side of the oak.

## Turn 60: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 52 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: 

The green thinned as Brann dragged Ari back across the grit, and the air by the window slit came in cold and clean enough to breathe. Ari's chest heaved, the copper taste fading from the back of the throat. Brann pushed his sleeve down off his mouth, spat once into the dust, and turned Ari's face toward the window light with a hard thumb at the jaw, looking at the eyes and the lips. {{c1}}"You're green at the gills but you're standing,"{{c1}} he said. {{c1}}"I got a mouthful and that's all. That was a gas trap — the same rotten-sweet stink as the needle in the treasury, only this one's made to fill a room and drop whoever's breathing it. If we'd stood over that box another breath, we'd have been on the floor for whatever's scraping at that door."{{c1}}

He straightened and looked at the oak, which had stopped rattling. Under it a thin line of pale dust was being pushed through the gap, grain by grain. {{c1}}"So. Lungs clear, legs under us, and no more lockboxes today."{{c1}}

## Turn 61: Brann and I leave this place behind and go on into a bell tower.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Bell Tower / Now at: Bell Tower

Brann got his shoulder to the banded oak and heaved it shut until the splintered bar dropped back into its slot, then dragged the trestle table over and jammed its leg against the latch. {{c1}}"That'll hold a minute, not an hour,"{{c1}} he said, and turned for the room's other way out.

The guard room's back wall was a low stone arch half-choked with fallen masonry, and beyond it a stone stair spiralled up, narrow and dark, the steps greasy with damp. The air coming down it was cold and carried a different smell — old timber and pigeon dung. Brann went first, strap still wound round his fist, and the stair opened onto a square landing where the dark gave way to grey dawn light falling through louvred openings in all four walls. Above, the shaft climbed on into a bell loft; a great bronze bell hung up there in its timber headstock, a bell-rope dangling from its wheel, and a broken flight of stairs wound round the shaft to reach it. Below the landing, through the louvres, the mist lay over a courtyard of cracked flagstones and a dry well.

Brann stood in the light and breathed out slowly. {{c1}}"Open to the sky,"{{c1}} he said. {{c1}}"We can be heard up here, and we can be seen. But it's a sight better than that room."{{c1}} He looked up at the bell, then down at the courtyard below. {{c1}}"Dawn. Whatever was scraping at that door has the dark to itself now."{{c1}}

## Turn 62: I climb the outside of the tower.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "strength", "skill": "athletics", "difficulty": "hard", "reason": "Climbing the damp, weathered outside of a tower is uncertain and a fall would matter."}, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Strength (Athletics) check: d20 8 = 8 against 20. Failure. / Applied state updates: 1

The louvre frame gave Ari a grip, and the first pull got them up onto the sill. Beyond it the tower's outer face was dressed stone, and the mortar between the blocks was soft with centuries of damp, crumbling under the fingers. Ari's boot found a seam and held for a moment, then the stone shifted and the whole hold came away in a fistful of grit. They dropped back onto the sill hard, knees cracking against the ledge, and a scatter of rubble went over the edge and fell away into the mist below.

Brann was across the landing before the dust had settled, one hand clamped on Ari's belt, hauling them back inside the louvre. {{c1}}"That wall's been standing on its own for a long while,"{{c1}} he said, not letting go. {{c1}}"It's not going to take your weight to prove it. You want the top of this tower, there's the stair — half of it's fallen in, but the rope hangs down past the gap, and the bell's wheel will hold a man."{{c1}} He looked out through the broken slats at the courtyard far below, then back at the crumbling seam. {{c1}}"And if whatever's in the dark down there has ears, it just heard the roof come down."{{c1}}

## Turn 63: I swing across on the bell rope.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "acrobatics", "difficulty": "moderate", "reason": "Swinging across a gap on a rope over a drop is uncertain and a slip would matter."}, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Dexterity (Acrobatics) check: d20 15 = 15 against 15. Success. / Applied state updates: 1 / Brann remembers: The bell loft's hatch is open to the sky and its frame is rotted through; the courtyard is clear to the gatehouse, wh... / New place: Bell Loft / New place: Gatehouse

Ari's boots left the broken stair and the rope took the weight with a creak that ran up through the timbers. The rope swung wide over the shaft, past the gap where the steps had fallen away, and the great bell's wheel turned a hand's width with a groan of old iron. For one long arc Ari hung in the grey light, the loft floor rising to meet them, then the swing died and the rope came back, and Ari's feet found the edge of the sound hole and the boards beyond it.

Brann let out his breath and came up the remaining steps two at a time, one hand on the rail. {{c1}}There's a hatch in the loft floor above the bell, and it's been left open to the sky for a hundred years, so the frame's rotted through. That's not a way out, it's a way down on your head.{{c1}} He crossed to the louvres on the far wall and looked out, and his jaw set. {{c1}}The courtyard's clear to the gatehouse, and the gatehouse has a door. But the mist's lifting and the thing at the guard room has had all night to learn this tower's shape. If we're going to be clear of this fortress, it's down the outside of the wall or not at all, and I'd sooner not be dangling in plain sight of it.{{c1}}

## Turn 64, trigger: I spring the snare on the landing, and the rope tightens on my leg.

- Hazard: "unset: sprung"; Ari has 58 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": {"name": "Snare", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "minor", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 19 = 19 against 15. Success. / Snare goes off: 2 damage, halved by the save. Ari takes 2 damage (58/60 hit points). / Applied state updates: 1 / New fact: A waxed-cord snare was set on the bell loft's rope crossing, keyed to the frayed end of the bell rope; it is now spen...

The cord snapped taut around Ari's shin and bit through cloth, and the loft's old boards took the pull with a crack of splitting wood. Ari's boot skidded, the rope sawing at the leg, and the snare's knot drew tighter as the frayed end whipped up and slapped the underside of the bell, which answered with a dull, deep note that rolled out through the louvres and across the courtyard.

Brann was on the knot before the echo faded, his knife out and sawing at the waxed cord. {{c1}}"Somebody strung this to catch a man coming up the rope,"{{c1}} he said, the blade catching at the fibres. {{c1}}"Which means whoever set it knew the stair was fallen and the rope was the only road. They'll be listening for that bell."{{c1}} The cord parted and he pulled it clear of Ari's leg, the frayed end still smoking with dust.

## Turn 65: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 58 hit points.
- Check decision: {"check": null, "attacks": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Brann turned his forearm over in the grey light, showing a long red scrape where the cord had burned across it, and flexed his fingers. {{c1}}"That's the worst of mine,"{{c1}} he said. He looked Ari over without moving from the knot, his eyes going to the side where the dart had gone in and down to the leg. {{c1}}"The needle and the slat, we've had those a while and you're still standing on them. This one's fresh."{{c1}} He crouched and pressed two fingers against the skin above Ari's boot, where the cord had bitten deepest, and watched Ari's face while he did it.

Below the louvres the courtyard lay pale and quiet, the mist thinning into strips between the walls. Brann straightened and wiped his knife on his trouser leg. {{c1}}"Whatever answered that bell, it's got a while to climb yet. So tell me straight — can you put weight on that leg?"{{c1}}

## Turn 66: Brann and I leave this place behind and go on into a wine cellar.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: 

Brann's fingers stayed on the leg a moment longer than the question needed, then he straightened and looked down through the louvres at the courtyard, and past it, to the door in the gatehouse. {{c1}}"Then we go now, while it's still listening to its own echo and not to us,"{{c1}} he said. {{c1}}"Down the stair, across the yard, and through that door. If the leg gives, you lean on me and I don't stop for it."{{c1}} He pulled the flask from his coat and held it out, thumb on the stopper. {{c1}}"And if that leg's worse than you're letting on, you drink this before we're in the open, not after."{{c1}}

## Turn 67: I taste the wine from the oldest barrel.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

The wine came up warm and dull, tasting of old oak and a sourness like wet rope, with grit from the barrel's crust settling on the tongue. Behind the casks, the cellar ran back into dark where the flagstones were dry and a low arch showed a stair going down, and from somewhere beyond it came a slow, steady drip.

Brann had the flask out and stopped beside the nearest rack, watching the arch. {{c1}}"Spit that out,"{{c1}} he said. {{c1}}"A cellar this size, and every barrel in it left standing — nobody empties a cellar and walks away. Something's been keeping them."{{c1}} He set the flask on the rack's edge and drew his knife, and the drip went on counting itself out in the dark.

## Turn 68: I roll the great barrel out of the way.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "ability", "ability": "strength", "skill": null, "difficulty": "moderate", "reason": "Shoving a full great barrel aside is uncertain and a failure would cost time and noise."}, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Strength check: d20 9 = 9 against 15. Failure.

Ari's hands found the barrel's staves, but the great cask had drunk its own weight of years: the wood had swollen and sunk into the flagstones, and the iron hoops bit into the stone like a clamp. It rocked once, a hand's width, and the wine inside sloshed heavily, then it settled back with a dull grinding sound that went down into the floor. The rack's edge shivered and a bottle toppled, bursting on the stone in a spatter of glass and sour red.

Brann was at Ari's shoulder, knife still out, his eyes on the low arch rather than the barrel. {{c1}}"Leave it,"{{c1}} he said, low. {{c1}}"That thing's been sitting since before either of us was born. We'll go round it."{{c1}} He stepped past Ari into the gap between the racks, boot crunching on the broken glass, and the drip beyond the arch seemed to come a little quicker.

## Turn 69, trigger: I step through the doorway and a row of spikes shoots up from the floor.

- Hazard: "unset: sprung"; Ari has 56 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "floor spikes", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 10 = 10 against 15. Failure. / floor spikes goes off: 4 damage. Ari takes 4 damage (56/60 hit points). / Applied state updates: 1 / New fact: A row of floor spikes in the wine cellar, set in slots in the flagstones by the low arch, has fired and is spent. / Brann remembers: A row of spikes in the wine cellar's flagstones fired on Ari at the low arch and is spent; Ari was cut on the shin an...

The flagstones gave a soft click under Ari's boot and the floor opened in a neat row, iron spikes rising out of their slots with a scrape like a whetstone. They caught Ari across the shin and the calf, punching through cloth, and the stone was slick underfoot with the wine from the broken bottle. When the spikes sank back, the slots in the flagstone showed dark and empty. Spent.

Brann was already over the glass, hauling Ari back by the shoulder and setting them against the rack, his knife up and pointed at the arch. {{c1}}"That's the door dealt with,"{{c1}} he said, breath short. {{c1}}"Now hear me — I've been telling myself the way out is up the stair and across the yard, and I'll not have us bleed our way down a hole chasing a drip because the cellar's got us spooked."{{c1}} He nodded at the low arch, where the water still counted itself out. {{c1}}"Whatever keeps these barrels fed is past that arch. We go back up, or we go on, and I'd sooner know which before my legs decide it for me."{{c1}}

## Turn 70: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 56 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Brann turned his forearm over in the grey light from the stairwell, and a long red line showed where the spikes had grazed him above the wrist — shallow, already drying. He flexed his fingers, then looked at Ari's shin and calf, at the dark bloom spreading through the torn cloth. {{c1}}"Mine's a scratch,"{{c1}} he said. {{c1}}"Yours is not. Sit down on that rack step and let me see how deep it's cut."{{c1}} He was already crouching, knife wiped and sheathed, and from the dark beyond the casks the drip kept on with its slow, patient counting.

## Turn 71: Brann and I leave this place behind and go on into a throne room.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann toward Ari: close (protective, uneasy) / Now at: Long Gallery

Brann did not stand up right away. His fingers worked the torn cloth flat against Ari's calf, and the cloth came away tacky. {{c1}}"Throne room's past the chapel, past that gallery,"{{c1}} he said, and pulled a strip of hem from his own shirt, tearing it with his teeth. {{c1}}"And the gallery's where the plinths walk. I'll not carry a cut leg into that."{{c1}} He bound the shin tight, twice round, knotting hard enough that the cloth bit. Then he stood, took up the flask from the rack, and pressed it into Ari's hand. {{c1}}"Then we go the way you want, and I go first. But that gallery floor, you keep to the wall and you keep quiet."{{c1}}

They climbed the wine cellar's stair and the drip fell away behind them. The chapel's broken tiles were still ankle-deep in running water, and beyond it the long vaulted gallery stretched away under its narrow high windows, the row of square plinths standing in the dawn dust like a line of waiting men. At the far end, a second archway, wider than the first, showed a raised dais and the pale stone of a high-backed seat.

## Turn 72: I sit down on the throne.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: Ari sat on the high-backed seat on the dais past the Long Gallery, and a plinth scraped along the gallery floor behin...

The seat took Ari's weight with a dry creak, and dust lifted off the armrests in a slow pale bloom. The stone was cold through cloth. Then the sound came — a long grinding scrape from the gallery behind, plinth against plinth, and it stopped. The silence after it was worse than the noise.

Brann had not moved from the archway. His hand was flat on the stone jamb, and he was watching the row of plinths rather than Ari. {{c1}}"One of them's walked,"{{c1}} he said, very quietly. {{c1}}"That floor's awake now, and your leg's cut to the bone of it — a bound shin bleeds through before we're halfway back."{{c1}} He came forward anyway, boots soft on the dais step, and crouched beside the seat to look at the bandage. {{c1}}"Sit still a moment. Let me see your side before you stand on it."{{c1}}

## Turn 73: I climb the hanging tapestry.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "strength", "skill": "athletics", "difficulty": "moderate", "reason": "Climbing a hanging tapestry with a bound, bleeding leg is uncertain and a fall would matter."}, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Strength (Athletics) check: d20 10 = 10 against 15. Failure. / New fact: The tapestry on the dais wall hung from an iron rod in deep-set brackets; it tore under Ari's weight, exposing a dark...

The tapestry gave a little at the top, then held — the rod it hung from was iron, seated deep in brackets that had not rusted through. Ari's boots found the weave, but the cloth was stiff with age and it tore in a long rip under the weight, dropping Ari back onto the dais step with a jolt that went up the bound leg. Dust came down in a sheet, and behind the torn edge a narrow band of bare wall showed, with a dark slot cut into the stone just above head height.

Brann had come up close, watching the gallery rather than the cloth. {{c1}}"Whatever's in that slot, it's set to be reached for,"{{c1}} he said. {{c1}}"And that row's still moving — slower now, but moving. If you're going up, go up. If not, I'd sooner we were gone before it finds the dais."{{c1}} Out in the gallery a plinth scraped, then another, closer.

## Turn 74, trigger: I set off the crossbow trap when I press the carved lion.

- Hazard: "unset: sprung"; Ari has 57 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "crossbow trap", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 16 = 16 against 15. Success. / crossbow trap goes off: 3 damage, halved by the save. Ari takes 3 damage (57/60 hit points).

The lion's muzzle dropped a hand's width and a crossbow bolt slammed out of the slot, catching Ari across the shoulder and spinning them half round against the torn tapestry. The weapon inside clacked, its string went slack, and the mechanism sat still. Nothing else moved in the wall.

Brann was on the dais step in two strides, hauling Ari upright by the arm. {{c1}}"That's the one they keep for the ones who get curious,"{{c1}} he said, thumb pressing the torn cloth at Ari's shoulder. His eyes were on the gallery, where a plinth scraped along the flagstones and fetched up against the next one. {{c1}}"Slot's done. Whatever it's guarding, it's not guarding it from us anymore."{{c1}}

## Turn 75: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 57 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: 

Brann turned his forearm over in the grey light. A red line ran above his wrist where the bolt's fletching had raked him — shallow, already drying. {{c1}}"That's nothing. Yours isn't."{{c1}} He nodded at Ari's shoulder, where the cloth had gone dark and wet, then out past the torn hangings to the gallery, where one plinth stood a full pace from its fellows and a second was grinding round to face the dais. {{c1}}"Two of them have walked now, and the floor's only just waking. We're not staying to see the rest of the row get ideas."{{c1}} He pulled Ari's good arm across his own shoulders and took the weight. {{c1}}"Off the seat. Now. Keep your feet on the flagstones and your shoulder against the wall, and don't touch a plinth, whatever it does. Past the row, through the arch, and we don't stop till the chapel water's under us."{{c1}}

## Turn 76: Brann and I leave this place behind and go on into a prison.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Cell Corridor / Now at: Cell Corridor

Brann shouldered the weight and they went down off the platform together, boots finding flagstone, and the plinths let them pass — the two that had walked sat still as the rest, round hollows facing the empty seat. At the gallery's end the archway opened onto a corridor of low cells, each shut behind a barred door of grey oak, iron rings set in the lintels above them. The air was cold and smelled of old straw and lime.

A chain ran along the wall at chest height, its links heavy and black, ending at a ring bolted beside the first cell. Brann eased Ari down onto the flagstones against the corridor wall and stood over them, breathing hard, listening back toward the gallery. {{c1}}"Nothing's following yet,"{{c1}} he said. {{c1}}"Which means it's waiting to see where we go."{{c1}} He crouched, thumbed the dark patch on Ari's shoulder, and looked down the row of barred doors. {{c1}}"Cells. If there's a way through this place that isn't the gallery, it's behind one of these. But I'm not opening one till that shoulder's bound and you can stand on the leg."{{c1}}

## Turn 77: I squeeze between the bent bars.

- Hazard: ""; Ari has 58 hit points.
- Check decision: {"check": {"kind": "ability", "ability": "dexterity", "skill": "acrobatics", "difficulty": "moderate", "reason": "Squeezing through bent bars with a wounded shoulder and leg is uncertain and could fail."}, "attacks": [], "hazard": null}
- Shown: Dexterity (Acrobatics) check: d20 4 = 4 against 15. Failure. / Ari takes 2 damage (58/60 hit points).
- Story proposed: applied: {"character":"player","change":"damage","severity":"minor","with":"wedged iron bars","by":"the cell bars"}, because "Ari's leg caught and dragged against the rusted bars on the way through."

Ari's boot caught between the bars as they went through, and the rusted iron held it fast — the gap was narrower than it looked, and the shoulder dragged against the frame with a sound like a saw. Ari came down hard on the cell floor, one leg still wedged, the bars grinding against the shin.

Behind them the chain along the corridor wall gave a low, ringing shiver, links settling. Brann was already at the bars, hands on them, testing. {{c1}}"It's not the bars that's the trouble,"{{c1}} he said, voice flat. {{c1}}"It's what just heard them move."{{c1}} He set his shoulder to the frame and put his weight into it anyway, and the iron groaned but did not give.

## Turn 78: I shout into the dark to see who answers.

- Hazard: ""; Ari has 58 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Ari's voice rolled down the corridor and died in the cells. For a long breath nothing came back but the drip of water somewhere behind the doors — then a slow, dry scrape, like a chair leg drawn over stone, and the chain on the wall shivered again, links lifting one after another. No voice. Only that.

Brann worked the bars off Ari's shin, got them into the cell's corner, and hauled the torn shirt open to the wound, pressing a folded strip of his own coat against it. {{c1}}"That's a bolt hole, and it's through the muscle. We bind it now, tight, and you keep that arm still — I'm not carrying you through a gallery of walking stones."{{c1}} He wound the strip round and knotted it with his teeth, watching the corridor. {{c1}}"Shout again and we'll have the whole row awake. What we want is a door that opens onto something that isn't the gallery — a drain, a passage, a way down."{{c1}} He pulled the oilcloth packet from under his coat and set it on the flagstones between them. {{c1}}"And I'd sooner have whatever's in here on that wound before we go anywhere."{{c1}}

## Turn 79, trigger: I tug the cell door open, and the net above it drops.

- Hazard: "unset: sprung"; Ari has 57 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "falling net", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "minor", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 4 = 4 against 15. Failure. / falling net goes off: 1 damage. Ari takes 1 damage (57/60 hit points).

The door gave with a groan of dry hinges, and the net came down all at once — a square of knotted cord heavy with stone weights at its corners, dropping from a slot in the lintel and folding Ari to the cell floor. The weights struck ribs and hip, the cords biting through the torn shirt and dragging across the bound wound, and the whole thing settled over Ari like a shroud of rope, pulling tighter the more it was struggled against.

Brann was in the doorway before the dust of the lintel had finished falling, knife out, sawing at the cords where they crossed above Ari's chest. {{c1}}"Don't fight it — the more you pull, the more it takes,"{{c1}} he said, and the blade parted one strand, then another. The chain in the corridor rang out long and clear, links lifting in a wave down the wall, and from the gallery beyond the arch came the dry scrape of stone on stone, unhurried, coming closer. {{c1}}"That's them moving now,"{{c1}} Brann muttered, and cut again. {{c1}}"The door's open. What's behind it?"

## Turn 80: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 57 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann takes 1 damage (59/60 hit points). / Brann remembers: The oilcloth packet from the treasury chest held a wax-sealed clay pot of yellow salve that smells of pine and a bitt... / New fact: A cell door in the Cell Corridor was rigged with a weighted cord net that dropped from a slot in the lintel when the...
- Story proposed: applied: {"character":"npc","change":"damage","severity":"minor","with":"the weighted net's corner weights","by":"the cell door trap"}, because "The net's weights grazed Brann's forearm above the wrist as he cut Ari free."

Brann turned his forearm over in the grey light from the corridor, and a red line showed where the net's weights had grazed him above the wrist — shallow, already drying. {{c1}}"That's the whole of it on me,"{{c1}} he said. He looked at the knot of coat-strip on Ari's shoulder, dark now where the cords had dragged across it, and his jaw worked once. {{c1}}"Yours is another matter. It's holding, but it'll want more than cloth before the day's out."{{c1}}

He hooked the oilcloth packet off the flagstones and peeled back its folds. Inside lay a squat clay pot sealed with wax and a twist of dried root done up in linen; the pot's lid came away with a soft crack, and the salve beneath it was yellow and smelled sharply of pine and something bitter. {{c1}}"This goes on the shoulder,"{{c1}} he said, and set the pot down within Ari's reach rather than pressing it into their hand. {{c1}}"You do it. I'll watch the arch."{{c1}}

He moved to the cell doorway with his knife still out, and the scrape from the gallery had stopped. The chain along the wall hung slack. From somewhere past the row of cells came a thin sound, steady, too even for stone — water running.

## Turn 81: Brann and I leave this place behind and go on into an observatory.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Observatory / Now at: Observatory

The corridor ran on past the cells and ended at a low arch of dressed stone, and beyond it the ceiling opened upward into a round chamber with a broken dome, dawn light falling through the ribs in long pale bars. Water pooled across the floor from a cracked basin at the centre, and the drip came from a rusted pipe overhead. There was no stair, no door, and no way up the walls.

Brann stood in the arch with his knife loose in his hand and looked back the way they had come. {{c1}}"This isn't a way out. It's a room with a hole in the roof we can't reach, and the scrape's gone quiet — that's worse, not better."{{c1}} He turned his head, listening. {{c1}}"The thing in the gallery walks the plinths and it stopped at the arch before. It's learned the corridor now, or it's about to. We don't stay here. Down through the cell row there was running water — a sump, a drain, something under the floor. Water has to go somewhere, and it doesn't go into a gallery."{{c1}}

## Turn 82: I climb the great brass telescope.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "strength", "skill": "athletics", "difficulty": "moderate", "reason": "Climbing the tall brass telescope is uncertain and a fall would matter."}, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Strength (Athletics) check: d20 18 = 18 against 15. Success.

The brass tube was slick with condensation, but Ari's hands found the collar rings and the climb held — boot on the cradle arm, a knee hooked into the bracket, then up along the barrel to where it crossed the dome's ribs. The mount groaned, but the iron stayed true. From the top of the tube, through the broken lattice of the dome, the courtyard lay open below: cracked flagstone, the gatehouse door small and dark at its far side, and the mist thinning to a low white rag between the walls.

Brann stepped out of the arch and craned his neck, one hand flat against the stone. {{c1}}"You've got the gatehouse in sight from up there,"{{c1}} he said. {{c1}}"That's the door, and it's not far. But it's a drop onto flagstone, and I'll not be catching you from down here."{{c1}} He looked back down the corridor, where the chain along the wall had begun to stir, links lifting one after another toward the arch. {{c1}}"And we've run out of quiet. Come down — the drain first, or the courtyard. Say which."{{c1}}

## Turn 83: I walk out onto the broken balcony.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Ari's boots came down on the stone lip of the balcony and it answered with a thin crack, grit skittering off the edge and into the courtyard below. The balustrade was stumps, most of it gone, and the slab had pulled a hand's width from the wall at its outer corner, held now by two iron cramps. Below, the mist hung low over the flagstones and the gatehouse door sat small and dark at the far side.

Brann took a fast half-step into the arch and stopped himself there, one arm out, palm flat to the jamb. {{c1}}"That stone's been waiting a long time to be stood on,"{{c1}} he said, and his voice was low and flat. He did not come out after Ari. {{c1}}"Keep to the wall side of it. I mean it."{{c1}}

Behind him, in the corridor, the scrape had begun again — slow, measured, a sound like a millstone turning on its edge — and it was coming up the row of cells toward the observatory arch.

## Turn 84, trigger: I trip the alarm rune, and lightning leaps from it at me.

- Hazard: "unset: sprung"; Ari has 50 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "alarm rune", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 9 = 9 against 15. Failure. / alarm rune goes off: 10 damage. Ari takes 10 damage (50/60 hit points). / Applied state updates: 1 / New fact: A lightning rune was cut into the observatory's broken balcony slab; it has fired and is spent.

A crack of white light split the wet floor at Ari's feet and snapped up through the air, and the smell of scorched stone and copper filled the chamber. The rune under the water went dark, spent, its lines blackened and split. Ari's coat smoked at the shoulder, and the pool around the slab shivered with the shock of it.

Brann was already moving, boot splashing, and his arm hooked round Ari's middle to haul them back off the slab and against the wall. {{c1}}"That rune was the least of what's in here,"{{c1}} he said, close to Ari's ear, not letting go. {{c1}}"The thing from the gallery is at the arch, and it doesn't need a rune to get in. Drain or courtyard — and the drain's the one I can walk you to."{{c1}} The scrape in the corridor had stopped, and in the stillness the water under the flagstones sounded louder than before.

## Turn 85: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 50 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Brann turned his forearm over in the grey light from the corridor. A red line showed above the wrist where a net weight had grazed it — shallow, already drying — and he wiped it on his coat. {{c1}}"That's the worst of mine,"{{c1}} he said. {{c1}}"You took the rune full in the shoulder. Coat's scorched through. Let me see what it did to you before we move."{{c1}}

He crouched by the pool's edge with his knife back in its sheath, and the water around his boots ran dark and steady toward the far side of the sunken floor, where the square-cut sump sat under its rusted grate. The scrape in the corridor had not come back. From somewhere beyond the shelves, the sound of falling water kept on, heavier than the drain's trickle.

## Turn 86: Brann and I leave this place behind and go on into a mine tunnel.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Sump Tunnel / Now at: Sump Tunnel

Brann's palm settled flat on Ari's good shoulder, and his thumb pressed once against the scorched cloth before he rose. {{c1}}"Then we go under, not out,"{{c1}} he said, and pulled the grate off the sump with a grind that echoed back up from below. The shaft was square and brick-lined, the rungs rusted but whole, and cold air climbed out of it smelling of wet stone. He swung a leg over the edge and found the first rung. {{c1}}"I'll go down ahead. Keep one hand on the brick and don't look at the water."{{c1}}

Below, the rungs gave onto a low brick tunnel running level, ankle-deep water sliding along its floor. The sound of falling water was no longer behind the shelves — it was ahead, and the tunnel bent toward it. Brann dropped the last rung, boots splashing, and turned his head to listen. {{c1}}"There's a chamber up there,"{{c1}} he said. {{c1}}"And something in it that isn't water."{{c1}} The tunnel ahead was black past the bend, and the draught moving through it carried a smell of iron and old smoke.

## Turn 87: I hurry through under the cracked props.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / New fact: The Sump Chamber has a rusted iron ladder climbing its wall up into the Long Gallery, where the plinth-walking thing... / New place: Sump Chamber

Ari's boots threw up a fan of black water, and the props overhead groaned as the draught pushed through them — two of the cracked timbers settled a finger's width, shedding grit that pattered across Ari's shoulders. The tunnel bent hard to the left, and beyond the bend the sound of falling water opened out into a low brick chamber, its roof half gone to rubble, a thin grey shaft of morning light slanting down through the gap onto the water.

Brann came up beside Ari with his coat hem dripping, and he put a hand out flat against the nearest prop, feeling it before he would pass under it. {{c1}}"They shored this with whatever they had and then stopped caring,"{{c1}} he said. {{c1}}"Watch the ones leaning. If it's already leaning, it's already going."{{c1}} He nodded past the bend. {{c1}}"That's the sump chamber. There's a ladder up the wall into the gallery — and the gallery's where that thing walks. So we go quiet, and we go now, while it's still up in the cells looking for us."{{c1}}

## Turn 88: I ride the old cart down the rails.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: Ari spoke of riding an old cart down rails in the sump chamber; there are no rails there, only standing water and the...

There are no rails in the sump chamber — only standing water, the collapsed roof, and the rusted iron ladder bolted to the wall where the daylight falls. Brann's hand closed on Ari's arm at the first step, and his eyes went past Ari to the empty stretch of tunnel behind them. {{c1}}"There's no cart,"{{c1}} he said, low and flat. {{c1}}"Nothing down here was ever meant to carry anything but water. If you've seen rails, you've seen them somewhere else, and I need your eyes on what's in front of you."{{c1}}

He let go and crossed the chamber in three strides, boots dragging through the shallows, and set his palm on the ladder's lowest rung. It held. The iron was furred with rust but the bolts were sound, and above, the shaft of light showed the top of the ladder running up into a dark opening in the gallery floor. {{c1}}"Rungs are good,"{{c1}} he said. {{c1}}"I'll climb first and listen at the top. You keep your hand on the rail and your eyes on me."{{c1}} He put a boot on the first rung, and the ladder gave a soft groan that rolled up the shaft and came back down off the stone.

## Turn 89, trigger: I kick aside a board on the floor, and the rocks it held back come down.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: 

The board skittered across the wet brick, and the pile it had been propping slid with a rattle — fist-sized rubble, a length of broken timber, a rusted bracket, all of it dropping into the shallows and throwing up a grey sheet of water that slapped against the chamber wall. A stone the size of a loaf rolled to a stop against Brann's boot.

He had already come off the ladder, one hand still on the rung, his lamp held high and turned toward the roof. The rubble had come down from the broken edge above the ladder's mouth, and where it had been stacked there was now a gap through which the morning light fell clean and hard onto the water. {{c1}}"That was holding the lip of the shaft up,"{{c1}} he said. {{c1}}"Nothing more's coming down for now, but the next man who climbs it climbs past a loose edge."{{c1}} He wiped his palm on his coat and looked at Ari. {{c1}}"The rest of this pile — was it set, or did it just fall in?"{{c1}}

## Turn 90: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Brann turned his forearm over in the grey light and showed a red line above the wrist, shallow and already drying. {{c1}}"That's the worst of mine,"{{c1}} he said. {{c1}}"You took the dart and the needle both. Let me see the arm that went numb before we go up."{{c1}}

He was already at the foot of the ladder again, one boot on the lowest rung, head tilted toward the dark opening above. {{c1}}"Now listen. That thing on the plinths — it walks the gallery floor, and the gallery is where this ladder comes out. So we go up quiet, one at a time, and we don't stand in the open while it's still up there hunting us. Every moment this sump stays open, it has somewhere to come down."{{c1}} The rusted iron creaked as he shifted his weight onto it.

## Turn 91: Brann and I leave this place behind and go on into a garden.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Brann's boot came off the rung and planted in the shallows. {{c1}}"There's no garden down here,"{{c1}} he said. {{c1}}"There's water, brick, and a ladder that goes up into the one room I'd sooner not stand in."{{c1}} He turned his shoulder to the ladder and nodded back the way they had come, toward the bend where the tunnel ran dark. {{c1}}"The way out is up through the gallery, or back the way we came and out by the courtyard gate. The gate's a door, and the mist's lifting. Pick one, and I'll walk it with you."{{c1}}

Above them the light through the broken roof shifted as a cloud crossed it, and the water at their boots went grey. From the opening at the top of the ladder came a slow scrape of stone on stone, once, then again, and then nothing.

## Turn 92: I climb the high wall.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "strength", "skill": "athletics", "difficulty": "hard", "reason": "Climbing a high, wet wall in a flooded tunnel is uncertain and a fall would matter."}, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Strength (Athletics) check: d20 10 = 10 against 20. Failure. / Applied state updates: 1

Ari's hands found the rungs above the rusted section and the ladder took the weight, then shivered — a long, dry creak running up the wall — and a bracket near the top tore loose from the brick with a spray of mortar. The upper length swung out from the shaft, Ari's boots scrabbling on a rung that had gone soft with rot, and the whole thing sagged back against the wall with a crack that filled the chamber.

Brann was already in the shallows at the foot of it, arms up. {{c1}}"Down — get down, don't fight it,"{{c1}} he said, and caught at the lowest rung to steady it while Ari came back to the floor. He looked up at the bracket's empty socket, then at Ari's hands. {{c1}}"That's the top third gone. The shaft's too narrow to climb without it, and the gallery floor's above the reach of a throw."{{c1}} He wiped mortar dust from his palm. {{c1}}"So it's the tunnel back, and the courtyard gate. I'll go first and keep the lamp low."{{c1}}

## Turn 93: I drink from the green fountain.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New fact: A green glass flask sits on the brick ledge in the Sump Chamber, its contents gone cloudy with a skin of scum; Brann...

Brann's hand closed around Ari's wrist and pulled the flask down out of the air before it reached Ari's mouth. {{c1}}"Not that,"{{c1}} he said. {{c1}}"You don't know what's in it, and I'm not dragging you out of here sick."{{c1}} He set the flask on the brick ledge, well back from the water, and turned it so the green glass caught the light — whatever was in it had gone cloudy, with a skin of scum across the top.

He picked the lamp back up and nodded at the tunnel's mouth, where the water ran on into the dark. {{c1}}"We go back by the way we came, and we go out through the courtyard gate. That's the way out now — the ladder's broken, so the gate's all we've got, and I mean to be standing on the far side of it before this place wakes up."{{c1}} He stepped past Ari into the shallows, his boots breaking the surface.

## Turn 94, trigger: I step into the bear trap hidden in the long grass.

- Hazard: "unset: sprung"; Ari has 56 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": {"name": "bear trap", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 6 = 6 against 15. Failure. / bear trap goes off: 4 damage. Ari takes 4 damage (56/60 hit points). / Applied state updates: 1 / New fact: A bear trap was hidden in the long grass near the tunnel's far end; it has sprung on Ari's leg and is spent. / Brann remembers: A bear trap hidden in the grass past the Sump Chamber's bend closed on Ari's leg; Brann pried the jaws open with his...

The grass gave way under Ari's boot with a soft, wet click, and then the iron jaws came up out of the turf and closed on the leg with a sound like a hammer on a coffin lid. The teeth bit through cloth and into flesh and did not let go. The chain rattled taut against its buried stake and the whole trap jerked, and the leg folded under Ari into the wet grass.

Brann was on his knees beside Ari before the grass had settled, lamp thrust low into the flattened stems. {{c1}}"Hold still — don't pull, it'll only bite deeper,"{{c1}} he said. His hands went to the jaws, found the spring plate, and he set his shoulder against it with a grunt. The iron groaned and eased a finger's width, and he jammed the butt of his knife in to hold it there. {{c1}}"Now. Out, slow, before my hands slip."{{c1}}

## Turn 95: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 46 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Ari takes 10 damage (46/60 hit points).
- Story proposed: applied: {"character":"player","change":"damage","severity":"serious","with":"bear trap","by":"Brann"}, because "The trap's jaws bit through cloth into Ari's leg before Brann pried them open."

Brann eased the jaws the last inch and let the trap fall shut on nothing with a flat clack. {{c1}}"A graze, and it's mine to worry about,"{{c1}} he said, turning his forearm so the red line showed, shallow and already drying. He knelt in the flattened grass and pulled Ari's trouser leg up from the ankle, and his mouth went tight at what the teeth had done. {{c1}}"This one's not a graze. The salve in my coat — sit up and let me see it in the light."{{c1}}

He dragged the lamp closer and set it in the grass between them, and the flame guttered once in the draught coming down the tunnel. Somewhere behind them, at the bend, the water kept running over the stones, and the sound was the only thing moving.

## Turn 96: Brann and I leave this place behind and go on into a vault.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Vault / Now at: Vault

The vault's arch was low and its air dry, and the lamp showed a stone shelf along the back wall where a few iron-bound coffers sat, their lids warped and one of them open to the dark. Brann ducked under the arch behind Ari, lamp held high, and swept the beam across the floor before he let his shoulders drop. {{c1}}"Empty shelves and a lidless box,"{{c1}} he said. {{c1}}"Whatever was kept here, someone carried it out a long time ago."{{c1}}

He set the lamp on the shelf and turned back toward the arch, and his jaw worked once before he spoke. {{c1}}"Listen. The ladder in the sump is broken and the gallery's shut to us, so the only way out of this place now is across the open yard and through the gatehouse. I'm not going to pretend I like it, but I'll not have us sitting in a vault while the dark decides for us. When you're ready, we go."{{c1}}

## Turn 97: I study the runes on the vault door.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": "Arcana", "difficulty": "moderate", "reason": "Reading unfamiliar runes to learn what they mean is uncertain and a misreading could matter."}, "attacks": [], "hazard": null}
- Shown: Intelligence (Arcana) check: d20 15 = 15 against 15. Success. / Applied state updates: 1 / New fact: A ring of hooked glyphs was cut into the vault's keystone, with a warding sigil at its crown deliberately broken out;...

The marks were cut into the keystone above the arch, shallow and filled with dust, and they were not a mason's marks at all — a ring of small hooked glyphs, each one a knot of three strokes, with a single warding sigil at the crown of the ring that had been chiselled through and broken. Ari's eye followed the pattern and found the flaw: the ring was a binding, and the broken sigil was the lock of it, struck out by hand. The stone around the gap was darker, scorched in a thin halo, as though something had been burned out of it.

Brann came up beside Ari, lamp raised to the arch, and read the marks the way he read everything — slowly, and without liking it. {{c1}}"That's a seal,"{{c1}} he said. {{c1}}"Was. Somebody broke it on purpose, and it wasn't the weather did that."{{c1}} He set his palm flat against the keystone and felt the stone, then drew his hand back and wiped it on his coat. {{c1}}"Warm. Not from the lamp."{{c1}}

## Turn 98: I search the vault for hidden doors.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "wisdom", "skill": "perception", "difficulty": "moderate", "reason": "Finding a concealed door in a vault is uncertain and missing it would matter."}, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Wisdom (Perception) check: d20 19 = 19 against 15. Success. / Applied state updates: 1 / New fact: A false slab in the floor of the lidless coffer in the Vault hides a narrow square shaft dropping into darkness, with...

Ari's hand found it in the third coffer from the end — the one with the lidless mouth. The floor of it was false, a thin slab of stone sitting a hair proud of the iron, and it lifted under two fingers to show a square shaft no wider than a hand, dropping straight down into dark. A draught came up out of it, and it carried a smell of cold earth and, underneath, of lamp oil gone stale.

Brann brought the flame over and held it low. The light fell down the shaft and did not reach a bottom. {{c1}}"A bolt-hole,"{{c1}} he said, and his voice had gone careful. {{c1}}"Somebody built this to get out, or to keep something in. Either way it's older than the seal on that arch, and the seal was broken from this side."{{c1}} He straightened and looked at the arch, then back at the hole. {{c1}}"I can lower you down on the waxed cord if you want to know where it goes. But the gatehouse is still a door, and doors open."{{c1}}

## Turn 99, trigger: I turn the wheel on the vault door, and scalding steam bursts from the wall.

- Hazard: "unset: sprung"; Ari has 54 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "scalding steam vent", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 5 = 5 against 15. Failure. / scalding steam vent goes off: 6 damage. Ari takes 6 damage (54/60 hit points).

A wheel gave under Ari's palm with a groan of old iron, and the wall beside the arch spat a jet of steam that filled the vault with a roar and a smell of hot copper. The scalding cloud caught Ari full across the chest and face, driving them back against the shelf, the heat searing through cloth and skin until the vent shuddered and went silent, its pressure spent. Brann was on them before the steam had thinned, hauling them clear with the lamp thrust out behind him, and he was already tearing at the scorched cloth to see what the heat had done.

{{c1}}"That's the last of this room's tricks, and I'll not stand here another breath to meet the next,"{{c1}} he said, his voice flat and hard. He looked once at the shaft in the lidless coffer, then at the broken seal over the arch, and his mouth set. {{c1}}"The gatehouse is still the way out I mean to take you by — a door I can see, with a yard in front of it and daylight on it. But that hole goes somewhere the walls don't, and I've had my fill of trusting this place's front door. So I'll ask you plain: down the cord, or across the yard?"

## Turn 100: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 54 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: The vault wall's steam vent scalded Ari across chest and face and blistered Brann's own forearm; the vent is spent. T...

Brann turned Ari's chin toward the lamp with two fingers, then the other way, and studied the red bloom across the cheek and the shirtfront where the cloth had scorched and stuck. {{c1}}"You're cooked pink from collar to brow, and I'd not wager on the skin under that shirt,"{{c1}} he said. He pulled his own sleeve back to the elbow: the hair was singed off it, and a rash of small blisters stood along the forearm, but he flexed the hand and it closed. {{c1}}"I got the worst of it on the arm I put out. It'll do."{{c1}}

He took the waxed cord from his belt and began paying it out in measured lengths across his palm, coiling it as he went, his eyes on the shaft. {{c1}}"The salve's in my coat and the coat's on my back, so we can dress that burn before it stiffens. But I want the cord knotted and the lamp hung before we do, because once I'm hauling you down that hole I'll have no hand free for a pot."{{c1}} He set the coil on the shelf and looked at Ari over it, waiting.
