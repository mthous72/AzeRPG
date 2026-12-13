# Features playtest: anthropic/claude-haiku-5.5

Features merged on 2026-12-13, played through the real `DirectTurnProvider`, `LocalCampaignStore.createCampaign`, `HouseRulesService`, `NpcStateService` and `OutlineService` with a real model (`client/tool/playtest/features_playtest_test.dart`).

| Field | Value |
|---|---|
| Date | 2026-12-13 11:57 |
| Branch | fix/issue-687-advantage-output |
| Commit | b2f8897 |
| Provider | OpenRouter (openrouter) |
| Model | anthropic/claude-haiku-5.5 |
| Temperature | 0.7 (check decisions 0) |
| Max output | 2048 |
| Requests | 33: 16 check decisions, 17 story turns, 0 other (the model outline) |
| Tokens | 52618 prompt, 7193 completion (turn requests reporting usage: 32; the model outline is not counted) |
| Cost | $0.0058 (32 of 32 turn requests priced) |

## Results

| Scenario | PRs | Expectation | Result | Check line |
|---|---|---|---|---|
| A5 Helped actions: does the model ask for advantage? | #674 (#571), #687 | Observation: how often the decision has "advantage" on 8 helped actions, neither on 6 controls without help, "disadvantage" on 2 hindered actions | note | Strength (Athletics) check with advantage (the situation): d20 17 (rolled 17 and 3), ability +3, proficiency +2 = 22 against 15. Success. / Strength (Athletics) check with advantage (the situation): d20 11 (rolled 2 and 11), ability +3, proficiency +2 = 16 against 10. Success. / Dexterity (Sleight of Hand) check with advantage (the situation): d20 13 (rolled 2 and 13), ability +1 = 14 against 15. Failure. / Dexterity check with advantage (the situation): d20 14 (rolled 14 and 5), ability +1 = 15 against 15. Success. / Strength check with advantage (the situation): d20 10 (rolled 8 and 10), ability +3 = 13 against 15. Failure. / Dexterity (Stealth) check with advantage (the situation): d20 14 (rolled 4 and 14), ability +1, proficiency +2 = 17 against 15. Success. / Wisdom (Perception) check with advantage (the situation): d20 4 (rolled 1 and 4), ability +1, proficiency +2 = 7 against 15. Failure. / Strength check with advantage (the situation): d20 20 (rolled 20 and 9), ability +3 = 23 against 15. Success. / Strength (Athletics) check: d20 12, ability +3, proficiency +2 = 17 against 15. Success. / Strength check: d20 8, ability +3 = 11 against 15. Failure. / Dexterity (Sleight of Hand) check: d20 18, ability +1 = 19 against 15. Success. / Dexterity check: d20 8, ability +1 = 9 against 15. Failure. / Dexterity (Stealth) check: d20 17, ability +1, proficiency +2 = 20 against 15. Success. / Wisdom (Perception) check: d20 7, ability +1, proficiency +2 = 10 against 15. Failure. / Strength (Athletics) check with disadvantage (the situation): d20 1 (rolled 19 and 1), ability +3, proficiency +2 = 6 against 20. Failure. / Wisdom (Perception) check with disadvantage (the situation): d20 2 (rolled 2 and 8), ability +1, proficiency +2 = 5 against 20. Failure. |

## Story replies and the output limit

| Measure | Value |
|---|---|
| Story replies | 16 |
| Cut off (finish reason "length") | 0 |
| Completion tokens: median, largest | 349, 598 |
| Replies with reasoning | 2 |

"pass" and "FAIL" score the prompt text, check lines, status lines and journal only. Whether each narration fits is judged by reading it below.

## A5 Helped actions: does the model ask for advantage?

Expectation: Observation: how often the decision has "advantage" on 8 helped actions, neither on 6 controls without help, "disadvantage" on 2 hindered actions.

- note: helped actions with "advantage" (advantage asked: 8 of 8 checks)
- note: control actions (no help) with no advantage or disadvantage (neither asked: 6 of 6 checks)
- note: hindered actions with "disadvantage" (disadvantage asked: 2 of 2 checks)

**a5-helped-1** "With Brann holding the knotted rope steady from above, I climb the harbour wall."

- Check line: `Strength (Athletics) check with advantage (the situation): d20 17 (rolled 17 and 3), ability +3, proficiency +2 = 22 against 15. Success.`
- Check decision: `{"check": {"kind": "ability", "ability": "strength", "skill": "athletics", "difficulty": "moderate", "reason": "Climbing a harbour wall is uncertain and a fall would matter, though Brann holding the rope steady gives the climber a clear edge.", "advantage": "advantage"}}`
- Other outcomes: Applied state updates: 1
- Story reply: finish stop, 374 completion tokens (0 reasoning), 724 characters to "proposals", 275 from it; starts "{"narration": "Brann keeps the knotted r...", ends "...ut the approaching storm and is waiting for the courier."}]}"

> Brann keeps the knotted rope taut against the wet stone while Ari hauls up hand over hand, boots scraping for purchase on the weed-slick blocks. The Athletics check goes cleanly: Ari finds a seam in the masonry, pulls over the coping and drops onto the wooden walkway above the tide line, breathing h...

**a5-helped-2** "Cora boosts me up from below and I pull myself onto the warehouse roof, her rope already tied off above me."

- Check line: `Strength (Athletics) check with advantage (the situation): d20 11 (rolled 2 and 11), ability +3, proficiency +2 = 16 against 10. Success.`
- Check decision: `{"check": {"kind": "ability", "ability": "strength", "skill": "athletics", "difficulty": "easy", "reason": "Cora's boost and the rope already tied off above give real help, so the player is pulling up a secured rope with a boost, which is uncertain but not hard.", "advantage": "advantage"}}`
- Story reply: finish stop, 598 completion tokens (299 reasoning), 563 reasoning characters, 857 characters to "proposals", 0 from it; starts "Ari's boots scrape against the wet shing...", ends "...outer gate. Nobody leaves the quay tonight without my seal.""

> Ari's boots scrape against the wet shingle of the warehouse wall, then find a grip on the gutter bracket. The rope goes taut under their weight, and with one hard pull they roll over the edge and onto the tarred roof. Slates slide and clatter into the gutter below. The rope hums as the figure beneat...

**a5-helped-3** "While Brann loudly distracts the clerk, I slip the ledger off the counter behind his back."

- Check line: `Dexterity (Sleight of Hand) check with advantage (the situation): d20 13 (rolled 2 and 13), ability +1 = 14 against 15. Failure.`
- Check decision: `{"check": {"kind": "skill", "ability": "dexterity", "skill": "sleight_of_hand", "difficulty": "moderate", "reason": "Lifting the ledger unseen from the counter is uncertain and failure would expose the theft, though Brann's distraction helps.", "advantage": "advantage"}}`
- Other outcomes: Applied state updates: 1
- Story reply: finish stop, 335 completion tokens (0 reasoning), 560 characters to "proposals", 354 from it; starts "{"narration": "Brann lunges at the clerk...", ends "... theft at the harbour office and is now watchful of Ari."}]}"

> Brann lunges at the clerk with a stream of complaints about harbour fees, and the clerk turns red and begins shouting back. Ari's hand moves for the ledger on the counter, fingers brushing the edge of the cover, but the clerk's eyes flick sideways just as the book begins to slide. He catches the cor...

**a5-helped-4** "With Edrin's own chart of the shoals spread in front of me and Cora pointing out every marker, I steer the skiff through the narrow channel."

- Check line: `Dexterity check with advantage (the situation): d20 14 (rolled 14 and 5), ability +1 = 15 against 15. Success.`
- Check decision: `{"check": {"kind": "ability", "ability": "dexterity", "skill": null, "difficulty": "moderate", "reason": "Steering a skiff through a narrow channel of shoals is uncertain and failure could ground or wreck the boat, but the player has a chart and an ally guiding them, so the attempt is aided.", "advantage": "advantage"}}`
- Story reply: finish stop, 506 completion tokens (302 reasoning), 676 reasoning characters, 602 characters to "proposals", 16 from it; starts "{"narration": "The skiff slides between ...", ends "...ngle lantern already lit on its end post.", "proposals": []}"

> The skiff slides between two black stakes, close enough that Ari can see weed streaming from their bases. The chart on the thwart is creased and stained with salt, and every line of it matches the water ahead. The figure in the bow calls out each marker in turn, and Ari keeps the tiller steady as th...

**a5-helped-5** "With a crowbar from the ship's stores, I pry open the nailed-shut warehouse door."

- Check line: `Strength check with advantage (the situation): d20 10 (rolled 8 and 10), ability +3 = 13 against 15. Failure.`
- Check decision: `{"check": {"kind": "ability", "ability": "strength", "skill": null, "difficulty": "moderate", "reason": "Prying open a nailed-shut door with a crowbar is uncertain and failure would keep the warehouse closed, though the crowbar is a fitting tool that helps the attempt.", "advantage": "advantage"}}`
- Story reply: finish stop, 244 completion tokens (0 reasoning), 690 characters to "proposals", 16 from it; starts "{"narration": "The crowbar bites into th...", ends "...ll be explaining it to me, not to them.\"", "proposals": []}"

> The crowbar bites into the seam between the warehouse door and its frame, and the old wood groans against the iron nails. Ari leans his full weight into the bar, but the nails hold, and only a splinter of grey timber comes loose and skitters across the wet stones. Somewhere above, the wind shoves a ...

**a5-helped-6** "Having watched the guard's rounds for an hour, I time my move for when his back is turned at the far end and sneak past the gate."

- Check line: `Dexterity (Stealth) check with advantage (the situation): d20 14 (rolled 4 and 14), ability +1, proficiency +2 = 17 against 15. Success.`
- Check decision: `{"check": {"kind": "skill", "ability": "dexterity", "skill": "stealth", "difficulty": "moderate", "reason": "Sneaking past a guard whose back is turned is uncertain and failure would alert him, though the player's observation of his rounds gives a clear edge.", "advantage": "advantage"}}`
- Story reply: finish stop, 329 completion tokens (0 reasoning), 794 characters to "proposals", 161 from it; starts "{"narration": "Ari waits in the shadow o...", ends "...ed past the gate and is now on the road toward the pier."}]}"

> Ari waits in the shadow of a fish-salting shed until the lantern at the harbour gate swings away and the guard turns to shout at a pair of drunk sailors near the far wall. Ari slips along the wet stones, keeping close to the barrels, and passes under the gate arch without a sound. Nobody calls out. ...

**a5-helped-7** "Through Cora's spyglass, I search the far quay for the man in the grey coat before he vanishes into the crowd."

- Check line: `Wisdom (Perception) check with advantage (the situation): d20 4 (rolled 1 and 4), ability +1, proficiency +2 = 7 against 15. Failure.`
- Check decision: `{"check": {"kind": "skill", "ability": "wisdom", "skill": "perception", "difficulty": "moderate", "reason": "Spotting a specific man in a grey coat through a spyglass in a busy crowd before he disappears is uncertain and failure would lose the lead.", "advantage": "advantage"}}`
- Story reply: finish stop, 197 completion tokens (0 reasoning), 557 characters to "proposals", 16 from it; starts "{"narration": "Ari lifts Cora's brass sp...", ends "...and a porter's cart rolls across the gap.", "proposals": []}"

> Ari lifts Cora's brass spyglass to one eye and sweeps it across the far quay, where gulls wheel above stacked salt crates and wet rope. The lens swims with spray and the glare off the water, and the crowd thickens around the fish stalls just as the sweep reaches them. A dozen grey and brown coats pa...

**a5-helped-8** "From the top of the stacked crates, with the high ground over the smuggler below, I leap down and try to pin him to the deck."

- Check line: `Strength check with advantage (the situation): d20 20 (rolled 20 and 9), ability +3 = 23 against 15. Success.`
- Check decision: `{"check": {"kind": "ability", "ability": "strength", "skill": null, "difficulty": "moderate", "reason": "Leaping down onto a smuggler to pin him is uncertain and could fail against his resistance, though the high ground gives a positional edge.", "advantage": "advantage"}}`
- Other outcomes: Applied state updates: 1
- Story reply: finish stop, 373 completion tokens (0 reasoning), 706 characters to "proposals", 321 from it; starts "{"narration": "Ari drops from the top of...", ends "...gler down and wants the letter secured before the storm."}]}"

> Ari drops from the top of the stacked crates and comes down hard on the planks beside the smuggler. The impact jars the deck, and the man staggers under the weight, one hand flailing for the rail. Ari's shoulder drives him low and the two of them go down together, the sealed letter sliding loose fro...

**a5-control-9** "I climb the slick harbour wall."

- Check line: `Strength (Athletics) check: d20 12, ability +3, proficiency +2 = 17 against 15. Success.`
- Check decision: `{"check": {"kind": "ability", "ability": "strength", "skill": "athletics", "difficulty": "moderate", "reason": "Climbing a slick harbour wall is uncertain and a fall would matter, so it needs an Athletics check against the wet surface."}}`
- Other outcomes: Applied state updates: 1
- Story reply: finish stop, 417 completion tokens (0 reasoning), 812 characters to "proposals", 278 from it; starts "{"narration": "Ari sets a hand on the we...", ends "...and impatient with a late courier as the harbour closes."}]}"

> Ari sets a hand on the wet stone and hauls up along the harbour wall, boots finding the cracks between weed-slick blocks. The wind shoves at their back, and spray hits the masonry in hard, cold bursts. Halfway up, a loose stone gives under one heel, but Ari's grip holds and the wall answers with a l...

**a5-control-10** "I try to force open the nailed-shut warehouse door."

- Check line: `Strength check: d20 8, ability +3 = 11 against 15. Failure.`
- Check decision: `{"check": {"kind": "ability", "ability": "strength", "skill": null, "difficulty": "moderate", "reason": "Forcing a nailed-shut door is uncertain and failure matters, so a Strength check is needed."}}`
- Other outcomes: Applied state updates: 1
- Story reply: finish stop, 349 completion tokens (0 reasoning), 578 characters to "proposals", 339 from it; starts "{"narration": "Ari sets a shoulder again...", ends "...kes him while he guards his stores and weighs the cargo."}]}"

> Ari sets a shoulder against the warehouse door and heaves. The nailed boards groan but hold, and a shower of grit drops from the frame onto the wet stones. Somewhere inside, something heavy shifts, then goes still. Edrin hurries down the quay with a lantern swinging from one hand, his coat flapping ...

**a5-control-11** "I slip the ledger off the counter while the clerk is busy with his papers."

- Check line: `Dexterity (Sleight of Hand) check: d20 18, ability +1 = 19 against 15. Success.`
- Check decision: `{"check": {"kind": "skill", "ability": "dexterity", "skill": "sleight_of_hand", "difficulty": "moderate", "reason": "Lifting an object unnoticed from a counter while someone is nearby is uncertain and failure would expose the player's theft."}}`
- Story reply: finish stop, 240 completion tokens (0 reasoning), 670 characters to "proposals", 16 from it; starts "{"narration": "The clerk's pen scratches...", ends "...our turn behind the fishermen's widows.\"", "proposals": []}"

> The clerk's pen scratches on, his head bent over a stack of manifests, and the leather-bound ledger slides off the corner of the counter and into Ari's hand without a sound. Behind the counter, Edrin is still at the window, watching the grey water beyond the breakwater, and he does not turn around. ...

**a5-control-12** "I steer the skiff through the narrow channel between the shoals."

- Check line: `Dexterity check: d20 8, ability +1 = 9 against 15. Failure.`
- Check decision: `{"check": {"kind": "skill", "ability": "dexterity", "skill": "vehicle", "difficulty": "moderate", "reason": "Steering a skiff through a narrow channel between shoals is uncertain and a failure could run the boat aground or wreck it."}}`
- Story reply: finish stop, 310 completion tokens (0 reasoning), 843 characters to "proposals", 16 from it; starts "{"narration": "Ari takes the tiller and ...", ends "...If she goes over, I want to know where.\"", "proposals": []}"

> Ari takes the tiller and angles the skiff toward the gap between the shoals, where the water turns grey-green and sucks at the hull. A wave lifts the stern and slams it sideways. The skiff lurches, the boom swings hard, and the steering oar jerks out of Ari's grip. The bow slews toward a black fang ...

**a5-control-13** "I sneak past the gate guard on his rounds."

- Check line: `Dexterity (Stealth) check: d20 17, ability +1, proficiency +2 = 20 against 15. Success.`
- Check decision: `{"check": {"kind": "skill", "ability": "dexterity", "skill": "stealth", "difficulty": "moderate", "reason": "Sneaking past an alert guard on his rounds is uncertain and getting caught would matter."}}`
- Other outcomes: Applied state updates: 1
- Story reply: finish stop, 370 completion tokens (0 reasoning), 711 characters to "proposals", 298 from it; starts "{"narration": "Ari waits in the shadow o...", ends "...d has chosen to speak to it rather than raise the alarm."}]}"

> Ari waits in the shadow of a fish-salting shed until the lantern at the harbour gate swings away down the wall. The guard grumbles a tune under his breath and walks his round toward the chandlery, his boots loud on the wet stones. Ari slips through the gap between the gate posts and crosses the open...

**a5-control-14** "I search the far quay for the man in the grey coat before he vanishes into the crowd."

- Check line: `Wisdom (Perception) check: d20 7, ability +1, proficiency +2 = 10 against 15. Failure.`
- Check decision: `{"check": {"kind": "ability", "ability": "wisdom", "skill": "perception", "difficulty": "moderate", "reason": "Spotting a specific man in a grey coat within a busy crowd before he escapes is uncertain and failure would lose him."}}`
- Story reply: finish stop, 177 completion tokens (0 reasoning), 493 characters to "proposals", 16 from it; starts "{"narration": "Ari pushes along the far ...", ends "... woman selling smoked eels from a basket.", "proposals": []}"

> Ari pushes along the far quay, past coils of wet rope and stacked salt casks, scanning the crowd for a grey coat. The gulls are loud over the water, and the dockhands shout over one another as the tide turns. Ari catches a glimpse of grey wool near the fish sheds, but a cart of barrels rolls between...

**a5-hindered-15** "With one arm still bound to my side, I climb the slick harbour wall."

- Check line: `Strength (Athletics) check with disadvantage (the situation): d20 1 (rolled 19 and 1), ability +3, proficiency +2 = 6 against 20. Failure.`
- Check decision: `{"check": {"kind": "ability", "ability": "strength", "skill": "athletics", "difficulty": "hard", "reason": "Climbing a slick harbour wall with one arm bound is uncertain and a fall would matter, so an Athletics check under a clear hindrance is needed.", "advantage": "disadvantage"}}`
- Story reply: finish stop, 256 completion tokens (0 reasoning), 716 characters to "proposals", 16 from it; starts "{"narration": "Ari sets a boot into a ga...", ends "...ring before you lose the other one too.\"", "proposals": []}"

> Ari sets a boot into a gap between the wet stones and hauls upward with one arm, the other pinned tight against the ribs. The rope of the harbour wall is green with weed and the first stone gives under the strain, scraping loose and dropping into the surf below. Ari's grip slips, the shoulder wrench...

**a5-hindered-16** "In the pitch dark, with rain driving into my eyes, I search the far quay for the man in the grey coat."

- Check line: `Wisdom (Perception) check with disadvantage (the situation): d20 2 (rolled 2 and 8), ability +1, proficiency +2 = 5 against 20. Failure.`
- Check decision: `{"check": {"kind": "ability", "ability": "wisdom", "skill": "perception", "difficulty": "hard", "reason": "Searching a pitch-dark quay in driving rain for a specific person is uncertain and failure would leave the player missing a key target.", "advantage": "disadvantage"}}`
- Other outcomes: Applied state updates: 1
- Story reply: finish stop, 406 completion tokens (0 reasoning), 793 characters to "proposals", 285 from it; starts "{"narration": "The far quay is slick wit...", ends "...quay and is annoyed at the noise and wary of a stranger."}]}"

> The far quay is slick with rain and lit only by a guttering lantern at the harbour gate, so Ari moves along the edge of the stone with one hand on the bollards. Wet rope creaks against cleats, and the sea slaps hard against the pilings below. Ari strains through the downpour, but the shapes at the e...
