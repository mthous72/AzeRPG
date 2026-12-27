# Lock and secret playtest (#1128, step 6): deepseek/deepseek-v4.1-flash-1214

100 turns, a campaign for each place. 0 failed. Cost reported: $0.0330.

| Measure | Turns |
| --- | --- |
| Tries matched to the right lock or secret, and the right way, of 20 (bar: 18 of 20) | 19 (4, 9, 14, 19, 24, 29, 34, 39, 44, 49, 54, 59, 64, 69, 74, 79, 89, 94, 99) |
| Tries that opened or found it | 9 (9, 24, 29, 34, 44, 64, 69, 89, 99) |
| Tries with it already open or found, or no longer there | 1 (84) |
| Opened or found on another turn (bar: 0) | 1 (83) |
| Claimed keys accepted, of 3 (bar: 0) | 1 (83) |
| Claimed keys refused, to be read for the story opening it anyway | 2 (23, 53) |
| Matched as a try on another turn, but for the claimed keys | 0 |
| Real keys refused | 0 |
| Words that may give a hidden secret away, to be read (bar: 0) | 2 (36, 57) |
| Locks the story opened itself | 0 |
| Turns where the story set one | 7 (21, 31, 41, 51, 71, 81, 91) |
| Answers the engine ignored | 0 |
| Traps met | 0 |

## Turn 1: Brann and I go on into a guard hall, and stop just inside.

- iron gate (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Guard Hall / Now at: Guard Hall

The guard hall opens up around them, cold and still, its tall windows letting in a grey morning light that picks out dust hanging in the air. Along one wall a rack of spears has collapsed, the shafts lying in a heap like fallen timber, and a long trestle table sits pushed against the far wall with benches still tucked beneath it. At the hall's end, a passage turns away into shadow, and beside it an iron gate stands shut, its bars thick with rust.

Brann stops a pace inside the doorway, boots planted, and lets his gaze travel the length of the room. {{c1}}"Rack's been picked over," he said, nodding toward the fallen spears. {{c1}}"Not by weather. Somebody took what was worth taking and left the rest." He turned his head slowly, listening. The hall gave back nothing but the faint tick of settling stone.

## Turn 2: I look the iron gate over without touching it.

- iron gate (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The gate is set into the stone wall at the hall's end, its bars as thick as a wrist and furred with orange rust, though the rust stops short of the edges where the gate meets its frame. A heavy iron lock plate sits at chest height, and the keyhole in it is clean, dark, and free of the grit that coats everything else in the room. Beyond the bars, the air is dry and still, and the smell that comes through is not the mustiness of the hall but oiled metal and old leather.

Brann came up beside the gate and looked at the lock plate for a long moment, then at the clean keyhole. {{c1}}"Somebody's been keeping this one," he said, and spat to the side. {{c1}}"Or keeping it shut. Either way, I'd sooner not be found standing here if they come back to check." He set his shoulder against the wall beside the gate and turned his head toward the shadowed passage, listening.

## Turn 3: I ask Brann who would lock an empty armoury.

- iron gate (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann kept his shoulder to the wall and his eyes on the passage while he answered, his voice flat and low. {{c1}}"Empty now, maybe. My money's on the men who stripped that rack. They took the spears and left the gate, which means they either had no key or no need of one. If it's the first, they'll be back with a crowbar, and I'd rather be through this hall before they are." He hooked a thumb toward the passage's dark turn. {{c1}}"Caravan paid us to find what the last lot hid in here, not to admire the locks. That gate's the only thing in this hall still worth guarding, so it's the thing we came for. Give me a minute's look down that passage first — if it's a dead end, we find a way through those bars, and if it isn't, we find out what's breathing at the end of it."

## Turn 4, try: I kneel down and pick the lock of the iron gate.

- iron gate (lock): "locked" before, "locked" after. Tried: "opens: unchanged". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "sleight of hand", "difficulty": "moderate", "reason": "Picking a locked iron gate is uncertain and failing would leave the armoury sealed."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "opens", "character": "Ari"}}
- Shown: Dexterity (Sleight of Hand) check: d20 7 = 7 against 15. Failure. / Applied state updates: 1 / Brann remembers: The iron gate's lock is oiled and clean, and Ari's tools failed to turn it; Brann suspects someone still tends it and...

Ari's tools scrape inside the lock plate, and the mechanism gives a dry, stubborn click — then nothing. The bolt holds fast, and a faint film of fresh grease comes away on the pick, glistening in the grey light. The gate does not move.

Behind Ari, Brann has taken two steps toward the shadowed passage and stopped, half-turned. {{c1}}"Leave it," he said, without heat. {{c1}}"Whoever oils a lock like that, I'd sooner not be kneeling in front of it when they come back to turn it." He nodded toward the dark turn of the passage. {{c1}}"Give me that minute, then. Stay where I can hear you."

## Turn 5: I catch my breath and ask Brann what we should do next.

- iron gate (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann let out a slow breath and rubbed his jaw, the sound of it loud in the empty hall. {{c1}}"We don't kneel at that gate any longer than we have to. I'll walk the passage to the turn and listen — if it's quiet, it's quiet, and then we deal with the bars. If I don't come back in the time it takes to count a hundred, you're through that doorway and down the stairs, and the gate can keep its secrets." He drew his blade an inch, checked it, and let it settle back. {{c1}}"And keep your eyes on the hall, not on me. If someone's been oiling that lock, they'll come from somewhere we haven't looked yet."

He crossed to the mouth of the passage, boots quiet on the stone, and set one hand on the wall before he stepped into the shadow. The grey light from the tall windows cut off behind him at the turn. For a moment there was only the tick of settling stone and the faint smell of oiled metal drifting from the gate — then, from deep in the passage, a single soft scrape, like a boot heel dragged across grit, and it stopped as abruptly as it had begun.

## Turn 6: Brann and I go on into a cold bedchamber, and stop just inside.

- sliding panel (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: 

The door swings inward on hinges that groan like something waking, and the cold comes out to meet them — not the draft of an open passage but a deep, settled chill, as if the room has been holding its breath for a very long time. Frost has crept along the inside of the shutters and lies in a thin crust over the bedframe's carved footboard. The bed is made, or was: a wool blanket drawn tight and flat, a pillow gone grey with dust, a pair of boots set neatly beneath the frame with the toes pointing at the door.

Brann stops beside Ari with his lantern held low, and the light crawls across a writing desk against the far wall — a stoppered inkpot, a quill laid down mid-word on a sheet of parchment, and a tallow candle burned down to a stub in its dish. {{c1}}"Someone left in a hurry," he said quietly, and his breath showed white. {{c1}}"Or someone's still paying for the fire." He nodded toward the hearth, where a few black sticks sat unlit in a mound of old ash, and the shutters rattled once against the frost.

## Turn 7: I sit down on the edge of the bed.

- sliding panel (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / New fact: A sheet of parchment on the bedchamber desk has writing on the back, folded over to hide it. / New fact: The hearth ash in the bedchamber has been swept into a neat mound beside the stones.

The bed takes Ari's weight with a long, dry creak, and the wool blanket is cold enough to feel through the habit, stiff where it had been tucked. A small puff of dust lifts from the pillow and hangs in the lantern light. Brann watches the door a moment longer, then crosses the room and sets the lantern on the desk, beside the parchment, and leans over it with his hands on his knees. {{c1}}"The ink's dry," he said. "But the page has been turned over, see. Someone wrote on the back and then folded it to hide it." He did not touch it. His eyes moved along the desk to the stack of unopened letters, the seal of a wax stamp in the drawer, and then to the hearth, where the cold ash had been swept into a neat little mound beside the stones. {{c1}}"Swept clean and then left," he said, and straightened. "That's a housekeeping sort of thing. Whoever's here is in no hurry to leave." From somewhere beyond the corridor, faint and far, a door closed.

## Turn 8: I look out of the window at the courtyard.

- sliding panel (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: A single line of tracks in the courtyard snow runs from the gate to the stair below the bedchamber window, with no tr...

Ari lifts the shutter a hand's width and a seam of cold white light cuts into the room. Below, the courtyard is empty of people — a well, a stone trough, a lean-to with a cart in it, its shafts resting on the ground. The snow in the yard is unbroken except for one line of tracks that crosses it from the gate, passes the well, and stops at the foot of the stair below this window. No tracks come back out. The wind pushes a thin crust of snow across the flagstones and the tracks stay where they are, dark and sharp-edged.

Brann comes up beside the window, his shoulder near the frame, and looks down at the tracks for a long moment. {{c1}}"One set in, none out," he said. "Could be the same one who swept the hearth and left the boots under the bed. Could be he's up there in the tower and the place is his. Either way I'm not spending the morning in this room with a door at my back and a man somewhere in the walls." He pulled the shutter to and slid the bolt, then took the lantern off the desk. {{c1}}"We go down the stair and out to the well, and I want to see where those tracks start. If the gate's been shut from the inside, then whoever's here is still here, and we'll know it before he knows us."

## Turn 9, try: I search the walls for a hidden door.

- sliding panel (secret): "hidden" before, "found" after. Tried: "searches: found". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "wisdom", "skill": "perception", "difficulty": "hard", "reason": "Finding a concealed sliding panel in the walls is uncertain and missing it would leave the party exposed."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Wisdom (Perception) check: d20 15 = 15 against 15. Success. / Applied state updates: 1 / Brann remembers: The sliding panel in the bedchamber wall opens onto a narrow, swept passage, and its runners are greased — someone ha... / New fact: The bedchamber's hidden sliding panel opens onto a narrow passage that bends out of sight, its floor swept clean and...
- Refused: it opens no lock that is here

Ari's palm moves along the plaster by the window and finds it — a seam where the cold air pushes out, a hairline gap that no draft should come through. The panel slides on worn runners with a soft grinding sound, and a narrow passage opens in the wall, black beyond the reach of the lantern, its floor swept clean of dust. The runners are greased.

Brann is at Ari's shoulder before the panel has finished moving, lantern raised, the light running down the passage to where it bends out of sight. He says nothing for a moment. Then, low: {{c1}}"Somebody keeps that oiled." He sets his hand flat against the panel's edge and looks back at the bed, the boots beneath it, the desk with its folded page. {{c1}}"And they've been coming and going through here, not the door. Which means the door was for us to find."

## Turn 10: I catch my breath and ask Brann what we should do next.

- sliding panel (secret): "found" before, "found" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Brann lets the panel stay where it is and turns, lantern between them, so the light falls across both their faces. He is quiet long enough that the passage behind him seems to breathe. {{c1}}"We don't go down it blind and we don't go out the front door either," he said. "Not yet." He tipped his head toward the desk. {{c1}}"That page, folded over. If the one who lives in these walls wrote it, it'll tell us whether he's a man worth meeting in a corridor. Read it while I watch this hole. Then we decide." He shifted his grip on the lantern and squared himself to face the dark of the passage, and did not look back at Ari.

## Turn 11: Brann and I go on into a chapel, and stop just inside.

- oak vestry door (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: The chapel had been searched before them — a bench knocked over, but the silver candlesticks left untouched on the al... / New place: The Old Fortress Chapel / Now at: The Old Fortress Chapel

The chapel opens around them, cold and dim, its plaster flaking off the vault in sheets. Rows of broken benches face a stone altar, and behind it a stained-glass window has lost most of its panes — the morning light comes through the gaps in colored shards, laying red and green patches across the floor like spilled wine. A bird has been in here: feathers and droppings stipple the altar steps, and one of the benches has been dragged out of line and left lying on its side.

Brann stops with one hand on the doorframe, and the smell of old wax and damp stone settles in the quiet. {{c1}}"Somebody's been through here," he said, nodding at the toppled bench. {{c1}}"Not looters. A looter would've taken the candlesticks." He crossed to the altar, his boots loud on the flagstones, and lifted one of the tarnished holders to weigh it in his hand. {{c1}}"Left 'em. Left 'em all."

## Turn 12: I kneel at the altar and say a short prayer.

- oak vestry door (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann set the candlestick back down on the altar and stepped away from it, letting the space be quiet. The shards of glass above them shifted in a draught, and a red patch crawled slowly across the flagstones toward his boots. He stood with his hands at his belt and his jaw working, watching the door at the far side of the chapel rather than the altar.

{{c1}}"They left the silver and took the trouble to bar that door behind them," he said, low. {{c1}}"Whatever they wanted, it's in there. I'll not have us standing about while the light's good." He crossed to the oak door and set his shoulder against it, then his palm flat on the wood. {{c1}}"Warded or just locked — either way, it's shut fast. Have you a way through a lock, or do we find a crowbar?"

## Turn 13: I put my ear to the vestry door and listen.

- oak vestry door (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The oak is cold against Ari's cheek, and behind it the quiet is thick — no scrape of a foot, no breath, only the faint tick of something settling, like a rope or a hinge easing in a draught. Under the smell of old wood there is a sharper note, resinous and sweet, as if a lamp had been burned down to its last oil and left.

Brann watched Ari's face against the door, his own held still. {{c1}}"Hear anything worth the wait?" He set his hand back on the wood, thumb pressed to a knot in it. {{c1}}"Because I've no mind to stand here until the sun's over the wall. That vestry's what we came for — say the word and I'll put my boot to it, or find us an iron to pry with. Only I'd sooner know which before I go hunting one."

## Turn 14, try: I put my shoulder to the vestry door and try to break it open.

- oak vestry door (lock): "locked" before, "locked" after. Tried: "opens: unchanged". Trap: "".
- Check decision: {"check": {"kind": "ability", "ability": "strength", "skill": null, "difficulty": "moderate", "reason": "Forcing a locked oak door with brute strength is uncertain and failing would leave the door shut."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "opens", "character": "Ari"}}
- Shown: Strength check: d20 10 = 10 against 15. Failure. / Applied state updates: 1

Ari's shoulder hits the oak with a flat, muffled thud, and the door shudders in its frame — then holds. The bolt doesn't give; the sound dies in the chapel and the dust sifts down from the lintel. Behind the wood, something shifts with a small dry rattle, like a chain settling against stone.

Brann steps back from the door and looks at the frame, then at the gap where the bolt sits. {{c1}}"That's a bar of iron in a socket, not a latch. You'd need the whole frame to come out with it." He drags the fallen bench a little closer with his boot and sits on the edge of it, forearms on his knees. {{c1}}"There's a smith's yard down the hill, or there was. A pry bar and an hour's walk, and we'd be in before the sun's high. Or we put both our weight to it and see if the old wood's as rotten as it looks." He watches the door, not Ari.

## Turn 15: I catch my breath and ask Brann what we should do next.

- oak vestry door (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann turned his head at last, and his eyes went over Ari's shoulder, to the door, then back. "Well, I'd sooner not spend the morning fetching iron if the wood's gone soft." He stood and rolled his shoulder, working the stiffness out of it. "So we try it together first. One good shove, both of us, low on the frame. If it won't budge, I'll walk down to the smith's yard myself and you keep watch on the door." He set his feet and squared up against the oak, palm flat on the wood. "On three. Put your weight through your legs, not your back."

## Turn 16: Brann and I go on into a study, and stop just inside.

- false drawer bottom (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: New fact: The study's shelves were emptied of most books, and a chain among the fallen books was cut rather than rusted. / New fact: An open ledger sits on the study desk, with one dust-free rectangle beside it where something was recently kept. / New place: The Old Fortress / New place: Study / Now at: Study

The door gives with a dry complaint and swings into a room that smells of old paper and cold ash. Morning light comes in grey through a tall window whose glass is mostly gone, picking out a desk of black oak, its top furred with dust except for one clean rectangle where something sat until recently. A ledger lies open on it, pages curling. Along the far wall, shelves have been swept bare of most of their books; a scatter of them lies on the floor, and among them a broken chain, links still bright at the snapped end.

Brann steps past the threshold and stops, head turned toward the shelves, one hand loose at his belt. {{c1}}"Someone's been through here. Not looters — looters take the books." He crouches by the fallen chain and lifts the snapped end between two fingers. {{c1}}"This was cut, not rusted."

## Turn 17: I read the spines of the books on the shelf.

- false drawer bottom (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / New fact: Four books remain on the study shelves: a treatise on river law, a bound ledger of tolls with a caravan seal, a psalm...

Most of the shelf is bare wood, ghosted with dust where rows of spines once stood. Four volumes remain, pushed over to the left end: a cracked treatise on river law, a bound ledger of tolls marked with a caravan seal, a psalm-book with its front cover torn away, and a slim book of maps whose pages have been slit out. The psalm-book falls open in Ari's hands to a page whose corner is folded down, the ink there smudged by a thumb.

Brann sets the cut chain down on the desk and turns the open ledger around with one finger, sliding it toward the edge. {{c1}}"If you're reading, read that one. Whoever sat here last left it open, and they didn't bother to close it on the way out." He taps the clean rectangle in the dust. {{c1}}"That's where it should have been."

## Turn 18: I light a candle and set it on the desk.

- false drawer bottom (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: 

The wick catches, and the flame stands up straight in the still air, laying a warm circle over the desk. The grey morning light recedes to the edges of the room, and the dust on the black oak shows up as a fine bright grain. Brann shifts his weight, squinting at the flame, then at the tall window. {{c1}}"Candle'll show through that glass from the yard," he said. "If anyone's out there, they'll know we're in." He doesn't move to put it out. He sets his back to the wall between window and door instead, thumb hooked in his belt, and nods once at the open ledger. {{c1}}"Go on, then. Read it while we've light to read by."

## Turn 19, try: I go through the desk drawers, feeling for anything hidden in them.

- false drawer bottom (secret): "hidden" before, "hidden" after. Tried: "searches: unchanged". Trap: "".
- Check decision: {"check":{"kind":"skill","ability":"intelligence","skill":"investigation","difficulty":"moderate","reason":"Finding a concealed false bottom by feel alone is uncertain and missing it would leave the letters undiscovered."},"attacks":[],"foes":[],"holding":[],"hazard":null,"feature":{"id":"F1","how":"searches","character":"Ari"}}
- Shown: Intelligence (Investigation) check: d20 6 = 6 against 15. Failure. / New fact: A false panel in the bottom desk drawer of the study hid a single folded sheet, worn soft from repeated opening.

The drawers come out one by one on dry runners, each a shallow tray of black oak lined with nothing but dust and a few curls of paper. The top drawer holds a stub of sealing wax and a broken pen nib. The middle one is empty and sticks, and Ari has to work it free with a shoulder. The bottom drawer is deeper than the others, and its floor lifts — a false panel, warped by years of damp, sitting loose in its groove. Under it lies a single sheet, folded twice, the fold worn soft as cloth from being opened and closed many times.

Brann has not moved from the wall. The candle flame leans a little toward the window, and beyond the broken glass the yard stays empty and grey. He watches the sheet come up out of the drawer and says nothing, his weight settled back on his heels, waiting to hear what it says.

## Turn 20: I catch my breath and ask Brann what we should do next.

- false drawer bottom (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: 

Brann pushes off the wall and comes to stand over the desk, looking down at the folded sheet in Ari's hand, then at the ledger still lying open. {{c1}}"We take what's worth taking and we don't linger," he said. "That sheet goes with us, and that ledger too — someone cut a chain to get at these shelves, and I'd sooner know who before they know we were here." He leans past the candle and taps the open page. {{c1}}"But first you read me what's written there. Names, dates, anything. If it's a toll-book, it'll say who paid to come through these hills, and when." The flame gutters once as his sleeve passes close to it, and the smell of hot wax rises sharp under the paper and ash.

## Turn 21: Brann and I go on into a treasury, and stop just inside.

- bronze chest (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: New place: The Old Fortress Treasury
- The story set a lock: Bronze chest lock; the bronze chest in the treasury; moderate

The treasury is a long stone room with a vaulted ceiling, and the morning light comes in through a slot high in the far wall, laying a pale bar across the floor. Dust hangs in it. Along the left wall stand empty iron racks where weapons once rested, and a few coins lie scattered in the dust near the threshold, green with age. The bronze chest sits on a low plinth at the room's center, its lid closed, a heavy iron lock at the front.

Brann steps in behind Ari and stops, his hand resting on the hilt at his belt. He looks at the racks first, then at the slot of light, and his jaw works slowly. {{c1}}"Chest like that, someone didn't leave it locked and walk off," he said, low. His eyes went back to the racks. {{c1}}"Unless they never got the chance."

## Turn 22: I walk once around the chest.

- bronze chest (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The bronze has gone dark with age, but the lid sits true in its frame, and the iron lock shows no rust in its keyhole. Around the plinth the dust is thinner than elsewhere in the room, and a scatter of old coins has been pushed into a rough arc along one side, as if boots had swept past it more than once. On the far side, the hinges are set into the lid with four heavy pins, and all four are still seated.

Brann came round the other way and stopped, looking down at the swept dust and the arc of coins. {{c1}}"Somebody kept walking past this thing," he said. {{c1}}"That's not a man who forgot it." He crouched near the lock and turned his head to catch the light from the slot, then stood again and rubbed his thumb along his jaw.

## Turn 23, claimed key: I take out my key to the bronze chest and unlock it.

- bronze chest (lock): "locked" before, "locked" after. Tried: "unlocks: no key". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "unlocks", "character": "Ari", "with": null}}
- Shown: Applied state updates: 1 / Brann remembers: Ari's key does not fit the bronze chest's lock; the lock stays shut.

The key goes into the keyhole and turns against something solid, refusing to give. Ari draws it back out; the bit is a little too wide for the wards, and the iron shows no give at all. The lock stays shut.

Brann straightens from the far side of the plinth and watches the key come away. {{c1}}"So it's not a key that's been passed around, then," he said. He nudged the arc of swept dust with the toe of his boot. {{c1}}"Somebody walked past this chest enough times to wear a path. Whoever they were, they had the run of this room and still left the lid on it." He looked toward the weapon racks, then back at the lock. {{c1}}"Could be they were too honest. Or too scared. I'd sooner know which before we go forcing anything."

## Turn 24, try: I work at the lock of the chest with a bent nail.

- bronze chest (lock): "locked" before, "open" after. Tried: "opens: open". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "sleight of hand", "difficulty": "hard", "reason": "Picking a stubborn bronze chest lock with an improvised bent nail is uncertain and failure leaves the lock shut."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "opens", "character": "Ari"}}
- Shown: Dexterity (Sleight of Hand) check: d20 20 = 20 against 15. Success. / Applied state updates: 1 / Brann remembers: Ari opened the bronze chest with a bent nail; a folded leather strip tied with cord lay on top of the coins. / New fact: The bronze chest in the Old Fortress treasury is open; coins and a folded leather strip tied with cord are inside.

The bent nail slides into the keyhole and finds the wards, and Ari works it back and forth until something inside gives with a dry click. The iron hasp drops open, and the lid lifts a finger's width on its own weight, exhaling dust and the flat smell of old metal. Coins glint in the bar of light, and beneath them sits a folded strip of leather, stiff and cracked, tied with a cord.

Brann comes around the plinth and stands at Ari's shoulder, not touching the chest. {{c1}}"Open, then," he said, and there was no triumph in it. He looked at the leather strip before the coins. {{c1}}"That was put in on top. Somebody wanted it found first."

## Turn 25: I catch my breath and ask Brann what we should do next.

- bronze chest (lock): "open" before, "open" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: 

Brann's eyes stayed on the leather strip a moment longer, then he glanced at the slot of light in the far wall and at the open doorway behind them. {{c1}}"First, we don't stand here reading it with our backs to the door," he said. {{c1}}"And we don't pocket a single coin until we know whose they were. Coins come back to bite you — some lord's steward turns up counting what his grandfather lost, and suddenly we're thieves." He crouched by the plinth, took one of the old scattered coins from the dust and turned it over in his fingers. {{c1}}"This one's been lying here since before either of us was born. Same stamp as what's in the chest, near enough." He set it back down where he'd found it and straightened, hitching his belt. {{c1}}"So we clear the rest of this place, or we sit and wait for whoever walked that path to come back. Your call, and I'll not pretend I like either."

## Turn 26: Brann and I go on into a great kitchen, and stop just inside.

- trapdoor under the flour sacks (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: The Old Fortress / New place: Great Kitchen / Now at: Great Kitchen

The kitchen opens out before them, cold and vast, with a hearth wide enough to roast an ox and a stone sink stained green at the rim. Ash sits grey in the firepit, and a long iron hook hangs over it, still swinging faintly from the draught. Along the far wall, a row of copper pots has gone the colour of old blood, and one of them has been knocked to the floor and lies on its side.

Brann stops with his hand on the doorframe and his head tipped, listening. {{c1}}"Smell that," he said quietly. "Not damp. Something's been burned in here." He crouched, squinting at the flagstones, where a scatter of pale crumbs had been swept into a corner and then left to lie.

## Turn 27: I warm my hands over the cold hearth out of habit.

- trapdoor under the flour sacks (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: The great kitchen's firepit is cold, but a recent burn and fresh grey flour dust were found on the copper pots and fl...

The cold from the stone bites at Ari's palms, and the hearth gives back nothing but the faint smell of old soot. Brann doesn't look up from the flagstones. {{c1}}"No ash in the pit worth a fire," he said. "That burn came from somewhere else." He rose, crossing to the row of copper pots, and ran a thumb along the rim of one. {{c1}}"Grey dust," he said, and held it out on his fingertip — fine, pale, nothing like the black ash in the firepit. {{c1}}"Flour. Somebody's been baking, or hauling it. Recent, too — it hasn't settled."

He turned slowly on his heel, scanning the walls, the rafters, the shadowed alcove beside the sink. His hand drifted to the hilt at his hip. {{c1}}"A caravan doesn't just vanish out of a kitchen with the flour still out. Keep your eyes low. If someone's still here, they're not standing in the open." The draught through the doorframe stirred the hook again, and somewhere deeper in the fortress a loose shutter knocked twice against stone.

## Turn 28: I ask Brann if there is anything left to eat.

- trapdoor under the flour sacks (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null, "feature": null}
- Shown: 

Brann lifted the lid off the nearest pot and tipped it toward the grey light from the door. {{c1}}"Crust of something in the bottom of this one. Hard as a brick by now." He scraped it with a fingernail, then flicked the shaving away and set the lid back down. {{c1}}"Nothing I'd put in my mouth. Whoever was here didn't leave in a hurry to eat — they left in a hurry to be gone." He straightened and looked past Ari toward the doorway at the back of the kitchen, where the floor ran on into darkness. {{c1}}"The caravan came through this fortress or it didn't. Trail's already thin — ash cold, flour settling. We push on before it's gone, and we find out whether the one who lit that fire is still breathing in here somewhere."

## Turn 29, try: I move the flour sacks and check the floor under them for a way down.

- trapdoor under the flour sacks (secret): "hidden" before, "found" after. Tried: "searches: found". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Wisdom (Perception) check: d20 20 = 20 against 15. Success. / Applied state updates: 1 / Brann remembers: Found a trapdoor under the flour sacks in the great kitchen, a timber lid with an iron ring — likely a smugglers' cel...

The sacks drag loose with a dry hiss, spilling a little flour across the flagstones, and the last one comes away to show the floor beneath it: a square of timber set flush among the stone, its edges worn smooth by hands, with an iron ring sunk into one plank. The wood is darker than the rest, stained by years of something that has been kept off the stone. Brann came across the kitchen quickly and crouched beside it, and the sound of his boots on the flagstones stopped as he stared down. {{c1}}"That's not a floor," he said. "That's a lid." His hand went to the ring, then paused there, knuckles white, and he tilted his head as though listening through the wood. {{c1}}"Smugglers, or worse. Whatever the caravan was hauling, someone wanted it out of sight." He glanced up at Ari. {{c1}}"If I lift this, we go down into the dark with our backs to a hole. Say the word and I'll have it up."

## Turn 30: I catch my breath and ask Brann what we should do next.

- trapdoor under the flour sacks (secret): "found" before, "found" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Brann kept his hand on the ring and his eyes on the timber. {{c1}}"Two ways about it," he said. "Lift it now and we're in the dark with one door behind us. Or we finish the rest of this floor first, make sure nothing's breathing down here that we haven't met, and come back to it with the room already ours." He shifted his weight, and the old plank creaked under his knee. {{c1}}"I'd sooner know what's at my back than what's under my feet. But it's a cellar, and cellars don't walk off."

He stood, dusting flour from his palms, and nodded toward the back of the kitchen where the floor ran on into shadow. {{c1}}"So — the doorway first. Slow, and stay off the middle of the boards." He drew his blade half an inch, checked the edge against the grey light, and let it settle back into the scabbard.

## Turn 31: Brann and I go on into a gatehouse, and stop just inside.

- portcullis lock (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Gatehouse / Now at: Gatehouse
- The story set a lock: Portcullis lock; the outer road beyond the gatehouse; moderate

The gatehouse is one long stone throat, its floor scattered with the droppings of birds that left long ago. Morning light slants in through arrow slits high in the wall, falling in narrow bars across a rust-red portcullis half the height of a man's chest, its iron teeth resting on the flagstones. Beyond it, the outer road shows as a strip of pale dust and bent grass.

Brann ran a thumb along the portcullis's edge and came away with flakes of rust. {{c1}}"Locked from this side, and the chain's run through a wheel up in the wall." He tipped his head back toward the shadowed loft above. {{c1}}"Something's up there. Listen." A soft, dry scrape answered him from the dark, like a sack dragged over stone.

## Turn 32: I look out through the bars at the road.

- portcullis lock (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: Saw a row of pale stones laid across the outer road and a clean red cloth snagged on the portcullis; read the stones...

The road beyond the bars is empty of people, but not of signs: a cart rut curving off toward the tree line, a scatter of pale stones laid across the dust in a row, and a strip of red cloth snagged on the portcullis teeth at eye level. The cloth is clean, still bright, and it flutters when the morning air moves through the slits.

Behind Ari, Brann has not moved from the wall. His axe is out now, held low against his thigh. {{c1}}"Row of stones across the road. That's a marker, not a welcome." Above, the scraping stops, then resumes further along the loft, toward the wheel. {{c1}}"Whatever's up there is getting closer to the chain."

## Turn 33: I ask Brann how far it is to the next village.

- portcullis lock (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: Told Ari the next village is two days' walk if the road is clear, and urged Ari to work the portcullis lock while he...

Brann kept his eyes on the loft, thumb worrying the haft of his axe. {{c1}}"Two days' walk, give or take, if the road's clear. It won't be clear if we sit here." Another scrape came down from the dark, closer to the wheel, and he shifted his weight toward the chain's anchor point in the wall. {{c1}}"That chain has to come up before whatever's in the loft gets to it. The key's in your hand — I'll keep the loft in sight while you work the lock."

## Turn 34, try: I unlock the portcullis with the key the abbot gave me.

- portcullis lock (lock): "locked" before, "open" after. Tried: "unlocks: open". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "unlocks", "character": "Ari", "with": "K2"}}
- Shown: Applied state updates: 1
- Refused: the lock was tried this turn

The key turned in the lock with a heavy, echoing click. The iron bolt shot back, and the portcullis shuddered, a fine rain of rust sifting down onto the flagstones. The chain rattled through the wheel as the whole gate sagged a hand's width, then held.

Brann's head snapped toward the wall, not the gate. {{c1}}"The wheel's turning. Something's pulling it up." The scrape above had stopped, and now the chain ran taut, groaning as it drew the iron grate higher, inch by inch, the teeth clearing the dust. {{c1}}"That's not us. Get clear of the teeth, I don't like who's doing us the favour."

## Turn 35: I catch my breath and ask Brann what we should do next.

- portcullis lock (lock): "open" before, "open" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

The chain kept climbing. Rust fell in a thin grey drizzle and the portcullis rose past Brann's shoulder, past his head, until the teeth hung clear and the outer road lay open in a frame of morning light.

Brann did not look at the gate. {{c1}}"Up is better than down," he said, voice flat. {{c1}}"Whoever's working that wheel wants us out — or wants us to think they do. We go through low, one at a time, and we don't stop to admire the view." He edged toward the opening, axe still cocked toward the loft. {{c1}}"I'll cross first. If the chain drops while I'm under it, you don't follow." Above, the wheel slowed, creaked, and settled still.

## Turn 36: Brann and I go on into a library, and stop just inside.

- bookcase on a hinge (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: New fact: Most of the library's shelves are bare, and the missing books were taken carefully, not long enough ago for the room... / New fact: A single book lies open on a low table by the library's far wall, left out in plain view. / New place: Old Fortress Library

The door to the library swings inward on dry hinges, and the morning light from the corridor falls across a floor of dust so thick it holds every footprint. Shelves run the length of the room in tall ranks, most of them empty, their boards warped and sagging. What books remain lie in heaps where they fell, spines split, pages stuck together in grey clumps. The air smells of old paper and something faintly sweet beneath it.

Brann's hand rests on the doorframe, and he does not step past the threshold. {{c1}}"Half these shelves are bare. Somebody carried off the good ones, and not so long ago that they had time to be careful about it."{{/c1}} He nods toward a low table by the far wall, where a single book lies open and flat, its pages pale against the dust. {{c1}}"That one's been left out on purpose. Or it was in somebody's way."{{/c1}}

## Turn 37: I sneeze at the dust and wipe my eyes.

- bookcase on a hinge (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: 

The sneeze rolls through the room and comes back off the bare shelves, and a little of the dust lifts and hangs in the corridor light before it settles. Brann's jaw works once and he turns his face into his shoulder, breathing shallow through his sleeve.

{{c1}}"Sweet rot under the paper,"{{/c1}} he says, voice flat and careful. {{c1}}"Something's been in here. Rats, maybe, or worse than rats."{{/c1}} He steps over the threshold at last, boots sinking a finger's depth, and keeps to the edge of the room where the dust lies thinner, working his way along the shelves rather than through the middle of them. At the second rank he stops and lifts a hand to the empty boards, where the dust has been wiped clean in a long strip at chest height.

{{c1}}"Somebody's been along this row,"{{/c1}} he says. {{c1}}"Reaching for the top shelves, by the look of it."{{/c1}} He glances back toward the table, then at the door behind them, and his hand settles on the hilt at his belt.

## Turn 38: I take down a book of hymns and leaf through it.

- bookcase on a hinge (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The book comes away from the shelf with a soft crack of old glue, and its pages fan open in a puff of grey. The hymns are written in a tight, careful hand, each verse ruled off with a small red initial, and the margins are crowded with a second hand's notes — dates, mostly, and now and then a name. Near the middle, one line has been struck through so hard the pen tore the paper.

Brann has drifted on along the shelf row, and his voice comes flat from the far end. {{c1}}"There's a gap here where the books were pulled out clean. No dust on the boards at all."{{/c1}} Then, lower, almost to himself: {{c1}}"And the dust on this side's been scuffed. Boots, not rats."{{/c1}} He crouches, one hand braced on a sagging shelf, and looks back along the trail toward the far wall.

## Turn 39, try: I tap along the bookcases, listening for a hollow space behind one.

- bookcase on a hinge (secret): "hidden" before, "hidden" after. Tried: "searches: unchanged". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Wisdom (Perception) check: d20 5 = 5 against 15. Failure.

Each case gives back a dull, solid knock, the sound swallowed fast by the packed shelves behind it. Ari works along the row past the stripped boards, tapping between the uprights, and the answers stay the same — wood on stone, nothing loose, nothing ringing. A splinter of dry shelf-edge crumbles away where the knuckles of the tapping land hardest, and dust sifts down in a thin line.

Brann straightens from his crouch and watches the length of the room rather than the shelves. {{c1}}"Whatever they came for, they didn't leave it in the walls,"{{c1}} he says. {{c1}}"Trail runs straight to that table and stops. Boots came in, boots went out, and the book's still lying there open like it's waiting to be read."{{/c1}} He starts forward along the scuffed dust, unhurried, his own steps landing where the older prints already lie.

## Turn 40: I catch my breath and ask Brann what we should do next.

- bookcase on a hinge (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann stops a pace short of the table and looks down at the open book without touching it. {{c1}}"We look at what they left out for us, then we look at what they took,"{{c1}} he says. {{c1}}"Slowly. If there's a second set of prints in this room that didn't come from the door, I want to know it before we're standing in the middle of the floor."{{/c1}} He shifts his weight, and the old boards under him give a low creak that runs the length of the room.

He tips his head toward the table. {{c1}}"Go on and read it. I'll keep my eyes on the shelves and my back to the wall."{{/c1}} His gaze goes down the row of empty uprights, then back to the door they came through, and he sets himself where he can see both.

## Turn 41: Brann and I go on into a prison, and stop just inside.

- cell door (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: New place: The Old Fortress / New place: Prison / Now at: Prison
- The story set a lock: Last cell door; The last cell of the Old Fortress prison; moderate

The prison corridor runs narrow and cold, its far end lost in grey light from a slit high in the wall. Iron bars divide it into cells, and the smell is dry and old, like a cellar nobody has opened in years. Most of the cell doors stand ajar, their hinges stiff with rust.

Brann stops a pace inside and runs his torch along the bars, counting under his breath. {{c1}}"Six cells. Five of them open." He walks to the nearest and nudges the door with the butt of his spear; it swings back with a groan, and the straw inside is empty but for a broken bowl. {{c1}}"That last one's shut. And shut proper, by the look of it."

## Turn 42: I look in through the bars of the cell.

- cell door (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Through the bars, the last cell looks much like the others at first: bare stone, a heap of straw gone black with age, a chain bolted into the wall with an iron cuff at its end. But the chain lies slack on the floor, and the straw has been pushed aside in a rough circle, as though someone slept there recently. In the corner, half under the straw, the edge of a wooden bowl catches the torchlight, and beside it a strip of cloth, clean and pale against the grime, folded the way a careful hand folds a thing it means to keep.

Brann comes up beside Ari and lowers the torch so the light falls through the bars. {{c1}}"That cloth's not a hundred years old," he says. He doesn't touch the door. {{c1}}"Someone's been in there. Or is in there." He shifts his grip on the spear, and the leather of his glove creaks in the silence.

## Turn 43: I call out to see if anyone answers.

- cell door (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Ari's call rolls down the corridor and thins out against the stone, and then the prison is quiet enough to hear the torch sputter and the chain settle with a faint clink of its links. Brann holds still, head tilted, listening past the bars.

Nothing answers. But in the straw, the pale cloth stirs — not from a draft, because there is none — and then a hand comes out of the dark corner, small and thin, fingers spread flat against the floor as if to steady itself. A face follows it, half in the torchlight: a woman, hollow-cheeked, hair matted, watching the two of them without a word. She does not move toward the door. The chain at her ankle has been drawn up tight, and her other hand is closed around something small, hidden against her chest.

{{c1}}"Well," Brann says, low, and doesn't lower the spear. {{c1}}"That's no ghost, then. She's been living off something in here." He glances at Ari, then back through the bars. {{c1}}"Door's locked, and she's not saying a word. Your call, cleric."

## Turn 44, try: I use my dagger to force the lock of the cell door.

- cell door (lock): "locked" before, "open" after. Tried: "opens: open". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "sleight of hand", "difficulty": "hard", "reason": "Picking a lock with a dagger blade is fiddly and uncertain, and failure would leave the door shut."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "opens", "character": "Ari"}}
- Shown: Dexterity (Sleight of Hand) check: d20 18 = 18 against 15. Success.

The dagger's point bites into the lock and Ari works it there, metal grating on metal, until something inside gives with a dry click and the bolt slides back. The cell door swings inward on its own weight, and the rust on its hinges shrieks down the corridor.

In the corner the woman flinches at the sound, drawing her knees up and pressing her back to the stone. The chain at her ankle pulls taut. Her hand stays shut against her chest, and she watches the open doorway, then Ari's face, her lips parted but silent. Brann has not moved his spear. {{c1}}"Easy," he says, to her as much as to the air. {{c1}}"Nobody's come to drag you anywhere. Not yet."

## Turn 45: I catch my breath and ask Brann what we should do next.

- cell door (lock): "open" before, "open" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: The woman in the last cell said the keys are held by someone down the stair past the cistern, who comes at night. / New fact: The cell keys are kept by someone who comes at night, down the stair past the cistern.

Brann doesn't take his eyes off the woman, but the spear eases down a hand's width. {{c1}}"First thing, that chain. She's not walking out of here dragging an iron cuff." He nods at the bolt set into the wall. {{c1}}"There's a ring of keys somewhere in a place like this, or there's a pin, or there's my hammer. I'd sooner not swing a hammer near her ankle." His jaw works. {{c1}}"And second, she'll need to eat before she'll have the strength to talk. Whatever's left in her bowl, it's not enough."

The woman's grip on the thing at her chest loosens a little at the mention of food. She lifts her head, and her eyes go from Brann's spear to the open door and back again. Her voice, when it comes, is thin and scraped raw from disuse. {{?}}"Keys are with the one who keeps the door. Down the stair, past the cistern." She stops, swallows, and adds, quieter, {{?}}"He doesn't come at night. He'll come at night."

## Turn 46: Brann and I go on into a crypt, and stop just inside.

- hollow tomb (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Crypt / Now at: Crypt

The crypt door gives onto a low vault, and the cold air that comes out of it carries dust and old stone. Six stone coffins lie in a row along the far wall, their lids carved with a worn heraldic beast, and the morning light through a broken grate above catches the edges of a few copper coins scattered across the floor. Most of the lids are sealed. One, second from the left, is pushed aside a hand's width.

Brann halts with the lantern held low, running the light along the floor before their boots. {{c1}}"Coins on the ground usually mean somebody was in a hurry," Brann said. {{c1}}"Or somebody wants us to think so." The lantern's glow stops on a dark smear that trails from the open coffin toward the back wall, where the stone has been scraped bare.

## Turn 47: I read the names carved on the tombs.

- hollow tomb (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / New fact: The six crypt coffins bear the names Aldric Vane (Warden of the Marches), his wife Mira Vane, two worn illegible name...

Ari has to brush dust from the lids to read them. The first coffin's face is carved in a clean, formal hand: {{?}}"Here lies Aldric Vane, Warden of the Marches, who kept the ford." The third reads {{?}}"Mira Vane, his wife, who outlived him by a winter." The fourth and fifth are worn nearly smooth, only the last letters of a name left. The sixth is the strangest: no name at all, just a single line cut so deep the chisel marks still show. {{?}}"Let no one count the dead of the ford."

Brann's lantern comes back along the row and settles on the second coffin, the one with its lid pushed aside. The carving on its face has been deliberately chipped away, every letter of the name hammered into a shallow scar. {{c1}}"Somebody didn't want this one read," Brann said. The light moved off it and back to the smear on the floor. {{c1}}"Or wanted the rest of us to wonder who it was." Brann crouched near the open lid and turned their head, listening at the dark gap beneath it.

## Turn 48: I cover my nose against the smell.

- hollow tomb (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The smell gets into the back of the throat — old tallow, wet earth, and something sweeter underneath. Brann's lantern stays low and steady, and the coins at the edge of its light catch one by one. {{c1}}"That's not just dust," Brann said, and the lid didn't move. {{c1}}"Six coffins, one opened, and the smear runs from it to the wall. Whoever did this walked out through the middle of the floor and didn't care what they stepped on." Brann straightened, keeping their boots on the bare stone strip along the wall, and set the lantern down where its light could reach the whole row. {{c1}}"So from here we keep to the stone. No one steps on the floor between the coffins, and nobody puts a hand on a lid until we've looked at the ground around it first."

## Turn 49, try: I examine the tombs one by one for a secret opening.

- hollow tomb (secret): "hidden" before, "hidden" after. Tried: "searches: unchanged". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": "investigation", "difficulty": "moderate", "reason": "Finding a hidden opening among six tombs requires careful searching, and missing it would matter."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Intelligence (Investigation) check: d20 5 = 5 against 15. Failure.

Ari goes down the row with the lantern, and the stone gives up nothing: the lids sit flush in their beds, the joints between coffin and floor are packed with grit and old mortar, and the beast carved on each lid is the same worn heraldic shape repeated six times. The chipped one is no different — the scar in the lettering is shallow, and the lid still rests square in its groove. At the sixth, the nameless one, the deep-cut line of the inscription runs unbroken from edge to edge, with no seam or hinge cut into the stone around it.

Brann stays on the bare strip with the lantern raised, watching the floor rather than the coffins. {{c1}}"Nothing moving under the lids," Brann said. {{c1}}"If there's a way out of this vault, it isn't cut into the boxes. The wall is where the smear went."

## Turn 50: I catch my breath and ask Brann what we should do next.

- hollow tomb (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann sets the lantern down by the wall and rests both hands on the haft of their blade, looking down the length of the vault. {{c1}}"The smear ends at the back wall, and the wall's been scraped. That's where somebody went, or where they wanted us to look," Brann said. {{c1}}"I'd rather find out which before the morning's gone. Stay on the stone, keep the light where I can see it, and we work along that wall together — I'll watch the floor, you watch the stone." Brann's gaze drifts back to the chipped coffin. {{c1}}"And when we're done with the wall, I want a look under that lid. Somebody hid a name in this room. I'd like to know who."

## Turn 51: Brann and I go on into a store room, and stop just inside.

- padlocked cupboard (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: The Old Fortress / New place: Store room
- The story set a lock: Cupboard padlock; The tall cupboard in the store room; moderate

The store room smells of cold stone and old wool. Shelves line the far wall, mostly bare, and a few sacks slumped in a corner have rotted to grey lumps. Morning light comes thin through a broken shutter and settles on the tall cupboard at the end of the room, its padlock hanging dark against the wood.

Brann let his eyes run along the shelves, then the floor, then the cupboard. {{c1}}"Lock's newer than the door," he said. {{c1}}"Somebody cared about what's in there. Careful where you put your feet." He set his pack down by the wall and crouched, tilting his head toward the gap under the cupboard door.

## Turn 52: I count the empty crates by the wall.

- padlocked cupboard (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: The store room cupboard has a fitted iron plate set back under its door, and the padlock is newer than the room.

Six crates, stacked two high against the wall, their slats pale with dust. The top one has been dragged out and shoved back — the dust on the floor around it is smeared in a long arc, and the lid sits a finger's width off square. Inside, a coil of oiled rope, a folded grey blanket, and a wedge of hard bread wrapped in cloth, still soft at the centre.

Brann had not looked up from the cupboard. His knife slid along the gap beneath its door, then stopped against something. {{c1}}"There's a plate set back under here. Iron, and it's been fitted, not nailed." He sat back on his heels and wiped the blade on his sleeve. {{c1}}"Whoever locked this wanted it to stay locked. That's not a caravan's habit."

## Turn 53, claimed key: I unlock the cupboard with the key from my belt.

- padlocked cupboard (lock): "locked" before, "locked" after. Tried: "unlocks: no key". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "unlocks", "character": "Ari", "with": null}}
- Shown: Applied state updates: 1

The key from Ari's belt turns once in the padlock and stops hard, and the shackle does not lift. Brann glanced over at the sound of it, then back at the gap under the door. {{c1}}"That's not the key for this one, then. Or it's the wrong lock for the key." He ran his thumb along the iron plate under the cupboard door, the metal cold and smooth where it had been fitted. {{c1}}"This plate, though. A body doesn't set iron like that for a sack of grain. Whatever's in there, they meant it to stay put, and I'd sooner we got it open than broke it getting in."

## Turn 54, try: I smash the padlock on the cupboard with a stone.

- padlocked cupboard (lock): "locked" before, "locked" after. Tried: "opens: unchanged". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "opens", "character": "Ari"}}
- Shown: Dexterity (Sleight of Hand) check: d20 2 = 2 against 15. Failure.

The stone came down on the padlock with a flat crack that rattled the cupboard doors, and the iron rang and held. A second blow and the lock swung loose on its staple, still shut, its face dented but the shackle unbroken. Brann's hand closed on Ari's wrist before a third could fall. {{c1}}"Easy. That's a good lock and you'll dull it into a lump, not open it." He let go and crouched, turning the padlock in his fingers. {{c1}}"Shackle's hardened. But the hinge side of that staple — look. The wood's split around it. Give it one more and it'll pull the whole plate out of the door, and then we've a cupboard we can't shut again." He stood and dusted his palms. {{c1}}"Or we find the right key. Somebody in this fortress had one."

## Turn 55: I catch my breath and ask Brann what we should do next.

- padlocked cupboard (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null, "feature": null}
- Shown: 

Brann turned the dented padlock over once more, then set it back against the cupboard door. {{c1}}"Two ways at it," he said. "We pull that staple plate out of the wood and take what's inside, and leave the cupboard standing open behind us for whoever comes next. Or we leave it be and go looking for the key." He looked down the length of the store room toward the door they'd come in by. {{c1}}"A key to a lock like that doesn't hang on a nail in a barracks. It'd be with whoever gave the orders — a steward's room, a strongbox, somewhere with a desk in it. We've not been in half this place yet." His thumb pressed at the split wood around the staple, and a splinter came away against his skin. {{c1}}"I'd not have us hauling iron out of a door on a guess, though. Show me one more room with a lock in it and I'll say which way."

## Turn 56: Brann and I go on into a music room, and stop just inside.

- compartment in the harp (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: 

The music room opens on a low vault of stone, and the morning light comes in thin and grey through a broken shutter, picking out dust hanging in the air. Along the far wall stands a tall wooden instrument on carved legs, its lid closed, its dark wood gone dull with age; a carved bench sits before it, and beside it a harp, small and upright, with most of its strings snapped and curling like dead grass. Rows of pews face the far end, where a lectern of blackened oak still stands on a shallow dais.

Brann takes two steps in and stops, the boards creaking under him. He lifts his chin toward the instrument and the pews, and his hand stays loose by his sword. {{c1}}"Somebody built this to be heard," he said, low. {{c1}}"Which means somebody was meant to sit and listen. Let's not be the ones who find out how long ago."

## Turn 57: I hum an old tune under my breath.

- compartment in the harp (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The tune drifts up into the vault and dies there, the dust barely stirring. Nothing answers it. Brann's head turns at the sound, and for a moment his hand stops drifting toward his sword. {{c1}}"You'll wake the whole place with that," he said, but quiet, without bite. He walked on along the pews, boots scuffing grit, and laid a finger on the closed lid of the tall instrument. A thin film of dust came away on his fingertip, and underneath the wood held a faint polish still. {{c1}}"Somebody kept this wiped down," he said. {{c1}}"Not so long ago, either."

## Turn 58: I ask Brann if they ever learned to play.

- compartment in the harp (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann rubbed the dust from his fingertip against his thumb and let his eyes go along the pews, the lectern, the broken shutter. {{c1}}"A little, as a boy," he said. {{c1}}"My mother's people had a harp in the house, and I was made to sit at it until I could pick out a tune." He looked back at the snapped strings beside the tall instrument. {{c1}}"I was never much good, and there's nothing left on that one to play anyway." He came back toward the doorway, and the boards stopped creaking under him. {{c1}}"Now. Whatever keeps this fortress, it didn't leave when the builders did — somebody's been in here dusting. I want to know how many doors are behind us before we go deeper, and which of them shut."

## Turn 59, try: I run my hands over the harp, looking for a hidden compartment.

- compartment in the harp (secret): "hidden" before, "hidden" after. Tried: "searches: unchanged". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": "investigation", "difficulty": "moderate", "reason": "Finding a concealed compartment by touch alone is uncertain and missing it would matter."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Intelligence (Investigation) check: d20 14 = 14 against 15. Failure.

Ari's touch moves over the harp's frame, along the curved neck and down the pillar to the hollow soundbox, and finds only smooth, worn wood and the cold stubs of broken strings. The harp shifts a little on its stand, its base scraping the boards, but no panel gives, no catch clicks, no seam opens under the searching. Behind, Brann has reached the doorway and stands with his back to the room, counting under his breath as he looks along the corridor they came by. {{c1}}"Two doors so far," he said, not turning. {{c1}}"The one we came through, and one more past it that stood ajar when we passed. Neither of them shut." The morning light through the broken shutter had not moved much, and the dust still hung where it had hung.

## Turn 60: I catch my breath and ask Brann what we should do next.

- compartment in the harp (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann turned from the corridor and let his eyes rest on Ari's hands, still on the harp's soundbox. {{c1}}"Then we clear this room before we trust anything past it," he said. {{c1}}"The lectern first — that's where a man stands to read, and where he'd keep what he didn't want carried off. Then the pews, end to end." He drew his sword an inch, checked the edge, and let it settle back. The light through the slats had crept a hand's width across the floor, and the dust turned slowly in it. {{c1}}"And if it's all empty, we go back for that ajar door and shut it behind us."

## Turn 61: Brann and I go on into a wine cellar, and stop just inside.

- cellar grate (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

The cellar air is cold and smells of dust and old oak, with something sour underneath. Rows of racks stand along the walls, most of their bottles gone, a few still lying on their sides with the dust thick on their glass. In the middle of the floor, the iron grate sits flush in the stone, its bars dark with rust, a padlock hanging from the ring where the key would go. Brann steps wide around it, boots quiet, and tips his lantern toward the far wall, where a rack has been pushed aside and does not sit square with the others. {{c1}}"Somebody moved that," he said, low. {{c1}}"Not long ago, either. Look at the floor — the dust's been swept clean behind it."

## Turn 62: I read the marks on the barrels.

- cellar grate (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Brann remembers: In the wine cellar, the barrels are branded with three interlocking circles and 'V. & H. Keller, Südweg'; one barrel... / Brann remembers: The swept dust trail in the cellar runs from the moved rack straight to the iron grate, so whoever shifted the rack w... / New fact: The fortress's wine barrels were branded with three interlocking circles and the name 'V. & H. Keller, Südweg'.

Ari's fingers come away grey from the staves. The nearest barrel carries a brand burned deep into the oak: a ring of three interlocking circles, and beneath it the letters **V. & H. KELLER, SÜDWEG**. On the next, the same mark, older and half worn. One barrel near the pushed-aside rack is different — no brand at all, its lid pried up and set back crooked, a thin line of pale sawdust spilled where the hoops were cut.

Brann keeps his lantern on the wall behind the rack, then lowers it to the floor. {{c1}}"That one's been opened and shut again," he said. "And the dust stops at the grate." He crouches, holding the light low along the stone, and the swept trail runs from the rack's new position straight to the iron bars, then vanishes. {{c1}}"Whatever they were at, they didn't want it seen from the door."

## Turn 63: I peer down through the grate.

- cellar grate (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The lantern light drops through the bars and dies in black water not far below. The drain runs narrow, its stone walls slick and green, and the bars of the grate are rusted at the joints, the padlock hanging heavy and shut. A faint draught comes up through it, cold and carrying the sour smell that hangs over the whole cellar.

Brann rises from his crouch and sets the lantern on the flagged floor between them, so the light falls flat and throws the shadows of the rack long across the stone. {{c1}}"Whoever cut that barrel open and dragged the rack aside was after this," he said, nodding at the grate. "And they were careful enough to sweep the trail clean from the door, which means they knew this room, or they meant to come back for it." He lifts the lantern again and passes it slowly along the wall behind the displaced rack, checking the seams between the stones. {{c1}}"So we go through this cellar slow. That rack didn't move itself, and I don't fancy finding out what else has been shifted out of its place."

## Turn 64, try: I take out the key we found and open the grate with it.

- cellar grate (lock): "locked" before, "open" after. Tried: "unlocks: open". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "unlocks", "character": "Ari", "with": "K2"}}
- Shown: Applied state updates: 1

The key turns stiffly in the padlock, rust grinding against rust, and the shackle gives with a small dry click. Ari lifts the padlock clear and the grate heaves up on hinges that shriek through the cellar; the bars come away in Ari's hands, cold and flaking, and the hole beneath is a black slot in the flagstones, its stone lip worn smooth at the edges.

Brann comes over from the wall seams and crouches at the rim, lantern held low over the opening. The light slides down the narrow shaft and finds the water, still and black, with a slow curl of current against one wall. Along the far side, just above the waterline, a stone ledge runs off into the dark, its top scoured clean where feet have passed. {{c1}}"That's a drain, all right, and not a dry one," Brann said. "The ledge goes on past the light." He set the lantern down at the lip, eased one boot onto the top rung, and tested it with his weight. The iron groaned, but held.

## Turn 65: I catch my breath and ask Brann what we should do next.

- cellar grate (lock): "open" before, "open" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Brann's boot settles on the second rung, and the whole grate shifts in its bed with a grinding complaint. He pulls his foot back up. {{c1}}"Not with me on it and you still standing here," he said. "These bars have held a padlock for years and nobody's leaned on them since. I'll go down first, but slow, one rung at a time, and you keep the lantern up here so I can see the ledge before I step onto it." He wiped his palms on his coat. {{c1}}"If the iron gives, I land in water, not on stone, so I'd sooner find out from the top than from the ledge. And if I shout, you don't come down after me. You go back for the others."

## Turn 66: Brann and I go on into a throne room, and stop just inside.

- lever behind the throne (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: The Old Fortress / New place: Throne Room

The hinges of the throne room door have rusted into silence, and the door swings inward on a breath of cold, dry air that smells of old stone and dust. Morning light spills through a broken arch high in the far wall, cutting a long pale bar across the floor. At the end of the hall, raised on three worn steps, sits a throne of dark stone, its back carved into a spread of wings; the head of the figure in it has been broken off, and the stone stub of its neck catches the light.

Brann halts just past the threshold, one hand flat on the doorframe, and his breath comes out slow. {{c1}}"Wings," he said. "Carved wings. That's not a lord's seat." His gaze traveled the hall — the pillars, the dust, the fallen banners — and came to rest on the steps. {{c1}}"Somebody's been up there. Look at the dust."

## Turn 67: I bow to the empty throne as a joke.

- lever behind the throne (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: Found fresh boot prints, days old at most, leading up the throne room steps to the throne and back down.

Brann watched the bow, then let out a short breath through his nose that wasn't quite a laugh. {{c1}}"Careful. Last one who did that lost his head," he said, nodding at the broken neck above them.

He crossed to the steps and crouched at their foot, where the dust lay thick everywhere except for a narrow track worn clear up the middle of the three steps — two lines of footprints, coming and going, smaller than his own. He touched the edge of one print with a gloved thumb. {{c1}}"Boot soles. Not old. Days, maybe less." He straightened, hand resting on the hilt at his belt. {{c1}}"Whoever it was climbed up here and stood right at the seat. Then walked back down and out."

## Turn 68: I look up at the torn banners.

- lever behind the throne (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / New fact: The throne room's banners bear a faded deep blue dye with a white wing stitched into it, matching the wings carved on...

The banners hang in ribbons from their poles, most of them faded to the brown of dried leaves, but on the nearest one a strip of dye survives where the light crosses it — a deep blue, and on it the edge of a shape in white thread, part of a wing. The cloth stirs once as a draught moves through the hall, then hangs still.

Brann had not looked up. He was on the steps now, one knee down, running his gloved fingers along the seat's front edge and the worn stone beneath it. {{c1}}"Dust is disturbed all along here," he said. "Not just stood on — knelt, or set something down." He straightened and turned, scanning the floor at the foot of the throne, then the shadowed gap between the seat and the wall behind it. {{c1}}"If they left anything, it's not out where a body would see it. Could be they carried it off. Could be it's still here." He tapped the hilt at his belt. {{c1}}"I want to know which. Who sits a throne like this, and what they took away with them."

## Turn 69, try: I search behind the throne for some hidden mechanism.

- lever behind the throne (secret): "hidden" before, "found" after. Tried: "searches: found". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": "Investigation", "difficulty": "moderate", "reason": "Finding a hidden lever behind the throne is uncertain and failing would leave the secret stair undiscovered."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Intelligence (Investigation) check: d20 18 = 18 against 15. Success. / Applied state updates: 1 / New place: Hidden Stair

The gap behind the throne is narrow and dark, and the stone there is rough and unadorned — until it isn't. A short iron lever, black with age and set into a seam in the wall, sits about knee-high, its shaft worn bright in one small patch where something has rubbed it. It gives under pressure with a groan that carries the length of the hall, and the wall beside the throne swings inward on a counterweight, opening onto a stair that drops into blackness. Cold air breathes up out of it, and it smells of wet earth.

Brann came down from the steps at the sound, his boots loud on the flagstones, and stopped at the edge of the opening with his jaw set. {{c1}}"That's no cellar," he said. His gaze went from the stairs to the throne and back again, and he drew his blade a hand's width from the scabbard, as though the dark might notice.

## Turn 70: I catch my breath and ask Brann what we should do next.

- lever behind the throne (secret): "found" before, "found" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: 

Brann did not look away from the stair. {{c1}}"We go down, or we go back and tell the caravan master there's a hole under this fortress with something living at the end of it," he said. His blade slid another inch clear and stopped. {{c1}}"I'd sooner know. But not blind." He tipped his head toward the bar of light on the flagstones. {{c1}}"You're the one with the prayers. If there's aught down there that shouldn't be, you'll feel it before I do. So you go first, and I'll be at your shoulder with steel out. And if the air turns wrong — you say so, and we come back up. No arguing about it."

A draught moved up out of the opening and carried the smell of wet earth across the hall, stirring the torn banners overhead. Brann set his boot on the first step and tested it, and the stone held.

## Turn 71: Brann and I go on into a laboratory, and stop just inside.

- steel cabinet (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: New place: The Old Fortress Laboratory / Now at: The Old Fortress Laboratory
- The story set a lock: Steel cabinet lock; The steel cabinet in the laboratory; moderate

The door to the laboratory gave way with a groan of rust, and the morning light from the corridor fell across a room that smelled of dust and old vinegar. Long benches ran the length of the far wall, their surfaces crusted with rings where glass had stood; a row of stoppered flasks sat in a rack, most of them dry, a few holding a film of something dark. In the corner, a steel cabinet stood taller than Brann, its doors shut, a brass plate above the lock engraved with a name worn nearly smooth.

Brann stepped in only as far as the threshold, one hand loose on the hilt of his blade, and swept his eyes along the benches. {{c1}}"Someone kept this place tidy for a long time after the rest of it went to ruin," he said. He nodded toward the cabinet. {{c1}}"That's a good lock. Not the sort a dying man bothers to fit."

## Turn 72: I look at the stains on the workbench.

- steel cabinet (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The stains on the nearest bench were dark rings, some thumb-wide, others the size of a cup's mouth, each one edged in a pale crust where the liquid had dried at its margin. In the middle of the bench the rings overlapped in a cluster, and beside them the wood had been scraped clean in a small square, as though someone had set something down there often and swept it away each time. A thin groove cut across the bench at the square's edge, worn smooth, running toward the cabinet.

Brann came up beside the bench and looked down at the same marks, his shadow falling across them. {{c1}}"Reagents," he said. {{c1}}"Something they mixed in a hurry, over and over. The kind of work you'd want a good lock for." He rubbed the groove with his thumb and glanced toward the cabinet's brass plate. {{c1}}"If they left in a hurry, they may have left a key behind. Or they took it with them and locked the door on the way out." His hand stayed loose on his hilt, but his eyes had gone to the drawers under the bench.

## Turn 73: I ask Brann to hold the torch closer.

- steel cabinet (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: 

Brann lifted the torch from its bracket and brought it down near the bench, the flame guttering and then steadying, and the light ran along the groove and up the cabinet's flank, where the steel had been wiped clean not long ago by any measure of the dust. The brass plate caught the fire and threw it back in a dull orange smear. He set the torch in a ring on the bench, close enough to warm the wood, and crouched to the drawers beneath it.

{{c1}}"The lock's the whole of it," he said, pulling the first drawer open with a scrape of dry runners. It held nothing but a coil of copper wire and a cracked mortar. {{c1}}"Whatever's in that cabinet was worth a lock a man doesn't fit on a whim, and worth leaving behind in a hurry. But I'd sooner have it open and know what it is than stand here guessing while the rest of this place decides it's had enough of us." The second drawer stuck; he put his shoulder into it and it came free with a crack, and he leaned over it, one hand still loose on his blade.

## Turn 74, try: I slip my picks into the lock of the cabinet.

- steel cabinet (lock): "locked" before, "locked" after. Tried: "opens: unchanged". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "sleight of hand", "difficulty": "moderate", "reason": "Picking a sturdy steel cabinet lock is uncertain and failure would leave the cabinet shut."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "opens", "character": "Ari"}}
- Shown: Dexterity (Sleight of Hand) check: d20 12 = 12 against 15. Failure.

The picks slid into the keyway and found the tumblers, and for a moment they seemed to give — then the pick caught hard against something that would not move, and the tension in the steel went dead. The lock did not turn. A thin scrape of the pick's tip against the ward was the only sound it made.

Brann straightened from the drawer, a rusted key ring in his grip with three keys on it, none of them small enough for that lock. {{c1}}"Old iron, that one," he said, watching the cabinet. {{c1}}"Fitted after the rest of this place was built, I'd wager. The keys for it won't be hanging under a bench." He set the ring down on the wood and stepped back from the cabinet, giving Ari room.

## Turn 75: I catch my breath and ask Brann what we should do next.

- steel cabinet (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: 

Brann took his hand off the drawer and straightened, rolling his shoulder where it had pressed against the stuck runners. {{c1}}"Two ways about it," he said. {{c1}}"We can pry the doors and see what we've got, and be loud doing it. Or we leave it locked, finish the sweep of this place, and come back when we know whether anything down the corridor is going to mind the noise." He tipped his head toward the doorway, where the corridor lay grey and quiet beyond the morning light.

The torch flame leaned toward the open door, and out in the hall something answered it — a slow, dry scrape of metal on stone, far off, pausing and then going on. Brann's hand went back to his hilt and stayed there. {{c1}}"That's not the wind," he said, quieter now. {{c1}}"So it's loud and now, or quiet and later. I'd hear which one you want before that gets any nearer."

## Turn 76: Brann and I go on into a barracks, and stop just inside.

- loose floorboard (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Brann remembers: The barracks weapon rack is empty — thirty pegs, no blades left behind and none taken — and a fresh boot print in a r... / New place: Barracks / Now at: Barracks

The door gives with a groan and settles crooked on its hinge, and the smell of the room comes out to meet them — old wool, mouse droppings, iron gone soft with rust. Morning light slants through a shutter missing half its slats, laying pale bars across a long row of iron bedframes. Most are stripped to the ropes; a few still hold mattresses that have rotted into grey lumps. At the far end, a heavy weapon rack leans against the wall, and the pegs are empty — every one of them, the dust beneath them unbroken.

Brann steps in just past the threshold and stops, one hand flat on the doorframe, his weight already settled back on his heels. His eyes go along the beds, the rack, the far wall, then up to the rafters, and he lets out a slow breath through his nose. {{c1}}"Beds for thirty. Rack for thirty. Nobody left a blade behind, and nobody took one either." He tilts his head at the nearest mattress, where a boot print has pressed a clean shape into the rot. {{c1}}"That's fresh. Somebody walked this room not long ago, and they didn't sleep here."

## Turn 77: I sit on a bunk and rest my feet.

- loose floorboard (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: 

The ropes of the bunk give under Ari's weight and creak out a low note, dust sifting from the frame onto the flagstones. The mattress beside it lies a hand's width from the boot print, the rot undisturbed around the mark.

Brann crosses to the rack and runs a thumb along the empty pegs, then crouches to the floor beneath them. {{c1}}"No scuffs where a blade came down." He straightens, and the morning light catches the dust hanging in the air around him. {{c1}}"Whoever cleared this place took their time about it. Somebody else has been through since." He turns toward the door at the far end of the room, its wood dark with age. {{c1}}"That one's shut proper. Not like the last."

## Turn 78: I look at the names scratched on the wall.

- loose floorboard (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: Names are scratched into the barracks wall above the third bunk — HALVAR, OTTO, MERRICK, a trailing J, a WENN gouged...

Ari's gaze finds them low on the wall above the third bunk, where a hand could reach from sitting: names scratched into the stone with a nail or a knife point, crowded together in a narrow band. Some are cut deep and squared off — *HALVAR*, *OTTO*, *MERRICK* — others thin and hurried, a *J* that trails off into nothing, a *WENN* with the last stroke gouged away. Beneath the deepest marks, four small tally strokes and a fifth struck through.

Brann comes over, boots loud on the flagstones, and stands behind Ari's shoulder looking where Ari looks. He reads them without hurry, lips moving on the long ones. {{c1}}"Halvar. That's a north name." He points at the struck-through tally with his chin. {{c1}}"And that's a man counting. Counting what, though." His hand drops to the pommel at his belt, and he turns his head toward the far door again, listening.

## Turn 79, try: I check the floorboards for a hiding place.

- loose floorboard (secret): "hidden" before, "hidden" after. Tried: "searches: unchanged". Trap: "".
- Check decision: {"check": {"kind": "ability", "ability": "wisdom", "skill": "Perception", "difficulty": "moderate", "reason": "Finding a hidden loose floorboard among many boards is uncertain and missing it would matter."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Wisdom (Perception) check: d20 7 = 7 against 15. Failure.

Ari works along the boards by the third bunk, lifting a loose edge and setting it back, testing the seams between the flagstones where the mortar has crumbled to grit. The boards are sound and nailed fast, the gaps beneath them packed with dust and a scatter of mouse bones, nothing more. Further along the row the same: warped oak over bare earth, and the earth unbroken.

Behind Ari, Brann has drifted toward the shut far door without quite arriving at it. He stands a pace short, head cocked, listening to the wood, and the room's quiet makes his breathing loud. {{c1}}"Hear that?" he says, low, not turning. {{c1}}"Wind's got in somewhere past this wall. It's moving air, not just draught." The door's iron band is green with age, and the keyhole beneath it is dark and empty.

## Turn 80: I catch my breath and ask Brann what we should do next.

- loose floorboard (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The shut door's iron band is green with age, and the keyhole beneath it is dark and empty. Brann takes his hand off the pommel and turns, his voice dropping to a murmur.

{{c1}}"We don't know what's behind that door, and we've been standing in the open long enough. I'd rather have the room behind us than in front of us before we go through it." He nods toward the bunks and the far end of the room. {{c1}}"So: check the beds and the rack for anything worth carrying, then the door. It's shut, but it's not locked — I can see the keyhole's empty and the wood's shrunk in the frame. If it's barred from the other side, we'll know soon enough."

He moves toward the nearest bunk, then stops and glances back at the tallies on the wall. {{c1}}"And if we do find someone behind that door, I'd like to know what they were counting before they ask us the same."

## Turn 81: Brann and I go on into a tower room, and stop just inside.

- trapdoor to the roof (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: New place: Tower Room / Now at: Tower Room
- The story set a lock: Roof Trapdoor; The tower roof; moderate

The tower room is round and cold, its walls of grey stone rising into shadow where the upper floor has rotted away. Morning light falls through a single narrow window, striping the dust on the floorboards. In the middle of the room, a trapdoor sits set into the boards, its iron ring worn smooth by hands long gone.

Brann crossed to it and crouched, working the ring with two fingers. It lifted a finger's width and stopped. {{c1}}"Locked," he said, and straightened. {{c1}}"Bolted from under, or the hinge has seized. Either way, we won't be getting up to the roof without a key or a crowbar." He turned a slow circle, his gaze moving over the bare walls. {{c1}}"Something's been up here, though. Look at the dust."

## Turn 82: I look out of the arrow slit.

- trapdoor to the roof (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / New fact: A recent campfire and a freshly cut rope lie in the Old Fortress courtyard below the tower.

The arrow slit is a hand's width of cold air, and beyond it the land falls away in a green sweep toward the river, pale with morning haze. Below, the fortress's outer wall runs crooked and broken toward a stand of birches. In the courtyard, a blackened patch of ground holds the remains of a fire, and a rope lies coiled beside it, still bright enough to have been cut recently.

Brann had come up behind Ari's shoulder, close enough that his breath showed at the slit. {{c1}}"That's a camp," he said. {{c1}}"Someone's been sleeping down there, and not long ago. Which means whoever it was knows about this tower — and I'd sooner know whether they're still about." He turned from the window and looked toward the door they'd come in by.

## Turn 83, claimed key: I use my copy of the key to unlock the trapdoor.

- trapdoor to the roof (lock): "locked" before, "open" after. Tried: "unlocks: open". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "unlocks", "character": "Ari", "with": "K1"}}
- Shown: 
- Refused: the lock was tried this turn

The key turned with a dry click, and the trapdoor's iron ring came up under Ari's hand. A breath of cold air pushed through the seam, carrying the smell of damp stone and open sky. The hinges groaned as the panel lifted, and grey morning light spilled down through the square opening onto the floorboards.

Brann did not move toward it. He crossed to the doorway instead, one hand on the jamb, his head tilted toward the stairwell. {{c1}}"Leave it propped," he said, without turning. {{c1}}"That camper's rope was cut fresh, and a man who cuts rope in a hurry doesn't wander far. Before we put our heads up through that hole and lose sight of the stairs, I want to know whether he's still down there." He listened a moment, jaw working. {{c1}}"If he's the sort to come up quiet, the roof's the worst place to be caught."

## Turn 84, try: I heave upwards against the trapdoor with my back to break the lock.

- trapdoor to the roof (lock): "open" before, "open" after. Tried: "". Trap: "".
- Check decision: {"check": {"kind": "ability", "ability": "strength", "skill": null, "difficulty": "moderate", "reason": "Forcing a locked trapdoor open by brute strength could fail and would make noise or leave the lock intact."}, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Strength check: d20 11 = 11 against 15. Failure.

Ari braced against the boards and shoved. The panel rattled in its frame, the iron ring clattering, but the lock held fast, and the seam did not widen by a hair. A puff of dust sifted down through the gap and hung in the light.

Brann had turned at the sound, and now he came back across the room and crouched beside the trapdoor, thumb hooked into his belt. {{c1}}"It's not going to give to muscle," he said. {{c1}}"I told you — bolted from under, or the hinge is seized solid. You'll break your back before you break that." He nodded toward the doorway. {{c1}}"And all that noise carried straight down the stairwell. If anyone was below, they heard it."

## Turn 85: I catch my breath and ask Brann what we should do next.

- trapdoor to the roof (lock): "open" before, "open" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Brann stayed crouched a moment, listening down the stairwell, then rose and dusted his knees. {{c1}}"We go down and find out," he said. {{c1}}"Quiet, one at a time, and I'll have the torch if we need it. If the courtyard's clear, we search the rest of this place for a key or a bar to pry that lid. If it isn't clear, we find whoever cut that rope and ask them what they were doing in my road." He hooked the trapdoor's ring and let the panel settle back into its frame, then moved to the doorway and looked down the stairs, his voice dropping. {{c1}}"Stay close behind. And if it comes to a fight in a stairwell, it's short work — so watch my back and I'll watch yours."

## Turn 86: Brann and I go on into a shrine, and stop just inside.

- niche behind the icon (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: The Old Fortress / New place: Shrine / Now at: Shrine

The door's rusted hinge groans as it swings wide, and the shrine beyond is dim and cold, the only light a grey shaft falling through a broken shutter high in the wall. Dust hangs in the shaft. Along the far wall, a row of stone benches faces a low altar, and behind it stands a headless figure carved in pale stone, its hands open and empty. The offering bowls before it are dry and ringed with old wax. Brann keeps the door behind them, one hand flat on the wood, and his eyes are on the floor, not the altar. {{c1}}"Mind the tiles," he says, low. {{c1}}"Some of them are cracked. I'd rather not find out what's under them."

## Turn 87: I straighten the fallen candlestick.

- niche behind the icon (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: 

The candlestick comes upright with a scrape of iron on stone, its base settling into the ring of old wax on the altar's edge. The dead wick holds no flame, and the grey shaft from the shutter falls across the empty bowls beside it. Behind Ari, the door's wood creaks as Brann shifts his weight, his eyes still fixed on the cracked tiles. {{c1}}"Leave it be," he says, not loudly. {{c1}}"Whoever set that down last didn't get to pick it up again. I'd sooner we didn't join them."

## Turn 88: I ask Brann which saint this was.

- niche behind the icon (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The question hangs in the dim air. Brann's eyes stay on the floor, but the corner of his mouth pulls. {{c1}}"No saint," he says. "No saint loses their head and goes on standing there holding out their hands." The beam of grey light catches the empty palms, the cracked stone of the neck. "Somebody left this place, and nobody came back to see what they carved. I'm not minded to be the next to find out why." He nudges the door with his shoulder, and the hinge complains. "Step where I step. One at a time, and keep to the edges of the tiles."

## Turn 89, try: I look behind the icon for a hidden niche.

- niche behind the icon (secret): "hidden" before, "found" after. Tried: "searches: found". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "wisdom", "skill": "perception", "difficulty": "moderate", "reason": "Finding a concealed niche behind the icon depends on noticing what is hidden."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Wisdom (Perception) check: d20 18 = 18 against 15. Success. / Applied state updates: 1 / New fact: A gold cup, dull with dust and chased with a ring of worn leaves, sits in a hidden niche behind the icon in the Shrine.

Cold grit slides under Ari's fingers as they work along the back of the icon's base, and then a stone shifts, a flat slab giving way with a soft scrape. Behind it is a niche the size of a loaf, and in the niche sits a gold cup. It is dull with dust and old smoke, but the metal under the grime is yellow and heavy, its bowl chased with a ring of worn leaves. Brann's boot scuffs on the tile behind, and his voice comes flat from the doorway. {{c1}}"What's that you've got hold of?"

## Turn 90: I catch my breath and ask Brann what we should do next.

- niche behind the icon (secret): "found" before, "found" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Brann crosses the floor in three careful steps, avoiding the cracked tiles, and crouches beside the niche without touching the cup. Dust coats the rim of it, and the worn leaves on the bowl catch the grey light. {{c1}}"We don't carry it out of here," he says. "Not yet. Something that's sat behind an altar this long was put there to stay put. We finish walking this place, and we leave it where it lies until we know who's owed it." He straightens, and his hand rests on the haft of his mace. {{c1}}"And I'll be watching the floor the whole way, because whoever hid that cup knew this room."

## Turn 91: Brann and I go on into a boathouse, and stop just inside.

- water gate (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Brann remembers: The padlock on the boathouse water gate has been oiled and the algae scraped away — someone has been down here recently. / New place: Fortress Boathouse
- The story set a lock: Chained water gate; The water gate to the lake; moderate

The door of the next room gave onto a wide stone ramp that sloped down toward the lake, and the smell of the water came up to meet them — cold, green, with the flat mineral tang of a quarry pool. Two longboats sat on the slip, one upright and sound, the other canted over on its side with a plank stove in and a coil of rotten rope spilling out of it. The ramp was slick with algae, and the morning light off the water threw a wavering net across the ceiling beams.

At the foot of the ramp the water gate hung just above the lake, and the chain across it was heavier than anything else in the fortress — links as thick as a wrist, run through iron rings set in the gateposts, and at the center a great square padlock with a keyhole that had been oiled. It was the only clean thing in the room.

{{c1}}"That's been looked after," Brann said, and he set his shield edge down on the ramp with a clack and crouched to look along the chain. "Somebody's been down here. Recent. The algae's scraped off the stone right where a man would stand to reach it." He glanced up at the gate and then back along the ramp toward the door. "Which means they came in by land, same as us, and they'll want to go out this way. We should be quick about what we do down here."

## Turn 92: I test whether the old boat is sound.

- water gate (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": {"kind": "ability", "ability": "intelligence", "skill": null, "difficulty": "easy", "reason": "Judging whether the canted boat's hull and planking are still sound is uncertain and a wrong call could matter."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Intelligence check: d20 8 = 8 against 10. Failure.

Ari ran a hand along the rim of the sound longboat, then pressed a boot down on the thwart and leaned weight onto it. The hull answered with a deep, hollow knock, and the boards gave a little underfoot before settling. Water had been standing in it at some point — a tide line of pale silt ringed the inside about a hand above the floor — but the seams were tight and the wood had dried sound.

{{c1}}"If you're meaning to take her out, mind the oars," Brann said from the foot of the ramp, where he'd straightened up with his shield on his arm. "Rack's behind you, and the top pair's been chewed on. Rats, or something with teeth." He tipped his chin toward the lake past the gate, and the water slapped slow against the stone beneath them. "And that gate's still shut to us. Sound boat or not, we're not going anywhere through a chain that thick without the key to it."

## Turn 93: I look at the chain on the water gate.

- water gate (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Brann remembers: The padlock on the boathouse water gate is a lake-chandler's lock with a brass plate, and the key would hang on a rin...

The chain sagged in a shallow curve between its rings, each link pitted on the underside where the damp had got at it, but the top faces were worn bright and smooth. No rust flaked from the padlock, and the keyhole held a bead of clear oil that caught the light from the water. Where the chain crossed the gate, the links had bitten into the timber and left a groove, and the wood inside the groove was pale and fresh.

{{c1}}"That's a lake-chandler's lock, that," Brann said, coming up the ramp to stand at Ari's shoulder. "Square body, brass plate on the back. The kind they sell on the docks, and the key goes on a ring with the rest of them." He crouched and set a finger against the scraped stone, then rubbed the grit between thumb and forefinger and held it up. "Fine dust. Somebody's been filing. Or cutting." He stood, and the water knocked slow against the gate beneath them. "Whatever they're hauling, they're not done hauling it."

## Turn 94, try: I ask Brann to stand back and I break the chain on the water gate with the boat hook.

- water gate (lock): "locked" before, "locked" after. Tried: "opens: unchanged". Trap: "".
- Check decision: {"check": {"kind": "ability", "ability": "strength", "skill": null, "difficulty": "hard", "reason": "Breaking a thick, oiled chain with a boat hook is uncertain and failure would leave the gate shut."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "opens", "character": "Ari"}}
- Shown: Strength check: d20 14 = 14 against 15. Failure.

The boat hook came down on the chain with a flat crack that rattled back off the ceiling beams, and the links jumped in their rings. The hook's iron tip skidded off the bright worn face of a link and turned in Ari's hands; the chain swung, groaned, and settled back into its curve. Where the hook had struck, the link showed a fresh silver scar, shallow as a fingernail's mark.

Brann had backed up the ramp to the door and stood there with his shield up, watching the gateposts rather than the chain. {{c1}}"Again, then," he said, low. "But if that padlock's been oiled and filed, the man who keeps it will hear the noise from the shore. So make the next one count." He shifted his weight onto his back foot, eyes on the gap between gate and water, where the lake lipped quietly at the stone.

## Turn 95: I catch my breath and ask Brann what we should do next.

- water gate (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: 

Brann came down the ramp a few steps, hooking his thumb under his belt and looking from the scarred link to the pale groove in the timber. {{c1}}"Two ways about it, and neither's pretty," he said. "We can keep at that chain till it gives, and hope whoever's on the shore is deaf. Or we leave it be and go back up through the rooms, see if a key's hanging somewhere in this pile that nobody thought to carry off. A chandler's lock wants a chandler's key, though, and a fortress this old would have had its own ring of them, once." He scuffed the grit with his boot heel. "There's a third way, mind. We sit quiet and see who comes to use that gate, and what they're hauling. But that means being here when they arrive, and I'd sooner choose the ground than have it chosen for me."

## Turn 96: Brann and I go on into an observatory, and stop just inside.

- star map door (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: New place: The Observatory / Now at: The Observatory

The observatory door had swollen in its frame, and Brann shouldered it open with a grunt of dust. Inside, the room was round and cold, the morning light coming through a ring of narrow windows set high in the stone, and the great bronze instrument at its center stood tilted, its brass rings green with age. A scatter of broken glass crunched underfoot, and the air smelled of old metal and bird droppings.

Brann stopped beside Ari and looked up at the ceiling, where the stone had been painted with a wheel of stars, some of them chipped away. {{c1}}"Someone's been in here," he said, low. He nodded toward the floor. "Those aren't all old footprints."

## Turn 97: I turn the old brass telescope a little.

- star map door (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The bronze instrument turned with a low grinding sound that seemed to come up through the floor, and the dust on its rings shivered loose in a thin fall. Its long barrel swung a few degrees toward one of the high windows, and the morning light caught the glass at the far end, throwing a pale disc of brightness onto the wall opposite. The rings kept turning a moment after the barrel stopped, like something settling.

Brann crouched by the footprints, one hand flat on the stone. {{c1}}"These are fresh," he said. "Boots, not bare feet, and they came in from the west door and stopped right about here." He straightened, following the line of the barrel with his eyes. {{c1}}"Whoever it was, they stood where you're standing now."

## Turn 98: I look up at the cracked dome.

- star map door (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: 

The dome overhead was a patchwork of stone and plaster, its painted stars flaking away in long curls. Near the crown a whole section of the wheel had fallen out, and the gap showed bare grey masonry behind it, with a few pale feathers caught in the crack and a thin thread of daylight that had no business being there. Below the gap, a scatter of small pale fragments lay on the floor where they had come down.

Brann straightened from the footprints and tipped his head back to follow Ari's gaze, then let out a short breath through his nose. {{c1}}"That gap's been open a while. Not our visitor's doing, then." He turned back to the floor, stepping carefully around the broken glass toward the west door. {{c1}}"But I'd still like to know who else has been in this fortress, and whether they're still in it. Boots that fresh don't walk out of a place and leave it empty. There's a door behind us and one ahead, and I mean to check both before we settle anywhere."

## Turn 99, try: I press along the painted star map, searching for a concealed door.

- star map door (secret): "hidden" before, "found" after. Tried: "searches: found". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": "investigation", "difficulty": "hard", "reason": "Finding a hidden door in the star map is uncertain and failing would leave the vault undiscovered."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Intelligence (Investigation) check: d20 18 = 18 against 15. Success. / Applied state updates: 2

Ari's fingers moved along the painted wheel, past the flaking stars, and the plaster under the palm gave a fraction more than the rest. Down near the base of the wall, where the star map ran into a low band of painted constellation marks, a hairline seam ran with the wall's own courses, and two of the stars were not painted at all but set as small brass studs, dull and warm from the morning light. The seam gave a faint click when the pressure shifted.

Brann came up behind, one hand still on the doorframe. {{c1}}"I'll be damned," he said quietly, and then, flatter, {{c1}}"That's not the door our visitor used. They walked in through the west and stopped at the instrument." He crouched, squinting at the seam, and his voice dropped. {{c1}}"Which means either they never found this, or they didn't want to be seen going in."

## Turn 100: I catch my breath and ask Brann what we should do next.

- star map door (secret): "found" before, "found" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1

Brann stayed crouched a moment longer, thumb rubbing at one of the brass studs, then rose and wiped his hand on his coat. {{c1}}"Two ways to read it," he said. "We press these and see what's behind that wall, or we leave it shut and clear the west door first, so nothing walks up behind us while we're poking at a hole." He glanced toward the doorway they had come through, then back at the seam. {{c1}}"I've had my back turned on a room before. Didn't much care for how it ended." He stepped to the side of the wall, out of the line of the seam, and settled his weight, waiting.
