# Features playtest: anthropic/claude-haiku-5.5

Features merged on 2026-12-13, played through the real `DirectTurnProvider`, `LocalCampaignStore.createCampaign`, `HouseRulesService`, `NpcStateService` and `OutlineService` with a real model (`client/tool/playtest/features_playtest_test.dart`).

| Field | Value |
|---|---|
| Date | 2026-12-13 12:49 |
| Branch | fix/issue-694-reasoning-json |
| Commit | dbcc114 |
| Provider | OpenRouter (openrouter) |
| Model | anthropic/claude-haiku-5.5 |
| Temperature | 0.7 (check decisions 0) |
| Max output | 2048 |
| Requests | 28: 7 check decisions, 20 story turns, 1 other (the model outline) |
| Tokens | 115110 prompt, 14667 completion (turn requests reporting usage: 27; the model outline is not counted) |
| Cost | $0.0152 (27 of 27 turn requests priced) |

## Results

| Scenario | PRs | Expectation | Result | Check line |
|---|---|---|---|---|
| LEN The output limit over a longer run | #687 | Observation: how often a story reply reaches the output limit over 20 turns, and how long its narration and proposals are | note | Strength check with advantage (the situation): d20 16 (rolled 10 and 16), ability +3 = 19 against 15. Success. / Strength (Athletics) check with advantage (the situation): d20 20 (rolled 20 and 12), ability +3, proficiency +2 = 25 against 10. Success. / Dexterity (Sleight of Hand) check with advantage (the situation): d20 17 (rolled 17 and 8), ability +1 = 18 against 15. Success. / Dexterity check: d20 10, ability +1 = 11 against 15. Failure. / no check / no check / no check / no check / no check / no check / no check / no check / no check / no check / no check / no check / no check / no check / no check / no check |

## Story replies and the output limit

| Measure | Value |
|---|---|
| Story replies | 20 |
| Cut off (finish reason "length") | 0 |
| Completion tokens: median, largest | 661, 1297 |
| Replies with reasoning | 13 |

## Story replies and their JSON object (#694)

| Measure | Value |
|---|---|
| Reasoning field sent on story turns | as the app sends it (first: `{"effort":"minimal"}`) |
| Replies with proposals | 5 (3 reasoned, 2 did not) |
| Object with an empty proposals list | 5 (0 reasoned, 5 did not) |
| No object at all (plain prose) | 10 (10 reasoned, 0 did not) |
| No object, but the object is in the reasoning text | 0 |
| No object, and the player was told | 0 |
| Unreadable object | 0 (0 reasoned, 0 did not) |

"pass" and "FAIL" score the prompt text, check lines, status lines and journal only. Whether each narration fits is judged by reading it below.

## LEN The output limit over a longer run

Expectation: Observation: how often a story reply reaches the output limit over 20 turns, and how long its narration and proposals are.


**len-t1** "With Brann holding the knotted rope steady from above, I climb the harbour wall."

- Check line: `Strength check with advantage (the situation): d20 16 (rolled 10 and 16), ability +3 = 19 against 15. Success.`
- Check decision: `{"check": {"kind": "ability", "ability": "strength", "skill": null, "difficulty": "moderate", "reason": "Climbing a harbour wall is uncertain and a fall would matter, and Brann holding the rope steady gives the climber a clear helping edge.", "advantage": "advantage"}}`
- Story reply: finish stop, 381 completion tokens (0 reasoning), 853 characters to "proposals", 182 from it; starts "{"narration": "Brann's knotted rope goes...", ends "...": ""}, "reason": "No damage taken; the climb succeeded."}]}"

> Brann's knotted rope goes taut as Ari sets a boot against the wet stone of the harbour wall. The mortar is crumbling, but the gaps between the blocks are deep enough for fingers, and the rain makes every grip slick. Halfway up, a gull lifts off a bollard below with a shriek, and the rope jerks once ...

**len-t2** "Cora boosts me up from below and I pull myself onto the warehouse roof, her rope already tied off above me."

- Check line: `Strength (Athletics) check with advantage (the situation): d20 20 (rolled 20 and 12), ability +3, proficiency +2 = 25 against 10. Success.`
- Check decision: `{"check": {"kind": "skill", "ability": "strength", "skill": "athletics", "difficulty": "easy", "advantage": "advantage", "reason": "Pulling oneself onto a wet roof is uncertain and a fall would matter, but Cora's boost and the rope already tied off above give clear help."}}`
- Story reply: finish stop, 741 completion tokens (441 reasoning), 668 reasoning characters, 901 characters to "proposals", 0 from it; starts "Hands hooked over the warehouse gutter, ...", ends "...ing this quay since dusk, and they were not counting gulls.""

> Hands hooked over the warehouse gutter, Ari hauls up with the wall's cold stone scraping at their knees. The roof's wet slates slide under their palms, but a rope already runs over the edge and is knotted off to an iron cleat, so the climb holds. Below, a figure in a dark hood steadies the rope and ...

**len-t3** "While Brann loudly distracts the clerk, I slip the ledger off the counter behind his back."

- Check line: `Dexterity (Sleight of Hand) check with advantage (the situation): d20 17 (rolled 17 and 8), ability +1 = 18 against 15. Success.`
- Check decision: `{"check": {"kind": "skill", "ability": "dexterity", "skill": "sleight_of_hand", "difficulty": "moderate", "advantage": "advantage", "reason": "Lifting a ledger unseen from behind a clerk is uncertain and failing would alert him, while Brann's loud distraction gives a clear edge."}}`
- Story reply: finish stop, 959 completion tokens (658 reasoning), 898 reasoning characters, 855 characters to "proposals", 0 from it; starts "Through the office's loft hatch, Ari dro...", ends "... tells someone to stop shouting before the whole quay wakes."

> Through the office's loft hatch, Ari drops onto a dusty beam above the counter. Below, a thin clerk in ink-stained sleeves is turning toward the quay door, where Brann is shouting about a missing cargo manifest and banging a bucket against the doorframe. The clerk hurries to the door and waves his a...

**len-t4** "With Edrin's own chart of the shoals spread in front of me and Cora pointing out every marker, I steer the skiff through the narrow channel."

- Check line: `Dexterity check: d20 10, ability +1 = 11 against 15. Failure.`
- Check decision: `{"check": {"kind": "ability", "ability": "dexterity", "skill": null, "difficulty": "moderate", "reason": "Steering a skiff through a narrow shoal channel is uncertain and a grounding would matter, but Edrin's chart and Cora's marker calls give a clear edge."}}`
- Story reply: finish stop, 719 completion tokens (470 reasoning), 701 reasoning characters, 710 characters to "proposals", 0 from it; starts "The skiff noses into the channel with th...", ends "...tern flares, then is hooded. Someone up there has seen them."

> The skiff noses into the channel with the chart pinned under Ari's knee, its corners curling in the spray. Cora calls out the next marker, a white-painted post standing for a heartbeat in the dark, but the tiller is slow to answer. The rudder bites a moment late, and a swell lifts the bow sideways. ...

**len-t5** "I wring the rain out of my cloak and ask Brann where we should spend the night."

- Check line: none
- Story reply: finish stop, 620 completion tokens (385 reasoning), 493 reasoning characters, 655 characters to "proposals", 0 from it; starts "Brann wipes salt from his eyes and squin...", ends "... that skiff where it is! Nobody leaves the channel tonight!""

> Brann wipes salt from his eyes and squints back along the channel toward the dark bulk of the seawall. "The old fish sheds at Gullrock Point, half a mile south. The roof leaks, but nobody comes out there once the storms start." He jabs a thumb at the breaking white ahead. "Not that we'll reach them ...

**len-t6** "I follow Brann down the quay to the Gull and Lantern and take a corner table."

- Check line: none
- Story reply: finish stop, 994 completion tokens (496 reasoning), 459 reasoning characters, 1384 characters to "proposals", 0 from it; starts "The skiff is still grinding on the shoal...", ends "...},"reason":"The scene moves from the water to the tavern."}]"

> The skiff is still grinding on the shoal behind them, but Brann is already striding up the stone steps to the quay, and Ari follows him through the rain. The Gull and Lantern sits at the end of a row of tarred warehouses, its shutters bleeding yellow light. A painted gull with a lantern in its beak ...

**len-t7** "I order a bowl of fish stew and listen to the sailors talk about the storms."

- Check line: none
- Story reply: finish stop, 320 completion tokens (0 reasoning), 909 characters to "proposals", 16 from it; starts "{"narration": "The landlady ladles a ste...", ends "...ce against the wood, slow and deliberate.", "proposals": []}"

> The landlady ladles a steaming bowl of fish stew from a pot on the hob and sets it down with a heavy thump, a wooden spoon balanced across the rim. Across the room, two fishermen in tarred coats lean over their cups, voices dropping under the hiss of the fire. One of them, a grey-bearded man with a ...

**len-t8** "I ask the innkeeper whether any ship is leaving for the south before the winter."

- Check line: none
- Story reply: finish stop, 661 completion tokens (393 reasoning), 793 reasoning characters, 777 characters to "proposals", 0 from it; starts "The landlady sets a jug on the bar and k...", ends "...on. She turns to him, and her smile does not reach her eyes."

> The landlady sets a jug on the bar and keeps her voice low. "One ship, if you can call her a ship. The *Marrow Gull*, a coaster out of Dunmere. Her master wants to clear the south coast before the equinox gales, and he sails on the morning tide if the glass holds. He's in the back room now, drinking...

**len-t9** "I look over the ledger by candlelight, searching for the name on the sealed letter."

- Check line: none
- Story reply: finish stop, 635 completion tokens (398 reasoning), 494 reasoning characters, 713 characters to "proposals", 0 from it; starts "Ari tilts the ledger toward the candle s...", ends "...omeone to come through the door. _continuity_warning_follows"

> Ari tilts the ledger toward the candle stub on the table. Its pages are damp at the corners and crowded with columns of tonnage, tide times and signatures in three different hands. Near the back, a single entry is written in fresh ink: *Ash Coast mail, one sealed packet, paid in advance, to be colle...

**len-t10** "I ask Cora what she knows about the harbour master, Edrin."

- Check line: none
- Story reply: finish stop, 756 completion tokens (420 reasoning), 584 reasoning characters, 968 characters to "proposals", 0 from it; starts "Cora comes in out of the rain a few minu...", ends "...he door, and the landlady's finger taps the bar twice again."

> Cora comes in out of the rain a few minutes later, her hair plastered flat and her oilskin streaming on the flagstones. She has not been in the tavern long enough to dry off, and she takes the stool across from Ari without waiting to be asked. "Edrin has held the harbour office for eleven years," sh...

**len-t11** "I go up to my room, bar the door and get some sleep."

- Check line: none
- Story reply: finish stop, 257 completion tokens (0 reasoning), 708 characters to "proposals", 16 from it; starts "{"narration": "Ari climbs the narrow sta...", ends "... heavy, marking the hour before midnight.", "proposals": []}"

> Ari climbs the narrow stair behind the bar, past a door where a fisherman snores through the boards, and finds a small room under the eaves with a bed, a washstand and a shuttered window that rattles in the wind. The bar drops across the door with a dull knock. Below, the tavern's noise thins to mur...

**len-t12** "At dawn I walk to the harbour office and wait for Edrin to open it."

- Check line: none
- Other outcomes: Applied state updates: 1; New place: Harbour Office; Now at: Harbour Office
- Story reply: finish stop, 1141 completion tokens (478 reasoning), 612 reasoning characters, 1076 characters to "proposals", 749 from it; starts "{"narration": "The sky over the harbour ...", ends "... night of watching the quay and guarding the gate chain."}]}"

> The sky over the harbour is the colour of wet slate when Ari reaches the office. Gulls wheel above the empty mooring, and the broken hawser still trails into the grey water. The harbour office door is shut, its shutters bolted, though a thin line of lamplight shows at one seam. Halfway along the qua...

**len-t13** "I greet Edrin and ask whether my ship can sail today."

- Check line: none
- Other outcomes: Applied state updates: 1
- Story reply: finish stop, 737 completion tokens (360 reasoning), 598 reasoning characters, 808 characters to "proposals", 198 from it; starts "{"narration": "Edrin pulls the door wide...", ends "...the ledger, and Edrin is wary of who came over the wall."}]}"

> Edrin pulls the door wide and steps back to let Ari past, then shuts it on the wind. Inside, the office smells of lamp oil and wet wool. A ledger lies open on the high desk, and the ink on its last page is still wet. He does not sit. He turns the page over with one finger, keeping his eyes on the co...

**len-t14** "I show Edrin my carrier papers and ask what the harbour dues are."

- Check line: none
- Other outcomes: Applied state updates: 1
- Story reply: finish stop, 400 completion tokens (0 reasoning), 788 characters to "proposals", 294 from it; starts "{"narration": "Ari draws a folded packet...", ends "... and Edrin reads the seal and suspects a double payment."}]}"

> Ari draws a folded packet of carrier's papers from inside the wet cloak, the wax seal of a Dunmere courier firm still intact, and lays it on the high desk beside the open ledger. Edrin does not reach for it. He reads the seal first, then the ink on the cover, his mouth thinning with each line. "Dues...

**len-t15** "I pay the dues and ask him which captains he trusts."

- Check line: none
- Story reply: finish stop, 1297 completion tokens (419 reasoning), 806 reasoning characters, 2124 characters to "proposals", 294 from it; starts "Ari's hand goes to the purse at their be...", ends "...ed to pay dues, but the character has no gold on record."}]}"

> Ari's hand goes to the purse at their belt, but it is empty, and the ledger's wet wrapping is the only weight under the cloak. Edrin watches the hand, then the empty belt, and his wariness shows in the stillness of his jaw. He does not reach for the papers or the ledger. Instead he takes a pen from ...

**len-t16** "I thank Edrin and walk along the moorings looking for the Brenna."

- Check line: none
- Story reply: finish stop, 274 completion tokens (0 reasoning), 803 characters to "proposals", 16 from it; starts "{"narration": "Edrin does not look up fr...", ends "...already seen Ari coming along the planks.", "proposals": []}"

> Edrin does not look up from the ledger when Ari thanks him. He only lifts the pen again and writes something short in the margin, and the gull on the sill shakes out its wings and flaps off into the grey. Ari steps back out into the wet morning. The quay is busier now: a carter is hauling sacks towa...

**len-t17** "I call up to the Brenna's deck and ask for the captain."

- Check line: none
- Story reply: finish stop, 344 completion tokens (0 reasoning), 952 characters to "proposals", 16 from it; starts "{"narration": "Ari calls up over the rai...", ends "... ledger's outline shows through the wool.", "proposals": []}"

> Ari calls up over the rail of the Brenna, and the sailor in the cap stops coiling and studies them from under the brim. He is lean, sunburnt past what the grey morning would suggest, and a scar runs through one eyebrow. "Captain's below," he says, jerking his chin toward the companionway. "Name's Ta...

**len-t18** "I tell the captain I need passage south with a sealed letter, no questions asked."

- Check line: none
- Story reply: finish stop, 573 completion tokens (304 reasoning), 849 reasoning characters, 781 characters to "proposals", 0 from it; starts "The sailor in the cap stops coiling and ...", ends "...And why is the harbour master's pen still wet on your coat?""

> The sailor in the cap stops coiling and gives a short, dry laugh. "No questions is the only kind of cargo we carry, and it's the only kind that pays." He turns toward the companionway and raises his voice just enough to carry below. "Captain! Someone with a letter for the south wants a berth." A mom...

**len-t19** "I shake on the price and carry my pack aboard."

- Check line: none
- Story reply: finish stop, 823 completion tokens (431 reasoning), 548 reasoning characters, 1104 characters to "proposals", 0 from it; starts "Tamsin Roe takes Ari's hand with a grip ...", ends "...e player's action refers to a pack that Ari does not have."}"

> Tamsin Roe takes Ari's hand with a grip like rope, and names a price in the same breath: the packet's passage south, paid in silver on arrival, with the harbour tithe added on top. The sailor in the cap glances at Ari's shoulders, where no pack hangs, then at the damp cloak with the ledger's outline...

**len-t20** "I find a dry spot below deck and check that the letter's seal is still whole."

- Check line: none
- Story reply: finish stop, 320 completion tokens (0 reasoning), 808 characters to "proposals", 16 from it; starts "{"narration": "Below deck the Brenna sme...", ends "...slowly as the ebb takes hold of her keel.", "proposals": []}"

> Below deck the Brenna smells of tar, wet rope and old tobacco. Ari finds a space between two cargo barrels where a lantern hangs unlit from a hook, and the boards are dry under a sailcloth. Pell's bare feet thud overhead as the mooring comes aboard. Ari unbuttons the damp cloak and draws out the sea...
