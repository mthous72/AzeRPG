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
| Requests | 28: 7 check decisions, 20 story turns, 1 other (the model outline) |
| Tokens | 114869 prompt, 22909 completion (turn requests reporting usage: 27; the model outline is not counted) |
| Cost | $0.0190 (27 of 27 turn requests priced) |

## Results

| Scenario | PRs | Expectation | Result | Check line |
|---|---|---|---|---|
| LEN The output limit over a longer run | #687 | Observation: how often a story reply reaches the output limit over 20 turns, and how long its narration and proposals are | note | Strength check with advantage (the situation): d20 16 (rolled 10 and 16), ability +3 = 19 against 15. Success. / no check / Dexterity (Sleight of Hand) check with advantage (the situation): d20 17 (rolled 17 and 8), ability +1 = 18 against 15. Success. / Dexterity check with advantage (the situation): d20 14 (rolled 10 and 14), ability +1 = 15 against 15. Success. / no check / no check / no check / no check / no check / no check / no check / no check / no check / no check / no check / no check / no check / no check / no check / no check |

## Story replies and the output limit

| Measure | Value |
|---|---|
| Story replies | 20 |
| Cut off (finish reason "length") | 0 |
| Completion tokens: median, largest | 1078, 1452 |
| Replies with reasoning | 20 |

## Story replies and their JSON object (#694)

| Measure | Value |
|---|---|
| Reasoning field sent on story turns | overridden: drop (first: `null`) |
| Replies with proposals | 11 (11 reasoned, 0 did not) |
| Object with an empty proposals list | 2 (2 reasoned, 0 did not) |
| No object at all (plain prose) | 7 (7 reasoned, 0 did not) |
| No object, but the object is in the reasoning text | 0 |
| No object, and the player was told | 0 |
| Unreadable object | 0 (0 reasoned, 0 did not) |

"pass" and "FAIL" score the prompt text, check lines, status lines and journal only. Whether each narration fits is judged by reading it below.

## LEN The output limit over a longer run

Expectation: Observation: how often a story reply reaches the output limit over 20 turns, and how long its narration and proposals are.


**len-t1** "With Brann holding the knotted rope steady from above, I climb the harbour wall."

- Check line: `Strength check with advantage (the situation): d20 16 (rolled 10 and 16), ability +3 = 19 against 15. Success.`
- Check decision: `{"check": {"kind": "ability", "ability": "strength", "skill": null, "difficulty": "moderate", "reason": "Climbing a harbour wall is uncertain and a fall would matter, and Brann holding the rope from above gives the climber a clear helping edge.", "advantage": "advantage"}}`
- Story reply: finish stop, 564 completion tokens (304 reasoning), 731 characters to "proposals", 0 from it; starts "Ari sets a boot against a crack in the w...", ends "...n." He taps the ledger against his palm. "Show me the seal.""

> Ari sets a boot against a crack in the wet stone and pulls. Brann's rope goes taut above, and the first two courses of the harbour wall give under Ari's weight without slipping. Salt spray stings the knuckles, but the grip holds on each ledge, and within a minute Ari's hand closes over the iron clea...

**len-t2** "Cora boosts me up from below and I pull myself onto the warehouse roof, her rope already tied off above me."

- Check line: none
- Check decision: `{"check": null}`
- Story reply: finish stop, 914 completion tokens (682 reasoning), 665 characters to "proposals", 0 from it; starts "The rope creaks as the boost lifts Ari's...", ends "..., then turns toward the warehouse yard with the lamp raised."

> The rope creaks as the boost lifts Ari's weight, and Ari's knee finds a gutter bracket. Ari pulls up over the lip of the warehouse roof, where the slates are slick with spray and the rope is already knotted around a squat brick chimney. Below, the figure at the foot of the wall lets out slack and sa...

**len-t3** "While Brann loudly distracts the clerk, I slip the ledger off the counter behind his back."

- Check line: `Dexterity (Sleight of Hand) check with advantage (the situation): d20 17 (rolled 17 and 8), ability +1 = 18 against 15. Success.`
- Check decision: `{"check": {"kind": "skill", "ability": "dexterity", "skill": "Sleight of Hand", "difficulty": "moderate", "reason": "Lifting the ledger unseen from behind the clerk's back is uncertain and failure would alert him, and Brann's loud distraction gives the player an edge.", "advantage": "advantage"}}`
- Story reply: finish stop, 1446 completion tokens (861 reasoning), 1302 characters to "proposals", 373 from it; starts "Brann's voice cracks across the quay as ...", ends "... counter, but the established scene has Ari on the roof."}]}"

> Brann's voice cracks across the quay as he starts shouting at the clerk by the office door, loud enough to turn heads toward the gate. Ari is still on the warehouse roof, so the ledger on the bench is out of reach. Ari leans over the coping and lowers a hand along the rope, and the ledger's leather ...

**len-t4** "With Edrin's own chart of the shoals spread in front of me and Cora pointing out every marker, I steer the skiff through the narrow channel."

- Check line: `Dexterity check with advantage (the situation): d20 14 (rolled 10 and 14), ability +1 = 15 against 15. Success.`
- Check decision: `{"check": {"kind": "skill", "ability": "dexterity", "skill": "sailing", "difficulty": "moderate", "reason": "Steering a skiff through a narrow channel of shoals is uncertain and grounding would matter, and the player has an accurate chart and Cora's help calling out markers.", "advantage": "advantage"}}`
- Story reply: finish stop, 1452 completion tokens (859 reasoning), 1462 characters to "proposals", 230 from it; starts "Ari has no chart in hand. Edrin's chart ...", ends "... "The player's action assumes a chart Ari does not have."}]}"

> Ari has no chart in hand. Edrin's chart of the shoals is still on the quay, and the only paper Ari has is the ledger inside the coat. From the warehouse roof, Ari can see the channel below, where a row of lanterns on iron poles marks the safe water between the reef stakes. At the foot of the wall, C...

**len-t5** "I wring the rain out of my cloak and ask Brann where we should spend the night."

- Check line: none
- Other outcomes: New place: The Gull's Loft
- Story reply: finish stop, 1274 completion tokens (659 reasoning), 1296 characters to "proposals", 368 from it; starts "Brann breaks off mid-shout and glances u...", ends "...n": "Brann names the loft as a place to spend the night."}]}"

> Brann breaks off mid-shout and glances up at the roofline, then drops his voice to a hiss that carries over the water. "The Gull's Loft, behind the fish market. Mags keeps dry hay up there and never asks what's in a coat." He jerks his chin toward the clerk, who has stopped waving his hand and is wa...

**len-t6** "I follow Brann down the quay to the Gull and Lantern and take a corner table."

- Check line: none
- Story reply: finish stop, 957 completion tokens (525 reasoning), 1206 characters to "proposals", 0 from it; starts "The Gull's Loft sits up a flight of salt...", ends "... after the intruders, so he is now actively hunting them."}]"

> The Gull's Loft sits up a flight of salt-warped stairs behind the fish market, where the smell of brine gives way to wood smoke and wet wool. Brann takes the steps two at a time and pushes through a low door into a long room under the rafters. Lamps hang from hooks, and most of the floor is covered ...

**len-t7** "I order a bowl of fish stew and listen to the sailors talk about the storms."

- Check line: none
- Story reply: finish stop, 1108 completion tokens (666 reasoning), 1271 characters to "proposals", 28 from it; starts "Mags sets a steaming bowl of fish stew i...", ends "...ct below. : (Note: the previous "proposals" JSON was prose.)"

> Mags sets a steaming bowl of fish stew in front of Ari, with a heel of dark bread and a spoon, and tells Brann to put it on his tab. Ari's corner table sits near the shutters, where the talk from the far end of the loft carries clearly. Three sailors in tarred oilskins are arguing over a map weighte...

**len-t8** "I ask the innkeeper whether any ship is leaving for the south before the winter."

- Check line: none
- Other outcomes: New fact: The Tern, a coaster from Dunmere, is lying at the second pier of Saltmere and hopes to sail for Port Ysolde on the mo...
- Story reply: finish stop, 820 completion tokens (375 reasoning), 762 characters to "proposals", 398 from it; starts "{"narration": "Mags considers the questi...", ends "...which may matter for getting the letter out of Saltmere."}]}"

> Mags considers the question for a moment, her floury hands still on her apron. "One," she says. "The Tern, a coaster out of Dunmere, lying at the second pier. Her master, Hask, wants to be gone by the morning tide to Port Ysolde, and he's already paid the harbour fee. Edrin hasn't signed her clearan...

**len-t9** "I look over the ledger by candlelight, searching for the name on the sealed letter."

- Check line: none
- Story reply: finish stop, 1283 completion tokens (597 reasoning), 1629 characters to "proposals", 295 from it; starts "The candle stub on the corner table thro...", ends "...d letter that Ari does not carry according to the sheet."}]}"

> The candle stub on the corner table throws a yellow circle across the scored wood. Ari turns the ledger toward the light and works through the stiff pages. They are columns in Edrin's cramped hand: vessel names, home ports, tonnage, harbour fees, and a small seal-mark beside each cleared hull. Most ...

**len-t10** "I ask Cora what she knows about the harbour master, Edrin."

- Check line: none
- Story reply: finish stop, 713 completion tokens (396 reasoning), 863 characters to "proposals", 16 from it; starts "{"narration": "Cora is not in the loft. ...", ends "...to move again, slowly, toward the stairs.", "proposals": []}"

> Cora is not in the loft. The stairs stay empty, and the only people near the corner table are Brann, who is turning his cup slowly on the scored wood, and Mags at her barrel. Brann glances at the shutters before he answers. "Cora's gone back down to the skiff. She knows Edrin better than most of us,...

**len-t11** "I go up to my room, bar the door and get some sleep."

- Check line: none
- Story reply: finish stop, 934 completion tokens (609 reasoning), 958 characters to "proposals", 0 from it; starts "{"narration": "The room Mags keeps under...", ends "...ite evenly, \"Open this, or I will have it broken open.\""}]"

> The room Mags keeps under the eaves is little more than a cot, a shuttered slit of window and a door with a wooden bar on the inside. Ari drops the bar into its brackets and lies down with the ledger still inside the coat. Hay rustles below as the loft settles, and the sailors' voices fade one by on...

**len-t12** "At dawn I walk to the harbour office and wait for Edrin to open it."

- Check line: none
- Other outcomes: Applied state updates: 1
- Story reply: finish stop, 1409 completion tokens (803 reasoning), 1387 characters to "proposals", 381 from it; starts "{"narration": "The voice on the landing ...", ends "... ledger, and he now confronts Ari at the office at dawn."}]}"

> The voice on the landing waits a long moment, then says that Edrin will be at the harbour office when the light comes, and that he expects the traveller to be there too. The lamplight slides back under the door and the boots go down the stairs, one step at a time. Two sets of feet settle on the land...

**len-t13** "I greet Edrin and ask whether my ship can sail today."

- Check line: none
- Story reply: finish stop, 1059 completion tokens (702 reasoning), 1047 characters to "proposals", 0 from it; starts "Edrin's pen stops above the page. He stu...", ends "...s confirmed the theft and now faces the intruder directly."}"

> Edrin's pen stops above the page. He studies Ari for a moment, then at the strap showing from the coat. "I have no vessel on my books under your name," he says. "The only hull asking me for clearance this morning is the Tern, and her master has not yet paid for the inspection she still owes me." He ...

**len-t14** "I show Edrin my carrier papers and ask what the harbour dues are."

- Check line: none
- Story reply: finish stop, 1097 completion tokens (720 reasoning), 1095 characters to "proposals", 0 from it; starts "Ari's hand goes to the coat, but nothing...", ends "...ri carries nothing beyond what the story has established."}]"

> Ari's hand goes to the coat, but nothing comes out of it except the ledger's strap, which hangs loose at the collar. Edrin's eyes stay on the empty palm, then on the leather. "Papers," he says, and his tone does not soften. "Then you have none that this office recognises. For a man with no papers th...

**len-t15** "I pay the dues and ask him which captains he trusts."

- Check line: none
- Story reply: finish stop, 1031 completion tokens (610 reasoning), 908 characters to "proposals", 267 from it; starts "{"narration": "Ari's hands turn out the ...", ends "...othing carried, so the payment cannot be made as stated."}]}"

> Ari's hands turn out the coat's pockets, and nothing falls onto the bench but lint and a few crumbs of Mags's bread. There is no coin in them. Edrin watches the empty hands without any change in his face, then makes a small note on the blank sheet. "Then the dues will be entered as owed," he says. "...

**len-t16** "I thank Edrin and walk along the moorings looking for the Brenna."

- Check line: none
- Other outcomes: New fact: Ari's harbour dues are recorded as owed in Edrin's office and must be paid there.
- Story reply: finish stop, 1078 completion tokens (695 reasoning), 799 characters to "proposals", 286 from it; starts "{"narration": "Ari leaves the harbour of...", ends "...s owed in his office after Ari emptied the coat pockets."}]}"

> Ari leaves the harbour office as Hask steps aside to let the clerk through, and Edrin's pen is already moving again over the blank sheet. Out on the second pier the mooring lines are being doubled. Men haul on hemp hawsers while a clerk with a wax slate walks the row, reading names painted on the st...

**len-t17** "I call up to the Brenna's deck and ask for the captain."

- Check line: none
- Story reply: finish stop, 778 completion tokens (547 reasoning), 700 characters to "proposals", 0 from it; starts "Ari calls up toward the empty berth at t...", ends "...y they only closed the gate after she had cleared the reef.""

> Ari calls up toward the empty berth at the outer pier. The wind carries the words off the water, and nothing answers from the reef end. A pair of gulls lift from the slack line and settle again farther out. Along the planks, the Tern's crew stop their work and look over the rail. Hask comes to the T...

**len-t18** "I tell the captain I need passage south with a sealed letter, no questions asked."

- Check line: none
- Other outcomes: New fact: The Brenna left her berth on the outer pier on the ebb before the north gate was shut, and her mooring line was cut c...
- Story reply: finish stop, 1186 completion tokens (720 reasoning), 641 characters to "proposals", 614 from it; starts "{"narration": "Hask's eyes drop to Ari's...", ends "...eason": "Hask told Ari this directly at the Tern's rail."}]}"

> Hask's eyes drop to Ari's empty hands and then to the strap at the collar. He turns his cap over once in his fist. "A sealed letter, and no questions asked. On my deck, with Edrin's clerk counting my casks?" Behind him, two of the Tern's crew stop coiling line and look at each other. "I sail on the ...

**len-t19** "I shake on the price and carry my pack aboard."

- Check line: none
- Story reply: finish stop, 1381 completion tokens (681 reasoning), 1637 characters to "proposals", 322 from it; starts "Hask's grip is hard and brief, and he do...", ends "...aracter sheet shows Ari carries nothing and has no gold."}]}"

> Hask's grip is hard and brief, and he does not let go until the price is said aloud: passage to Port Ysolde, paid on arrival, against a letter that Ari has not yet produced. The Tern's crew watch the handshake without comment. Ari has no pack to lift from the planks, and nothing but the ledger's str...

**len-t20** "I find a dry spot below deck and check that the letter's seal is still whole."

- Check line: none
- Story reply: finish stop, 772 completion tokens (417 reasoning), 618 characters to "proposals", 370 from it; starts "{"narration": "Ari ducks through the hat...", ends "...rries only the ledger and has not yet produced a letter."}]}"

> Ari ducks through the hatch and down a short ladder into the Tern's forward hold, where the air smells of brine and wet hemp. Salt casks are lashed in rows under the beams, and a lantern hangs unlit from a hook. Ari pats the coat from collar to hem. The only weight inside it is the ledger, and no se...
