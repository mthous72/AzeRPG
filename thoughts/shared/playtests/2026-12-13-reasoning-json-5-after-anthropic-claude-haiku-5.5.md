# Features playtest: anthropic/claude-haiku-5.5

Features merged on 2026-12-13, played through the real `DirectTurnProvider`, `LocalCampaignStore.createCampaign`, `HouseRulesService`, `NpcStateService` and `OutlineService` with a real model (`client/tool/playtest/features_playtest_test.dart`).

| Field | Value |
|---|---|
| Date | 2026-12-13 13:01 |
| Branch | fix/issue-694-reasoning-json |
| Commit | dbcc114 |
| Provider | OpenRouter (openrouter) |
| Model | anthropic/claude-haiku-5.5 |
| Temperature | 0.7 (check decisions 0) |
| Max output | 2048 |
| Requests | 29: 4 check decisions, 20 story turns, 4 follow-ups for missing updates (#694), 1 other (the model outline) |
| Tokens | 128519 prompt, 7400 completion (turn requests reporting usage: 28; the model outline is not counted) |
| Cost | $0.0121 (28 of 28 turn requests priced) |

## Results

| Scenario | PRs | Expectation | Result | Check line |
|---|---|---|---|---|
| LEN The output limit over a longer run | #687 | Observation: how often a story reply reaches the output limit over 20 turns, and how long its narration and proposals are | note | Strength (Athletics) check with advantage (the situation): d20 16 (rolled 10 and 16), ability +3, proficiency +2 = 21 against 15. Success. / Strength (Athletics) check: d20 20, ability +3, proficiency +2 = 25 against 10. Success. / Dexterity (Sleight of Hand) check with advantage (the situation): d20 17 (rolled 17 and 8), ability +1 = 18 against 15. Success. / Wisdom check: d20 10, ability +1 = 11 against 15. Failure. / no check / no check / no check / no check / no check / no check / no check / no check / no check / no check / no check / no check / no check / no check / no check / no check |

## Story replies and the output limit

| Measure | Value |
|---|---|
| Story replies | 20 |
| Cut off (finish reason "length") | 0 |
| Completion tokens: median, largest | 254, 673 |
| Replies with reasoning | 0 |

## Story replies and their JSON object (#694)

| Measure | Value |
|---|---|
| Reasoning field sent on story turns | as the app sends it (first: `{"enabled":false}`) |
| Replies with proposals | 5 (0 reasoned, 5 did not) |
| Object with an empty proposals list | 11 (0 reasoned, 11 did not) |
| No object at all (plain prose) | 4 (0 reasoned, 4 did not) |
| No object, but the object is in the reasoning text | 0 |
| No object: a follow-up was sent | 4 |
| No object: updates recovered (no notice) | 4 |
| No object: recovered with at least one proposal | 4 |
| No object, and the player was told | 0 |
| No object, silently (no follow-up, no notice) | 0 |
| Unreadable object | 0 (0 reasoned, 0 did not) |

"pass" and "FAIL" score the prompt text, check lines, status lines and journal only. Whether each narration fits is judged by reading it below.

## LEN The output limit over a longer run

Expectation: Observation: how often a story reply reaches the output limit over 20 turns, and how long its narration and proposals are.


**len-t1** "With Brann holding the knotted rope steady from above, I climb the harbour wall."

- Check line: `Strength (Athletics) check with advantage (the situation): d20 16 (rolled 10 and 16), ability +3, proficiency +2 = 21 against 15. Success.`
- Check decision: `{"check": {"kind": "skill", "ability": "strength", "skill": "athletics", "difficulty": "moderate", "reason": "Climbing a harbour wall is uncertain and a fall would matter, though Brann's steady rope gives the climber a real advantage.", "advantage": "advantage"}}`
- Story reply: finish stop, 169 completion tokens (0 reasoning), 443 characters to "proposals", 16 from it; starts "{"narration": "Brann's grip on the knott...", ends "...to be lowered before the next swell hits.", "proposals": []}"

> Brann's grip on the knotted rope holds firm as Ari sets a boot against the wet stone and hauls upward. The wall is slick with spray, but the old soldier's reach finds each knot, and within a few breaths Ari's fingers catch the lip of the parapet. Below, the harbour lamps flicker in the rising wind. ...

**len-t2** "Cora boosts me up from below and I pull myself onto the warehouse roof, her rope already tied off above me."

- Check line: `Strength (Athletics) check: d20 20, ability +3, proficiency +2 = 25 against 10. Success.`
- Check decision: `{"check": {"kind": "ability", "ability": "strength", "skill": "athletics", "difficulty": "easy", "reason": "Cora's boost and the secured rope give the player a clear helping hand, so hauling onto the roof is a modest climb with advantage."}}`
- Story reply: finish stop, 379 completion tokens (0 reasoning), 1040 characters to "proposals", 20 from it; starts "Cora's hands lock under Ari's boot and s...", ends "...er, and the wind is already building.", "proposals": []} ```"

> Cora's hands lock under Ari's boot and shove, and the rope she tied off above goes taut as Ari heaves up over the edge. Tiles shift and clatter under a knee, then hold. From the roof the whole harbour opens out: the storm-grey water, the boats straining at their moorings, and the lamp at the quay's ...

**len-t3** "While Brann loudly distracts the clerk, I slip the ledger off the counter behind his back."

- Check line: `Dexterity (Sleight of Hand) check with advantage (the situation): d20 17 (rolled 17 and 8), ability +1 = 18 against 15. Success.`
- Check decision: `{"check": {"kind": "ability", "ability": "dexterity", "skill": "sleight_of_hand", "difficulty": "moderate", "reason": "Lifting a ledger from behind a clerk's back while his attention is drawn elsewhere is uncertain and failure would expose the theft.", "advantage": "advantage"}}`
- Story reply: finish stop, 200 completion tokens (0 reasoning), 550 characters to "proposals", 16 from it; starts "{"narration": "Brann sets his elbows on ...", ends "...at him, doesn't look back at the counter.", "proposals": []}"

> Brann sets his elbows on the counter and starts a long, loud complaint about the harbour fees, his voice rising until the clerk turns to answer him. Behind the clerk's back the ledger lies open beside a stack of wax-sealed papers. Ari's hand closes on its leather edge, and it lifts clean away withou...

**len-t4** "With Edrin's own chart of the shoals spread in front of me and Cora pointing out every marker, I steer the skiff through the narrow channel."

- Check line: `Wisdom check: d20 10, ability +1 = 11 against 15. Failure.`
- Check decision: `{"check": {"kind": "ability", "ability": "wisdom", "skill": null, "difficulty": "moderate", "reason": "Navigating a narrow, shoal-filled channel by reading an unfamiliar chart with a companion's help is uncertain and running aground would matter, so it needs a Wisdom check with advantage for the chart and Cora's guidance."}}`
- Other outcomes: Applied state updates: 1; New fact: The bell buoy in the harbour channel has started ringing again after a long silence.
- Story reply: finish stop, 259 completion tokens (0 reasoning), 738 characters to "proposals", 0 from it; starts "The channel is a grey ribbon between bla...", ends "... He is shouting at the bell buoy, which has started to ring."

> The channel is a grey ribbon between black teeth of rock, and the skiff answers Ari's hand slowly, the tiller stiff with salt. Cora's finger jabs at each marker in turn, and Ari reads them against the chart pinned under the lantern: the twin cairns, the broken spar, the bell buoy that has not rung s...

**len-t5** "I wring the rain out of my cloak and ask Brann where we should spend the night."

- Check line: none
- Story reply: finish stop, 208 completion tokens (0 reasoning), 581 characters to "proposals", 16 from it; starts "{"narration": "Ari wrings the rain from ...", ends "...say whether it is a warning or a summons.", "proposals": []}"

> Ari wrings the rain from the cloak and glances back toward the quay, where Edrin's shouting still carries over the water and the buoy keeps ringing. Brann shakes the wet from his hair and jerks his chin toward the dark roofs above the harbour road. He knows a loft above a fishmonger's shed near the ...

**len-t6** "I follow Brann down the quay to the Gull and Lantern and take a corner table."

- Check line: none
- Story reply: finish stop, 242 completion tokens (0 reasoning), 662 characters to "proposals", 16 from it; starts "{"narration": "Ari follows Brann along t...", ends "..., then back to his cup, and says nothing.", "proposals": []}"

> Ari follows Brann along the wet quay, past the coiled nets and the shuttered chandlery, until the Gull and Lantern's door swings open on a wall of warm air, tallow smoke and voices. Brann nods to the barkeep, who doesn't look up from the cask he is tapping. The corner table is free, its wood scarred...

**len-t7** "I order a bowl of fish stew and listen to the sailors talk about the storms."

- Check line: none
- Story reply: finish stop, 254 completion tokens (0 reasoning), 755 characters to "proposals", 16 from it; starts "{"narration": "Ari catches the barkeep's...", ends "...n at the bar has still not turned around.", "proposals": []}"

> Ari catches the barkeep's eye and raises two fingers, and a bowl of fish stew arrives thick with leeks and salt, steam curling off the surface. Around the room the sailors are arguing over the weather. A broad-shouldered deckhand swears the swell out past the shoals has never been this high in autum...

**len-t8** "I ask the innkeeper whether any ship is leaving for the south before the winter."

- Check line: none
- Story reply: finish stop, 222 completion tokens (0 reasoning), 688 characters to "proposals", 16 from it; starts "{"narration": "Ari sets down the spoon a...", ends "... very carefully and does not turn around.", "proposals": []}"

> Ari sets down the spoon and waits until the barkeep has finished pouring for the men at the bar. When Ari asks about a ship bound south before the winter, the barkeep's hand stops on the tap. He wipes his palms on his apron and glances toward the door before answering. A coaster named the Thrift has...

**len-t9** "I look over the ledger by candlelight, searching for the name on the sealed letter."

- Check line: none
- Story reply: finish stop, 219 completion tokens (0 reasoning), 656 characters to "proposals", 16 from it; starts "{"narration": "Ari smooths the ledger fl...", ends "...gain. The bell buoy rings on, slower now.", "proposals": []}"

> Ari smooths the ledger flat under a candle stub and runs a finger down columns of cramped figures: fees paid, cargo weighed, names of masters and mates. Most entries are cramped in the same brisk hand, but near the back a column of initials has been struck through and rewritten, as if someone change...

**len-t10** "I ask Cora what she knows about the harbour master, Edrin."

- Check line: none
- Story reply: finish stop, 317 completion tokens (0 reasoning), 603 characters to "proposals", 314 from it; starts "{"narration": "Cora's gaze drifts from t...", ends "...shares what she knows of Edrin, which Ari should retain."}]}"

> Cora's gaze drifts from the oilcloth bundle on her knees to the shutters, where the bell buoy still rings faint across the water. She keeps her voice low, though the room is loud enough to cover it. Edrin has run the harbour for years, she says, and he runs it like a fortress: every manifest checked...

**len-t11** "I go up to my room, bar the door and get some sleep."

- Check line: none
- Story reply: finish stop, 195 completion tokens (0 reasoning), 535 characters to "proposals", 16 from it; starts "{"narration": "Ari climbs the narrow sta...", ends "...nd the bell is the only thing left awake.", "proposals": []}"

> Ari climbs the narrow stair to the room above the Gull and Lantern, shoulders aching from the rope and the skiff, and drops the bar across the door. The bed is hard and the blanket smells of tallow, but sleep comes quickly. Through the thin shutters the bell buoy keeps ringing, slow and uneven, unti...

**len-t12** "At dawn I walk to the harbour office and wait for Edrin to open it."

- Check line: none
- Other outcomes: Applied state updates: 1; Edrin remembers: A stranger was waiting outside the harbour office at dawn, and he suspects Ari has taken something from the ledger.
- Story reply: finish stop, 416 completion tokens (0 reasoning), 1282 characters to "proposals", 0 from it; starts "The grey light comes up slowly over Salt...", ends "...bove the harbour roofs. Edrin does not move toward the door."

> The grey light comes up slowly over Saltmere, pale on the wet cobbles and the bare masts of the boats still straining at their moorings. Ari walks the length of the quay with the sealed letter's weight pressing against the ribs of the coat. The harbour office stands at the head of the north pier, it...

**len-t13** "I greet Edrin and ask whether my ship can sail today."

- Check line: none
- Other outcomes: Applied state updates: 1
- Story reply: finish stop, 403 completion tokens (0 reasoning), 790 characters to "proposals", 298 from it; starts "{"narration": "Ari lifts a hand in greet...", ends "...taken; his suspicion grows when Ari asks about the ship."}]}"

> Ari lifts a hand in greeting and keeps the answer plain. "Morning, Edrin. The Thrift is the ship I'm asking about, and I'd like to know whether she can sail today." The words hang in the cold air between them. Edrin's eyes flick from Ari's face to the coat, where the letter's weight shows against th...

**len-t14** "I show Edrin my carrier papers and ask what the harbour dues are."

- Check line: none
- Other outcomes: Applied state updates: 1
- Story reply: finish stop, 425 completion tokens (0 reasoning), 868 characters to "proposals", 336 from it; starts "{"narration": "Ari draws the carrier pap...", ends "...willing to process the dues, which keeps the scene open."}]}"

> Ari draws the carrier papers from an inside pocket and holds them out, folded once, the seal of the courier guild still intact at the corner. Edrin takes them without unfolding them, turns them over once, and looks at the stamp for a long moment before answering. "Dues for a single letter on the sou...

**len-t15** "I pay the dues and ask him which captains he trusts."

- Check line: none
- Other outcomes: Applied state updates: 1
- Story reply: finish stop, 673 completion tokens (0 reasoning), 1019 characters to "proposals", 871 from it; starts "{"narration": "Ari counts out two silver...", ends "...change sharpens Edrin's suspicion of Ari and the Thrift."}]}"

> Ari counts out two silver coins and a clerk's fee onto the step beside the lantern, the metal cold and bright in the grey light. Edrin does not reach for them at once. He looks at the coins, then at Ari, and his mouth thins. "Which captains I trust," he says slowly, "is none of your business, and th...

**len-t16** "I thank Edrin and walk along the moorings looking for the Brenna."

- Check line: none
- Story reply: finish stop, 316 completion tokens (0 reasoning), 749 characters to "proposals", 143 from it; starts "{"narration": "Ari nods once, takes the ...", ends "...ins in Saltmere, walking the moorings toward the Brenna."}]}"

> Ari nods once, takes the carrier papers back from under the ledger's cover, and walks off down the quay with the sealed letter still pressed against the ribs of the coat. The boats at the moorings knock together in the swell, their rigging ticking against the masts. Ari reads the hulls one by one, p...

**len-t17** "I call up to the Brenna's deck and ask for the captain."

- Check line: none
- Story reply: finish stop, 226 completion tokens (0 reasoning), 603 characters to "proposals", 16 from it; starts "{"narration": "Ari steps onto the pier's...", ends "... before the whole quay starts watching.\"", "proposals": []}"

> Ari steps onto the pier's edge and calls up toward the open hatch. "Brenna, ahoy! I'm looking for the captain." The lantern in the cabin gutters, and a shape moves behind the glass before a woman's head appears above the rail, wind tangling her grey hair. She looks Ari up and down, then down at the ...

**len-t18** "I tell the captain I need passage south with a sealed letter, no questions asked."

- Check line: none
- Other outcomes: Applied state updates: 1
- Story reply: finish stop, 183 completion tokens (0 reasoning), 558 characters to "proposals", 0 from it; starts "The woman on the Brenna's rail goes stil...", ends "...al, and say the name on it. Then we'll talk about the tide.""

> The woman on the Brenna's rail goes still, then laughs once, short and dry, the sound lost in the wind. "No questions asked," she repeats, and glances over her shoulder at the cabin, where a second shape has risen and is watching through the glass. "Every letter that goes south out of Saltmere has q...

**len-t19** "I shake on the price and carry my pack aboard."

- Check line: none
- Other outcomes: Applied state updates: 1
- Story reply: finish stop, 297 completion tokens (0 reasoning), 835 characters to "proposals", 0 from it; starts "The woman's hand leaves the rail, and sh...", ends "...step and is moving slowly down the quay toward the moorings."

> The woman's hand leaves the rail, and she gives a single nod, as if closing an account she had only half expected to settle. "Shaking on it is fine," she says. "I'll take the silver now and the rest when we raise the Ash Coast light." Ari's hand meets hers, dry and hard from years of rope, and the p...

**len-t20** "I find a dry spot below deck and check that the letter's seal is still whole."

- Check line: none
- Story reply: finish stop, 220 completion tokens (0 reasoning), 628 characters to "proposals", 16 from it; starts "{"narration": "Ari ducks through the nar...", ends "...nd, asking someone to count the moorings.", "proposals": []}"

> Ari ducks through the narrow hatch and finds a dry corner between a coil of spare line and a water cask, the cabin smelling of tar and wet wool. By the swinging lantern, Ari eases the sealed letter from inside the coat and turns it to the light. The wax is whole, the impression of a small device sti...
