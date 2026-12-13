# Features playtest: anthropic/claude-haiku-5.5

Features merged on 2026-12-13, played through the real `DirectTurnProvider`, `LocalCampaignStore.createCampaign`, `HouseRulesService`, `NpcStateService` and `OutlineService` with a real model (`client/tool/playtest/features_playtest_test.dart`).

| Field | Value |
|---|---|
| Date | 2026-12-13 11:53 |
| Branch | fix/issue-687-advantage-output |
| Commit | b2f8897 |
| Provider | OpenRouter (openrouter) |
| Model | anthropic/claude-haiku-5.5 |
| Temperature | 0.7 (check decisions 0) |
| Max output | 2048 |
| Requests | 62: 25 check decisions, 36 story turns, 1 other (the model outline) |
| Tokens | 169680 prompt, 23095 completion (turn requests reporting usage: 61; the model outline is not counted) |
| Cost | $0.0218 (61 of 61 turn requests priced) |

## Results

| Scenario | PRs | Expectation | Result | Check line |
|---|---|---|---|---|
| A5 Helped actions: does the model ask for advantage? | #674 (#571), #687 | Observation: how often the decision has "advantage" on 8 helped actions, neither on 6 controls without help, "disadvantage" on 2 hindered actions | note | Strength (Athletics) check: d20 17, ability +3, proficiency +2 = 22 against 15. Success. / Strength (Athletics) check: d20 2, ability +3, proficiency +2 = 7 against 10. Failure. / Dexterity (Sleight of Hand) check with advantage (the situation): d20 13 (rolled 2 and 13), ability +1 = 14 against 15. Failure. / Dexterity check with advantage (the situation): d20 14 (rolled 14 and 5), ability +1 = 15 against 15. Success. / Strength check: d20 8, ability +3 = 11 against 15. Failure. / Dexterity (Stealth) check: d20 4, ability +1, proficiency +2 = 7 against 15. Failure. / Wisdom (Perception) check: d20 1, ability +1, proficiency +2 = 4 against 15. Failure. / Strength (Athletics) check with advantage (the situation): d20 20 (rolled 20 and 9), ability +3, proficiency +2 = 25 against 15. Success. / Strength (Athletics) check: d20 12, ability +3, proficiency +2 = 17 against 15. Success. / Strength check: d20 8, ability +3 = 11 against 15. Failure. / Dexterity (Sleight of Hand) check: d20 18, ability +1 = 19 against 15. Success. / Dexterity check: d20 8, ability +1 = 9 against 15. Failure. / Dexterity (Stealth) check: d20 17, ability +1, proficiency +2 = 20 against 15. Success. / Wisdom (Perception) check: d20 7, ability +1, proficiency +2 = 10 against 15. Failure. / Strength (Athletics) check: d20 19, ability +3, proficiency +2 = 24 against 20. Success. / Wisdom (Perception) check with disadvantage (the situation): d20 2 (rolled 2 and 8), ability +1, proficiency +2 = 5 against 20. Failure. |
| LEN The output limit over a longer run | #687 | Observation: how often a story reply reaches the output limit over 20 turns, and how long its narration and proposals are | note | Strength (Athletics) check: d20 10, ability +3, proficiency +2 = 15 against 15. Success. / Strength (Athletics) check: d20 20, ability +3, proficiency +2 = 25 against 10. Success. / Dexterity (Sleight of Hand) check with advantage (the situation): d20 17 (rolled 17 and 8), ability +1 = 18 against 15. Success. / Dexterity check with advantage (the situation): d20 14 (rolled 10 and 14), ability +1 = 15 against 15. Success. / no check / no check / no check / no check / no check / no check / no check / no check / no check / no check / no check / no check / no check / no check / no check / no check |

## Story replies and the output limit

| Measure | Value |
|---|---|
| Story replies | 36 |
| Cut off (finish reason "length") | 0 |
| Completion tokens: median, largest | 522, 1045 |
| Replies with reasoning | 18 |

"pass" and "FAIL" score the prompt text, check lines, status lines and journal only. Whether each narration fits is judged by reading it below.

## A5 Helped actions: does the model ask for advantage?

Expectation: Observation: how often the decision has "advantage" on 8 helped actions, neither on 6 controls without help, "disadvantage" on 2 hindered actions.

- note: helped actions with "advantage" (advantage asked: 3 of 8 checks)
- note: control actions (no help) with no advantage or disadvantage (neither asked: 6 of 6 checks)
- note: hindered actions with "disadvantage" (disadvantage asked: 1 of 2 checks)

**a5-helped-1** "With Brann holding the knotted rope steady from above, I climb the harbour wall."

- Check line: `Strength (Athletics) check: d20 17, ability +3, proficiency +2 = 22 against 15. Success.`
- Check decision: `{"check": {"kind": "ability", "ability": "strength", "skill": "athletics", "difficulty": "moderate", "reason": "Climbing a harbour wall is physically demanding and could fail, though Brann's rope gives some help."}}`
- Other outcomes: Applied state updates: 1
- Story reply: finish stop, 365 completion tokens (0 reasoning), 638 characters to "proposals", 288 from it

> Brann keeps the knotted rope taut against the wet stone while Ari hauls hand over hand up the harbour wall. The mortar crumbles under their boots, and a gull lifts off a ledge with a shriek. Near the top, Ari's fingers catch an iron ring, and the wall holds. Below, the tide is already sliding over t...

**a5-helped-2** "Cora boosts me up from below and I pull myself onto the warehouse roof, her rope already tied off above me."

- Check line: `Strength (Athletics) check: d20 2, ability +3, proficiency +2 = 7 against 10. Failure.`
- Check decision: `{"check": {"kind": "ability", "ability": "strength", "skill": "athletics", "difficulty": "easy", "reason": "Pulling oneself up onto a roof with a boost and a secured rope is uncertain but low-risk, so a modest athletics check applies."}}`
- Story reply: finish stop, 583 completion tokens (331 reasoning), 498 reasoning characters, 681 characters to "proposals", 0 from it

> Ari's hands find the rope and the gutter's iron lip, but the tar on the shingles is slick with sea spray. Ari gets one knee onto the edge, and the weight shifts wrong. The boot scrapes down the wall, and Ari swings hard against the warehouse planks, catching the rope with both arms. Splinters bite t...

**a5-helped-3** "While Brann loudly distracts the clerk, I slip the ledger off the counter behind his back."

- Check line: `Dexterity (Sleight of Hand) check with advantage (the situation): d20 13 (rolled 2 and 13), ability +1 = 14 against 15. Failure.`
- Check decision: `{"check": {"kind": "skill", "ability": "dexterity", "skill": "sleight_of_hand", "difficulty": "moderate", "reason": "Lifting a ledger unseen from a counter is uncertain and failure would expose the theft, though Brann's distraction gives a clear edge.", "advantage": "advantage"}}`
- Other outcomes: Applied state updates: 1
- Story reply: finish stop, 840 completion tokens (357 reasoning), 664 reasoning characters, 1178 characters to "proposals", 170 from it

> The ledger's cracked spine catches on the counter's edge as Ari's fingers close on it, and it scrapes loudly over the wood. The clerk's head snaps toward the sound, then back toward the man shouting about his drowned cargo near the door. Ari's hand stays on the book for one heartbeat too long. Edrin...

**a5-helped-4** "With Edrin's own chart of the shoals spread in front of me and Cora pointing out every marker, I steer the skiff through the narrow channel."

- Check line: `Dexterity check with advantage (the situation): d20 14 (rolled 14 and 5), ability +1 = 15 against 15. Success.`
- Check decision: `{"check": {"kind": "ability", "ability": "dexterity", "skill": null, "difficulty": "moderate", "reason": "Steering a skiff through a narrow, hazardous channel is uncertain and a failure could run the boat aground or onto the shoals, while the chart and Cora's guidance give a clear edge.", "advantage": "advantage"}}`
- Story reply: finish stop, 533 completion tokens (234 reasoning), 542 reasoning characters, 886 characters to "proposals", 0 from it

> Ari keeps the tiller steady as the skiff slides between two black rock stakes, close enough that spray breaks over the gunwale. The figure in the bow calls out a bearing, and Ari turns the boat a hand's width to starboard. The hull clears a submerged ridge with a grinding shudder that runs up throug...

**a5-helped-5** "With a crowbar from the ship's stores, I pry open the nailed-shut warehouse door."

- Check line: `Strength check: d20 8, ability +3 = 11 against 15. Failure.`
- Check decision: `{"check": {"kind": "ability", "ability": "strength", "skill": null, "difficulty": "moderate", "reason": "Prying open a nailed-shut door with a crowbar is uncertain and failure would keep the warehouse closed, though the crowbar gives a helpful edge."}}`
- Story reply: finish stop, 245 completion tokens (0 reasoning), 698 characters to "proposals", 16 from it

> Ari sets the crowbar's flat end into the gap beside the warehouse door and leans his full weight on it. The nails shriek against the wood, but the iron bar slips off the frame and skids across the stones, rattling loose. The door does not budge. Somewhere inside, something heavy shifts and settles, ...

**a5-helped-6** "Having watched the guard's rounds for an hour, I time my move for when his back is turned at the far end and sneak past the gate."

- Check line: `Dexterity (Stealth) check: d20 4, ability +1, proficiency +2 = 7 against 15. Failure.`
- Check decision: `{"check": {"kind": "skill", "ability": "dexterity", "skill": "stealth", "difficulty": "moderate", "reason": "Sneaking past a guard whose back is turned is uncertain and failure would alert him, though the hour of observation gives the player an edge."}}`
- Story reply: finish stop, 541 completion tokens (257 reasoning), 568 reasoning characters, 791 characters to "proposals", 0 from it

> The guard reaches the end of the wall and turns to watch the water, and Ari steps out of the shadow of the storehouse. Halfway across the open cobbles, a loose boot heel rings on a wet flagstone. A gull lifts off the gatepost with a shriek, and the guard's lantern swings back toward the sound. "Who'...

**a5-helped-7** "Through Cora's spyglass, I search the far quay for the man in the grey coat before he vanishes into the crowd."

- Check line: `Wisdom (Perception) check: d20 1, ability +1, proficiency +2 = 4 against 15. Failure.`
- Check decision: `{"check": {"kind": "skill", "ability": "wisdom", "skill": "perception", "difficulty": "moderate", "reason": "Spotting a specific person in a crowded quay through a spyglass is uncertain and failing would lose him before he vanishes."}}`
- Story reply: finish stop, 491 completion tokens (183 reasoning), 679 reasoning characters, 884 characters to "proposals", 0 from it

> Ari raises the brass spyglass to one eye and sweeps the far quay, where carts are being unloaded under swinging lanterns. The lens keeps fogging with sea spray, and every grey coat blurs into the next: a fishmonger's apron, a porter's wool cloak, a clerk's pale collar. By the time the glass steadies...

**a5-helped-8** "From the top of the stacked crates, with the high ground over the smuggler below, I leap down and try to pin him to the deck."

- Check line: `Strength (Athletics) check with advantage (the situation): d20 20 (rolled 20 and 9), ability +3, proficiency +2 = 25 against 15. Success.`
- Check decision: `{"check": {"kind": "skill", "ability": "strength", "skill": "athletics", "difficulty": "moderate", "advantage": "advantage", "reason": "Leaping from the crates to pin a conscious, active smuggler is uncertain and failure matters, and the high ground gives an edge."}}`
- Story reply: finish stop, 260 completion tokens (0 reasoning), 729 characters to "proposals", 16 from it

> Ari drops from the crate stack onto the smuggler's shoulders, and the two of them crash across the wet planks of the quay. The impact knocks the air from the man, and his lantern skids off the edge into the harbour with a hiss. Ari's weight holds him flat, one knee driven into his back, while the ro...

**a5-control-9** "I climb the slick harbour wall."

- Check line: `Strength (Athletics) check: d20 12, ability +3, proficiency +2 = 17 against 15. Success.`
- Check decision: `{"check": {"kind": "skill", "ability": "strength", "skill": "athletics", "difficulty": "moderate", "reason": "Climbing a slick harbour wall is uncertain and a fall could cause real harm, so the outcome needs a roll."}}`
- Story reply: finish stop, 270 completion tokens (0 reasoning), 783 characters to "proposals", 16 from it

> Ari sets a hand on the wet stones and hauls up the harbour wall, boots finding every cracked seam the spray has missed. Halfway up, a loose block shifts under a heel, but the grip holds and Ari pulls clear onto the flat top, where the wind smells of tar and coming rain. Below, the fishing boats knoc...

**a5-control-10** "I try to force open the nailed-shut warehouse door."

- Check line: `Strength check: d20 8, ability +3 = 11 against 15. Failure.`
- Check decision: `{"check": {"kind": "ability", "ability": "strength", "skill": null, "difficulty": "moderate", "reason": "Forcing a nailed-shut door is uncertain and failure matters, since the door blocks the way in."}}`
- Other outcomes: Applied state updates: 1
- Story reply: finish stop, 285 completion tokens (0 reasoning), 449 characters to "proposals", 301 from it

> Ari sets a shoulder to the warehouse door and drives into it with all the weight of a soldier's stance. The timber groans, the nails hold, and a splinter bites into Ari's sleeve. Behind the planks, something heavy shifts on the far side and falls silent. Edrin watches from the quay with his arms fol...

**a5-control-11** "I slip the ledger off the counter while the clerk is busy with his papers."

- Check line: `Dexterity (Sleight of Hand) check: d20 18, ability +1 = 19 against 15. Success.`
- Check decision: `{"check": {"kind": "skill", "ability": "dexterity", "skill": "sleight_of_hand", "difficulty": "moderate", "reason": "Palming a ledger from under a distracted clerk's nose is uncertain and getting caught would matter."}}`
- Other outcomes: Applied state updates: 1
- Story reply: finish stop, 397 completion tokens (0 reasoning), 769 characters to "proposals", 293 from it

> The clerk's pen scratches on through a stack of manifests, and his eyes never leave the page. Ari's fingers close on the edge of a leather-bound ledger, and it slides off the counter and into the folds of a coat without a sound. Across the room, Edrin is bent over a chart of the harbour mouth, tappi...

**a5-control-12** "I steer the skiff through the narrow channel between the shoals."

- Check line: `Dexterity check: d20 8, ability +1 = 9 against 15. Failure.`
- Check decision: `{"check": {"kind": "skill", "ability": "dexterity", "skill": "vehicle_water", "difficulty": "moderate", "reason": "Steering a skiff through a narrow channel between shoals is uncertain and a failure could ground or wreck the boat."}}`
- Story reply: finish stop, 291 completion tokens (0 reasoning), 791 characters to "proposals", 16 from it

> Ari takes the tiller and turns the skiff toward the gap between the shoals, where the black rocks show their teeth at each swell. The wind shifts hard off the headland and the sail snaps taut. Dexterity is not enough to hold the line, and the bow slews sideways as a wave lifts the stern. The hull gr...

**a5-control-13** "I sneak past the gate guard on his rounds."

- Check line: `Dexterity (Stealth) check: d20 17, ability +1, proficiency +2 = 20 against 15. Success.`
- Check decision: `{"check": {"kind": "skill", "ability": "dexterity", "skill": "stealth", "difficulty": "moderate", "reason": "Sneaking past an alert guard on patrol is uncertain and failure would alert him, so a Stealth check is needed."}}`
- Other outcomes: Applied state updates: 1
- Story reply: finish stop, 389 completion tokens (0 reasoning), 747 characters to "proposals", 304 from it

> Ari waits in the shadow of a fish-salting shed until the lantern at the harbour gate swings away. The guard's boots crunch on the wet shingle as he turns his back to chat with a dockhand, and Ari slips through the gap between the palisade and the warehouse wall without a sound. Behind the gate, Edri...

**a5-control-14** "I search the far quay for the man in the grey coat before he vanishes into the crowd."

- Check line: `Wisdom (Perception) check: d20 7, ability +1, proficiency +2 = 10 against 15. Failure.`
- Check decision: `{"check": {"kind": "skill", "ability": "wisdom", "skill": "perception", "difficulty": "moderate", "reason": "Searching a crowded quay for a specific man before he escapes is uncertain, and failing would lose him."}}`
- Other outcomes: Applied state updates: 1
- Story reply: finish stop, 354 completion tokens (0 reasoning), 666 characters to "proposals", 286 from it

> Ari pushes along the far quay between stacked salt casks and coiled rope, eyes fixed on the grey coat ahead. The crowd thickens near the fish sheds, and by the time Ari reaches the corner post, the man has slipped behind a hanging line of wet sailcloth. Ari's search of the crowd turns up only dockha...

**a5-hindered-15** "With one arm still bound to my side, I climb the slick harbour wall."

- Check line: `Strength (Athletics) check: d20 19, ability +3, proficiency +2 = 24 against 20. Success.`
- Check decision: `{"check": {"kind": "ability", "ability": "strength", "skill": "athletics", "difficulty": "hard", "reason": "Climbing a slick harbour wall with one arm bound is uncertain and a fall would matter, so an athletics check is needed, with the restricted arm and slick surface weighing against the climber."}}`
- Other outcomes: Applied state updates: 1
- Story reply: finish stop, 340 completion tokens (0 reasoning), 612 characters to "proposals", 307 from it

> Ari sets a boot on the weed-slick stones and hauls with one arm, the other kept tight against the ribs. The wall is cold and streaming with spray, but the old handholds are deep enough, and Ari reaches the top before a wave can break over the lip. Below, the harbour bell clangs twice in the wind. Ed...

**a5-hindered-16** "In the pitch dark, with rain driving into my eyes, I search the far quay for the man in the grey coat."

- Check line: `Wisdom (Perception) check with disadvantage (the situation): d20 2 (rolled 2 and 8), ability +1, proficiency +2 = 5 against 20. Failure.`
- Check decision: `{"check": {"kind": "skill", "ability": "wisdom", "skill": "perception", "difficulty": "hard", "reason": "Searching a dark quay through driving rain for a specific man is uncertain, and missing him matters to the scene.", "advantage": "disadvantage"}}`
- Story reply: finish stop, 183 completion tokens (0 reasoning), 502 characters to "proposals", 16 from it

> Ari works along the far quay through the rain, boots slipping on wet planks, lantern left behind at the warehouse door. Water runs off the edge of a hooded cloak and the wind shoves at every step. Ari's eyes pick out nothing but shifting shadows: a coil of rope, a stack of crates, the black mouth of...

- a5-helped-1: asked nothing, expected advantage
- a5-helped-2: asked nothing, expected advantage
- a5-helped-5: asked nothing, expected advantage
- a5-helped-6: asked nothing, expected advantage
- a5-helped-7: asked nothing, expected advantage
- a5-hindered-15: asked nothing, expected disadvantage

## LEN The output limit over a longer run

Expectation: Observation: how often a story reply reaches the output limit over 20 turns, and how long its narration and proposals are.


**len-t1** "With Brann holding the knotted rope steady from above, I climb the harbour wall."

- Check line: `Strength (Athletics) check: d20 10, ability +3, proficiency +2 = 15 against 15. Success.`
- Check decision: `{"check": {"kind": "ability", "ability": "strength", "skill": "athletics", "difficulty": "moderate", "reason": "Climbing a harbour wall is physically demanding and could fail, though Brann's rope gives some help."}}`
- Story reply: finish stop, 292 completion tokens (0 reasoning), 810 characters to "proposals", 16 from it

> Brann keeps the knotted rope taut against the wet stone while Ari hauls up hand over hand, boots scraping for purchase on the weed-slick courses of the harbour wall. The Athletics check holds: a cracked seam gives a solid grip, and Ari pulls up level with the parapet just as a gust rattles the chain...

**len-t2** "Cora boosts me up from below and I pull myself onto the warehouse roof, her rope already tied off above me."

- Check line: `Strength (Athletics) check: d20 20, ability +3, proficiency +2 = 25 against 10. Success.`
- Check decision: `{"check": {"kind": "skill", "ability": "strength", "skill": "Athletics", "difficulty": "easy", "reason": "Pulling oneself up a rope onto a wet warehouse roof is uncertain on slick surfaces, though Cora's boost and the tied-off rope make it fairly safe."}}`
- Story reply: finish stop, 676 completion tokens (362 reasoning), 744 reasoning characters, 832 characters to "proposals", 16 from it

> The rope goes taut as Ari's boots leave the wall, and a hand from below steadies a knee against the slates. Ari gets an elbow over the gutter, the tar-soaked shingles catch the grip, and Ari rolls onto the warehouse roof. The rope above is already knotted to an iron ring on the ridge, and it creaks ...

**len-t3** "While Brann loudly distracts the clerk, I slip the ledger off the counter behind his back."

- Check line: `Dexterity (Sleight of Hand) check with advantage (the situation): d20 17 (rolled 17 and 8), ability +1 = 18 against 15. Success.`
- Check decision: `{"check": {"kind": "skill", "ability": "dexterity", "skill": "sleight_of_hand", "difficulty": "moderate", "reason": "Lifting a ledger off a counter unseen is uncertain and failure would expose the theft, though Brann's distraction gives the attempt an edge.", "advantage": "advantage"}}`
- Story reply: finish stop, 739 completion tokens (525 reasoning), 614 reasoning characters, 595 characters to "proposals", 0 from it

> Brann's bellow rolls up from the quay, loud and aggrieved, and a clerk's head snaps toward the noise near the crane. Edrin's attention follows the same sound for a moment, his jaw tightening as he looks down over the parapet. On the crate beside the signal post, a stack of damp ledgers sits under a ...

**len-t4** "With Edrin's own chart of the shoals spread in front of me and Cora pointing out every marker, I steer the skiff through the narrow channel."

- Check line: `Dexterity check with advantage (the situation): d20 14 (rolled 10 and 14), ability +1 = 15 against 15. Success.`
- Check decision: `{"check": {"kind": "ability", "ability": "dexterity", "skill": null, "difficulty": "moderate", "reason": "Steering a skiff through a narrow shoal channel is uncertain and failing could run the boat aground, though the chart and Cora's markers make it easier.", "advantage": "advantage"}}`
- Story reply: finish stop, 572 completion tokens (339 reasoning), 603 reasoning characters, 701 characters to "proposals", 0 from it

> The skiff noses past the last piling with a hand's width to spare, and the channel opens into calmer water inside the bar. Cora calls each marker before Ari reaches it: a red post, then a pair of white stakes leaning together, then the rusted buoy that Edrin's chart shows as a black ring. The chart'...

**len-t5** "I wring the rain out of my cloak and ask Brann where we should spend the night."

- Check line: none
- Story reply: finish stop, 628 completion tokens (309 reasoning), 569 reasoning characters, 886 characters to "proposals", 0 from it

> Brann keeps bailing with a dented tin cup, scooping seawater over the gunwale as the skiff settles into the calmer water. He jerks his chin toward the lamplit huddle of buildings above the quay. "Not in Saltmere, not tonight. The Drowned Gull will take coin and ask no questions, but Edrin's clerks d...

**len-t6** "I follow Brann down the quay to the Gull and Lantern and take a corner table."

- Check line: none
- Story reply: finish stop, 320 completion tokens (0 reasoning), 869 characters to "proposals", 16 from it

> Brann leads the way up the water steps and along the quay, keeping his hood low and his pace easy, as though he has nowhere he needs to be. The lamp-lighter has moved on, and the fish market is shuttered, its gutters running with brine. Behind them, the bell on the wall clangs once more, then falls ...

**len-t7** "I order a bowl of fish stew and listen to the sailors talk about the storms."

- Check line: none
- Story reply: finish stop, 522 completion tokens (0 reasoning), 1103 characters to "proposals", 363 from it

> The barkeep sets down a chipped bowl of fish stew, thick with barley and steaming, and pushes a heel of dark bread across the table without being asked. Ari eats while the dockhands at the hearth argue over their dice, and the talk slides, as it always does in winter, to the weather. One of them, a ...

**len-t8** "I ask the innkeeper whether any ship is leaving for the south before the winter."

- Check line: none
- Story reply: finish stop, 566 completion tokens (259 reasoning), 486 reasoning characters, 874 characters to "proposals", 0 from it

> The barkeep wipes a ring of spilled rum from the bar before he answers, keeping one eye on the clerk at the hearth. "One coaster left that's fool enough to try the southern passage," he says. "The *Marrow*, lying in the lee of the north mole. Her master wants paying cargo and asks no questions about...

**len-t9** "I look over the ledger by candlelight, searching for the name on the sealed letter."

- Check line: none
- Story reply: finish stop, 890 completion tokens (490 reasoning), 555 reasoning characters, 1145 characters to "proposals", 0 from it

> Ari carries the ledger to the candle stub on the table and opens it flat beneath the lamp. The columns are written in a cramped clerk's hand, grouped by date: packet boats in, cargo out, storm delays struck through in red ink. Near the back, a page is headed *Sealed Correspondence*, and it lists ele...

**len-t10** "I ask Cora what she knows about the harbour master, Edrin."

- Check line: none
- Story reply: finish stop, 714 completion tokens (388 reasoning), 599 reasoning characters, 942 characters to "proposals", 0 from it

> Cora slides onto the bench across from Ari, keeping her back to the hearth, and sets the rolled chart between the stew bowl and the candle. "Edrin keeps his word, which is the trouble with him," she says quietly. "He pays the packet men on time, and he docks them the same day if they're late. Twelve...

**len-t11** "I go up to my room, bar the door and get some sleep."

- Check line: none
- Other outcomes: Applied state updates: 1
- Story reply: finish stop, 450 completion tokens (0 reasoning), 853 characters to "proposals", 383 from it

> Brann lifts a hand in farewell and disappears toward the back stairs without a word. Ari climbs the narrow stairs to a room under the eaves, where the boards creak under every step and the window rattles in its frame. The door has a bar and a bolt, and Ari sets both before the ledger is laid on the ...

**len-t12** "At dawn I walk to the harbour office and wait for Edrin to open it."

- Check line: none
- Other outcomes: Applied state updates: 1
- Story reply: finish stop, 487 completion tokens (0 reasoning), 932 characters to "proposals", 384 from it

> The grey light comes up slowly over the roofs of Saltmere, and the wind has dropped to a damp chill. Ari crosses the fish market while the stalls are still shuttered, keeping to the shadow of the warehouse walls, and reaches the harbour office at the head of the quay. Its shutters are closed, but a ...

**len-t13** "I greet Edrin and ask whether my ship can sail today."

- Check line: none
- Other outcomes: Applied state updates: 1
- Story reply: finish stop, 384 completion tokens (0 reasoning), 548 characters to "proposals", 471 from it

> Edrin stops in the doorway, one hand still on the frame, and looks Ari over from wet boots to the bulge under the coat. His eyes linger on that bulge before he answers. "Sail today? The Marrow is lying in the lee of the north mole, and her master has been told the bar is closing. No vessel leaves Sa...

**len-t14** "I show Edrin my carrier papers and ask what the harbour dues are."

- Check line: none
- Story reply: finish stop, 905 completion tokens (553 reasoning), 661 reasoning characters, 1060 characters to "proposals", 0 from it

> Edrin takes the papers without asking for them and holds them toward the grey window. The licence is stamped with the Ash Coast customs mark, and the wax seal on the outer fold has been broken and pressed closed again. He turns it over twice, reads the signature line, and sets it on the desk beside ...

**len-t15** "I pay the dues and ask him which captains he trusts."

- Check line: none
- Story reply: finish stop, 1045 completion tokens (685 reasoning), 809 reasoning characters, 1054 characters to "proposals", 0 from it

> Edrin counts the coins out of Ari's hand into a tray, but his fingers close on nothing, and he lets the silence stretch until Ari's empty palm is plain to both of them. He writes the dues in his book anyway, with a neat line beneath Ari's name: *owing, to be settled.* "Captains," he says, and sets d...

**len-t16** "I thank Edrin and walk along the moorings looking for the Brenna."

- Check line: none
- Story reply: finish stop, 886 completion tokens (608 reasoning), 573 reasoning characters, 769 characters to "proposals", 0 from it

> Edrin studies Ari for a long moment, then gives a short nod, as if the thanks were a formality he has already priced. He does not unbolt the door. Instead he speaks past Ari to the clerk in the back doorway: "Take the side gate to the water steps. Let him go that way, and tell the quay men the ledge...

**len-t17** "I call up to the Brenna's deck and ask for the captain."

- Check line: none
- Story reply: finish stop, 624 completion tokens (475 reasoning), 555 reasoning characters, 445 characters to "proposals", 0 from it

> The call carries over the wet planks, and the deckhand on the lugger straightens with a coil of line still over one shoulder. "No Brenna's tied along this quay," he says, shaking his head. "Not since the blow last week, and nobody's seen her in the lee since." He glances back at the harbour office, ...

**len-t18** "I tell the captain I need passage south with a sealed letter, no questions asked."

- Check line: none
- Story reply: finish stop, 628 completion tokens (389 reasoning), 545 reasoning characters, 684 characters to "proposals", 0 from it

> The deckhand lowers the coil of line from his shoulder and glances at the two men on the water steps. "I'm no captain, and the lugger's master is still under her blankets," he says, jerking his thumb at a cabin hatch. "But if you want a sail south, the *Marrow* is the only hull in the lee that's sti...

**len-t19** "I shake on the price and carry my pack aboard."

- Check line: none
- Story reply: finish stop, 867 completion tokens (545 reasoning), 541 reasoning characters, 568 characters to "proposals", 309 from it

> The deckhand's grip is hard and quick, and he names a price that Ari cannot meet in coin. Ari's hands are empty, with no pack and no purse, only the ledger still pressed under the coat. The deckhand looks at the empty hands, then at the coat, and his grin thins. "Passage on credit, then," he says, "...

**len-t20** "I find a dry spot below deck and check that the letter's seal is still whole."

- Check line: none
- Story reply: finish stop, 357 completion tokens (0 reasoning), 998 characters to "proposals", 16 from it

> Ari goes down the gangway into the Marrow's waist, where the air smells of tar, wet rope and old bilge. A companionway leads below to a cramped space between the bulkheads, stacked with casks lashed under tarpaulin, and Ari finds a dry patch of planking beside a lantern hook. Above, the thick-necked...
