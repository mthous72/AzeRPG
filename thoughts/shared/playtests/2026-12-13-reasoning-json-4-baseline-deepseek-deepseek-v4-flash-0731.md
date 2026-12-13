# Features playtest: deepseek/deepseek-v4-flash-0731

Features merged on 2026-12-13, played through the real `DirectTurnProvider`, `LocalCampaignStore.createCampaign`, `HouseRulesService`, `NpcStateService` and `OutlineService` with a real model (`client/tool/playtest/features_playtest_test.dart`).

| Field | Value |
|---|---|
| Date | 2026-12-13 12:54 |
| Branch | fix/issue-694-reasoning-json |
| Commit | dbcc114 |
| Provider | OpenRouter (openrouter) |
| Model | deepseek/deepseek-v4-flash-0731 |
| Temperature | 0.7 (check decisions 0) |
| Max output | 2048 |
| Requests | 29: 7 check decisions, 21 story turns, 1 other (the model outline) (1 turns failed and were played again) |
| Tokens | 92132 prompt, 27845 completion (turn requests reporting usage: 28; the model outline is not counted) |
| Cost | $0.0138 (28 of 28 turn requests priced) |

## Results

| Scenario | PRs | Expectation | Result | Check line |
|---|---|---|---|---|
| LEN The output limit over a longer run | #687 | Observation: how often a story reply reaches the output limit over 20 turns, and how long its narration and proposals are | note | Strength (Athletics) check with advantage (the situation): d20 16 (rolled 10 and 16), ability +3, proficiency +2 = 21 against 15. Success. / no check / Dexterity (Stealth) check: d20 17, ability +1, proficiency +2 = 20 against 15. Success. / Dexterity check: d20 10, ability +1 = 11 against 15. Failure. / no check / no check / no check / no check / no check / no check / no check / no check / no check / no check / no check / no check / no check / no check / no check / no check |

## Story replies and the output limit

| Measure | Value |
|---|---|
| Story replies | 20 |
| Cut off (finish reason "length") | 2: len-t4, len-t6 |
| Completion tokens: median, largest | 1195, 2048 |
| Replies with reasoning | 20 |

## Story replies and their JSON object (#694)

| Measure | Value |
|---|---|
| Reasoning field sent on story turns | as the app sends it (first: `{"effort":"minimal"}`) |
| Replies with proposals | 12 (12 reasoned, 0 did not) |
| Object with an empty proposals list | 0 (0 reasoned, 0 did not) |
| No object at all (plain prose) | 6 (6 reasoned, 0 did not) |
| No object, but the object is in the reasoning text | 0 |
| No object, and the player was told | 0 |
| Unreadable object | 2 (2 reasoned, 0 did not) |

"pass" and "FAIL" score the prompt text, check lines, status lines and journal only. Whether each narration fits is judged by reading it below.

## LEN The output limit over a longer run

Expectation: Observation: how often a story reply reaches the output limit over 20 turns, and how long its narration and proposals are.


**len-t1** "With Brann holding the knotted rope steady from above, I climb the harbour wall."

- Check line: `Strength (Athletics) check with advantage (the situation): d20 16 (rolled 10 and 16), ability +3, proficiency +2 = 21 against 15. Success.`
- Check decision: `{"check": {"kind": "skill", "ability": "strength", "skill": "athletics", "difficulty": "moderate", "reason": "Climbing a harbour wall with a rope is physically demanding and failure could result in a fall, so a check is needed.", "advantage": "advantage"}}`
- Other outcomes: New fact: The sealed letter is bound for Ashford and must leave Saltmere tonight, before the winter storms close the harbour.; Now at: Saltmere harbour
- Story reply: finish stop, 1559 completion tokens (1119 reasoning), 4831 reasoning characters, 695 characters to "proposals", 1073 from it; starts "{"narration": "Ari's boots find the wet ...", ends "...Ari climbs to the harbour walk and the scene ends there."}]}"

> Ari's boots find the wet stone, the rope held taut above by Brann. Hand over hand, the harbour wall slick with spray, the climb is quick — and in moments Ari is over the parapet, standing on the harbour walk. Below, the harbour of Saltmere: a handful of fishing boats straining at their moorings, the...

**len-t2** "Cora boosts me up from below and I pull myself onto the warehouse roof, her rope already tied off above me."

- Check line: none
- Check decision: `{"check": null}`
- Story reply: finish stop, 752 completion tokens (553 reasoning), 2507 reasoning characters, 485 characters to "proposals", 297 from it; starts "{"narration": "Ari stands on the harbour...", ends "...": "The player action contradicts the established scene."}]}"

> Ari stands on the harbour walk, boots planted on wet stone. Above, Brann coils the rope and calls down something lost in the wind. Edrin watches Ari with a raised eyebrow, the sealed letter still in his hand. "Warehouse roof's the other way," he says, "and Cora's mending nets by the fish sheds, not ...

**len-t3** "While Brann loudly distracts the clerk, I slip the ledger off the counter behind his back."

- Check line: `Dexterity (Stealth) check: d20 17, ability +1, proficiency +2 = 20 against 15. Success.`
- Check decision: `{"check": {"kind": "skill", "ability": "dexterity", "skill": "stealth", "difficulty": "moderate", "reason": "The player attempts to steal a ledger while the clerk is distracted, but the risk of being noticed is real and failure would have consequences."}}`
- Other outcomes: Ari remembers: The harbour ledger logs the sealed letter to sail with the Grey Gull at dusk, marked 'hold for the captain's eyes onl...; New fact: The Grey Gull was logged as damaged and held in harbour yesterday, but is now scheduled to sail at dusk.; New place: Saltmere harbour office; Now at: Saltmere harbour office
- Story reply: finish stop, 1916 completion tokens (1415 reasoning), 6278 reasoning characters, 780 characters to "proposals", 1219 from it; starts "{"narration": "Ari tucks the ledger unde...", ends "...layer"}, "reason": "Ari read both entries in the ledger."}]}"

> Ari tucks the ledger under an arm and steps clear of the counter. The clerk, a thin man with ink-stained fingers, is nodding along to Brann's tale of a three-day gale off the Skerries, his eyes nowhere near the desk. The ledger falls open at the last page. Tonight's sailing is logged in a neat hand:...

**len-t4** "With Edrin's own chart of the shoals spread in front of me and Cora pointing out every marker, I steer the skiff through the narrow channel."

- Check line: `Dexterity check: d20 10, ability +1 = 11 against 15. Failure.`
- Check decision: `{"check": {"kind": "skill", "ability": "dexterity", "skill": null, "difficulty": "moderate", "reason": "Steering a skiff through a narrow channel with a chart and guidance still requires careful handling, and a mistake could run the boat aground or delay the pursuit."}}`
- Other outcomes: The reply reached the output limit, so it may end early and its story updates were skipped.
- Story reply: finish length, 2048 completion tokens (1773 reasoning), 7417 reasoning characters, 711 characters to "proposals", 372 from it; starts "{"narration": "Inside the harbour office...", ends "...t with Ari in the harbour office."}, "reason": "The player's"

> Inside the harbour office, the ledger is still under Ari's arm and the lantern swings in the wind — there is no chart on the counter, no skiff at the door, and no Cora here; she is where Edrin said, mending nets by the fish sheds. As Ari moves toward the quay, the wind slams the door wide and rain c...

**len-t5** "I wring the rain out of my cloak and ask Brann where we should spend the night."

- Check line: none
- Story reply: finish stop, 643 completion tokens (454 reasoning), 1866 reasoning characters, 773 characters to "proposals", 0 from it; starts "Brann grins, rain dripping off the brim ...", ends "... the first grey of evening is already bleeding into the sky."

> Brann grins, rain dripping off the brim of his hat, and jerks a thumb toward the row of buildings past the fish sheds. "The Drowned Gull, down by the chandlery. Warm fire, dry floor, and Old Marra keeps a pot of stew that'll put the storm out of your head. They've rooms if you want one—or a bench by...

**len-t6** "I follow Brann down the quay to the Gull and Lantern and take a corner table."

- Check line: none
- Other outcomes: The reply reached the output limit, so it may end early and its story updates were skipped.
- Story reply: finish length, 2048 completion tokens (1681 reasoning), 7048 reasoning characters, 899 characters to "proposals", 514 from it; starts "{"narration": "Brann shoulders through t...", ends "..., "visibility": "player", "discovery": "visited"}, "reason":"

> Brann shoulders through the door of the Drowned Gull—the sign swinging overhead reads The Gull and Lantern, though no one in Saltmere calls it that. Warm air and the smell of woodsmoke and stew hit Ari full in the face. Old Marra, a grey-haired woman with a scarred wooden ladle, glances up from the ...

**len-t7** "I order a bowl of fish stew and listen to the sailors talk about the storms."

- Check line: none
- Other outcomes: New fact: The Grey Gull's captain is Toren, and her hull was patched overnight after Edrin signed her out to sail at dusk.; New place: The Gull and Lantern; Now at: The Gull and Lantern
- Story reply: finish stop, 1588 completion tokens (683 reasoning), 2993 reasoning characters, 2602 characters to "proposals", 915 from it; starts "Old Marra sets down a clay bowl of fish ...", ends "...he fishermen describe the repair and the captain's name."}]}"

> Old Marra sets down a clay bowl of fish stew, the broth dark with pepper and herbs, steam curling into the lantern light. Ari eats; the heat spreads slow and welcome. Around the room the talk is low, punctuated by the rattle of the window in its frame. At the next table, two fishermen argue over a m...

**len-t8** "I ask the innkeeper whether any ship is leaving for the south before the winter."

- Check line: none
- Other outcomes: New fact: The coaster Windbiter refused to carry Edrin's letter and sailed north three days ago instead of south to Ashford.
- Story reply: finish stop, 700 completion tokens (455 reasoning), 1976 reasoning characters, 637 characters to "proposals", 292 from it; starts "{"narration": "Old Marra sets down the l...", ends "... false}, "reason": "Old Marra tells Ari this in the inn."}]}"

> Old Marra sets down the ladle and wipes her hands on her apron, looking at Ari with those sharp eyes. "South? There's one ship with a cleared berth, and she's the Grey Gull, riding at her mooring till dusk. The rest are battened down or gone before the blow." She nods toward the window. "Three days ...

**len-t9** "I look over the ledger by candlelight, searching for the name on the sealed letter."

- Check line: none
- Other outcomes: Ari remembers: The Grey Gull's ledger entry gives no sender or addressee for the sealed letter—only 'destination Ashford, hold for t...; New fact: The sealed letter's ledger entry names no sender or addressee, only its destination, Ashford.
- Story reply: finish stop, 1555 completion tokens (1151 reasoning), 5022 reasoning characters, 936 characters to "proposals", 662 from it; starts "{"narration": "Ari turns the ledger page...", ends "..."}, "reason": "Ari saw the entry directly in the ledger."}]}"

> Ari turns the ledger pages by candlelight. Most entries are in the clerk's neat hand—ship, cargo, berth, time. Tonight's entry for the Grey Gull is different: the ink is heavier, the letters pressed harder into the page, and the line for the letter reads only 'one sealed letter, destination Ashford,...

**len-t10** "I ask Cora what she knows about the harbour master, Edrin."

- Check line: none
- Story reply: finish stop, 584 completion tokens (361 reasoning), 1495 reasoning characters, 902 characters to "proposals", 0 from it; starts "Ari scans the common room for Cora, but ...", ends "...ammers the window as the card game by the window goes quiet."

> Ari scans the common room for Cora, but she's not there — net-mending by the fish sheds, as Edrin said. Old Marra catches the look and sets down her ladle, wiping her hands on her apron. "Cora won't be in till the rain lets up. But if it's Edrin you're asking about, I can tell you enough." She nods ...

**len-t11** "I go up to my room, bar the door and get some sleep."

- Check line: none
- Story reply: finish stop, 1195 completion tokens (1036 reasoning), 4356 reasoning characters, 616 characters to "proposals", 0 from it; starts "Ari bars the door and lies down on the n...", ends "...y. He says the letter sails now, or it doesn't sail at all.""

> Ari bars the door and lies down on the narrow bed. The rain hammers the roof and the wind rattles the shutters, but the climb and the cold have done their work—sleep comes quickly, deep and dreamless. Sometime later, a sound cuts through the storm. Not thunder. A shout, close, then the heavy thump o...

**len-t12** "At dawn I walk to the harbour office and wait for Edrin to open it."

- Check line: none
- Other outcomes: Edrin toward Ari: friendly (the courier who came for the letter); Now at: Saltmere harbour office
- Story reply: finish stop, 969 completion tokens (649 reasoning), 2776 reasoning characters, 809 characters to "proposals", 411 from it; starts "{"narration": "Dawn breaks grey over Sal...", ends "...rry the letter on the Grey Gull and offers them passage."}]}"

> Dawn breaks grey over Saltmere. The harbour office door is shut, the lantern dark behind its salt-crusted glass. The rain has eased to a thin drizzle, and the quay is quiet except for the Grey Gull at her mooring, men moving on her deck, a single lantern swinging against the hull's fresh patch. Then...

**len-t13** "I greet Edrin and ask whether my ship can sail today."

- Check line: none
- Other outcomes: Ari remembers: Edrin said the Grey Gull can sail if the wind holds and the hull patch holds; the channel runs clear at slack tide, a...
- Story reply: finish stop, 1322 completion tokens (745 reasoning), 3239 reasoning characters, 1836 characters to "proposals", 421 from it; starts "Edrin looks at Ari, rain beading on the ...", ends "...l sail within the hour if the crates match the manifest."}]}"

> Edrin looks at Ari, rain beading on the brim of his hat, and for a moment says nothing. Then he sets the sealed letter down on the ledger and turns the page to tonight's entry. "She can sail," he says slowly, "if the wind holds true and the patch on her hull holds salt. The storm's breaking early—th...

**len-t14** "I show Edrin my carrier papers and ask what the harbour dues are."

- Check line: none
- Story reply: finish stop, 680 completion tokens (481 reasoning), 2117 reasoning characters, 818 characters to "proposals", 0 from it; starts "Edrin takes the papers, holding them up ...", ends "...he first pale light of the breaking storm touches the water."

> Edrin takes the papers, holding them up to the grey light from the door. He reads them slowly, the way a man reads anything he's decided to trust, then hands them back with a nod. "Carrier's papers, in order. Saltmere's dues for a letter are two coppers, but the Grey Gull's manifest already carries ...

**len-t15** "I pay the dues and ask him which captains he trusts."

- Check line: none
- Other outcomes: Ari remembers: Edrin trusts Toren's seamanship above all others on the coast, but signed the Grey Gull out only because the letter c...; New fact: The Windbiter's master is named Harlo; he sailed north with half-empty holds rather than carry Edrin's letter.
- Story reply: finish stop, 905 completion tokens (485 reasoning), 2097 reasoning characters, 1062 characters to "proposals", 577 from it; starts "{"narration": "Edrin sets the pen down a...", ends "...er"}, "reason": "Edrin named the captain and his choice."}]}"

> Edrin sets the pen down and looks out at the Grey Gull, her patch gleaming wet in the grey light. "Trust? I trust Toren's hands on a tiller more than any man on this coast—he's brought her through worse than this blow, and he's never lost a cargo on my watch." He pauses, and his jaw tightens. "But t...

**len-t16** "I thank Edrin and walk along the moorings looking for the Brenna."

- Check line: none
- Story reply: finish stop, 910 completion tokens (704 reasoning), 3119 reasoning characters, 817 characters to "proposals", 0 from it; starts "Ari walks the length of the quay, readin...", ends "...uay—the count is done, and the ship is nearly ready to cast."

> Ari walks the length of the quay, reading the names painted on the sterns in the grey morning light. The Grey Gull rides at her mooring, Toren's crew moving crates across her deck. Beyond her, the fishing boats sit battened down—the Storm Petrel, the Maiden's Rest, a dozen others with patched sails ...

**len-t17** "I call up to the Brenna's deck and ask for the captain."

- Check line: none
- Story reply: finish stop, 727 completion tokens (260 reasoning), 1136 reasoning characters, 1570 characters to "proposals", 255 from it; starts "Ari cups hands to the mouth and calls up...", ends "...s a ship that does not exist in the established setting."}]}"

> Ari cups hands to the mouth and calls up toward the moored boats, but the name dies in the drizzle. No ship answers. The dockhand, coiling rope a few paces off, looks up and shakes his head. "Told you, friend—no Brenna on these stones, not ever. If you're calling for a ship that isn't here, you're c...

**len-t18** "I tell the captain I need passage south with a sealed letter, no questions asked."

- Check line: none
- Other outcomes: New place: Grey Gull; Now at: Grey Gull
- Story reply: finish stop, 1870 completion tokens (1488 reasoning), 6229 reasoning characters, 628 characters to "proposals", 813 from it; starts "{"narration": "Toren looks at Ari for a ...", ends "...cepts Ari aboard as the courier carrying Edrin's letter."}]}"

> Toren looks at Ari for a long moment, the drizzle beading on his beard. Then he nods, once, and jerks his head toward the deck. "No questions is the only kind of cargo I like," he says, voice carrying over the water. "Get aboard—the tide's already turning, and Edrin's letter's the last thing on my m...

**len-t19** "I shake on the price and carry my pack aboard."

- Check line: none
- Other outcomes: Ari remembers: Shook on passage with Toren and boarded the Grey Gull as she cast off from Saltmere for Ashford, with the sealed lett...
- Story reply: finish stop, 1229 completion tokens (810 reasoning), 3509 reasoning characters, 1029 characters to "proposals", 613 from it; starts "{"narration": "Ari steps onto the gangpl...", ends "...andshake and gave a berth, a gesture of practical trust."}]}"

> Ari steps onto the gangplank, the wet boards ringing underfoot, and the crew eye the pack with quick, measuring glances before turning back to their lines. Toren meets Ari at the rail, grips the hand in a hard, dry shake, and nods toward the hatch. "Your bunk's below, port side, under the lantern. S...

**len-t20** "I find a dry spot below deck and check that the letter's seal is still whole."

- Check line: none
- Story reply: finish stop, 663 completion tokens (457 reasoning), 1949 reasoning characters, 900 characters to "proposals", 0 from it; starts "Ari finds a dry spot among the counted c...", ends "... means nothing Ari has ever seen on a carrier's seal before."

> Ari finds a dry spot among the counted crates, beneath the swinging lantern, and settles with the pack. The letter comes out wrapped in oilcloth. The seal is whole—a thumb-sized disc of dark wax, still faintly pliant at the edges, as if pressed within the last day. The impression is clean and sharp:...

len-t4 story reply, cut off at the output limit:

```text
{"narration": "Inside the harbour office, the ledger is still under Ari's arm and the lantern swings in the wind — there is no chart on the counter, no skiff at the door, and no Cora here; she is where Edrin said, mending nets by the fish sheds. As Ari moves toward the quay, the wind slams the door wide and rain comes in hard and sideways. On the water, a small boat that tried the channel a moment ago is caught by a cross-swell and driven against the harbour wall with a crack of timber; its crew haul it back to the stones, swearing. Edrin turns, rain streaming off his coat, and calls over the gale: \"That's the channel, soldier. No boat gets out tonight — unless you've got a letter worth the risk.\"", "proposals": [{"type": "continuity_warning", "updates": {"problem": "Ari does not have Edrin's chart of the shoals; the sheet lists no such item."}, "reason": "The player's action assumed a chart Ari never took."}, {"type": "continuity_warning", "updates": {"problem": "Cora is mending nets by the fish sheds, not with Ari in the harbour office."}, "reason": "The player's
```

len-t6 story reply, cut off at the output limit:

```text
{"narration": "Brann shoulders through the door of the Drowned Gull—the sign swinging overhead reads The Gull and Lantern, though no one in Saltmere calls it that. Warm air and the smell of woodsmoke and stew hit Ari full in the face. Old Marra, a grey-haired woman with a scarred wooden ladle, glances up from the hearth and nods toward a corner table. Ari sits; the bench is worn smooth, the table scarred with years of knives and mugs. The common room is half full—fishermen talking low, a card game by the window. Brann drops onto the bench opposite and waves for two ales. Old Marra comes over, sets down a tankard, and looks at Ari with sharp eyes. \"You're the one with the letter, then. Word travels fast on a storm night.\" She jerks her head toward the window, where the harbour lights are already blurring in the rain. \"Grey Gull's still at her mooring. But she won't be, come dusk.\"", "proposals": [{"type": "location", "updates": {"name": "The Drowned Gull", "aliases": ["The Gull and Lantern"], "kind": "building", "building_type": "inn or tavern", "description": "A low-beamed tavern by the chandlery, warm with woodsmoke and stew. The sign over the door reads The Gull and Lantern, though everyone calls it the Drowned Gull.", "parent": "Saltmere harbour", "links": [{"to": "Saltmere harbour", "direction": "west", "distance": "near"}], "visibility": "player", "discovery": "visited"}, "reason":
```
