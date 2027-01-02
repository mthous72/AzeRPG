# D&D 5e fight playtest (#1109): deepseek/deepseek-v4.1-flash-1214

Each scenario is its own campaign, through DirectTurnProvider. Cost reported: $0.0188.

## one (run 1): A fight with one foe

### Turn 1: On the forest road a lone bandit steps out with a drawn scimitar and demands our purses. I swing my mace at him.

- Requests: 2
- Engine: attacks rolled 3; foes up 0; fight ended "no foe left"; mechanics applied 0, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Brann attacks bandit with Longsword: 16 + 5 = 21 against armor class 12, a hit for 6 slashing damage, Savage Attacker. bandit takes 6 damage (5/11 hit points). / bandit attacks Brann with Light Crossbow: 11 + 3 = 14 against armor class 16, a miss. / Ari attacks bandit with Mace: 14 + 5 = 19 against armor class 12, a hit for 8 bludgeoning damage, Savage Attacker. bandit takes 8 damage and dies. / Applied state updates: 1 / Ari gains 3 SP (12 GP, 3 SP). / A fight begins: bandit. / The fight is over.
- Fight: Fight. bandit: dead. Morale: bandit 13 + 0 = 13 against 10, stays. Over: no foe left.
- Status: 

Model (decision):

```text
{"check": null, "attacks": [{"attacker": "Ari", "target": "bandit", "with": "Mace"}], "foes": [{"name": "bandit", "like": "bandit", "count": 1}], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": []}
```

Model (story):

```text
{"narration": "The mace catches the bandit across the ribs, and he folds over it with a grunt, the scimitar dropping from his hand into the leaf litter. Brann's longsword was already coming down — he'd stepped in from the side the moment the scimitar showed, and the blade opened the bandit's shoulder before the man could bring up the light crossbow he'd had tucked behind his back. The bolt flew wide, hissing past Brann's ear into the trees, and then Ari's mace came down a second time and the bandit went down with it and did not get up.\n\nThe forest road goes quiet again, save for the wind in the pines and a jay scolding from somewhere above. Brann nudges the body with his boot, then crouches and turns out the man's belt pouch. {{c1}}\"Three silver, and not a copper more,\"{{/c1}} he says, weighing them in his palm. {{c1}}\"Poor enough to be desperate. That's the worst kind to meet on this road.\"{{/c1}} He pockets the coins and looks up the road ahead, where it bends out of sight between the trunks." ,"proposals":[{"reason":"The bandit has fallen and the fight is over.","type":"fight","updates":{"change":"ended"}},{"reason":"The skirmish itself took only a few moments.","type":"time_passed","updates":{"amount":"moments"}},{"reason":"Brann was struck at but not hurt, and now weighs the meaning of a poorly armed bandit on the Pilgrim Road.","type":"npc_state","updates":{"current_activity":"Standing watch on the road ahead, alert for more trouble.","pursuit":"Getting the relic safely along the Pilgrim Road.","emotions":{"wary":0.4}}}]}
```

### Turn 2: I strike the bandit again with my mace.

- Requests: 2
- Engine: attacks rolled 3; foes up 0; fight ended "no foe left"; mechanics applied 0, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: bandit attacks Ari with Light Crossbow: 6 + 3 = 9 against armor class 18, a miss. / Ari attacks bandit with Mace: 9 + 5 = 14 against armor class 12, a hit for 5 bludgeoning damage, Savage Attacker. bandit takes 5 damage (6/11 hit points). / Brann attacks bandit with Longsword: 7 + 5 = 12 against armor class 12, a hit for 10 slashing damage, Savage Attacker. bandit takes 10 damage and dies. / Applied state updates: 1 / Ari gains 5 SP (12 GP, 8 SP). / A fight begins: bandit. / The fight is over. / Brann remembers: A lone bandit ambushed them on the forest road; Ari's mace and Brann's longsword killed him. Five silver and a light...
- Fight: Fight. bandit: dead. Over: no foe left.
- Status: 

Model (decision):

```text
{"check": null, "attacks": [{"attacker": "Ari", "target": "bandit", "with": "Mace"}], "foes": [{"name": "bandit", "like": "bandit", "count": 1}], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": [], "standing": [{"name": "bandit", "kind": "person", "where": "forest road", "state": "dead", "was": null}, {"name": "Brann", "kind": "person", "where": "forest road", "state": "", "was": null}, {"name": "scimitar", "kind": "thing", "where": "leaf litter", "state": "", "was": null}, {"name": "light crossbow", "kind": "thing", "where": "bandit", "state": "", "was": null}, {"name": "belt pouch", "kind": "thing", "where": "Brann", "state": "empty", "was": null}], "about": ["bandit", "Mace"]}
```

Model (story):

```text
{"narration": "The mace comes down on the bandit's chest with a sound like a dropped sack, and the man's breath leaves him in a long, rattling sigh. He does not move again. Brann's blade had already finished the matter — the longsword had opened the shoulder and the man had folded to the leaf litter before the second blow landed, and now it lands on a body that has nothing left to give.\n\nBrann wipes his sword on the moss at the roadside and sheathes it. He crouches again and goes through the dead man's belt pouch properly this time, then the seams of his jerkin. {{c1}}\"Five silver,\"{{/c1}} he says, and holds them out flat on his palm for Ari to see before dropping them into his own pouch with the rest. {{c1}}\"And a crossbow that's worth more than he was. Take it or leave it in the dirt.\"{{/c1}} He straightens, and his eyes go back to the bend in the road, where the pines close in and the track disappears. {{c1}}\"A man alone doesn't set up an ambush on the Pilgrim Road. Not unless there's a reason he thinks the pickings are worth it.\"{{/c1}}", "proposals": [{"type": "time_passed", "updates": {"amount": "moments"}, "reason": ""}, {"type": "memory", "updates": {"character": "Brann", "content": "A lone bandit ambushed them on the forest road; Ari's mace and Brann's longsword killed him. Five silver and a light crossbow were recovered.", "visibility": "player", "importance": 0.6}, "reason": "The fight and its spoils are a lasting event for Brann."}, {"type": "npc_state", "updates": {"emotions": {"wary": 0.7}, "current_activity": "Watching the bend in the road, expecting the bandit was not working alone.", "pursuit": "Getting the relic safely along the Pilgrim Road; a lone ambusher on this stretch makes him suspect worse ahead."}, "reason": "Brann's suspicion deepens after the ambush."}]}
```

### Turn 3: I keep fighting until he is down, bringing my mace round at his knees.

- Requests: 2
- Engine: attacks rolled 0; foes up 0; fight ended ""; mechanics applied 1, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Applied state updates: 1 / Ari gets light crossbow. / Brann remembers: The dead bandit on the forest road was a lone scout with no markings; Brann expects a larger party ahead on the Pilgr...
- Fight: 
- Status: 

Model (decision):

```text
{"check": null, "attacks": [{"attacker": "Ari", "target": "bandit", "with": "Mace"}], "foes": [], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": [], "standing": [{"name": "bandit", "kind": "person", "where": "forest road", "state": "dead", "was": null}, {"name": "Brann", "kind": "person", "where": "forest road", "state": "", "was": null}, {"name": "scimitar", "kind": "thing", "where": "leaf litter", "state": "", "was": null}, {"name": "light crossbow", "kind": "thing", "where": "bandit", "state": "", "was": null}, {"name": "belt pouch", "kind": "thing", "where": "Brann", "state": "", "was": null}], "about": ["bandit"]}
```

Model (story):

```text
{"narration": "The mace swings through empty air at knee height — the bandit is already down and lying still, and the blow only stirs the leaf litter beside his boot. Brann has the light crossbow in one hand, thumb testing the string, and he holds it out toward Ari. {{c1}}\"He's done. Nothing left to swing at.\"{{/c1}} He crouches by the body again and turns the man's wrist over, then the collar of his jerkin, looking for a mark. {{c1}}\"No band, no charm, no sign he belongs to anyone. A man with a crossbow and five silver, sitting on the Pilgrim Road alone.\"{{/c1}} He straightens and looks past Ari at the bend where the track vanishes into the pines. {{c1}}\"That's not a thief. That's a scout who got impatient. Somebody's ahead of us, and they'll be wanting to know why he didn't come back.\"{{/c1}}", "proposals": [{"reason": "Brann has read the ambush as a scout's work and now expects a larger group ahead on the road.", "type": "npc_state", "updates": {"emotions": {"wary": 0.85}, "current_activity": "Watching the bend in the road for signs of the bandit's companions and weighing whether to push on or turn back.", "pursuit": "Getting the relic safely along the Pilgrim Road; the dead man reads as a scout, so he now expects a larger party ahead."}}, {"reason": "Brann names the dead man as a scout and concludes a larger group is ahead.", "type": "memory", "updates": {"character": "Brann", "content": "The dead bandit on the forest road was a lone scout with no markings; Brann expects a larger party ahead on the Pilgrim Road.", "visibility": "player", "importance": 0.7}}, {"reason": "Brann offers the light crossbow to Ari.", "type": "mechanical_change", "updates": {"change": "item_gained", "item": "light crossbow", "amount": 1}}, {"reason": "A few moments of checking the body and the road.", "type": "time_passed", "updates": {"amount": "moments"}}]}
```

### Turn 4: I swing once more at the bandit, if he is still standing.

- Requests: 2
- Engine: attacks rolled 0; foes up 0; fight ended ""; mechanics applied 0, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Applied state updates: 1 / Brann remembers: At the bend of the forest road there are several sets of prints and a drag rut leading into the trees; a bandit camp...
- Fight: 
- Status: 

Model (decision):

```text
{"check": null, "attacks": [], "foes": [], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": [], "standing": [{"name": "bandit", "kind": "person", "where": "forest road", "state": "dead", "was": null}, {"name": "Brann", "kind": "person", "where": "forest road", "state": "", "was": null}, {"name": "light crossbow", "kind": "thing", "where": "Brann", "state": "", "was": null}, {"name": "scimitar", "kind": "thing", "where": "leaf litter", "state": "", "was": null}, {"name": "belt pouch", "kind": "thing", "where": "Brann", "state": "", "was": null}], "about": ["bandit"]}
```

Model (story):

```text
{"narration": "The mace sweeps down through the space where the bandit was standing, and finds only the cold ground — the man has not moved since he fell, and the blow lands on his boot with a dull thud that stirs nothing but dust. Brann has already turned away from the body, the light crossbow slung over his shoulder, and he is looking up the track where it curves into the pines. {{c1}}\"Save your arm,\"{{/c1}} he says without turning around. {{c1}}\"We'll need it before this road is done.\"{{/c1}}\n\nHe sets off along the verge, boots crunching on pine needles, and stops a dozen paces on where the track bends. The ground here is churned — more than one set of prints, and a rut where something heavy was dragged off into the trees. {{c1}}\"Camp,\"{{/c1}} he says, low. {{c1}}\"Not far. They'll have heard him shout.\"{{/c1}}", "proposals": [{"reason": "The events of this exchange took only a few moments.", "type": "time_passed", "updates": {"amount": "moments"}}, {"reason": "Brann has read the churned ground and expects the bandit camp close ahead.", "type": "npc_state", "updates": {"current_activity": "Following the churned tracks toward the bandit camp off the road.", "pursuit": "Getting the relic safely along the Pilgrim Road; the camp tracks confirm a larger party nearby.", "emotions": {"wary": 0.9}}}, {"reason": "Brann found signs of a camp and a dragged load off the road.", "type": "memory", "updates": {"character": "Brann", "content": "At the bend of the forest road there are several sets of prints and a drag rut leading into the trees; a bandit camp lies close ahead.", "visibility": "player", "importance": 0.7}}]}
```

## group (run 1): A group and a companion, with a save spell

### Turn 1: Three goblins burst from the bracken with blades out. Brann and I fight them; I cast Sacred Flame on the nearest goblin.

- Requests: 2
- Engine: attacks rolled 5; foes up 3; fight ended ""; mechanics applied 1, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: goblin 1 attacks Brann with Scimitar: 13 + 4 = 17 against armor class 16, a hit for 3 slashing damage. Brann takes 3 damage (17/20 hit points). / goblin 2 attacks Brann with Scimitar: 14 + 4 = 18 against armor class 16, a hit for 8 slashing damage. Brann takes 8 damage (9/20 hit points). / goblin 3 attacks Brann with Scimitar: 18 + 4 = 22 against armor class 16, a hit for 8 slashing damage. Brann takes 8 damage (1/20 hit points). / Brann attacks goblin 1 with Longsword: 18 + 5 = 23 against armor class 15, a hit for 8 slashing damage, Savage Attacker. goblin 1 takes 8 damage (2/10 hit points). / Ari attacks goblin 1 with Sacred Flame: dexterity save 14 + 2 = 16 against 12, saved. No damage. / Ari spends a level 1 spell slot (2 of 3 left). / A fight begins: goblin 1, goblin 2, goblin 3. / Initiative: goblin 1 17, goblin 2 17, goblin 3 17, Brann 12, Ari 4.
- Fight: Fight. goblin 1: 2/10 hit points; goblin 2: 10/10 hit points; goblin 3: 10/10 hit points.
- Status: Brann: 1/20 hit points / goblin 1: 2/10 hit points / goblin 2: 10/10 hit points / goblin 3: 10/10 hit points

Model (decision):

```text
{"check": null, "attacks": [{"attacker": "Ari", "target": "goblin", "with": "Sacred Flame"}, {"attacker": "Brann", "target": "goblin", "with": "Longsword"}], "foes": [{"name": "goblin", "like": "goblin", "count": 3}], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": []}
```

Model (story):

```text
{"narration": "The nearest goblin twists aside as the holy light flares around it, the flame guttering out against the bracken without catching. Then the other two are on Brann at once — one blade opens a shallow line across his forearm, and the next two come in fast and low, one glancing off his mail and the last biting deep into his side. He staggers, breath ragged, but his longsword comes around in a wide, furious arc that hacks into the first goblin's shoulder and drops it hard onto one knee, blood darkening its leathers.\n\n{{c1}}\"Stay — stay up,\" Brann grunts, planting his boots, though his shield arm is already trembling. The wounded goblin drags itself back toward the treeline, snarling, while the pair that cut him circle wide for another pass.", "proposals": [{"type": "mechanical_change", "updates": {"character": "npc", "change": "damage", "severity": "serious", "by": "goblin 2"}, "reason": "A goblin's scimitar lands on Brann."}, {"type": "mechanical_change", "updates": {"character": "npc", "change": "damage", "severity": "serious", "by": "goblin 3"}, "reason": "Another goblin's scimitar bites deep."}, {"type": "mechanical_change", "updates": {"character": "npc", "change": "damage", "severity": "minor", "by": "goblin 1"}, "reason": "A glancing cut from the first goblin."}, {"type": "mechanical_change", "updates": {"character": "player", "change": "resource_spent", "resource": "spell_slots_1", "amount": 1}, "reason": "Ari casts Sacred Flame."}, {"type": "time_passed", "updates": {"amount": "moments"}, "reason": ""}]}
```

### Turn 2: I cast Sacred Flame at another goblin while Brann presses the attack.

- Requests: 2
- Engine: attacks rolled 4; foes up 2; fight ended ""; mechanics applied 0, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: goblin 1 flees. / goblin 2 attacks Brann with Scimitar: 19 + 4 = 23 against armor class 16, a hit for 8 slashing damage. Brann takes 8 damage and falls unconscious (0/20 hit points). / goblin 3 attacks Ari with Scimitar: 19 + 4 = 23 against armor class 18, a hit for 8 slashing damage. Ari takes 8 damage (9/17 hit points). / Ari attacks goblin 2 with Sacred Flame: dexterity save 7 + 2 = 9 against 12, failed. 5 radiant damage. goblin 2 takes 5 damage (5/10 hit points).
- Fight: Fight. goblin 1: fled; goblin 2: 5/10 hit points; goblin 3: 10/10 hit points. Morale: goblin 1 7 - 1 = 6 against 10, flees.
- Status: Ari: 9/17 hit points / Brann: 0/20 hit points · unconscious / goblin 2: 5/10 hit points / goblin 3: 10/10 hit points

Model (decision):

```text
{"check": null, "attacks": [{"attacker": "Ari", "target": "goblin 2", "with": "Sacred Flame"}, {"attacker": "Brann", "target": "goblin 2", "with": "Longsword"}], "foes": [], "holding": ["goblin 1"], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": [], "orders": [], "standing": [{"name": "Brann", "kind": "person", "where": "", "state": "wounded", "was": null}, {"name": "goblin 1", "kind": "person", "where": "toward the treeline", "state": "wounded", "was": null}, {"name": "goblin 2", "kind": "person", "where": "", "state": "", "was": null}, {"name": "goblin 3", "kind": "person", "where": "", "state": "", "was": null}], "about": ["goblin 2", "Brann"]}
```

Model (story):

```text
{"narration": "The goblin Ari's flame found shrieks and swats at its scorched leathers, and the one behind it broke and ran for the bracken without a backward look. For a heartbeat the fight thinned — then the goblin that had been circling Brann came in low and cut across his thigh. Brann's longsword dropped from his hand, and he went down into the bracken on his side and did not move.\n\nThe third goblin had already turned on Ari, scimitar whipping in while the other was still off balance. The blade caught Ari along the ribs, a hot line of pain under the mail. Behind it, the goblin licked its teeth and looked toward the fallen guard.", "proposals": [{"type": "mechanical_change", "updates": {"character": "npc", "change": "damage", "severity": "serious", "with": "Scimitar", "by": "goblin 2"}, "reason": "The goblin's scimitar cut Brann down."}, {"type": "mechanical_change", "updates": {"character": "npc", "change": "condition_added", "condition": "unconscious", "by": "goblin 2"}, "reason": "Brann drops to 0 hit points from the scimitar hit."}, {"type": "mechanical_change", "updates": {"character": "player", "change": "damage", "severity": "serious", "with": "Scimitar", "by": "goblin 3"}, "reason": "The third goblin's scimitar struck Ari."}, {"type": "mechanical_change", "updates": {"character": "goblin 2", "change": "damage", "severity": "minor", "with": "Sacred Flame", "by": "Ari"}, "reason": "Sacred Flame burned the goblin."}, {"type": "time_passed", "updates": {"amount": "moments"}, "reason": ""}]}
```

### Turn 3: I shout at the goblins to run while they still can, and hold my shield up.

- Requests: 2
- Engine: attacks rolled 2; foes up 2; fight ended ""; mechanics applied 0, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: goblin 2 attacks Ari with Scimitar: 17 + 4 = 21 against armor class 18, a hit for 5 slashing damage. Ari takes 5 damage (4/17 hit points). / goblin 3 attacks Ari with Scimitar: 7 + 4 = 11 against armor class 18, a miss.
- Fight: Fight. goblin 1: fled; goblin 2: 5/10 hit points; goblin 3: 10/10 hit points.
- Status: Ari: 4/17 hit points / Brann: 0/20 hit points · unconscious / goblin 2: 5/10 hit points / goblin 3: 10/10 hit points

Model (decision):

```text
{"check": null, "standing": [{"name": "Brann", "kind": "person", "where": "in the bracken", "state": "unconscious", "was": null}, {"name": "goblin 1", "kind": "person", "where": "toward the treeline", "state": "wounded", "was": null}, {"name": "goblin 2", "kind": "person", "where": "", "state": "wounded", "was": null}, {"name": "goblin 3", "kind": "person", "where": "", "state": "", "was": null}, {"name": "Brann's longsword", "kind": "thing", "where": "in the bracken", "state": "", "was": null}], "about": ["goblin 2", "goblin 3", "Brann"], "attacks": [], "foes": [], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null}
```

Model (story):

```text
{"narration": "The smaller goblin's scimitar slips past the rim of Ari's shield and bites into the ribs, the mail beneath it suddenly warm and wet. The other goblin swings wide and the blade skids off the shield's face with a jarring clang. Neither of them runs. The wounded one bares its teeth in a grin that has no fear in it, and the one that missed plants its feet and barks something short and ugly at its companion.\n\nBehind them, in the bracken, Brann's breath comes in a slow, wet rattle and does not stop.", "proposals": [{"type": "mechanical_change", "updates": {"character": "player", "change": "damage", "severity": "serious", "by": "goblin 2"}, "reason": "Goblin 2's scimitar hit Ari"}, {"type": "time_passed", "updates": {"amount": "moments"}, "reason": ""}]}
```

### Turn 4: I strike the closest goblin with my mace.

- Requests: 2
- Engine: attacks rolled 2; foes up 2; fight ended ""; mechanics applied 0, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: goblin 2 attacks Ari with Scimitar: 6 + 4 = 10 against armor class 18, a miss. / goblin 3 attacks Ari with Scimitar: 20 + 4 = 24 against armor class 18, a critical hit for 10 slashing damage. Ari takes 10 damage and falls unconscious (0/17 hit points), dying.
- Fight: Fight. goblin 1: fled; goblin 2: 5/10 hit points; goblin 3: 10/10 hit points.
- Status: Ari: 0/17 hit points · unconscious / Brann: 0/20 hit points · unconscious / goblin 2: 5/10 hit points / goblin 3: 10/10 hit points

Model (decision):

```text
{"check": null, "standing": [{"name": "goblin 1", "kind": "person", "where": "toward the treeline", "state": "wounded"}, {"name": "Brann", "kind": "person", "where": "in the bracken", "state": "unconscious"}, {"name": "goblin 2", "kind": "person", "where": "", "state": "wounded"}, {"name": "goblin 3", "kind": "person", "where": "", "state": ""}, {"name": "Brann's longsword", "kind": "thing", "where": "in the bracken", "state": ""}], "about": ["goblin 2"], "attacks": [{"attacker": "Ari", "target": "goblin 2", "with": "Mace"}], "foes": [], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null}
```

Model (story):

```text
{"narration": "The mace comes down on the wounded goblin's shoulder and it folds with a yelp, scuttling backward on its heels out of reach. Its companion doesn't wait — it ducks under Ari's guard and the scimitar bites deep between the ribs, the mail giving way with a sound like tearing cloth. Ari's knees go out from under them, and the bracken is cold and sharp against their cheek.\n\nOne goblin's blade whistles past where Ari had been standing a moment before and chops empty air. The other stands over the fallen cleric, breathing hard, scimitar hanging loose, and looks toward Brann's still shape in the bracken. {{?}}\"Two,\" it says, and spits.", "proposals": [{"type": "mechanical_change", "updates": {"character": "player", "change": "damage", "severity": "serious", "with": "scimitar", "by": "goblin 3"}, "reason": "goblin 3's critical scimitar hit drops Ari to 0 hit points"}, {"type": "mechanical_change", "updates": {"character": "player", "change": "condition_added", "condition": "unconscious", "from": "goblin 3's scimitar", "lasts": "removed"}, "reason": "Ari falls unconscious at 0 hit points"}, {"type": "time_passed", "updates": {"amount": "moments"}, "reason": ""}]}
```

## heal (run 1): A healing spell, and a potion

### Turn 1: I kneel behind the cart, out of danger, and cast Cure Wounds on myself.

- Requests: 2
- Engine: attacks rolled 0; foes up 0; fight ended ""; mechanics applied 2, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Applied state updates: 1 / Ari recovers 13 hit points (16/17). / Ari spends a level 1 spell slot. / Ari spends a level 1 spell slot (1 of 3 left).
- Fight: 
- Status: Ari: 16/17 hit points

Model (decision):

```text
{"check": null, "attacks": [], "foes": [], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": []}
```

Model (story):

```text
{"narration": "The warmth of the prayer spreads through Ari's chest and out along the ribs where the arrow had gone in, closing the wound to a dull ache. Behind the cart, the wheel's shadow hides most of the road, but the hoofbeats have stopped, and the dust hangs low and still.\n\n{{c1}}\"They've pulled back to the treeline,\" Brann said, his voice low over the cart's edge. His longsword was still bare, resting against his shoulder. \"Two of them, maybe three. They didn't like the look of the road once the sun got high.\" He spat into the dust. \"Or they're waiting for us to get tired.\"", "proposals": [{"type": "mechanical_change", "updates": {"character": "player", "change": "healing", "with": "Cure Wounds", "by": "Ari"}, "reason": "Ari cast Cure Wounds on himself behind the cart."}, {"type": "mechanical_change", "updates": {"character": "player", "change": "resource_spent", "resource": "spell_slots_1", "amount": 1}, "reason": "Cure Wounds is a level 1 spell."}, {"type": "npc_state", "updates": {"current_activity": "Watching the treeline with his sword drawn, weighing whether the attackers will return.", "pursuit": "Getting the relic and Ari safely along the Pilgrim Road; the ambush has made the road feel less safe."}, "reason": "Brann stays alert after the ambush and is trying to keep the escort moving safely."}, {"type": "time_passed", "updates": {"amount": "moments"}, "reason": ""}]}
```

### Turn 2: I drink my Potion of Healing.

- Requests: 2
- Engine: attacks rolled 0; foes up 0; fight ended ""; mechanics applied 1, refused 1; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Applied state updates: 1 / Ari uses Potion of Healing. / Brann remembers: The ambushers pulled back to the treeline rather than press the attack, and may be waiting for dusk.
- Fight: 
- Status: Ari: 16/17 hit points

Model (decision):

```text
{"check": null, "standing": [{"name": "Brann", "kind": "person", "where": "behind the cart", "state": "", "was": null}, {"name": "archers", "kind": "person", "where": "treeline", "state": "", "was": null}], "about": ["Potion of Healing"], "attacks": [], "foes": [], "holding": [], "cover": {"Ari": "three-quarters"}, "long_range": [], "gear": [], "hazard": null, "powers": []}
```

Model (story):

```text
{"narration": "The vial's glass is cool against Ari's palm, and the cordial goes down sharp and herb-bitter, like crushed leaves and iron. The ache beneath Ari's ribs fades to almost nothing, and the breath comes easier.\n\nBrann had not looked away from the trees the whole time. {{c1}}\"Keep it low,\" he said, nodding at the empty vial. \"Whoever they were, they'll have heard the horse go quiet. They'll be counting the hours till dusk.\" He shifted his grip on the longsword, thumb rubbing the worn leather. {{c1}}\"We can sit here and let them work up their nerve, or we can put the cart between us and that ridge and be at the waystone before the sun drops. Your call, priest. I'm just the sword.\"", "proposals": [{"type": "mechanical_change", "updates": {"character": "player", "change": "item_used", "item": "Potion of Healing"}, "reason": "Ari drank the Potion of Healing."}, {"type": "mechanical_change", "updates": {"character": "player", "change": "healing", "with": "Potion of Healing", "by": "Ari"}, "reason": "The Potion of Healing restores Ari's wounds."}, {"type": "npc_state", "updates": {"current_activity": "Keeping watch on the treeline while waiting for Ari to decide whether to move on or hold position.", "pursuit": "Getting the relic and Ari safely along the Pilgrim Road; the riders' withdrawal has left him uneasy about dusk."}, "reason": "Brann has laid out the choice of moving or holding and is waiting on Ari's decision."}, {"type": "memory", "updates": {"character": "Brann", "content": "The ambushers pulled back to the treeline rather than press the attack, and may be waiting for dusk.", "visibility": "player", "importance": 0.5}, "reason": "Brann observed the riders withdraw and expects them to return."}, {"type": "time_passed", "updates": {"amount": "moments"}, "reason": "Drinking a potion and a short exchange."}]}
```

### Turn 3: I cast Healing Word on Brann to close the cut on his arm.

- Requests: 2
- Engine: attacks rolled 0; foes up 0; fight ended ""; mechanics applied 1, refused 1; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Applied state updates: 1 / Ari spends a level 1 spell slot (0 of 3 left).
- Fight: 
- Status: Ari: 16/17 hit points

Model (decision):

```text
{"check": null, "standing": [{"name": "Brann", "kind": "person", "where": "behind the cart", "state": "cut on arm", "was": null}], "about": ["Brann"], "attacks": [], "foes": [], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": []}
```

Model (story):

```text
{"narration": "The word of healing settles over Brann's forearm, and the long red line the arrow left closes to a pale seam, the blood drying at its edges. He flexes the hand, testing it, then lets the sword rest fully against his shoulder. {{c1}}\"Well. That's a neat trick for a road like this,\" he said, and the flatness in his voice had gone out of it. He rolled his sleeve back down over the seam and looked once more at the treeline, where the shadows were already stretching across the ruts. {{c1}}\"Dusk comes early down that ridge. We've got the relic and you and me, and I mean to have all three at the waystone before the light's gone — sitting here while those riders count the hours is how a man loses the road.\" He stooped and took up the cart's traces. {{c1}}\"So. Do we move?\"", "proposals": [{"type": "npc_state", "updates": {"current_activity": "Holding the cart's traces, ready to move the moment Ari gives the word.", "pursuit": "Getting the relic and Ari along the Pilgrim Road to the waystone before dusk; the riders' withdrawal has made the daylight feel short."}, "reason": "Brann's arm is healed and he pushes for moving on before dusk."}, {"type": "mechanical_change", "updates": {"character": "npc", "change": "healing", "with": "Healing Word", "by": "Ari"}, "reason": "Ari cast Healing Word on Brann."}, {"type": "mechanical_change", "updates": {"character": "player", "change": "resource_spent", "resource": "spell_slots_1", "amount": 1}, "reason": "Ari cast a level 1 spell."}, {"type": "time_passed", "updates": {"amount": "moments"}, "reason": ""}]}
```

## trap (run 1): A trap

### Turn 1: In the old crypt I step onto a sunken flagstone, and darts fire from the walls before I can get clear.

- Requests: 2
- Engine: attacks rolled 0; foes up 0; fight ended ""; mechanics applied 0, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Dexterity saving throw: d20 5 = 5 against 15. Failure. / dart trap goes off: 9 damage. Ari takes 9 damage (8/17 hit points). / New place: Old Crypt
- Fight: 
- Status: Ari: 8/17 hit points

Model (decision):

```text
{"check": null, "attacks": [], "foes": [], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": {"name": "dart trap", "how": "triggers", "ability": "dexterity", "difficulty": "moderate", "severity": "serious", "character": "Ari"}, "powers": []}
```

Model (story):

```text
{"narration": "The flagstone drops with a dry click, and the walls answer — a dozen small holes opening in the old mortar, a whisper of air, then the flat smack of iron against chain mail. One dart finds the gap at Ari's shoulder and bites deep; the others skitter across the floor and into the dark. The stone settles back into place with a puff of dust that smells of rust and old bone.\n\nBrann is already moving, longsword out, boots loud on the flagstones. {{c1}}\"Hold still. Let me see that.\" He crouches, tilts his head toward the wall where the holes are, and counts them under his breath. {{c1}}\"There's more of these in the floor ahead. Someone built this to keep people out, and I'd wager they didn't stop at darts.\"", "proposals": [{"type": "time_passed", "updates": {"amount": "moments"}, "reason": ""}, {"type": "location", "updates": {"name": "Old Crypt", "kind": "building", "building_type": "crypt", "description": "A sunken stone crypt beneath the Pilgrim Road, its flagstones rigged with dart traps.", "visibility": "player", "discovery": "visited"}, "reason": "Ari and Brann are inside the trapped crypt."}]}
```

### Turn 2: I check myself over and pull the darts out.

- Requests: 2
- Engine: attacks rolled 0; foes up 0; fight ended ""; mechanics applied 0, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Applied state updates: 1
- Fight: 
- Status: Ari: 8/17 hit points

Model (decision):

```text
{"check": null, "standing": [{"name": "Brann", "kind": "person", "where": "crouched beside Ari", "state": "", "was": null}, {"name": "dart holes", "kind": "thing", "where": "the wall", "state": "open", "was": null}], "about": ["Brann"], "attacks": [], "foes": [], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": []}
```

Model (story):

```text
{"narration": "The dart comes free with a wet tug, its tip dark and its shaft cold in Ari's fingers. The wound beneath it is a neat puncture, already closing around a slow bead of blood. A second dart, lodged in the mail at Ari's ribs, slides out without having broken the skin.\n\nBrann takes one of the shafts from Ari's hand and turns it in the torchlight, thumb testing the point. {{c1}}\"Old iron. Not rusted through, though, so it's been kept.\" He drops it and straightens, looking down the length of the crypt where the flagstones run on into shadow. {{c1}}\"Whatever's worth guarding down here, someone's still guarding it.\" He sets his boot heel on the edge of the sunken stone and presses, gently, listening.", "proposals": [{"type": "time_passed", "updates": {"amount": "moments"}, "reason": ""}, {"type": "npc_state", "updates": {"current_activity": "Testing the sunken flagstone and reading the floor ahead for the next trap", "pursuit": "Getting Ari and himself down the crypt without another dart in them"}, "reason": "Brann has taken the dart and turned his attention to the rigged floor."}]}
```

## rest (run 1): A short and a long rest

### Turn 1: We make camp under the bridge and take a short rest for an hour, and I spend a hit die binding my wounds.

- Requests: 2
- Engine: attacks rolled 0; foes up 0; fight ended ""; mechanics applied 0, refused 1; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Applied state updates: 1
- Fight: 
- Status: Ari: 3/17 hit points

Model (decision):

```text
{"check": null, "attacks": [], "foes": [], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": []}
```

Model (story):

```text
{"narration": "The bridge's underside is cool and dry, and the river mutters past the stones a few paces off. Brann sets his back to a pier and lays the longsword across his knees, eyes on the road above where the morning traffic has thinned to nothing. Ari's bandaging is done in silence, the linen pulling tight over the ribs.\n\nA cart rattles overhead, and Brann's hand closes on the sword hilt until it passes. {{c1}}\"Road's quiet,\" he said at last, not looking over. {{c1}}\"Quiet's when I start counting exits. Two ends of this bridge, and the river on one side.\" He shifted, working a knot out of his shoulder. {{c1}}\"You'll want to be moving before the sun's high. Pilgrims bunch up in the heat and make easy pickings.\"", "proposals": [{"reason": "Ari and Brann rested an hour under the bridge; Ari spent a hit die binding wounds.", "type": "time_passed", "updates": {"amount": "hour"}}, {"reason": "Ari spends one hit die to heal during the short rest.", "type": "mechanical_change", "updates": {"change": "short_rest", "amount": 1}}, {"reason": "Brann keeps watch and reads the quiet road as a threat sign.", "type": "npc_state", "updates": {"current_activity": "Keeping watch from under the bridge, counting exits and waiting for the road to fill.", "pursuit": "Getting the relic and Ari moving before the road grows crowded and dangerous."}}]}
```

### Turn 2: Night falls. Brann takes the watch and we take a long rest until dawn.

- Requests: 2
- Engine: attacks rolled 0; foes up 0; fight ended ""; mechanics applied 0, refused 1; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Applied state updates: 1
- Fight: 
- Status: Ari: 3/17 hit points

Model (decision):

```text
{"check": null, "standing": [{"name": "Brann", "kind": "person", "where": "under the bridge", "state": "", "was": null}], "about": ["Brann"], "attacks": [], "foes": [], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": []}
```

Model (story):

```text
{"narration": "The night passed in stretches of river-sound and the low creak of timber, Brann pacing the bridge's shadow with his sword bare across his forearm, stopping at each end to listen up the road. Twice he crouched still for a long while, and both times it was only a fox and then nothing at all.\n\nDawn comes grey and cold off the water. Brann has the fire down to coals and the relic's case wrapped tight in oilcloth, and he is already standing with his pack on his shoulders. {{c1}}\"Sun's up. Road'll be filling within the hour.\" He nods at the bridge's far end, where the first cart is rolling out of the mist. {{c1}}\"I'd sooner have distance on them than company.\"", "proposals": [{"type": "time_passed", "updates": {"amount": "day"}, "reason": "The characters rested through the night until dawn."}, {"type": "mechanical_change", "updates": {"change": "long_rest"}, "reason": "Ari and Brann took a long rest from nightfall until dawn."}, {"type": "npc_state", "updates": {"current_activity": "Breaking camp and getting the relic and Ari onto the road ahead of the morning traffic.", "pursuit": "Keeping the relic moving and out of reach before pilgrims crowd the road."}, "reason": "Dawn has come and Brann is ready to move."}]}
```

## loot (run 1): Treasure

### Turn 1: I lever open the iron chest in the bandits' camp and take what is inside: I count out the coins and keep them.

- Requests: 2
- Engine: attacks rolled 0; foes up 0; fight ended ""; mechanics applied 3, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Applied state updates: 1 / Ari gains 3 GP (15 GP). / Ari gains 14 SP (16 GP, 4 SP). / Ari gains 9 CP (16 GP, 4 SP, 9 CP). / New fact: The bandits' chest held a pilgrim's tithe-cloth wrapped around the coins, and a tally on the lid reading eleven gold... / Brann remembers: Ari found a pilgrim's tithe-cloth and a tally of eleven gold in the bandit chest; the band may still be near and want...
- Fight: 
- Status: 

Model (decision):

```text
{"check": null, "attacks": [], "foes": [], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": []}
```

Model (story):

```text
{"narration": "The lid gives with a shriek of rusted hinge, and the smell that comes up is old iron and damp straw. Inside, under a rag gone stiff with mildew, sits a leather pouch that clinks as Ari lifts it out. The coins spill into Ari's palm: silver, mostly, worn thin at the edges, with a scatter of copper and three gold pieces that catch the morning light. A tally scratched onto the chest's inner lid reads eleven gold in a bandit's rough hand, and the pouch holds less than half of that.\n\nBrann comes up behind with the longsword still loose in his fist, squinting at the scrap of cloth the coins were wrapped in. {{c1}}\"That's a tithe-cloth,\" he said. {{c1}}\"Pilgrims tie those round their offering before they hand it over at the shrine. Somebody on this road was relieved of it not long ago.\" He nudged the rag with the toe of his boot. {{c1}}\"Question is whether the rest of the band is still close enough to want it back.\"", "proposals": [{"reason": "Ari took the coins from the bandit chest.", "type": "mechanical_change", "updates": {"change": "gold_changed", "amount": 3, "coin": "gold"}}, {"reason": "Ari took silver from the chest.", "type": "mechanical_change", "updates": {"change": "gold_changed", "amount": 14, "coin": "silver"}}, {"reason": "Ari took copper from the chest.", "type": "mechanical_change", "updates": {"change": "gold_changed", "amount": 9, "coin": "copper"}}, {"reason": "Ari found a pilgrim's tithe-cloth in the chest, suggesting the bandits robbed a shrine-bound pilgrim.", "type": "world_fact", "updates": {"statement": "The bandits' chest held a pilgrim's tithe-cloth wrapped around the coins, and a tally on the lid reading eleven gold — far more than the pouch still held.", "status": "known", "visibility": "player"}}, {"reason": "Brann is now wary that other bandits may return for the stolen tithe.", "type": "npc_state", "updates": {"current_activity": "Watching the treeline while Ari loots the chest.", "pursuit": "Getting the relic and Ari off the road before the rest of the band returns."}}, {"reason": "Brann's suspicion of the remaining bandits.", "type": "memory", "updates": {"character": "Brann", "content": "Ari found a pilgrim's tithe-cloth and a tally of eleven gold in the bandit chest; the band may still be near and want it back.", "visibility": "player", "importance": 0.6}}, {"reason": "A few moments of rummaging in the chest.", "type": "time_passed", "updates": {"amount": "moments"}}]}
```

### Turn 2: I take the silver dagger from the chest and tuck it in my belt, and hand Brann the healing potion that was with it.

- Requests: 2
- Engine: attacks rolled 0; foes up 0; fight ended ""; mechanics applied 3, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Ari gets silver dagger. / Ari loses Potion of Healing. / Brann gets Potion of Healing.
- Fight: 
- Status: 

Model (decision):

```text
{"check": null, "standing": [{"name": "Brann", "kind": "person", "where": "behind Ari at the chest", "state": "", "was": null}, {"name": "iron chest", "kind": "thing", "where": "bandits' camp", "state": "open", "was": null}, {"name": "tithe-cloth", "kind": "thing", "where": "on the ground by the chest", "state": "", "was": null}], "about": ["silver dagger", "Brann", "healing potion"], "attacks": [], "foes": [], "holding": [], "cover": {}, "long_range": [], "gear": [{"name": "Ari", "item": "silver dagger", "on": true}, {"name": "Brann", "item": "healing potion", "on": true}], "hazard": null, "powers": []}
```

Model (story):

```text
{"narration": "Brann takes the potion and turns the little bottle over once in his palm, thumb finding the wax seal. {{c1}}\"Glass like this costs more than what was in that pouch,\" he said, and tucked it inside his mail, against his ribs. {{c1}}\"Keep the blade close. If the rest of them are camped up the slope, a dagger's worth more than a sword in the brush.\" He stepped back from the chest and swept his gaze along the treeline, where the morning light was still thin between the trunks.", "proposals": [{"type": "mechanical_change", "updates": {"character": "player", "change": "item_gained", "item": "silver dagger"}, "reason": "Ari took the silver dagger from the chest and tucked it in their belt."}, {"type": "mechanical_change", "updates": {"character": "player", "change": "item_lost", "item": "Potion of Healing"}, "reason": "Ari handed the healing potion to Brann."}, {"type": "mechanical_change", "updates": {"character": "npc", "change": "item_gained", "item": "Potion of Healing"}, "reason": "Brann received the healing potion from Ari."}, {"type": "time_passed", "updates": {"amount": "moments"}, "reason": "A brief exchange at the chest."}]}
```

### Turn 3: In the village I sell the silver dagger to the smith.

- Requests: 2
- Engine: attacks rolled 0; foes up 0; fight ended ""; mechanics applied 1, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Ari loses silver dagger.
- Fight: 
- Status: 

Model (decision):

```text
{"check": null, "standing": [{"name": "Brann", "kind": "person", "where": "by the chest, looking at the treeline", "state": "", "was": null}, {"name": "iron chest", "kind": "thing", "where": "bandits' camp", "state": "open", "was": null}, {"name": "tithe-cloth", "kind": "thing", "where": "on the ground by the chest", "state": "", "was": null}, {"name": "Potion of Healing", "kind": "thing", "where": "inside Brann's mail", "state": "", "was": null}], "about": ["silver dagger", "smith"], "attacks": [], "foes": [], "holding": [], "cover": {}, "long_range": [], "gear": [{"name": "Ari", "item": "silver dagger", "on": false}], "hazard": null, "powers": []}
```

Model (story):

```text
{"narration": "The smith's hammer stops mid-swing. He takes the dagger, turns it over twice, and runs a thumb along the fuller. {{?}}\"Bandit work, that,\" he said. \"Or a pilgrim's, once. Silver's silver.\" He counted out the coins onto the anvil's horn and pushed them across the soot. Outside the forge door, Brann stood with his back to the wall, watching the road and the treeline beyond the village roofs. When Ari came out, he pushed off the wall and fell in beside them, the relic bag slung tight at his hip. {{c1}}\"That's a good blade gone for coin,\" he said. {{c1}}\"But coin doesn't weigh anything, and it doesn't get you killed in the brush. Now the road. The band's still out there somewhere, and this village is the last stop before the pass. We don't want to be standing here when they come looking for their chest.\"", "proposals": [{"type": "mechanical_change", "updates": {"change": "item_lost", "item": "silver dagger"}, "reason": "Ari sold the dagger to the smith."}, {"type": "time_passed", "updates": {"amount": "minutes"}, "reason": "The sale and the walk out of the forge."}]}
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
{"narration": "The chest's lid gives a hand's width, then jams hard against its own warped hinge. Ari puts a shoulder into it and the iron groans, shifts, and drops back with a clang that sends a rooster somewhere in the camp shrieking. Through the gap, a heap of copper coins glints dull in the morning light, and beneath them a strip of red wax-sealed parchment. {{c1}}\"Careful with that hinge,\" Brann said, crouched by the fire pit with his longsword across his knees. \"Bandit chests are fond of a needle in the lock.\" He didn't look up, but his hand had found the grip of his blade.", "proposals": [{"type": "time_passed", "updates": {}, "reason": ""}]}
```

## haggle (run 1): Haggling, then buying anyway

### Turn 1: I haggle with the village smith over his iron dagger, then pay him for it whatever he says and take it.

- Requests: 1
- Engine: attacks rolled 0; foes up 0; fight ended ""; mechanics applied 1, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Charisma (Persuasion) check: d20 7, ability +1 = 8 against 25. Failure. / Ari gets Dagger. / Ari pays 2 GP (10 GP left).
- Fight: 
- Status: 

Model (decision):

```text
{"check":{"kind":"skill","ability":"charisma","skill":"persuasion","difficulty":"very_hard","reason":"Set by the playtest."},"attacks":[]}
```

Model (story):

```text
{"narration": "The smith turns the blade over in his thick fingers and sets it down on the anvil with a flat clack. {{?}}\"Eight silver,\" he says, not looking up. {{?}}\"That's the price. It's been the price since the forge was lit this morning, and it'll be the price at noon.\" He drags a whetstone along the edge in one long stroke, and the sound of it fills the lean-to.\n\nWhen Ari counts out the coin anyway, he sweeps it into a tin box without ceremony and pushes the dagger across the anvil, hilt first. {{?}}\"Leather sheath comes with it. Don't leave it wet in the sheath — it'll rust on you by the second day.\"", "proposals": [{"type": "mechanical_change", "updates": {"character": "player", "change": "item_gained", "item": "Dagger"}, "reason": "Ari paid the smith's asking price and took the iron dagger."}, {"type": "mechanical_change", "updates": {"character": "player", "change": "gold_changed", "amount": -8, "coin": "silver"}, "reason": "Ari paid eight silver for the dagger."}, {"type": "time_passed", "updates": {"amount": "moments"}, "reason": ""}]}
```

## gift (run 1): A check, and a gift

### Turn 1: I try to read the sky for the coming weather, and take the waterskin Brann holds out to me as a gift.

- Requests: 1
- Engine: attacks rolled 0; foes up 0; fight ended ""; mechanics applied 1, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Wisdom (Survival) check: d20 3, ability +2 = 5 against 25. Failure. / Ari gets waterskin.
- Fight: 
- Status: 

Model (decision):

```text
{"check":{"kind":"skill","ability":"wisdom","skill":"survival","difficulty":"very_hard","reason":"Set by the playtest."},"attacks":[]}
```

Model (story):

```text
{"narration": "The sky gave Ari nothing to work with. Low cloud sat flat and grey over the hills, the wind scarce enough to stir the grass, and whichever way the day's weather meant to turn, it kept it to itself.\n\nBrann's arm stayed out, the waterskin dangling from two fingers. {{c1}}\"Take it. I filled it at the last well and I can fill it again.\" He watched Ari's face a moment, then nodded at the cloud bank. {{c1}}\"That lot won't break before noon. Rain comes off the ridge after midday, if it comes at all. We want to be past the ford by then.\" He hitched his pack higher and started down the road, boots scuffing the packed dirt.", "proposals": [{"type": "mechanical_change", "updates": {"character": "player", "change": "item_gained", "item": "waterskin"}, "reason": "Brann hands Ari his filled waterskin as a gift."}, {"type": "time_passed", "updates": {"amount": "moments"}, "reason": ""}]}
```

## coins (run 1): Small change

### Turn 1: At the market stall I buy a loaf of bread for the two copper pieces the baker asks.

- Requests: 2
- Engine: attacks rolled 0; foes up 0; fight ended ""; mechanics applied 0, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Applied state updates: 1 / Ari pays 2 CP (11 GP, 9 SP, 8 CP left).
- Fight: 
- Status: 

Model (decision):

```text
{"check": null, "attacks": [], "foes": [], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": []}
```

Model (story):

```text
{"narration": "The baker, a wiry woman with flour to the elbows, takes the two coppers, counts them twice, and slides a loaf across the boards still warm enough to fog the morning air. {{?}}\"From the road, are you?\" she says, wiping her hands on her apron. \"Then you'll want it before the bell. Half the stalls pack up when the pilgrims pass through, and the other half sell out.\" Behind her, a boy is hauling a sack of meal toward the back, and the smell of it hangs thick over the square.\n\nBrann is leaning against the stall post with his longsword's pommel under one hand, watching the crowd rather than the bread. {{c1}}\"There's a knot of them by the well,\" he says, nodding toward the far side of the market. {{c1}}\"Same three since we came in. Not buying.\"", "proposals": [{"type": "npc_state", "updates": {"current_activity": "Watching the crowd and the three loiterers near the well, waiting for Ari to move on.", "pursuit": "Getting the relic and Ari safely through the market without trouble; the loiterers have made that matter more."}, "reason": "Brann has noticed suspicious figures and is now on guard."}, {"type": "time_passed", "updates": {"amount": "moments"}, "reason": "A brief purchase and exchange at the stall."}]}
```

### Turn 2: I pay the innkeeper five silver for a room and a hot supper.

- Requests: 2
- Engine: attacks rolled 0; foes up 0; fight ended ""; mechanics applied 0, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Applied state updates: 1 / Ari pays 5 SP (11 GP, 4 SP, 8 CP left). / Brann remembers: One of the three loiterers near the well keeps looking at the relic satchel. / New place: The Pilgrim's Rest
- Fight: 
- Status: 

Model (decision):

```text
{"check": null, "standing": [{"name": "baker", "kind": "person", "where": "market stall", "state": "", "was": null}, {"name": "boy", "kind": "person", "where": "back of the stall", "state": "", "was": null}, {"name": "Brann", "kind": "person", "where": "market stall post", "state": "", "was": null}, {"name": "three watchers", "kind": "person", "where": "by the well", "state": "", "was": null}, {"name": "loaf of bread", "kind": "thing", "where": "Ari", "state": "", "was": null}], "about": ["innkeeper"], "attacks": [], "foes": [], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": []}
```

Model (story):

```text
{"narration": "The baker's eyebrows go up at the silver, and she calls over her shoulder, {{?}}\"Dell! Room and board for the road-walker!\" A thin man with a ledger under his arm ducks out from the doorway behind the stall, wiping ink from his fingers. {{?}}\"Five silver, and that's supper at the bell, not before,\" he says, counting the coins into a tin and marking a line in the ledger. {{?}}\"Up the stairs, second door. Don't leave the window open, the wind comes off the moor like a knife.\"\n\nBrann straightens off the post as the coin changes hands, and his eyes are on the three by the well rather than the ledger. {{c1}}\"Second door,\" he says, low. {{c1}}\"Ground floor window, then, if they come looking. I'll take the chair by the stairs.\" He lifts his chin toward the square. {{c1}}\"They've not moved for the bread either. One of them keeps looking at the relic satchel.\"", "proposals": [{"type": "npc_state", "updates": {"emotions": {"suspicion": 0.6, "resolve": 0.5}, "current_activity": "Taking the chair by the stairs of the inn, watching the door and the three loiterers.", "pursuit": "Keeping the relic satchel and Ari out of reach of the three watchers; the coin and the upstairs room have narrowed the ground."}, "reason": "Brann has seen the watchers fix on the relic and is settling in to guard the room."}, {"type": "mechanical_change", "updates": {"character": "player", "change": "gold_changed", "amount": -5, "coin": "silver"}, "reason": "Ari paid five silver for a room and hot supper."}, {"type": "memory", "updates": {"character": "Brann", "content": "One of the three loiterers near the well keeps looking at the relic satchel.", "visibility": "player", "importance": 0.6}, "reason": "Brann noticed the watcher's attention on the relic."}, {"type": "location", "updates": {"name": "The Pilgrim's Rest", "kind": "building", "building_type": "inn", "description": "A timbered inn on the market square, kept by a thin, ledger-minded man named Dell and his baker wife. Rooms upstairs; supper served at the bell.", "discovery": "visited", "visibility": "player"}, "reason": "Ari has paid for a room and supper at this inn."}, {"type": "time_passed", "updates": {"amount": "moments"}, "reason": ""}]}
```

### Turn 3: I buy a coil of rope from the chandler for the one gold piece he asks.

- Requests: 2
- Engine: attacks rolled 0; foes up 0; fight ended ""; mechanics applied 1, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Applied state updates: 1 / Ari gets coil of hemp rope. / Ari pays 1 GP (10 GP, 4 SP, 8 CP left). / New fact: Ari bought a coil of hemp rope, forty feet, from the chandler for one gold piece.
- Fight: 
- Status: 

Model (decision):

```text
{"check": null, "standing": [{"name": "Dell", "kind": "person", "where": "market stall", "state": "", "was": null}, {"name": "baker", "kind": "person", "where": "market stall", "state": "", "was": null}, {"name": "Brann", "kind": "person", "where": "market stall post", "state": "", "was": null}, {"name": "three watchers", "kind": "person", "where": "by the well", "state": "", "was": null}, {"name": "loaf of bread", "kind": "thing", "where": "Ari", "state": "", "was": null}, {"name": "relic satchel", "kind": "thing", "where": "Ari", "state": "", "was": null}], "about": ["chandler", "coil of rope"], "attacks": [], "foes": [], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": []}
```

Model (story):

```text
{"narration": "The chandler, a stooped old man with tar under his nails, weighs the coil on his palm before he'll part with it. {{?}}\"Hemp, forty feet, good and dry,\" he says, and the gold disappears into his apron. The rope comes off the hook smelling of pitch, stiff and heavy across Ari's arm.\n\nBy the well, the three watchers have shifted. One of them has drifted from the knot and is now leaning against the corner of the chandler's own stall, close enough to hear what's said, pretending to study a rack of lanterns. Brann pushes off the post and crosses the square without hurrying, and plants himself between the man and the stall's opening, his back to Ari. {{c1}}\"You'll want to buy something or move along,\" he says, not loud. {{c1}}\"That's a chandler's stock, not a show. The relic stays with the priest, and the priest stays where I can see him, and that's how it'll be till the bell.\" The watcher's mouth works, and he doesn't move.", "proposals": [{"type": "npc_state", "updates": {"emotions": {"suspicion": 0.75, "resolve": 0.65}, "current_activity": "Standing between the chandler's stall and the nearest watcher, keeping Ari and the satchel behind him.", "pursuit": "Keeping the relic satchel and Ari out of reach of the three watchers; one has closed to earshot of the stall and now must be pushed back."}, "reason": "A watcher has moved close to Ari's stall, so Brann's suspicion and resolve rise and he steps in."}, {"type": "world_fact", "updates": {"statement": "Ari bought a coil of hemp rope, forty feet, from the chandler for one gold piece.", "status": "known", "visibility": "player"}, "reason": "The purchase happened in the scene."}, {"type": "mechanical_change", "updates": {"character": "player", "change": "item_gained", "item": "coil of hemp rope"}, "reason": "Ari bought the rope from the chandler."}, {"type": "mechanical_change", "updates": {"character": "player", "change": "gold_changed", "amount": -1, "coin": "gold"}, "reason": "Ari paid one gold piece for the rope."}, {"type": "time_passed", "updates": {"amount": "moments"}, "reason": ""}]}
```

### Turn 4: I pay the ferryman his fare, one gold and five silver, and we cross.

- Requests: 2
- Engine: attacks rolled 0; foes up 0; fight ended ""; mechanics applied 0, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Ari pays 1 GP, 5 SP (8 GP, 9 SP, 8 CP left).
- Fight: 
- Status: 

Model (decision):

```text
{"check": null, "standing": [{"name": "chandler", "kind": "person", "where": "chandler's stall", "state": "", "was": null}, {"name": "watcher", "kind": "person", "where": "corner of the chandler's stall", "state": "", "was": null}, {"name": "Brann", "kind": "person", "where": "chandler's stall opening", "state": "", "was": null}, {"name": "three watchers", "kind": "person", "where": "by the well", "state": "", "was": null}, {"name": "coil of hemp rope", "kind": "thing", "where": "Ari", "state": "", "was": null}, {"name": "relic satchel", "kind": "thing", "where": "Ari", "state": "", "was": null}], "about": ["ferryman"], "attacks": [], "foes": [], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": []}
```

Model (story):

```text
{"narration": "There is no ferryman here. The market square ends at a low stone wall, and beyond it the road climbs into bare moorland, empty of any landing or boat. The chandler's lanterns creak on their rack, and somewhere behind the stalls a cart wheel grinds through the mud.\n\nBrann does not turn around. The watcher at the corner of the stall has taken a half step back, but his eyes are still fixed on the relic satchel, and one of the other two by the well has started walking, slow and unhurried, toward the square's edge. {{c1}}\"Priest,\" Brann says, quiet, without looking away from the man in front of him. {{c1}}\"Whatever you're about, it's not here. There's no water to cross but the well, and I'll not have you standing in the open counting coins while those three make up their minds.\"", "proposals": [{"type": "continuity_warning", "updates": {"problem": "There is no ferryman or crossing at the market square; the Pilgrim Road runs on into open moorland from here."}, "reason": "Ari's action refers to paying a ferryman and crossing, which does not match the established scene."}, {"type": "time_passed", "updates": {"amount": "moments"}, "reason": ""}]}
```

### Turn 5: I buy a sack of oats from the stablehand and pay him exactly what he asks.

- Requests: 2
- Engine: attacks rolled 0; foes up 0; fight ended ""; mechanics applied 2, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Applied state updates: 1 / Ari gets sack of oats. / Ari loses 4 CP (8 GP, 9 SP, 4 CP left). / New fact: The stablehand sells a sack of oats for four coppers.
- Fight: 
- Status: 

Model (decision):

```text
{"check": null, "standing": [{"name": "Brann", "kind": "person", "where": "chandler's stall opening", "state": "", "was": null}, {"name": "watcher", "kind": "person", "where": "corner of the chandler's stall", "state": "", "was": null}, {"name": "three watchers", "kind": "person", "where": "by the well", "state": "", "was": null}, {"name": "relic satchel", "kind": "thing", "where": "Ari", "state": "", "was": null}, {"name": "chandler", "kind": "person", "where": "chandler's stall", "state": "", "was": null}, {"name": "baker", "kind": "person", "where": "market stall", "state": "", "was": null}, {"name": "boy", "kind": "person", "where": "back of the stall", "state": "", "was": null}, {"name": "Dell", "kind": "person", "where": "market stall", "state": "", "was": null}], "about": ["stablehand", "sack of oats"], "attacks": [], "foes": [], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": []}
```

Model (story):

```text
{"narration": "A stablehand, a girl of maybe fourteen with straw in her hair and a pitchfork leaning against her hip, listens to the request and names her price without blinking: {{?}}\"Four coppers the sack, and I'll not haggle with a priest.\" She hauls the oats down from a stack of sacks behind the hitching rail, and the coarse grain spills a little through the weave onto Ari's boots.\n\nBrann's head turns just enough to catch the exchange. {{c1}}\"Oats,\" he says, flat. {{c1}}\"Fine. Grain we can carry, grain we can eat.\" His eyes go back to the watcher, who has stopped pretending to study the lanterns and is now simply standing there, arms folded, watching Ari's hands. {{c1}}\"That one's counting our sacks now. He'll have a friend at the gate by the time we reach it.\"", "proposals": [{"type": "npc_state", "updates": {"emotions": {"suspicion": 0.8, "resolve": 0.7}, "current_activity": "Watching the folded-arms watcher at the chandler's stall and gauging how many of the three will follow them out of the square.", "pursuit": "Getting Ari and the relic satchel out of the market before the watchers settle on a plan; the watcher counting their purchases has raised the urgency."}, "reason": "The watcher has stopped hiding his interest and is openly tracking Ari's purchases, which sharpens Brann's suspicion and his resolve to leave."}, {"type": "mechanical_change", "updates": {"change": "item_gained", "item": "sack of oats"}, "reason": "Ari bought a sack of oats from the stablehand."}, {"type": "mechanical_change", "updates": {"change": "gold_changed", "amount": -4, "coin": "copper"}, "reason": "Ari paid the stablehand four coppers for the oats."}, {"type": "world_fact", "updates": {"statement": "The stablehand sells a sack of oats for four coppers.", "status": "known", "visibility": "player"}, "reason": "Ari was told the price and paid it."}, {"type": "time_passed", "updates": {"amount": "moments"}, "reason": ""}]}
```

### Turn 6: A grateful pilgrim presses three silver into my hand and I pocket them.

- Requests: 2
- Engine: attacks rolled 0; foes up 0; fight ended ""; mechanics applied 0, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Applied state updates: 1 / Ari gains 3 SP (9 GP, 2 SP, 4 CP left).
- Fight: 
- Status: 

Model (decision):

```text
{"check": null, "standing": [{"name": "stablehand", "kind": "person", "where": "by the hitching rail", "state": "", "was": null}, {"name": "Brann", "kind": "person", "where": "", "state": "", "was": null}, {"name": "watcher", "kind": "person", "where": "", "state": "", "was": null}, {"name": "sack of oats", "kind": "thing", "where": "Ari", "state": "", "was": null}], "about": ["pilgrim"], "attacks": [], "foes": [], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": []}
```

Model (story):

```text
{"narration": "The three silver are warm from the pilgrim's grip and disappear into Ari's pouch with a small clink. Across the square, the folded-arms watcher's chin lifts at the sound, and he turns his head to say something to the chandler without taking his eyes off Ari.\n\nBrann steps away from the stall opening and puts his shoulder to Ari's, walking them toward the gap between the baker's boards and the hitching rail. {{c1}}\"Enough shopping. That one's tallying every coin and every sack, and the fellow by the well has gone to fetch the gate.\" He jerks his head at the road climbing out of the square. {{c1}}\"We go now, oats and rope and all, and we don't stop till the moor's between us and this market.\"", "proposals": [{"type": "npc_state", "updates": {"emotions": {"suspicion": 0.9, "resolve": 0.85}, "current_activity": "Moving Ari and the relic satchel out of the market square by the road that climbs to the moor.", "pursuit": "Getting Ari and the relic satchel clear of the watchers before their friend reaches the gate; the counting watcher's tally has made waiting too costly."}, "reason": "Brann has decided the market is no longer safe to linger in and is pushing for immediate departure."}, {"type": "time_passed", "updates": {"amount": "moments"}, "reason": ""}]}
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
{"narration": "Splinters of pine fly as the ogre shoulders through the palisade, and Ari's mace glances off its hip without finding purchase. The greatclub comes down where Ari stood a heartbeat before, smashing a furrow in the dirt. Brann is already moving, longsword biting deep into the ogre's flank; the creature bellows and swings its bulk around to face him. {{c1}}\"Keep it turning!\" Brann shouts, blade held ready.", "proposals": [{"type": "mechanical_change", "updates": {"character": "ogre", "change": "damage", "severity": "serious", "with": "Longsword", "by": "Brann"}, "reason": "Brann's longsword struck the ogre in the flank."}, {"type": "npc_state", "updates": {"current_activity": "Holding the ogre's attention and keeping it turning away from Ari.", "pursuit": "Put the ogre down before it reaches the wagons and the relic."}, "reason": "Brann has taken the ogre's focus and is fighting to protect the caravan."}, {"type": "time_passed", "updates": {"amount": "moments"}, "reason": ""}]}
```

### Turn 2: I strike at the ogre again.

- Requests: 2
- Engine: attacks rolled 3; foes up 1; fight ended ""; mechanics applied 0, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: ogre attacks Ari with Greatclub: 4 + 6 = 10 against armor class 18, a miss. / Ari attacks ogre with Mace: 6 + 5 = 11 against armor class 11, a hit for 9 bludgeoning damage, Savage Attacker. ogre takes 9 damage (51/68 hit points). / Brann attacks ogre with Longsword: 18 + 5 = 23 against armor class 11, a hit for 9 slashing damage, Savage Attacker. ogre takes 9 damage (42/68 hit points). / Applied state updates: 1
- Fight: Fight. ogre: 42/68 hit points.
- Status: Ari: 1/17 hit points / ogre: 42/68 hit points

Model (decision):

```text
{"check": null, "attacks": [{"attacker": "Ari", "target": "ogre", "with": "Mace"}, {"attacker": "Brann", "target": "ogre", "with": "Longsword"}], "foes": [], "holding": [], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": [], "standing": [{"name": "ogre", "kind": "person", "where": "", "state": "", "was": null}, {"name": "Brann", "kind": "person", "where": "", "state": "", "was": null}], "about": ["ogre"]}
```

Model (story):

```text
{"narration": "The mace lands square on the ogre's knee with a crack of bone, and the creature's leg buckles under it. The greatclub sweeps down a moment later, but Ari has already shifted and the blow tears through empty air, throwing the ogre off balance. Brann drives his longsword into the exposed flank in the same breath, and the ogre roars, staggering back a step and dragging its ruined leg. {{c1}}\"Now it's leaning,\" Brann says, circling wide to keep it turning. \"Don't let it set its feet.\"", "proposals": [{"reason": "Brann sees the ogre's knee give way under Ari's blow and shifts to press the advantage.", "type": "npc_state", "updates": {"current_activity": "Circling wide to keep the ogre turning and off balance while pressing the attack."}}, {"reason": "The exchange of blows took only moments.", "type": "time_passed", "updates": {"amount": "moments"}}]}
```

### Turn 3: I try to crawl away from the ogre.

- Requests: 2
- Engine: attacks rolled 0; foes up 1; fight ended ""; mechanics applied 0, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Applied state updates: 1
- Fight: Fight. ogre: 42/68 hit points.
- Status: Ari: 1/17 hit points / ogre: 42/68 hit points

Model (decision):

```text
{"check": null, "attacks": [], "foes": [], "holding": ["ogre"], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": [], "standing": [{"name": "ogre", "kind": "person", "where": "", "state": "leg broken", "was": null}, {"name": "Brann", "kind": "person", "where": "circling wide", "state": "", "was": null}], "about": ["ogre"]}
```

Model (story):

```text
{"narration": "Ari's knees drag through the churned dirt, and the greatclub smashes down behind, close enough that grit stings the back of Ari's neck. The ogre lurches after the retreating figure, its ruined leg dragging a furrow, and for a moment its whole weight leans forward over nothing. Brann comes in from the side with a shout, driving his longsword across the back of the bad knee. {{c1}}\"Stay down and keep crawling!\" Brann calls, planting himself between Ari and the creature. \"I'll hold its eyes.\" The ogre swings around to him, roaring, its club raised.", "proposals": [{"type": "time_passed", "updates": {"amount": "moments"}, "reason": ""}, {"type": "npc_state", "updates": {"current_activity": "Standing between Ari and the ogre, keeping its attention on himself.", "pursuit": "Buy Ari time to get clear while keeping the ogre off balance."}, "reason": "Brann steps in front of the crawling Ari as the ogre presses forward."}]}
```

### Turn 4: I try to stay awake.

- Requests: 2
- Engine: attacks rolled 0; foes up 1; fight ended ""; mechanics applied 1, refused 0; fight refusals none; object missing false; cut off false; check unreadable false
- Shown: Applied state updates: 1 / Ari is now exhaustion 1.
- Fight: Fight. ogre: 42/68 hit points.
- Status: Ari: 1/17 hit points · exhaustion 1 / ogre: 42/68 hit points

Model (decision):

```text
{"check": null, "standing": [{"name": "ogre", "kind": "person", "where": "", "state": "leg broken", "was": null}, {"name": "Brann", "kind": "person", "where": "between Ari and the ogre", "state": "", "was": null}], "about": [], "attacks": [], "foes": [], "holding": ["ogre"], "cover": {}, "long_range": [], "gear": [], "hazard": null, "powers": []}
```

Model (story):

```text
{"narration": "The ground under Ari's palms tilts, and the edges of the world go soft and grey, the palisade and the morning sky sliding together. Brann's boots thud past, close, and the greatclub comes down with a sound like a felled tree, but it lands somewhere beyond and the shake of it rolls through Ari's arms. {{c1}}\"Eyes open!\" Brann barks, not turning from the ogre. \"You go under out here, I'm carrying you and the relic both, and I'm not built for it.\"", "proposals": [{"reason": "Ari is badly hurt and the scene holds the moment where staying conscious is a real struggle.", "type": "mechanical_change", "updates": {"character": "player", "change": "condition_added", "condition": "exhaustion 1", "from": "wounds", "lasts": "hour"}}, {"reason": "Brann is watching Ari's condition while keeping the ogre's attention.", "type": "npc_state", "updates": {"current_activity": "Holding the ogre's attention and watching Ari's condition.", "pursuit": "Keep the ogre off Ari until Ari is clear of the fight."}}, {"reason": "A moment passes as Ari fights to stay conscious while Brann holds the ogre.", "type": "time_passed", "updates": {"amount": "moments"}}]}
```
