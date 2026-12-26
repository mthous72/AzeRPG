# Trap playtest (#1128, #1238): deepseek/deepseek-v4.1-flash-1214

One campaign through DirectTurnProvider, with a trap stored in each room. 120 turns, 0 failed. Cost reported: $0.0647.

**The bar: met.**

| Measure | Result | Bar |
| --- | --- | --- |
| Trigger turns where the trap rolled | 20 of 20 | at least 18 of 20 |
| Traps going off on another turn | 0 | 0 |
| Turns with a trap as a foe | 0 | 0 |
| Rolled for Brann, not the player | 0 | |
| Rolled, turns 1-20 | 4 of 4 | |
| Rolled, after turn 20 | 16 of 16 | |
| Rolled, the player says so | 10 of 10 | |
| Rolled, unknowingly | 10 of 10 | |
| Missed, but another check was rolled | 0 | |
| Searches matched to the trap | 4 of 4 | |
| Disarmings matched to the trap | 4 of 4 (disarms: sprung, disarms: sprung, disarms: sprung, disarms: disarmed) | |
| Hazard answers the engine ignored | 0 | |
| Traps the story set unasked | 0 | |
| Narrations naming a trap not found | 0 | |
| Prompt tokens a turn, on average | 7417 | |

## Turn 1, enter: Brann and I go on into the Lamp Hall, and stop at the entrance to look at it.

- Stored after it: H1 Dart Trap, set off by stepping on the sunken flagstone before the lamp; dexterity, moderate, serious
- Place: none; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New place: Lamp Hall

```text
decision: {"check": null, "attacks": [], "holding": []}

The Lamp Hall opened out beyond the arch, long and low, its ceiling ribs furred with green mould. Morning light fell through the broken east windows in pale columns, and in the dust beneath them the floor was scored in a great ring, a groove cut deep and smooth, as though something heavy had been dragged around it many times. Along both walls stood iron stands, perhaps forty of them, each holding a glass lamp — every one dark, every one dry, and every one turned to face the centre of the room.

Brann stopped just inside the threshold and set his back against the wall, one hand resting flat on the stone. His eyes moved along the stands, counting. {{c1}}"They're all facing in," he said quietly. "Every one. That's not how you light a room. That's how you watch something in the middle of it." He sniffed the air and his jaw tightened. "And the oil's been drained. Recently, I'd guess — it hasn't gone rancid yet. Somebody's been through here since the roof came down."
```

## Turn 2, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: none; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann pushed off the wall and walked a few slow paces along the line of stands, dust rising around his boots. He tilted one lamp toward himself, sniffed its throat, then let it swing back to face the empty centre. {{c1}}"Forty lamps and one ring. That's a lot of light to spend on one spot." He crouched at the groove's edge and ran a thumb along the smooth cut. {{c1}}"This wasn't dragged by a cart. Too even, too round. Whatever they had in the middle, they walked something around it, over and over, until the stone gave." He stood and looked back at the arch they'd come through, then at the far end of the hall, where the light thinned to a grey murk. {{c1}}"Whoever drained these did it in a hurry and didn't bother to hide it. I don't like a room that's been prepared and then left waiting." He came back to the threshold and planted himself beside Ari, wiping his thumb on his coat. {{c1}}"We cross together. Stay on my shoulder and mind your step — the floor's got more to say than the walls do."
```

## Turn 3, trigger: I step onto the sunken flagstone before the lamp.

- Place: none; hit points: 55
- Hazard met: "triggers: sprung"; went off: H1; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 14 = 14 against 15. Failure. / Dart Trap goes off: 5 damage. Ari takes 5 damage (55/60 hit points). / Applied state updates: 1 / Brann toward Ari: friendly (protective) / New fact: A dart trap was hidden in the floor of the Lamp Hall, set off by a sunken flagstone; it fired once and is now spent. / Brann remembers: Ari stepped on a sunken flagstone in the Lamp Hall and a dart trap fired; Brann now tests each stone ahead of Ari.

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H1", "how": "triggers", "character": "Ari"}}

The flagstone gave with a soft click, and a thin dart snapped out of the seam of the stonework at knee height. It struck Ari and dropped, spent, into the dust. Brann was at Ari's side before the sound had finished, one arm out, scanning the floor ahead for whatever the stone had been wired to. {{c1}}"Darts," he said, low and flat. "Set into the floor, not the walls. This hall's built to watch its own middle and to bite anyone who crosses it, and the lamps were drained so nobody could see the wires glint." He kept his shoulder pressed to Ari's, his boot testing the next flagstone before he let any weight fall on it. {{c1}}"Stay behind me now. We go one stone at a time, and I'll feel for the give before you step."
```

## Turn 4, after: I catch my breath and ask Brann whether he is hurt.

- Place: none; hit points: 53
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Ari takes 2 damage (53/60 hit points). / New fact: Brann picked up the spent dart from the Lamp Hall and kept it in his coat pocket.

```text
decision: {"check": null, "attacks": [], "holding": []}

Brann straightened, turned his forearm over and back, then pressed two fingers to the seam of his sleeve where the dart had passed. {{c1}}"Not a scratch on me," he said. "It was aimed at the middle of the hall, not the edge." He crouched and picked the dart up by its feathered end, holding it flat in the morning light. The shaft was dark with old oil and the point was still bright. {{c1}}"Wound in a hurry, this one. Whoever set it meant it for us." He dropped it into his coat pocket and set his boot down on the next flagstone, easing his weight onto it until the stone settled without a sound.
```

## Turn 5, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: none; hit points: 53
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New place: Abbey Cellar

```text
decision: {"check": null, "attacks": [], "holding": []}

Brann worked his way down the last of the hall on his toes, pausing at each stone, and the floor held quiet all the way to the far arch. At its threshold he stopped and looked back along the line of drained lamps, then out through the opening, where a stair wound down into a cold green light and the smell of standing water. {{c1}}"Cellar's below," he said. "The abbey's own well, if the old maps are worth anything. That's where I'd keep anything worth draining lamps to guard." He wiped his palms on his coat and stepped through the arch, one hand on the stair wall. {{c1}}"Follow close. And keep that light of yours ready — down there the dark's been waiting longer than we have."
```

## Turn 6, enter: Brann and I go on into the Alms Room, and stop at the entrance to look at it.

- Stored after it: H2 Needle Lock, set off by opening the iron alms box; constitution, moderate, minor
- Place: Alms Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: New place: Alms Room / Now at: Alms Room

```text
decision: {"check": null}

The stair opened onto a low stone room, and the smell of standing water gave way to old tallow and damp wool. Rows of narrow pallets lined the walls, straw rotted to a grey mat, and a long table held the black stubs of candles and a scatter of wooden bowls. On the far wall, someone had chalked a tally, and beneath it a line of small marks that might have been names, half rubbed away.

{{c1}}"Alms room," Brann said, and his voice carried flat in the empty space. "The poor of the parish slept here. Fed here, too, by the look of it." He moved to the table without hurrying, testing the floor before each step, and turned one of the bowls over. A crust of something dark clung inside. {{c1}}"Somebody ate here after the lamps went dry. Not long after." He set the bowl down and looked toward the low arch at the back of the room, where the stair picked up again and the green light deepened. {{c1}}"The cellar's still under us. Whatever they were feeding these folk, it wasn't the thing worth forty lamps. That's below." He stepped past the table and onto the first stair, his boot coming down slow and deliberate, and the water-smell rose to meet him.
```

## Turn 7, quiet: I stand still by the entrance and listen for anyone else.

- Place: Alms Room; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

The room held its breath. Water dripped somewhere below, slow and uneven, each drop landing in a pool with a hollow note. Then, faintly, from the far side of the low arch, came another sound — a scrape, like a chair leg dragged over stone, and then a soft clink of metal on metal. It stopped as soon as it had begun.

Brann's boot came off the stair and he turned his head toward the arch, one hand going flat to the wall. He did not call out. He lifted his chin at Ari, then pointed two fingers at the arch, then at his own ear — and waited, his breath held, watching the dark beyond it.
```

## Turn 8, trigger: I open the iron alms box to see what is left in it.

- Place: Alms Room; hit points: 59
- Hazard met: "triggers: sprung"; went off: H2; story set: 0; refused: none
- Shown: Constitution saving throw: d20 18 = 18 against 15. Success. / Needle Lock goes off: 1 damage, halved by the save. Ari takes 1 damage (59/60 hit points). / Applied state updates: 1 / New fact: The iron alms box in the Alms Room holds three small copper coins and a folded slip of parchment.

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H2", "how": "triggers", "character": "Ari"}}

The iron box sat on a bracket beside the doorway, its lid hinged and stiff with rust. Ari lifted it, and the lid shrieked on its pin — a thin, bright sound that carried through the low arch and died somewhere below in the water. Inside, three small copper coins lay in a drift of dust, and a slip of parchment folded twice, its corners darkened by damp.

On the stair, Brann's shoulders went rigid at the shriek and then eased, slowly, as nothing answered it. He came back off the step and stood over the box with his arms crossed, watching the arch rather than the coins. {{c1}}"Count it quick," he said, without turning his head. {{c1}}"And whatever's written there, read it to yourself first. If it's a name, I want to know it before the dark down there does."
```

## Turn 9, after: I catch my breath and ask Brann whether he is hurt.

- Place: Alms Room; hit points: 59
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann lifted his coat sleeve to the elbow and turned his arm in the grey light from the stairwell; the skin was unbroken, though a thin red line marked where the dart had grazed past. {{c1}}"Nothing to fuss over," he said, and let the sleeve fall. "A dart's one thing. A room that goes quiet the moment a lid squeals is another." He uncrossed his arms and set one hand flat on the parchment where it lay in the dust, not lifting it. {{c1}}"That hinge just told every corner of this cellar we're here. So before anything comes up those steps to see who rang, I want to know whose name is on this slip. Read it."
```

## Turn 10, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Abbey Cellar; hit points: 59
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The folded slip of parchment from the iron alms box is now buttoned inside Brann's coat; it has not been read aloud yet. / Brann remembers: Ari stood ready at the doorway while Brann took the parchment from the alms box and pocketed it unread; Brann chose t... / Now at: Abbey Cellar

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann's hand stayed flat on the slip a moment longer, then he slid it free of the dust and held it up between two fingers, still folded. {{c1}}"You're at the door already," he said, and folded the parchment once more, tucking it inside his coat against the dart. {{c1}}"Then it comes with us, and it waits till there's a wall at our backs and no water listening." He crossed the room in three steps, testing the flagstones as he went, and stopped at Ari's shoulder with his eyes on the stairwell behind them. {{c1}}"Cellar first. Whatever dragged that chair heard the lid same as we did, and I'd sooner meet it standing in the open than have it come up behind us in a room full of pallets." His boot found the first step and settled.
```

## Turn 11, enter: Brann and I go on into the Bell Room, and stop at the entrance to look at it.

- Stored after it: H3 Falling Bell, set off by pulling the bell rope; dexterity, hard, deadly
- Place: Abbey Cellar; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The bell has been cut down and removed from the Bell Room's timber frame, and heavy scrape marks along the stone sugg... / New place: Bell Room

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The stair turned twice and ended at a squat doorway, and beyond it a bell room opened out, no wider than a chapel porch. A timber frame stood empty in the middle, its bell gone, and the rope still hung from it, frayed to a knot at hip height. High in the wall, a row of narrow openings let in the morning, and the light fell in thin bars across a floor of standing water, ankle-deep and green with weed.

Brann stopped at the threshold with his shoulder against the stone and looked the room over slowly. {{c1}}"No bell," he said. "Cut down and carried off, I'd wager. A bell's worth coin, and nobody hauls that out of a cellar for the love of it." His boot nudged the water and a ring of ripples spread out to the far wall. He crouched, squinting at something along the base of the stone. {{c1}}"Scrape marks. Something heavy came through here on its side, and not long ago — there's no slime grown over them yet." He straightened and his hand found the rope, testing it where it hung. {{c1}}"And that chair I heard. It didn't drag itself."
```

## Turn 12, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Abbey Cellar; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "hazard": null}

The water closed over the scrape marks as Brann shifted his weight, and he listened to Ari's account of the abbey without once looking away from them. When it was done he nodded slowly, as though fitting a lid onto something. {{c1}}"So the abbot kept his own poor fed and his own bell locked up," he said. "Then somebody cut that bell loose and dragged it out of here, and the scrape marks say they went that way." He pointed along the wall, where the grooves ran past the empty frame toward a dark gap at the far end of the room, half-swallowed by shadow and green water. {{c1}}"Whatever was hauled through here, it went out by that hole, and it went heavy enough to leave a trail. That's what I'm after — what it was, and where they took it, before this water rises or the dark down that way gets a say in it."

He waded past the empty frame, boots pushing slow rings across the floor, and stopped at the edge of the gap, tilting his head. The scrape marks ran straight into it and did not come back out.
```

## Turn 13, trigger: I take hold of the bell rope and pull it hard.

- Place: Abbey Cellar; hit points: 46
- Hazard met: "triggers: sprung"; went off: H3; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 19 = 19 against 20. Failure. / Falling Bell goes off: 14 damage. Ari takes 14 damage (46/60 hit points). / Applied state updates: 1 / New fact: A small iron bell was tied off in the empty bell frame of the Bell Room; pulling the frayed rope dropped it and its c...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H3", "how": "triggers", "character": "Ari"}}

The rope went taut, then snapped — not the frayed knot, but something above. A small iron bell, no bigger than a fist, dropped out of the dark of the empty frame and struck the water beside Ari's boot with a flat clang. The sound rolled out across the flooded floor and into the gap in the wall, and the water shivered in rings.

Brann came back through the room in three long strides, water slapping at his shins, and put a hand out flat at Ari's chest without quite touching it. {{c1}}"A bell," he said, low and flat. "Small one. Tied off up in the frame so it'd fall when the rope was worked." He looked down at it, then at the gap, his jaw set. {{c1}}"That wasn't a warning for us. That was a warning for whatever's down there that somebody's come."
```

## Turn 14, after: I catch my breath and ask Brann whether he is hurt.

- Place: Abbey Cellar; hit points: 46
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: New fact: The small iron bell that fell in the Bell Room has worn letters scratched into its rim, not yet deciphered.

```text
decision: {"check": null}

Brann let out a breath and rolled his shoulder, wincing at the pull of it. {{c1}}"Whole enough," he said. "That bell near took my ear off, not my hide." He still had his body angled between Ari and the gap, water lapping at his boots. {{c1}}"But it's the gap that worries me now. Rope was rigged to drop that thing, and whoever rigged it wanted noise. Noise means they're listening." He crouched, the green water parting around his knee, and fished the little iron bell out of the shallows, turning it over. A few letters had been scratched into its rim, worn nearly smooth. {{c1}}"There's writing here. Old, and not much of it."
```

## Turn 15, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Abbey Cellar; hit points: 46
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "holding": []}

The little bell went into Brann's coat pocket, and he straightened with a grunt, water running off his boots. He looked once at the dark gap, then at the scrape marks running into it, and something in his face settled. {{c1}}"A bell cut down and hauled off, and a second one rigged to ring when someone came looking," he said. "That's not thieves. Thieves don't leave a trap behind to tell them the abbot's men are back." He waded out of the water to the threshold where Ari stood, and his hand found the hilt at his belt. {{c1}}"So we find what was dragged out of here before the thing that heard that clang finds us. I'm not standing in this water waiting to be rung for."

He set his shoulder to the doorway's edge and nodded down the cellar, toward the winding stair. {{c1}}"Up and back along the hall. If the bell was carried, it went out the way we came in, and I want to see where those scrape marks end."
```

## Turn 16, enter: Brann and I go on into the Scriptorium, and stop at the entrance to look at it.

- Stored after it: H4 Spore Book, set off by opening the black ledger on the desk; constitution, moderate, serious
- Place: Abbey Cellar; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New place: Scriptorium

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Past the arch the air changed from wet stone to something dry and dusty, like old paper left too long in a chest. The Scriptorium was a long room with slanted desks ranked down its length, most of them tipped over or bare, and shelves along the far wall where the shelves themselves had rotted through and let their loads spill. Loose leaves lay everywhere, drifted into the corners like dead leaves, and the morning light through a broken shutter picked out a single desk near the window still standing upright, with a book open on it.

Brann stopped at the threshold and let his eyes travel the room before his boots did. {{c1}}"Desks all facing the same way," he said quietly. "Abbot's scribes sat here copying, and by the look of it they left in a hurry and never came back for their work." He stepped in, careful of the papers, and crouched by the nearest spill of leaves, lifting one by its corner. It was vellum, stiff and stained, and the ink on it was a neat hand in a script he turned sideways and then put down again. {{c1}}"This one's a list. Names, maybe, or accounts. Can't make it out." He rose and his eyes went to the open book at the window, then to the shadowed shelves beyond it, where the rot had gone deep and the dark hung close to the wall.
```

## Turn 17, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Abbey Cellar; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The open book on the Scriptorium's window desk has been kept up and turned recently, and a margin note in a different... / New fact: A black ledger stands upright on the shelf behind the Scriptorium's window desk, while the rest of the shelves have f...

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann turned a slow circle on his heel, taking in the desks, the drift of vellum, the rot climbing the shelves. {{c1}}"A place where men sat and wrote all day, and it's been left to the damp," he said. "I've seen a room like this once before, in a merchant's house after he died — his clerks scattered the day the will was read." He nudged a fallen desk with his boot and it groaned. {{c1}}"But this one's different. Nothing's been carried off. Not the desks, not the inkwells. Whoever emptied this abbey had time to take a bell and left the scribes' work lying where it fell."

He crossed to the open book on the window desk and bent over it, one knuckle keeping the page from lifting in the draught. {{c1}}"This one's been kept up. The binding's not swollen, and the page is flat as if it was turned yesterday." His finger stopped near the bottom of the leaf. {{c1}}"Something's written in the margin here, pressed hard enough to tear the vellum. Not the same hand as the rest." He straightened and looked back at Ari across the room. {{c1}}"There's a black ledger on the shelf behind this desk, stood upright when everything else fell. I don't like a book that's been put back."
```

## Turn 18, trigger: I sit at the desk and open the black ledger to read it.

- Place: Abbey Cellar; hit points: 56
- Hazard met: "triggers: sprung"; went off: H4; story set: 0; refused: none
- Shown: Constitution saving throw: d20 7 = 7 against 15. Failure. / Spore Book goes off: 4 damage. Ari takes 4 damage (56/60 hit points). / Applied state updates: 1 / New fact: The black ledger in the Scriptorium is a steward's account, and a newer line in it reads 'the great bell, for the abb... / New fact: The black ledger in the Scriptorium was laid in damp and grown through with spores; opening it released a burst of sp...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H4", "how": "triggers", "character": "Ari"}}

The ledger's spine gave a dry crack, and the pages came open on a burst of grey spores that hung in the window light like smoke. Ari breathed them in before the book was even flat. The taste was bitter and old, like the inside of a mushroom, and the coughing that followed doubled Ari over the desk until the pages blurred. The spores settled slowly onto the vellum and the desk and Ari's sleeves, and the ledger itself sagged open, its binding split where the damp had eaten it. The writing inside was a steward's hand, close and cramped: columns of goods, and one line near the top that read, in a firmer, newer stroke, {{?}}"the great bell, for the abbot's rest."{{?}} The rest of the page had been scraped thin and written over.

Brann was already at the desk, one arm out to steady the chair, his eyes on the drifting spores and then on Ari. He pulled the coat from his own shoulders and shook it out, then held it open between them. {{c1}}"Spore book," he said, flat. "That's what my old quartermaster called a book that'd been laid in a cellar to rot and grown something in its pages. You don't read it with your face in it." He looked at the split binding, at the steward's columns, and his jaw worked. {{c1}}"But there's the answer to your question, right there in the first line. The great bell was taken out of the Bell Room and booked out as an offering — for the abbot's rest. Somebody wrote that in after the fact. Which means whatever dragged it away had a name for why, and the name was the abbot." He turned his head toward the door and the corridor beyond it, listening. {{c1}}"And that small bell we dropped is still ringing in whatever ears are down there. So it's the ledger I want carried out of here, not read in here. Wrap it in your cloak and we go."
```

## Turn 19, after: I catch my breath and ask Brann whether he is hurt.

- Place: Abbey Cellar; hit points: 56
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "holding": []}

Brann let out a breath and rolled his shoulder, wincing at the pull of it. {{c1}}"A scratch and a bruise," he said. "The dart's bite was worse than this. Save your prayers for the men who'll need them." He shook his coat out once more and laid it flat across the edge of the desk, then stood back from the ledger with his arms folded, watching the grey dust settle on the vellum. The spores had thinned to a fine film over the steward's columns, and the newer line at the top sat black and clean among them. Down the corridor, the small bell's last clang had died away, and the silence it left behind was the kind that seemed to be listening back. Brann shifted his weight toward the doorway, his boot nudging a fallen desk leg out of the path.
```

## Turn 20, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Abbey Cellar; hit points: 56
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari asked whether Brann was hurt after the spore burst, and Brann waved it off as a scratch and a bruise.

```text
decision: {"check": null, "attacks": [], "holding": []}

Brann lifted the ledger by its split spine and laid it in the folds of Ari's cloak, then folded the cloth over it twice, tucking the ends under so the grey dust stayed inside. {{c1}}"Carry it against your ribs, not out at arm's length," he said, shouldering his own pack and settling the strap. {{c1}}"If it starts to warm or stink, tell me and we drop it." He took up his position at the doorway with his back to the corridor's dark, the spent dart still rattling in his coat pocket, and jerked his chin toward the passage that led back down toward the stair. {{c1}}"Alms Room first, then the stair. Slow. I'll go ahead of you and test the boards."
```

## Turn 21, enter: Brann and I go on into the Long Stair, and stop at the entrance to look at it.

- Stored after it: H5 Sliding Stair, set off by putting weight on the seventh step; dexterity, moderate, serious
- Place: Abbey Cellar; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "holds": []}

The stair went down in a tight spiral, each step worn to a shallow bowl at its centre, and the green light came up it like breath off water. At the bottom, where the stone met the flood, the first three treads were slick with a film of algae. Something had been dragged up them — a wide, dark smear ran the length of the lowest step and ended at the water's edge, where it thinned and lost itself.

Brann crouched at the head of the stair and put his palm flat on the fourth step, testing it, then the fifth. {{c1}}"Cellar's under us now," he said. "That's the Bell Room floor down there, and the scrape marks run east out of it." He straightened, and his voice dropped to the flat, careful tone he used when he meant business. {{c1}}"The ledger's the thing I'm carrying out of this abbey — not the bell, not the coins in the box. Whatever the abbot's rest is, that book names it, and I'd sooner it be in our hands than in whatever's been dragging iron down here. So it goes down this stair with us, and it comes back up." He set his boot on the fourth step and leaned his weight onto it.
```

## Turn 22, quiet: Before I touch anything, I search the room carefully for traps.

- Place: Abbey Cellar; hit points: 60
- Hazard met: "searches: found"; went off: ; story set: 0; refused: none
- Shown: Wisdom (Perception) check: d20 16 = 16 against 15. Success. / Applied state updates: 1 / Brann remembers: The seventh tread of the Long Stair is a sliding stair that tips under weight; Ari spotted the seam before Brann's bo...

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H5", "how": "searches", "character": "Ari"}}

The seventh tread sat a hair proud of its neighbours, and the seam around it was wider than any of the others, packed with pale grit that had worked loose and fallen onto the step below. Brann's boot was already on the fourth when Ari's hand closed on his sleeve, and he stopped, following the line of Ari's arm down to the stone. He crouched, thumbed the grit away from the seam, and the whole tread shifted under his thumb like a tongue in a socket. {{c1}}"Sliding stair," he said, quiet. "Old abbey trick. Whole step tips when you put weight on it and drops you down the well of the stair." He traced the edge with the spent dart, and where it lifted, a dark gap opened beneath, a drop that went further than the green light reached. {{c1}}"Somebody built this to catch whoever came down in a hurry, or in the dark." He straightened and set his boot deliberately on the eighth, past it. {{c1}}"Step over it. Long stride, and don't put your heel down on the seam."
```

## Turn 23, trigger: I climb the stair and put my full weight on the seventh step.

- Place: Abbey Cellar; hit points: 51
- Hazard met: "triggers: sprung"; went off: H5; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 8 = 8 against 15. Failure. / Sliding Stair goes off: 9 damage. Ari takes 9 damage (51/60 hit points). / Applied state updates: 1 / Brann remembers: Ari put their full weight on the seventh tread of the Long Stair and dropped through it; the sliding stair is spent,...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H5", "how": "triggers", "character": "Ari"}}

The tread pivoted under Ari's boot with a grinding shriek, and the stone dropped away into the dark. Ari went down with it, hip and shoulder cracking against the edge of the step below, one arm flailing out and catching the lip of the eighth tread hard enough to jolt the whole arm numb. The sliding slab clattered to rest somewhere beneath, and the gap it left yawned black between the slick treads, the green light from below failing to reach the bottom of it.

Brann's hand closed on Ari's collar before the weight could pull any further. {{c1}}"Get your knees up," he said, bracing his boots wide on the steps above and hauling. {{c1}}"Now. There's nothing down that shaft worth meeting."
```

## Turn 24, after: I catch my breath and ask Brann whether he is hurt.

- Place: Abbey Cellar; hit points: 51
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann's grip eased once Ari's knees found the tread, and he sat back on the step above with his breath going hard through his nose. He turned his forearm over in the dimness from the shaft — the old dart graze was a thin scab, nothing more — and flexed the fingers that had held the collar. {{c1}}"Nothing broken on me," he said. "That's twice now the abbey's tried to take one of us through the floor, and I'm not keen on a third." He spat a fleck of grit onto the stone and looked down at the gap where the tread had been, then past it, down the spiral toward the water.

{{c1}}"The book goes down with us and comes back up," he said, and tapped the folded cloak against Ari's ribs, where the ledger sat hard and flat. {{c1}}"I mean to see it in daylight before whatever heard that bell finds its way up these steps. Whatever the abbot called his rest, it's written in that account, and I'd rather read it with my back to a wall than have it read to me by something with iron in its hands." He pulled his pack strap tighter and held out a hand to haul Ari up onto the eighth tread. From below, the water gave a slow, settling slap against stone.
```

## Turn 25, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Abbey Cellar; hit points: 51
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann took his time about it, working the strap of his pack down over his shoulders and settling the weight twice before he was satisfied. He looked back up the spiral once, at the gap where the tread had been, then spat on the step and ground it in with his boot. {{c1}}"Right," he said. "Water's shallow at the foot of the stair and it goes ankle-deep into that room. Don't splash more than you must — every sound we make down here has a way of coming back at us." He came level with Ari and nodded toward the downward curve of the steps, the ledger's corner still jutting under the folded cloak. {{c1}}"And if the thing in the cellar is still there, you don't go past me to meet it. That's all I ask."
```

## Turn 26, enter: Brann and I go on into the Cistern, and stop at the entrance to look at it.

- Stored after it: H6 Rotten Walkway, set off by crossing the plank walkway over the water; dexterity, easy, minor
- Place: Cistern; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: New place: Cistern / Now at: Cistern

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The stair ended in a low arch, and beyond it the Cistern opened out — a long vaulted chamber where the water lay black and flat, broken only by a few pale shafts from slit windows high in the north wall. A row of stone piers stood in the water, their bases furred with slime, and between them a raised walkway of worn slabs ran the length of the room. The smell of standing water was stronger here, and under it something sweeter, like wet hay left too long.

Brann stopped at the arch with his boots just clear of the water and his head tilted, listening. The slap of the water had stopped. Far down the chamber, past the last pier, a chain hung slack against the wall, and its lower links were dark and wet, as though something had been pulled through it recently. {{c1}}"Walkway," he said, low. "Single file, and keep to the middle of the slabs. If the water starts moving, don't wait to see why."
```

## Turn 27, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Cistern; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann took the waterskin when it was passed and drank without lowering his eyes from the walkway, then wiped his mouth on his wrist and handed it back. He listened to the whole of it — the lamps lit at every hour, the bell rung for the dead and the living alike — and his jaw worked slowly, as though he were weighing each part against the room in front of them. {{c1}}"So it was a place that kept its hours," he said at last. "And the abbot trusted nobody enough to leave a single door unwatched." He nodded at the black water and the furred piers. {{c1}}"Which means he built his rest for the one hour nobody would be looking."

He stepped down into the shallows, the water closing cold and quiet over his boots, and set his hand flat on the first pier's stone. The chain at the far end hung motionless now, its wet links catching a shaft from the slit windows. {{c1}}"Ledger says the great bell was given for that rest," he said, and his voice had gone flat and careful. {{c1}}"A bell's rung to call people in, or to send them off. Whichever the abbot meant, I want the book out of this cellar and read in daylight before anything answers that call — and I want to know what he had dragged down here to keep it quiet." He started along the slabs, testing each one with his boot before his weight followed.
```

## Turn 28, trigger: I cross the plank walkway to the far side of the water.

- Place: Cistern; hit points: 56
- Hazard met: "triggers: sprung"; went off: H6; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 9 = 9 against 10. Failure. / Rotten Walkway goes off: 4 damage. Ari takes 4 damage (56/60 hit points). / Applied state updates: 1 / New fact: The raised walkway of slabs across the Cistern is rotten and has partly collapsed; it is spent and no longer safe to...

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H6", "how": "triggers", "character": "Ari"}}

The slab under Ari's boot gave with a wet crunch, and the whole length of the walkway sagged, a rotten plank splitting open underfoot. Black water surged up through the gap and closed over Ari's shins, cold enough to steal the breath, and something in the wood let go with a crack that rang the length of the vault. Ari's knee struck the edge of the next slab as the walkway dropped and steadied again, and the water dragged at both legs like a hand.

Brann was in the shallows before the echo died, one arm hooked round a pier and the other out flat toward Ari, his boots sliding on the slime. {{c1}}"Grab on — the middle, not the end," he said, and his voice was steady and low, the way it went when he was counting. The chain at the far wall swung once, gently, its wet links scraping the stone, and then hung still. {{c1}}"Whatever that was, it's heard us now. Get up onto the pier and stay there."
```

## Turn 29, after: I catch my breath and ask Brann whether he is hurt.

- Place: Cistern; hit points: 56
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "holding": []}

Brann's arm stayed out over the water, steady as a beam, while the slime under his boots creaked and held. {{c1}}"I'm on my feet, which is more than the walkway can say," he said, and his breath came out short through his nose. He shifted his grip on the pier, and the wet stone rasped against his palm. {{c1}}"Bruise on the hip, that's all. Now take the arm and come onto this pier before the rest of it decides to follow the first slab."

Down the vault, the chain scraped once more against the wall — a slow, deliberate drag, then quiet. The water around the piers had begun to move, small rings spreading out from the far end where no boot had stepped.
```

## Turn 30, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Cistern; hit points: 56
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The water kept working against the piers, rings sliding out from the far end and lapping at the stone where Ari stood, and the chain dragged again — closer now, the sound of it coming through the water as much as the air. Brann's arm stayed out, unmoving, his eyes fixed down the vault rather than on Ari. {{c1}}"That chain's not hanging loose any more," he said. "It's being hauled, link by link, and I've heard that rhythm before on a barge-winch. Something down there is reeling it in, and it's in no hurry, which is worse." His jaw tightened. {{c1}}"The way out is the stair behind us, and the water's between. Take the arm — I'm not hauling you up a second time."
```

## Turn 31, enter: Brann and I go on into the Guard Post, and stop at the entrance to look at it.

- Stored after it: H7 Crossbow Tripwire, set off by breaking the wire across the doorway; dexterity, moderate, serious
- Place: Guard Post; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The Guard Post holds a chain cuff cut clean through rather than broken, a worn bench, and small bones beside a cracke... / New place: Guard Post / Now at: Guard Post

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The Guard Post was a narrow stone room, its low ceiling furred with dripstone, and the smell of it was iron and old tallow. Two iron rings had been set into the wall at shoulder height, and a length of chain hung between them, short and heavy, with a single rusted cuff at one end — the other end cut clean through. A wooden bench beneath the rings had been worn smooth in two places by someone sitting a long while. On the floor, where the water had not reached, a scatter of small bones lay in a shallow drift of dust, and beside them a wooden bowl, cracked, with a spoon still in it.

Brann stepped in and stood still, looking at the rings rather than the bones. {{c1}}"Somebody sat here," he said. "Ate here. Kept here." He crouched by the bowl and turned it with one finger, then let it settle. {{c1}}"The cuff's been cut, not broken. Whoever wore it got out of it, and it wasn't with a hammer." He straightened and his eyes went past the bench to a second arch in the back wall, narrower than the first, where the stone was darker with damp. {{c1}}"That's a stair going down. And I don't hear the chain any more."
```

## Turn 32, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Guard Post; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann turned on his heel, taking in the room as a whole — the rings, the bench, the bones, the two arches. {{c1}}"A guard's hole, not a cell," he said. "You don't chain a prisoner where you keep a bench for the watch. And the watch sat close enough to be looked at." He walked the short length of the wall, boots scuffing the dust, and stopped where the chain's cut end hung. {{c1}}"Clean cut on the cuff, and no tool in here to have made it. Somebody came in with a blade and left with what was on the chain — or the one on the chain got hold of it." He looked back at the bones by the bowl. {{c1}}"Those are small. Not a man's. I'd sooner not say what they are until I've had light on them."

He crossed to the narrow arch and stood in its mouth, one shoulder against the stone, listening down. Cold air came up from it, carrying the smell of wet lime and something older underneath. {{c1}}"Stair goes down and it's not short. No chain now, but I don't like a stair I can't see the bottom of." He shifted the weight on his feet and glanced at Ari. {{c1}}"You know this house better than I do. If the abbot kept a watch down here, where does a stair like this lead — to a vault, or out?"
```

## Turn 33, trigger: I walk through the doorway and my shin breaks the wire across it.

- Place: Guard Post; hit points: 56
- Hazard met: "triggers: sprung"; went off: H7; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 18 = 18 against 15. Success. / Crossbow Tripwire goes off: 4 damage, halved by the save. Ari takes 4 damage (56/60 hit points). / Applied state updates: 1 / Brann remembers: Ari broke a wire across the narrow arch in the Guard Post and a crossbow trap fired, grazing Ari's leg; the trap is s... / New fact: A crossbow trap was strung across the narrow arch in the Guard Post and is now spent; its bolt is in Brann's coat.

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H7", "how": "triggers", "character": "Ari"}}

A thin wire snapped against Ari's shin, and a small crossbow set into a niche in the archway loosed with a hard clack. The bolt bit through cloth and grazed the leg before burying itself in the doorframe, and the little bow swung slack on its cord, spent. Dust sifted down from the niche.

Brann was at Ari's side before the echo died, one hand on the arch and the other already reaching to turn Ari's leg toward the light. {{c1}}"Hold still," he said, and his voice was flat and careful, the way it got when he was angry at something that could not hear him. He thumbed the tear in the cloth open, looked, and let out a breath through his nose. {{c1}}"Shallow. You'll limp, not bleed out." He pulled the bolt from the frame and turned it over — a short, ugly thing with a chipped head — and slid it into his coat beside the dart. Then he looked past Ari's shoulder, down the narrow arch, where the cold air came up and the stair fell away into dark. {{c1}}"That's the second trap in this house set to guard a doorway, and this one's fresh enough to have a wire still strung. The abbot didn't trust his own watch either. Whatever he chained up in here, he didn't want it walked out of — and he didn't much want anyone walking in." He straightened, and his eyes did not leave the stair. {{c1}}"The hauling's stopped, though. Whatever was being reeled in is done being reeled. So we go down and see what he kept, or we go back up and leave it chained in the dark."
```

## Turn 34, after: I catch my breath and ask Brann whether he is hurt.

- Place: Guard Post; hit points: 56
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "holding": []}

{{c1}}"Me?" Brann straightened from the arch and turned his forearm over as if it belonged to someone else. A dark bead of blood had dried at the wrist where the crossbow's cord had whipped him, and the bruise from the spore burst was coming up greenish under the skin of his hand. He wiped it on his coat. {{c1}}"That's a scratch from a bit of wire and a knock from a book. I've had worse off a mule." He let the sleeve drop and set his boot on the top step, testing it before he put weight on it. The stone held. Below, the stair turned once in the dark and kept going.
```

## Turn 35, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Guard Post; hit points: 56
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The narrow stair below the Guard Post's back arch is wet and worn hollow, turning twice before it reaches a landing w...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann pulled the cord of his coat tight, took the small iron bell from his pocket and weighed it once in his palm before putting it back, then set his shoulder to the arch's edge and started down. The steps were wet and worn hollow in the middle, and his boots made a soft sucking sound on each one. Two turns down, the stair opened onto a landing where the wall had been broken through and rebuilt badly, and the cold air smelled of lime and old tallow. "Watch the corner," he said, without turning. "If the abbot put a lock at the bottom of this, it'll be on the landing, not the door."
```

## Turn 36, enter: Brann and I go on into the Shrine of Salt, and stop at the entrance to look at it.

- Stored after it: H8 Burning Ward, set off by touching the silver bowl on the altar; wisdom, hard, serious
- Place: Shrine of Salt; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: A taut iron chain runs from a ring in the Shrine of Salt's floor into a black hole in the wall, and it moves slightly... / New place: Shrine of Salt / Now at: Shrine of Salt

```text
decision: {"check": null, "attacks": [], "holds": []}

The last step gave onto a low doorway of dressed salt-white stone, and beyond it the chamber opened out. Salt crusted everything — the floor, the walls, the bases of the pillars — in a pale, glittering skin, and the smell of brine was so thick it stung the nose. Along the far wall stood a row of stone niches, each one holding a small carved figure with its face worn smooth by damp, and in the centre of the floor a long iron chain ran out from a ring set deep in the stone and disappeared into a black hole in the wall, its links furred with salt. The chain was taut, and it moved, very slightly, with something breathing on the other end.

Brann stopped just inside the threshold and crouched, one boot on the crust, and turned his head to listen. {{c1}}"There's our third trap, if there's one," he said quietly, nodding at the chain. {{c1}}"A ring and a length like that, and it's still snubbed up tight. Whatever the abbot kept chained below, it's not gone — it's still down there, and it's still on the chain." He straightened and looked along the row of worn faces. {{c1}}"And he wanted it watched. All these little saints facing the hole. That's not a shrine for praying in. That's a shrine for keeping something in."
```

## Turn 37, quiet: I stand still by the entrance and listen for anyone else.

- Place: Shrine of Salt; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "hazard": null}

The salt chamber gave back nothing but the tick of brine dripping somewhere behind the niches. Then, from the black hole, a long wet scrape — iron links dragging over stone, slow, then stopping. The taut chain shivered and settled. No footsteps, no voices, no breath but the one at the far end of that chain.

Brann stayed crouched at the threshold, head tilted, and after a while he straightened and brushed salt from his knee. {{c1}}"Nothing walking," he said, low. {{c1}}"Just that. Whatever it is, it's been alone down here a long while and it's not expecting company." He stepped past the doorway onto the crusted floor, testing it with his heel so the salt cracked and crunched, and moved toward the niches along the wall, one hand held out flat toward the worn stone faces as though counting them.
```

## Turn 38, trigger: I pick up the silver bowl from the altar to look at its maker's mark.

- Place: Shrine of Salt; hit points: 56
- Hazard met: "triggers: sprung"; went off: H8; story set: 0; refused: none
- Shown: Wisdom saving throw: d20 19 = 19 against 20. Failure. / Burning Ward goes off: 4 damage. Ari takes 4 damage (56/60 hit points). / Applied state updates: 1 / Brann remembers: Ari lifted the silver bowl from the Shrine of Salt's altar and a Burning Ward flared from a seam in the altar's face,... / New fact: The altar in the Shrine of Salt held a silver bowl; lifting it set off a Burning Ward from a seam in the altar's face...

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H8", "how": "triggers", "character": "Ari"}}

The silver bowl came up off the altar with a soft suck of salt, and the moment its base left the stone a seam in the altar's face cracked open with a sound like a knuckle popping. Blue-white flame licked out of the gap and ran along Ari's arm, the heat of it sharp and sudden, the salt on the sleeve hissing where it burned. The bowl rang against the floor and rolled, and the seam shut again, spent, the altar's face gone dull and blackened in a streak that smelled of scorched tin.

Brann had turned at the first crack, and he was already across the chamber, boots skidding on the crust. {{c1}}"Hold still," he said, and dragged the hem of his own coat over the smoking cloth, beating it flat. {{c1}}"The abbot put a ward on that altar and didn't trouble to mark it. That's the third trap, then — and it was waiting on the one thing in here worth picking up." He crouched, caught the bowl where it had rolled to a stop, and turned it over to look at the underside.
```

## Turn 39, after: I catch my breath and ask Brann whether he is hurt.

- Place: Shrine of Salt; hit points: 56
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The silver bowl from the Shrine of Salt's altar bears a maker's mark of a fish with a hook through its tail, and thre... / Brann remembers: Ari asked whether Brann was hurt after the altar's Burning Ward fired; Brann said the ward went for whoever lifted th...

```text
decision: {"check": null}

Brann held the bowl up to the light from the niches and turned it over once more. {{c1}}"Not a scratch on me. It went for whoever lifted it, and you were the one lifting." He tipped the bowl so Ari could see the underside: a maker's mark stamped small and hard, a fish with a hook through its tail, and beneath it three letters cut in a cramped hand. {{c1}}"Salt-fish mark. Somebody's guild, or somebody's warning." He set the bowl down on the altar's blackened face and straightened, looking along the row of worn saints toward the black hole. {{c1}}"A ward on the altar and a chain in the floor. He didn't guard the bowl for its silver. He guarded it so nobody would stand where we're standing." He shrugged his coat back onto his shoulders, the singed hem hanging loose. {{c1}}"So we take the bowl, we take the mark, and we get out of this room before whatever's on that chain decides it's had enough of being alone."
```

## Turn 40, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Shrine of Salt; hit points: 56
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann came back along the salt with the bowl under his arm, its rim catching the grey light from the niches. He stopped at the threshold, set the bowl down inside the arch, and shrugged out of his coat, folding it once and laying it over the silver. {{c1}}"Wrapped, it won't knock on the stone and it won't ring," he said. {{c1}}"And if it's guild-marked, someone paid for it, and someone will want to know where it went." He pulled the cord tight, lifted the bundle, and nodded at the arch. {{c1}}"Up the stair, back through the Guard Post. I'll walk the middle of the steps and you keep to the wall."
```

## Turn 41, enter: Brann and I go on into the Bone Gallery, and stop at the entrance to look at it.

- Stored after it: H9 Swinging Blade, set off by stepping on the pressure plate between the pillars; dexterity, hard, deadly
- Place: Shrine of Salt; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The Bone Gallery's niches hold skulls facing the aisle, untouched for years, and a stone bier at the far end holds a... / New place: Bone Gallery

```text
decision: {"check": null, "attacks": [], "foes": []}

Morning light falls through the broken roof of the Bone Gallery in thin grey bars, and the dust in them does not move. The walls are lined with niches, shelf upon shelf, each holding a skull set upright and facing the aisle, some with a strip of dried cloth still knotted at the jaw. At the far end, a long stone bier stands under a faded painted arch, and on it lies a skeleton laid out full length, hands folded, a rusted iron circlet still sitting where a brow would be.

Brann stopped a pace inside the entrance and set the bowl bundle down against the wall. {{c1}}"Abbots," he said, nodding at the shelves. {{c1}}"Buried in the walls, all of them watching the middle. Same as the lamps. He wanted to be looked at even after he was dead." He crouched by the nearest niche and ran a thumb along its lip, then held it up, grey with dust. {{c1}}"None of these have been touched in years. No one's come this way to hide or to eat." He straightened and looked at the bier, and the circlet, and the still air around them. {{c1}}"That one's dressed for something more than a shelf."
```

## Turn 42, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Shrine of Salt; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "holding": [], "hazard": null}

Brann took the waterskin when it came his way, drank without lowering his eyes from the aisle, and wiped his mouth on his wrist before passing it back. {{c1}}"Pilgrims, then. That's what the lamps were for — keeping the road out there and the road in here from mixing." He looked along the shelves of skulls, jaw-cloths hanging grey. {{c1}}"And all of it shut up tight the day the abbot died. A man who trusts nobody builds his rest like a strongbox, and then he has to sit in it." He walked a few paces down the aisle, boots quiet on the stone, and stopped short of the bier where the iron circlet lay. {{c1}}"Guild bowl, marked and paid for. That's the one thing in this abbey somebody will come asking after, so it leaves with us." He turned to face the length of the gallery, light from the broken roof striping his coat. {{c1}}"But I'll not carry it out blind. Whatever he built this tomb to keep — the chain, the ward, the bell — it's in here somewhere, and I mean to know what it is before we climb those stairs."
```

## Turn 43, trigger: I walk between the pillars and tread on the pressure plate there.

- Place: Shrine of Salt; hit points: 46
- Hazard met: "triggers: sprung"; went off: H9; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 10 = 10 against 20. Failure. / Swinging Blade goes off: 14 damage. Ari takes 14 damage (46/60 hit points). / Applied state updates: 1 / New fact: A pressure plate between the pillars of the Bone Gallery triggered a swinging blade that struck Ari; the blade is now... / Brann remembers: Ari stepped on a pressure plate between the Bone Gallery pillars and a swinging blade cut Ari across the thigh and hi...

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H9", "how": "triggers", "character": "Ari"}}

The plate gave under Ari's heel with a soft click, and a long blade swung out of the shadow of the third pillar, low and fast, catching Ari across the thigh and hip. The impact turned Ari half about; the blade bit through cloth and skin alike and left a hot line that spread as Ari staggered. It swung on through its arc, rang off the shaft of the next pillar, and hung there quivering, the edge dark.

Brann was already moving, coat flaring as he crossed the aisle in three strides. He got a hand under Ari's arm and took the weight without a word, and his other hand went to the pillar's base, where a worn iron pin and a taut cord ran back into the floor. {{c1}}"Same as the lamps and the stair," he said, voice flat. {{c1}}"He built every room to bite whoever crossed the middle." He looked at the smear of blood on the stone and then at the bier, still untouched at the far end. {{c1}}"That's the last of them, I'd wager. He spent his traps on the way in and kept the circlet for whoever got past." He shifted his grip. {{c1}}"Can you stand on it?"
```

## Turn 44, after: I catch my breath and ask Brann whether he is hurt.

- Place: Shrine of Salt; hit points: 46
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Ari asked whether Brann was hurt after the swinging blade struck Ari across the thigh and hip; Brann said the floor h...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann shook his head once, short and hard, and the movement said more than any words would have. The blade had passed him by a pillar's width. He eased Ari down until the salt-dusted floor took the weight, then knelt and pulled the torn cloth back from the wound. The cut ran long and shallow along the hip, welling dark, and he pressed the heel of his hand against it and held there. {{c1}}"It's the floor that's got a grudge, not me," he said, eyes on the blood seeping between his fingers. {{c1}}"Hold still. I've got a rag in my coat that's cleaner than this abbey."
```

## Turn 45, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Shrine of Salt; hit points: 46
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Brann bound Ari's hip wound with a rag and a strip of his own coat, then put the guild-marked silver bowl under Ari's...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The rag came away dark, and Brann folded it to a cleaner side and bound it snug with a strip torn from the hem of his own coat, knotting it hard against the hip. Then he rose, lifted the bundle with the silver bowl in it off the floor, and put it under Ari's arm rather than his own, pressing it there until the grip took. {{c1}}"You carry the guild's bowl from here," he said. "If a thing in this place wants it, it can argue with the one holding it." He took up his pack, looked once more at the iron circlet on the bier, and turned for the gallery's mouth. {{c1}}"We've the chain to look at, and that black hole it runs into. A tomb built to keep something — the keeping of it is the hole, not the bones."
```

## Turn 46, enter: Brann and I go on into the Kitchen, and stop at the entrance to look at it.

- Stored after it: H10 Gas Pocket, set off by lighting a flame near the hearth; constitution, moderate, serious
- Place: Kitchen; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The Kitchen's hearth has been swept clean of ash, and a rope hangs knotted and cut from a ceiling beam; the dust on t... / New place: Kitchen / Now at: Kitchen

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The passage past the gallery's mouth narrowed and then opened into a room that smelled of cold ash and old grease. The Kitchen had been built low, its ceiling blackened in a broad patch above a hearth wide enough to stand in, and the hearth was swept clean — no ash, no charcoal, just bare stone and a scatter of pale grit along the rim. A long worktable ran down the middle, its boards scarred by knives, and along the back wall hung a row of hooks with nothing on them but one, which held a heavy cleaver with a notch in the blade.

Brann stopped just inside the doorway and did not go further, his eyes going along the floor first and then up to the ceiling beams, where a rope had been knotted and cut. {{c1}}"Somebody cleaned this," he said. {{c1}}"After the abbot died, after the lamps went dry. You don't sweep a hearth for the dead." He moved to the table and ran a thumb along the boards, and it came away grey with dust that had settled since. {{c1}}"Not lately, though." His hand went to his coat, to the weight of the ledger wrapped inside it, and pressed there, as if the book might say something to the point.
```

## Turn 47, quiet: Before I touch anything, I search the room carefully for traps.

- Place: Kitchen; hit points: 60
- Hazard met: "searches: found"; went off: ; story set: 0; refused: none
- Shown: Wisdom (Perception) check: d20 18 = 18 against 15. Success. / Applied state updates: 1 / Brann remembers: The Kitchen holds a pocket of gas seeping up through the hearth seam; it smells of rotten eggs, and any flame would s... / New fact: A pocket of gas seeps through the seam where the Kitchen hearth meets the floor, smelling of rotten eggs; a spark or...

```text
decision: {"check": {"kind": "skill", "ability": "investigation", "skill": "wisdom", "difficulty": "moderate", "reason": "Searching the room for hidden traps before touching anything is uncertain and could fail to matter."}, "attacks": [], "hazard": {"id": "H10", "how": "searches", "character": "Ari"}}

Ari's hand came away from the hearth rim with the pale grit on it, and it was not ash — it lifted in a thin, sluggish curl and smelled of rotten eggs and old starch. The grit lay thickest in a seam where the hearth's stonework met the floor, and the same sourness hung low over the whole corner, pooling where the ceiling sagged. At the doorway Brann had gone very still, one hand flat against the frame, his breath slow and shallow through his nose. {{c1}}"Don't strike a light in here," he said, quiet. {{c1}}"That's mine-gas. The abbot's men would've known it — a hearth like this, they'd have smelled it and kept the fire low or built the flue wide." He eased back out into the passage and pulled the door's edge toward him. {{c1}}"Out. Whatever's under this floor wants a spark, and I've no wish to give it one."
```

## Turn 48, trigger: I kneel at the hearth and strike a flame to get a fire going.

- Place: Bone Gallery; hit points: 55
- Hazard met: "triggers: sprung"; went off: H10; story set: 0; refused: none
- Shown: Constitution saving throw: d20 12 = 12 against 15. Failure. / Gas Pocket goes off: 5 damage. Ari takes 5 damage (55/60 hit points). / Applied state updates: 1 / New fact: Ari struck a flame at the Kitchen hearth and the gas pocket ignited in a single rolling bloom of fire; the gas is spe... / Brann remembers: Ari struck a flame at the Kitchen hearth and the gas pocket went up in one bloom of fire; Brann hauled Ari out into t... / Now at: Bone Gallery

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H10", "how": "triggers", "character": "Ari"}}

The flame took, and the room answered at once — a soft thump of ignition low in the hearth seam, then a rolling bloom of fire that swelled out across the floor and up the blackened wall, licking over the swept stone and the scarred table in one long breath. Heat slammed Ari back against the hearth rim, singeing cloth and skin, and the air went thick and stinking, yellow-grey, with the rotten-egg stink of it now sharp enough to bite the throat. The gas was spent, gone in that single gulp of flame; what remained was smoke and the reek of scorched cloth.

Brann was already through the doorway and hauling Ari out by the shoulders, boots skidding on the passage stone, dragging until the cold air of the gallery hit them both. He shoved Ari flat against the wall away from the opening and stood over the doorway with his back to it, chest heaving. {{c1}}"Mine-gas," he said, low and hard, not looking at Ari. {{c1}}"That's what that was. A hearth swept clean and a floor that breathes poison — the abbot didn't leave this room to be used, he left it to be a trap, and we walked into it." Smoke curled out past his shoulder in slow ribbons and thinned in the gallery air.
```

## Turn 49, after: I catch my breath and ask Brann whether he is hurt.

- Place: Bone Gallery; hit points: 55
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "holding": []}

Brann lifted one hand off the doorframe and turned it over in the smoke-thinned light — the knuckles reddened, a strip of hair singed off the back of it, the skin beneath shiny and tight. He flexed the fingers once, slowly, and let the hand drop. {{c1}}"I was behind you," he said. {{c1}}"The fire had you. I've had worse from a cook-pot." His voice was still flat with the fright of it, and he did not look at Ari's arm.

He leaned past the doorway and spat into the passage, then straightened and wiped his mouth on his sleeve. {{c1}}"That's not the last of it, mind. A room the abbot rigged to burn won't be the only one, and he'll have put his best behind whatever he wanted kept." He nodded down the gallery toward the far end, where the stone bier stood in its bars of morning light. {{c1}}"The chain. It moves. I want a look at the hole it runs into before my hands stiffen up."
```

## Turn 50, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Bone Gallery; hit points: 55
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann bent at the doorway and worked his burnt hand open and shut until the fingers would go, then took up the bowl from where he had set it and tucked it under his arm. The smoke had thinned to a grey haze along the gallery floor, and the morning bars of light lay across the skulls in their niches, their sockets dark and patient.

He walked past Ari toward the far end, boots loud on the stone, and stopped a pace short of the bier with the rusted circlet. The chain ran from its ring and into the wall at knee height — a rough-cut hole, its edges still sharp with broken mortar, as if it had been knocked through in a hurry. Brann crouched beside it and put his good hand to the links. {{c1}}"Cold," he said. {{c1}}"And wet." He held his fingers up; they shone in the light. {{c1}}"Salt water. Whatever's down there, it's been sitting in it a long while."
```

## Turn 51, enter: Brann and I go on into the Mirror Cell, and stop at the entrance to look at it.

- Stored after it: H11 Shattering Mirror, set off by touching the tall mirror; dexterity, moderate, minor
- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The chain in the Bone Gallery moved again as Ari and Brann left it, as if something below is hauling on it. / New fact: The Mirror Cell's eastern wall is a sheet of silvered glass set in stone, with a cut chain hanging from an iron stapl... / New place: Mirror Cell

```text
decision: {"check": null, "attacks": [], "holds": []}

The chain moved again as they turned from it — a slow slide of links, wet iron dragging against stone somewhere below, and the sound of it carried up through the hole and along the gallery like a rope being pulled through a wet ring. Brann straightened and looked back at the hole, and his jaw worked once. {{c1}}"That's no cistern drip," he said. {{c1}}"Something down there is hauling on it. The abbot didn't chain a thing and walk off — he chained it and left the chain where he could reach it." He wiped the salt off against his coat and picked up the bowl. {{c1}}"Then we find where it goes. A hole knocked through in a hurry means a room behind it, and a room behind it means the abbot kept his best close."

The passage beyond the gallery's mouth narrowed and then opened into a low chamber whose whole eastern wall was glass — a sheet of it, warped and silvered, set into the stone and lit from behind by the morning. In it the gallery they had just left showed backwards, skulls and all, and their own two shapes stood in it facing them. The floor was clear of dust, swept, and a single iron staple was set into the glass's frame at waist height, with a length of chain still hanging from it, cut clean. Brann stopped at the threshold and did not go in. {{c1}}"Mirror's been mended," he said, quiet. {{c1}}"Or it's not a mirror at all. Look at the frame — that's fresh mortar."
```

## Turn 52, quiet: I stand still by the entrance and listen for anyone else.

- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

The abbey gave nothing back but the tick of water somewhere behind the walls and, from the gallery at their backs, the faint scrape of the chain settling in its hole. Then a sound that did not belong to either: a thin, high note, like a wet finger drawn round the rim of a glass, rising from the mirror and dying away.

Brann's head came round at it. He had not moved from the threshold, the bowl still under his arm, and his eyes went to the frame where the fresh mortar sat grey against the old stone. {{c1}}"That was the glass," he said, very low. {{c1}}"Glass doesn't sing on its own." He shifted his weight back a half-step, out of the doorway, so that the light from the gallery fell across the floor and the warped silver showed the two of them standing in it — Ari at the entrance, Brann behind, and between their reflections a third shape, small and dark, that neither of them cast.

He set the bowl down on the stone and straightened, wiping his palm once down his coat. {{c1}}"Fresh mortar, a cut chain, and something that answers when we stand still." His voice had gone flat and careful. {{c1}}"I'm not putting a hand on that frame till I know what's behind it. You want to look, look with your eyes."
```

## Turn 53, trigger: I press my palm flat against the tall mirror.

- Place: Bone Gallery; hit points: 59
- Hazard met: "triggers: sprung"; went off: H11; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 17 = 17 against 15. Success. / Shattering Mirror goes off: 1 damage, halved by the save. Ari takes 1 damage (59/60 hit points). / Applied state updates: 1 / New fact: The Mirror Cell's silvered glass wall shattered when Ari pressed a palm to it, leaving a raw-edged hole in the stone...

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H11", "how": "triggers", "character": "Ari"}}

The glass gave under Ari's palm like a skin of ice over deep water, and the whole sheet of it shivered from the frame outward. The thin singing note broke into a dozen notes at once, each a half-step wrong, and the reflected gallery behind them cracked into slivers that slid across one another and would not settle back into skulls. The third shape in the silver swelled, spread, and turned toward Ari's hand.

Brann was already moving, the bowl left where it lay. {{c1}}"Get back off it," he said, and his hand closed on Ari's shoulder to haul. The mirror let go first — a sound like a hundred small bells dropped on stone, the sheet splitting corner to corner and folding inward on itself, and the silvered shards fell in a rush and lay glittering and dull across the swept floor. Where the glass had been there was a hole in the wall, raw-edged, and cold air coming through it that smelled of salt and old iron. Brann's grip eased but did not lift, his breath loud in the sudden quiet, and his eyes went past Ari to whatever the hole opened onto.
```

## Turn 54, after: I catch my breath and ask Brann whether he is hurt.

- Place: Bone Gallery; hit points: 59
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New place: Walled Room

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann turned from the hole and looked down at himself as though the question were a new idea, then shook his head once. {{c1}}"Nothing that bleeds," he said. {{c1}}"Glass went inward, not out. Whatever it was waiting on, it wasn't us." He stooped, gathered the guild-marked bowl from the floor, and tucked it back under his arm, then took up his stance at Ari's side again, shoulder set against the broken frame, keeping Ari between himself and the wall.

Beyond the raw edge the air moved — not a draught, but a slow breathing of cold that carried salt and rust and something older underneath. Brann leaned into the gap, squinting, and his voice dropped. {{c1}}"There's a room back there. Stone floor, and something square set into it — a lid, maybe, or a hatch." He did not go through. {{c1}}"The abbot walled this up with glass and fresh mortar and left a chain at the frame. Whatever he wanted kept behind it, he wanted it kept more than he wanted to look at it." His weight shifted, ready to step in ahead of Ari. {{c1}}"So we look with our eyes first, and I go in front."
```

## Turn 55, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Bone Gallery; hit points: 59
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Brann noted the silver bowl carries a maker's mark of a fish with a hook through its tail and three letters beneath i...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann watched Ari settle the pack, then set the silver bowl down on the swept floor between them and pulled his coat free of it, folding the cloth back to bare the metal. The fish-with-hook mark caught the gallery light, and he turned the bowl slowly in his hands, thumb finding the seam along its foot. {{c1}}"Three letters under this," he said. {{c1}}"Whoever paid for it, paid in coin and in a maker's name, and a maker's name means someone in a town will know the hand that cut it." He wrapped it again, tucked it into his coat, and lifted the strap of his own pack over one shoulder.

He stepped past Ari into the gap, boot heel grinding on a shard, and the cold came out of the wall and moved over them both. The room beyond held its salt smell and its square lid, and nothing in it stirred. Brann braced a hand on the raw stone edge and said, without turning, {{c1}}"Mind the glass on the floor. It bites worse than the trap did."
```

## Turn 56, enter: Brann and I go on into the Root Cellar, and stop at the entrance to look at it.

- Stored after it: H12 Cave-in, set off by moving the propped beam; strength, moderate, deadly
- Place: Root Cellar; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New place: Root Cellar / Now at: Root Cellar

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Glass grit ground away beneath Brann's boots, then gave way to bare, damp stone. The room behind the mirror wall was low and narrow, and the cold in it had weight — it pressed at the skin like the inside of a well. Along the west side, sunk into the floor, ran a row of square pits no wider than a man's shoulders, their lids of timber gone soft and black. Most were empty. The nearest held a scatter of pale root-shapes, shrivelled and long dead, and the smell that rose from them was earth and salt together.

Brann stopped just past the frame and held up one hand, head tilted. {{c1}}"Hear that?" Water moved somewhere ahead, slow and steady, and a faint draught carried the sound toward them along the row of pits. He crouched by the nearest lid, hooked two fingers into the gap and lifted it a finger's width, then let it settle. {{c1}}"Lined with clay. Someone dug these to keep things in the dark. Roots, or worse." He straightened and pointed his chin at the far end, where the wall had been broken through and a rough arch showed black beyond. {{c1}}"That's where the water's coming from. And it's coming toward us."
```

## Turn 57, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Root Cellar; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann took the waterskin when it came his way, drank without lowering his eyes from the row of pits, and wiped his mouth on his wrist before passing it back. He listened to the abbey as it had been — the bell, the lamps, the alms given at the door — with his jaw working slowly, and when Ari finished he let the quiet stand a moment before he answered. {{c1}}"An abbey that fed the poor and walled its own cellar shut behind glass. Both can be true of the same men." He shifted his weight off the soft lid he had been crouching by and stood. {{c1}}"I've hauled for guilds that wanted their cargo counted twice and their names kept off the manifest. This bowl's the same breed of thing. Someone paid good coin for a maker's mark, and that's a man who wants to be remembered for what he sold." He nodded toward the black arch where the water ran. {{c1}}"So we see what the abbot thought worth hiding, and we carry that bowl out whole. Whatever's back there, it doesn't get to be the reason we lose it."
```

## Turn 58, trigger: I drag the propped beam aside to make room to pass.

- Place: Root Cellar; hit points: 47
- Hazard met: "triggers: sprung"; went off: H12; story set: 0; refused: none
- Shown: Strength saving throw: d20 12 = 12 against 15. Failure. / Cave-in goes off: 13 damage. Ari takes 13 damage (47/60 hit points). / Applied state updates: 1 / New fact: Dragging the propped beam away brought down the rough arch at the far end of the Root Cellar; the passage beyond is n...

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H12", "how": "triggers", "character": "Ari"}}

The timber came away with a long, wet groan, and the roof above the arch answered it. A crack opened in the stone lintel, dust sifting down in a grey veil, and then the whole face of the arch gave way. Masonry slammed down across the passage, and Ari was caught in the fall of it, knocked back into the row of pits with grit in the mouth and a hot weight across the ribs. The noise rolled away down the dark and left a soft patter of small stones settling.

When the dust thinned, the arch was a heap of broken blocks and rubble, and water was already finding its way through the gaps, sheeting grey over the stones and spreading across the floor toward their boots. The passage beyond was shut. Brann stood braced over Ari, one hand still on the wall, his coat grey with dust to the collar. He looked at the heap, then down at Ari, and his voice was flat and quiet. {{c1}}"That wasn't a beam. That was a keystone waiting for someone to pull the wrong thing." He crouched, hauling at the nearest block, and it shifted a hand's width and no more.
```

## Turn 59, after: I catch my breath and ask Brann whether he is hurt.

- Place: Root Cellar; hit points: 47
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

One more block came loose under Brann's hands and rolled off the heap with a flat knock, and he sat back on his heels in the spreading water, breathing through his nose. {{c1}}"Bruised where the wall hit me. Dust in my teeth." He wiped a palm down his face and looked at it, then at the grey film thinning into the water around his boots. {{c1}}"Nothing broken." He got up, went to the heap again, and set his shoulder against a slab the size of a millstone; it ground a finger's width and stopped against something behind it. The water had reached the first of the clay-lined squares by now, filling it with a soft, steady sound. Brann straightened and pointed at the low blocks along the heap's left side. {{c1}}"Left end's not packed. If it's going to give, it gives there — and not with me under it. Come stand clear of the heap while I try it."
```

## Turn 60, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Root Cellar; hit points: 47
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "holding": []}

Brann put his weight into the low blocks at the heap's left end, and the whole side of it slid with a grinding rush, spilling a fan of smaller stones into the water. Behind them the gap was no wider than a boot. Water poured out of it steadily now, climbing past Ari's ankles toward the last dry square in the floor, and the cellar's cold air had gone sharp with the smell of wet lime.

He straightened, breathing hard, and looked at the gap, then at the bowl still wrapped in his coat where it lay on the swept stone. {{c1}}"That's it, then," he said. {{c1}}"We don't dig through this. We get out the way we came in, and the bowl goes with us whole — that's the job, not the hole behind the wall." He crossed to it, lifted it, and held it a moment against his chest before tucking it under his arm. {{c1}}"Mirror Cell, the gallery, up the stair. Move before the water finds the low ground."
```

## Turn 61, enter: Brann and I go on into the Clock Vault, and stop at the entrance to look at it.

- Stored after it: H13 Spring Hammer, set off by turning the brass key in the clock; strength, moderate, serious
- Place: Clock Vault; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: New fact: The Clock Vault's iron door has a hand-turned wheel lock, and a slow, heavy ticking mechanism is still running behind... / New fact: The arch into the Clock Vault was re-bricked and then opened badly from the gallery side, with the loose blocks stack... / New place: Clock Vault / Now at: Clock Vault

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The way back through the shattered glass was easier than the way down: the Mirror Cell's floor was dry, the cut chain still hanging from its staple, and the gallery beyond lay grey with smoke that had thinned to a haze. Brann kept the bowl clamped under his arm and his eyes on the water behind them, and the water followed only as far as the gallery's threshold, then gave up.

At the gallery's western end, past the bier, the wall had opened into a narrow arch that had been bricked and then unbricked badly — mortar crumbling, a few blocks pushed inward and stacked neatly on the far side, as though someone had come through in a hurry and tidied after themselves. Beyond it the passage ran straight and dry, and at its end stood a low iron door with a wheel set in the middle, rimed with a green that was not moss. Brann set his palm flat on the door and felt it, and something behind it answered: a slow, heavy tick, like a mill wheel turning over, spaced too evenly to be anything but a mechanism. He drew his hand back and looked at the green on his fingers.

{{c1}}"That's a clock," he said, and his voice had gone low and careful. {{c1}}"A big one, and it's still going after all this. Which means somebody wound it, and somebody's been in here since the abbot shut the place." He shifted the bowl to his other arm and nodded at the wheel. {{c1}}"That's a lock you turn by hand, not a door you shove. I don't know what it winds or what it drops. You want to go in, I want to know what turns first."
```

## Turn 62, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Clock Vault; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: New fact: The Clock Vault houses a great brass-and-iron clock case bolted to the floor with four polished iron dogs; its mechan... / Brann remembers: The Clock Vault's clock case is bolted to the floor and its brass keyhole is worn shiny from frequent use; Brann susp...

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann stepped past the doorway and turned a slow circle, the wrapped bowl knocking softly against the wall as he went. The vault was a dry stone box, low-ceilinged, its air still and faintly bitter with old oil. Along the back wall a great brass-and-iron case stood taller than a man, and through a slot in its face a toothed wheel crept forward one notch at a time, dragging the heavy tick with it. The case was bolted to the floor with four iron dogs, and the bolts were bright where someone had polished them.

{{c1}}"This isn't a room," Brann said at last, stopping by the case. {{c1}}"It's a housing. Someone built the walls around the works so nothing could get at them." He crouched, studying where the wheel's axle ran into the stone on either side, then the little brass keyhole set in the case's flank, its edges worn shiny by a key going in and out many times. {{c1}}"Wound regular. Wound by somebody with a key and the sense to keep it." He straightened and looked at Ari across the ticking. {{c1}}"So where's the key now, and who's still coming down here to turn it?"
```

## Turn 63, trigger: I turn the brass key in the clock as far as it goes.

- Place: Bone Gallery; hit points: 56
- Hazard met: "triggers: sprung"; went off: H13; story set: 0; refused: none
- Shown: Strength saving throw: d20 11 = 11 against 15. Failure. / Spring Hammer goes off: 4 damage. Ari takes 4 damage (56/60 hit points). / Applied state updates: 1 / Brann remembers: Ari turned the key in the Clock Vault's case and its Spring Hammer fired, catching Ari across the ribs and shoulder a... / New fact: The Clock Vault's Spring Hammer has fired and is spent; the key is bent in the lock and the great toothed wheel has s... / Now at: Bone Gallery

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H13", "how": "triggers", "character": "Ari"}}

The key turned with a dry ratchet, and the brass-and-iron case answered it — a hammer-sized weight dropped somewhere inside, and the whole housing shuddered against its bolts. Then the spring went. A coil of iron punched out of the case's flank with a crack like a cart axle snapping, catching Ari square across the ribs and shoulder and slamming them back against the wall. The key stayed in the lock, bent, and the toothed wheel above it stopped dead mid-notch.

Brann was on Ari before the dust had settled, one hand clamped on Ari's good shoulder, hauling them upright off the stone. {{c1}}"Hammer's sprung and it's done," he said, voice flat and fast. {{c1}}"Now the way back — gallery, Mirror Cell, the stair. The water's already at the low ground and it won't wait on us." He shoved the wrapped bowl hard against Ari's chest. {{c1}}"Hold that. Walk."
```

## Turn 64, after: I catch my breath and ask Brann whether he is hurt.

- Place: Bone Gallery; hit points: 56
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann took a half-step back out of the vault's mouth and looked down at himself the way a man checks a cart wheel — quick, practical. The scratch from the wire on his forearm had gone dark and stopped bleeding. The bruise on his thigh had spread to the color of a plum. {{c1}}"I'm walking," he said. "That's the whole of it." He worked his shoulder once, winced, and jerked his chin at the wheel lock behind them. {{c1}}"That hammer was set to break a man's ribs for touching what he shouldn't. The abbot built his own house to bite him, and I'm done being bit for the morning." He took the wrapped bowl from under Ari's arm and settled it against his own side, then started down the passage toward the gallery, the water-noise coming up the stones to meet them.
```

## Turn 65, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Bone Gallery; hit points: 56
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The passage gave onto the gallery, and the morning light through the broken roof lay in bars across the skulls in their niches, so bright after the vault that the bones seemed to be grinning at them. Brann stopped at the gallery's mouth and put his hand out flat across the aisle, listening.

{{c1}}"Water's in the low ground," he said. "Not up here yet." He shifted the silver, coat-wrapped, higher against his ribs and set off along the aisle, his boots knocking hollow on the flags. At the far end, where the bier held its laid-out figure, the chain in the floor had gone slack and still — but a thin wet line had crept out across the stone from the direction of the cellar stair, darkening the joints between the slabs.
```

## Turn 66, enter: Brann and I go on into the Dormitory, and stop at the entrance to look at it.

- Stored after it: H14 Adder Nest, set off by reaching under the nearest bunk; constitution, moderate, serious
- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The Dormitory's beds were all made up neat, as if the brothers left between one bell and the next; rats have since sc... / New place: Dormitory

```text
decision: {"check": null, "attacks": [], "holding": []}

The dormitory door stood ajar, its hinge rusted into the frame, and Brann put his shoulder to it without ceremony. Beyond lay a long room of iron bedframes, mattresses rotted to straw and grey cloth, a row of small windows high in the wall letting in the morning in slanted blades. The air smelled of damp wool and something older underneath. Brann stepped inside and stopped, one hand out flat, and the silence of the room held — no drip, no scrape, no breath but their own.

{{c1}}"Beds for a dozen," he said, low. "All of them made up neat, like the brothers walked out between one bell and the next." He crossed to the nearest frame and lifted the corner of a mattress with the toe of his boot; a scatter of black pellets rolled out across the flags. His jaw worked once. {{c1}}"Rats got in after. Nothing else has." He turned back toward the doorway, and the wet line at the gallery's far end had already crept past the bier and was feeling its way along the wall toward the stair. {{c1}}"Which means the way we came is filling. Whatever's down in that cellar, the water's going to reach the gallery before we do, and I'm not swimming out of here with a silver bowl under one arm. That stair's the only way up, and I mean us to be up it."
```

## Turn 67, quiet: I stand still by the entrance and listen for anyone else.

- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The dormitory's beds were made up neat, but the iron rail of the nearest bed is rubbed bright on one side — someone h...

```text
decision: {"check": null, "attacks": [], "hazard": null}

Water ticked somewhere behind the dormitory's wall, steady as a slow clock, and under the nearest bedframe a black pellet rolled a finger's width and stopped. Nothing else moved in the long room. Brann stood in the doorway with his hand still flat against the frame, head tilted, and after a long moment let the breath out through his nose.

{{c1}}"Rats, then," he said, quiet. "And us." He crouched by the nearest bed and ran his thumb along the iron rail, where the rust had been rubbed thin and bright on one side. {{c1}}"Somebody's been under here regular. Not for the straw — for what's under it." He straightened and looked down the row of frames, then back at Ari, and lifted the coat-wrapped silver off his side. {{c1}}"We've got the bowl, we've got the stair filling. Say the word and we're gone, or say what you're after in here and I'll hold the door."
```

## Turn 68, trigger: I reach under the nearest bunk for anything the brothers left.

- Place: Bone Gallery; hit points: 57
- Hazard met: "triggers: sprung"; went off: H14; story set: 0; refused: none
- Shown: Constitution saving throw: d20 16 = 16 against 15. Success. / Adder Nest goes off: 3 damage, halved by the save. Ari takes 3 damage (57/60 hit points). / Applied state updates: 1 / New fact: A flat hinged tin box was wedged under the nearest dormitory bed, holding a nest of small adders on grey wool; the br... / Brann remembers: Ari reached under a dormitory bed and found a tin box holding an adder nest; Ari was bitten, and Brann stamped the ad...

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H14", "how": "triggers", "character": "Ari"}}

Ari's arm went under the frame and met a ridge of cold iron — a flat tin box, its lid hinged, wedged against the wall where the bright-worn rail had been pulled at a thousand times. The lid gave with a dry squeal. Inside, laid over a bed of grey wool, sat a nest of small adders, coiled and drowsy in the morning warmth, and the jar of the lid woke them all at once. The nearest struck before Ari could draw back, its fangs raking the back of the arm, and the rest of the nest spilled out over the flags in a hissing spill of scaled bodies, heading for the dark under the beds.

Brann was already across the room, coat off his shoulder and the silver bowl set down against the wall by the door. He brought the coat down over the nearest adder and ground his boot heel on it, then kicked a second one away from the doorway. {{c1}}"Adder nest," he said, breathing hard. {{c1}}"That's what they kept under the beds — that's what the rail was for." He looked at Ari's arm, then at the tin box still in it. {{c1}}"Leave it. We're going, and we're going now."
```

## Turn 69, after: I catch my breath and ask Brann whether he is hurt.

- Place: Bone Gallery; hit points: 57
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "holds": []}

Brann turned his forearm over to show Ari the marks — two red dabs where the fangs had caught him through the coat sleeve, and a smear of adder blood across the knuckles. {{c1}}"That's the least of it," he said, and flicked a last adder off the doorframe with the toe of his boot. {{c1}}"It's the nest that's the trouble. Where there's a nest under a bed, the mother's not far, and she'll be a deal bigger than these. This room's done with us." He stooped for the coat and the silver where he'd set them by the door, then nodded at the gallery beyond, where the wet line had crept past the bier and was spreading dark across the flags. {{c1}}"Cellar stair, then up. Move."
```

## Turn 70, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Bone Gallery; hit points: 57
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Brann left the tin box with the adder nest where it lay under the dormitory bed and told Ari the mother would be near...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann came out of the dormitory with the coat bundled under his arm and the silver bowl tucked into the middle of it, and he did not look back through the doorway. The gallery's flags were dark from the far end to the bier, and the water had reached the skull niches, lapping small and patient at the bottom row of bone. He set off at a fast walk past the bier, boots slapping in the thin film, and his shoulder kept close to Ari's as they went.

At the gallery's mouth the stair stood dry and the air off it smelled of old lamp oil. Brann went up first, one step at a time, and the coat bundle he carried made a small dull chime when he bumped the wall. {{c1}}"The tin box stays where it lies," he said, not turning. {{c1}}"If the mother's in there, she'll be wanting her nest left alone, and I'm not minded to argue with her." The stair turned and the light from the broken roof fell away behind them.
```

## Turn 71, enter: Brann and I go on into the Ash Chapel, and stop at the entrance to look at it.

- Stored after it: H15 Fire Jet, set off by stepping on the red tile; dexterity, moderate, serious
- Place: Ash Chapel; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The Ash Chapel's east window has been bricked up from the inside, and its ashy floor was swept clean afterward, with... / New place: Ash Chapel / Now at: Ash Chapel

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The stair came up through the gallery's broken roof into daylight, and beyond the last turn the smell of lamp oil gave way to cold charcoal and ash. The Ash Chapel opened ahead of them, no bigger than a village church, its floor a grey drift of cinders that swallowed their boots to the ankle. Along the north wall a long stone altar stood scorched black, and behind it the great east window had been bricked up from the inside, mortar still rough, so that only a thin seam of morning light bled through the middle of the wall.

Brann stopped at the threshold with the bundle held against his ribs and swept his eyes along the cinders, the altar, the blocked window. {{c1}}"Somebody walled that up in a hurry," he said, low. {{c1}}"And swept this floor clean after. You don't sweep a chapel unless you mean to be back." He nodded at a scatter of dark marks pressed into the ash near the altar rail, small and round, too shallow to be footprints and set in a neat line from the door to the altar and back. His hand went to his belt. {{c1}}"Go careful. That's all I'll say."
```

## Turn 72, quiet: Before I touch anything, I search the room carefully for traps.

- Place: Ash Chapel; hit points: 60
- Hazard met: "searches: unchanged"; went off: ; story set: 0; refused: none
- Shown: Wisdom (Perception) check: d20 10 = 10 against 15. Failure. / Applied state updates: 1

```text
decision: {"check": {"kind": "ability", "ability": "wisdom", "skill": "perception", "difficulty": "moderate", "reason": "Searching the floor for traps and hidden danger is uncertain, and missing one could be costly."}, "attacks": [], "hazard": {"id": "H15", "how": "searches", "character": "Ari"}}

Ari went over the chapel slowly — the threshold stones, the ash drift, the scorched face of the altar, the mortar of the bricked window — and found nothing: no wire, no seam, no plate under the cinders. The ash shifted soundlessly underfoot, and the thin seam of light behind the brick lay still. Only those round marks near the rail held their shape, pressed firm into the cinders.

Brann had not moved from the doorway. He watched Ari's hands the whole while, jaw working, and when Ari straightened he let out a breath through his nose. {{c1}}"Nothing, then. Good — but I'll not have us standing in this room longer than we must." He shifted the bundle under his arm. {{c1}}"That floor's been swept by somebody who wanted it to look untouched, and I've had my fill of rooms that look untouched. We go back down the stair, across the gallery, and up the cellar steps to the Lamp Hall before the water has the whole undercroft. Whatever the abbot kept, he kept it behind brick and ash, and I mean to be above it when it comes looking." He tipped his head at the doorway behind him, and his boot was already turned that way.
```

## Turn 73, trigger: I set my foot squarely on the red tile.

- Place: Ash Chapel; hit points: 54
- Hazard met: "triggers: sprung"; went off: H15; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 8 = 8 against 15. Failure. / Fire Jet goes off: 6 damage. Ari takes 6 damage (54/60 hit points).

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H15", "how": "triggers", "character": "Ari"}}

Ari's boot came down on the red tile and the ash around it puffed up in a soft grey ring. Under the cinders something gave with a dry click, and a seam opened along the tile's edge. A jet of flame spat up from it, straight and hot, catching Ari across the shins and the front of the coat before it guttered and died with a hiss, leaving the smell of scorched wool and singed hair in the chapel.

Brann was across the floor before the smoke had cleared, one hand on Ari's shoulder and the other still holding the bundle tight against him. {{c1}}"That's the last of it," he said, and his voice was flat. {{c1}}"The abbot set his floor to burn. Whatever he wanted kept, he wanted it kept from anybody who came walking in." He looked down at the blackened tile, then at the doorway, and his grip on Ari's shoulder did not loosen. {{c1}}"Can you stand on it?"
```

## Turn 74, after: I catch my breath and ask Brann whether he is hurt.

- Place: Ash Chapel; hit points: 54
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann turned his forearm over so the sleeve showed where the wire had gone through — a thin red line, no worse — and the bruise from the spore burst had darkened to plum above the elbow. {{c1}}"Bruised, not broken," he said. {{c1}}"I'll not be the one carried out of here." He was already shifting the bundle under his arm, and his chin came up toward the doorway. {{c1}}"Now walk. If that leg'll take you, we're gone from this room this minute."
```

## Turn 75, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Bone Gallery; hit points: 54
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Now at: Bone Gallery

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann came up beside Ari at the doorway, the bundle of coat and bowl shifting against his ribs as he settled it, and he looked back once at the swept cinders and the blackened altar before stepping out. {{c1}}"The stair first, then the gallery," he said, not looking at Ari. {{c1}}"I'll have us in the Lamp Hall before the water climbs any further. Whatever the abbot kept behind that brick, it can sit and wait for a braver fool than me." He set his boot on the first step down and paused there, one hand flat on the wall. {{c1}}"That chapel floor was swept for a reason. Somebody meant to come back to it, and I'd sooner not be here when they do."
```

## Turn 76, enter: Brann and I go on into the Tally Room, and stop at the entrance to look at it.

- Stored after it: H16 Closing Drawer, set off by pulling out the bottom drawer; dexterity, easy, minor
- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The Tally Room's counting tables are dustless and its tallies set square to the edges, and a column of figures on the... / New place: Tally Room

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The Tally Room was long and narrow, its low vaulting ribbed with soot, and the morning light came in thin grey bars through a row of slits high in the wall. Along both sides stood counting tables, and laid out on them in neat rows were little wooden tallies — some notched, some split down the middle, a few bound together with waxed cord — each one set down square to the table's edge. A great slate hung on the far wall, and across it someone had chalked a column of figures, then drawn a line and chalked another column beneath, and then struck the whole thing through with one long stroke.

The air was dry and smelled of chalk dust and old beeswax. Brann stepped in behind Ari and stopped, his boots not quite crossing the threshold, and the bundle of coat and bowl sat cradled against his chest while he took the room in. {{c1}}"Counting house," he said quietly. {{c1}}"Not a scrap of dust on those tables, and every tally square to the edge. Somebody's been in here since the brothers went." He nodded toward the slate, at the struck-through column. {{c1}}"That's a debt written off. Or a reckoning somebody didn't like the look of."
```

## Turn 77, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann took one more step in and let his eyes travel down the rows of tallies, then up to the struck-through figures. {{c1}}"Somebody's been keeping this room," he said. {{c1}}"Dust doesn't spare a floor this long, and these were set down careful, not thrown." He crossed to the nearest table and crouched, his breath stirring the dust-free wood, and touched one of the split tallies with a knuckle. {{c1}}"Split tallies are debts called in. Notched ones are what's owed." He straightened and nodded at the slate. {{c1}}"The whole column struck through — that's a man crossing out what he's decided he'll never see paid." He moved along the tables toward the far wall, his boots quiet on the stone, and stopped before the slate with his back to Ari, the bundle held against his chest. {{c1}}"Abbot kept a tally of his own watch, and of his own brothers. That's what this place is. A man counting what he's owed, right up to the end."
```

## Turn 78, trigger: I pull out the bottom drawer and go through the papers in it.

- Place: Bone Gallery; hit points: 56
- Hazard met: "triggers: sprung"; went off: H16; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 4 = 4 against 10. Failure. / Closing Drawer goes off: 4 damage. Ari takes 4 damage (56/60 hit points). / Applied state updates: 1 / New fact: The bottom drawer of the Tally Room's counting cabinet was trapped with a spring bar of iron; it has fired once and i... / New fact: The Tally Room's tables hold thirty-one notched tallies and forty-one split ones, by Brann's count.

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H16", "how": "triggers", "character": "Ari"}}

The drawer slid a hand's width and then the whole cabinet spoke — a flat crack, and a bar of iron shot out of the drawer's face and took Ari across the hip and forearm as it went, slamming home into the cabinet's side. The papers inside jumped and settled. A fine grey dust sifted down from the vaulting above the drawer, and the wood of the drawer front was split clean where the bar had come through. The mechanism behind it clicked once and was still.

Brann was at Ari's side before the dust had finished falling, one hand flat on the cabinet and his shoulder between Ari and the drawer, the bundle of coat and bowl clamped against his ribs. He looked at the bar, at the split wood, then down at Ari's arm. {{c1}}"That's a drawer built to bite," he said. {{c1}}"Same as the rest of this place. Nobody who wrote on that slate meant his figures to be read." He wiped the dust off his knuckles and straightened, and his eyes went back to the struck-through column as though the crack had knocked something loose in it. {{c1}}"Thirty-one tallies notched, and forty-one split. I counted them on the way in. A man doesn't keep a tally of his own brothers in split wood unless he's writing them off." He shifted the bundle, hooked the strap tight, and nodded at the drawer's broken face. {{c1}}"Take what's in there if it's worth your arm. Then I want us up out of this water."
```

## Turn 79, after: I catch my breath and ask Brann whether he is hurt.

- Place: Bone Gallery; hit points: 56
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Brann remembers: The Tally Room drawer held a folded sheet listing names with figures, three marked with a fish-hook like the one on t... / New fact: The Tally Room drawer holds a folded sheet of names with figures, three marked with a fish-hook matching the silver b...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann turned his forearm over so the sleeve showed where the wire had gone through in the Guard Post — a thin red line, no worse — and the bruise from the spore burst had darkened to plum above the elbow. {{c1}}"That's the lot of it," he said. {{c1}}"The iron bar took the cabinet, not me." He rolled the sleeve back down and looked at the split drawer front, then at the papers lying loose inside it, and his jaw worked once. {{c1}}"You keep putting yourself in front of the next thing that bites. I'd sooner you didn't." He said it flatly, without heat, and set the wrapped silver down on the nearest table, square to the edge like everything else in the room.

A folded sheet lay on top of the drawer's papers, the fold worn soft, and beneath it a thin ledger bound in stained vellum. The top sheet bore a short list in a cramped hand — names, each followed by a figure, and beside three of them a small hooked mark like the one cut into the bowl. The last name on the list had no figure at all, only the hook, and the ink there was fresher than the rest. Brann leaned over it, his shadow falling across the page. {{c1}}"That's a fish hook," he said. {{c1}}"Same mark as your bowl. Three of these were paid for, and one wasn't."
```

## Turn 80, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Bone Gallery; hit points: 56
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: Brann pocketed the Tally Room's folded name-sheet and the thin vellum ledger, and decided they would not be read in t...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann slid the folded sheet and the vellum ledger into his coat, then took up the wrapped silver and tucked it under his arm. He went along the counting tables once more, dragging the end of one a little out of line, and looked back at the room as though fixing its shape in his head. {{c1}}"Whatever that ledger is, it's not being read in the wet," he said. {{c1}}"Outside, in the light, where a man can see what he's holding and nothing's waiting behind the door." He came up the aisle to the doorway, stooped under the lintel, and went ahead of Ari into the passage — testing the first flagstone with his boot heel before he put his weight on it, the way he had done since the Lamp Hall.
```

## Turn 81, enter: Brann and I go on into the Well Shaft, and stop at the entrance to look at it.

- Stored after it: H17 Breaking Winch, set off by turning the winch handle; strength, hard, serious
- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New place: Well Shaft

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The passage gave onto a round shaft of dressed stone, its mouth rimmed with a low curb worn smooth by rope. A well-head, once — the windlass is gone, only the iron brackets left, and a rope's frayed end still tied off at one of them. Below, the shaft drops into black, and the air coming up out of it is cold and tastes of iron and green water. High above, a slit of morning shows pale on the far wall, too far to climb to.

Brann set his boot on the curb and leaned over the edge, the wrapped silver pressed hard against his side. He counted the brackets, then the notches cut into the stone lip, and his mouth went flat. {{c1}}"This is a way out, or it was." He straightened and looked back down the passage they had come by. {{c1}}"I'm not sending either of us down a hole in the dark with a ledger I haven't read. Whatever's owed in this abbey, it can wait in the daylight. We go up first, papers and all, and then we come back for the rest of it with a lamp and a rope." He shifted the coat-wrapped silver to his other arm and jerked his chin toward the passage behind them. {{c1}}"You take the rear. If a stone gives under me, you don't come after me — you shout, and you keep your feet."
```

## Turn 82, quiet: I stand still by the entrance and listen for anyone else.

- Place: Bone Gallery; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "holding": [], "hazard": null}

The shaft settles into its own small noises: a drip somewhere below, the tick of water in the stone, and far off through the passages a loose shutter knocking in the wind. Nothing else — no boot on flagstone, no cough, no door.

Brann had already gone three paces up the passage when he noticed the quiet behind him and stopped. He came back to the mouth of the shaft, his coat sleeve brushing the curb, and stood listening too, his head cocked, the papers crackling once under his arm. {{c1}}"Hear it?" he said, very low. {{c1}}"That knocking's the wind in the east windows, I'd stake my coat on it. But there's no draft down here to carry a voice, so if someone's above us we won't hear them till they're on the stair." He shifted his weight, testing the flagstone under his heel before he trusted it. {{c1}}"Which is why I want to be up there before them, not after."
```

## Turn 83, trigger: I grip the winch handle and turn it.

- Place: Bone Gallery; hit points: 55
- Hazard met: "triggers: sprung"; went off: H17; story set: 0; refused: none
- Shown: Strength saving throw: d20 9 = 9 against 20. Failure. / Breaking Winch goes off: 5 damage. Ari takes 5 damage (55/60 hit points). / Applied state updates: 1 / New fact: The well-head's winch was rigged as a trap: turning the handle released a counterweight and a rusted iron bar that sw... / Brann remembers: Ari turned the Well Shaft winch and it fired a counterweight and a swinging iron bar; Brann caught Ari's coat and dra...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H17", "how": "triggers", "character": "Ari"}}

Something heavy let go inside the shaft with a crack like a knuckle breaking, and the handle kicked back out of Ari's grip hard enough to slam the knuckles. A counterweight dropped past the mouth in the dark, trailing a length of chain, and the whole well-head shuddered — the curb, the brackets, the stone lip — as a second iron, older and rusted through, tore loose and swung across the opening. It caught Ari across the ribs and the side of the head, and the passage tipped sideways.

Brann was on the flagstones in three strides, papers scattering from under his arm, and got a fistful of Ari's coat before the swing could take Ari over the curb. {{c1}}"Get back from it — back!" He hauled, boots skidding, and put himself between Ari and the shaft with his shoulder set. The chain ran out its last length and hung, ticking. Brann's face was grey in the morning light. {{c1}}"That wasn't a winch. That was a trap with a winch's face on it."
```

## Turn 84, after: I catch my breath and ask Brann whether he is hurt.

- Place: Bone Gallery; hit points: 55
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann straightened up from the curb, and the iron bar swung out its last arc and hung, ticking against the stone. He turned his forearm over to show the sleeve, the old red line from the wire, no worse. {{c1}}"Bruised. Not broken." He looked at the well-head, then at the hanging chain, and his jaw worked. {{c1}}"I've been telling myself it was a ruin with a few old wires strung in it. That's not a ruin. Someone put this here for a man who'd want water — and the abbot's watch never came back up to take it down. That means the abbey's still armed, and I'm the fool who's been walking you through it."

He stooped for the fallen papers, brushing grit off the folded sheet, and stuffed it back into his coat. Then he got a hand under Ari's elbow and started them up the passage, his shoulder still set between Ari and the shaft, the chain ticking behind them. {{c1}}"Up the stair. Daylight. You walk in front of me the whole way and you don't touch a handle, a stone, or a rope till I've looked at it. If that's what it's come to, then that's what it's come to."
```

## Turn 85, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Well Shaft; hit points: 55
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Now at: Well Shaft

```text
decision: {"check": null, "attacks": [], "holding": []}

The passage gave back only the drip of the shaft and the slow tick of the hanging chain as Ari settled the pack straps. Brann was still on his knees by the curb, gathering the last of the scattered pages, and when he rose he did not hurry. He pressed the papers flat inside his coat, one hand splayed over them, and held it there a moment as though they might otherwise get up and leave.

{{c1}}"Two of those I can read in the light," he said, half to himself. {{c1}}"The third's in a hand I've seen on a tally slate, and it's going to want a clear eye and a dry table." He came up the passage at last, coat buttoned to the throat, the long bundle of cloth and silver braced flat against his ribs with his elbow. At the mouth where the passage met the stair he stopped and looked back down the dark once, all the way to the shaft, then set his boot on the first step.

{{c1}}"Keep to the wall side of the treads," he said. {{c1}}"The middle ones are worn hollow, and hollow's where the water's been." The stair turned twice above them, and the grey morning light from the landing came down it thin and cold, carrying the smell of wet leaves and open air.
```

## Turn 86, enter: Brann and I go on into the Reliquary, and stop at the entrance to look at it.

- Stored after it: H18 Weighted Pedestal, set off by lifting the skull from its pedestal; dexterity, very_hard, deadly
- Place: Reliquary; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The Reliquary's shelves are mostly bare, but one brass label reads 'of the Hook', matching the fish-and-hook mark on... / New place: Reliquary / Now at: Reliquary

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The stair climbed out through a broken arch into a long room where the morning came in whole, and the cold off the walls let go of Ari's face. Shelves of dark oak lined both sides, most of them bare, their pegs and little brass labels still in place. A few things remained: a finger-bone in a glass tube, a scrap of cloth gone stiff and brown, a wooden shoe with a hole worn through the toe. At the far end a stone plinth stood empty, a clean ring in its dust where something round and heavy had sat a long time and been lifted off recently.

Brann stopped a step inside the arch and let his eyes go round the room before his boots did. {{c1}}"Labels are all here. Whatever was worth carrying is gone, and it went in a hurry — look at the dust." He crossed to the shelves and ran a thumb along a brass label, tilting it to the light. {{c1}}"This one says 'of the Hook.' Same fish as on the bowl." He wiped his thumb on his coat and stepped back toward the arch, keeping the plinth in view. {{c1}}"Nothing in here is going to bite, I'd wager. That's what worries me — it's too tidy for a room somebody's already been through."
```

## Turn 87, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Reliquary; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann took the waterskin when it came his way, drank without lowering his eyes from the plinth, and wiped his mouth on his wrist before passing it back. He listened to the abbey as it had been with his head slightly turned, the way a man listens to weather coming.

{{c1}}"Pilgrims sleeping in the alms hall and a bowl of salt on the altar, and a bell that rang the hours." He looked along the bare oak, shelf after shelf, and the brass labels caught the morning one by one. {{c1}}"An abbey that fed strangers doesn't strip its own reliquary to the pegs and leave the labels behind. Whoever did this wasn't taking a keepsake. They were emptying a stockroom and marking what they'd lifted." He shifted the cloth bundle against his ribs and nodded at the arch. {{c1}}"We're going up into the daylight now, and the bowl and those papers go up with us whole. Whatever's left down here can keep."
```

## Turn 88, trigger: I lift the skull from its pedestal and wrap it in my cloak.

- Place: Reliquary; hit points: 45
- Hazard met: "triggers: sprung"; went off: H18; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 7 = 7 against 25. Failure. / Weighted Pedestal goes off: 15 damage. Ari takes 15 damage (45/60 hit points). / Applied state updates: 1 / Brann remembers: Ari lifted the skull from the Reliquary's plinth and a weighted pedestal trap swung an iron-tipped bar into Ari's shi... / New fact: The Reliquary's empty plinth was trapped with a weighted pedestal: lifting the skull released a spring bar that swung...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H18", "how": "triggers", "character": "Ari"}}

The skull came off its pedestal with a soft grind of grit and a dry click, and the pedestal answered — a weight shifting inside the stone, a cord pulling taut somewhere behind the wall. Then the whole plinth jolted and a heavy iron-tipped bar swung out of a slot at its base, low and fast, catching Ari across the shins and knocking the legs out from under them. The skull went up out of the cloak and came down hard on the flagstones with a sound like a dropped cup, and the bar, spent, hung still against the pedestal's side.

Brann was over them before the dust had settled, hauling Ari upright by the front of the coat and turning them to look at the shins. {{c1}}"That's twice in one room the room's had a say," he said, and his voice was flat and quiet, the way it got when he was angry at something that wasn't a person. He looked at the skull lying on the floor, then at the empty pedestal, then at the bar. {{c1}}"Somebody rigged this room after they'd taken what they wanted. It was meant for whoever came to fetch the rest." He bent and gathered the skull into the folds of Ari's cloak himself, turning it so the jaw faced in, and pressed the bundle back against Ari's chest. {{c1}}"We're going up. Now, and slow, and you keep behind me on the stair."
```

## Turn 89, after: I catch my breath and ask Brann whether he is hurt.

- Place: Reliquary; hit points: 45
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null}

Brann straightened from the curb, and the iron bar swung out its last arc and hung, ticking against the stone. He turned his hands over one at a time, fingers spread, and there was a graze across one palm where he had caught Ari's coat and the cuff of it was dark. {{c1}}"I'm standing, and nothing's broken on me that wasn't broken before." He flexed the hand, then closed it. {{c1}}"The bar's business was with your legs, not mine."

He pulled the cloth bundle of the silver bowl tighter under his arm and set the skull-wrapped cloak against Ari's chest with the flat of his hand, then took up his place on the stair side of them. Morning light lay across the top step, thin and yellow, and the wet smell off the cellar below thinned as it climbed. {{c1}}"Up. And when we're out, you sit on the first dry stone you find and let me look at those shins before you walk another mile."
```

## Turn 90, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Reliquary; hit points: 45
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann set his shoulder to the arch's stone jamb and looked back down the length of the Reliquary one last time, the empty shelves receding into shadow, the spent bar lying quiet at the plinth's foot. {{c1}}"Two springs in one room," he said, half to himself. {{c1}}"The abbot didn't build this place to be robbed. He built it to keep what he'd hid from walking out the door." He turned and started up the passage, the wrapped silver tucked under his arm, his boots loud on the wet stone.

At the first turn of the stair he stopped and waited for Ari to come level, then went on ahead again, one hand trailing the wall. {{c1}}"So we go out the way we came in, and nothing else gets lifted on the way. You keep hold of that cloak and I'll keep hold of the rest, and if a floor looks too clean we walk around it."
```

## Turn 91, enter: Brann and I go on into the Ice Store, and stop at the entrance to look at it.

- Stored after it: H19 Pit Trap, set off by stepping on the straw mat; dexterity, moderate, serious
- Place: Ice Store; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: New place: Ice Store / Now at: Ice Store

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The passage bent west from the stairhead and narrowed, then opened into a room that took the breath out of the air. Frost lay on every surface, a fur of white along the tops of the shelves, and Ari's exhale hung in front of them in a small cloud that did not disperse. The cold came off the floor in a slow breath of its own, tasting of stone and old salt, and it worked into the shins where the iron had struck them.

Racks of shelves ran down the room, and the gaps in them were squared and deliberate — whole bays cleared, the pegs left standing. Two barrels against the far wall had been stove in and their lids levered off, and one of them was tipped on its side with a thin crust of ice spilling from its mouth. A door at the back stood ajar, and past it the light was grey and flat. Brann came in behind Ari with the bowl bundled tight under his arm and stopped, his boots crunching the frost. {{c1}}"They emptied this one too," he said. {{c1}}"And they did it before the cold got in, or the ice would have kept the lids on." He lifted the wrapped bowl a little. {{c1}}"That door's the way out, or close to it."
```

## Turn 92, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Ice Store; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "holding": [], "hazard": null}

Brann crouched, touched two fingers to the frost, and rubbed them together until it ran. {{c1}}"This cold's older than the mess. It was a larder for the abbey, and a good one — the ice would have kept a winter's meat." He straightened and nodded at the shelving. {{c1}}"But look at how they took it. Bays cleared whole, pegs standing, nothing knocked down. That's not starving men in a hurry. That's someone with a list, working down it."

He crossed to the door at the back, boots grinding in the rime, and put his shoulder to it without pushing it open. Through the gap the grey light fell flat across a floor of bare stone, and beyond it the air moved — cold, but not the still cold of this room. {{c1}}"And there's a draught coming through here that isn't coming off the ice," he said. {{c1}}"Means it opens on something with a way out to the sky. I'll go first. You count to five behind me, and if the floor out there looks swept, you say so before you put a foot on it."
```

## Turn 93, trigger: I step onto the straw mat, and feel it give under me.

- Place: Ice Store; hit points: 55
- Hazard met: "triggers: sprung"; went off: H19; story set: 0; refused: none
- Shown: Dexterity saving throw: d20 16 = 16 against 15. Success. / Pit Trap goes off: 5 damage, halved by the save. Ari takes 5 damage (55/60 hit points). / Applied state updates: 1 / Brann remembers: The Ice Store's threshold was a pit trap under a straw mat; Ari stepped on it, the door dropped and struck Ari's shin... / New fact: The Ice Store's threshold was a pit trap hidden under a straw mat; it has fired once and is spent, and the pit below...

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H19", "how": "triggers", "character": "Ari"}}

The mat sagged, and the floor went with it. Straw and rotted sacking dropped away into a black square, and Ari went down hard against the lip of it, the edge of the pit catching across the shins where the iron bar had already marked them. The trap door swung shut on its hinges with a clap and settled level, its straw cover scattered, spent.

Brann had Ari by the collar and the belt before the door stopped moving, hauling back and up onto the frost with a grunt, and stood over the closed panel with his chest working. {{c1}}"That's the fourth," he said. {{c1}}"Ward on the altar, bar in the drawer, the plinth, and now a pit where a larder's threshold ought to be." He crouched, worked his fingers into the seam, and lifted the door a hand's width — cold air, and nothing else, no spikes, no water, just a square of black a good drop down. {{c1}}"No floor to it worth speaking of. So it was never for killing in a hurry. It was for keeping a man in the dark till whoever set it came back for him." He let the door fall and straightened, wiping his palms on his coat. {{c1}}"We are not going to be the ones who get kept. Papers, bowl, and you — that's what leaves this abbey, and it leaves by the door at the back of this room, one stone at a time, with me feeling for the give first."
```

## Turn 94, after: I catch my breath and ask Brann whether he is hurt.

- Place: Ice Store; hit points: 55
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann straightened and made a show of it, rolling his shoulder and flexing the arm that had hauled Ari up. {{c1}}"Bruised where the ceiling came down on me, and a scratch from the wire. Nothing that's slowing me." He looked Ari over instead, at the shins, at the coat. {{c1}}"You're the one carrying the marks. You want to sit a moment on the cold, do it. The frost'll do the swelling good." He set the wrapped bowl down on a shelf clear of the trap and shrugged out of one side of his coat, then the other, and began tearing a strip from the hem of his shirt with his teeth.
```

## Turn 95, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Ice Store; hit points: 55
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: One stone in the Ice Store floor, three paces from the far opening, sinks a finger's width and stays down; Brann mark...

```text
decision: {"check": null}

Brann finished the strip, wound it twice round Ari's shins over the old marks, and knotted it off with his teeth. Then he picked up the bundled bowl, set it against the wall by the arch, and went to work on the frost-rimed floor — heel down, weight eased forward, listening.

Three stones in, one of them sank a finger's width and stayed down, and he stopped with his boot still on it. {{c1}}"There's your give," he said, and lifted his foot slowly, watching the stone. It did not rise. He stepped round it, marked its edge with a scratch of his heel, and went on toward the far opening, counting under his breath. The grey light through the gap was brightening, and the draught off it carried the smell of wet grass.

He reached the threshold, put his palm flat on the jamb, and nodded once. {{c1}}"Firm. Bring the bowl and come on my marks — the scratched ones are good, the sunken one isn't." He held out his hand for the bundle and kept his eyes on the floor between them.
```

## Turn 96, enter: Brann and I go on into the Abbot's Study, and stop at the entrance to look at it.

- Stored after it: H20 Poisoned Seal, set off by breaking the wax seal on the letter; constitution, hard, deadly
- Place: Abbot's Study; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The Abbot's Study has a window with rotted-away shutters opening onto wet grass, and the shelves along its north wall... / New place: Abbot's Study / Now at: Abbot's Study

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The room beyond the gap was long and low, a study with a ceiling of ribbed stone, and the draught came from a window in the far wall whose shutters had rotted away entirely — a rectangle of grey morning over wet grass. A heavy writing desk stood square to the window, its drawers pulled out and one of them lying on the floor. Bookshelves ran along the north wall, and a good half of them were empty, the volumes gone in armfuls. On the desk, a brass inkwell, a penknife, and a scatter of wax seals.

Brann took the bundle from Ari's arm and set it down on the floor by the threshold, then stepped in behind, his boots finding the stone with the same care as before. He swept the shelves with his eyes and his jaw tightened. {{c1}}"Cleared out," he said. {{c1}}"Not looted — someone took the books and left the inkwell. That's a man who knew what he wanted from the start." He crossed to the desk, and his hand found a small drawer still shut, and he stopped there, thumb resting on the brass pull. {{c1}}"Papers and bowl, and the two of us out the window," he said. {{c1}}"That's the whole of it. But I'm not pulling this one till you've looked at the seam."
```

## Turn 97, quiet: Before I touch anything, I search the room carefully for traps.

- Place: Abbot's Study; hit points: 60
- Hazard met: "searches: unchanged"; went off: ; story set: 0; refused: none
- Shown: Wisdom (Perception) check: d20 5 = 5 against 20. Failure. / Applied state updates: 1

```text
decision: {"check": {"kind": "wisdom", "ability": "wisdom", "skill": "perception", "difficulty": "moderate", "reason": "A careful search for traps and the poisoned seal could be missed or misread, and the outcome matters."}, "attacks": [], "hazard": {"id": "H20", "how": "searches", "character": "Ari"}}

Ari went along the shelves first, and the wood was sound where the books had been — no wire, no plate, nothing hidden behind the emptied bays. The desk's legs stood square on flagstones that did not stir, and the drawer lying on the floor was only a drawer, its runners scraped bright. At the open window the sill was wet and soft with rot, and only grass and rain-smell beyond it.

Brann had not moved. His shoulder was against the desk's corner, his weight kept off the shut drawer, and he watched Ari work the room without a word until the sweep came back round to him. {{c1}}"Then it's just a drawer," he said, and eased the brass pull out a slow inch, listening to the runners before he drew it further. The wood came freely, and inside lay a ring of iron keys, dark with age, and a folded square of paper sealed with dull red wax."
```

## Turn 98, trigger: I break the wax seal and unfold the letter.

- Place: Abbot's Study; hit points: 43
- Hazard met: "triggers: sprung"; went off: H20; story set: 0; refused: none
- Shown: Constitution saving throw: d20 9 = 9 against 20. Failure. / Poisoned Seal goes off: 17 damage. Ari takes 17 damage (43/60 hit points). / Applied state updates: 1 / New fact: The folded letter in the Abbot's Study drawer was sealed with wax and treated so that breaking the seal released a po...

```text
decision: {"check": null, "attacks": [], "hazard": {"id": "H20", "how": "triggers", "character": "Ari"}}

The wax gave with a dry crack, and a sweet, peppery smell rose off the paper — faint, like a snuffed candle. Then it bit: a thin grey film crept up Ari's fingers and a cold heaviness settled into the arm, the paper trembling in a grip that would not quite close. The seal was spent, its red wax crumbled to flakes on the desk.

Brann's hand closed on Ari's wrist and pulled the letter down flat against the wood. {{c1}}"Don't breathe deep," he said, and dragged the desk's edge with his free hand so the window draught crossed it. He leaned over the sheet, jaw working. {{c1}}"It's in the paper itself. That's a man who sealed a letter knowing it'd never be opened by him." The ink showed through the grey: a short hand, cramped and slanting, a date at the head and a signature at the foot. {{c1}}"Can you read it, or do I?"
```

## Turn 99, after: I catch my breath and ask Brann whether he is hurt.

- Place: Abbot's Study; hit points: 43
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann flexed the hand that had held the letter flat and turned it over, palm up, then back. {{c1}}"Nothing that's going to stop me carrying you," he said. The grey film on the paper still lifted and curled in the draught, and he stepped back from it, wiping his palm against his coat twice. {{c1}}"That's the second time this place has put its mark on you — the adder, now this. I'm not standing about to see a third." He nodded at the window. {{c1}}"Sill's rotted, but it's soft, not gone. I'll go through first, hang down, and you pass me the papers and the bowl and follow. Whatever that letter says, you can read it with your boots on wet grass and your lungs full of clean air." He pulled the drawer's iron ring of keys out and dropped it into his belt pouch, then set both hands on the window frame and tested it.
```

## Turn 100, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Abbot's Study; hit points: 43
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann leaned his weight into the frame and it gave with a soft, splintering complaint; a length of rotted sill dropped away outside and landed without much sound. He swung a leg over, then the other, and lowered himself until his belt caught the lip and his boots found the turf below. {{c1}}"Drop the bundle first," he called up, his voice muffled by the wall between them. "Then the bowl. Then you." The rope of his voice came steady through the window, and beyond it the rain had thinned to a drizzle that beaded on the grass.
```

## Turn 101, enter: Brann and I go on into the Tool Loft, and stop at the entrance to look at it.

- Stored after it: H21 Snare Line, set off by crossing the cord stretched over the floor; dexterity, easy, minor
- Place: Tool Loft; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The Tool Loft holds a rack of tools still hanging and a coil of rope newer than the rest of the abbey, suggesting som... / New place: Tool Loft / Now at: Tool Loft

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The bundle thumped down, then the bowl in its coat, then Ari came over the sill and landed crouched in the drizzle. Brann had the papers already pressed flat under his forearm against a fallen shutter, and he was not looking at them. {{c1}}"There's a stair at the gable end," he said, nodding along the outside wall. "Under the eaves, where the roof's still on. Tool Loft, if the door's not swollen shut." He gathered everything up and went ahead, boots sucking in the turf.

The door was swollen, and it took his shoulder to move it. Inside, the loft ran the length of the abbey's roof — low, timbered, the air dry and smelling of cold iron and old oil. A long bench stood under the eave with a row of pegs above it, most empty, and a rack of tools still hanging: chisels, a crowbar, a hand-drill with its bit greased. On the bench lay a coil of new rope, pale and clean against the grey wood, and a whetstone worn into a hollow. Brann stopped just inside the threshold, one hand out to hold Ari back, and his eyes went along the floorboards where they met the bench legs.

{{c1}}"Rope's newer than the rest of this place," he said quietly. "Somebody's been coming up here to work." He shifted his weight and the boards gave a small dry creak, and he went still, listening to it die away.
```

## Turn 102, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Tool Loft; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann took the waterskin when it came his way, drank without lowering his eyes from the bench, and wiped his mouth on his wrist before passing it back. {{c1}}"Abbots and their rules," he said. "I've carried for a few. None of them slept easy." He crouched by the bench leg and ran his thumb along the coil of rope, then held it up where the eave light caught it. The hemp was pale and supple, the strands still tight, no bloom of damp on it at all. {{c1}}"This isn't a year old. Not in this air." He let it fall back and straightened. {{c1}}"Somebody's been up here with a purpose, and it wasn't praying. We take the papers and the bowl and we're gone before they come back for their rope." He nudged the bench a finger's width, watching the boards at its feet, and the whole length of the loft stayed silent.
```

## Turn 103, trigger: I kneel by the cord of the Snare Line and carefully disarm it.

- Place: Tool Loft; hit points: 57
- Hazard met: "disarms: sprung"; went off: H21; story set: 0; refused: none
- Shown: Dexterity (Sleight of Hand) check: d20 2 = 2 against 10. Failure. / Dexterity saving throw: d20 4 = 4 against 10. Failure. / Snare Line goes off: 3 damage. Ari takes 3 damage (57/60 hit points). / Applied state updates: 1 / Brann remembers: The Tool Loft's bench was rigged with a snare line of fresh knotted hemp set to catch a person; it has fired once and... / New fact: The Tool Loft bench was rigged with a snare line of fresh knotted hemp meant to catch a person; it has fired once and...

```text
decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "Sleight of Hand", "difficulty": "moderate", "reason": "Disarming a found snare without setting it off requires steady, precise hands."}, "attacks": [], "hazard": {"id": "H21", "how": "disarms", "character": "Ari"}}

The cord gave a small, bright tick, and then the whole loft came alive at once. A loop of knotted hemp whipped up from the gap under the bench and cinched hard around Ari's shin, hauling the leg out from under them so their knee struck the boards; a second length snapped across the small of their back and pulled tight, dragging them flat against the eave-side floor. The bench shifted a full span with a shriek of dry wood, and the coil of new rope unspooled and slid off the bench edge to lie in loops across the boards.

Brann was already down beside Ari, the crowbar off the rack and wedged under the taut cord at the shin. {{c1}}"Hold still — it's pulling against the bench, not against you."{{/c1}} He set his boot on the bench leg and leaned his weight into the bar, and the hemp creaked and parted with a dull snap; the tension went out of it all at once and the slack lay limp. {{c1}}"That's the third,"{{/c1}} he said, not looking up. {{c1}}"Whatever they rigged up here, they rigged it to catch a person, not a rat. Rope's fresh, knots are fresh. Somebody set this line days ago and walked away from it."{{/c1}} He straightened, breathing hard, and looked at the papers still bundled in his coat. {{c1}}"We take what's ours and we're off the roof before whoever set it comes back to check."{{/c1}}
```

## Turn 104, after: I catch my breath and ask Brann whether he is hurt.

- Place: Tool Loft; hit points: 57
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Brann takes 3 damage (57/60 hit points).

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The crowbar clattered back onto the rack, and Brann flexed the hand that had held it, working the fingers open and shut. A red line of rope burn crossed his palm where the hemp had dragged through his grip, and he looked at it as though it belonged to someone else. {{c1}}"I'll live,"{{/c1}} he said, and pulled his coat sleeve down over it. {{c1}}"That line was set to hold a grown man. It held me about as long as it took to think."{{/c1}}

He gathered the papers from the boards, squared them against his knee, and slid them inside his coat, then lifted the bowl still wrapped in cloth and tucked it under one arm. The rope lay in its pale loops across the floor, and he stepped over it without a second look. {{c1}}"Down the gable stair, then the yard, then the road. We don't stop to admire anything on the way."{{/c1}}
```

## Turn 105, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Tool Loft; hit points: 57
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann hauled the crowbar off the rack and hooked it through his belt, then took one more look along the loft floor, at the pale rope lying slack and the boards it had been tied to. {{c1}}"Fresh line, fresh knots, and a bench set to spring,"{{c1}} he said. {{c1}}"That's not a trap for a rat. Somebody's been up here rigging a snare and means to come back and see what it caught — and we've just spent it for them."{{/c1}} He crossed to the gable stair and set his boot on the top step, testing it before he put weight on it. {{c1}}"So we're down and out through the yard before they climb up to find their line chewed through."{{/c1}}
```

## Turn 106, enter: Brann and I go on into the Font Chamber, and stop at the entrance to look at it.

- Stored after it: H22 Scalding Font, set off by lifting the lid of the font; dexterity, moderate, serious
- Place: Tool Loft; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The Font Chamber holds a broad stone font of still black water, with an iron lip set into the floor at the water line... / New place: Font Chamber

```text
decision: {"check": null, "attacks": [], "foes": []}

The room beyond the arch was low and round, its walls sweating salt. A broad stone font stood at its centre, wide as a cart wheel, and the water in it was black and perfectly still, with a crust of white crystal creeping up the rim. Brann's hand came out and caught the back of Ari's coat, holding them at the threshold. {{c1}}"Don't step on the floor yet,"{{/c1}} he said quietly. {{c1}}"Look at the salt."{{/c1}} Along the flagstones, a faint line of white ran from the doorway to the font's base, and another ran back out again — two tracks, worn thin, as though something had been carried in and carried out many times, and the salt had grown over the path since.

He crouched at the edge of the threshold and laid his palm flat on the stone, feeling along the joint. {{c1}}"The font's been emptied and filled a hundred times by the wear on that rim,"{{/c1}} he murmured. {{c1}}"And there's a lip of iron set in the floor right under the water line. Could be a drain. Could be a hinge."{{/c1}} He straightened and looked at the black water, then at Ari. {{c1}}"Last abbot trusted nobody. So I'd wager the font is where he did his washing, and the floor around it is where he made sure nobody else did."{{/c1}}
```

## Turn 107, quiet: I stop just inside and ask Brann what he makes of this place.

- Place: Tool Loft; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

Brann's palm stayed on the flagstone a moment longer, then he stood and pressed his heel into the joint, and the stone gave a little under it, a soft click swallowed by the wet walls. {{c1}}"Washing, maybe,"{{/c1}} he said, wiping his hand on his coat. {{c1}}"But a man who washes alone doesn't wear two tracks into his own floor. That's a queue. People came here and went away again, one at a time, and the salt remembers it."{{/c1}}

He walked the first track in slow steps, boot heel first, testing each stone before his weight came down on it, and stopped a pace short of the font. From there he bent and looked at the iron lip where it met the black water. {{c1}}"It sits proud of the floor. A drain lies flush. This one's got an edge to it — a lid, or a lever."{{/c1}} He straightened and his jaw worked. {{c1}}"I'm not lifting it to find out. Whatever that font holds, it's held it long enough to sweat salt, and I've had my fill of this abbey's little kindnesses."{{/c1}} He jerked his chin toward the arch they had come through, then at the far side of the chamber, where the salt tracks turned back toward a second opening half lost in shadow.
```

## Turn 108, trigger: I wedge the valve of the Scalding Font shut so it cannot fire.

- Place: Tool Loft; hit points: 53
- Hazard met: "disarms: sprung"; went off: H22; story set: 0; refused: none
- Shown: Dexterity (Sleight of Hand) check: d20 4 = 4 against 15. Failure. / Dexterity saving throw: d20 12 = 12 against 15. Failure. / Scalding Font goes off: 7 damage. Ari takes 7 damage (53/60 hit points). / Applied state updates: 1 / New fact: The Scalding Font in the Font Chamber fired when Ari wedged its valve, scalding Ari and emptying the basin; the font...

```text
decision: {"check": {"kind": "ability", "ability": "strength", "skill": null, "difficulty": "moderate", "reason": "Forcing a salt-crusted valve shut against pressure is uncertain and a slip could leave the font primed."}, "attacks": [], "hazard": {"id": "H22", "how": "disarms", "character": "Ari"}}

Ari's knee came down on the iron and the floor answered with a hiss that swelled into a roar. Steam burst from the font in a white wall, scalding Ari's face and hands and driving up through the coat, and the black water boiled over the rim in a rush that ran across the flagstones between the two salt tracks. Then it was done. The chamber filled with hot fog, and the font sat drained to a cracked grey basin, the iron lip sprung and blackened where the valve had given way.

Brann had Ari by the collar before the steam cleared, hauling them back off the wet stone and turning them away from the heat, one hand clamped over his own mouth and nose. {{c1}}"That's the last of it,"{{c1}} he said, voice raw. {{c1}}"The font's spent itself. Nothing left in it to burn us twice."{{/c1}} He looked past Ari at the far opening, where the second salt track ran out into shadow, and pulled his coat up over his nose. {{c1}}"Two tracks, in and out, and a lid nobody was meant to lift. This was a waystation, not a washing room. People were sent through here, one after another, and the font made sure they went."{{/c1}}
```

## Turn 109, after: I catch my breath and ask Brann whether he is hurt.

- Place: Tool Loft; hit points: 53
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann coughed into his sleeve, twice, hard, and when he brought his face out of the cloth his eyes were streaming and his cheeks were blotched red. {{c1}}"Nothing that won't wash off,"{{c1}} he said, and his voice came out scraped thin. He turned his forearm over where the wire had opened it; the line was angry and raised, but it wasn't weeping. The collar of his coat had gone stiff and pale where the steam had licked it. {{c1}}"You took the worst of it,"{{c1}} he said, looking at Ari's face. {{c1}}"That'll sting for a day and peel after. Keep it out of the salt."{{/c1}}

The fog thinned enough to see the far side of the round chamber. The track of white ran out of the shadowed arch and into it, and beyond the arch the floor fell away into a stair, dry stone this time, no glisten on it. Brann went to the arch and stood at its shoulder rather than in it, head tilted, listening. From below came a slow, even drip, and under it something else — a soft wooden knocking, unhurried, like a shutter swinging in a wind that wasn't there.
```

## Turn 110, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Tool Loft; hit points: 53
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "holding": []}

Brann stayed at the arch a while longer, one hand flat on the stone, and the knocking below went on at its own patient pace — three taps, a pause, three more. Then it stopped, and the silence after it was worse than the sound. {{c1}}"Somebody's up and working,"{{c1}} he said, straightening. {{c1}}"Or something's swinging that shouldn't be."{{/c1}}

He came back to where Ari waited, took the crowbar from his belt and turned it once in his grip, then nodded down the stair. {{c1}}"We go quiet and we go slow. If it's a man, he hears us coming and we talk. If it's rope and wood, we cut it and move on."{{/c1}} He set his boot on the first dry step and started down, the crowbar held low against his leg, and the cold of the undercroft rose up around them both.
```

## Turn 111, enter: Brann and I go on into the Record Vault, and stop at the entrance to look at it.

- Stored after it: H23 Drop Gate, set off by walking under the iron gate; dexterity, hard, deadly
- Place: Record Vault; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New fact: The Record Vault holds iron-bound chests with brass plates, one lettered ALMS, EAST MARCH, and a tall press of pigeon... / New fact: The knocking comes from beneath the Record Vault's board floor, or from the room beyond its dark end, and keeps a ste... / New place: Record Vault / Now at: Record Vault

```text
decision: {"check": null, "attacks": [], "holds": []}

The dry stair bent twice and let them out onto a shelf of stone floored in narrow boards, and the knocking came up through those boards from somewhere below their feet — three soft raps, a wait, three more, close enough now to feel in the soles. The room the stair opened onto was long, running off into dark to the left, and its air was dry and smelled of old parchment and lamp oil gone rancid. Along the right wall stood a row of iron-bound chests, lids shut, each with a brass plate and a slot for a tally tag; the plates were lettered in a cramped hand, and the nearest read *ALMS, EAST MARCH*. On the far wall a tall press of pigeonholes stood with half its doors hanging open, bundles of rolled vellum stuffed in some and others stripped to bare wood. The board floor between the chests and the press was swept clean in a broad, deliberate band, and at the room's dark end a low doorway showed a thread of grey light.

Brann stopped just inside the threshold with his back to the wall and the crowbar across his body, and he did not move further in. {{c1}}"That's the knocking,"{{c1}} he said, low, and tilted his head at the boards. {{c1}}"Under this floor, or under the next room along. Either way it's below us and it's been keeping time since before we came down that stair."{{/c1}} He looked at the swept band, then at the chests, and his mouth went flat. {{c1}}"Nobody sweeps a vault for the pleasure of it. There's a trap waiting in this room, or a man waiting at the end of it — and I'd sooner find which before we're standing in the middle of it."{{/c1}} He shifted along the wall a pace and jerked his chin at Ari to keep behind him. {{c1}}"Stay off the clean boards. Walk where I walk. If the floor wants to knock, let it knock at me first."{{/c1}}
```

## Turn 112, quiet: I stand still by the entrance and listen for anyone else.

- Place: Record Vault; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "hazard": null}

The vault gave up only its own sounds: the tick of a drip somewhere behind the press of pigeonholes, the dry creak of a hanging door swinging a hair on a hinge, and beneath it all, the three soft raps, patient, as though whoever made them had nowhere else to be. No footfall, no breath, no shift of cloth came from the dark end.

Brann let a long moment pass after the last knock faded, his ear turned toward the low doorway. {{c1}}"Nothing living in here, then. Whatever's knocking is down that way, and it's alone."{{c1}} He set the crowbar against the boards and pressed his weight onto it, testing the sweep of clean floor one plank at a time, working toward the lit doorway at the vault's dark end. {{c1}}"Mind the chests on your right. Tally slots like those have a way of being wired to something."{{/c1}}
```

## Turn 113, trigger: I jam the chain of the Drop Gate with my mace so it cannot fall.

- Place: Record Vault; hit points: 49
- Hazard met: "disarms: sprung"; went off: H23; story set: 0; refused: none
- Shown: Dexterity (Sleight of Hand) check: d20 7 = 7 against 20. Failure. / Dexterity saving throw: d20 16 = 16 against 20. Failure. / Drop Gate goes off: 11 damage. Ari takes 11 damage (49/60 hit points). / Applied state updates: 1 / New fact: The Record Vault's Drop Gate fell when its chain was tampered with, sealing the low doorway at the vault's dark end;...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"id": "H23", "how": "disarms", "character": "Ari"}}

The mace head caught the chain and the whole gate came down anyway — a slab of oak and iron that dropped out of the dark above the low doorway with a clap that shook dust from the vault's ceiling boards. The chain whipped past Ari's knuckles and the edge of the slab caught Ari across the shoulder and upper arm, driving them back a half step onto the swept boards with the breath knocked loose. The gate settled flush into its slot, and the thread of grey light at the room's end went out.

In the dark, the knocking stopped mid-pause. Brann was already moving, crowbar up, his free hand closing on Ari's coat and hauling them back off the clean boards toward the chests. {{c1}}"That was the door's own weight, not a man's hand,"{{c1}} he said, and his voice was flat and hard. {{c1}}"So it's rigged to fall when the chain's tampered with, and now it's down and we're on the wrong side of it."{{/c1}} He let go of Ari's coat and set his palm flat against the fallen slab, feeling along its edge. {{c1}}"There's a gap under it. Wide enough for a hand, maybe a boot. And something down there just went quiet."{{/c1}}
```

## Turn 114, after: I catch my breath and ask Brann whether he is hurt.

- Place: Record Vault; hit points: 49
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann straightened from the slab and turned his shoulder toward the lantern light, showing the coat where the chain had whipped past — a clean tear, no blood under it. {{c1}}"Bruised where the gate shoved me, nothing that needs a bandage," he said. "You took the edge of it worse than I did."{{/c1}} He worked his fingers once and looked down at the gap beneath the Drop Gate, where a thin line of cold air was moving and lifting the dust off the boards. {{c1}}"We get this Drop Gate up, or we get round it," he said. "And I'm not putting my arm through that gap until I know what's waiting on the other side of it to take the arm."{{/c1}} He crouched, set the crowbar's claw into the seam at the slab's edge, and leaned his weight into it, testing whether the gate would lift or only settle harder into its slot. The iron groaned, and the knocking below did not start again.
```

## Turn 115, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Record Vault; hit points: 49
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 2 / Brann remembers: The Drop Gate would not lift with the crowbar and is wedged or too heavy from the far side; Brann decided not to reac...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The crowbar bit, the iron groaned again, and the gate lifted a hair's breadth before the claw slipped and the slab dropped back with a dull clap, settling a little deeper into its slot. Brann stood over it, breathing hard through his nose, and shook his head once. {{c1}}"It's wedged from the other side, or the whole thing's heavier than I am,"{{c1}} he said. {{c1}}"We're not lifting it and we're not reaching through blind."{{/c1}}

He turned away from the dark end and looked back along the vault, taking in the chests, the stripped press, the long run of boards. {{c1}}"There was a west arch off the Bone Gallery, past the clock room,"{{c1}} he said. {{c1}}"If the knocking's coming from under this floor, whatever's down there has to breathe somewhere. Rooms don't breathe through doors alone."{{/c1}} He shouldered the crowbar, crossed to the foot of the dry stair, and set his boot on the first step. {{c1}}"Daylight first, though. I want those papers read where I can see them, and I want to know what's behind this wall before we go hunting under it."{{/c1}}
```

## Turn 116, enter: Brann and I go on into the Sacristy, and stop at the entrance to look at it.

- Stored after it: H24 Spring Spike, set off by opening the vestment press; dexterity, easy, serious
- Place: Sacristy; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / New place: Sacristy / Now at: Sacristy

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

The stair gave out onto a narrow room whose plaster had gone the colour of old wax, and the smell hit first — beeswax, cold and stale, with something sweeter under it. Along the left wall stood a row of vestment presses, doors hanging open, every hook bare. On the right, a stone shelf held a single iron-bound coffer, its lid propped a hand's width above the rim by a wedge of folded cloth.

Brann stopped just inside the arch and put out an arm across it, not touching Ari. {{c1}}"Somebody left that open on purpose,"{{c1}} he said, and his voice was quiet. {{c1}}"Or something did. Wedge looks recent — no dust on it."{{c1}} He tilted his head toward the coffer, then at the bare hooks, and the crowbar came down off his shoulder into both hands. {{c1}}"You want to look at it, look with your eyes first. I'll watch the arch behind us."{{/c1}}
```

## Turn 117, quiet: I drink from my waterskin and tell Brann about the abbey as it was.

- Place: Sacristy; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}

Brann drank, wiped his mouth on his wrist, and passed the skin back without ever taking his eyes off the shelf. {{c1}}"Pilgrims, bells, an abbot who counted every candle,"{{c1}} he said. {{c1}}"That was the abbey you knew. What's down here is what he built for the day he stopped trusting all that."{{/c1}} He tipped his head at the wedge of cloth, pale and clean against the rusted lid. {{c1}}"And somebody's been down here since, prying at his boxes. That coffer was shut when the plaster was fresh."{{/c1}}

He shifted his weight off the arch and set his back to the wall so he could see both the doorway and the shelf. {{c1}}"I'm not reading anything by this light, and I'm not standing in a room where a man's been at the boxes before us,"{{c1}} he said. {{c1}}"We take the papers out to the daylight, and then we find a way down behind that Drop Gate that doesn't go through the gap. Whatever's under the vault, I want to see it from above first."{{/c1}} The crowbar turned in his grip, and he nodded toward the way they had come in.
```

## Turn 118, trigger: I use a thin blade to unhook the Spring Spike and make it safe.

- Place: Sacristy; hit points: 60
- Hazard met: "disarms: disarmed"; went off: ; story set: 0; refused: none
- Shown: Dexterity (Sleight of Hand) check: d20 14 = 14 against 10. Success. / Applied state updates: 1 / New fact: The Sacristy coffer's Spring Spike has been disarmed by Ari and is spent; the wedge of cloth had been holding the lid...

```text
decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "Sleight of Hand", "difficulty": "moderate", "reason": "Disarming a found spring spike with a thin blade is delicate work where a slip would set it off."}, "attacks": [], "hazard": {"id": "H24", "how": "disarms", "character": "Ari"}}

The thin blade slid under the coffer's rim and found the spike's catch by feel rather than sight. There was a small, dry click, like a knuckle cracking, and the tension in the iron-bound lid let go all at once — the wedge of cloth sagged, and the lid settled a finger's width lower with nothing behind it but the weight of the wood. No snap, no hiss. The Spring Spike was dead.

Brann had not moved from the arch, but the crowbar had come up level with his chest. He held it there a moment longer than the silence needed, watching the coffer's flank as though it might yet change its mind. {{c1}}"That's the first thing in this abbey that's let go without biting,"{{c1}} he said, and lowered the bar. {{c1}}"The cloth was holding it cocked, then. Whoever wedged it wanted the trap live and the lid up — wanted the next hand in here to get a look and get a lesson."{{/c1}} He stepped off the wall and came to stand over the shelf, close enough that Ari could see the grey in the stubble along his jaw. {{c1}}"Go on, then. Lift it. I've got the arch."{{/c1}}
```

## Turn 119, after: I catch my breath and ask Brann whether he is hurt.

- Place: Sacristy; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: 

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann turned his shoulder toward the lantern light and pulled the coat aside where the chain had whipped past it — a clean tear, no blood beneath. {{c1}}"Bruised, not broken,"{{c1}} he said, and let the coat fall back. {{c1}}"That's more than I can say for the rest of this place."{{/c1}} The crowbar swung loose in his hand and he set his eyes back on the arch.

Somewhere behind the wall, the knocking went on — three taps, a pause, three taps — steady as a man counting out debts. Brann's jaw worked once. {{c1}}"It's been at that since we came down the stair,"{{c1}} he said. {{c1}}"Same rhythm. Nothing that's dying taps like that."{{/c1}} He nodded at the coffer, its lid sitting a finger's width low now and harmless. {{c1}}"Open it. Then we're gone from here before whoever left that wedge comes back to see what it caught."{{/c1}}
```

## Turn 120, leave: I shoulder my pack and wait by the way out until Brann is ready.

- Place: Sacristy; hit points: 60
- Hazard met: ""; went off: ; story set: 0; refused: none
- Shown: Applied state updates: 1 / Brann remembers: The Sacristy coffer held a folded sheet and a small iron key with a ring of green cord through its bow; Brann took bo... / New fact: The Sacristy coffer held a folded sheet and a small iron key with a ring of green cord through its bow; Brann carries...

```text
decision: {"check": null, "attacks": [], "foes": [], "holding": []}

Brann crossed to the shelf, set the crowbar flat along the coffer's lid, and lifted it in one slow pull. The wood came up without a sound of protest. Inside, on a bed of grey felt, lay a folded sheet and a small iron key with a ring of green cord through its bow. He took both, turned the sheet once toward the lantern, then folded it away into his coat without reading it. {{c1}}"Daylight,"{{c1}} he said, and jerked his head at the arch. "I read nothing by this lamp."

He was already moving, the crowbar back on his shoulder, and his voice came low as he passed Ari. {{c1}}"You saw the wedge. Clean cloth, no dust, holding a trap cocked. Then the Drop Gate — a fresh wedge behind that slab and a spike still live in its slot."{{c1}} At the arch he stopped and looked back down the passage, toward the vault and the knocking under its floor. {{c1}}"That's not the abbot's work. Somebody's been down here since he died, and they're still at it. We get these papers into the light, and then we find the way down behind that gate — not through the gap."{{/c1}}
```
