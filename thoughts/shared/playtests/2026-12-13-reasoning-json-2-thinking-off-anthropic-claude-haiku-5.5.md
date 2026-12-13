# Features playtest: anthropic/claude-haiku-5.5

Features merged on 2026-12-13, played through the real `DirectTurnProvider`, `LocalCampaignStore.createCampaign`, `HouseRulesService`, `NpcStateService` and `OutlineService` with a real model (`client/tool/playtest/features_playtest_test.dart`).

| Field | Value |
|---|---|
| Date | 2026-12-13 12:52 |
| Branch | fix/issue-694-reasoning-json |
| Commit | dbcc114 |
| Provider | OpenRouter (openrouter) |
| Model | anthropic/claude-haiku-5.5 |
| Temperature | 0.7 (check decisions 0) |
| Max output | 2048 |
| Requests | 25: 4 check decisions, 20 story turns, 1 other (the model outline) |
| Tokens | 98870 prompt, 5853 completion (turn requests reporting usage: 24; the model outline is not counted) |
| Cost | $0.0092 (24 of 24 turn requests priced) |

## Results

| Scenario | PRs | Expectation | Result | Check line |
|---|---|---|---|---|
| LEN The output limit over a longer run | #687 | Observation: how often a story reply reaches the output limit over 20 turns, and how long its narration and proposals are | note | Strength (Athletics) check with advantage (the situation): d20 16 (rolled 10 and 16), ability +3, proficiency +2 = 21 against 15. Success. / no check / Dexterity check with advantage (the situation): d20 17 (rolled 17 and 8), ability +1 = 18 against 15. Success. / Dexterity check: d20 10, ability +1 = 11 against 15. Failure. / no check / no check / no check / no check / no check / no check / no check / no check / no check / no check / no check / no check / no check / no check / no check / no check |

## Story replies and the output limit

| Measure | Value |
|---|---|
| Story replies | 20 |
| Cut off (finish reason "length") | 0 |
| Completion tokens: median, largest | 229, 410 |
| Replies with reasoning | 0 |

## Story replies and their JSON object (#694)

| Measure | Value |
|---|---|
| Reasoning field sent on story turns | overridden: {"enabled":false} (first: `{"enabled":false}`) |
| Replies with proposals | 9 (0 reasoned, 9 did not) |
| Object with an empty proposals list | 10 (0 reasoned, 10 did not) |
| No object at all (plain prose) | 1 (0 reasoned, 1 did not) |
| No object, but the object is in the reasoning text | 0 |
| No object, and the player was told | 0 |
| Unreadable object | 0 (0 reasoned, 0 did not) |

"pass" and "FAIL" score the prompt text, check lines, status lines and journal only. Whether each narration fits is judged by reading it below.

## LEN The output limit over a longer run

Expectation: Observation: how often a story reply reaches the output limit over 20 turns, and how long its narration and proposals are.


**len-t1** "With Brann holding the knotted rope steady from above, I climb the harbour wall."

- Check line: `Strength (Athletics) check with advantage (the situation): d20 16 (rolled 10 and 16), ability +3, proficiency +2 = 21 against 15. Success.`
- Check decision: `{"check": {"kind": "ability", "ability": "strength", "skill": "athletics", "difficulty": "moderate", "reason": "Climbing a harbour wall is uncertain and a fall would matter, though Brann holding the rope steady gives a clear helping edge.", "advantage": "advantage"}}`
- Story reply: finish stop, 289 completion tokens (0 reasoning), 638 characters to "proposals", 134 from it; starts "{"narration": "Brann keeps the knotted r...", ends "..."The climb brings Ari onto the harbour wall at Saltmere."}]}"

> Brann keeps the knotted rope taut against the stone while Ari hauls up hand over hand, boots scraping the wet wall. The wind off the bay tugs at the satchel strapped to Ari's back, and the sealed letter inside it presses against Ari's ribs. Halfway up, a loose block shifts under a foothold, but Ari ...

**len-t2** "Cora boosts me up from below and I pull myself onto the warehouse roof, her rope already tied off above me."

- Check line: none
- Check decision: `{"check": null}`
- Story reply: finish stop, 198 completion tokens (0 reasoning), 503 characters to "proposals", 16 from it; starts "{"narration": "Cora braces her shoulder ...", ends "...the Gull won't wait past the next bell.\"", "proposals": []}"

> Cora braces her shoulder beneath Ari's boot and heaves, and Ari scrambles up onto the warehouse roof, slate slick with spray. Brann's rope is already tied off above, the knot cinched tight around a chimney stack, so Ari pulls the satchel round and checks the letter inside is still dry. Down on the q...

**len-t3** "While Brann loudly distracts the clerk, I slip the ledger off the counter behind his back."

- Check line: `Dexterity check with advantage (the situation): d20 17 (rolled 17 and 8), ability +1 = 18 against 15. Success.`
- Check decision: `{"check": {"kind": "ability", "skill": "skill", "ability": "dexterity", "skill_name": "sleight_of_hand", "difficulty": "moderate", "advantage": "advantage", "reason": "Lifting a ledger unseen from behind a clerk's back is uncertain and getting caught would matter, but Brann's loud distraction gives a clear positional edge."}}`
- Story reply: finish stop, 223 completion tokens (0 reasoning), 635 characters to "proposals", 0 from it; starts "Brann leans across the counter with a lo...", ends "...as not seen the theft, but he is walking faster than before."

> Brann leans across the counter with a loud, rambling complaint about the price of rope, and the clerk turns toward him with a sigh. Ari's hand moves quick and quiet, and the ledger slides off the wood and into the folds of Ari's coat. The clerk never looks back. Ari has it: a thick book bound in cra...

**len-t4** "With Edrin's own chart of the shoals spread in front of me and Cora pointing out every marker, I steer the skiff through the narrow channel."

- Check line: `Dexterity check: d20 10, ability +1 = 11 against 15. Failure.`
- Check decision: `{"check": {"kind": "ability", "ability": "dexterity", "skill": null, "difficulty": "moderate", "reason": "Steering a skiff through a narrow channel at night is uncertain and failing could run the boat aground, but the chart and Cora's guidance give a clear advantage."}}`
- Story reply: finish stop, 203 completion tokens (0 reasoning), 551 characters to "proposals", 16 from it; starts "{"narration": "Cora's finger jabs at the...", ends "...ll on the harbour wall has begun to toll.", "proposals": []}"

> Cora's finger jabs at the chart, tracing each marker, and Ari hunches over the tiller as the skiff lunges into the channel. The water boils white over a hidden reef on the left. Ari hauls hard to starboard, but the sweep catches the wrong way and the hull grinds against the rock with a shudder that ...

**len-t5** "I wring the rain out of my cloak and ask Brann where we should spend the night."

- Check line: none
- Story reply: finish stop, 204 completion tokens (0 reasoning), 535 characters to "proposals", 16 from it; starts "{"narration": "Brann shakes the rain fro...", ends "...and the lantern on the Gull has gone out.", "proposals": []}"

> Brann shakes the rain from his hair and squints up the coast road, where the sky is already darkening over the cliffs. Ari wrings out the cloak and watches the water run off the hem into the mud. "The fishermen's loft above the salt sheds," Brann says, jerking a thumb toward a huddle of tarred roofs...

**len-t6** "I follow Brann down the quay to the Gull and Lantern and take a corner table."

- Check line: none
- Story reply: finish stop, 217 completion tokens (0 reasoning), 584 characters to "proposals", 16 from it; starts "{"narration": "Brann leads Ari down the ...", ends "...s the cup stays raised a moment too long.", "proposals": []}"

> Brann leads Ari down the slick quay, past coiled nets and a dozing dog, toward the Gull and Lantern, a low building with a bent sign creaking over its door. Inside, the air is thick with pipe smoke and wet wool. Ari takes the corner table, back to the wall, where the satchel can rest against a chair...

**len-t7** "I order a bowl of fish stew and listen to the sailors talk about the storms."

- Check line: none
- Story reply: finish stop, 215 completion tokens (0 reasoning), 607 characters to "proposals", 16 from it; starts "{"narration": "The serving girl sets a s...", ends "...s eyes sliding once across Ari's satchel.", "proposals": []}"

> The serving girl sets a steaming bowl of fish stew in front of Ari, the broth thick with onion and salt. At the bar, two sailors argue over the storms: one swears the swell out past the reef has already claimed a boat, the other insists the Gull will ride out the season if the wind holds. Near the h...

**len-t8** "I ask the innkeeper whether any ship is leaving for the south before the winter."

- Check line: none
- Other outcomes: New fact: Captain Meric of the Gull is preparing to sail south on the morning tide, if the wind holds.; New fact: The broad man in the sailor's coat has been asking about boats and has taken an interest in Ari's satchel.
- Story reply: finish stop, 410 completion tokens (0 reasoning), 542 characters to "proposals", 576 from it; starts "{"narration": "The innkeeper, a stooped ...", ends "...als the man's questions and his interest in the satchel."}]}"

> The innkeeper, a stooped woman with flour-dusted sleeves, wipes down the bar without looking up. "South?" she says. "Only the Gull, and she sails on the morning tide if the wind lets her. Captain Meric's been pacing the quay since dusk, cursing the sky." She tips her head toward the stairs, where th...

**len-t9** "I look over the ledger by candlelight, searching for the name on the sealed letter."

- Check line: none
- Other outcomes: New fact: The ledger stolen from the harbour clerk lists names marked with crosses, and one name is written beside the Gull and...
- Story reply: finish stop, 304 completion tokens (0 reasoning), 530 characters to "proposals", 346 from it; starts "{"narration": "Ari sits back down at the...", ends "...hing the ledger, and it may matter to the sealed letter."}]}"

> Ari sits back down at the corner table and opens the ledger flat beneath the candle. The salt-stiff pages smell of tar and old ink. Columns of cargo weights and tide dates run down each leaf, and near the back a column of names is marked with small crosses. Ari turns to the last page and finds a lin...

**len-t10** "I ask Cora what she knows about the harbour master, Edrin."

- Check line: none
- Story reply: finish stop, 314 completion tokens (0 reasoning), 521 characters to "proposals", 350 from it; starts "{"narration": "Cora sets her cup down an...", ends "... what she knows about Edrin in answer to Ari's question."}]}"

> Cora sets her cup down and glances toward the window, where the harbour office lamp still burns at the end of the quay. "Edrin? Careful man. Keeps the harbour ledgers himself, won't let the clerk touch them, and he's never once been seen drinking at the Gull. The old net-mender says he lost a son to...

**len-t11** "I go up to my room, bar the door and get some sleep."

- Check line: none
- Story reply: finish stop, 205 completion tokens (0 reasoning), 580 characters to "proposals", 16 from it; starts "{"narration": "Ari climbs the creaking s...", ends "...ll, struck once for the turn of the tide.", "proposals": []}"

> Ari climbs the creaking stairs to the narrow room above the Gull and Lantern, drops the satchel against the wall and checks the sealed letter once more before shoving the stool under the latch. The straw mattress smells of salt and old smoke. Below, the murmur of the sailors fades to a low hum, and ...

**len-t12** "At dawn I walk to the harbour office and wait for Edrin to open it."

- Check line: none
- Other outcomes: Applied state updates: 1
- Story reply: finish stop, 339 completion tokens (0 reasoning), 643 characters to "proposals", 250 from it; starts "{"narration": "The grey light is only ju...", ends "...-night climb and is watching Ari closely as they arrive."}]}"

> The grey light is only just creeping over the bay when Ari reaches the harbour office. Gulls wheel low above the quay, and the lamp at the window has burned down to a stub. Edrin's shadow crosses the glass, pauses, then the door creaks open. He looks Ari up and down, eyes lingering on the satchel st...

**len-t13** "I greet Edrin and ask whether my ship can sail today."

- Check line: none
- Other outcomes: Applied state updates: 1
- Story reply: finish stop, 322 completion tokens (0 reasoning), 598 characters to "proposals", 227 from it; starts "{"narration": "Ari steps across the thre...", ends "...wary of the satchel and of Ari's sudden request to sail."}]}"

> Ari steps across the threshold and nods once. "Morning. I'm told the Gull sails on the morning tide, if the wind holds. I'd like to be on her." Edrin doesn't answer at once. He crosses to the desk, turns the chart with two fingers and studies the circled marker before he looks up. "The wind is holdi...

**len-t14** "I show Edrin my carrier papers and ask what the harbour dues are."

- Check line: none
- Other outcomes: Applied state updates: 1
- Story reply: finish stop, 395 completion tokens (0 reasoning), 770 characters to "proposals", 317 from it; starts "{"narration": "Ari loosens the satchel s...", ends "...drin, but he still wants to know what the satchel holds."}]}"

> Ari loosens the satchel strap and sets a folded sheet of carrier's papers on the desk, the seal of the letter-runners' guild pressed clear at the corner. Edrin picks it up with two fingers and reads it slowly, then turns it over as though the back might say something different. "Carriers pay the out...

**len-t15** "I pay the dues and ask him which captains he trusts."

- Check line: none
- Other outcomes: Applied state updates: 1
- Story reply: finish stop, 384 completion tokens (0 reasoning), 717 characters to "proposals", 307 from it; starts "{"narration": "Ari counts four silver an...", ends "...hough he has not yet connected Ari to the stolen ledger."}]}"

> Ari counts four silver and two more onto the desk, the coins clinking against the wood. Edrin sweeps them into a drawer without taking his eyes off the papers. "Trust," he repeats, as though the word tastes of brine. "Meric is honest about his cargo and dishonest about his debts. The Brenna's skippe...

**len-t16** "I thank Edrin and walk along the moorings looking for the Brenna."

- Check line: none
- Other outcomes: Applied state updates: 1
- Story reply: finish stop, 320 completion tokens (0 reasoning), 646 characters to "proposals", 217 from it; starts "{"narration": "Ari nods, tucks the recei...", ends "...atchel, so his suspicion grows as Ari leaves his office."}]}"

> Ari nods, tucks the receipt into the satchel and steps back out into the grey morning. The gulls scatter as the wind flaps the wet canvas along the moorings. Ari walks past the Gull's hauling crew and their coils of stiff, dripping line, past a stack of salt barrels and a dozing dog, searching the q...

**len-t17** "I call up to the Brenna's deck and ask for the captain."

- Check line: none
- Story reply: finish stop, 229 completion tokens (0 reasoning), 623 characters to "proposals", 16 from it; starts "{"narration": "Ari steps onto the wet pl...", ends "...in over once more and does not look away.", "proposals": []}"

> Ari steps onto the wet planks beneath the Brenna's rail and calls up, voice pitched low under the wind. The man in the faded blue jacket finally lifts his head, rope still looped over one shoulder, and studies Ari the way a man weighs a bad bargain. "Captain's below," he says, jerking a thumb toward...

**len-t18** "I tell the captain I need passage south with a sealed letter, no questions asked."

- Check line: none
- Story reply: finish stop, 199 completion tokens (0 reasoning), 525 characters to "proposals", 16 from it; starts "{"narration": "Ari keeps a hand on the s...", ends "...rd and takes one step toward the gangway.", "proposals": []}"

> Ari keeps a hand on the satchel strap and speaks toward the companionway. "Passage south, on the morning tide. I carry a sealed letter and I don't carry questions, and I'll pay what the berth is worth." The man in the faded blue jacket glances down the hatch, then back at Ari. Somewhere below, the w...

**len-t19** "I shake on the price and carry my pack aboard."

- Check line: none
- Story reply: finish stop, 154 completion tokens (0 reasoning), 410 characters to "proposals", 16 from it; starts "{"narration": "Ari sets a hand out, and ...", ends "...ater widen between the hull and the quay.", "proposals": []}"

> Ari sets a hand out, and the captain's grip is dry and firm. A coin passes from palm to palm, and Ari shoulders the pack and climbs the gangway onto the Brenna's wet deck. The man in the faded blue jacket casts off a bow line without a word. Behind them the broad man has stopped at the foot of the g...

**len-t20** "I find a dry spot below deck and check that the letter's seal is still whole."

- Check line: none
- Story reply: finish stop, 217 completion tokens (0 reasoning), 593 characters to "proposals", 16 from it; starts "{"narration": "Ari ducks through the com...", ends "...ld, and footsteps move toward the ladder.", "proposals": []}"

> Ari ducks through the companionway into the low, damp dark below deck, where the bilge smells of tar and old fish. A lantern hangs from a hook near the bulkhead, and beneath it a stack of dry sailcloth offers a spot out of the spray. Ari settles there, pulls the satchel onto the knees and works the ...
