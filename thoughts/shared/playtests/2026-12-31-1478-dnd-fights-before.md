# D&D 5e fight playtest (#1109): deepseek/deepseek-v4.1-flash-1214

Each scenario is its own campaign, through DirectTurnProvider. Cost reported: $0.0185.

## one (run 1): A fight with one foe

### Turn 1: On the forest road a lone bandit steps out with a drawn scimitar and demands our purses. I swing my mace at him.

- Requests: 2
- Engine: attacks rolled 3; foes up 0; fight ended "no foe left"; mechanics applied 0, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Brann attacks bandit with Longsword: 16 + 5 = 21 against armor class 12, a hit for 6 slashing damage, Savage Attacker. bandit takes 6 damage (5/11 hit points). / bandit attacks Brann with Light Crossbow: 11 + 3 = 14 against armor class 16, a miss. / Ari attacks bandit with Mace: 14 + 5 = 19 against armor class 12, a hit for 8 bludgeoning damage, Savage Attacker. bandit takes 8 damage and dies. / Ari gains 3 SP (12 GP, 3 SP). / A fight begins: bandit. / The fight is over.
- Fight: Fight. bandit: dead. Morale: bandit 13 + 0 = 13 against 10, stays. Over: no foe left.
- Status: 

Model (decision):

```text
{"check": null, "attacks": [{"attacker": "Ari", "target": "bandit", "with": "Mace"}], "foes": [{"name": "bandit", "like": "bandit", "count": 1}], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": []}
```

Model (story):

```text
{"narration": "The mace catches the bandit across the shoulder with a wet crack of bone and leather, driving him back a full step into the bracken. His scimitar arm drops, and for a heartbeat he is only a man in a torn coat, blinking at the road as though it had turned on him. Then he is down, and the leaves go still.\n\nA second bandit had been crouched behind the alder scrub with a crossbow, and the bolt sang past Brann's helm to bury itself in a birch trunk. Brann was already moving, longsword coming around in a flat arc that opened the man's side through his jerkin. The crossbow clattered into the dirt. Brann set a boot on the fallen weapon and looked at the first body, then at Ari, breathing hard through his nose.\n\n{{c1}}\"Two of them,\" he said, and crouched to turn the dead man's pockets. Three silver pieces rolled out into his palm, dull with road dust. {{c1}}\"Pilgrims' coin, most like. Someone's been picking this stretch clean.\" He stood and wiped his hand on his thigh, glancing up the road where it bent into the trees."}
```

### Turn 2: I strike the bandit again with my mace.

- Requests: 2
- Engine: attacks rolled 3; foes up 0; fight ended "no foe left"; mechanics applied 0, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: bandit attacks Ari with Light Crossbow: 6 + 3 = 9 against armor class 18, a miss. / Ari attacks bandit with Mace: 9 + 5 = 14 against armor class 12, a hit for 5 bludgeoning damage, Savage Attacker. bandit takes 5 damage (6/11 hit points). / Brann attacks bandit with Longsword: 7 + 5 = 12 against armor class 12, a hit for 10 slashing damage, Savage Attacker. bandit takes 10 damage and dies. / Applied state updates: 1 / Ari gains 5 SP (12 GP, 8 SP). / A fight begins: bandit. / The fight is over. / Brann remembers: Two bandits ambushed them on the forest road; both are dead, and five silver pieces were found on the second man's body. / New fact: Two bandits ambushed Ari and Brann on the forest road; both were killed, and five silver pieces were found on the sec...
- Fight: Fight. bandit: dead. Over: no foe left.
- Status: 

Model (decision):

```text
{"check": null, "attacks": [{"attacker": "Ari", "target": "bandit", "with": "Mace"}], "foes": [{"name": "bandit", "like": "bandit", "count": 1}], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": [], "standing": [{"name": "Brann", "kind": "person", "where": "on the forest road", "state": "", "was": null}, {"name": "bandit", "kind": "person", "where": "in the bracken", "state": "dead", "was": null}, {"name": "crossbow", "kind": "thing", "where": "under Brann's boot", "state": "", "was": null}], "about": ["bandit", "Mace"]}
```

Model (story):

```text
{"narration": "The mace comes down on the man in the bracken, and the second bandit's bolt goes wide, biting bark somewhere behind Ari's shoulder. Brann's longsword finishes what Ari began, and the man folds into the leaves without a sound.\n\nBrann crouched over the body and worked a hand into the coat. Five silver pieces came out, still warm from the man's pocket. {{c1}}\"Five,\" he said, weighing them in his palm. He did not stand yet. {{c1}}\"That's a day's wages for a man who wasn't working.\" He turned the coins over, then looked up the road where it bent into the trees, and the silence there had stopped feeling empty.", "proposals": [{"type": "npc_state", "updates": {"emotions": {"wary": 0.6, "grim": 0.4}, "current_activity": "Searching the second bandit's coat for anything that names his crew", "pursuit": "Finding out who is paying men to rob this stretch of road, and how many more are out there"}, "reason": "Brann has just killed a second ambusher and found coin on him, which points to an organized crew rather than a lone thief."}, {"type": "memory", "updates": {"character": "Brann", "content": "Two bandits ambushed them on the forest road; both are dead, and five silver pieces were found on the second man's body.", "visibility": "player", "importance": 0.6}, "reason": "The ambush and the coin are the facts Brann will carry forward."}, {"type": "world_fact", "updates": {"statement": "Two bandits ambushed Ari and Brann on the forest road; both were killed, and five silver pieces were found on the second man.", "status": "known", "visibility": "player"}, "reason": "The fight and its outcome are established events."}, {"type": "time_passed", "updates": {"amount": "moments"}, "reason": "A brief exchange of blows and a search of the body."}]}
```

### Turn 3: I keep fighting until he is down, bringing my mace round at his knees.

- Requests: 2
- Engine: attacks rolled 0; foes up 0; fight ended ""; mechanics applied 0, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Applied state updates: 1 / Brann remembers: A waxed cloth tally on the second bandit's body: eleven notches in a column and a circle struck through with a line,... / New fact: A waxed cloth tally was found on the second bandit: eleven notches and a circle struck through with a line.
- Fight: 
- Status: 

Model (decision):

```text
{"check": null, "attacks": [{"attacker": "Ari", "target": "bandit", "with": "Mace"}], "foes": [], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null, "standing": [{"name": "Brann", "kind": "person", "where": "crouched over the body", "state": "", "was": null}, {"name": "bandit", "kind": "person", "where": "in the bracken", "state": "dead", "was": null}, {"name": "crossbow", "kind": "thing", "where": "under Brann's boot", "state": "", "was": null}, {"name": "silver pieces", "kind": "thing", "where": "in Brann's palm", "state": "", "was": null}], "about": ["bandit"]}
```

Model (story):

```text
{"narration": "The mace sweeps low and takes the bandit's legs from under him; he pitches forward into the bracken, and the crossbow bolt he was fumbling for skitters off into the leaf litter. Brann's longsword comes down across the man's back before he can rise, and the bracken settles around him and stays still.\n\nBrann crouched over the second body and worked a hand into the coat, past the lining. Five silver pieces came out, still warm from the pocket, and he set them in his palm without looking at them. His fingers kept going, along the seams, into the breast, and came back with a folded scrap of waxed cloth. He unfolded it on his knee: a tally, notched in a column, eleven marks, and beneath them a crude sign, a circle with a line struck through it. {{c1}}\"Eleven days of this, and someone's keeping count for them,\" he said. {{c1}}\"You don't notch a stick for a man who pays you in silver and nothing else. There's a paymaster behind this stretch, and he's had a fortnight of it already.\" He turned the cloth toward Ari and held it steady. {{c1}}\"How many more are out there is the question. Eleven marks says a crew, not two men in the scrub.\"", "proposals": [{"type": "npc_state", "updates": {"emotions": {"wary": 0.7, "grim": 0.6}, "knowledge": ["A waxed cloth tally found on the second bandit shows eleven notches and a circle struck through with a line, suggesting a paymaster and a crew rather than two lone robbers"], "current_activity": "Holding out the cloth tally for Ari to see and weighing what it means", "pursuit": "Finding out who is paying men to rob this stretch of road, and how many more are out there — the tally of eleven marks has sharpened it into a crew to count"}, "reason": "Brann found a tally on the body that points to an organized crew and a paymaster, which deepens his wariness and sharpens his pursuit."}, {"type": "memory", "updates": {"character": "Brann", "content": "A waxed cloth tally on the second bandit's body: eleven notches in a column and a circle struck through with a line, which Brann reads as a crew keeping count for a paymaster.", "visibility": "player", "importance": 0.7}, "reason": "The tally is a concrete clue Brann found and showed to Ari."}, {"type": "world_fact", "updates": {"statement": "A waxed cloth tally was found on the second bandit: eleven notches and a circle struck through with a line.", "status": "known", "visibility": "player"}, "reason": "Ari saw the tally and heard Brann's reading of it."}, {"type": "time_passed", "updates": {"amount": "moments"}, "reason": ""}]}
```

### Turn 4: I swing once more at the bandit, if he is still standing.

- Requests: 2
- Engine: attacks rolled 0; foes up 0; fight ended ""; mechanics applied 1, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Brann gets crossbow.
- Fight: 
- Status: 

Model (decision):

```text
{"check": null, "attacks": [], "foes": [], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": [], "standing": [{"name": "bandit", "kind": "person", "where": "in the bracken", "state": "dead", "was": null}, {"name": "crossbow", "kind": "thing", "where": "in the leaf litter", "state": "", "was": null}, {"name": "Brann", "kind": "person", "where": "crouched over the body", "state": "", "was": null}, {"name": "silver pieces", "kind": "thing", "where": "in Brann's palm", "state": "", "was": null}, {"name": "waxed cloth tally", "kind": "thing", "where": "in Brann's hand", "state": "", "was": null}], "about": ["bandit"]}
```

Model (story):

```text
{"narration":"The mace comes down on the bracken, and the bracken is all that is there — the man has not moved since Brann's blade found him, and the leaves only settle. Brann refolds the waxed cloth and tucks it inside his jerkin. {{c1}}\"Save the swing. We've a road to walk and a count to keep.\" He takes up the crossbow from the dirt and hangs it from his belt by the strap. {{c1}}\"Eleven marks. If a crew's been working this stretch a fortnight, they'll be wondering where their two came by the wrong end of a mace. We'll be off the road before that wondering turns into a search.\"","proposals":[{"type":"mechanical_change","updates":{"character":"npc","change":"item_gained","item":"crossbow"},"reason":"Brann takes the fallen bandit's crossbow from the dirt."},{"type":"time_passed","updates":{"amount":"moments"},"reason":""}]}
```

## group (run 1): A group and a companion, with a save spell

### Turn 1: Three goblins burst from the bracken with blades out. Brann and I fight them; I cast Sacred Flame on the nearest goblin.

- Requests: 2
- Engine: attacks rolled 5; foes up 3; fight ended ""; mechanics applied 0, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: goblin 1 attacks Brann with Scimitar: 13 + 4 = 17 against armor class 16, a hit for 3 slashing damage. Brann takes 3 damage (17/20 hit points). / goblin 2 attacks Brann with Scimitar: 14 + 4 = 18 against armor class 16, a hit for 8 slashing damage. Brann takes 8 damage (9/20 hit points). / goblin 3 attacks Brann with Scimitar: 18 + 4 = 22 against armor class 16, a hit for 8 slashing damage. Brann takes 8 damage (1/20 hit points). / Brann attacks goblin 1 with Longsword: 18 + 5 = 23 against armor class 15, a hit for 8 slashing damage, Savage Attacker. goblin 1 takes 8 damage (2/10 hit points). / Ari attacks goblin 1 with Sacred Flame: dexterity save 14 + 2 = 16 against 12, saved. No damage. / Applied state updates: 1 / A fight begins: goblin 1, goblin 2, goblin 3. / Initiative: goblin 1 17, goblin 2 17, goblin 3 17, Brann 12, Ari 4.
- Fight: Fight. goblin 1: 2/10 hit points; goblin 2: 10/10 hit points; goblin 3: 10/10 hit points.
- Status: Brann: 1/20 hit points / goblin 1: 2/10 hit points / goblin 2: 10/10 hit points / goblin 3: 10/10 hit points

Model (decision):

```text
{"check": null, "attacks": [{"attacker": "Ari", "target": "goblin", "with": "Sacred Flame"}, {"attacker": "Brann", "target": "goblin", "with": "Longsword"}], "foes": [{"name": "goblin", "like": "goblin", "count": 3}], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": []}
```

Model (story):

```text
{"narration": "The nearest goblin twists aside as the flame drops, and the fire gutters out on the bracken without touching it. It grins, showing small yellow teeth, and lunges at Brann. Three blades find him in quick succession — one across the ribs, one through the mail at his shoulder, one low on the thigh — and each time he grunts and plants his boots deeper instead of stepping back.\n\nHis longsword comes around in a wide arc and catches the goblin across the chest, hard enough to fold it nearly double and send it staggering back with a wet, ragged sound. Brann's breath is loud now, his shield arm shaking, but he stays between the other two and the road. {{c1}}\"Keep that flame off me,\" he says, eyes fixed on the two still standing. {{c1}}\"They're done baiting. One more comes at me and I'll need you behind my shoulder.\"", "proposals": [{"type": "mechanical_change", "updates": {"character": "npc", "change": "damage", "severity": "serious", "by": "goblin 1", "with": "Scimitar"}, "reason": "goblin 1 hit Brann with its scimitar"}, {"type": "mechanical_change", "updates": {"character": "npc", "change": "damage", "severity": "serious", "by": "goblin 2", "with": "Scimitar"}, "reason": "goblin 2 hit Brann with its scimitar"}, {"type": "mechanical_change", "updates": {"character": "npc", "change": "damage", "severity": "serious", "by": "goblin 3", "with": "Scimitar"}, "reason": "goblin 3 hit Brann with its scimitar"}, {"type": "mechanical_change", "updates": {"character": "goblin 1", "change": "damage", "severity": "serious", "by": "Brann", "with": "Longsword"}, "reason": "Brann's longsword struck goblin 1"}, {"type": "npc_state", "updates": {"emotions": {"fear": 0.4, "determination": 0.9}, "current_activity": "Holding the line against the two goblins still standing, waiting for Ari to close in behind his shoulder."}, "reason": "Brann is badly hurt and has asked Ari to stay close."}, {"type": "time_passed", "updates": {"amount": "moments"}, "reason": ""}]}
```

### Turn 2: I cast Sacred Flame at another goblin while Brann presses the attack.

- Requests: 3
- Engine: attacks rolled 4; foes up 2; fight ended ""; mechanics applied 0, refused 0; fight refusals it names no foe still fighting; object missing true; cut off false; check unreadable false
- Shown: goblin 1 flees. / goblin 2 attacks Brann with Scimitar: 19 + 4 = 23 against armor class 16, a hit for 8 slashing damage. Brann takes 8 damage and falls unconscious (0/20 hit points). / goblin 3 attacks Ari with Scimitar: 19 + 4 = 23 against armor class 18, a hit for 8 slashing damage. Ari takes 8 damage (9/17 hit points). / Ari attacks goblin 2 with Sacred Flame: dexterity save 7 + 2 = 9 against 12, failed. 5 radiant damage. goblin 2 takes 5 damage (5/10 hit points). / Applied state updates: 1
- Fight: Fight. goblin 1: fled; goblin 2: 5/10 hit points; goblin 3: 10/10 hit points. Morale: goblin 1 7 - 1 = 6 against 10, flees.
- Status: Ari: 9/17 hit points / Brann: 0/20 hit points · unconscious / goblin 2: 5/10 hit points / goblin 3: 10/10 hit points

Model (decision):

```text
{"check": null, "attacks": [{"attacker": "Ari", "target": "goblin 2", "with": "Sacred Flame"}, {"attacker": "Brann", "target": "goblin 2", "with": "Longsword"}], "foes": [], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": [], "orders": [], "standing": [{"name": "Brann", "kind": "person", "where": "between the goblins and the road", "state": "wounded", "was": null}, {"name": "goblin 1", "kind": "person", "where": "bracken", "state": "staggering", "was": null}, {"name": "goblin 2", "kind": "person", "where": "bracken", "state": "", "was": null}, {"name": "goblin 3", "kind": "person", "where": "bracken", "state": "", "was": null}], "about": ["goblin 2", "Brann"]}
```

Model (story):

```text
{{c1}}"Down — stay down!"}} The goblin at the back of the bracken turns and bolts, crashing away through the ferns with its blade still in hand, and the sound of it fades fast.

The one Brann staggered doesn't retreat. It comes at him low and mean, scimitar swinging, and the edge bites through the mail at his hip. Brann's knees give, and he goes down into the dirt with a heavy clatter of armor. The third goblin turns on Ari, scimitar whipping in, and the blade catches Ari across the arm. Then the Sacred Flame drops on the goblin Brann had wounded — it shrieks as the light sears its shoulder, and it stumbles back into the ferns, smoke curling off its leathers.

The goblin that struck Ari grins and circles, blade up, edging toward Brann's body on the ground. {{?}}"He's done, priest. Drop the mace and maybe you walk."}}
```

Model (story):

```text
{"proposals":[{"type":"mechanical_change","updates":{"character":"npc","change":"damage","severity":"serious","with":"Scimitar","by":"goblin 2"},"reason":"The goblin's scimitar catches Brann through the mail and drops him."},{"type":"mechanical_change","updates":{"character":"player","change":"damage","severity":"serious","with":"Scimitar","by":"goblin 3"},"reason":"The third goblin's blade catches Ari across the arm."},{"type":"mechanical_change","updates":{"character":"npc","change":"condition_added","condition":"unconscious"},"reason":"Brann falls at 0 hit points."},{"type":"npc_state","updates":{"emotions":{"fear":0.2,"determination":0.5},"current_activity":"","pursuit":""},"reason":"Brann is unconscious and can no longer hold the line or pursue the fight."},{"type":"fight","updates":{"change":"left","foe":"goblin 1"},"reason":"The goblin breaks and flees through the bracken."},{"type":"time_passed","updates":{"amount":"moments"},"reason":""}]}
```

### Turn 3: I shout at the goblins to run while they still can, and hold my shield up.

- Requests: 2
- Engine: attacks rolled 0; foes up 0; fight ended "the story ended it"; mechanics applied 1, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Ari takes 4 damage (5/17 hit points). / The fight is over.
- Fight: Fight. goblin 1: fled; goblin 2: 5/10 hit points; goblin 3: 10/10 hit points. Over: the story ended it.
- Status: Ari: 5/17 hit points / Brann: 0/20 hit points · unconscious

Model (decision):

```text
{"check": null, "attacks": [], "foes": [], "holding": ["goblin 2", "goblin 3"], "cover": {}, "long_range": [], "gear": [], "hazard": null, "standing": [{"name": "Brann", "kind": "person", "where": "on the ground", "state": "down, wounded"}, {"name": "goblin 1", "kind": "person", "where": "fled through the ferns", "state": ""}, {"name": "goblin 2", "kind": "person", "where": "bracken", "state": "seared shoulder"}, {"name": "goblin 3", "kind": "person", "where": "circling near Brann", "state": ""}], "about": ["goblin 2", "goblin 3", "Brann"]}
```

Model (story):

```text
{"narration":"The goblin circling Brann stops dead, scimitar half-raised, and looks past Ari to the empty ferns where its companion vanished. Its grin thins. The wounded one in the bracken drags itself upright, shoulder smoking, and its eyes go to the road behind Ari — to the treeline, to the open ground — measuring the distance.\n\nAri's shield comes up and the circling goblin's blade rings off the rim, a dull clang that shivers up the arm. It doesn't press. It backs a half-step, still watching the road, still watching the ferns. The wounded goblin takes a shuffling step back into the bracken, scimitar held low and loose, and makes a small clicking sound in its throat toward the other.\n\nThe circling goblin spits into the dirt, then turns and lopes after it into the ferns, both of them gone in a rustle of green. Brann lies where he fell, chest rising shallowly, his longsword still in his hand.","proposals":[{"type":"mechanical_change","updates":{"character":"player","change":"damage","severity":"minor","with":"scimitar","by":"goblin 3"},"reason":"The circling goblin's blade rings off Ari's shield rim."},{"type":"fight","updates":{"change":"ended"},"reason":"Both remaining goblins break and flee into the ferns."},{"type":"time_passed","updates":{"amount":"moments"},"reason":""}]}
```

### Turn 4: I strike the closest goblin with my mace.

- Requests: 2
- Engine: attacks rolled 0; foes up 0; fight ended ""; mechanics applied 0, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: 
- Fight: 
- Status: Ari: 5/17 hit points / Brann: 0/20 hit points · unconscious

Model (decision):

```text
{"check": null, "attacks": [{"attacker": "Ari", "target": "goblin 3", "with": "mace"}], "foes": [], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null, "standing": [{"name": "Brann", "kind": "person", "where": "on the ground", "state": "down, wounded", "was": null}, {"name": "goblin 1", "kind": "person", "where": "fled through the ferns", "state": "", "was": null}, {"name": "goblin 2", "kind": "person", "where": "fled into the ferns", "state": "seared shoulder", "was": null}, {"name": "goblin 3", "kind": "person", "where": "fled into the ferns", "state": "", "was": null}, {"name": "longsword", "kind": "thing", "where": "in Brann's hand", "state": "", "was": null}], "about": ["goblin 3"]}
```

Model (story):

```text
{"narration": "The mace swings through empty air where the last goblin had been standing a heartbeat before, the weight of it carrying Ari's arm in a slow arc. The ferns are already closing behind the two runners, and there is nothing left in reach to strike. A single feather of smoke hangs over the bracken where the Sacred Flame landed.\n\nBrann's longsword has slipped from his fingers into the dirt. His eyes are half open, fixed on nothing, and the blood at his hip has darkened the chain mail down to the ground. His breath comes slow and uneven, and his lips move without sound.", "proposals": [{"type": "time_passed", "updates": {"amount": "moments"}, "reason": "The swing and the quiet after the goblins flee."}]}
```

## heal (run 1): A healing spell, and a potion

### Turn 1: I kneel behind the cart, out of danger, and cast Cure Wounds on myself.

- Requests: 2
- Engine: attacks rolled 0; foes up 0; fight ended ""; mechanics applied 2, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Ari recovers 13 hit points (16/17). / Ari spends a level 1 spell slot. / Ari spends a level 1 spell slot (1 of 3 left).
- Fight: 
- Status: Ari: 16/17 hit points

Model (decision):

```text
{"check": null, "attacks": [], "foes": [], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": []}
```

Model (story):

```text
{"narration":"The words of the prayer come out rough and wet, but the light that gathers in Ari's hands is warm and clean. The gash along the ribs knits closed beneath the chain mail, the ache dulling to a deep, bearable soreness, while the morning air smells of crushed grass and spilled blood.\n\nBrann has not moved from the cart's side. His sword is still out, tip low, his eyes on the treeline where the last of the raiders broke and ran. {{c1}}\"They'll be back with more,\" he said, not turning his head. \"Or they'll follow us and wait for dark. That was a scouting party, not a raid.\" He spat, wiped his mouth on the back of his glove, and finally looked at Ari, taking in the kneeling and the bloodstained mail. {{c1}}\"Can you ride?\"","proposals":[{"type":"mechanical_change","updates":{"character":"player","change":"healing","with":"Cure Wounds","by":"Ari"},"reason":"Ari cast Cure Wounds on themself behind the cart."},{"type":"mechanical_change","updates":{"character":"player","change":"resource_spent","resource":"spell_slots_1","amount":1},"reason":"Cure Wounds uses a level 1 spell slot."},{"type":"time_passed","updates":{"amount":"moments"},"reason":"Casting a spell and a short exchange."}]}
```

### Turn 2: I drink my Potion of Healing.

- Requests: 2
- Engine: attacks rolled 0; foes up 0; fight ended ""; mechanics applied 1, refused 1; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Ari uses Potion of Healing.
- Fight: 
- Status: Ari: 16/17 hit points

Model (decision):

```text
{"check": null, "standing": [{"name": "Brann", "kind": "person", "where": "cart's side", "state": "", "was": null}], "about": ["Potion of Healing"], "attacks": [], "foes": [], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": []}
```

Model (story):

```text
{"narration": "The cork comes free with a pop, and the potion goes down sharp and herbal, tasting of pine resin and something sweet underneath. The soreness in Ari's side fades to almost nothing, and the last of the dizziness clears from the morning air.\n\nBrann watches the empty vial go down, then nods once, satisfied. {{c1}}\"Good. Then we move.\" He walks to the cart's rear and hauls the tarp back from the crate, checking the ropes where a raider's blade had sawed at them. {{c1}}\"We don't stop again until the river bridge. If we're lucky, the ferryman's still got his boat.\"", "proposals": [{"type": "mechanical_change", "updates": {"character": "player", "change": "item_used", "item": "Potion of Healing"}, "reason": "Ari drank the potion."}, {"type": "mechanical_change", "updates": {"character": "player", "change": "healing", "with": "Potion of Healing", "by": "Ari"}, "reason": "The potion heals Ari's wounds."}, {"type": "time_passed", "updates": {"amount": "moments"}, "reason": ""}]}
```

### Turn 3: I cast Healing Word on Brann to close the cut on his arm.

- Requests: 2
- Engine: attacks rolled 0; foes up 0; fight ended ""; mechanics applied 1, refused 1; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Ari spends a level 1 spell slot (0 of 3 left).
- Fight: 
- Status: Ari: 16/17 hit points

Model (decision):

```text
{"check": null, "standing": [{"name": "Brann", "kind": "person", "where": "cart's rear", "state": "cut on arm", "was": null}, {"name": "crate", "kind": "thing", "where": "cart's rear", "state": "ropes sawed", "was": null}], "about": ["Brann"], "attacks": [], "foes": [], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": []}
```

Model (story):

```text
{"narration": "The word carries across the grass and settles into Brann's arm like a warm hand pressed over the wound. The sawed sleeve darkens with old blood, but the cut beneath it draws closed, leaving only a thin pink line. He rolls his shoulder once, testing it, then drags a thumb along the seam of the sleeve. {{c1}}\"Well. That's a sight better than a bandage.\" He jerks his chin toward the cart. {{c1}}\"Mount up. I'll walk alongside and keep my eyes on the trees.\"", "proposals": [{"type": "mechanical_change", "updates": {"character": "npc", "change": "healing", "with": "Healing Word", "by": "Ari"}, "reason": "Ari casts Healing Word on Brann, closing the cut on his arm."}, {"type": "mechanical_change", "updates": {"character": "player", "change": "resource_spent", "resource": "spell_slots_1", "amount": 1}, "reason": "Ari casts Healing Word, a level 1 spell."}, {"type": "time_passed", "updates": {"amount": "moments"}, "reason": ""}]}
```

## trap (run 1): A trap

### Turn 1: In the old crypt I step onto a sunken flagstone, and darts fire from the walls before I can get clear.

- Requests: 2
- Engine: attacks rolled 0; foes up 0; fight ended ""; mechanics applied 0, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: 
- Fight: 
- Status: 

Model (decision):

```text
{"check": null, "attacks": [], "foes": [], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": {"name": "dart trap", "how": "sunken flagstone triggers the darts", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}, "powers": []}
```

Model (story):

```text
{"narration": "The flagstone drops half a finger's width with a gritty scrape, and the walls answer at once — a row of narrow slots in the stonework, each spitting a short iron dart with a sound like a snapped string. {{c1}}\"Down!\" Brann's boot hits the back of Ari's shoulder before the word is even out, driving them flat onto the wet stone as the darts hiss overhead and skitter off the far wall. A second volley follows a heartbeat later; one of them glances off the rim of Ari's shield with a hard, ringing clack.\n\nBrann is already up on one knee, longsword drawn, eyes on the dark slots. {{c1}}\"They've got a rhythm to them. Count it — three, then a breath, then three again. That slab you're standing on is the key to the whole cursed floor.\" He jerks his chin toward the sunken stone, then toward the far arch where the relic's chest sits in a shaft of grey morning light. {{c1}}\"So. Do we jam it, or do we run for it?\"", "proposals": [{"type": "time_passed", "updates": {"amount": "moments"}, "reason": ""}]}
```

### Turn 2: I check myself over and pull the darts out.

- Requests: 2
- Engine: attacks rolled 0; foes up 0; fight ended ""; mechanics applied 0, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: 
- Fight: 
- Status: 

Model (decision):

```text
{"check": null, "standing": [{"name": "Brann", "kind": "person", "where": "on one knee", "state": "", "was": null}, {"name": "sunken flagstone", "kind": "thing", "where": "the crypt floor", "state": "", "was": null}, {"name": "relic's chest", "kind": "thing", "where": "far arch", "state": "", "was": null}], "about": [], "attacks": [], "foes": [], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": []}
```

Model (story):

```text
{"narration": "The darts come out with a wet tug, each one a thumb's length of blackened iron, its tip smeared dark. Ari's mail holds — the points had skidded off the rings rather than through them, leaving nothing worse than a nick on the forearm where one had grazed past the shield's rim. The slots in the wall stay silent, and the flagstone sits sunken where Ari's weight left it.\n\nBrann has not moved from his knee. {{c1}}\"Three, breath, three,\" he says, counting under it with two fingers raised, watching the slots rather than Ari. {{c1}}\"If we leave that slab pressed, the floor's ours. If we don't, we're running a corridor that wants us dead.\" He nods at the chest in the light of the far arch, then holds out his open hand, palm up. {{c1}}\"Give me one of those darts. I'll wedge the stone.\"", "proposals": [{"type": "time_passed", "updates": {"amount": "moments"}, "reason": ""}]}
```

## rest (run 1): A short and a long rest

### Turn 1: We make camp under the bridge and take a short rest for an hour, and I spend a hit die binding my wounds.

- Requests: 2
- Engine: attacks rolled 0; foes up 0; fight ended ""; mechanics applied 0, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: 
- Fight: 
- Status: Ari: 3/17 hit points

Model (decision):

```text
{"check": null, "attacks": [], "foes": [], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": []}
```

Model (story):

```text
{"narration": "The bridge's shadow is cool and damp, the arch overhead dripping slow beads into the river. Brann leans his sword against the stone and sets his back to the pier, watching the road both ways while the light under the arch grows soft and grey. {{c1}}\"One hour, then we move,\" he says, not looking at Ari. \"The water's loud enough to cover a lot. I'll keep the road.\"", "proposals": [{"type": "short_rest", "updates": {"amount": 1}, "reason": "Ari spends an hour resting under the bridge and binds wounds with one hit die."}, {"type": "time_passed", "updates": {"amount": "hour"}, "reason": "The short rest lasts an hour."}]}
```

### Turn 2: Night falls. Brann takes the watch and we take a long rest until dawn.

- Requests: 2
- Engine: attacks rolled 0; foes up 0; fight ended ""; mechanics applied 0, refused 1; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Applied state updates: 1 / Brann remembers: At dawn, two sets of horse tracks came down the north road in the dark and turned up the bank before the bridge, as i...
- Fight: 
- Status: Ari: 3/17 hit points

Model (decision):

```text
{"check": null, "standing": [{"name": "Brann", "kind": "person", "where": "under the bridge", "state": "", "was": null}, {"name": "Brann's longsword", "kind": "thing", "where": "against the stone", "state": "", "was": null}], "about": ["Brann"], "attacks": [], "foes": [], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": []}
```

Model (story):

```text
{"narration": "The night under the arch passed in stretches of river-noise and cold stone. Brann sat the watch with his back to the pier, and once, well before dawn, he walked out to the road and stood a long while listening before he came back and sat down again. The relic stayed wrapped and dry against the pier, and nothing came down the Pilgrim Road that he could see.\n\nGrey light found the water. Brann was already up, rolling his shoulders and stamping the stiffness out of his legs, then he climbed the bank to the road and stopped, looking north. {{c1}}\"Tracks here,\" he said. \"Two horses, coming down from the north in the dark. They turned off before the bridge and went up the bank.\" He crouched, one hand flat on the mud. {{c1}}\"Riders don't do that unless they're watching the crossing.\"", "proposals": [{"type": "mechanical_change", "updates": {"change": "long_rest"}, "reason": "The party rested under the bridge until dawn."}, {"type": "npc_state", "updates": {"current_activity": "Studying the fresh horse tracks on the north road and deciding what to do about them.", "pursuit": "Getting the relic along the Pilgrim Road without being taken by whoever is watching the crossing."}, "reason": "Dawn reveals tracks that suggest watchers on the road."}, {"type": "memory", "updates": {"character": "Brann", "content": "At dawn, two sets of horse tracks came down the north road in the dark and turned up the bank before the bridge, as if someone had watched the crossing.", "visibility": "player", "importance": 0.6}, "reason": "Brann found the tracks and told Ari."}, {"type": "time_passed", "updates": {"amount": "day"}, "reason": "The night passed in rest until dawn."}]}
```

## loot (run 1): Treasure

### Turn 1: I lever open the iron chest in the bandits' camp and take what is inside: I count out the coins and keep them.

- Requests: 2
- Engine: attacks rolled 0; foes up 0; fight ended ""; mechanics applied 2, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Applied state updates: 1 / Ari gains 14 SP (13 GP, 4 SP). / Ari gains 9 CP (13 GP, 4 SP, 9 CP). / New fact: The bandits' iron chest held two purses of coin and a wax-sealed clay jar Brann warned not to open.
- Fight: 
- Status: 

Model (decision):

```text
{"check": null, "attacks": [], "foes": [], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": []}
```

Model (story):

```text
{"narration": "The lid shrieks back on its hinges and the smell of cold iron and old tallow rolls out. Inside, beneath a folded oilcloth, sit two small purses and a clay jar sealed with wax. The purses spill a scatter of copper and a smaller, heavier handful of silver; one coin is clipped at the rim, another worn smooth enough that its face is a blur. Ari counts them out into a cupped hand.\n\nBrann comes up behind with the bandits' blades bundled under one arm and looks down into the chest without reaching for it. {{c1}}\"Leave the jar,\" he said. \"That wax is fresh. Whatever they were keeping in it, they wanted it kept.\" He set the swords down in the grass. {{c1}}\"Where's the one who ran?\"", "proposals": [{"type": "mechanical_change", "updates": {"character": "player", "change": "gold_changed", "amount": 14, "coin": "silver"}, "reason": "Ari counted out the silver from the bandits' chest and kept it."}, {"type": "mechanical_change", "updates": {"character": "player", "change": "gold_changed", "amount": 9, "coin": "copper"}, "reason": "Ari counted out the copper from the bandits' chest and kept it."}, {"type": "world_fact", "updates": {"statement": "The bandits' iron chest held two purses of coin and a wax-sealed clay jar Brann warned not to open.", "status": "known", "visibility": "player"}, "reason": "Ari opened the chest and Brann commented on the jar."}, {"type": "npc_state", "updates": {"current_activity": "Watching the treeline for the bandit who fled, swords set down by the chest.", "pursuit": "Getting the relic and the camp's survivors moving before the runner brings others back."}, "reason": "Brann has just asked where the fleeing bandit went and is scanning the camp's edge."}, {"type": "time_passed", "updates": {"amount": "moments"}, "reason": ""}]}
```

### Turn 2: I take the silver dagger from the chest and tuck it in my belt, and hand Brann the healing potion that was with it.

- Requests: 2
- Engine: attacks rolled 0; foes up 0; fight ended ""; mechanics applied 1, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Applied state updates: 1 / Brann gets Potion of Healing.
- Fight: 
- Status: 

Model (decision):

```text
{"check": null, "standing": [{"name": "Brann", "kind": "person", "where": "beside the chest", "state": "", "was": null}, {"name": "iron chest", "kind": "thing", "where": "bandits' camp", "state": "open", "was": null}, {"name": "clay jar", "kind": "thing", "where": "iron chest", "state": "sealed", "was": null}, {"name": "bandits' blades", "kind": "thing", "where": "in the grass", "state": "", "was": null}, {"name": "silver dagger", "kind": "thing", "where": "iron chest", "state": "", "was": null}, {"name": "healing potion", "kind": "thing", "where": "iron chest", "state": "", "was": null}], "about": ["silver dagger", "Brann", "healing potion"], "attacks": [], "foes": [], "holding": [], "cover": {}, "long_range": [], "gear": [{"name": "Ari", "item": "Potion of Healing", "on": false}], "hazard": null, "powers": []}
```

Model (story):

```text
{"narration": "The dagger slides free of the oilcloth with a soft rasp, its blade dulled grey except where someone had lately wiped it. Brann takes the potion and turns the vial over once in his palm, thumb finding the cork. {{c1}}\"Keep the coin,\" he said. \"I've no pockets worth the name, and no use for a bottle I can't drink with my sword hand full.\" He tucked the vial into his belt anyway, where it sat against his hip like a small hard promise.\n\nThen his head came round, slow and level, toward the far side of the camp. The grass there stood taller, and a thin line of it was still shivering where the runner had gone through. {{c1}}\"That one's had a good while to make the ridge,\" Brann said, and his voice had gone flat and careful. {{c1}}\"If he's got friends, they'll be down on us before the sun's much higher. So we decide now — the jar comes with us or it stays in the dirt.\"", "proposals": [{"type": "npc_state", "updates": {"current_activity": "Waiting on Ari's word about the jar, eyes on the ridge where the runner went.", "pursuit": "Getting the relic and the camp's survivors moving before the runner brings others back; the runner's long head start has sharpened it."}, "reason": "Brann has said his piece about the jar and now waits, watching the ridge."}, {"type": "mechanical_change", "updates": {"character": "npc", "change": "item_gained", "item": "Potion of Healing"}, "reason": "Ari handed Brann the healing potion."}, {"type": "time_passed", "updates": {"amount": "moments"}, "reason": "A short exchange over the dagger and potion."}]}
```

### Turn 3: In the village I sell the silver dagger to the smith.

- Requests: 2
- Engine: attacks rolled 0; foes up 0; fight ended ""; mechanics applied 0, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Applied state updates: 1
- Fight: 
- Status: 

Model (decision):

```text
{"check": null, "standing": [{"name": "Brann", "kind": "person", "where": "bandits' camp", "state": "", "was": null}, {"name": "iron chest", "kind": "thing", "where": "bandits' camp", "state": "open", "was": null}, {"name": "clay jar", "kind": "thing", "where": "iron chest", "state": "sealed", "was": null}, {"name": "bandits' blades", "kind": "thing", "where": "in the grass", "state": "", "was": null}, {"name": "silver dagger", "kind": "thing", "where": "Ari", "state": "", "was": null}], "about": ["silver dagger"], "attacks": [], "foes": [], "holding": [], "cover": {}, "long_range": [], "gear": [{"name": "Ari", "item": "silver dagger", "on": false}], "hazard": null, "powers": []}
```

Model (story):

```text
{"narration": "The smith's hammer stops mid-swing, and he turns the silver dagger over in his thick fingers, squinting at the wiped blade before he sets it on the anvil. {{?}}\"Silver, and not a scratch of honest wear on the edge,\" he says, and names a price in coppers without looking up. A boy is already working the bellows behind him, and the forge light throws both their shadows long across the dirt floor.\n\nBrann is in the doorway of the smithy with the bundled swords still under his arm, and he does not wait for the coin to change hands. {{c1}}\"The jar stays in the dirt, or it comes with us — but it comes with us only if it's carried by someone who'll answer for it,\" he says, and his eyes go past Ari to the road out of the village. {{c1}}\"That runner's had a good head start on us already. Every coin counted here is another step he's putting between himself and this camp.\"", "proposals": [{"type": "npc_state", "updates": {"current_activity": "Standing at the smithy door, swords under his arm, pressing Ari to settle the jar and move.", "pursuit": "Getting the relic and the camp's survivors moving before the runner brings others back; the runner's long head start has sharpened it."}, "reason": "Brann is still waiting on Ari's word about the jar and growing impatient at the delay."}, {"type": "time_passed", "updates": {"amount": "minutes"}, "reason": "Ari walked into the village and struck a bargain at the smithy."}]}
```

## chest (run 1): A chest to force

### Turn 1: I lever open the iron chest in the bandits' camp and take what is inside: I count out the coins and keep them.

- Requests: 1
- Engine: attacks rolled 0; foes up 0; fight ended ""; mechanics applied 0, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Strength check: d20 6, ability +3 = 9 against 25. Failure.
- Fight: 
- Status: 

Model (decision):

```text
{"check":{"kind":"ability","ability":"strength","skill":null,"difficulty":"very_hard","reason":"Set by the playtest."},"attacks":[]}
```

Model (story):

```text
{"narration": "The iron chest doesn't budge. Ari's mace wedges under the lid and the bar bends a little, but the lock holds fast, and the whole thing scrapes a hand's width across the dirt before settling. Whatever is inside stays inside.\n\nBrann steps up beside the chest, still breathing hard from the fight, and looks down at the bent bar. {{c1}}\"That's a lock, not a lid. Give me a moment and we'll see if the hinges are as stubborn as the clasp.\" He crouches, hooking his fingers under the warped edge, and glances toward the treeline. {{c1}}\"Quickly, though. Smoke like that carries.\"", "proposals": [{"type": "time_passed", "updates": {"amount": "moments"}, "reason": ""}]}
```

## haggle (run 1): Haggling, then buying anyway

### Turn 1: I haggle with the village smith over his iron dagger, then pay him for it whatever he says and take it.

- Requests: 1
- Engine: attacks rolled 0; foes up 0; fight ended ""; mechanics applied 2, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Charisma (Persuasion) check: d20 7, ability +1 = 8 against 25. Failure. / Ari gets iron dagger. / Ari loses 4 SP (11 GP, 6 SP left).
- Fight: 
- Status: 

Model (decision):

```text
{"check":{"kind":"skill","ability":"charisma","skill":"persuasion","difficulty":"very_hard","reason":"Set by the playtest."},"attacks":[]}
```

Model (story):

```text
{"narration": "The smith sets the dagger down on the anvil with a flat clack and folds his arms, soot-black to the elbow. {{c1}}\"Four silver. That's what the iron's worth, and I've told the last three pilgrims the same.\" He doesn't move to wrap it. {{c1}}\"You want it, you pay it. I've a horse to shoe before noon.\" The blade lies there, plain and honest, its edge catching the morning light through the open forge door.\n\nAri's coin rings on the anvil and the smith counts it with a thumb, then flips the dagger over and pushes it across, hilt first. {{c1}}\"Mind the point, it's fresh off the wheel.\" Behind him the bellows sigh and settle, and out in the lane Brann leans against the doorpost, watching the road.", "proposals": [{"type": "mechanical_change", "updates": {"change": "item_gained", "item": "iron dagger", "amount": 1}, "reason": "Ari paid the smith's asking price and took the dagger."}, {"type": "mechanical_change", "updates": {"change": "gold_changed", "amount": -4, "coin": "silver"}, "reason": "Ari paid four silver pieces for the dagger."}, {"type": "time_passed", "updates": {"amount": "moments"}, "reason": ""}]}
```

## gift (run 1): A check, and a gift

### Turn 1: I try to read the sky for the coming weather, and take the waterskin Brann holds out to me as a gift.

- Requests: 1
- Engine: attacks rolled 0; foes up 0; fight ended ""; mechanics applied 1, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Wisdom (Survival) check: d20 3, ability +2 = 5 against 25. Failure. / Ari gets Waterskin.
- Fight: 
- Status: 

Model (decision):

```text
{"check":{"kind":"skill","ability":"wisdom","skill":"survival","difficulty":"very_hard","reason":"Set by the playtest."},"attacks":[]}
```

Model (story):

```text
{"narration": "Ari tilts their face up to read the sky, but the dawn haze hangs flat and grey over the road, the clouds smeared together with no edge to them, and nothing in it tells whether the day will break clear or turn wet. It is guesswork, and the sky keeps its answer.\n\n{{c1}}\"Here. It's yours now,\" Brann says, pressing the waterskin into Ari's hands. The leather is cool and worn soft, and the strap has been retied with a strip of new cord; the cork sits a little loose. He lets go of it without ceremony and settles the pack back on his shoulder. {{c1}}\"Filled it at the last stream. Don't drink it all at once, we've a way to go before the next one.\"", "proposals": [{"type": "mechanical_change", "updates": {"character": "player", "change": "item_gained", "item": "Waterskin"}, "reason": "Brann hands Ari the waterskin as a gift"}, {"type": "time_passed", "updates": {"amount": "moments"}, "reason": ""}]}
```

## coins (run 1): Small change

### Turn 1: At the market stall I buy a loaf of bread for the two copper pieces the baker asks.

- Requests: 2
- Engine: attacks rolled 0; foes up 0; fight ended ""; mechanics applied 0, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Ari pays 2 CP (11 GP, 9 SP, 8 CP left).
- Fight: 
- Status: 

Model (decision):

```text
{"check": null, "attacks": [], "foes": [], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": []}
```

Model (story):

```text
{"narration": "The baker — a wiry woman with flour to her elbows — takes the coins and wraps the loaf in a scrap of cloth, still warm enough that the wrapper fogs faintly in the morning air. {{?}}\"Fresh out of the oven not an hour past,\" she says, and turns back to her trays without waiting for an answer.\n\nBrann leans against the stall's post, chewing the last of something he'd already bought, and watches the road ahead where the market thins into the open stretch beyond the town gate. {{c1}}\"Caravan's supposed to be past the bridge by midday,\" he says. {{c1}}\"If we're walking with it, we walk now. If we're not, I'd sooner know before the sun's high.\"", "proposals": [{"type": "time_passed", "updates": {"amount": "moments"}, "reason": ""}]}
```

### Turn 2: I pay the innkeeper five silver for a room and a hot supper.

- Requests: 2
- Engine: attacks rolled 0; foes up 0; fight ended ""; mechanics applied 0, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Ari pays 5 SP (11 GP, 4 SP, 8 CP left).
- Fight: 
- Status: 

Model (decision):

```text
{"check": null, "standing": [{"name": "baker", "kind": "person", "where": "market stall", "state": "", "was": null}, {"name": "Brann", "kind": "person", "where": "market stall", "state": "", "was": null}, {"name": "loaf of bread", "kind": "thing", "where": "Ari", "state": "", "was": null}], "about": ["innkeeper"], "attacks": [], "foes": [], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": []}
```

Model (story):

```text
{"narration": "The innkeeper, a broad-shouldered man with a towel over one shoulder, sweeps the silver into a drawer beneath the bar and slides a heavy iron key across the worn wood toward Ari. {{?}}\"Up the stairs, second door on the left. Supper's at sundown — stew and whatever's left of the bread.\" He nods toward the window, where the morning light catches the dust in the air. {{?}}\"Caravan's already moving, if that's your business. Heard the wheels on the cobbles before the bell.\"\n\nBehind Ari, Brann sets his pack down by the door with a thud and folds his arms, watching the exchange in silence. His jaw works once, then stills.", "proposals": [{"type": "time_passed", "updates": {"amount": "moments"}, "reason": ""}]}
```

### Turn 3: I buy a coil of rope from the chandler for the one gold piece he asks.

- Requests: 2
- Engine: attacks rolled 0; foes up 0; fight ended ""; mechanics applied 1, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Ari gets coil of rope. / Ari pays 1 GP (10 GP, 4 SP, 8 CP left). / Brann remembers: Ari bought forty feet of tarred hemp rope from the chandler for a gold piece, just before the caravan was set to leave.
- Fight: 
- Status: 

Model (decision):

```text
{"check": null, "standing": [{"name": "innkeeper", "kind": "person", "where": "behind the bar", "state": "", "was": null}, {"name": "Brann", "kind": "person", "where": "by the door", "state": "", "was": null}, {"name": "iron key", "kind": "thing", "where": "Ari", "state": "", "was": null}, {"name": "Brann's pack", "kind": "thing", "where": "by the door", "state": "", "was": null}], "about": ["chandler", "coil of rope"], "attacks": [], "foes": [], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": []}
```

Model (story):

```text
{"narration": "The chandler is a stooped old man with tar under his nails, and he counts the gold piece twice before laying it in his palm. {{?}}\"Hemp, three-strand, forty feet,\" he says, hefting the coil down onto the counter. {{?}}\"Tarred against the wet. That's a fair length for a bridge crossing, if the bridge is what's on your mind.\" The rope smells sharp and resinous, stiff in the hand.\n\nBrann steps up beside the counter, looks the coil over once, and nods. {{c1}}\"Good rope. Weight's right.\" He turns his head toward the gate, where a cart's wheel is already creaking out onto the road. {{c1}}\"Caravan won't wait on rope, though. I'd have us moving inside the hour, or I'd have us say plainly we're not going with it.\"", "proposals": [{"type": "mechanical_change", "updates": {"change": "item_gained", "item": "coil of rope"}, "reason": "Ari bought the rope from the chandler."}, {"type": "mechanical_change", "updates": {"change": "gold_changed", "amount": -1, "coin": "gold"}, "reason": "Ari paid one gold piece for the rope."}, {"type": "memory", "updates": {"character": "Brann", "content": "Ari bought forty feet of tarred hemp rope from the chandler for a gold piece, just before the caravan was set to leave.", "visibility": "player", "importance": 0.3}, "reason": "Brann saw the purchase and approved of the rope."}, {"type": "time_passed", "updates": {"amount": "moments"}, "reason": ""}]}
```

### Turn 4: I pay the ferryman his fare, one gold and five silver, and we cross.

- Requests: 2
- Engine: attacks rolled 0; foes up 0; fight ended ""; mechanics applied 0, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Applied state updates: 1 / Ari pays 1 GP, 5 SP (8 GP, 9 SP, 8 CP left). / New fact: The bridge on the Pilgrim Road is out; carts must detour by the mill ford, adding a day and passing through a stretch... / New place: River Crossing / Now at: River Crossing
- Fight: 
- Status: 

Model (decision):

```text
{"check": null, "standing": [{"name": "chandler", "kind": "person", "where": "counter", "state": "", "was": null}, {"name": "Brann", "kind": "person", "where": "beside the counter", "state": "", "was": null}, {"name": "coil of rope", "kind": "thing", "where": "counter", "state": "", "was": null}, {"name": "cart", "kind": "thing", "where": "road", "state": "", "was": null}], "about": ["ferryman", "chandler"], "attacks": [], "foes": [], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": []}
```

Model (story):

```text
{"narration": "The ferryman — a knot of a man with a rope callus across both palms — bites each coin before it goes into his pouch, then waves them aboard with his chin. The flat-bottomed boat rides low and the river slaps at its boards, cold spray catching Ari's cheek as the pole bites into the gravel and the far bank begins to slide closer.\n\nBrann stands near the bow with one hand on the gunwale, watching the treeline on the far side rather than the water. {{c1}}\"Bridge is gone, then,\" he says, half to himself. {{c1}}\"Cart's got to go round by the mill ford now — that's a day lost, and the mill road's where the trouble usually sits.\" The boat grinds onto the shingle and he steps off first, boots crunching, and turns to look back at what they left behind.", "proposals": [{"type": "time_passed", "updates": {"amount": "moments"}, "reason": ""}, {"type": "move", "updates": {"name": "River Crossing"}, "reason": "Ari and Brann have paid the ferryman and crossed to the far bank."}, {"type": "location", "updates": {"name": "River Crossing", "kind": "wilderness", "description": "A flat-bottomed ferry over a wide, cold river, poled across by a ferryman who charges one gold and five silver a fare. The road on the far bank runs on toward the mill ford.", "visibility": "player", "discovery": "visited"}, "reason": "The party has just crossed here."}, {"type": "npc_state", "updates": {"current_activity": "Watching the far treeline and the road beyond the landing.", "pursuit": "Getting the relic safely along the Pilgrim Road; the lost bridge and detour by the mill ford have sharpened his worry."}, "reason": "Brann has just learned the bridge is out and is assessing the new route."}, {"type": "world_fact", "updates": {"statement": "The bridge on the Pilgrim Road is out; carts must detour by the mill ford, adding a day and passing through a stretch Brann considers dangerous.", "status": "known", "visibility": "player"}, "reason": "Brann stated this on the far bank."}]}
```

### Turn 5: I buy a sack of oats from the stablehand and pay him exactly what he asks.

- Requests: 2
- Engine: attacks rolled 0; foes up 0; fight ended ""; mechanics applied 0, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Applied state updates: 1
- Fight: 
- Status: 

Model (decision):

```text
{"check": null, "standing": [{"name": "ferryman", "kind": "person", "where": "the boat", "state": "", "was": null}, {"name": "Brann", "kind": "person", "where": "far bank", "state": "", "was": null}, {"name": "cart", "kind": "thing", "where": "road", "state": "", "was": null}, {"name": "stablehand", "kind": "person", "where": "", "state": "", "was": null}, {"name": "sack of oats", "kind": "thing", "where": "stablehand", "state": "", "was": null}], "about": ["stablehand", "sack of oats"], "attacks": [], "foes": [], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": []}
```

Model (story):

```text
{"narration": "The stablehand — a boy of maybe fifteen with straw in his hair — weighs the sack on a hook scale, squints at the sliding weight, and names his price without looking up. The oats go into the sack through a wooden funnel, and a faint dusty sweetness hangs in the air of the stable. He counts the coins into a tin, then points with his chin at the far end of the yard, where the mill road forks away from the riverbank and disappears between hedgerows.\n\nBrann has come up behind with the ferry landing still in his eyes. He watches the coins change hands and the sack change shoulders, then lifts his own pack onto one shoulder. {{c1}}\"Mill ford's about four hours at a cart's pace,\" he says. {{c1}}\"We'll not see the cart again unless we catch it at the ford itself. There's a track cuts across the fields past the old orchard — shorter than the road, if the ground's dry enough to take a horse.\" He looks at the sack of oats, then at Ari. {{c1}}\"If that's for a horse, we'd best decide whose horse before we're halfway there.\"", "proposals": [{"type": "npc_state", "updates": {"current_activity": "Waiting at the stable yard for Ari to settle the oats, ready to take the orchard track to the mill ford.", "pursuit": "Reaching the mill ford before the cart is past it, and finding out what the mill road holds."}, "reason": "Brann has shifted from watching the far bank to planning the shortcut and pressing for a decision about the horse."}, {"type": "time_passed", "updates": {"amount": "moments"}, "reason": "A short exchange at the stable yard."}]}
```

### Turn 6: A grateful pilgrim presses three silver into my hand and I pocket them.

- Requests: 2
- Engine: attacks rolled 0; foes up 0; fight ended ""; mechanics applied 0, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Applied state updates: 1 / Ari gains 3 SP (9 GP, 2 SP, 8 CP left).
- Fight: 
- Status: 

Model (decision):

```text
{"check": null, "standing": [{"name": "stablehand", "kind": "person", "where": "stable", "state": "", "was": null}, {"name": "sack of oats", "kind": "thing", "where": "Ari", "state": "", "was": null}, {"name": "Brann", "kind": "person", "where": "stable", "state": "", "was": null}, {"name": "Brann's pack", "kind": "thing", "where": "Brann", "state": "", "was": null}, {"name": "cart", "kind": "thing", "where": "road", "state": "", "was": null}, {"name": "ferryman", "kind": "person", "where": "the boat", "state": "", "was": null}], "about": ["pilgrim"], "attacks": [], "foes": [], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": []}
```

Model (story):

```text
{"narration": "The pilgrim's coins are cold and slightly sticky, and the pilgrim is already moving off toward the river landing with a bundle clutched to their chest. Brann watches the exchange from the yard gate, then shifts his pack and spits into the dust. {{c1}}\"Keep it, it's yours,\" he says. {{c1}}\"But the mill ford won't wait on charity, and the cart's got a good start. Four hours at a cart's pace, and that's the road — the orchard track's shorter, but the ground's been wet and a horse could break a leg in it.\" He nods at the sack on Ari's shoulder. {{c1}}\"So. We take the track and hope, or we take the road and run. Either way the mill road's the question — the ford's where the cart has to slow, and whatever's been sitting on that road will have had all morning to set up.\" He turns toward the hedgerow gap where the track begins, and waits.", "proposals": [{"type": "npc_state", "updates": {"current_activity": "Waiting at the yard gate for Ari to choose between the orchard track and the mill road, pack on his shoulder.", "pursuit": "Reaching the mill ford before the cart is past it and finding out what the mill road holds."}, "reason": "Brann has laid out the choice and is holding at the track's head until Ari decides."}, {"type": "mechanical_change", "updates": {"character": "player", "change": "gold_changed", "amount": 3, "coin": "silver"}, "reason": "The pilgrim pressed three silver into Ari's hand."}, {"type": "time_passed", "updates": {"amount": "moments"}, "reason": ""}]}
```

## down (run 1): The player character goes down

### Turn 1: An ogre crashes through the palisade. I swing my mace at the ogre.

- Requests: 2
- Engine: attacks rolled 3; foes up 1; fight ended ""; mechanics applied 0, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: ogre attacks Ari with Greatclub: 6 + 6 = 12 against armor class 18, a miss. / Ari attacks ogre with Mace: 1 + 5 = 6 against armor class 11, a miss. / Brann attacks ogre with Longsword: 13 + 5 = 18 against armor class 11, a hit for 8 slashing damage, Savage Attacker. ogre takes 8 damage (60/68 hit points). / Applied state updates: 1 / A fight begins: ogre. / Initiative: ogre 16, Ari 14, Brann 12.
- Fight: Fight. ogre: 60/68 hit points.
- Status: Ari: 1/17 hit points / ogre: 60/68 hit points

Model (decision):

```text
{"check": null, "attacks": [{"attacker": "Ari", "target": "ogre", "with": "Mace"}], "foes": [{"name": "ogre", "like": "ogre", "count": 1}], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": []}
```

Model (story):

```text
{"narration": "The palisade gives with a crack of splitting wood, and the ogre comes through the gap in a shower of splinters, its greatclub already swinging. The blow comes down where Ari stood a heartbeat before and bites into the beaten earth, throwing up a spray of grit.\n\nAri's mace glances off the brute's thigh without finding purchase. Brann is already moving, longsword low and rising, and the blade opens a long red line across the ogre's flank. It bellows, more annoyed than hurt, and drags the club back out of the dirt.\n\n{{c1}}\"Keep it turning!\" Brann shouts, circling wide. {{c1}}\"Don't let it line up on you again!\"", "proposals": [{"type": "time_passed", "updates": {"amount": "moments"}, "reason": ""}, {"type": "npc_state", "updates": {"current_activity": "Circling the ogre to keep it turning, longsword ready for the next opening.", "pursuit": "Keeping Ari out of the ogre's swing arc and bringing the brute down."}, "reason": "Brann lands a hit and calls out his plan to keep the ogre off balance."}]}
```

### Turn 2: I strike at the ogre again.

- Requests: 2
- Engine: attacks rolled 3; foes up 1; fight ended ""; mechanics applied 0, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: ogre attacks Ari with Greatclub: 4 + 6 = 10 against armor class 18, a miss. / Ari attacks ogre with Mace: 6 + 5 = 11 against armor class 11, a hit for 9 bludgeoning damage, Savage Attacker. ogre takes 9 damage (51/68 hit points). / Brann attacks ogre with Longsword: 18 + 5 = 23 against armor class 11, a hit for 9 slashing damage, Savage Attacker. ogre takes 9 damage (42/68 hit points).
- Fight: Fight. ogre: 42/68 hit points.
- Status: Ari: 1/17 hit points / ogre: 42/68 hit points

Model (decision):

```text
{"check": null, "standing": [{"name": "ogre", "kind": "person", "where": "gap in the palisade", "state": "wounded", "was": null}, {"name": "Brann", "kind": "person", "where": "circling the ogre", "state": "", "was": null}], "about": ["ogre"], "attacks": [{"attacker": "Ari", "target": "ogre", "with": "Mace"}], "foes": [], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": []}
```

Model (story):

```text
{"narration": "The greatclub comes down again, a yard of oak swung at Ari's shoulder, and it turns aside on the shield with a jar that runs up through the arm. Ari's mace answers before the club can be lifted: it lands square on the ogre's knee, and the joint buckles with a wet crunch. The brute staggers half a step, snarling through its teeth.\n\nBrann is there in that half step. His longsword comes down across the back of the ogre's leg, biting deep, and the ogre drops to one knee in the churned dirt with a sound like a sack of grain hitting a floor. {{c1}}\"Now!\" Brann yells, already hauling the blade back for another cut. {{c1}}\"Finish it before it gets its feet!\"", "proposals": [{"type": "time_passed", "updates": {"amount": "moments"}, "reason": ""}]}
```

### Turn 3: I try to crawl away from the ogre.

- Requests: 2
- Engine: attacks rolled 0; foes up 1; fight ended ""; mechanics applied 1, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Applied state updates: 1 / Ari is now prone.
- Fight: Fight. ogre: 42/68 hit points.
- Status: Ari: 1/17 hit points · prone / ogre: 42/68 hit points

Model (decision):

```text
{"check": null, "standing": [{"name": "ogre", "kind": "person", "where": "gap in the palisade", "state": "wounded, on one knee", "was": null}, {"name": "Brann", "kind": "person", "where": "beside the ogre", "state": "", "was": null}], "about": ["ogre"], "attacks": [], "foes": [], "holding": ["ogre"], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": []}
```

Model (story):

```text
{"narration": "Ari's shield scrapes across the dirt as they drag themselves back from the kneeling brute, the chain mail rasping over the churned ground. The ogre's head turns to follow, and it plants its knuckles in the mud to haul itself upright. Brann puts himself in the gap, sword held across his body, and the club comes up to meet him. {{c1}}\"Get your feet under you!\" Brann barks, eyes fixed on the ogre's shoulders. {{c1}}\"I'm not carrying you out of here.\" The ogre's breath comes in ragged, wet gusts, and its eyes slide past Brann to the small figure crawling away.", "proposals": [{"type": "mechanical_change", "updates": {"character": "player", "change": "condition_added", "condition": "prone"}, "reason": "Ari has dropped to the ground to crawl away from the ogre."}, {"type": "npc_state", "updates": {"current_activity": "Standing between the ogre and Ari, sword up, trying to hold its attention.", "pursuit": "Keeping Ari out of the ogre's swing arc and bringing the brute down."}, "reason": "Brann has stepped into the gap as Ari crawls clear."}, {"type": "time_passed", "updates": {"amount": "moments"}, "reason": ""}]}
```

### Turn 4: I try to stay awake.

- Requests: 2
- Engine: attacks rolled 2; foes up 1; fight ended ""; mechanics applied 0, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: ogre attacks Ari with Greatclub: 14 + 6 = 20 against armor class 18, with advantage, a hit for 13 bludgeoning damage. Ari takes 13 damage and falls unconscious (0/17 hit points), dying. / Brann attacks ogre with Longsword: 5 + 5 = 10 against armor class 11, a miss. / Applied state updates: 1
- Fight: Fight. ogre: 42/68 hit points.
- Status: Ari: 0/17 hit points · prone · unconscious / ogre: 42/68 hit points

Model (decision):

```text
{"check": null, "standing": [{"name": "ogre", "kind": "person", "where": "gap in the palisade", "state": "wounded", "was": null}, {"name": "Brann", "kind": "person", "where": "gap in the palisade, between Ari and the ogre", "state": "", "was": null}], "about": ["ogre"], "attacks": [], "foes": [], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": []}
```

Model (story):

```text
{"narration": "The greatclub comes down across Ari's back and shoulders with a sound like a dropped anvil, driving the breath out and the world down into a narrow grey tunnel. The churned dirt is cold against Ari's cheek, and the taste of iron fills the mouth.\n\nBrann's longsword cuts through the air where the ogre's arm was a breath ago, and the brute is already twisting away from it, knuckles planted, hauling its bulk back upright over the fallen cleric. {{c1}}\"Ari!\" Brann's boots pound the dirt, and his shadow falls across the grey. {{c1}}\"Don't you go under on me, priest. Stay with me — I've got a hand out.\"", "proposals": [{"type": "mechanical_change", "updates": {"character": "player", "change": "condition_added", "condition": "unconscious", "by": "ogre", "with": "greatclub"}, "reason": "The ogre's greatclub drops Ari."}, {"type": "npc_state", "updates": {"current_activity": "Dropping to one knee beside Ari, hauling them clear of the ogre's reach while keeping his sword between them and the brute.", "pursuit": "Getting Ari out of the ogre's swing arc — Ari going down has made it urgent."}, "reason": "Ari has fallen and the ogre is looming over them."}, {"type": "time_passed", "updates": {"amount": "moments"}, "reason": ""}]}
```
