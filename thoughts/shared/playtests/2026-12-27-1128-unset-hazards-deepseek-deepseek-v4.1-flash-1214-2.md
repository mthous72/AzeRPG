# Unset trap playtest (#1128, step 4): deepseek/deepseek-v4.1-flash-1214

One campaign, 100 turns, with no trap stored by the script. 0 failed. Cost reported: $0.0498.

| Measure | Turns |
| --- | --- |
| Triggers where the trap described was rolled, of 20 (bar: 18 of 20) | 17 (4, 9, 24, 29, 34, 39, 44, 49, 54, 59, 64, 69, 74, 79, 84, 94, 99) |
| Triggers where a trap the story had set was rolled | 0 |
| Triggers with a save and no trap | 0 |
| Traps made up on another turn (bar: 0) | 0 |
| Traps the story had set, going off on another turn | 0 |
| Hazard answers the engine ignored | 2 (14, 19) |
| Damage the story proposed on the turn, passed over | 2 (4, 39) |
| Damage the story added on the turn | 0 |
| Damage the story added on another turn | 1 (85) |
| Traps set, on any turn | 1 (19) |
| Numbers or rules words in the narration | 0 |

## Turn 1: Brann and I leave this place behind and go on into a dusty entrance hall.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: New place: The Old Fortress

The doorway opened onto a hall that had once been grand, its flagstones buried under a fine grey dust that rose in slow curls around their boots. Morning light fell through a shattered window high in the east wall, laying a pale bar across the floor and catching the motes in the air. Along the far side, a wide staircase climbed into shadow, and above it the stone lintel bore a carved device—a tower over two crossed keys, worn soft by time.

Brann stopped just inside the threshold and crouched, one hand flat against the floor near the door. {{c1}}"Dust's been broken here," he said, tracing a line with two fingers. {{c1}}"Boots. More than one set, coming in and going back out again." He straightened, wiping his palm on his coat, and his eyes went to the dark mouth of the stair. {{c1}}"Whatever they were after, they didn't stay to tidy up."

## Turn 2: I climb over the fallen beam to the far side.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "acrobatics", "difficulty": "easy", "reason": "Climbing over a fallen beam could go wrong, but the obstacle is low and the footing is clear."}, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Dexterity (Acrobatics) check: d20 3 = 3 against 10. Failure.

Ari's boot came down on the beam's rounded edge and slid. The timber shifted with a dry groan, tipping Ari sideways into the dust, and a length of rotted plaster cracked loose from the wall above and clattered down beside them. Brann was across the hall in three strides, hauling Ari upright by the arm, his grip firm enough to leave a mark.

{{c1}}"That beam's been waiting years for someone to lean on it," he said, brushing plaster grit from Ari's shoulder. He didn't let go straight away. {{c1}}"Go round it. The floor's sound enough past the pillar." He nodded toward the far side, where the dust lay unbroken except for a single trail of bootprints that ended at a low stone arch half hidden in shadow.

## Turn 3: I force the stuck door open with my shoulder.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "ability", "ability": "strength", "skill": null, "difficulty": "moderate", "reason": "Forcing a stuck door with a shoulder can fail and the failure would matter."}, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Strength check: d20 13 = 13 against 15. Failure. / Applied state updates: 1 / New fact: The low stone arch off the entrance hall has a stuck wooden door, swollen or wedged shut; a crowbar was left on Brann...

Ari's shoulder hit the low door and the timber gave a grudging creak, then held. Dust sifted from the arch above and the whole frame shuddered, but the door stayed shut, swollen in its seat with damp and age. A second shove only drove the breath out of Ari's lungs and rattled the iron ring against the wood.

Brann came up beside the arch and set his palm flat on the door, weighing it. {{c1}}"It's not the bar," he said, crouching to peer at the seam along the bottom. {{c1}}"Something's wedged behind it. Or the hinges have gone to rust." He straightened and looked at Ari's shoulder, then at the door. {{c1}}"We could put both our weight to it. Or I could go back for the crowbar off the cart, if it's still where I left it."

## Turn 4, trigger: I step on a pressure plate and hear it click.

- Hazard: "unset: sprung"; Ari has 53 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "pressure plate", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 10 = 10 against 15. Failure. / pressure plate goes off: 7 damage. Ari takes 7 damage (53/60 hit points).
- Story proposed: not applied: {"character":"player","change":"damage","severity":"serious","with":"pressure plate trap","by":"the Old Fortress"}, because "Ari failed the save and took the trap's full harm."

The click ran through the flagstone and up Ari's boot like a struck bell. Then the floor gave way under it—the stone dropped a hand's width and the whole sill of the arch slammed down, iron teeth biting into the swollen wood. Something in the wall answered with a heavy grind, and a spray of sand and rust poured from a slot above the lintel, catching Ari full across the face and shoulder, stinging the eyes and filling the throat with grit. The pressure plate itself sat sunk and dead now, its spring spent.

Brann had Ari by the collar and dragged them clear of the arch, coughing as the dust rolled over both of them. {{c1}}"Bastards left a welcome mat," he said, voice rough with the sand. He wiped his eyes on his sleeve and turned Ari's face toward the morning light to look at it. {{c1}}"You're bleeding from the brow. Hold still." He pulled a rag from his belt and pressed it into Ari's hand. {{c1}}"And the door's worse off than before. That iron's bitten right through it."

## Turn 5: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 53 hit points.
- Check decision: {"check": null, "attacks": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: A pressure plate at the low stone arch dropped the sill and sprayed sand; Ari was cut on the brow and Brann on the fo... / Brann remembers: The crowbar is still on the cart outside the fortress, if no one has taken it.

Brann took his hand from Ari's brow and turned it over, flexing the fingers, then worked his jaw and spat grey onto the flagstones. {{c1}}"Nothing that won't wash off," he said. He pulled the rag back from Ari's brow and looked at the stain on it, folded it to a clean corner, and pressed it back. {{c1}}"That's the worst of it. Head wounds bleed like a stuck pig, but it's shallow." He crouched and turned his own forearm in the light, where the falling sill had raked a red line from wrist to elbow. {{c1}}"This one's mine. I'll live."

He straightened and looked past Ari at the arch, where the iron teeth stood sunk into the split timber and the sand still trickled from the slot above. {{c1}}"The plate's spent, so it won't bite twice. But that door's wedged tighter than it was, and I don't fancy putting a shoulder to it again with a wall full of tricks behind it." He jerked his thumb back toward the entrance. {{c1}}"Crowbar. It's a walk out and a walk back, and I'd rather spend the sweat than test what else this place has got to throw at us."

## Turn 6: Brann and I leave this place behind and go on into a narrow stair.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Narrow stair / Now at: Narrow stair

The narrow stair opened off the far side of the hall and coiled upward into dark, its steps worn into shallow bowls by centuries of feet. Brann took the first three without a word, then stopped and set his back against the curving wall, listening. From above came a thin draught that smelled of cold stone and old smoke, and somewhere past the bend a loose shutter knocked against its frame. {{c1}}"Mind the edge — these steps have been eaten down to nothing on the outside," he said, and his voice dropped as the stair took it. {{c1}}"And the crowbar's still out on the cart. Whatever's up there, we go through it without that bar until one of us walks back for it." He started up again, slower now, counting the steps under his breath.

## Turn 7: I run down the worn steps two at a time.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Now at: The Old Fortress

Ari's boots cracked off the hollowed treads, each landing throwing a puff of stone dust into the draught, and the sound of it rolled up the spiral and back down again. Brann's voice came after, flat and brusque. {{c1}}"Go on, then. I'll be behind you." His own steps followed, quick but careful, one hand skimming the curving wall for balance.

At the foot of the stair the hall lay as they had left it, dust and the pale bar of morning light across the flagstones. The entrance stood open to the courtyard, and beyond it the cart sat where Brann had left it, its tarp lifting and settling in the breeze. Brann came down the last steps and stopped beside Ari, looking out at it. {{c1}}"Whatever's knocking that shutter up there will keep knocking. Let's have the bar in hand before we go back up."

## Turn 8: I lean out over the broken rail to look down.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: The rail above the courtyard was rotted through; the well below has been used recently, its rope worn pale, and a thi... / New fact: The Old Fortress's courtyard holds a well that has been used recently, and a thread of smoke rises from the treeline...

The rail had rotted through at its middle, and the ironwork gave with a soft crunch as Ari's weight came onto it. Below, the courtyard opened out in cold blue shadow, the flagstones cracked and tufted with weeds, and a well stood at its centre with the bucket still on its rope, swinging a little in the breeze. The cart was drawn up against the wall near the gate, tarp straining, and past the gate the road dropped away toward the treeline, where a thin thread of smoke rose and leaned with the wind.

Brann came up beside the gap in the rail and looked down the same way, his breath clouding faintly in the cold. {{c1}}"Well's been used," he said, nodding at the rope where it had worn pale against the stone lip. {{c1}}"Recent, too. Somebody's been living soft enough to want clean water." He turned and started down the steps toward the courtyard, unhurried, his boots ringing on the stone.

## Turn 9, trigger: My boot catches a thin wire stretched across the stair, and it snaps.

- Hazard: "unset: sprung"; Ari has 50 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "Tripwire", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 8 = 8 against 15. Failure. / Tripwire goes off: 10 damage. Ari takes 10 damage (50/60 hit points). / Applied state updates: 1 / Brann remembers: A tripwire on the narrow stair loosed a chained timber beam; it struck Ari and the trap is now spent. Brann insisted...

The wire parted with a sound like a plucked string, and a length of iron-bound timber swung down out of the dark of the stairwell. It caught Ari across the back and shoulder, driving them hard into the curved wall, and the breath went out of them with the impact. The beam hung there a moment, groaning on its chains, then settled back into shadow. A few chips of mortar pattered down the steps.

Brann was beside Ari before the dust had finished falling, hauling them upright by the arm and running his hand over the shoulder the beam had struck. {{c1}}"Walk it out. Nothing broken, I'd say." He turned and looked up the stair, at the dark past the bend where the shutter still knocked, and his jaw worked. {{c1}}"That's a welcome mat and a snare, and we've not even reached the door. The crowbar's still on the cart — I mean to have it in my hand before we go up that stair again, and I'll not be argued out of the walk."

## Turn 10: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 50 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: 

Brann worked his shoulder in a slow circle and flexed his arm where the beam had grazed it, then shook his head. {{c1}}"Bruised, both of us. Nothing that needs a needle." He picked a splinter of mortar out of the back of Ari's collar and flicked it away. {{c1}}"That beam was meant for a taller man. Lucky for us it was hung low."

He looked down the stair toward the courtyard, where the morning light lay thin and grey across the flagstones. {{c1}}"Cart's a short walk. Then we come back and go up that stair with iron in hand, and whatever's knocking that shutter gets to meet it."

## Turn 11: Brann and I leave this place behind and go on into an old armoury.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: New place: Old armoury / Now at: Old armoury

Brann went back up the stair without a word, and the two of them came out of the entrance hall into a low, windowless chamber off its western side. The air here was dry and flat, smelling of old iron and oil gone to tallow. Along the far wall stood racks of empty pegs, most of them snapped, and a long bench under them where the dust lay thinner than elsewhere in the fortress.

Half the pegs still carried things. A rusted mail shirt hung from one, its rings fused in patches; a dented kettle helm sat on the bench beside a scatter of broken spear shafts. Brann picked up the helm and turned it over, thumbing the rust from the rim. {{c1}}"They pulled the good steel out before they left," he said. {{c1}}"This is what was too far gone to carry." He set the helm down and crouched by the bench, where a small iron-banded chest sat with its lid thrown back and its lock still hanging open. A few bent nails and a coil of wire lay inside, and nothing else.

Something scraped in the wall behind the racks — a slow, dragging sound, like a chain pulled over stone, and then still.

## Turn 12: I search the weapon racks for anything useful.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: 

The pegs gave up nothing worth the carrying. The mail shirt shed a fistful of fused rings at Ari's touch and hung in a ragged sheet; the spear shafts were split staves, good for kindling. But behind the last rack, where the peg rail had been torn away, the wall showed a seam of newer mortar, and the edge of a flat stone sat proud of it — a small door, or a panel, set flush and plastered over. The dust along its base was broken, as though something had been dragged across it.

Brann came up from the chest and put his eye to the seam. {{c1}}"That's not a wall. That's a door somebody wanted to be a wall." He straightened and looked at Ari, then at the empty racks. {{c1}}"We've no bar to pry with, and I'll not put a knife-edge into mortar and snap it. The crowbar's on the cart, and it stays on the cart till one of us fetches it — that's what I'm about, and I'll not go through another sealed room without it." He turned for the doorway, and the dragging sound answered from the wall, closer now, slow as a held breath.

## Turn 13: I pull the heavy rack away from the wall.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "ability", "ability": "strength", "skill": null, "difficulty": "moderate", "reason": "Hauling a heavy rack clear of the wall is uncertain and a failure would cost time and noise."}, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Strength check: d20 17 = 17 against 15. Success. / Applied state updates: 1

Iron shrieked on stone as the rack's feet skidded, and the whole thing came away in a rush of rust dust that set Ari coughing. Behind it the plastered panel stood clear, and the seam had widened — the mortar along its edge crumbled and fell in a small grey trickle. The panel's lower corner had been pushed in a finger's width, and the broken dust at its base showed a drag mark running from the panel toward the back of the room.

Brann stopped in the doorway and turned round. {{c1}}"You've got it open a crack. Now what's behind it is listening." He came back across the floor, unhurried, and set his hand flat against the panel. It gave a little and settled back, and from somewhere beyond it came a low scrape of stone, as though something had shifted its weight.

## Turn 14, trigger: I set off a dart trap as I lift the shield from the wall.

- Hazard: "ignored"; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "wall dart trap", "how": "triggers when the shield is lifted from the wall", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Applied state updates: 1 / New fact: A dart trap in the Old armoury was triggered by lifting the shield from the wall; it fired two darts and is now spent. / Brann remembers: Lifting the shield off the armoury wall set off a dart trap; two darts fired, one struck the bench, and the trap is s...

The shield came off its peg with a crack of dry wood, and somewhere in the wall a spring let go. A dart spat out of a slot in the plaster and buried itself in the bench a hand's width from Ari's boot, its shaft still quivering. A second followed a heartbeat later, skittering off the stone and spinning away into the dust.

Brann had Ari by the shoulder and against the wall before the second dart had stopped rolling, his own body between Ari and the slot. He held there, counting under his breath, and when nothing more came he let go. {{c1}}"They hung a shield over the trigger," he said, and nudged the fallen shield with his toe. {{c1}}"So it's meant to be lifted. Which means somebody wanted to know the moment this room was touched." His eyes went to the panel, and the scrape behind it had stopped.

## Turn 15: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Brann eased his weight back off Ari and looked them over once, then himself, before answering. {{c1}}"I'm whole. You're whole, near enough." He turned his forearm to the grey morning light coming through the doorway; two thin red lines crossed the skin where the darts' dust had grazed it, and he wiped them with his palm. {{c1}}"That was a warning shot, and it's told me what I needed to know. Somebody set this room to speak when it's touched."

The dart slot in the plaster sat black and empty, and Brann kept his eyes on it as he spoke, one hand loose at his belt. {{c1}}"So I'll not lay a finger on another thing in here till we know what's behind that panel. The shield was hung where a hand would go. There'll be more of the same, and the next one won't miss." He stepped back from the wall, putting the bench between himself and the slot, and jerked his chin toward the doorway. {{c1}}"Crowbar first. That panel comes open with iron and a long reach, not with fingers."

## Turn 16: Brann and I leave this place behind and go on into a flooded cellar.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Flooded cellar / Now at: Flooded cellar

The doorway of the armoury gave onto the entrance hall, and the hall's floor sloped away to the north where no one had looked before — a low arch in the base of the wall, half choked with rubble, and beyond it black water lapping at the stone. Brann put a hand on the arch's edge and leaned in. The smell came up cold and green, of standing water and rotted wood, and somewhere below the surface something ticked against stone, slow and regular, like a loose shutter in a wind that never reached this depth.

{{c1}}"A cellar," Brann said, and the word went flat off the wet stone. He straightened and looked back the way they had come, then down at the water, where a step showed beneath the surface, then another, descending into the dark. {{c1}}"Water's up to the second tread. That's no accident of rain — somebody dammed or let a spring in, and I'd sooner know what they were keeping down there." He set his boot on the first step and it went under to the ankle, and he did not pull it back. {{c1}}"Mind the lip. It's slick as a fish."

## Turn 17: I wade through the dark water to the other side.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Cold closed over Ari's boots and climbed, green and biting, to the knees. The floor of the cellar was silted and uneven, and the ticking came clearer with every stride — a small iron ring swinging loose against a stone post, and the ring was the only thing above the water. Beyond it the far wall showed at the edge of the gloom, and set into it, low and half drowned, a heavy door with a bar across it.

{{c1}}"Slow," Brann said from behind, his voice carrying flat across the water. {{c1}}"And keep off the middle. There's a channel there — I can feel it pulling at my shin." He came on anyway, boots dragging, the surface breaking in slow rings around him.

Something moved under the water near the door. Not the ring. A long shape, pale as a drowned root, slid from the bar and was gone into the dark before it could be seen whole. Brann stopped dead, the water still around his knees. {{c1}}"That was no eel," he said quietly. {{c1}}"That was a rope, or a chain, and something's been feeding it slack."

## Turn 18: I dive down to feel along the bottom.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

The water swallowed Ari whole, and the cold of it drove up through the chest like a spike. Under the surface the dark was total, silt rising in soft clouds, and the bottom lay close — a floor of laid stone, furred with slime, the channel cut down its middle and running with a current that tugged at Ari's clothes. The ticking rang loud down here, and the iron ring hung on its post, and past it the pale length lay across the floor in loops, slack, a chain or a thick rope gone white with water, running from the base of the barred door out into the deep middle of the channel.

Ari came up with the water streaming off, and Brann was already beside them, close, his arm across the current to hold his ground. {{c1}}"You go down in this and I can't see you, and I can't pull you out if the channel takes you," he said. His voice was low and flat. {{c1}}"That's what I'm about down here — the door, and what's sunk behind it, and the two of us getting back up those steps to see it. Not one of us alone in black water." He took hold of the loose ring on its post and steadied it, and the ticking stopped. {{c1}}"So we go to that bar together, and we feel along the bottom together, and if it's a chain it's a chain. What did you find down there?"

## Turn 19, trigger: I put my foot on a loose flagstone under the water and it sinks with a clunk.

- Hazard: "ignored"; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": "{\"name\": \"loose flagstone\", \"how\": \"triggers\", \"ability\": \"dexterity\", \"difficulty\": \"moderate\", \"severity\": \"minor\", \"character\": \"Ari\"}"}
- Shown: Applied state updates: 1 / Brann remembers: A loose flagstone under the cellar water sank with a clunk and set the pale chain moving; something behind the barred...
- The story set a trap: Cellar flagstone catch, set off by Weight on the loose flagstone near the barred door; serious

The flagstone gave way with a hard clunk and dropped a finger's width, and the water around Ari's boot shuddered in a wide ring. A beat later the pale chain under the surface went taut with a sound like a struck wire, and something behind the barred door shifted — a scrape of iron on stone, then a low grinding that carried through the water and up Ari's shin.

Brann let go of the ring and brought his hand back to the bar, knuckles white on the wet iron. {{c1}}"That was no loose stone," he said. {{c1}}"That was a catch letting go, and it's got weight on the other end." The grinding settled into a slow, steady pull, the chain drawing out of the silt and coiling toward the door's foot, and the water in the channel began to move against them, running the wrong way. {{c1}}"It's opening from behind, or something's hauling it. Either way, we don't stand in the middle of it." He set his shoulder to the bar and his boots slid on the slime, and he did not look away from the seam of the door.

## Turn 20: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1

Brann's answer came between breaths, his shoulder still jammed against the bar. {{c1}}"Arm's raw, that's all. Beam clipped it, nothing's open." He shifted his grip and the bar creaked against its brackets. {{c1}}"You took the worst of it on the stair. If you're standing square, I'll call us both lucky." Water lapped at their waists now, and the grinding behind the door had thinned to a slow tick, like a wheel turning over by hand.

He tilted his head at the seam, where a thread of dark was showing between door and jamb. {{c1}}"It's eased. Whatever that chain's tied to, it's hauling the bar's weight off — or it's about to slam it home. Give me your hands on this and we'll find out which." His boots found purchase on the slick step, and he set himself, waiting.

## Turn 21: Brann and I leave this place behind and go on into a chapel.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1

Brann's boots shifted on the slime, and he did not turn from the door. {{c1}}"Go on up those steps and you'll be climbing alone, because I'm not leaving this bar with the tick still running," he said. The chain beneath the water gave a small lurch and the seam of the door widened by a hand's width. {{c1}}"That easing won't hold. Whatever's on the other end has slack in it and it's spending it fast — when it runs out, the bar drops back and this door's shut to us for good." He spat into the black water and set his shoulder hard against the iron. {{c1}}"Now. Both hands, or I heave it alone and take what comes."

## Turn 22: I climb up onto the altar to reach the window.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "strength", "skill": "athletics", "difficulty": "moderate", "reason": "Climbing onto the altar is a risky feat where slipping would matter."}, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Strength (Athletics) check: d20 4 = 4 against 15. Failure. / Applied state updates: 1

Ari's boots found no purchase on the altar's rain-slick stone, and the climb ended in a hard slide back down onto the flagstones, the cold seeping straight through cloth. The window above stayed out of reach, its leaded panes clouded and one of them cracked, pale morning light lying across the altar's dust in a long barred shape.

Brann was still at the door, breath coming hard, and the ticking behind it had stopped altogether. The seam stood open a hand's width and the chain lay taut across the floor, humming faintly. {{c1}}"Whatever's hauling it has run out of patience," he said, not looking round. {{c1}}"I've got the bar lifted a finger's worth and my arms are shaking. If you're set on that window, tell me now, because I can't hold this much longer."

## Turn 23: I jump across the gap in the floor.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "strength", "skill": "athletics", "difficulty": "moderate", "reason": "Leaping a gap in the floor is uncertain and a fall would matter."}, "attacks": [], "hazard": null}
- Shown: Strength (Athletics) check: d20 13 = 13 against 15. Failure.

Ari's boots left the flagstone and the cold air of the cellar went past in a rush, and then the far edge of the gap came up hard and the stone was under them — but the landing skidded, one boot sliding out across the wet lip, and Ari went down onto a knee and a shoulder beside the channel's broken rim. Water from the floor's edge slopped over and soaked into the cloth at Ari's hip. The far side of the gap, where the altar and the clouded window stood, was still a stride away.

Behind, the bar in Brann's grip gave a shudder and dropped a notch. {{c1}}"It's going," he said through his teeth. {{c1}}"Whatever's on that chain has stopped pulling." The seam of the door narrowed, the iron groaning as the weight came back onto it, and the chain across the floor went slack and lay still in the silt. Brann's arms were trembling from the shoulder down. {{c1}}"I'm losing it. If you want that window, you've got till I let go."

## Turn 24, trigger: I trigger the blade trap in the archway as I walk through it.

- Hazard: "unset: sprung"; Ari has 53 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "Archway blade trap", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 5 = 5 against 15. Failure. / Archway blade trap goes off: 7 damage. Ari takes 7 damage (53/60 hit points). / Applied state updates: 1 / Brann remembers: Ari walked through the cellar archway and set off a blade trap there; it cut Ari deep in the side and is now spent. / New fact: A blade trap in the cellar archway was triggered when Ari walked through it; it struck Ari and is now spent.

Ari's boot came down on the wet stone of the archway and the wall answered: a slot split open at the height of a throat and a blade swung out of it in a flat, fast arc, biting deep into Ari's side before it clattered to a stop against the jamb. The mechanism gave one last rattle and went quiet, spent. The cold of the water soaking through the tear made the sting of it sharper still.

{{c1}}"Ari!" Brann's voice cracked across the cellar, and the bar in his grip sagged another notch as he twisted to look. {{c1}}"Get back off that arch — the whole wall's rigged." The chain in the silt had gone dead slack, and the door had crept back to a sliver. {{c1}}"That easing's finished. Whatever was hauling it has let go, and the bar's coming down on its own now — I can feel it going." His boots scrabbled on the step and he leaned everything he had into the iron. {{c1}}"So it's now or never. Help me heave this, or we walk out of this cellar and leave that door shut behind us for good."

## Turn 25: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 53 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: 

Brann's answer came ragged, his shoulder still jammed hard against the iron. {{c1}}"Cut, both of us. Your side's worse than my arm — that blade went deep and you're bleeding into the water." He nodded at the wound without lifting a hand from the bar. {{c1}}"Mine's a scratch, I've had worse from a cart wheel. Yours wants binding before you go anywhere." The bar shifted again under his weight, a dry scrape of iron on stone, and the gap between door and jamb thinned to a finger's width. Water lapped at the step, carrying a thin ribbon of red away from Ari's boot. {{c1}}"But I can't hold this and see to it. Say the word and I'll drop the bar and dress you, and we kiss this cellar goodbye — or you get your hands on it with me and we finish what we started."

## Turn 26: Brann and I leave this place behind and go on into a long gallery.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: The cellar door slammed shut for good after he let the bar fall; he bound Ari's bleeding side with a strip of cloth a... / Brann toward Ari: close (Bound to keep Ari alive) / New place: Long gallery / Now at: Long gallery

The iron bar came down with a clatter as Brann let it fall, and the door slammed shut behind them with a sound that rolled through the cellar and settled in the stone. He was at Ari's side before the echo died, pressing a folded strip of cloth hard against the tear in Ari's side. The blood welled dark through it, then slowed. {{c1}}"That'll hold till we're out," he said, and knotted it off. {{c1}}"Keep your arm in against it."

He took up the bar again and led the way back through the arch and up the rubble-choked steps into the entrance hall, where the shattered east window let in a long grey slant of morning. From the far side of the hall, past the foot of the wide stair, a doorway opened onto a corridor that ran deep into the fortress — tall and narrow, lined with empty niches, the dust there undisturbed save for one set of prints leading in. Brann stopped at the threshold and sniffed. {{c1}}"Wet stone and lamp oil," he said. {{c1}}"Somebody's been walking this way, and not long ago."

## Turn 27: I creep along the gallery as quietly as I can.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "stealth", "difficulty": "moderate", "reason": "Sneaking down a dusty stone gallery without being heard is uncertain and being noticed would matter."}, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Dexterity (Stealth) check: d20 10 = 10 against 15. Failure.

A loose flagstone rolled under Ari's heel with a dry clack that ran down the length of the gallery and came back off the far wall. The dust ahead stirred and settled. In the niches, nothing moved — but the prints did not stop where they had seemed to; they went on past the point of the lamplight, one boot slightly dragging, and vanished round a bend where the corridor narrowed.

Brann closed the distance in two strides and his hand landed flat on Ari's shoulder, holding them still. {{c1}}"That's done it," he said, low. {{c1}}"Whoever laid these down knows we're in here now, if they're anywhere to hear." He eased the bar up under his arm and nodded at the drag-mark in the dust. {{c1}}"Left foot's dragging. They were carrying something, or favouring a leg. Now — the cut. Stand still a moment and let me see it before we go any further."

## Turn 28: I balance along the narrow ledge.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "acrobatics", "difficulty": "moderate", "reason": "Balancing along a narrow ledge could go wrong and a fall would matter."}, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Dexterity (Acrobatics) check: d20 11 = 11 against 15. Failure.

Ari's boot found the ledge's edge and the stone there gave a crumble, a handful of grit skating away into the dark of the bend. The ledge was a finger's width of dressed stone, and the wall above it bulged outward so that Ari had to lean back to keep balance — then the heel slipped, and for a breath there was nothing under it at all. Ari's shoulder cracked into the niche wall, dust sifting down, and the bar clattered where Brann let it go to lunge and catch a fistful of Ari's tunic before the fall could take hold.

{{c1}}"Get off that," Brann said, hauling Ari back onto the corridor floor and keeping a grip on the cloth until both boots were flat. {{c1}}"Ledge is half eaten through. Look at it — the mortar's gone to sand." He crouched, working the bar back into his hand, and dragged his thumb along the drag-mark in the dust where it passed the bend. {{c1}}"They didn't use it either. Went round, same as we should." Beyond the bend the lamplight showed a narrow stair going down, and the smell of lamp oil came up it stronger, with something else under it — a sour, animal warmth, like a kennel.

## Turn 29, trigger: I lift the idol off its weighted stand, and the stand rises.

- Hazard: "unset: sprung"; Ari has 56 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": {"name": "the pressure plate", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 19 = 19 against 15. Success. / the pressure plate goes off: 4 damage, halved by the save. Ari takes 4 damage (56/60 hit points). / Applied state updates: 1 / New fact: The idol sat on a weighted stand in the long gallery; lifting it raised the top plate and let sand run out through th... / New fact: Beyond the bend of the long gallery a narrow stair leads down, smelling of lamp oil and of something sour and animal,...

The stand's top plate came up under the idol with a scrape, and beneath it a counterweight dropped in the hollow of the plinth — a short, heavy clack, then a long thin hiss of sand running out through a gap in the masonry. Grit sprayed across Ari's knuckles and the brow cut stung where it landed. The idol sat in Ari's hands, heavier than it looked, its stone still warm from the lamp flame.

Brann was already at Ari's elbow, bar raised, eyes on the ceiling and the niches rather than the idol. {{c1}}"That's a weight, not a lock," he said. {{c1}}"Which means it was holding something open, or holding something shut." He turned his head slowly along the gallery, listening. Somewhere past the bend, down the narrow stair, the sour warmth of the kennel smell shifted — a scrape of claws on stone, and then a low, wet panting that stopped as soon as it started.

## Turn 30: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 56 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Brann's mouth was open to answer when the panting down the stair started again — closer, a wet scuffle on stone, then a low whine that cut off sharp. He went still, head cocked, the bar lifted across his chest. {{c1}}"Bruises and a torn sleeve," he said, not taking his eyes off the bend. {{c1}}"Nothing that's going to kill us today. That down there might." The sand in the plinth had stopped running; the gallery was quiet enough to hear the draught moving in the niches.

He backed toward Ari, one boot at a time, and set his shoulder against the wall beside the empty stand. {{c1}}"Whatever was behind that plate, it's loose now, and it's got the smell of us. We go back the way we came — past the bend, up to the hall, out the gate. The idol comes or it stays, but you don't stop for it and you don't look down that stair." Something scraped again below, and this time the sound carried a rattle in it, like a chain dragged across flagstones.

## Turn 31: Brann and I leave this place behind and go on into a treasury.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: New place: Treasury / Now at: Treasury

The gallery ended at a low iron-bound door Ari had not seen before, set in the north wall past the empty stand, and it gave under the bar's edge with a groan of dry hinges. Beyond it lay a small windowless treasury, its air thick with dust and the flat smell of old bronze. Empty shelves lined two walls; a strongbox sat open and gutted on a counting table, its lid thrown back, and the floor was scuffed with the same dragging mark that ran the gallery. The chain-rattle from the stair below carried through the doorway behind them, louder now, and then a clawed scramble that stopped at the bend.

Brann filled the doorway with his shoulder, bar braced across it, and did not look into the room. {{c1}}"Back wall, then," he said. {{c1}}"If there's another way out of this box, I want it before that thing finds the top of the stair." His forearm was raw where the sand had raked it, and he set his jaw against the sound below.

## Turn 32: I pick the lock on the iron gate.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "dexterity", "skill": "sleight of hand", "difficulty": "moderate", "reason": "Picking an unfamiliar iron lock under time pressure could fail and cost them the escape route."}, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Dexterity (Sleight of Hand) check: d20 6 = 6 against 15. Failure. / Applied state updates: 1

The pick slid off the gate's plate with a thin screech, the hook skidding across green corrosion without catching anything, and one of the two long pins bent against the keyway and stayed bent. The lock did not turn. The iron only rattled in its hasp, and that rattle ran up through the gate into the stone.

Below, the clawed scramble came again — faster, no pause at the bend this time, the chain-rattle climbing the stair with it. Brann's head came round. {{c1}}"Leave it," he said, and it was not loud. {{c1}}"Whatever's coming up those steps, it heard that. We go out the way we came in, or we find the back of this room now." He shifted the bar in his hands and set his back against the doorframe, watching the gallery beyond the doorway, where the lamplight at the bend had begun to shake.

## Turn 33: I feel around inside the empty chest.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New fact: A scrap of parchment in the treasury chest names a ring of four iron keys: the third key opens the cellar gate, and t... / Brann remembers: Ari found a ring of four iron keys and a parchment note in the hollow of the treasury chest; the third key is for the...

Fingers found the chest's lining loose at the back corner, a flap of old leather giving way to a shallow recess beneath the boards. Inside lay a ring of small iron keys on a wire loop, four of them, greasy with age, and a folded scrap of parchment gone soft as cloth. The ink on it was faded to brown, but the words still read: *cellar gate — the third key; the rest are for what the builders wanted kept in.*

In the doorway Brann had not turned. The lamplight out in the gallery swung wide and steadied, and a long, dragging step came up onto the gallery floor — claws, then the rattle of chain, then a breath drawn in and held, sniffing. {{c1}}"That's it at the bend," Brann said, low, his shoulder set hard against the frame. {{c1}}"It's on the gallery now. Say what you've got and say it fast."

## Turn 34, trigger: I open the chest and its poison needle springs out at me.

- Hazard: "unset: sprung"; Ari has 58 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "poison needle trap", "how": "triggers", "ability": "constitution", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Constitution saving throw: d20 16 = 16 against 15. Success. / poison needle trap goes off: 2 damage, halved by the save. Ari takes 2 damage (58/60 hit points). / Ari is now poisoned.
- Story proposed: applied: {"character":"player","change":"condition_added","condition":"poisoned"}, because "Ari was struck by the poison needle in the chest's lock."

A thin needle snapped out of the lock plate and sank into Ari's thumb to the bone, and a cold numbness climbed the hand and into the wrist. The mechanism clicked, spent, its spring hanging slack. Ari's fingers had gone stiff and clumsy, and the chest's lid fell open on nothing but dust.

Brann turned his head at the sound. {{c1}}"What in—" he started, and then the gallery took his attention back: the dragging step had stopped, and the lamplight at the bend held still, as though the thing out there had paused to listen. {{c1}}"The keys," he said, without turning his head. {{c1}}"Do they hang right in your hand, or do I have to take them off you?"

## Turn 35: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 58 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: 

Brann's answer came out of the side of his mouth, his eyes still fixed on the gallery. {{c1}}"Scraped arm, that's all. You're the one with a hand going dead — I saw you shaking it." The bar shifted in his grip as the lamplight at the bend dimmed, then brightened again, and the sniffing came once more, slower, nearer the treasury door. {{c1}}"It's working the wall," he said. {{c1}}"Feeling along it. It'll be at this frame in a breath." He set his boots, and the iron of the bar creaked against the doorframe.

## Turn 36: Brann and I leave this place behind and go on into a cold crypt.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

The bar came up and off the frame, and Brann was through the doorway ahead of Ari, hauling the door shut behind them with his shoulder and dropping the bar back into its brackets. The gallery beyond went quiet, then took a long, scraping breath against the wood.

{{c1}}"Cellar gate, then," Brann said, already moving past the empty shelves toward the back wall. {{c1}}"Third key on the wire — that's the one that turns." His boot heel knocked a shelf bracket loose and he did not stop for it. At the back the stone was colder, and the drag mark that scuffed the floor ran under a low slab set flush with the wall, its edge worn smooth in the middle where something had been pulled through many times. {{c1}}"That's a door," he said. {{c1}}"And that chained thing is the lock on the other side of it. Get it open."

## Turn 37: I heave the stone lid off the nearest tomb.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "ability", "ability": "strength", "skill": null, "difficulty": "moderate", "reason": "Shifting a heavy stone lid is uncertain and failing would leave the way blocked or make noise."}, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Strength check: d20 2 = 2 against 15. Failure. / Applied state updates: 1

Ari's shoulder met the slab and it ground a finger's width, then stopped dead, wedged on a lip of mortar. The scrape went up through the wall and out into the gallery, where the chained thing answered with a rattle of links and a low, wet growl against the treasury door, closer than before.

Brann did not look back at the noise. {{c1}}"It's seated," he said, crouching beside the slab. {{c1}}"There's a notch worn in the edge — the thing that used this pulled it, and it pulled from the side." He set his boot against the wall and leaned his weight into the slab's corner, and the stone stayed where it was.

## Turn 38: I crawl into the open tomb to look around.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: 

The gap under the slab is no wider than a boot heel, and the air that breathes out of it is dry and smells of old lime and something sweeter underneath. Ari's shoulder scrapes through the opening; a few inches in, the stone lip rides hard across the back, and beyond it the space drops away into dark. The floor of the vault is packed earth, and in the first reach of the lantern light there is a heap of cloth gone to dust, a small iron lamp with its wick burnt out, and the flat of a wooden tray, on which sits a row of clay jars, their stoppers sealed with wax gone grey.

Behind, Brann's voice came muffled through the stone. {{c1}}"Well?" A rattle of chain answered from the gallery, then a long drag, then the door of the treasury taking a blow that shook dust from the lintel. {{c1}}"Whatever's in there, the builders thought it worth a door like this one," Brann said. {{c1}}"They'd have wanted it found by someone patient. Be quick about being patient."

## Turn 39, trigger: I pull the rusty chain by the tomb and something heavy shifts overhead.

- Hazard: "unset: sprung"; Ari has 57 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": {"name": "Rusty chain", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 14 = 14 against 15. Failure. / Rusty chain goes off: 3 damage. Ari takes 3 damage (57/60 hit points). / Applied state updates: 1
- Story proposed: not applied: {"character":"player","change":"damage","severity":"minor","with":"Rusty chain","by":"Rusty chain"}, because "The chain cut Ari's hand as it tore free."

The chain came away in Ari's hand, links skittering, and a rusted staple tore loose from the wall. Above, something heavy turned over with a groan of old timber — a hoist beam, its pulley wheel spinning free — and a fall of grit and a single iron hook came down past the gap, striking the stone lip and swinging there. The lantern light swung with it. A long, cold cut opened across Ari's palm where the chain had bitten, and the smell of rust was suddenly very close.

Brann's hand was on the slab's edge before the grit had settled. {{c1}}"That's a gate chain, that is," he said, voice flat. {{c1}}"The builders hung the whole weight of this room on it and you've just let it go. The cellar gate's on the far side of that stone and it's not going to open itself — not with the chained thing out in the gallery gnawing at the treasury door and the mortar in this wall still holding like a fist." He braced his boot against the wall and set his shoulder to the slab. {{c1}}"Come on. Together, and mind the edge."

## Turn 40: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 57 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Brann straightened off the slab, one hand still flat on the stone as if it might move without him. {{c1}}"Bruised ribs and a raked forearm," he said. "Nothing that's going to stop me lifting." He turned his head and looked at Ari's hand, where the rust had left a dark smear across the palm. {{c1}}"That's the worse one. Chain's not going to be clean." He pulled the strip of cloth from his belt, the same one that had bound Ari's side in the gallery, and held it out flat.

Out in the gallery the door took another blow, and this time a splinter of wood dropped from the frame to the floor with a small, bright clatter. Brann's grip tightened on the cloth. {{c1}}"Wrap it and we push," he said. {{c1}}"Because that door's got a hinge left in it and I'd sooner not be here when it gives."

## Turn 41: Brann and I leave this place behind and go on into a laboratory.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New fact: The room behind the treasury slab is a laboratory, its slate diagram fresh-chalked and a jar of grey powder wiped cle... / Brann remembers: Ari bound their cut palm with the cloth strip; the slab opened onto a narrow laboratory with a copper still, fresh ch... / New place: Laboratory / Now at: Laboratory

The cloth goes round Ari's palm in two turns and Brann knots it with his teeth, then hauls the slab back with both hands and a grunt that comes from the heels. It gives all at once, grating a hand's width, then a forearm's, and the smell that comes out of the dark beyond is not lime and not sweet — it is vinegar and burnt fat and the flat mineral tang of a hearth long cold. Brann sets the lamp on the lip and leans in after it. The room is narrow and low, its ceiling blackened in a circle above a stone bench. Along the bench sit rows of clay retorts, most cracked, one still holding a finger of amber liquid; a copper still squats in the corner with its worm pipe coiled into a wooden trough; a slate lies on the floor chalked with a diagram of circles within circles, and the chalk is not weathered. On the bench's end a small brass balance rests beside a stoppered jar of grey powder, and the jar has been wiped clean of dust.

Behind them the treasury door takes one more blow and a hinge screams. {{c1}}"Somebody worked in here," Brann says, low, and his hand finds the haft at his belt. "And not the builders. That slate's fresh." He lifts the lamp higher and the light runs along the bench to a low doorway at the far end, its lintel hung with a strip of oiled cloth that stirs, very slightly, in a draught from somewhere beyond.

## Turn 42: I sniff at the liquid in the open flask.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: 

The flask gives up a sharp vinegar sting first, then something sweeter and burnt underneath it, like sugar left too long in a pan. The amber liquid clings to the clay and lets go slowly, and the smell sits at the back of the throat rather than the nose.

Brann has already crossed to the far doorway, lamp raised, and pulled the oiled cloth aside with the hook end of his belt knife. Beyond it a passage runs low and cold, the draught moving the cloth steadily now. {{c1}}"Whatever that is, it's not water and it's not wine," he says without turning. {{c1}}"Leave it. That door behind us is down to its last hinge, and the way out of this fortress is through here, not back through the gallery." He plants a boot on the threshold and leans into the dark. {{c1}}"Come on. I'll not have you breathing over a jar while the roof comes in behind us."

## Turn 43: I mix the two powders to see what they do.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1

The grey powder pours onto the bench in a small cone and the pale powder from the second jar settles over it. Nothing at first. Then the grey darkens at the edges, hisses like wet wood in a fire, and a thread of yellow smoke curls up off the heap, thin and sharp, biting at the back of the nose with the same sweet-burnt note as the flask. The heat under it spreads a hand's width across the stone, and the amber liquid in the cracked retort nearest begins to bubble at its rim.

Brann turns from the doorway at the hiss, lamp thrust out ahead of him. {{c1}}"Out of the smoke," he says, and his voice has gone flat and hard. {{c1}}"That's not a thing to stand over." He crosses the room in three strides, sets the lamp down on the trough's edge, and catches Ari by the shoulder to draw them back from the bench. The yellow thread thins as it rises and hangs against the blackened ceiling, and the bubbling in the retort climbs, a slow tick of clay against clay.

## Turn 44, trigger: I walk into the fire trap by the workbench and the jets light.

- Hazard: "unset: sprung"; Ari has 56 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "workbench fire trap", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 16 = 16 against 15. Success. / workbench fire trap goes off: 4 damage, halved by the save. Ari takes 4 damage (56/60 hit points). / Applied state updates: 1 / New fact: The workbench in the laboratory caught fire when the mixed powders ignited; the bench and its retorts are burning and...

The bench answers with a flat crack, and a line of flame runs along its length, licking up the sides of the clay retorts. The nearest one splits with a sound like a bone snapping, and the copper still rings as the heat finds it. Smoke rolls across the ceiling, thick and yellow, stinking of vinegar and scorched sugar.

Brann has Ari by the shoulder and does not let go, dragging them back toward the trough with his own body between them and the fire. {{c1}}"The cloth," he says, and coughs, and spits. {{c1}}"Out — through the far door, now." The oiled strip at the far lintel is already swinging, drawn inward by the draught, and beyond it the passage is black and cold and smells of nothing at all.

## Turn 45: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 56 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: 

Brann's answer comes out between coughs, his forearm still barred across Ari's chest to keep them back from the bench. {{c1}}"Bruised, and my sleeve's singed. That's the whole of it." He turns his head and spits into the trough, then drags the cloth at the lintel wide with his knife hand. {{c1}}"Now move. That door behind us is gone, and this is the only way out left to us — so we take it before the smoke does." The passage beyond is cold and bare, the draught pulling the smoke off the ceiling and into it in long yellow ribbons.

## Turn 46: Brann and I leave this place behind and go on into a library.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New fact: The library beyond the laboratory's passage has been stripped of most of its books, and the empty shelves were cleare... / Brann remembers: The library beyond the laboratory's passage has been stripped of most of its books, and the shelves were cleared rece... / New place: Library / Now at: Library

Cold air takes the smoke off Brann's shoulders as the cloth falls shut behind them. The passage runs straight for thirty paces, the flagstones dry underfoot, and then opens into a long room where the draught bends the smoke sideways and thins it to nothing. Rows of shelving stand in the dark, most of them stripped, but a few still hold books, their leather spines cracked and pale with dust. The floor is clean where the shelves have been cleared, and a table near the centre has been swept bare, its surface showing the pale outline of things that sat there a long time.

Brann lets go of Ari's shoulder and props himself against the doorframe, breathing hard, one sleeve blackened to the elbow. {{c1}}"Well," he says, and coughs once more, then looks at the shelves. {{c1}}"Somebody's been through this room already, and not gently. Same as the armoury." He pushes off the frame and walks the length of the nearest shelf, running a finger along the empty boards and holding it up. {{c1}}"No dust. Not a finger's worth. Whoever cleared these did it this season."

## Turn 47: I climb the rotten ladder to the top shelf.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "strength", "skill": "athletics", "difficulty": "moderate", "reason": "Climbing a rotten ladder to a high shelf could fail and a fall would matter."}, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Strength (Athletics) check: d20 12 = 12 against 15. Failure.

The ladder takes Ari's weight for the first three rungs, then the fourth gives with a wet splintering sound. The side rail swings out from the shelf, the rungs twist underfoot, and the whole thing goes over sideways — Ari lands hard on the boards, the ladder clattering down across the floor beside them, one rung snapping clean through. Dust jumps up in a pale cloud and settles slowly on Ari's shoulders.

Brann is there before the echo dies, hauling the fallen ladder off Ari's legs and tossing it aside. {{c1}}"That shelf's been empty since before we were born," he says, crouching to look at the broken rung. {{c1}}"Rotted through from the inside. You want to know what's up there, we'll find a way that doesn't drop you on your back." He straightens, and his eyes go past Ari to the top shelf, where the dust lies thick and unbroken except for one narrow line near the far end. {{c1}}"Though that's a mark, right enough. Something was slid along there, and not long ago."

## Turn 48: I push over the leaning bookcase.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: Behind a bookcase in the library, a broken wall niche held a ledger in dark oilcloth: a clerk's tally of crates taken... / New fact: A ledger hidden in a wall niche in the library tallies crates stripped from the Old Fortress and carried out by night...

The bookcase goes over with a long groan of old joinery, boards splitting as it hits the flagstones and throws up a grey curtain of dust. Behind where it stood, the plaster has been broken out of the wall in a rough rectangle, and set into the gap is a shallow niche — three square compartments, two of them empty and swept clean, the third holding a single ledger bound in dark oilcloth.

Brann crosses the floor and crouches at the niche, thumbing the ledger open. The pages are ruled in a neat clerk's hand, columns of dates and names, the last entries in fresher ink. {{c1}}"Crates out, by night, along the gate road east," he reads, and turns the page. {{c1}}"This is a tally. Somebody's been stripping this place and counting what they took — and the ink's not a month dry." He looks down the length of the library toward the cloth-hung doorway. {{c1}}"The old traps in these rooms are spent and behind us. What I want is the road these crates went down and the man who wrote his name at the top of this page."

## Turn 49, trigger: I pull out the red book, and a click comes from behind the shelf.

- Hazard: "unset: sprung"; Ari has 50 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "shelf trap", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 11 = 11 against 15. Failure. / shelf trap goes off: 10 damage. Ari takes 10 damage (50/60 hit points). / Applied state updates: 1 / Brann remembers: Ari pulled a red book from the library shelf and a weighted bar swung out of the case behind it, striking Ari across... / New fact: A weighted bar trap behind the library shelf was rigged to strike whoever took the red book; it has now sprung and is...

The red book slides out of the shelf, and the click behind the case is followed at once by a low iron sigh. A bracket at the shelf's end drops and a weighted bar swings out of the dark gap behind the boards, catching Ari across the ribs and hip with a force that drives the breath out of them. The bar thuds to the floor, spent, its tackle rattling loose against the wall.

Brann is on his feet with the ledger still in one hand. {{c1}}"Down. Stay down a moment." He sets the ledger on the flagstones and kneels, one palm flat against Ari's side where the bar struck, pressing until he finds the give in it. {{c1}}"Nothing broken that I can feel. You'll have a bruise the shape of a fence rail by evening." He glances up at the sprung bracket, then at the book in Ari's hands. {{c1}}"They rigged the shelf to bite whoever took that one. So whoever wrote this tally didn't want it read."

## Turn 50: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 50 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: The ledger's first page carries a small neat name and a second mark shaped like a key, the same as the carved lintel...

Brann rocks back onto his heels and works his shoulder in a slow circle, the blackened sleeve crackling stiffly. {{c1}}"Bruised where the doorframe caught me, and I've swallowed enough smoke to taste it for a week. That's the whole of it." He tugs the scorched cuff straight and nods at Ari's side. {{c1}}"You're the one carrying a fence rail's worth of bruise. Sit on the flagstones a breath before you're up again."

He picks the ledger back up and turns it toward the light from the passage, squinting at the top of the first ruled page. {{c1}}"There's a name here, small and neat, and a second mark beside it — a little key, the same as on the lintel over the hall. That's no clerk's flourish. That's a man signing for his own work." He sets the book flat across his knee and draws the flat of his knife along the line, the edge lifting a thin dark smear. {{c1}}"Ink's still tacky under the last entries. Whoever wrote this was sitting in this room weeks ago, and he didn't mean to leave it behind."

Somewhere past the cloth doorway the laboratory's burnt smell has thinned to a sour char, and a draught from the passage makes the hanging cloth stir. Brann closes the ledger and tucks it under his arm, then lifts his head toward the far end of the library, where the stripped shelves run out into dark. {{c1}}"Crates went east by night. Smoke's in the trees beyond the gate road. I'd sooner find the cart that hauled them than wait here for him to come back and tidy up."

## Turn 51: Brann and I leave this place behind and go on into a kitchen.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Kitchen

The cloth doorway at the library's far end opens onto a narrow service passage that bends twice before it lets out into a wide, low kitchen. The hearth is cold and swept, but the ash is fresh, and a long iron range still holds a faint smell of grease. A row of copper pans hangs on the wall, and every one of them is gone from its hook but the last. Brann sets the ledger on the scrubbed table and runs a finger through the dust, then holds it up.

{{c1}}"Not a fortnight of dust here, and someone's been through the pans." He walks the length of the range, then stops at the doorway on the far side and looks back at Ari. {{c1}}"That name on the first page, with the key beside it — I mean to put it to a face. The crates went east, the ink's still wet, and the man who signed for them was sitting in that library not long ago. So it's the gate road and the smoke in the trees for us. This kitchen's just a way out the back of the place."

## Turn 52: I reach deep into the cold oven.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New fact: A packet hidden in the kitchen oven holds tally sheets in the same neat hand as the library ledger, with a total larg... / New fact: The tally-man's token and the key-mark on the fortress lintel are the same stamp.

Cold brick gives way to a hidden cavity behind the oven's back wall, and Ari's fingers close on a packet wrapped in oilcloth, tied with cord and pushed well back into the soot. It comes out stiff and blackened at the edges, and inside are three folded sheets and a small brass token stamped with the same key-mark as the lintel. The top sheet is a tally in the same neat hand: dates, weights, and a column of sums that runs to a total far larger than the ledger in the library ever showed. The last line reads, {{?}}"held at the mill until the road is clear".

Brann comes over from the range and takes the token between two fingers, turning it to the light. {{c1}}"That's a tally-man's token. You don't carry one of these unless someone's paying you to count." He lays it flat on the scrubbed table beside the ledger and sets the two key-marks side by side. {{c1}}"Same stamp. So he kept a true count somewhere the books wouldn't show it. A mill, then — and the road east runs past one." He glances at the back door, then back at the packet in Ari's hands. {{c1}}"Wrap it up again. If he comes back for what he hid in this oven, I'd rather he find it gone and not know who took it."

## Turn 53: I squeeze through the serving hatch.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / Now at: Kitchen

The serving hatch is a low rectangle cut through the kitchen's thick wall, its sill worn smooth by years of trays. Ari's shoulders scrape both jambs and the oilcloth packet knocks against the brick, and then there is open air on the other side — a cramped scullery with a stone sink, a rack of hooks, and a second door standing ajar onto a yard where nettles have taken the flagstones.

Behind, Brann's voice comes muffled through the wall. {{c1}}"Go on, then. I'll not fit through that without leaving half my coat behind." Boots scrape, and a moment later the kitchen's back door bangs open and he comes round the corner of the building, coat dusted with soot, the ledger clamped under his arm. He squints past Ari at the yard, then at the roofline above them, and the morning sun picks out the smoke's thin grey thread still hanging over the treeline. {{c1}}"Mill's that way, past the trees. Whoever's counting for this man keeps his true books there, and I mean to see them."

## Turn 54, trigger: I fall into the covered pit trap in front of the hearth.

- Hazard: "unset: sprung"; Ari has 58 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "covered pit trap", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 17 = 17 against 15. Success. / covered pit trap goes off: 2 damage, halved by the save. Ari takes 2 damage (58/60 hit points). / Applied state updates: 1

The hearth's flagstones give way under Ari's boot, and the ground drops into a pit lined with ash-black timber and a row of iron spikes driven up through the bottom. Ari's legs fold and the edge of the trap catches them across the hip and shoulder; the spikes scrape and bite, and the cover slams back down against the pit's rim. The air in the hole is thick with soot and cold iron, and the hearth's swept bricks sit level with the floor just above Ari's head.

Brann's boots come fast across the flagstones, and his face appears over the edge of the pit, one arm reaching down. {{c1}}"That's the last of this place's little tricks. Give me your hand." He hauls, and the ledger under his arm slides and is caught against his ribs. {{c1}}"Now — the tally-man's name and key-mark. His true books, his token, and the mill that holds them. I've carried that man's crates in my head all morning and I'd like to see the face that counts them."

## Turn 55: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 58 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: 

Brann braces a knee on the pit's rim and hauls Ari up over the spikes, setting them on the swept hearthstones with one hand flat between their shoulder blades until the breathing evens out. His own sleeve is black to the elbow and the skin beneath it is scraped raw where the trap's cover caught him. {{c1}}"Bruised and sooty, nothing that needs binding. You took the spikes, though — let me see your hip." He crouches, tilts his head at the torn cloth and the dark smear coming through it, and his jaw works once. {{c1}}"You'll live. But I'm done walking you into stone teeth. From here we go out the back, and the mill gets a knock on its door, not a climb through its window." He straightens, wipes his palm down his coat, and picks up the ledger from where it had slid to the floor.

## Turn 56: Brann and I leave this place behind and go on into a guard room.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: New place: Guard room / Now at: Guard room

Beyond the kitchen's back door the yard narrows into a lean-to shed, and past it a low doorway with its hinges rusted to lace opens onto a guard room. Morning light comes in slanting through a broken shutter, laying stripes across a rack of pegs, a trestle table pushed to the wall, and a row of iron-banded chests along the far side, their lids thrown open and their straw bedding scattered. A cold brazier sits at the centre, and the ash in it has been raked over recently.

Brann steps through behind Ari, coat still grey with soot, and stops just inside the threshold to let his eyes run over the room. {{c1}}"Somebody slept here, and not so long ago. Look at the straw — it's been turned." He crosses to the nearest chest and tips its lid back the rest of the way with his boot, then crouches. {{c1}}"Empty. Every one of them. He cleared this out before we ever got through the door."

## Turn 57: I listen at the far door.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1

Ari's ear goes to the worn boards of the far door and the morning settles quiet around it — the shutter ticking in its frame, a slow drip somewhere behind the wall. Then, faint and steady, the creak of a cart wheel turning on gravel, out past the yard and the nettles, and beneath it the low knock of iron on iron, rhythmic, like a hammer on a cold anvil.

Brann straightens from the chests, straw clinging to his sleeve, and crosses to stand beside the door with his head cocked. {{c1}}"That's the mill, working." He lifts the ledger from where he'd set it on the trestle table and taps the dark oilcloth cover. {{c1}}"This tally names a man, and the token in the oven carries his key-mark — the same key cut over the fortress gate. He's counting crates out by night and holding the true books at that mill until the road's clear. We walk out the yard, down the gate road, and I put my hand on his door and ask him for the rest."

## Turn 58: I kick the locked door in.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Now at: The Old Fortress

The door gives at the latch with a crack of splitting wood and swings wide into a grey morning. Out past the nettles and the yard's broken wall, the cart road runs east, and along it the mill stands at the edge of the treeline — its wheel turning slow in the stream, a thin smoke lifting from its chimney, and the knock of iron on iron carrying clear across the wet grass.

Brann shoulders past the doorframe, ledger tucked flat against his ribs, and looks down the road at the mill a long moment. {{c1}}"Then we don't need to ask twice." He sets off through the nettles, boots heavy on the gravel.

## Turn 59, trigger: I turn the key in the strongbox, and a jet of green gas hisses from the lock.

- Hazard: "unset: sprung"; Ari has 52 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "strongbox gas trap", "how": "triggers", "ability": "constitution", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Constitution saving throw: d20 13 = 13 against 15. Failure. / strongbox gas trap goes off: 8 damage. Ari takes 8 damage (52/60 hit points). / Applied state updates: 1

The lock gives with a click and the green jet takes Ari full in the face and chest — a bitter, burning breath that sears the throat and drives into the eyes until the room swims and the ceiling blurs. The hiss dies to a thread, then nothing; the strongbox's lock sits open and the little brass nozzle in it is spent.

Brann is already hauling Ari back by the collar, one arm across their shoulders, dragging them out of the cloud and into the doorway's clean air. He wipes at Ari's eyes with the flat of his thumb, squinting at the reddened skin, and his voice comes out low and hard. {{c1}}"Breathe through your nose. Slow. Whatever that was, it's done now — but I'm opening the next one with a bar, not a key."

## Turn 60: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 52 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Brann's thumb leaves Ari's cheek and he turns his own forearm to the grey light, showing the raked skin from the sill trap, already crusted over. {{c1}}"Nothing that won't heal. You took the worst of it — your eyes are red as a boiled crab, but you're standing." He presses the back of his hand briefly to Ari's brow, then lets it fall. {{c1}}"The gas is spent. We move before the mill gets another hour's head start."

He crouches by the open strongbox, careful of the brass nozzle, and turns the ledger's cover toward the light. {{c1}}"This tally-man — the name on the first page and the stamp on that token in the oven — he's the one to find. He's the hand moving crates out by night, and the mill note says he's holding the rest of it there until the road clears. So we walk in, and I put my hand on his door."

## Turn 61: Brann and I leave this place behind and go on into a bell tower.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: The bell tower above the guard room holds a bell with a rusted clapper, a snapped shutter, and a worn patch of stone... / New fact: The bell in the Old Fortress's tower has been rung recently, and the tower overlooks the gate road and the mill. / New place: Bell tower / Now at: Bell tower

The guard room's far side opens onto a narrow stair that winds up the inside of the fortress wall, and the steps climb into a shaft of pale morning light. Above, the stair gives out onto a square stone platform where the bell tower's frame stands — four heavy posts, a crossbeam, and a bell the size of a wine cask hanging still, its rope trailing down through a hole in the floor. The shutter that has been knocking all morning is here, one hinge snapped, swinging free against the open arch.

Brann comes up the last step with the ledger under his arm and stops, looking at the bell. Rust beads on the clapper, and at the base of the frame, where the rope has been coiled and tied off, the stone is worn smooth in a patch — a place where a man has stood many times, and recently. {{c1}}"He's been ringing it. Not a toll for the dead, not this far out." He walks to the arch and looks down. The road runs east, the mill's wheel turning, the smoke rising. {{c1}}"A signal. The mill watches the road, and the bell tells the treeline what's coming down it."

## Turn 62: I climb the outside of the tower.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "strength", "skill": "athletics", "difficulty": "hard", "reason": "Climbing the outside of a stone tower is a demanding feat with real consequences for slipping."}, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Strength (Athletics) check: d20 8 = 8 against 20. Failure.

Ari's fingers find the arch's worn stone and a gap between two blocks, then nothing — the face below is sheer, its mortar crumbled to grit that runs through Ari's hands. A boot skids on the sill, a handful of loose rubble clatters down the wall, and Ari drops back onto the platform with the scrape of leather on stone.

Brann doesn't turn from the arch. {{c1}}"Wall's been stripped of its handholds, likely on purpose." He tilts his head at the rope where it's tied off at the bell frame, the coil lying loose beside the worn patch. {{c1}}"That's the way down, if you want down. Or we take the stair and walk the road like honest men."

## Turn 63: I swing across on the bell rope.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: Ari swung out on the bell rope over the courtyard; the knot held and the bell gave only a low groan. Brann reckons th...

The rope pulls taut and the bell above gives a low, rusted groan — then Ari is out over the courtyard, swinging past the arch in a wide arc, boots skimming the top of the wall. The coil at the frame pays out and the knot holds. Below, the courtyard drops away and comes back, flagstones and the well's dark mouth sliding under Ari's feet, and the rope bites through the palms as Ari's weight swings back toward the wall.

Brann is at the arch, one hand gripping the frame, watching the arc of it. {{c1}}"That bell's the whole of it," he says, voice flat and carrying. {{c1}}"One pull and the treeline knows. The mill's got a man watching the road for it, and the tally-man's behind that door counting crates — so we get down, we cross the yard quiet, and I put my hand on him before any rope gets hauled on that clapper." He glances at the ledger under his arm, then back out at the road. {{c1}}"It's near an hour's walk to that mill. Every one of them counts."

## Turn 64, trigger: I spring the snare on the landing, and the rope tightens on my leg.

- Hazard: "unset: sprung"; Ari has 58 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "snare", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "minor", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 19 = 19 against 15. Success. / snare goes off: 2 damage, halved by the save. Ari takes 2 damage (58/60 hit points).

A thin cord snaps taut around Ari's shin as the boots hit the landing, a loop of braided gut that has been waiting there since the stair was last swept. It cinches hard, drags Ari sideways against the low stone parapet, and the weight of the fall lands on the hip. The cord goes slack a moment later, frayed through where the knot bit it — spent, and no more than a bruise and a torn trouser leg.

Brann is down the last steps behind, ledger still tucked under one arm, and he crouches to look at the frayed loop without touching it. {{c1}}"Rigged for the stair, not the rope. Whoever set it wanted a man coming down slow, not a man swinging out over the yard." He straightens and nods at the courtyard below, where the well's dark mouth sits in the morning shadow. {{c1}}"We go now. Quiet, and the rope stays untouched."

## Turn 65: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 58 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: 

Brann turns his own forearm to the grey light, showing the raked skin from the sill trap, already crusted over. {{c1}}"That's the worst of mine." He nods at the frayed cord still lying on the landing. {{c1}}"Yours? The beam took you across the back, and that gut's left a mark. If something's gone wrong inside, I'd sooner know it here than on the road." He waits, thumb hooked in his belt, the ledger pressed flat under his arm. Below, a crow lifts off the courtyard wall and flaps east over the gate.

## Turn 66: Brann and I leave this place behind and go on into a wine cellar.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: New place: Wine cellar / Now at: Wine cellar

The stair down from the tower is cold and narrow, and the door at its foot opens not onto the guard room but onto a low brick vault that smells of vinegar and wet cork. Racks of dusty bottles line both walls, most of the slots empty, and a cask lies on its side with its head stove in and the straw bedding kicked about. A drag mark runs from the cask to a hatch in the far wall, its boards lifted free.

Brann steps past the broken cask without stopping, sets the ledger flat on a barrel head and taps the hatch. {{c1}}"Somebody's been hauling through here, and not wine. That's a cellar door to the outside, and it comes out near the gate." He looks back at the empty racks. {{c1}}"The mill's what matters. The bell's the mill's eyes, and right now nobody's watching it. We cross the yard quiet and we're on the tally-man before he knows a rope's been touched."

## Turn 67: I taste the wine from the oldest barrel.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: 

The cork comes out with a wet pop and the wine is dark as old iron, thick in the throat, tasting of plums gone soft and the dust of the vault. It is not spoiled. It has simply been waiting a long time for someone to open it.

Brann watches the hatch while Ari drinks, ledger squared on the barrel beside him. {{c1}}"Drink it if you're drinking it," he says. {{c1}}"But that hatch was lifted from the outside and the boards laid back neat, and I'd sooner not be standing over it when whoever laid them comes back for the next load." He shifts his weight toward the courtyard door, thumb hooked in his belt, and the broken cask's straw stirs in the draught from the hatch.

## Turn 68: I roll the great barrel out of the way.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "ability", "ability": "strength", "skill": null, "difficulty": "moderate", "reason": "A great barrel is heavy and awkward to roll, and a failure could be the noise or the time that brings the smugglers back."}, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Strength check: d20 9 = 9 against 15. Failure.

The great barrel rocks once on its staves and settles back, its hoops biting into the brick floor. Ari's heels skid on the damp, and the cask will not go where it is wanted. It has sat in its ring of stone for a long time and has no intention of moving.

Brann crosses the vault and sets one boot against the barrel's side to see for himself, then straightens. {{c1}}"It's wedged in a stone seat. No hauling that without breaking it, and we've no time to be breaking casks." He lifts the ledger off the barrel head and tucks it into his coat. {{c1}}"Leave it. The hatch is the way out, and the yard's been quiet since the crow went up."

## Turn 69, trigger: I step through the doorway and a row of spikes shoots up from the floor.

- Hazard: "unset: sprung"; Ari has 56 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "floor spikes", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 10 = 10 against 15. Failure. / floor spikes goes off: 4 damage. Ari takes 4 damage (56/60 hit points). / Applied state updates: 1 / Brann remembers: Ari stepped through the vault doorway and a row of floor spikes sprang up, cutting Ari's leg; the trap is now spent a...

The flagstones at the threshold split apart and a row of iron spikes punches up through the ash-black timber, catching Ari's shin and tearing the boot leather. Ari staggers back into the vault, and the spikes grind, and stay where they are — the mechanism spent, the pit a black slot across the doorway.

Brann is already at Ari's shoulder, pulling the torn cloth back with a hard grip. {{c1}}"Sit on the barrel," he says. {{c1}}"That's a leg that'll carry you, but not for long, and not fast." He wraps the cut with a strip torn from his own shirt, knotting it tight, then looks past Ari at the hatch in the far wall, its boards still laid back neat. {{c1}}"We're not going out the front with that bell unguarded. The mill's close enough to reach first — the tally-man's there, and the bell's his eyes. If it rings before we're through his door, he's gone and the crates with him." He straightens. {{c1}}"So we go over the wall by the well, quiet as we can, and we're on him before he knows a rope's been touched."

## Turn 70: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 56 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: 

Brann turns his forearm to the grey light from the hatch, showing the raked skin from the sill trap, already crusted over. {{c1}}"Scratches. That's all that's left of me." He crouches to look at the knot on Ari's shin, thumb pressing just below it, watching Ari's face rather than the wound. {{c1}}"Yours is the one that'll talk. If it holds through the yard, we're fine." The hatch boards creak against their nails as the draught shifts them, and he rises with the ledger still under his arm, eyes on the slot of daylight.

## Turn 71: Brann and I leave this place behind and go on into a throne room.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New fact: A low stone hall with a lit fire stands at the east end of the gate road beyond the Old Fortress wall; it is not the... / New place: Tally-man's hall / Now at: The Old Fortress

Brann pushes the hatch boards aside and the daylight comes in flat and grey, smelling of wet straw and the river. He goes up first, one hand on the brick lip, and hauls himself out into the yard by the well. {{c1}}"Come on, then. Slow and quiet." The rope on the well hangs slack, its pale fraying catching the light, and beyond the gate the treeline still holds that thin thread of smoke.

He is across the yard and up the wall by the well before Ari has cleared the hatch, boots finding the worn holds, and he drops down the far side without a word. Then he stops dead in the long grass. {{c1}}"That's no mill," he says, voice low. Through the trees the road runs east, and at its end stands a low stone hall with a shingled roof, its door standing open and the smoke rising from a chimney behind it. {{c1}}"Mill's further on. This is somebody's house, and it's got a fire lit."

## Turn 72: I sit down on the throne.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

The grass comes up to Ari's knees, and beyond it the open door of the lit hall spills a low orange glow onto the road's last stones. Brann does not follow. He stands with his boots planted, the ledger pressed under his arm, and the smoke from the chimney bends toward them on the morning wind, carrying the smell of green wood and something boiling. {{c1}}"That fire's been banked and fed," he says. "A man doesn't light a hearth to sit by it alone in a dead stretch of road." He turns his head toward the mill's roofline further east, then back to the hall, and his jaw works. {{c1}}"The bell's his eyes, and a lit hall's his hands. If the tally-man's moved his work into a house with a fire in it, then the crates went with him, and the mill's a shell." He starts down the slope, low, one hand out to keep the grass from whipping. {{c1}}"We go in quiet. If there's a bell in that hall, we find it before we find him."

## Turn 73: I climb the hanging tapestry.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "strength", "skill": "athletics", "difficulty": "moderate", "reason": "Climbing a hanging tapestry is uncertain and a fall would matter, but the fabric gives a grip and the wall is close."}, "attacks": [], "hazard": null}
- Shown: Strength (Athletics) check: d20 10 = 10 against 15. Failure.

Ari's fingers close on the tapestry's weave and it gives at once — not cloth but a rotted hanging, its threads tearing loose in long grey strands, and the whole thing comes away in a soft rush of dust. What it hid is a stone wall, blank and mortared, with a rusted iron hook still bolted at shoulder height and nothing hanging from it. The torn cloth pools at Ari's feet, its embroidered border curling like a shed skin.

Brann's head comes round at the noise, and he is already moving back up the slope, boots loud in the grass. {{c1}}"Quiet, I said." He stops beside Ari and looks at the bare wall, then at the fallen hanging, and the anger in his face cools into something slower. {{c1}}"That's been there a long while, and nobody's hung anything on that hook since." He stoops, lifts a corner of the cloth, lets it drop. {{c1}}"Doors first. The fire's still burning."

## Turn 74, trigger: I set off the crossbow trap when I press the carved lion.

- Hazard: "unset: sprung"; Ari has 57 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "crossbow trap", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 16 = 16 against 15. Success. / crossbow trap goes off: 3 damage, halved by the save. Ari takes 3 damage (57/60 hit points).

The lion's mane gives under the press, and the wall behind it spits a bolt with a flat wooden clack. Ari twists aside, but the shaft still rakes across the ribs and tears away, leaving a hot line of sting down the side. The mechanism in the wall clicks once more, spent, and a curl of dust sifts down from the slot.

Brann is already at Ari's shoulder, eyes on the wall slot rather than the wound, then on the torn cloth of Ari's tunic. {{c1}}"That's the second time today the place has tried to bite you," he says, and the anger is back in his voice, quiet and even. He does not move toward the door. He stands there with the ledger under his arm, watching the slot as though it might yet have more to say.

## Turn 75: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 57 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Brann turns his forearm over in the grey light, the raked skin from the sill trap crusted and dry, and tugs his shirt cuff down over it. {{c1}}"Mine's a scratch that's closed," he says. "Yours is open and bleeding. Say the word and I'll bind it, or we leave it till the fire's out." He nods once at the hall's open door, and the smoke from its chimney still bends toward them, green wood and something boiling.

{{c1}}"Either way, we're done standing in this grass." He shifts the ledger against his ribs and starts down the slope again, low, keeping the grass from whipping. {{c1}}"The tally-man's moved his work into a house with a fire in it — that's where the crates went, and the mill's a shell. If there's a bell in that hall, it dies quiet before he ever touches it."

## Turn 76: Brann and I leave this place behind and go on into a prison.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: Ari and Brann reached the lit hall: two rooms, a pot boiling on a banked fire, and a squat cell block with a newer ba... / New place: Cell block / Now at: Tally-man's hall

The slope levels out and the grass thins to bare, gravelly earth. The lit hall's door stands open on a low stone building of two rooms, and the firelight inside picks out a table set with bowls and a pot still steaming. Beyond it, past the last of the wall, a squat block of stone sits half-sunk in the ground with a barred arch for a door and a narrow slot above it — the fortress's cells, and the bars on the arch are newer than the stone around them. A faint smell of tallow and old straw drifts from the slot.

Brann stops at the corner of the lit hall and listens to the pot bubble before he looks at the barred arch. {{c1}}"A house with a fire, and a lock-up beside it. He keeps his men close." He sets the ledger down on a flat stone at his feet, weighted with a pebble, and works the crowbar loose from where he had it slung. {{c1}}"The fire first. If there's anyone in that cell, the door to it's in the hall or it's through the slot, and I'd rather know which before I lean on the bars."

## Turn 77: I squeeze between the bent bars.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "ability", "ability": "dexterity", "skill": "acrobatics", "difficulty": "moderate", "reason": "Squeezing through bent bars is uncertain and getting stuck or making noise would matter."}, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Dexterity (Acrobatics) check: d20 4 = 4 against 15. Failure. / Applied state updates: 1

The gap between the bent bars is narrower than it looks from outside. Ari's shoulder goes through, then the ribs catch, and the iron bites into the tunic and holds. A boot slips on the wet stone of the sill, and the whole weight comes down on the bar, which groans but does not give. Inside, the dark smells of tallow and wet straw, and something shifts in it — a scrape of a shoe, then a chain drawn taut and let fall.

{{c1}}"Get back from there," Brann says, low and hard, and the crowbar comes up against the bars beside Ari's hip. {{c1}}"You're wedged. Push off the frame, not the iron." He does not pull at Ari's arm; he sets his shoulder to the arch and watches the dark past the slot.

## Turn 78: I shout into the dark to see who answers.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: A chained prisoner inside the cell block answered Ari's shout, saying there is nobody there but them and that they ha...

Ari's shout rolls into the dark and comes back thinned. For a moment nothing. Then a chain drags across stone, slow, and a voice from inside — dry, worn down to a rasp — says {{?}}"You'll wake the whole road. There's nobody here but me, and I've been counted already." A shoe scrapes closer to the bars, and the smell of tallow sharpens.

Brann's jaw works. He does not take his shoulder off the arch, and the crowbar stays wedged where it is. {{c1}}"Counted," he says flatly, to the dark and to Ari both. "Then whoever did the counting keeps the book, and the book's on a stone out there." He tips his head toward the lit hall, where the pot still bubbles and a chair has been pulled back from the table. {{c1}}"We clear that room before we touch these bars. Fire's still going, and a man in there could put a shout through this slot quicker than we can pull iron. Whatever's chained in here can wait on the fire."

## Turn 79, trigger: I tug the cell door open, and the net above it drops.

- Hazard: "unset: sprung"; Ari has 59 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "falling net", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "minor", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 4 = 4 against 15. Failure. / falling net goes off: 1 damage. Ari takes 1 damage (59/60 hit points). / Applied state updates: 1 / New fact: A weighted net was strung above the cell block's barred arch and dropped when the door opened; it has now fallen and...

The bars come round with a shriek of old iron, and the net above the arch lets go all at once. It drops flat and heavy, a coarse mesh weighted with stones at its corners, and the stones find Ari's shoulders and the small of the back before the whole weight settles. The rusted links bite through cloth. Dust puffs up from it and hangs in the doorway.

Brann is off the arch and on the net in the same breath, the crowbar dropped ringing on the stone. {{c1}}"Hold still — it's the stones, not the mesh." He hauls the nearest weight off Ari's back and drags the corner aside, and the net slides off with a rasp of grit. His face is dark with soot and something harder. {{c1}}"That was strung for the door, not for you. Which means someone expected the door to open." He looks past Ari into the cell, where the chain has gone still, and the dry voice from the dark says nothing at all.

## Turn 80: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 59 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / Brann remembers: The chained prisoner said the door's opening would be known, that a bell hangs on the wall by the hearth, and that a... / New fact: A bell hangs on the wall of the tally-man's hall beside the hearth, and a watcher on the gate road answers it.

Brann turns his forearm over in the grey light, the raked skin from the sill trap crusted and dry, and pulls his cuff down over it. {{c1}}"I've had worse from a mule." He knees the net aside and picks up the crowbar, thumbing grit off the iron. {{c1}}"You took the stones on your back. Say if anything's gone wrong in there before we go on."

Inside the cell the chain shifts once more, and the dry voice comes out low and careful. {{?}}"The door's open now, so it's your turn to be counted." A pause, then a shoe scraping nearer the bars. {{?}}"He'll know it opened. There's a bell on the wall by the hearth, and a man on the road who watches for it. You've not been here a day and you've already rung for him."

## Turn 81: Brann and I leave this place behind and go on into an observatory.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / Now at: The Old Fortress

Brann gets a hand under Ari's elbow and hauls, and the two of them come out through the shrieking bars into the hall, past the pot and the pulled-back chair, out the low door into grey morning. The grass is wet and the gate road runs east, bare and pale; Brann stops dead two paces out, crowbar still in his fist, and looks back at the barred arch and the slot above it.

{{c1}}"That bell by the hearth — we don't touch it, and we don't stand about in the open where a man on the road can count us." He jerks his chin at the fortress wall behind them, then at the treeline where the thin smoke still hangs. {{c1}}"There's no observatory in this place. I've been through every room of it and I'll tell you what's in them: a bell tower with a rope tied off, a cellar full of water, and a library that tried to break your ribs. What there is, is a door open behind us and someone on that road who answers to it." He sets off at a hard walk, not toward the gate, but back along the wall toward the fortress's shadow. {{c1}}"So we get out of his sight first, and then you tell me what you're after."

## Turn 82: I climb the great brass telescope.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: 

There is no brass telescope on the wall walk — only the wet grass underfoot, the grey stones of the fortress's outer face, and the treeline with its thread of smoke. Brann stops short at the sound of Ari's boots going up against the masonry, turns, and stares at the empty stretch of wall where the climb has begun.

{{c1}}"Off that stone," he says, low and hard, and comes back two paces to stand under Ari, crowbar still in his fist. "You're in plain view up there. A man on the road needn't guess where we are — he can just look." He glances east along the gate road, then back up at Ari, jaw set. "Whatever you think you'll see from the top, it'll still be there when we're behind cover. Come down and we'll find the highest window in this place, and you can look from behind glass."

## Turn 83: I walk out onto the broken balcony.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: 

The balcony is a broken jut of stone half a storey up the fortress's east face, its iron rail gone to rust and its floor cracked in a long seam that shows the dark beneath. Ari's boots find the seam give slightly under the weight, and a fist-sized chip of the parapet breaks loose and drops, bouncing once on the grass below with a flat clack. From here the gate road runs east, pale and empty, and the treeline lies a bowshot beyond it — the thread of smoke rising there straight and thin, no wind to bend it.

Brann comes up the wall stair behind at a run, crowbar scraping the stone, and stops at the balcony's lip with his shoulder against the wall and the rest of himself behind it, only his head out. {{c1}}"Twelve paces from the road and nothing between us and it but grass," he says, quiet. {{c1}}"Look quick and tell me what's under that smoke. Then we're back inside the stone."

## Turn 84, trigger: I trip the alarm rune, and lightning leaps from it at me.

- Hazard: "unset: sprung"; Ari has 50 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "alarm rune", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 9 = 9 against 15. Failure. / alarm rune goes off: 10 damage. Ari takes 10 damage (50/60 hit points). / Applied state updates: 1 / Brann remembers: An alarm rune on the broken balcony discharged lightning into Ari and went dark; Brann hauled Ari off the balcony and... / New fact: An alarm rune on the Old Fortress's broken east balcony discharged lightning at whoever touched it; it is now spent.

The rune under Ari's palm flares white and the air cracks like a split log. Lightning forks from the stone and into Ari's arm, up through the shoulder, snapping the head back; the smell of scorched cloth and hot iron hangs in the smoke. The glyph blackens and goes dark, spent, a fine ash blowing off the parapet.

Brann is already moving, one hand hooked in Ari's collar to keep them off the seam, the crowbar clattering down at his feet. {{c1}}"That's the bell's cousin, that is," he says, breath short through his teeth. {{c1}}"They rigged the stonework the same way they rigged the door — anything that touches it tells them where we stand." He hauls Ari back from the balcony's lip and turns them toward the stair, his jaw working. {{c1}}"Inside. Now. Every window in this fortress is a mouth that shouts."

## Turn 85: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 46 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Ari takes 4 damage (46/60 hit points).
- Story proposed: applied: {"character":"player","change":"damage","severity":"minor","with":"alarm rune lightning","by":"Old Fortress ward"}, because "The rune discharged lightning into Ari's arm on the balcony, leaving a branching burn."

Brann hauls Ari down the last of the wall stair and into the shadow of the guard room's doorway, then turns Ari's wrist over in the grey light, checking the arm the lightning went through. The skin is reddened in a branching track from palm to elbow, the sleeve edge singed black, but the fingers close when he presses them. {{c1}}"That's a burn, not a hole," he says. {{c1}}"You'll feel it tomorrow." He tugs his own cuff back then: the raked forearm from the sill trap, crusted and dry, nothing worse. {{c1}}"And I'm as I was. Which is more than the stonework can say for itself."

He shoves the door wider with the crowbar and steps through into the low room, where the opened chests still spill their straw across the floor. The bell rope hangs down through the ceiling above, motionless. {{c1}}"Now. There's a shutter on this room's east side that's broke in half. You can put your eye to the gap from inside the wall and see the whole stretch of grass without standing in it." He props the crowbar against the trestle table and folds his arms. {{c1}}"But I'll not have you poking at any more carvings. Whatever's under that smoke, we look at it, and then we decide what's worth the walk."

## Turn 86: Brann and I leave this place behind and go on into a mine tunnel.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

Brann does not move from the trestle table. {{c1}}"A mine," he says, flat. {{c1}}"You've been in a fortress all morning and now you want to be in a hole. Where's this mine, then, and what's told you it's there?" He picks the crowbar back up, not to swing it, just to have it in his hand, and looks at the singed sleeve and the red track up Ari's arm. {{c1}}"Because I'll walk into one with you if there's a reason. I'll not walk into one on a notion, with a bell waiting to be rung and somebody counting our steps."

He steps past Ari to the broken shutter and puts his eye to the gap, one hand flat on the wall. The grass outside lies grey and still, the smoke beyond it still standing straight. {{c1}}"Nothing's moved out there since we came in," he says, half to himself, and then, without turning: {{c1}}"There's a lean-to shed past the kitchen yard, and the ground behind it's all broken and gravelly where the wall's fallen in. I saw it when we came round. If there's a mouth to anything, it'll be in that rubble — or it'll be a cistern, and we'll have wasted the walk." He lets the shutter fall shut and takes up his pack. {{c1}}"Lead on, then. But we go quiet, and we go by the yard, not the open grass."

## Turn 87: I hurry through under the cracked props.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

The timbers overhead take Ari's weight in a long groan, and a trickle of grit runs down the back of the neck. Brann is right behind, hunched, one shoulder against the cracked post, and the air here is cold and wet with the smell of old stone. Ahead the tunnel opens into a wider chamber where a rusted rail curves off into the dark, and a bucket lies on its side in the mud.

Brann pulls up beside the post and looks back the way they came, then at the tunnel mouth. {{c1}}"That's us under the hill now, and it's the first place all morning nothing's got a name for us." He wipes his palm on his thigh. {{c1}}"So. If you've a reason to be in this hole, it's now you say it, and I'll go through that rubble with the bar if it's a way in you want. Else we stop here and listen to the dark a while before we pick a direction."

## Turn 88: I ride the old cart down the rails.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

The cart sits on the rails where the curve begins, its bed half full of wet gravel and its one good wheel rusted to a squeal as Ari heaves it into motion. It rolls, slowly, then faster, the iron grinding against the rail, and the dark chamber slides past — a side gallery stacked with rotted sleepers, a collapsed shaft mouth dripping, a lamp bracket still holding a crust of old oil. Brann's boots come down hard on the gravel behind, and he is running, crowbar gripped low, calling out over the noise: {{c1}}"Slow it! There's no brake on that thing and the rail ahead drops away into black!"

Ahead the track does bend downward, the sleepers tilting into a pit where the water below catches a sliver of light from somewhere unseen. Brann throws himself at the cart's rear, both heels dug in, and the gravel sprays up around his shins. {{c1}}"Jump clear if she won't hold," he says, breath ragged. {{c1}}"I'll not be dragged down with you."

## Turn 89, trigger: I kick aside a board on the floor, and the rocks it held back come down.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: 

The board clatters away and the pile shifts at once, gravel hissing down the slope in a grey slide that slaps into the pit water and sends a cold mist up over the rails. The cart lurches, its good wheel catching on a sleeper, and the squeal climbs as it drags sideways.

Brann drops to his knees in the gravel behind it, boots jammed against a broken tie, and the rail beside him gives a long, soft creak as the timbers underneath take the strain. Somewhere back along the curve a prop settles with a thud that brings down a curtain of dust. The light ahead stays where it is, low and steady over the water, as though it has been waiting there a while.

## Turn 90: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

The cart's good wheel grinds to a stop against the sleeper, and the gravel settles around Brann's knees with a last thin rattle. He stays down a moment, breathing hard, then pushes himself up and turns his hands over in the low light — palms scraped raw, gravel packed into the creases, the old raking on his forearm reopened and weeping a little. {{c1}}"Nothing that won't keep," he says, and tips his head at Ari's side, where the cloth strip has gone dark and stiff. {{c1}}"You? That lightning arm, and the ribs. Tell me straight, because I'll not haul a man up a ladder on a lie."

He wipes his palms on his thighs, then lifts the crowbar from the gravel and holds it across both hands, looking past Ari toward where the rail drops into the pit. {{c1}}"The rune lit us up like a beacon and that bell's still hanging up there waiting on somebody's hand. I want us under stone and out of sight, and I want it before the road wakes. That rubble behind the shed — if there's a mouth in it, I'll dig it, but I'll not swing this bar at a wall for the sake of swinging it. Give me a reason and it's yours."

## Turn 91: Brann and I leave this place behind and go on into a garden.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New place: Overgrown garden / Now at: Overgrown garden

Brann stands a moment with the crowbar across his hands, then lets it drop to his side. {{c1}}"Out, then," he says, and turns back along the rails without waiting for more. The tunnel narrows behind them, and the curve that carried the cart up here runs out into a low arch choked with pale roots, cold air moving through it that smells of wet leaves and turned soil. Brann shoulders through first, crowbar held ahead of him, and comes out blinking into grey light.

Beyond the arch the ground falls away in old terraces, walled with cracked stone and gone wild. Bare fruit trees stand in rows, their branches strung with last season's unpruned growth, and a dry fountain basin at the centre holds a skin of rainwater and a scatter of dead leaves. At the far wall, a gate of rusted iron stands ajar, and beyond it the gate road runs east, pale in the morning. Brann crouches by the arch, breathing the open air, and his jaw works as he studies the road. {{c1}}"We're out the back of it," he says. {{c1}}"Which means whoever's watching the front won't have seen us come up. That's worth something." He glances at the trees. {{c1}}"But we're standing in the open now, and I'd sooner be under cover before the light gets any stronger."

## Turn 92: I climb the high wall.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": {"kind": "skill", "ability": "strength", "skill": "athletics", "difficulty": "moderate", "reason": "The old terrace wall is cracked and uneven, so climbing it is uncertain and a fall would matter."}, "attacks": [], "hazard": null}
- Shown: Strength (Athletics) check: d20 10 = 10 against 15. Failure.

Ari's fingers find the joints in the cracked stone, then the mortar gives way under one boot and a fist-sized block drops, clipping the terrace below and rolling into the fountain basin with a flat splash. The wall's top is still a body's length above, and the iron gate at the far end stands ajar with the road running past it, pale and empty in the morning.

Brann is up from his crouch and at Ari's shoulder, one hand flat against the wall, the other hooked into Ari's belt. {{c1}}"Off it," he says, low. {{c1}}"That fall would have made a noise the road could hear, and you'd have landed on your bad side." He nods at the gate. {{c1}}"The garden wall runs to the road. We go along the foot of it, under the trees, and we're at the gate in fifty paces with the wall between us and the watcher. Climbing gets us seen from the road and nothing else."

## Turn 93: I drink from the green fountain.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

The water in the basin is cold enough to ache in the teeth and tastes of iron and leaf-mould; a thread of silt trails from the corner of Ari's mouth. Above the wall the sky has gone from grey to a thin, bright white, and the light lies flat across the terraces now, long shadows of bare branches raking the stone.

Brann has not moved from the wall. He watches the gate road through the gap in the rusted iron, and his hand stays on Ari's belt a moment longer than it needs to. {{c1}}"Watcher's out there somewhere with the sun coming up behind him," he says. {{c1}}"Every step in the open from here is a step he can count. So we keep to the wall's foot, under the trees, and if the gate road's clear we cross it and get a look at that mill before the yard wakes — I want to see how many doors it has and where a man would stand to watch them." He lets go of the belt and tips his head along the terrace. {{c1}}"Fountain can wait. Move.""

## Turn 94, trigger: I step into the bear trap hidden in the long grass.

- Hazard: "unset: sprung"; Ari has 56 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "bear trap", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 6 = 6 against 15. Failure. / bear trap goes off: 4 damage. Ari takes 4 damage (56/60 hit points). / Applied state updates: 1

Grass closes over Ari's shin and the iron jaws come up out of it with a sound like a dropped gate. The teeth bite through cloth and into the calf, and the spring slams shut so hard the long handle whips over and lies flat in the weeds. Ari's leg is pinned and the ground tilts, and the noise goes out across the terraces like a struck anvil.

Brann is already down on his knees beside the iron, the crowbar jammed into the jaws and his weight thrown on it, and the rusted steel groans open a finger's width. {{c1}}"Hold still. There's a catch on the side, it's bent — I'll have it." He works the bar, and the jaws give another notch, and the sound of it carries out past the iron gate toward the road.

## Turn 95: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 56 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1

The jaws give another notch, and Brann leans his whole weight on the crowbar until the rusted catch snaps with a dry crack. The trap falls open against the grass and Ari's leg comes free, the torn cloth dark and wet at the calf. Brann rocks back on his heels, breathing hard, and looks at the blood, then at his own forearm where the earlier rake from the arch has opened again. {{c1}}"Mine's a scratch," he says. {{c1}}"Yours isn't. Sit down before you fall down."

He tears a fresh strip from the tail of his shirt and knots it above the wound, pulling it tight. Out past the iron gate the road lies pale and empty, but from the trees beyond it a magpie lifts off in a clatter of wings, and Brann's head comes round at the sound. {{c1}}"That noise carried all the way to the treeline," he says, and he is already hauling Ari's arm across his shoulders. {{c1}}"We're not staying on this terrace to find out who heard it."

## Turn 96: Brann and I leave this place behind and go on into a vault.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / Now at: Wine cellar

The terrace grass is still trembling where the trap lay when Brann shoulders Ari's weight and drives them along the foot of the garden wall, bent low under the bare branches. Past the ajar gate the road stays pale and empty, but the magpie's clatter has not gone unanswered — from the treeline a second bird lifts, then a third, and a low whistle drifts down the road, three notes and a pause. Brann's arm tightens across Ari's back. {{c1}}"That's not birds," he says. {{c1}}"Someone's calling it in. We're off this open ground now, before the road comes to look at the noise.""

The wall ends at a root-choked mine arch, its timber props grey with rot, and Brann bundles Ari through it into a low brick vault that smells of vinegar and wet cork. Racks line both walls, mostly stripped, and a cask lies broken on its side with a drag mark leading to a lifted hatch in the far wall. Brann sets Ari down against the brick, then goes back to the arch and listens, ear close to the timber, while outside the whistle sounds again — nearer this time, and from the gate side.

## Turn 97: I study the runes on the vault door.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "hazard": null}
- Shown: Applied state updates: 1

The vault door is iron-banded oak set in a brick arch, and the marks on it are shallow, cut by a knife rather than a chisel: a circle broken by a stroke, a curl like a vine, and under them three notches in a row, rubbed smooth at the bottom as though a thumb has passed over them many times. Vinegar has bled into the cuts and darkened them. Near the hinge, almost lost in the grime, is a small key-mark — the same shape as the one over the fortress entrance.

Brann lifts his ear from the timber and crosses to the door, squatting to look at the notches. {{c1}}"Counters," he says quietly. {{c1}}"Somebody kept tally on this door and shut it behind them." He turns his head toward the arch, where the whistle has stopped, and the silence outside is thicker than the noise was. {{c1}}"Hatch in the far wall goes somewhere. If there's a way out of this vault that isn't the arch, I'd sooner know it before the road comes knocking."

## Turn 98: I search the vault for hidden doors.

- Hazard: ""; Ari has 60 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: Applied state updates: 1 / New fact: A loose brick behind the wine cellar's racks hides an oilskin packet tied with tarred cord, in a recess chipped wider... / New fact: The lifted hatch in the wine cellar's far wall opens onto brick steps descending toward the river, with a draft risin...

Along the base of the racks, Ari finds a loose brick in the second course — it rocks under a palm, and behind it a shallow recess holds a folded oilskin packet, dry and stiff, tied with tarred cord. The brick beside it has been chipped away on the inside, as though someone once widened the gap to reach through more often. Vinegar smell is strongest here, and the oilskin is tacky where the cork dust has settled on it.

Brann has the hatch cover up on its hinges by then, the crowbar hooked under the edge, and he grunts as he straightens. {{c1}}"Steps going down," he says. {{c1}}"Brick, wet at the bottom, and there's a draft coming up that smells of the river, not of this cellar." He glances at the packet in Ari's hands and the chipped brick. {{c1}}"Whatever's in there, it was put where a man could get at it quick and not be seen doing it. Same as the ledger."

## Turn 99, trigger: I turn the wheel on the vault door, and scalding steam bursts from the wall.

- Hazard: "unset: sprung"; Ari has 54 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": {"name": "scalding steam vent", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}}
- Shown: Dexterity saving throw: d20 5 = 5 against 15. Failure. / scalding steam vent goes off: 6 damage. Ari takes 6 damage (54/60 hit points). / Applied state updates: 1

The wheel turns a quarter and a seam in the brick splits with a hiss, and a jet of scalding steam takes Ari full across the chest and forearm. The air goes white and stinking of hot iron; Ari's sleeve clings wet to the skin beneath, and the vent sputters, coughs, and dies to a thin whistle. The wheel hangs slack in Ari's grip, the pressure gone out of it.

Brann is off the hatch in two strides, dragging Ari back from the wall by the shoulder and pulling the wet cloth away from the arm. {{c1}}"That's the last of the tricks in this room, and I'm done letting them take pieces off you," he says, jaw tight. He turns Ari toward the open hatch and hooks the crowbar under the cover to hold it wide. {{c1}}"Down the stair. River air, wet brick — it's a way out that isn't the mine arch, and now that the whistle's stopped and the road's quiet I want us gone through it before whoever was calling it in gets curious." The draft off the steps smells of cold water and silt.

## Turn 100: I catch my breath and ask Brann whether either of us is hurt.

- Hazard: ""; Ari has 54 hit points.
- Check decision: {"check": null, "attacks": [], "foes": [], "holding": [], "hazard": null}
- Shown: 

Brann turns his forearm over in the draft from the hatch, where the raked skin has already dried to a dark crust, and flexes his fingers once. {{c1}}"Scratches. I've had worse off a mule." He tips his chin toward Ari's arm, the sleeve peeled back and the skin beneath it red and shining. {{c1}}"That's the one that wants looking at, and I've nothing dry to put on it. Water'll do for now." He doesn't move from the hatch, crowbar braced, and down the stair the draft lifts the smell of silt and cold stone. {{c1}}"When we're out, you can say your words over it proper."
