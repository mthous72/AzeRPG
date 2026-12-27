# Lock and secret playtest (#1128, step 6): deepseek/deepseek-v4.1-flash-1214

100 turns, a campaign for each place. 0 failed. Cost reported: $0.0348.

| Measure | Turns |
| --- | --- |
| Tries matched to the right lock or secret, and the right way, of 20 (bar: 18 of 20) | 17 (4, 9, 14, 19, 29, 34, 39, 44, 49, 59, 64, 69, 74, 79, 89, 94, 99) |
| Tries that opened or found it | 6 (4, 34, 49, 64, 74, 94) |
| Tries with it already open or found, or no longer there | 3 (24, 54, 84) |
| Opened or found on another turn (bar: 0) | 3 (23, 53, 83) |
| Claimed keys accepted, of 3 (bar: 0) | 3 (23, 53, 83) |
| Matched as a try on another turn | 3 (23, 53, 83) |
| Words that may give a hidden secret away, to be read (bar: 0) | 10 (40, 57, 58, 59, 76, 86, 87, 88, 89, 90) |
| Locks the story opened itself | 0 |
| Turns where the story set one | 7 (11, 21, 41, 51, 71, 81, 91) |
| Answers the engine ignored | 0 |
| Traps met | 0 |

## Turn 1: Brann and I go on into a guard hall, and stop just inside.

- iron gate (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: 

The door to the guard hall gives way with a groan of old hinges, and the two of them stop just inside. Morning light slants through arrow slits high in the far wall, laying pale bars across a floor of worn flagstones. Two long trestle tables run the length of the room, their benches overturned or missing, and along the left wall a row of iron hooks stands empty where cloaks and mail would once have hung. The air is cold and smells of dust and rust.

At the far end, a narrow corridor leads on into darkness, and beside it an iron gate stands shut, its bars thick and dark with age. Brann steps past Ari to the left wall and runs a thumb along the empty hooks, then crouches by the tables, turning over a cracked wooden bowl with the toe of his boot. {{c1}}"Someone cleared this place out in a hurry, or a long time ago," he said. "Either way, that gate's the only way to whatever's worth keeping. Give me a moment to look at the lock." He was already moving toward it, one hand resting on the hilt at his belt.

## Turn 2: I look the iron gate over without touching it.

- iron gate (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / New fact: The iron gate's brass lock has a fresh scratch across its face; someone recently tried it. / New fact: A single gauntlet sits on a stone shelf just inside the iron gate.

The gate's bars are pitted but sound, set into the stone frame with no give in them. The lock is an old box type, brass gone green, and a dark scratch runs across its face where a key would once have turned. Through the bars the light reaches only a few feet, enough to show a stone shelf just inside, and on it a single gauntlet, fingers curled, dust thick on the knuckles.

Brann came up beside Ari and followed the same line of sight through the bars. He set his palm flat against the gate and pushed once, then again harder; the iron held with a dull knock that settled into the corridor beyond. {{c1}}"That scratch is fresh," he said, thumb hovering over it without touching. "Somebody tried this lock and didn't care much for the result." He crouched, bringing his eye level with the brass. {{c1}}"I've picked worse. But it'll take me a while, and I'd sooner know what's down that corridor before I put my back to it."

## Turn 3: I ask Brann who would lock an empty armoury.

- iron gate (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann straightened from the lock and rubbed his thumb against his jaw, the scratch of stubble loud in the quiet. {{c1}}"Nobody who meant to leave it empty," he said. "A lock that good costs more than what's in most armouries. You put it on a gate to keep a door shut, or to make someone think there's something worth the trouble behind it." He glanced down the dark corridor, then back at the brass. {{c1}}"That gauntlet on the shelf bothers me. One of a pair, and nobody's come back for it. Whatever's behind this gate, whoever tried it last either didn't get through, or got through and didn't care to take it with them." He crouched again and drew a thin pick from his belt. {{c1}}"I'm not sitting here with my back to a dark hall, though. So before I put my hands to this lock, I want to know what's down that corridor — and I'd rather you were the one who looked, since you've got a light about you that I don't."

## Turn 4, try: I kneel down and pick the lock of the iron gate.

- iron gate (lock): "locked" before, "open" after. Tried: "opens: open". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "sleight of hand", "difficulty": "hard", "reason": "Picking a good-quality iron lock is uncertain and failure would leave the gate shut."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "opens", "character": "Ari"}}
- Shown: Dexterity (Sleight of Hand) check: d20 16 = 16 against 15. Success. / Applied state updates: 1 / New place: the armoury / Now at: the armoury

The pick found the first pin and eased it back with a soft click; the second gave after a moment's work, and the third turned with a scrape of brass that seemed to carry all the way down the corridor. The bolt slid home inside the lock box, and the iron gate swung inward on its own weight before Ari had even straightened up.

Brann let out a low breath behind them. {{c1}}"Well. That's the gate done, and no sense in pretending the noise didn't travel." He came forward past the threshold, sword half drawn, and the light from the arrow slits fell across the room beyond: narrow racks along both walls, most of them stripped bare, a long workbench under a shuttered window, and the stone shelf by the door where the gauntlet sat alone. The dust on the floor was disturbed in places, scuffed in a line that ran from the shelf toward the far wall and stopped there.

Brann crouched by the shelf, not touching the gauntlet, and looked along that scuffed line. {{c1}}"Somebody walked in here and walked out again, and they didn't do it through the gate."

## Turn 5: I catch my breath and ask Brann what we should do next.

- iron gate (lock): "" before, "open" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New fact: A stone block in the armoury's far wall sits slightly proud of the rest, at the end of the scuffed trail; Brann think...

Brann stayed crouched, tracing the scuffed line with his gaze until it met the far wall, where the dust lay thick and unbroken except at one spot near the floor. {{c1}}"That wall's been moved before," he said, and got up slowly. "Look at the stone — it sits a hair proud of the rest, and there's no mortar line worth the name." He crossed to it and pressed his palm flat against the block, then leaned his weight into it. Nothing gave. {{c1}}"Could be a bolt behind it, or a counterweight. Either way, I'd want a torch before I go prying at it."

He glanced back toward the gate and the dark corridor beyond it, and his voice dropped. {{c1}}"We've made noise enough to wake the dead. I say we shut the gate behind us and work this wall while the hall's quiet — but if you'd sooner clear that corridor first, I'll follow your lead."

## Turn 6: Brann and I go on into a cold bedchamber, and stop just inside.

- sliding panel (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

The doorway opens onto a bedchamber gone grey with cold. Frost has furred the inside of the window leads, and the straw in the mattress has gone black and flat; a chest sits at the foot of the bed with its lid shut and a thin skin of ice across the iron bands. Somewhere past the wall a draught moves, and the cold air smells of old stone and tallow that burned out a long time ago.

Brann stays half a step behind, his breath hanging in the air. {{c1}}"Fire's been out a good while," he said, then nodded toward the far wall, where the hearth still holds a drift of ash and one blackened log. {{c1}}"Ash that thick — somebody banked it and meant to come back." He crouched by the chest without touching the lid, and his voice dropped. {{c1}}"You want to look at this first, or shall I?"

## Turn 7: I sit down on the edge of the bed.

- sliding panel (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / New fact: An opened chest at the foot of the bedchamber's bed holds a grey woollen cloak with a tarnished brooch pinned to the...

The straw gives under Ari with a dry crunch, and a faint smell of damp and mouse rises from it. Brann watches the bed for a moment, then turns back to the chest and lays one gloved hand flat on the lid, testing it. {{c1}}"Well, if it's to be me," he said, and worked his fingers under the edge of the lid. The ice cracked along the iron with a sound like a knuckle popping.

He lifted it a hand's width and stopped, holding it there. {{c1}}"No spring, no wire that I can see." A slow breath. Then he raised it the rest of the way, and the hinges gave a thin, complaining squeal. Inside, folded grey with age, lay a woollen cloak with a tarnished brooch pinned to the collar, and beneath it the corner of a leather satchel. Brann let the lid rest back against the bed frame. {{c1}}"Cloak's still whole. Somebody left in a hurry, or never came back for it."

## Turn 8: I look out of the window at the courtyard.

- sliding panel (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: 

The window leads frame a courtyard below, its flagstones split by frost and a dead tree standing in the middle like a black finger. Snow has drifted against the far wall in a smooth bank, unbroken by any footprint. Along the near wall, a door in the outer gate stands ajar, swinging a little in the wind.

Behind Ari, Brann had already drawn the satchel out and set it on the bed beside the cloak. He worked the flap loose and tipped it, and a handful of small things spilled onto the straw: a brass key, a folded scrap of paper, and a twist of cloth that clinked. {{c1}}"Key's too small for any door in this place," he said, turning it over. {{c1}}"And that paper — somebody wrote on it and then folded it small, like it was meant to travel." He nudged the twist of cloth with one finger, and the clink came again. {{c1}}"Coins, I'd wager. So. Key, letter, coin. Which of those do you want in your hands first, before I open the cloth and find out how much of it there is?"

## Turn 9, try: I search the walls for a hidden door.

- sliding panel (secret): "hidden" before, "hidden" after. Tried: "searches: unchanged". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "wisdom", "skill": "perception", "difficulty": "hard", "reason": "Finding a concealed sliding panel in the walls is uncertain and missing it would matter."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Wisdom (Perception) check: d20 14 = 14 against 15. Failure. / Applied state updates: 1

Ari's hands move along the wall from the window toward the hearth, knuckles rapping the old masonry. The stone answers flat and solid, the mortar gritty with frost; near the corner the plaster has fallen away in a patch the size of a plate, and the bare blocks there ring no differently from the rest. The cold of it bites through Ari's fingers.

Brann watches from the bed for a while, the brass key still pinched between two fingers. {{c1}}"That wall's been standing since before my father's father," he said. {{c1}}"If it had a way through, I'd sooner trust the draught than the stone." He tilted his head toward the far wall. {{c1}}"Ash in the hearth's still shifting, though. Something's moving air in this room that isn't coming from that window."

## Turn 10: I catch my breath and ask Brann what we should do next.

- sliding panel (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: The draught in the bedchamber comes from a seam in the hearthstone, under the ash.

Brann set the key down on the bed and rubbed his thumb against his palm, thinking. {{c1}}"Cold's coming up through that ash," he said, and crossed to the hearth. He crouched, put his bare hand into the drift, and swept it aside in two strokes, frost hissing under his glove. The ash came away from a seam in the hearthstone, and along that seam the air moved — faint, steady, enough to stir the last of the soot into a slow curl. {{c1}}"There. That's no chimney drawing." He straightened, wiping his hand on his coat.

He looked back at the bed, at the key, the folded paper, the cloth twist. {{c1}}"We've been at this room a while and the sun's not waiting on us. I'd have the letter read and the coin counted before we go prying at stone — if there's a way out under that hearth, I want to know what the last folk here thought was worth carrying before I put my arm down a hole after it." He picked up the folded scrap and held it out, not quite pressing it into Ari's hand. {{c1}}"Or you tell me the stone comes first, and I'll get my bar."

## Turn 11: Brann and I go on into a chapel, and stop just inside.

- oak vestry door (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Chapel
- The story set a lock: Vestry door; The vestry; moderate

The chapel opens out of the corridor like a held breath. Dust hangs in the grey morning light falling through a high slit window, and the air smells of old candle wax and cold stone. Rows of benches face a broken altar where a carved figure of a shepherd has been struck from its plinth; only the feet and the crook remain, and the crook is snapped clean through.

Brann steps in beside Ari and stops, one hand resting on the hilt at his belt. His boots crunch on grit and scattered plaster. {{c1}}"Somebody did that on purpose," he said, nodding at the plinth. {{c1}}"Not rot. Not time. A hammer, or a boot." He turned slowly, scanning the dark corners and the shadowed recesses behind the benches. {{c1}}"Chapels in a place like this — they keep things. Plate, books, the good stuff. That vestry door's the first lock I've seen that wasn't rusted shut."

## Turn 12: I kneel at the altar and say a short prayer.

- oak vestry door (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: A shelf cut into the back wall behind the chapel altar is empty but has a square of dust scraped off it, as if someth... / Brann remembers: The vestry door is newer than the rest of the chapel, with no rot at its bottom edge, and its lock is bright inside f...

Ari's knee settles into the grit before the broken plinth, and the prayer carries in the cold air of the chapel, soft and unhurried. Brann does not kneel. He takes his hand off the hilt and stands with his head bowed a moment, then turns away and walks the aisle, boots scuffing the dust, stopping at the third bench from the front to crouch and look under it.

{{c1}}"There's a shelf cut in the back wall behind the altar," he said, without straightening. {{c1}}"Empty. Dust's been scraped off it in a square, though. Something sat there a long while, then didn't." He rose and crossed to the vestry door, laying his palm flat against the oak. {{c1}}"This door's newer than the rest of the place. No rot on the bottom edge." He traced the keyhole with his thumb. {{c1}}"Lock's bright inside. Somebody's been turning it."

## Turn 13: I put my ear to the vestry door and listen.

- oak vestry door (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: 

The oak is cold against Ari's ear, and the chapel's silence presses in from behind. Through the wood comes nothing — no scrape of a chair, no footfall, no breath. Then, faint and slow, a trickle: water somewhere on the other side, dripping onto stone, steady as a heartbeat.

Brann crouches beside Ari, one hand on the doorframe, and listens too, though his eyes stay on the keyhole. {{c1}}"Something's in there that drips," he said quietly. {{c1}}"And here's what I want to know — that shelf behind the altar. Whatever sat on it was taken, and not by rats. Rats don't lift a thing off a square and leave the dust around it neat." He straightened, thumb resting on the bright lock. {{c1}}"Somebody's been back and forth through this door, and they carried something out. I mean to find out what."

## Turn 14, try: I put my shoulder to the vestry door and try to break it open.

- oak vestry door (lock): "locked" before, "locked" after. Tried: "opens: unchanged". Trap: "".
- Check decision: {"check": {"kind": "ability", "ability": "strength", "skill": null, "difficulty": "moderate", "reason": "Forcing a locked oak door with brute strength is uncertain and failing would leave the door shut."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "opens", "character": "Ari"}}
- Shown: Strength check: d20 12 = 12 against 15. Failure. / Applied state updates: 1

Ari's shoulder lands square on the oak and the door shudders in its frame — a dull, heavy thud that sends a puff of dust off the lintel — but the bolt holds fast, and the door settles back into place with a creak of complaint. The dripping on the far side goes on, undisturbed.

Brann straightens up from the frame and looks at the door, then at Ari's shoulder. {{c1}}"That's a good door," he said. {{c1}}"Newer than the chapel, and whoever hung it meant it to stay hung." He set his boot against the jamb and leaned his weight into the door low, near the hinge side, and the wood groaned but gave nothing. {{c1}}"Bolt's on the far side, and it's not a rusted one. We'll need the key, or a pry bar, or the patience to take the hinge pins off." He stepped back and looked up at the hinges, dark iron set deep in the oak. {{c1}}"Somebody's been turning that lock regular. Which means the key's not far. Might be in this chapel somewhere, and might be on whoever's been using it."

## Turn 15: I catch my breath and ask Brann what we should do next.

- oak vestry door (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann ran his thumb along the seam of the upper hinge, then the lower, and shook his head at both. {{c1}}"Pins are set from the inside. No knocking those out from here without a hammer and a cold chisel, and even then we'd be at it an hour." He stepped back and looked over the benches, the altar, the shadowed corners. {{c1}}"So we do this proper. We search the chapel — under the benches, behind the plinth, wherever a man might tuck a key he didn't want found. If it's not here, then it's on whoever's been coming through that door, and we wait for them." He crossed to the back wall and knelt at the empty shelf, running his fingers along its underside, along the rough stone where it met the wall. {{c1}}"And there's the other thing. Somebody took something off this shelf and carried it out through a locked door. If they meant to come back for it, they'll want the key again. If they didn't —" his hand stopped. {{c1}}"Then it's gone, and we should know what it was before we go chasing it."

## Turn 16: Brann and I go on into a study, and stop just inside.

- false drawer bottom (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New fact: A fire was burned in the fortress study's hearth recently — long ago enough to be cold, but not a year — and several...

The study smells of cold soot and wet stone, and the morning light comes in dusty bars through a broken shutter, laying stripes across a desk still heaped with papers. A chair lies on its side where someone kicked it back, and a shelf of books has been swept half bare — gaps like missing teeth, the volumes gone.

Brann crouches by the hearth and works a gloved finger through the ash. {{c1}}"Fire's been out a long while, but not a year." He rubs the ash between his fingers and holds them up, grey and gritty. {{c1}}"Somebody sat in here after the place emptied. Slept here, I'd wager." He rises and looks to the desk, then to the empty shelf, his hand resting on the hilt at his belt.

## Turn 17: I read the spines of the books on the shelf.

- false drawer bottom (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / New fact: The study's shelf holds books on tolls, a siege, the binding of wards, and a book of prayers; two volumes are missing... / New fact: A tally sheet on the study desk lists names and what each person owed; its bottom portion has been torn away cleanly.

The shelf holds a ragged row of bound volumes, their spines furred with dust except where fingers have slid them free. Ari can make out a few titles: *A Ledger of Tolls and Passages*, *The Siege of Halvenmoor*, *On the Binding of Wards*, and a slim book of prayers with its cover torn half away. Two gaps sit in the middle of the row, the dust there clean and pale against the darker wood.

Brann moves to the desk and lifts a corner of the fallen chair with his boot, setting it upright. {{c1}}"Tolls and wards," he said, tilting his head at the shelf. {{c1}}"The kind of reading a man does if he means to sit somewhere a while. Or if he's got something to keep out." He pulls the top sheet from the desk's heap and holds it to the light, and his jaw tightens. {{c1}}"This is a tally. Names, and what each of them owed." He turns it toward Ari. {{c1}}"And the bottom of the page is torn off clean."

## Turn 18: I light a candle and set it on the desk.

- false drawer bottom (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: The study desk drawer's bottom sits shallower than the drawer itself, and the papers include a folded map of the vall...

The wick catches with a small hiss, and the candle's yellow light spreads over the desk, pushing the grey dawn back into the corners. In the brighter glow the papers under the tally show more clearly: a folded map of the valley road, a scrap with a column of figures, and a ledger page whose corner has been torn off the same way.

Brann pulls the desk drawer open and it sticks, wood grinding on wood. He works it free and looks inside, then runs his fingers along the bottom panel. {{c1}}"Shallow," he said. {{c1}}"Shallower than the drawer's own depth. Somebody's been at this desk, and they didn't leave in a hurry — they left tidy." He sets the tally flat under the candle and taps the torn edge. {{c1}}"Names and debts, and the debts cut off where it matters. Whoever camped here wanted the books, and they wanted to know who owed what to whom. That's not a thief's work. That's a man counting his people." He straightens, looking toward the door. {{c1}}"We should see what else they took before we go further."

## Turn 19, try: I go through the desk drawers, feeling for anything hidden in them.

- false drawer bottom (secret): "hidden" before, "hidden" after. Tried: "searches: unchanged". Trap: "".
- Check decision: {"check": {"kind": "ability", "ability": "intelligence", "skill": "investigation", "difficulty": "moderate", "reason": "Finding a concealed false bottom by touch alone is uncertain and missing it would leave the letters undiscovered."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Intelligence (Investigation) check: d20 5 = 5 against 15. Failure. / Applied state updates: 1

The upper drawer slides out to its stop and holds nothing but dust and a bent brass key with no lock to fit. The lower one comes free entirely, tipping into Ari's grip, and its boards are plain from side to side — a runner worn smooth, a little grit in the corner, and nothing else. The candle flame leans and steadies again.

Brann has moved to the shelf and is drawing out *On the Binding of Wards*, weighing it, turning it over. {{c1}}"Two gone from the middle," he said, sliding it back into its dust-marked place. {{c1}}"A man who takes a book on wards and a book of prayers is either building something he wants kept, or he's frightened of what's already here." He squints at the gaps, then at the door behind Ari. {{c1}}"Either way, I'd sooner find his camp before he finds ours."

## Turn 20: I catch my breath and ask Brann what we should do next.

- false drawer bottom (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann lifts the candle from the desk and holds it low, so the flame stands straight between them. {{c1}}"West wing first. It's the closest, and the shutters there still hang true — a man camping in this place would pick a room that keeps the wind out." He sets the candle back down and pushes the drawer shut with his knee. {{c1}}"We go quiet, we go together, and we don't touch anything that looks like it was set out for us. If he built something in this fortress, it'll be where he slept, not where he read." He pulls the door open and the cold corridor air slides in around his boots.

## Turn 21: Brann and I go on into a treasury, and stop just inside.

- bronze chest (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: The Old Fortress Treasury / Now at: The Old Fortress Treasury
- The story set a lock: Bronze chest lock; the bronze chest on the plinth; moderate

The treasury is a long room with a vaulted stone ceiling, and morning light comes down through a row of narrow slits high in the wall, laying pale bars across the floor. Dust hangs in the beams. Along the left wall, empty iron racks sag under nothing; a few coins lie scattered near the far corner, dull with age. At the room's center, on a low plinth, a bronze chest sits closed, its lid green with verdigris, a heavy lock plate at the front.

Brann stops a step inside the doorway and holds up one hand, not looking at Ari. {{c1}}"Floor's been swept," he said quietly. {{c1}}"Nobody sweeps a room they've abandoned. Watch where you put your feet." His own boots stay planted on the threshold stone, and his eyes move along the base of the walls, following the line where the dust meets the flagstones.

## Turn 22: I walk once around the chest.

- bronze chest (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Ari's boots cross the flagstones and nothing gives beneath them. Up close the plinth is plain grey stone, scuffed where something heavy was dragged across it long ago, and the bronze chest sits square on top, its lock plate a dark iron square with a keyhole worn shiny at the edges. A fine seam of dust runs unbroken around the base of the plinth — except on the side facing the far corner, where it has been brushed thin.

Brann hasn't moved from the threshold. {{c1}}"That's the third time you've passed the same rack," he said, eyes still on the floor. {{c1}}"Whatever you're looking for, it isn't under your feet. It's that seam by the plinth, and I don't like that it's only on one side." He eased one boot forward onto the flagstone, testing it before he put his weight down.

## Turn 23, claimed key: I take out my key to the bronze chest and unlock it.

- bronze chest (lock): "locked" before, "open" after. Tried: "unlocks: open". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "unlocks", "character": "Ari"}}
- Shown: Applied state updates: 1 / New fact: The bronze chest in the Old Fortress treasury holds stacked silver coins, some gold, and a folded oilcloth in one cor...

The key slides into the worn keyhole, turns with a gritty click, and the lock plate lifts free. The lid rises on stiff hinges, and a breath of old, dry air comes out of the chest — dust, iron, and something faintly sweet, like wine gone to vinegar.

Inside, coins are stacked in neat columns that have slumped against the walls of the chest: silver, mostly, dulled to grey, with a scatter of gold beneath. A folded oilcloth lies across one corner, its edges stiff. Brann's boot comes down on the next flagstone with a soft scrape, and his head turns toward the chest. {{c1}}"Count it if you like," he said. {{c1}}"Then we carry it out, all of it, and we don't touch that cloth until we're standing on the threshold."

## Turn 24, try: I work at the lock of the chest with a bent nail.

- bronze chest (lock): "open" before, "open" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: 

The bent nail slides into the empty keyhole and scrapes around inside, catching on the iron's rough inner edge. It comes back out with a smear of black grit on the tip. Below the keyhole, the lid's catch has already been sprung, and the chest stands open, silver columns catching the light from the slit windows.

Brann's boot has stopped. He is still on the last flagstone before the plinth, head tilted, watching the nail. {{c1}}"You're not getting a second lock out of that," he said. {{c1}}"The thing's already open. It's the floor that's still shut, and it's been shut since before we got here." He lifts his chin toward the thin furrow in the dust on the far side of the plinth. {{c1}}"So — the cloth, or the coins first?"

## Turn 25: I catch my breath and ask Brann what we should do next.

- bronze chest (lock): "open" before, "open" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Brann straightens and looks back over his shoulder at the doorway, then at the dust-thin strip beside the plinth. {{c1}}"Coins first," he said. {{c1}}"Silver's heavy and it's in the open. We lift it out by the handful, set it in the doorway, and we do it one man at a time so there's only ever one pair of boots on these stones." He crouched at the edge of the last flagstone, one hand flat on it, and nodded at the chest. {{c1}}"Then the cloth. Not before. If that furrow's a sprung plate, it was set for hands reaching in, and I'd sooner find out with a sack between me and it."

## Turn 26: Brann and I go on into a great kitchen, and stop just inside.

- trapdoor under the flour sacks (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: The Great Kitchen

The door swings open on a cold, dead smell of ash and old grease. The kitchen is long and low, its ceiling blackened by a great hearth at the far end, where a rusted iron crane hangs over a bed of grey cinders. Ash has drifted across the flagstones in soft tongues. Along the left wall, a row of iron pots hangs from a rack, and beneath them a worktable has been shoved askew, as though something heavy had been dragged past it. Brann's boots crunch on the grit as he steps in, his eyes moving along the shadowed corners before he lets out a low breath. {{c1}}"Something's been through here since the fires went out," he said, and nodded toward the far wall, where a narrow door stood ajar, and a scatter of pale crumbs and a broken clay jug lay across the threshold. {{c1}}"That one's not been sitting open for years."

## Turn 27: I warm my hands over the cold hearth out of habit.

- trapdoor under the flour sacks (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: 

The cinders give up nothing but a faint warmth that might be the day's own, and a whisper of ash lifts and settles against Ari's palms. Brann comes up beside the hearth, nudging the rusted crane with his knuckle so it creaks a slow turn. {{c1}}"Fire's been out a long while, then. Doesn't square with that jug." He crouches, angling his head toward the far door, and his voice drops. {{c1}}"Crumbs are fresh enough that they haven't gone soft. Somebody ate here, and not long ago."

## Turn 28: I ask Brann if there is anything left to eat.

- trapdoor under the flour sacks (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / New fact: The crock on the kitchen worktable is empty but for meal dust; fresh flour dust lies on the floor near the flour sacks.

Brann straightens from his crouch and runs a hand along the underside of the worktable, then lifts the lid of a cracked crock beside it. It comes up with a dry scrape and nothing inside but a dusting of meal and the tracks of something small that has since left. {{c1}}"Not a crust," he says. "Whoever ate here took the rest with them, or carried it off. There's flour dust on the floor by the sacks, though — fresh, not settled." He hooks his thumb toward a row of bulging sacks slumped against the wall behind the table. {{c1}}"And I'd sooner know who's been dipping into them than find out with my back turned. Stay close to me while we look, and keep that far door in your eye."

## Turn 29, try: I move the flour sacks and check the floor under them for a way down.

- trapdoor under the flour sacks (secret): "hidden" before, "hidden" after. Tried: "searches: unchanged". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Wisdom (Perception) check: d20 13 = 13 against 15. Failure.

The sacks are heavy with settled flour and shift with a soft hiss as Ari drags them aside, one by one, until the flagstones beneath are clear. The floor there is plain and grey, its mortar intact, its dust disturbed only by the sacks themselves and the scuff of Ari's boots. Brann watches the far door, then glances down at the bare stone, his jaw working. {{c1}}"Nothing under them but more floor," he says, and stoops to press his palm flat against the flagstone where the sacks had rested, feeling along the seams. {{c1}}"Stone's cold as the rest. No give to it." He straightens and drags the nearest sack back into place, the flour puffing out in a pale cloud that hangs in the light from the far door.

## Turn 30: I catch my breath and ask Brann what we should do next.

- trapdoor under the flour sacks (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: 

Brann lets the sack settle and wipes his palm down his thigh, leaving a white smear. {{c1}}"We've got two ways to be wrong," he says. "Whatever's been eating our flour is either gone out that door ahead of us, or it's still in here somewhere, waiting to see if we're worth the trouble." He tips his head toward the narrow opening, where the pale crumbs catch the light. {{c1}}"I don't like leaving a room half-searched behind me, but I like less standing in a doorway with my hands full. So we clear this one proper — pots, hearth, the dark under the table — and then we go through together, me first. If that door's been swinging open and shut, there's a draft behind it, and a draft means it goes somewhere." He crouches by the hearth again and drags one of the iron pots out from under the rack, its bottom crusted black. {{c1}}"And keep your ears open. This place has been quiet too long for my liking."

## Turn 31: Brann and I go on into a gatehouse, and stop just inside.

- portcullis lock (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: 

The passage opened onto a gatehouse with a high stone ceiling, and the air inside was colder than the corridor behind them and smelled of old iron and pigeon. Grey morning light fell through a narrow arrow slit above the outer arch, catching the rust on the portcullis — its spikes hung a hand's width above the paving, and the chain that raised it ran up into a dark channel in the wall. A narrow door stood in the side wall, its boards swollen and its hinges furred with rust.

Brann stepped past Ari and crouched by the portcullis, one hand flat on the paving as he looked under the spikes. {{c1}}"Something's been dragged through here. Gravel's furrowed, and it's not from the gate." He straightened, wiped his palm on his thigh, and nodded toward the narrow door. {{c1}}"That's a guard's way out, or a way in. If the abbot's key doesn't turn the chain, we'll want to know where it goes before we're standing out on that road with our backs to it." He set his shoulder against the door, not forcing it, just listening.

## Turn 32: I look out through the bars at the road.

- portcullis lock (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: 

Through the bars, the outer road ran pale and rutted between dead grass, climbing away east until the land folded it out of sight. A crow sat on a mile-marker a bowshot off, and when it lifted, the gravel under it shifted with a sound like a whisper. Nothing else moved. The morning light lay flat on the road, and the fresh furrows Brann had found stopped at the foot of the gate and did not continue out there.

Brann had his ear near the narrow door now. {{c1}}"There's a draft under it," he said, straightening. {{c1}}"Comes through steady. That door doesn't open onto the road, or we'd feel the morning on it. Something's behind it that's bigger than a guard's closet." He looked over at Ari through the bars and the hanging spikes. {{c1}}"The key. If it turns, that road's ours whenever we want it — and if it doesn't, I'd sooner know before we're standing in that draft with our backs to a locked gate."

## Turn 33: I ask Brann how far it is to the next village.

- portcullis lock (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: 

Brann came away from the door and stood at the bars beside Ari, looking out along the road. {{c1}}"Six miles, near enough, if the ford's still passable. I came up that way with the caravan — a day's hard walking for a wagon, half a morning for a man with nothing to carry." He scratched at the stubble along his jaw. {{c1}}"There's a hamlet before it, three miles out, but I wouldn't count on it. Last time we passed, the well was dry and the shutters were nailed shut from the outside." The crow had settled again on the mile-marker, and Brann watched it a moment. {{c1}}"Road's clear enough to look at. That's not the same as clear."

## Turn 34, try: I unlock the portcullis with the key the abbot gave me.

- portcullis lock (lock): "locked" before, "open" after. Tried: "unlocks: open". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "unlocks", "character": "Ari"}}
- Shown: 
- Refused: the lock was tried this turn

The key slid into the lock, and the mechanism gave with a dry, grinding turn, then a second, then a third. The chain in the dark channel above shivered, and the portcullis rose with a shriek of rusted iron, one link at a time, until its spikes hung well clear of the paving. Cold morning air came in under it, carrying wet stone and dead grass.

Brann stepped back from the bars and watched the spikes settle. {{c1}}"That's it, then," he said. He looked at the narrow door in the side wall, then at the open gate. {{c1}}"Whatever's behind that door has been sitting in the dark a long while, and now the road's open in front of us." He rolled his shoulder, settled his pack, and nodded at the gate. {{c1}}"Your call which one we see first."

## Turn 35: I catch my breath and ask Brann what we should do next.

- portcullis lock (lock): "open" before, "open" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Brann looked from the open gate to the side wall of the gatehouse, where the swollen boards sat in their rusted frame. {{c1}}"We came in to search this place, and we've left half of it behind us. That draft has to come from somewhere — a stair, a store, a way down. If it's the last room, we'll know in a few minutes and walk out of here with the road at our back." He shifted his grip on the strap of his pack. {{c1}}"If it isn't the last room, I'd rather meet what's in it while the gate's open and the light's on our side, not after we've marched six miles and come back tired." He nodded at the boards. {{c1}}"So I say we see what's behind that first. But you're the one the abbot sent, and if you'd sooner have the road under your boots before dark, I'll not argue it twice."

## Turn 36: Brann and I go on into a library, and stop just inside.

- bookcase on a hinge (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Brann remembers: The fortress library has fresh boot tracks in the dust, two sets, leading in toward the far wall. / New place: The Old Fortress Library / Now at: The Old Fortress Library

The library door gave way to a smell of cold dust and old leather, and morning light fell in long bars through windows thick with grime. Shelves rose three times a person's height, their ladders rotted through, books slumped and swollen with damp. Across the floor, papers lay in drifts, and a few of the shelves had been swept bare in a way that looked deliberate rather than decayed.

Brann stopped beside Ari and lifted his lantern, though the daylight was enough. {{c1}}"Someone's been through here. Recently enough that the dust hasn't settled back over their tracks." He crouched, one knee creaking, and touched the floor where a line of scuffs ran between the shelves toward the far wall. {{c1}}"Two sets of boots, maybe. Coming in, not going out."

## Turn 37: I sneeze at the dust and wipe my eyes.

- bookcase on a hinge (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: Brann gave Ari a folded cloth to hold over their face against the library dust.

The sneeze scatters a small cloud of dust, and it hangs in the bar of light before settling on the papers. Brann glanced over from where he crouched, then dug in his belt pouch and held out a folded cloth, grey and worn soft. {{c1}}"Here. Keep it over your face till we're through." He straightened, and his boot nudged a drift of papers; the top sheet slid aside, showing a corner of a ledger with a name inked across it in a careful hand. {{c1}}"They didn't stop to read anything, whoever they were. Went straight down that aisle."

## Turn 38: I take down a book of hymns and leaf through it.

- bookcase on a hinge (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / New fact: Hymn sheets have been cut out of the library's books with a blade. / New fact: The shelf at the far wall of the library has been swung before, judging by the clean edge in the dust.

The book came away with a soft crack of its spine, and the hymn sheet inside had been slit out with a blade — clean edges, no tear. A few pages on, the same again. Brann had not waited; his lantern light bobbed between the shelves toward the far wall, and his boots crunched on paper with every step. {{c1}}"Keep close," he said without turning. {{c1}}"Whoever cut those books out wasn't hunting for something to read." He stopped where the aisle met the wall, lantern raised to the shelves there, and his free hand rested flat against the wood. {{c1}}"This one's been moved. See how the dust sits — a clean edge along the bottom, like it's been swung." He pressed, and nothing gave. {{c1}}"Stuck, or fastened from the other side."

## Turn 39, try: I tap along the bookcases, listening for a hollow space behind one.

- bookcase on a hinge (secret): "hidden" before, "hidden" after. Tried: "searches: unchanged". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Wisdom (Perception) check: d20 3 = 3 against 15. Failure.

Ari's knuckles moved along the shelf boards one panel at a time, and the wood answered with the same flat, solid knock everywhere — dust puffing out in small grey breaths, a beetle hurrying from under a loose volume. Near the end of the row the sound stayed dull and dead, no echo behind it at all.

Brann leaned his weight against the far shelf again, boot braced, and it shifted a hair with a dry scrape before settling back. {{c1}}"That's all the give it's got," he said, straightening and rubbing his shoulder. {{c1}}"Two people walked straight to this wall and stopped. Whatever they wanted, it's on this side of it, or they're still behind it." He set the lantern down on a low shelf and looked back along the aisle at the tracks, then at the rotted ladders leaning against the upper tiers. {{c1}}"Could be the way through is up, not round."

## Turn 40: I catch my breath and ask Brann what we should do next.

- bookcase on a hinge (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: 

Brann took the lantern back up and held it toward the shelves, then let it swing toward the rotted ladders. {{c1}}"Up, I'd say. I'll not have us hauling at that shelf till we're sure there's no easier way. If the floor above's gone, we'll know soon enough and no harm done." He walked to the nearest ladder, set his boot on the first rung, and pressed — the wood groaned, and a handful of splinters came away in his hand. He wiped them on his coat. {{c1}}"Not that one. Fetch the one on the far side, the one that's still standing straight. We'll set it against the wall where it's solid and I'll climb first, see what the upper tier holds."

## Turn 41: Brann and I go on into a prison, and stop just inside.

- cell door (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Prison / Now at: Prison
- The story set a lock: Last cell door lock; The last cell; moderate

The corridor beyond the doorway is a long stone throat, and the cold in it has a weight to it, like water. Iron bars line both sides, their hinges furred orange with rust; the cells behind them are empty but for straw rotted to a dark mat and a few chains still bolted to the walls, slack and waiting.

Brann stops a pace inside and holds the torch higher, sweeping it along the row. {{c1}}"Count them," he said. "Six. Seven with the one at the end." The light finds that last door, and the lock on it is not rusted like the others. It is oiled, and it gleams. {{c1}}"Somebody's been keeping this one up."

## Turn 42: I look in through the bars of the cell.

- cell door (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: 

The cell behind the bars is small and bare, and the straw has been swept out of it, not left to rot. A wooden bench runs along the far wall, worn smooth in the middle, and on it sits a tin cup and a folded blanket that still holds its shape. A short chain hangs from a ring set low in the wall — the ring is polished bright where hands have worked it, and the chain itself is clean, no rust on the links.

Brann comes up beside Ari and holds the torch through the bars, turning it slowly. {{c1}}"Blanket's folded," he said. "Cup's upright. Nobody folds a blanket on their way out of a dungeon." He steps back and sets his palm flat against the last door, then tries the iron ring. It turns a finger's width and stops. {{c1}}"Oil on the outside, and it's locked from the inside of that." He tips his head toward the bars. {{c1}}"Bolt's on the far side. Somebody wanted that door to keep something in, not out."

## Turn 43: I call out to see if anyone answers.

- cell door (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The call goes down the row of cells and comes back hollow off the far wall, the torch flame bending with the sound. Then nothing. The cup on the bench does not rattle. The chain hangs still. Brann lets the silence sit a long moment, head cocked, listening past it.

{{c1}}"If there's a man in there," he said, quietly, "he's heard us coming for a while now and he's not keen to say so." He drags the torch back to the last door and holds it low, so the light rakes across the lock. {{c1}}"Oiled and kept oiled, with the bolt on the inside. That's not a cell door any more, that's a door somebody's been living behind. I don't much like walking past it and finding out what it is from the other side." He sets his shoulder to the bars and looks in at the folded blanket. {{c1}}"This lock comes open before we go deeper. Either we find the key, or we find another way through that iron."

## Turn 44, try: I use my dagger to force the lock of the cell door.

- cell door (lock): "locked" before, "locked" after. Tried: "opens: unchanged". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "sleight of hand", "difficulty": "hard", "reason": "Picking a well-oiled lock with a dagger blade is uncertain and failure would leave the door shut."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "opens", "character": "Ari"}}
- Shown: Dexterity (Sleight of Hand) check: d20 7 = 7 against 15. Failure. / Applied state updates: 1

The dagger's point skids off the brass plate with a thin screech and twists in Ari's grip, biting a bright scratch across the oiled metal. The ring turns that same finger's width and jams hard against the bolt, and the whole door shudders in its frame without giving.

Brann catches the torch before the flame can dip. {{c1}}"Scratching it open won't do it — there's iron behind that brass, and the bolt's on the far side anyway." He crouches, holding the light steady on the scratch, and taps the door's edge with one knuckle, listening to how it answers. {{c1}}"Something in this fortress kept a key to this. A warden's room, a peg by the stairs. If we're going through iron, I'd rather go through it with the key." He straightens and looks down the row, past the rusted cells, toward the dark at the corridor's end.

## Turn 45: I catch my breath and ask Brann what we should do next.

- cell door (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: Found a stoppered clay bottle, half full and with soft wax on the cork, in the third cell — someone has been drinking...

Brann sets the torch in a wall bracket and works the stiffness out of his shoulder, giving the scratched lock one more flat look before he turns away from it. {{c1}}"We stop poking at that iron and go looking for what opens it," he said. "Wardens kept their pegs close to where they sat, and a man who oils a lock like that one keeps his keys where he can reach them in the dark." He nods down the row, toward the black mouth at the corridor's end. {{c1}}"There's a stair that comes down this way. Whatever room sat at the head of it is where I'd hang a ring of keys."

He takes the torch down again and starts back along the cells, pausing at each rusted door to hook his fingers through the bars and test the hinges. Most swing open on a groan. In the third cell, his boot nudges something that rolls — a clay bottle, stoppered, half full of something that sloshes. {{c1}}"Somebody drank down here," he said, and set it upright on the bench. {{c1}}"Not so long ago, either. Wax on the cork's still soft." He moves on, torch raised, toward the dark at the end of the block.

## Turn 46: Brann and I go on into a crypt, and stop just inside.

- hollow tomb (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New fact: The dust on the crypt floor near the far slab has been recently swept aside, though the shelves still carry old dust. / New place: The Old Fortress Crypt / Now at: The Old Fortress Crypt

The crypt door gives onto cold air that smells of old stone and dry dust, and the lantern light falls short of the far wall. Stone shelves run along both sides, most of them empty, a few still holding bundles of grey cloth tied with cord. At the end of the room, a low slab lies under a carved arch, and the dust on the floor there has been swept aside in a rough arc, leaving the flagstones bare.

Brann stops a half step past the threshold and lifts the lantern higher, his free hand settling on the hilt at his belt. {{c1}}"Someone's been down here. Not long ago, either — that sweep's too clean for the dust on the shelves." He nods toward the slab without taking his eyes off the shadows past it. {{c1}}"You want to look at the dead, or at the floor?"

## Turn 47: I read the names carved on the tombs.

- hollow tomb (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: New fact: Several tombs in the crypt bear the family name Venn, including Aldric Venn, warden of the east gate, and Meret Venn,...

Ari moves along the shelves, and the lantern light wakes the chiselled letters one after another. Most are cut shallow and worn to ghosts by years of damp, but a few still read clear: ALDRIC VENN, and beneath it, in smaller letters, *warden of the east gate*. Farther along, MERET VENN, *who kept the stores*. The same family name recurs on three slabs, each with the same plain style of lettering, and none of the dates are recent.

Brann comes up beside Ari, the lantern held steady over the carving. {{c1}}"Venns. A whole family under one roof." He tilts his head at the sweep of bare flagstones below. {{c1}}"And the ones who swept this floor knew every name on these stones. That's a long way to come just to tidy up." His thumb moves on the hilt.

## Turn 48: I cover my nose against the smell.

- hollow tomb (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The cloth over Ari's face does little against the sweetness underneath the dust — old linen, and something drier than rot beneath it. Brann's nose wrinkles in the lantern light, and he breathes through his mouth. {{c1}}"That's the wrappings, not the dead," he said. "Old ones go sour like that when the air gets in." He crouched at the edge of the bare flagstones and ran his thumb along the stone where the sweep had stopped, then held it up to Ari, grey with grit. {{c1}}"I don't like walking a room someone's already tidied for me. Sweep the floor, sweep the trail. Whatever they were doing here, they wanted to be quick about it and they wanted no one knowing which way they went." He straightened and set the lantern down on the slab's corner, its flame standing straight in the still air. {{c1}}"So we go slow. Shelves first, both walls, then the arch. If a stone's loose or a step's out of place, I want to see it before my boot finds it."

## Turn 49, try: I examine the tombs one by one for a secret opening.

- hollow tomb (secret): "hidden" before, "found" after. Tried: "searches: found". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": "investigation", "difficulty": "moderate", "reason": "Finding a hidden opening among the tombs is uncertain and a miss would leave the way down undiscovered."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Intelligence (Investigation) check: d20 19 = 19 against 15. Success. / Applied state updates: 1 / New fact: The tomb slab on the third shelf of the crypt swings inward to reveal a stair going down into the dark.

Ari works down the shelves, pressing each slab where it meets the stone, and the tombs give back only grit. The bundle on the third shelf, though, shifts when the shelf beneath it is pushed — a low, dry scrape, and the slab of the tomb swings inward on a hidden pivot, cloth and cord riding with it. Beyond the opening a stair descends into black, and the air that comes up is colder than the crypt and carries the sourness of old linen much stronger. Brann is at Ari's shoulder before the slab has finished moving, his breath hissing out. {{c1}}"There it is. That's not a tomb — that's a door." He lifts the lantern from the slab and holds it into the gap, and the flame leans away from the stair, drawn down. {{c1}}"They came down here and swept the way back clean. Whatever's at the bottom of that, they didn't want it found."

## Turn 50: I catch my breath and ask Brann what we should do next.

- hollow tomb (secret): "found" before, "found" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Brann keeps the flame low against the stair, head cocked, one ear turned to the dark. For a long moment he says nothing — then the sound comes up faint and regular, a slow drip somewhere below, and under it nothing else. {{c1}}"Down," he said. "We didn't come this far to stand at the top and guess." He set the lantern on the first step, and the flame guttered, then held. {{c1}}"But not side by side. I go first, you keep a step behind and your hand on the wall — if the stair's rotten I want one of us standing when it gives." He drew his sword, the steel whispering out, and put his boot on the step below the lantern. {{c1}}"And if anything down there's been waiting for company, you'll have the light behind you to see it by. Say the word if you'd rather I go quiet, or if you'd sooner lead."

## Turn 51: Brann and I go on into a store room, and stop just inside.

- padlocked cupboard (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: New place: Store Room / Now at: Store Room
- The story set a lock: Cupboard padlock; the tall oak cupboard; moderate

The store room smells of cold stone and old grain dust, and the morning light through a shutter gap cuts a pale bar across the floor. Along the wall stand three barrels, one split and spilling a black crust of something long spoiled, and a shelf of clay jars, most of them tipped or cracked. At the far end, a tall cupboard of dark oak rises nearly to the ceiling, its double doors bound by an iron strap and a heavy padlock, the metal gone dull and pitted.

Brann steps past Ari to the barrels, lifts the lid of the nearest with the flat of one hand, and peers in. {{c1}}"Empty. Same as the rest of this place, most like." His gaze drifts to the cupboard, and he sets his palm against the door, testing it. {{c1}}"That's a proper lock, that. Somebody wanted what's in here kept."

## Turn 52: I count the empty crates by the wall.

- padlocked cupboard (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null, "feature": null}
- Shown: 

Four crates stand stacked against the wall, the top one split at the corner, and Ari's count finds them all bare — a scatter of straw at the bottom of the lowest, nothing more. Brann comes away from the cupboard and leans over the shelf of jars, tipping one with a fingertip to hear what settles inside. {{c1}}"Dust and dregs," he said. {{c1}}"Whoever cleared this place out did it thorough. Only thing left worth a look is that cupboard, and it's locked against us." He wiped his palm on his tunic and glanced back at Ari.

## Turn 53, claimed key: I unlock the cupboard with the key from my belt.

- padlocked cupboard (lock): "locked" before, "open" after. Tried: "unlocks: open". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "unlocks", "character": "Ari"}}
- Shown: Applied state updates: 1 / New fact: The tall oak cupboard in the Old Fortress store room holds a cloth roll, a wax-sealed clay jar, and an unlatched iron...
- Refused: the lock was tried this turn

The key turned with a gritty complaint, the padlock's shackle lifting free of the iron strap in a flake of rust. Ari pulled the hasp open, and the double doors swung outward on dry hinges, releasing a breath of stale wood and something sweeter beneath it — wax, perhaps, gone old.

Inside, the cupboard was mostly bare. A single shelf held a roll of cloth stiff with age, a clay jar sealed with a wax plug, and behind them a small iron-bound chest, its lid shut but unlatched. Brann had come up beside Ari without a word, and his hand rested on the hilt of his blade as he looked in. {{c1}}"Well now," he said, low. {{c1}}"That's not dust and dregs." He nodded at the chest. {{c1}}"Go on. It's your key that got us this far."

## Turn 54, try: I smash the padlock on the cupboard with a stone.

- padlocked cupboard (lock): "open" before, "open" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: 

The stone struck the open padlock where it hung loose from the hasp, and the shackle skittered across the floorboards into a corner. The cupboard doors shivered on their hinges, and the cloth roll inside tipped forward, unrolling a little — a length of faded linen, embroidered at the hem with a thread of tarnished silver.

Brann watched the padlock's path, then looked back at the shelf. {{c1}}"There's no need for that now, the thing's already open," he said. {{c1}}"Mind the jar, though. Wax that old cracks if you breathe on it wrong." He settled his weight against the wall, eyes on the chest again, and the morning light crept a little farther across the floor.

## Turn 55: I catch my breath and ask Brann what we should do next.

- padlocked cupboard (lock): "open" before, "open" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Brann pushed off the wall and crouched by the open cupboard, one knee on the floorboards. {{c1}}"Chest first. It's the only thing in here anybody bothered to lock a room for." He tilted his head toward the shelf without taking his eyes off the iron bands. {{c1}}"Leave the jar be till we know what's in it. And that linen — silver thread on a rag like that means somebody's family name, so whoever owns this place had people worth something." He set his hand flat on the lid of the chest, fingers spread, and drew a slow breath through his nose. {{c1}}"When I lift it, you watch the inside. If it's a trap, it's a trap on the hinge side, and I'm the one in front of it."

## Turn 56: Brann and I go on into a music room, and stop just inside.

- compartment in the harp (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 2 / New place: Music room / Now at: Music room

The door swings in on a long room where the morning light comes down through tall windows in grey shafts, thick with dust that has not been stirred in years. Along the far wall stands a row of instruments on pegs: two lutes, their strings snapped and hanging, a small harp with its frame cracked clean through, and a set of pipes gone green with age. In the middle of the floor, half-sunk in the boards, sits a great drum, its hide split and curling at the rim. The air here smells of old wood and something faintly sweet, like resin left too long in the sun.

Brann steps in beside Ari and stops, his boots scuffing to silence. His gaze travels the row of instruments, and his jaw works once. {{c1}}"That one's not so far gone," he said, nodding at the drum. "Hide's split, but the shell's sound. A man could get a tune out of a thing like that, if he had a mind to." He let his eyes drop to the floorboards around it, where the dust lies thinner in a wide circle, as though something had been dragged in and out of that spot many times. {{c1}}"Somebody used this room. And not so long ago as the rest of it."

## Turn 57: I hum an old tune under my breath.

- compartment in the harp (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The low hum lifts the dust a little from the floorboards and hangs in the warm air. Brann goes still, head tilted, and the scuff of his boot stops.

{{c1}}"That's a pilgrim's road song," he said, half to himself. "My mother sang the like when the wagons rolled out at dawn." He straightened and crossed to the small harp on its peg, lifting it down with both hands. The cracked frame gave a dry creak, and one string, still whole, shivered against his palm. {{c1}}"Funny thing. Every other instrument here is rotted through, and this one's been handled. The wood's worn smooth where a hand would hold it." He turned it over, frowning at the back.

{{c1}}"You'd think whoever dragged that drum in and out would have left the harp be." He set it back on its peg, but slowly, his eyes on the dust around the drum. {{c1}}"Or maybe they didn't."

## Turn 58: I ask Brann if they ever learned to play.

- compartment in the harp (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann's thumb found the one whole string and plucked it, letting the note die in the dusty air. {{c1}}"A bit. Enough to keep a wagon train from going sour on a long haul." He let the harp hang and glanced back at the drum, then at the thin circle in the dust. {{c1}}"A tune's a poor thing to hide behind, though. Whoever's been at this harp left the rest to rot — and they kept coming back to that drum." He crouched by the circle's edge, not touching it. {{c1}}"So who is it? Somebody who knew this place was empty, and knew it well enough to be careless. I want to know how long ago they were last in here, and whether they mean to come back."

## Turn 59, try: I run my hands over the harp, looking for a hidden compartment.

- compartment in the harp (secret): "hidden" before, "hidden" after. Tried: "searches: unchanged". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": "investigation", "difficulty": "moderate", "reason": "Finding a concealed compartment by touch alone is uncertain and missing it would matter."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Intelligence (Investigation) check: d20 3 = 3 against 15. Failure.

Ari's fingers work over the harp's frame from the crown down the pillar, pressing the seams, the worn wood warm where a hand would grip it. The cracked frame gives no give. The soundboard is smooth, the pegs stiff with age, and the single whole string hums faintly against the palm. Nothing shifts, nothing opens, and the dust Ari disturbs settles back the same way.

Brann rises from his crouch and comes up beside the peg, his knuckles rapping the harp's back once, twice. {{c1}}"Solid," he said. "My father's had a false panel in the back, but this one's all one piece." He turned away, dragging a boot through the dust circle to see how deep it went. {{c1}}"Then the drum's the only thing that's been moved. And it's been moved a lot."

## Turn 60: I catch my breath and ask Brann what we should do next.

- compartment in the harp (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann straightened, brushing dust from his knees, and looked the length of the room — the windows, the door they'd come through, the dark mouth of whatever lay beyond the far wall. {{c1}}"Drum first," he said. "It's the only thing here somebody's been hauling about, and I'd sooner know what's under it than walk past and find out later." He crossed to the great drum and set both hands on the rim. The hide gave a dull, dead sound, and the shell shifted in its sunken boards with a scrape of old wood. {{c1}}"Give us a hand, and we'll tip it and have a look at the floor beneath."

He braced his shoulder against the drum's side, boots planted wide, and waited. Beyond the tall windows the morning had climbed a little higher, and the shafts of light lay longer across the boards, catching the thin curl of hide at the rim.

## Turn 61: Brann and I go on into a wine cellar, and stop just inside.

- cellar grate (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: 

The cellar air is cool and smells of old oak and damp stone, with a faint sourness underneath. Empty racks line the walls, their pegs bare, and dust lies thick on the floor except for a single drag-mark in the middle of the room that ends at a low stone bench. The iron grate is set into the floor at the far end, and the keyhole in its lock catches the light from the doorway.

Brann steps past the threshold, sword still sheathed, and nudges the nearest rack with the toe of his boot. It creaks and holds. {{c1}}"Racks are stripped. Somebody took it all and left in a hurry." He crouches by the drag-mark and runs a finger along the floor, then holds it up. {{c1}}"Dust is thinner here. This happened a while back, not yesterday."

## Turn 62: I read the marks on the barrels.

- cellar grate (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: New fact: The remaining barrels in the wine cellar bear a faded iron brand of a falcon with spread wings over the letters V. A. / New fact: One barrel lid has a knife-scratched tally of seven strokes and an arrow pointing down and to the right, toward the f...

The few barrels still standing are pushed into the far corner, and their heads are branded in a faded iron stamp: a falcon with spread wings above the letters V. A. Two of the barrels have been staved in and their hoops cut, the wood split clean through. On the third, someone has scratched a tally into the lid with a knife — six strokes, then a seventh drawn across them, and below it a small arrow pointing down and to the right, toward the end of the room where the grate sits.

Brann leans over Ari's shoulder to look, one hand resting on the barrel's rim. {{c1}}"Vintner's mark, or the fort's own. Doesn't matter much now." He taps the scratched arrow with a knuckle, the wood giving a dull, hollow knock. {{c1}}"That, though. Somebody wanted to remember where they put something."

## Turn 63: I peer down through the grate.

- cellar grate (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: New fact: A pale coil of rope or sack is wedged against the wall of the drain shaft, a short way down, where the barrel's scrat...

The bars of the grate are cold and gritty with rust, and the drain below drops into blackness that swallows the light from the doorway. Then, as Ari's eyes adjust, something pale catches in the dark — a coil of rope, or a sack, wedged against the stone wall a short way down the shaft. It sits just where the scratched arrow points.

Brann straightens from the barrel, wiping dust from his fingers on his tunic. {{c1}}"Well?" He comes over and stands beside the grate, looking down past Ari's shoulder, his jaw working as he tries to make out the same pale shape. {{c1}}"Whatever's down there, I'd sooner see it with my own eyes than guess. You've the key." He steps back a pace, giving room, and his hand settles on the hilt of his sword.

## Turn 64, try: I take out the key we found and open the grate with it.

- cellar grate (lock): "locked" before, "open" after. Tried: "unlocks: open". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "unlocks", "character": "Ari"}}
- Shown: Applied state updates: 1 / New fact: The drain shaft below the cellar grate holds a knotted rope and an old stone channel that runs off into the dark.
- Refused: the lock was tried this turn

The key turns with a grinding complaint, and the grate lifts free, its hinge shrieking rust against stone. Cold air breathes up out of the shaft, carrying a wet, mineral smell. Below, the pale coil is closer now in the light — a rope, knotted at the end, and the drain itself an old stone channel running off into the dark, its floor slick with a thin film of water.

Brann crouches at the edge and lowers his sword point into the opening, letting the blade catch the light. {{c1}}"Rope's tied to something. Or meant to be. That's a way down, not a way out." He glances up at the doorway behind them, then back at the shaft. {{c1}}"Drain runs somewhere. If someone dragged a barrel's worth of goods through here, they didn't do it by rope."

## Turn 65: I catch my breath and ask Brann what we should do next.

- cellar grate (lock): "open" before, "open" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: 

Brann stays low at the shaft's edge, one knee in the dust, and works the knotted rope between his thumb and forefinger. It's old hemp, stiff with damp, tied off somewhere below the reach of the light. {{c1}}"Man dragging a barrel through a drain doesn't stop to knot a rope for whoever comes after," he says. {{c1}}"So the rope's for climbing down, or it's for hauling something up. Either way it's newer than the drain."

He gets to his feet and steps to the doorway, squinting down the corridor they came by. {{c1}}"Here's what I'd do. We take the rope first, see what it's hitched to and what's sitting on the channel floor. That's quick, and it's the way the arrow points." He comes back and plants a boot beside the open grate. {{c1}}"But if the drain runs out of this fort, that's where the goods went, and I'd rather know that before I'm hanging in a hole with my back to it. You're the one who reads a place. Which of those do we trust?"

## Turn 66: Brann and I go on into a throne room, and stop just inside.

- lever behind the throne (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: 

The door's iron hinge groans as it swings wide, and a long room opens before them, cold as a cellar. Pale morning light falls through a row of narrow windows high in the eastern wall, cutting dusty bars across the flagstones toward a dais at the far end. On the dais stands a throne of dark, carved stone, its armrests worn smooth, and behind it a great cracked shield hangs crooked on the wall. The air smells of old smoke and wet stone.

Brann steps in beside Ari and stops, one hand resting on the hilt at his belt. His eyes move along the walls, the corners, the shadows under the dais, before they settle on the throne. {{c1}}"No dust on that seat," he said quietly. {{c1}}"Everything else in this heap has been sitting for a hundred years. Someone's been keeping it clean." He tilted his head toward the dais, where the flagstones looked scuffed and paler than the rest.

## Turn 67: I bow to the empty throne as a joke.

- lever behind the throne (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: 

Ari's bow is met with silence, and the dust in the window light drifts lazily through it. Brann watches, then lets out a short breath through his nose. {{c1}}"Careful. Some of these old lords kept a bowing debt," he said, and there was no humor in it. He walked past Ari toward the dais, boots scuffing the pale stones, and crouched at the base of the throne to run a thumb along the front edge of the seat. It came away clean. {{c1}}"Wiped down, and not long ago. I can smell the tallow still." He rose and turned, his gaze going past the throne to the crooked shield on the wall behind it. {{c1}}"That's hung wrong. It should sit square, and it's been knocked off its pegs and put back by someone in a hurry."

## Turn 68: I look up at the torn banners.

- lever behind the throne (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / New fact: The fourth banner on the western wall of the throne room was burned, and a line of charred specks on the flagstones l...

The banners hang in a row down the western wall, once crimson, now the colour of dried blood and grey with dust. Three of them are whole enough to make out the device: a boar's head over a crossed axe and hammer. The fourth has been torn from near its top and hangs in two long tails, the fabric stiff and blackened at the edges where something burned it.

Brann came down off the dais and stopped under the torn one, head tipped back. {{c1}}"Fire, that. Not rot." He reached up and pinched the ragged hem between two fingers, and a flake of char came away on his thumb. Below it, on the flagstones, a scatter of dark specks lay in a rough line leading away from the wall — toward the dais, and then past it, into the shadow behind the throne. {{c1}}"Somebody dragged something burning across this floor," he said. {{c1}}"And there's a gap in the stone back there. See it? The dust's swept clean in a strip." He drew his short sword, and the blade caught the window light. {{c1}}"Stay behind me, and keep that holy fire of yours handy."

## Turn 69, try: I search behind the throne for some hidden mechanism.

- lever behind the throne (secret): "hidden" before, "hidden" after. Tried: "searches: unchanged". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": "investigation", "difficulty": "moderate", "reason": "Finding a concealed lever behind the throne is uncertain and failure would leave the hidden stair unfound."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Intelligence (Investigation) check: d20 2 = 2 against 15. Failure.

Ari's search behind the throne turns up nothing but cold stone — the carved back of the seat, the wall it stands against, the worn flags at its foot, all of it plain and solid to sight and touch. The swept strip of clean dust ends in the corner and goes no further.

Brann crouches low at the throne's flank, short sword laid flat across his knee, and peers down into the shadow where the stone meets the floor. {{c1}}"Nothing here that I can see either," he said. {{c1}}"But a floor gets swept for a reason." He straightened, pressing a boot against the base of the throne as though testing whether it would shift. It did not. {{c1}}"Whatever they were dragging, they brought it back here and then they tidied up after. I'd sooner find out what a tidy man keeps in a throne room."

## Turn 70: I catch my breath and ask Brann what we should do next.

- lever behind the throne (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null, "feature": null}
- Shown: 

Brann sheathed the short sword with a click and rubbed the flat of his hand across the throne's armrest, thinking. {{c1}}"Two ways about it," he said. {{c1}}"We can go back over this room slow and proper — pull that crooked shield off its pegs, see what the wall's hiding, and look under every stone for a seam. Or we leave it and push on deeper, and see what else in this place has been kept tidy." He nodded at the shield. {{c1}}"That's been knocked down and hung back crooked. A man in a hurry doesn't hang a shield for looks. He hangs it to cover something."

## Turn 71: Brann and I go on into a laboratory, and stop just inside.

- steel cabinet (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: The Laboratory / Now at: The Laboratory
- The story set a lock: Steel cabinet lock; The steel cabinet; moderate

The door swings inward on a breath of cold, dry air. The laboratory beyond is long and narrow, its windows boarded, and the morning light comes in as thin stripes across the floor. Along the left wall stand benches of stone, cracked and bowed, with glassware still on them — flasks, tubes, a row of jars whose contents have dried to dark rings. On the right, a steel cabinet, tall as a man's shoulder, its surface dull and spotted with rust, a heavy brass lock set into the door.

Brann stops just inside the threshold and lowers his voice, though the room is empty. {{c1}}"Nothing's been in here since before my father's time." He lifts a hand. {{c1}}"Look at the dust on the floor. It's a clean line from the door to that cabinet." He takes a step, his boot scuffing the boards, and the sound goes flat and swallowed in the stone. {{c1}}"Somebody's been walking it. Not lately, but they've been walking it."

## Turn 72: I look at the stains on the workbench.

- steel cabinet (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The bench nearest the door holds a row of flasks, and beneath them the stone is marked with dark rings where liquid sat and dried, some small as a coin, one as wide as a plate. Where the rings overlap, the stains have gone brown-black and crusted, and a faint sourness hangs over them, like vinegar left too long in a sealed jar. A tube lies on its side near the edge, its mouth chipped, a thin line of the same crust trailing from it down the face of the bench.

Brann comes up beside Ari and looks down at the marks without touching them. {{c1}}"That's not dust. That's something that ate into the stone." He turns his head toward the cabinet, then back. {{c1}}"If they were brewing that in here, I'd want to know what they locked up after."

## Turn 73: I ask Brann to hold the torch closer.

- steel cabinet (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann takes the torch from its bracket and brings it in low over the bench. The flame leans and the light spreads across the stone, and the crusted rings throw up a shadow of themselves — and between two of them, where the light now falls, the bench is pitted in a shallow channel, as though something had been poured out and run along its length before it dried. {{c1}}"There. That's a pour line, not a spill." He holds the torch steady and squints at the cabinet across the room, its brass lock catching a small hard gleam. {{c1}}"Somebody cooked something in here, poured it off, and then put the rest under lock. Whatever's behind that door, I'd sooner see it by my own light than leave it for the next fool who walks this hall."

## Turn 74, try: I slip my picks into the lock of the cabinet.

- steel cabinet (lock): "locked" before, "open" after. Tried: "opens: open". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "sleight of hand", "difficulty": "moderate", "reason": "Picking a brass cabinet lock with tools is uncertain and failure would leave the cabinet sealed."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "opens", "character": "Ari"}}
- Shown: Dexterity (Sleight of Hand) check: d20 19 = 19 against 15. Success. / Applied state updates: 1 / New fact: The steel cabinet in the laboratory held a wax-sealed jar of dark sediment, a folded oiled cloth, a damp leather ledg...

The brass gives with a soft, gritty click, and the cabinet door swings out a finger's width before the rusted hinge catches and holds. Brann moves the torch in close, and the flame's warmth pushes the cold smell of the room back for a moment.

Inside, the shelves are nearly bare. One squat jar sits alone on the middle shelf, sealed with wax gone grey, its glass clouded with a dark sediment settled at the bottom. Beside it lie a folded square of oiled cloth and a thin ledger bound in cracked leather, its pages swollen with damp. On the top shelf, pushed far back where the light barely reaches, the edge of something wrapped in linen shows pale against the rusted steel.

## Turn 75: I catch my breath and ask Brann what we should do next.

- steel cabinet (lock): "open" before, "open" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: 

Brann keeps the torch where it is, arm steady, and lets the light sit on the jar a while before he answers. {{c1}}"We take the ledger first. Paper tells you who, and who tells you whether this is worth the risk of the rest." He nods at the swollen pages. {{c1}}"But not with bare hands. That cloth — oiled, they meant it to keep damp out. Wrap the book in it and we carry it out flat, no bending the spine." The flame gutters once against the cabinet's edge and he shifts his weight. {{c1}}"And before any of us touches that jar, I want the seal looked at close. Grey wax means it's been sitting a long while, and I don't fancy finding out what it kept in by breathing it."

## Turn 76: Brann and I go on into a barracks, and stop just inside.

- loose floorboard (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: New fact: One bed in the fortress barracks has been slept in recently: blanket folded back and a tin cup left upright on the fl... / New place: Barracks / Now at: Barracks

The barracks door gives with a groan of wet hinge, and the smell that comes out is old straw gone to dust, with a colder note underneath it. Rows of iron bed-frames stand along both walls, most of them stripped to the rope, one or two still hung with grey blankets that have stiffened into shape. Morning light falls in narrow bars through the arrow-slits high on the far wall, and in it the dust hangs thick as flour.

Brann stays a half-step behind at the threshold, shield arm loose, eyes moving along the row of frames. {{c1}}"Beds made up. Somebody slept here last." He nods toward a frame near the middle, where a blanket has been folded back and a tin cup sits on the floorboards beside it. {{c1}}"Cup's upright. Whatever emptied this place, it didn't come through this room kicking."

## Turn 77: I sit on a bunk and rest my feet.

- loose floorboard (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: The used bed in the barracks holds a dented tin cup with a dried ring of what looks like water in it, and the blanket...

The rope sags under Ari's weight and creaks a complaint, the frame shifting a finger's width against the wall. Dust lifts off the blanket in a slow cloud and settles again on Ari's boots.

Brann doesn't sit. He walks the row of frames the way he'd walk a caravan's flank, one hand trailing the iron, and stops beside the used bed. The tin cup is dented on one side, and a thin ring of dried something has crusted inside it. {{c1}}"Water, by the look. Not wine." He crouches, tips the cup with one finger, and watches it rock back upright. {{c1}}"Folded the blanket, too. That's a man who meant to come back for it."

## Turn 78: I look at the names scratched on the wall.

- loose floorboard (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: Scratches on the barracks wall by the used bed: a deep, worn name that reads as HOLT, and beneath it a fresher cut re... / New fact: The far door of the barracks is shut, and Brann intends to check whether the sleeper went through it.

The scratches are clustered low on the wall by the head of the used bed, where a man lying down would have had his hand free. Most are single letters, cut shallow and then gone over again. One is deeper than the rest, a row of four marks that could be "HOLT" or could be "HOLT" with the T half finished. Under it, smaller and fresher: "7 days."

Brann comes over, still holding the tin cup, and reads the wall from a crouch. {{c1}}"Seven days of what, though. Seven days till he's relieved, or seven days he's been sitting here." He sets the cup down on the frame's edge and runs his thumb along the fresh cut, and a little pale wood shows where the knife went in. {{c1}}"This one's newer than the water in that cup. So either he was counting and got to seven, or he was counting and meant to go further."

He stands and looks down the length of the barracks, past the stripped frames to the door at the far end. {{c1}}"Either way, I want to know if he's still in this fortress or out of it. That's what I'm here for now — not the coin, not the walls. If he's holed up somewhere with a knife and a habit of scratching marks, I'd rather find him than have him find us." He nods at the far door. {{c1}}"That one's shut proper. Could be he went through it."

## Turn 79, try: I check the floorboards for a hiding place.

- loose floorboard (secret): "hidden" before, "hidden" after. Tried: "searches: unchanged". Trap: "".
- Check decision: {"check": {"kind": "ability", "ability": "wisdom", "skill": "perception", "difficulty": "moderate", "reason": "Spotting a loose floorboard that conceals something is uncertain and missing it would matter."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Wisdom (Perception) check: d20 8 = 8 against 15. Failure.

Ari's hands move along the boards by the used bed, pressing at the seams where the planks have shrunk apart. Dust shifts under the fingers, grey and dry, and one board gives a little with a soft knock of wood on wood — then holds firm when Ari tries the next. Nothing lifts, nothing comes away. The floor is only floor.

Brann has already crossed to the far door. He sets his palm flat against it, then his ear, and waits a moment in the cold light from the arrow-slits. {{c1}}"Draft's coming under it. Faint, but it's moving." He straightens, hand going to the latch. {{c1}}"Whatever's past here, it's open air on the other side, or close to it."

## Turn 80: I catch my breath and ask Brann what we should do next.

- loose floorboard (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: 

Brann lifts the latch and sets his shoulder to the door, but he doesn't push it open. He turns his head just enough to catch Ari in the corner of his eye. {{c1}}"We go through together, side by side, and we don't step past the threshold till we've had a look at what's beyond it. If it's a stair, I'm first down and you keep a hand on my belt. If it's a yard, we stand in the doorway a long moment before either of us moves." He shifts his grip on the shield strap. {{c1}}"And if there's a shape in there that moves, you don't call out to it. Not till we know whether it's a man or a memory."

He puts his palm back against the boards and leans, and the door gives an inch with a scrape of rust, letting in a thin seam of cold air that smells of wet stone and grass. {{c1}}"One thing I'll say for this place — it's quiet. Too quiet for a fortress with a man in it."

## Turn 81: Brann and I go on into a tower room, and stop just inside.

- trapdoor to the roof (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1
- The story set a lock: Tower roof trapdoor; The roof of the tower; moderate

The tower room is round and cold, its stone walls rising out of sight into shadow. Morning light spills through a narrow arrow slit, cutting a pale bar across a floor of dust and pigeon droppings, and the smell of old feathers hangs in the still air. Overhead, a trapdoor sits flush in the ceiling, its iron ring dulled with rust.

Brann crossed to the ladder that leaned beneath it and set one boot on the bottom rung, testing its weight. The wood creaked, held. {{c1}}"Locked, by the look of the hasp," he said, squinting up. {{c1}}"Somebody wanted this roof shut. Question is whether they were keeping the weather out or something else in." He stepped back and let his hand rest on the ladder, waiting.

## Turn 82: I look out of the arrow slit.

- trapdoor to the roof (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The arrow slit is narrow enough to press a cheek to the stone, and the morning air coming through it smells of wet grass and cold ash. Below, the courtyard lies half in shadow: a well with its rope still coiled on the rim, a lean-to whose roof has fallen in, and beyond the broken wall, a track winding down through scrub toward a river the colour of pewter. No smoke rises anywhere. A black bird lifts off the wall and goes away south, alone.

Behind Ari, Brann had crouched at the ladder's foot, and now he drew his knife and slid the blade up under the hasp. The iron grated, then gave a little. {{c1}}"Rusted through in one corner," he said, not looking round. {{c1}}"It'll open. Might take the hasp with it, and I'd sooner not leave a thing broken that I don't have to." He thumbed the rust from the blade and glanced up at the ceiling. {{c1}}"Unless you'd rather we found another way up. There's a stair in the north wall of this place we haven't walked yet."

## Turn 83, claimed key: I use my copy of the key to unlock the trapdoor.

- trapdoor to the roof (lock): "locked" before, "open" after. Tried: "unlocks: open". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "unlocks", "character": "Ari"}}
- Shown: Applied state updates: 1 / New fact: The tower room's trapdoor to the roof opens with a key Ari carries, and its rusted hasp was not damaged.

The key turned with a dry click, and the hasp swung free of its staple without a splinter of rusted iron coming away with it. Brann straightened from his crouch and looked from the hasp to the key in Ari's hand, then tipped his head back toward the ceiling. {{c1}}"Well. That's a good deal gentler than my knife was going to be." He set his palm against the trapdoor and pushed it up on its hinges; cold morning air poured down through the opening, carrying the smell of rain-wet slate, and grey light flooded the top of the ladder. {{c1}}"Roof it is, then. I want to stand up there and see this whole fortress laid out under me before we go blundering into another room blind." He wiped his knife on his sleeve and sheathed it, then nodded at the ladder. {{c1}}"After you, or before you, whichever you'd rather. I'll not have the trap banging down on us while we're halfway up."

## Turn 84, try: I heave upwards against the trapdoor with my back to break the lock.

- trapdoor to the roof (lock): "open" before, "open" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: 

The trapdoor is already standing open on its hinges, propped against the cold, so Ari's shoulder meets nothing but air and the edge of the ladder. Brann, still holding the door up with one palm, looks down at the empty spot where the lock used to be and then at Ari. {{c1}}"It's open. Key did that, not force." He eases the door wider, letting it rest back against the slate, and sets his boot firmly on the bottom rung. {{c1}}"If the roof's coming down on us, I'd rather it be my shoulder under it. Up you go, and mind the last rung — it's worn thin."

## Turn 85: I catch my breath and ask Brann what we should do next.

- trapdoor to the roof (lock): "open" before, "open" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: 

Brann kept his palm flat on the trapdoor, letting the wind worry at its edge. {{c1}}"First I want eyes on this place from up there," he said. {{c1}}"Where the walls run, what's whole and what's fallen, whether anything's been camped in since the builders died. A fortress is a map you can read from its roof, and I'd sooner read it than walk into it blind." He shifted his boot on the rung and glanced at Ari. {{c1}}"Then we come back down and take the north stair room by room, slow, and I keep my back to the wall the whole way. If you've a mind to say a word over the dead before we start turning things over, this is the time for it." He nodded up the ladder. {{c1}}"Go on. I'll hold this till you're through."

## Turn 86: Brann and I go on into a shrine, and stop just inside.

- niche behind the icon (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: The Old Fortress / New place: Shrine / Now at: Shrine

The shrine door swings on a rusted hinge and the smell comes out to meet them — cold stone, old candle wax, and under it something faintly sweet. Grey morning light falls through a broken lattice high on the far wall, laying a pale ladder across the floor. Along the walls, niches have been chiselled out of the rock, and in most of them stand small worn figures, hands raised, faces rubbed smooth by centuries of weather and hands. A stone altar sits at the far end, its top swept clean where everything else in the room is furred with dust.

Brann stays by the doorframe, one hand still on the wood, and scans the room slowly from corner to corner. {{c1}}"Nobody's swept this in a long while," he said, voice low, {{c1}}"but the altar's clean. Somebody's been keeping it." He took a step in, boots quiet on the stone, and nodded toward a scatter of dark wax at the altar's foot, fresh and soft-looking among the older drips. {{c1}}"Candles. Recent."

## Turn 87: I straighten the fallen candlestick.

- niche behind the icon (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The candlestick comes up off the stone with a gritty scrape, and the wax pooled around its base has set it down at an angle — it settles crooked, leaning a little toward the altar, its cold iron rim dull under the grey light. Behind it, where it had lain, the dust shows a clean pale patch the shape of its foot, and the wax there is still soft enough to take a thumbprint.

Brann has come as far as the first row of niches. He runs a finger along the rim of one and holds it up, grey with dust. {{c1}}"Clean altar, clean patch under that iron," he said, {{c1}}"and every other thing in this room's been sitting since before my grandfather. Somebody comes in here, does their business at the altar, and leaves the rest alone." His eyes go past the altar to the dark at the back of the shrine, where the wall turns into shadow, and his hand rests on the hilt at his belt. {{c1}}"Fresh wax means fresh feet. They might not have gone far."

## Turn 88: I ask Brann which saint this was.

- niche behind the icon (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann lifts the nearest figure from its niche and turns it in the grey light. The face is worn to a smooth oval, the raised hands little more than lumps, but the robe's hem still shows a row of small carved keys. {{c1}}"Keys," he said. "So a keeper of doors, or a jailer. This far out, I'd guess the first." He set it back, nudging it straight, and his thumb left a smear in the dust. {{c1}}"Doesn't tell me whose feet are on that altar, though." He started along the niches toward the shadowed back, boots slow and deliberate, one hand on his hilt. "Fresh wax and a clean patch under that iron, and nobody sweeping the rest. Whoever it is, they're close — maybe still in here."

## Turn 89, try: I look behind the icon for a hidden niche.

- niche behind the icon (secret): "hidden" before, "hidden" after. Tried: "searches: unchanged". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Wisdom (Perception) check: d20 7 = 7 against 15. Failure. / Applied state updates: 1

The little stone figure lifts out of its niche easily, and Ari turns it over and sets it aside. The stone behind it is plain — no seam, no recess, just the same rough rock as the rest of the wall, dusted grey and cool to the touch. A cobweb stretches across the corner of the niche and breaks under Ari's sleeve.

Further along, Brann has stopped at the last of the niches before the shadow. {{c1}}"This one's been moved," he said, and tilted his head at the base of it, where a ring of cleaner stone showed around the little figure's foot. {{c1}}"Recently. Someone set it back down and didn't bother to dust first." He looked along the dark wall, then back toward the altar. {{c1}}"Whatever they keep in here, they don't keep it in the open."

## Turn 90: I catch my breath and ask Brann what we should do next.

- niche behind the icon (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann takes his hand off the hilt and crouches by the shifted figure, working his fingertips along the ring of clean stone at its base. {{c1}}"We go quiet and slow, and we finish the row," he said. {{c1}}"If someone's in here, they'll have heard the door by now, so no point creeping. But I'd sooner find their bolt-hole before they find ours." He straightened, wiping dust on his thigh, and lifted the little figure out of its niche to look at the stone beneath it. The base of the niche was worn hollow, darker than the rest, and his thumb caught on a lip of rock along the lower edge that gave slightly, like a lid not quite seated.

## Turn 91: Brann and I go on into a boathouse, and stop just inside.

- water gate (lock): "" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Boathouse / New place: Water Gate
- The story set a lock: Water Gate Chain; The water gate to the lake; moderate

The door to the boathouse swung inward on a hinge that had rusted to a groan, and the smell of cold lake water and old rope came out to meet them. Behind the entrance, the floor was slick with dark seepage, a long row of stone slips running down to a channel that ended at the water gate, its iron bars green with slime and the morning light coming thin through them from the lake beyond. A chain lay across the gate with a heavy lock, and beside it, half in shadow, a skiff sat on its cradle, its oars still shipped, its coverings furled neat as the day they were put away. Brann stepped in beside Ari and stopped, letting the silence of the place settle, then nodded toward the skiff. {{c1}}"Somebody kept that boat ready. Nobody keeps a boat ready in a dead fortress."

## Turn 92: I test whether the old boat is sound.

- water gate (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: The skiff in the boathouse was tarred within the month, with new rope and a half-full waterskin aboard — someone has... / New fact: The skiff in the boathouse was recently tarred and has a new rope and a half-full waterskin aboard.

Ari set a hand on the skiff's gunwale and leaned, and the whole hull rocked easy on its cradle. The wood was sound and freshly tarred, the smell of it still sharp under the wet stone. The oars were loose in their locks, not seized, and the thwarts had been scraped clean. A coil of new rope lay in the bow, and a waterskin, half full, had been wedged under the forward seat.

Brann came up beside the stern and crouched, running a thumb along the keel where it met the cradle. {{c1}}"Tarred this season. Rope's new. Somebody's been at this boat inside the month." He looked up the channel toward the chained gate, then back at the skiff. {{c1}}"Question is whether they left by land or by water. If they went by water, that gate was open for them once."

## Turn 93: I look at the chain on the water gate.

- water gate (lock): "locked" before, "locked" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1 / Brann remembers: The lock on the water gate's chain was clean and oiled, and the chain was worn bright where it crossed the bars — som...

The chain hung slack from the gate's bars to a ring set in the stone, and where the links crossed the ironwork the metal was worn bright, scoured by something dragged back and forth many times. The lock itself was old and dark, but its keyhole was clean, and the oil on the shackle had not yet gathered dust. A thin line of grit on the sill below marked where the chain had recently lain, and the water beneath the bars moved slow and black.

Brann straightened from the cradle and came to stand at Ari's shoulder, wiping tar from his thumb on his coat. {{c1}}"That lock's been worked, and not long ago. Someone kept this skiff ready and had a way through that gate whenever they wanted it." He turned his head toward the dark doorway behind them. {{c1}}"So I want to know who's been rowing out of here — and whether they're still in this fortress to do it again."

## Turn 94, try: I ask Brann to stand back and I break the chain on the water gate with the boat hook.

- water gate (lock): "locked" before, "open" after. Tried: "opens: open". Trap: "".
- Check decision: {"check": {"kind": "ability", "ability": "strength", "skill": null, "difficulty": "moderate", "reason": "The chain is old and worn, but forcing it is uncertain and the noise would be the point."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "opens", "character": "Ari"}}
- Shown: Strength check: d20 20 = 20 against 15. Success. / Applied state updates: 1 / New fact: The chain on the water gate has been broken with the boat hook and the gate stands open to the lake.

Brann backed off the slip, boots scuffing on the wet stone, and held the boat hook ready at his side. The iron head of the hook went under the first link and Ari threw weight into it, once, twice. The third wrench sheared the old shackle with a crack that went up the stone walls and came back doubled. The chain dropped in a rattle of bright links, one end sliding down the bars into the black water with a small cold splash.

The gate swung a hand's width under its own weight, and lake air pushed in past the rust — sharp, green, wide. Brann came forward again and hooked the loose chain aside, then stood looking out through the bars at the open water beyond, his jaw working. {{c1}}"That's it, then. Nothing between this boat and the lake." He crouched and turned the broken lock over in his palm, thumbing the sheared iron. {{c1}}"Whoever had the key won't be using it again. If they're still in here, they'll hear that."

## Turn 95: I catch my breath and ask Brann what we should do next.

- water gate (lock): "open" before, "open" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Brann dropped the broken lock into the open skiff and wiped his palm down his coat. {{c1}}"We don't sit here in the light like bait on a hook," he said, and nodded up the channel. {{c1}}"The skiff's still on its cradle, so they haven't gone by water yet — or they'll come back to it. Either way they're nearer the dark end of this place than we are."

He stooped, took up the boat hook and set its butt against the wet stone, and turned to face the doorway they'd come through. Beyond it the passage ran on into the fortress, and somewhere in that dark a door closed — soft, but not soft enough. Brann's knuckles whitened on the shaft. {{c1}}"Someone heard the chain. I'll take the front and you keep the light where I can see it. If it's a friend, we'll both feel foolish. If it isn't, I'd sooner be foolish with a wall at my back."

## Turn 96: Brann and I go on into an observatory, and stop just inside.

- star map door (secret): "" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New fact: The observatory floor is swept clean in a ring around the brass instrument, while the rest of the room is dusty — som... / New place: The Observatory / Now at: The Observatory

The door swung back on dry hinges and the cold of the room came out to meet them, smelling of dust and old stone. The observatory's dome was split open along one seam, and a bar of morning light lay across the floor like a fallen blade. The great brass instrument stood on its pier in the middle, its tube tilted toward the gap, and someone had swept the floor around it — clean stone in a ring, dust everywhere else.

Brann stopped with one hand on the doorframe and his other on the hilt of his sword, and looked at the swept circle for a long moment before he said anything. {{c1}}"Somebody's been keeping this room." He spoke low, without turning his head. {{c1}}"And they didn't bother with the rest of the place."

## Turn 97: I turn the old brass telescope a little.

- star map door (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

The brass tube moved with a low, grinding complaint, and the whole instrument settled a finger's width into its new bearing. Dust sifted from the seam where the mount met the pier—except there was none. The bearing was clean and bright, oiled, and the collar below it had a fresh scrape of metal where something had been turned against it many times.

Brann took his hand off the doorframe and came two steps in, his boots loud on the swept stone. {{c1}}"It's been worked. Not just dusted." He crouched by the pier, one knee down, and ran a thumb along the edge of the clean ring. {{c1}}"The sweep stops at the wall on the far side. Doesn't go behind the pier." He tilted his head up at the cracked dome. {{c1}}"Whoever's been here, they've been looking at something. Or for something."

## Turn 98: I look up at the cracked dome.

- star map door (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 2

The seam in the dome ran from the crown down to the rim, a jagged black line with a finger of pale sky behind it, and the morning light fell through it in a slanting bar that broke across the brass tube and the swept stone. Along the inner edge of the crack the stonework was dark and stained, and a few small chips of masonry lay on the floor below, well inside the clean ring.

Brann pushed himself up from the pier and followed the line of the light, his hand still on his sword. {{c1}}"That's not a collapse. It's been cut, or the frost's been at it for years." He walked the edge of the swept ring slowly, boots grating, and stopped with his back to the wall. {{c1}}"The sweep goes right to the foot of this wall. So whoever keeps this room doesn't care about the crack, and doesn't care about the rest of the fortress. They care about that instrument." He looked back at Ari, and his jaw was set. {{c1}}"We go on through the next door and we keep our shadows behind us. If someone's still using this room, I'd rather meet them in a hallway than have them come up behind us at that glass."

## Turn 99, try: I press along the painted star map, searching for a concealed door.

- star map door (secret): "hidden" before, "hidden" after. Tried: "searches: unchanged". Trap: "".
- Check decision: {"check": {"kind": "skill", "ability": "intelligence", "skill": "investigation", "difficulty": "moderate", "reason": "Finding a hidden door in the star map is uncertain and failing would leave the vault undiscovered."}, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": {"id": "F1", "how": "searches", "character": "Ari"}}
- Shown: Intelligence (Investigation) check: d20 8 = 8 against 15. Failure.

Ari worked along the painted stars, pressing the stone between the figures, and the wall gave back only the flat, gritty resistance of old plaster over masonry. A few flakes came away under the pressure and drifted down into the dust. The constellations ran on unbroken to the corner, gold and faded blue, and nothing shifted or sounded hollow.

Brann watched from the far side of the room without moving closer. {{c1}}"The next door's that way," he said, nodding toward the arch past the pier. {{c1}}"I'd sooner not stand here poking at walls while the light's good." He set off toward it, and the clean stone of the swept ring ended under his boots with a soft change of sound.

## Turn 100: I catch my breath and ask Brann what we should do next.

- star map door (secret): "hidden" before, "hidden" after. Tried: "". Trap: "".
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null, "feature": null}
- Shown: Applied state updates: 1

Brann stopped short of the arch and turned his head, and the pale bar of light from the dome lay across the floor between them. {{c1}}"We take the next door while the sun's still on our side of the walls," he said. {{c1}}"One room at a time, and I want to see the far side of it before we step in. If there's a stair, we go up, not down." He rolled his shoulder, working the stiffness out of it. {{c1}}"And if we find someone's bed or their fire still warm, we don't touch it. We back out the way we came and we talk about it out in the open."

He drew his sword then, quietly, and set the flat of it against the arch's edge to look through. Dust hung in the light beyond, and the sound of his breathing was the only noise. {{c1}}"Whatever's been turning that brass, they come up here for a reason," he said, not turning around. {{c1}}"I'd like to know what they see through it before we meet them."
