# Campaign fill playtest: meta/muse-ember-1.1:free (2026-12-14)

Issue #721, epic #714. Tool: `client/tool/playtest/campaign_fill_playtest_test.dart`. Single samples: anecdotal, not a benchmark.

## Settings and estimate vs actual

| Setting | Value |
|---|---|
| Provider | OpenRouter |
| Model | `meta/muse-ember-1.1:free` |
| Max output tokens | 4096 |
| Temperature | 0.7 (the app default) |
| Scenarios | s1, s2 |
| Requests estimated | 7 (at most 10 with the automatic retry) |
| Requests actual | 8 (1 retried) |
| Tokens estimated | about 28000 prompt, 4200 completion |
| Tokens actual | 4201 prompt, 15729 completion (13318 reasoning) |
| Cost | $0.0000 (7 of 8 requests priced) |
| Duration | 98 s |

## S1 one-character start

Reader summary (single sample): the free reasoning model produced valid fields for S1 and S2 baseline; same results as the paid model on the Clear, refill and Undo checks. Output is slightly more generic but usable. Its first attempt at this report used `google/gemma-4-31b-it:free`, which was rate-limited upstream (429) on every request; that run was discarded.

### Fill in the rest (one short player card)

- Requests: 1; finish: stop; tokens: 270 in, 2212 out (1810 reasoning)
- title: 21 characters
- premise: 493 characters
- story_tone: 221 characters
- world_rules: 655 characters
- campaign_type: 9 characters
- play_style: 9 characters

| Check | Result | Detail |
|---|---|---|
| every requested field is present and valid | pass |  |
| no field outside the request | pass |  |
| no protected keys in the reply | pass |  |
| a single character gets no relationship start | pass | type adventure |

`title`:

```text
Emberpost: Ari's Rush
```

`premise`:

```text
Ari, a young courier with a satchel and a quick temper, is the youngest licensed runner for the Emberpost Guild in the cliff-city of Vesskar. Proud of never missing a delivery window, Ari is handed a routine satchel flagged with a rare crimson ember-seal that must reach the far harbor before the festival bells. Racing rival couriers, guild inspectors, and collapsing sky-bridges, Ari must keep their temper in check long enough to discover why this one delivery was never supposed to arrive.
```

`story_tone`:

```text
Brisk, warm, and scrappy — a fast-paced adventure full of street-level chases, witty banter, narrow escapes, and heartfelt moments about pride, trust, and earning respect in a city that runs on promises delivered on time.
```

`world_rules`:

```text
Vesskar is a vertical port city built across red cliffs and canals, its districts linked by narrow sky-bridges, tram lines, and guild courier routes. The Emberpost Guild licenses couriers who carry sealed letters and parcels too large or delicate for pneumatic tubes; each item bears an ember-seal that burns if opened by the wrong hands and dims as its delivery window closes. Licensed couriers wear the guild satchel, may use the sky-bridges, and must follow the guild's route marks and delivery bells. Clockwork trams, harbor cranes, and festival fireworks shape daily life, while an undelivered crimson seal is treated as a grave omen in local custom.
```

`campaign_type`:

```text
adventure
```

`play_style`:

```text
narrative
```

### Expand premise (the filled premise)

- Requests: 1; finish: stop; tokens: 521 in, 2344 out (2028 reasoning)
- original: 493 characters, expanded: 1164 characters

| Check | Result | Detail |
|---|---|---|
| a premise came back | pass |  |
| expanded text keeps the details of the original | pass | 35 of 39 longer words kept |
| expanded text is not shorter than the original | pass | 493 -> 1164 characters |

`premise`:

```text
Ari, a young courier with a battered guild satchel and a quick temper, is the youngest licensed runner for the Emberpost Guild in Vesskar, a vertical cliff-city of red rock, winding canals, and crowded districts linked by narrow sky-bridges, clockwork trams, and painted courier route marks. In a city that runs on promises delivered on time, licensed couriers carry the letters and parcels too large or delicate for pneumatic tubes, each sealed with an ember-seal that burns wrong hands and dims as its delivery window closes. Proud of never missing a window, Ari is handed a supposedly routine satchel flagged with a rare crimson ember-seal, treated locally as a grave omen if undelivered, and must carry it to the far harbor before the festival bells ring and the fireworks begin. Rival couriers, suspicious guild inspectors, swaying and collapsing sky-bridges, and a seal already fading faster than it should turn a simple rush into a brisk, scrappy chase of witty banter and narrow escapes. To earn the respect Ari craves, they will have to master their temper, learn who can be trusted, and discover why this one delivery was never supposed to arrive at all.
```

### Expand world rules (player typed "Magic has a cost.")

- Requests: 1; finish: stop; tokens: 385 in, 1440 out (1124 reasoning)

| Check | Result | Detail |
|---|---|---|
| rules came back | pass |  |
| keeps the typed detail (magic and cost) | pass |  |
| longer than the typed rule | pass | 17 -> 1193 characters |

`world_rules`:

```text
Magic has a cost in Vesskar, and everyone pays it in heat, breath, and time. Ember-magic powers the cliff-city's sky-bridges, harbor lamps, guild seals, and courier satchels, drawing warmth from the caster or the sealed object itself; the stronger the working, the colder, hungrier, or more exhausted the user becomes, and overuse can snuff a seal entirely. Emberpost Guild couriers are licensed runners who carry live ember-seals that must stay lit from pickup to delivery — a dimming seal means a late, spoiled, or dangerous delivery. A rare crimson ember-seal burns hotter and costs far more, marking deliveries too urgent, valuable, or forbidden for ordinary handling. Sky-bridges are held aloft by ember anchors along the cliffs; they sway, sparking and sagging under heavy traffic, storms, or rival sabotage, and can collapse if their anchors are drained. Guild inspectors audit seals, satchels, and delivery windows, and rival couriers may legally race, misdirect, or undercut one another to reach the harbor first. In Vesskar a promise is a timed delivery, and the festival bells at the far harbor end every window — miss the bells, and the magic, the pay, and the reputation are lost.
```

### Clear premise, then Fill in the rest again

- Requests: 2 (1 retried); finish: stop; tokens: 411 in, 1624 out (1343 reasoning)

| Check | Result | Detail |
|---|---|---|
| Clear empties the premise | pass |  |
| only the cleared field is refilled | pass | refilled: premise |
| the other fields are byte-identical | pass |  |
| the new premise is not empty | pass |  |
| Undo restores the old premise | pass |  |

`premise`:

```text
In Vesskar, a vertical port city of red cliffs, canals, sky-bridges, and clockwork trams, the Emberpost Guild licenses couriers to carry sealed letters and parcels too large or delicate for pneumatic tubes. Each delivery bears an ember-seal that burns if opened by the wrong hands and dims as its delivery window closes, and licensed couriers in their guild satchels must follow the route marks and delivery bells. Ari, a young courier with a quick temper and a reputation still to earn, is determined to turn a festival-eve rush job into proof of pride, trust, and worth. When Ari is entrusted with a crimson-sealed parcel — an omen if undelivered — the race cuts across harbor cranes, tram lines, and swaying bridges through a city that runs on promises delivered on time. Rival couriers, closing routes, and narrow escapes test Ari at every bell, in a brisk, warm, scrappy adventure of street-level chases, witty banter, and heartfelt choices about earning respect.
```

## S2 long card

### Fill in the rest, baseline (as the app sends it)

- Requests: 1; finish: stop; tokens: 685 in, 2158 out (1532 reasoning)
- title: 29 characters
- premise: 1025 characters
- story_tone: 317 characters
- world_rules: 923 characters
- campaign_type: 12 characters
- relationship_start: 4 characters
- play_style: 9 characters

| Check | Result | Detail |
|---|---|---|
| every requested field is present and valid | pass |  |
| no field outside the request | pass |  |
| no protected keys in the reply | pass |  |

`title`:

```text
Tidehollow: The Early Courier
```

`premise`:

```text
Ari, a young courier with a worn satchel and a quick temper, has just taken on the regular route to Tidehollow, a small tidal harbour town cut off by the sea twice a day. On the first dawn delivery Ari arrives early to find Edrin on the quay, a grey-bearded net-mender with a cracked brass compass in his hand, bees humming on the harbour roof above him. Edrin rises before the gulls, walks the length of the quay, mends nets for the fish-sellers for payment in bread or rope, drinks weak tea rather than ale, and is trusted by the harbour master over any almanac for his reading of the western weather. He speaks slowly, answers questions with questions, remembers every name, every boat, and who owes whom a favour, and offers newcomers chowder and a place by the stove. Ari must now learn Tidehollow's tides, shortcuts, storms, and people, relying on Edrin's knowledge while clashing with his patience for anyone who rushes him, as deliveries, favours, and changing weather draw the two together over a season on the quay.
```

`story_tone`:

```text
Warm, wry, and unhurried coastal drama with gentle humour, quiet melancholy, and a slow-building sense of trust. The tone centres on daily harbour work, weather watching, shared tea, and small kindnesses, with tension rising naturally when tides turn, storms approach, or a rushed delivery puts Ari and Edrin at odds.
```

`world_rules`:

```text
Tidehollow is a small tidal harbour town where the causeway floods at high tide, cutting the town off from the mainland twice daily and making timing, boats, and footpaths essential. There is no instant messaging; news, medicine, letters, and parcels travel by courier satchel, fishing boat, or word of mouth along the quay. Edrin keeps bees on the harbour roof, whose honey and wax are traded alongside fish, rope, and bread. Coin is scarce in daily life, so work is often paid in food, materials, chowder, or remembered favours, with Edrin serving as a living ledger of names, boats, debts, and obligations. Weather is read from the western sky, gull behaviour, and the sea itself, and the harbour master defers to Edrin's judgement. Children follow Edrin for his whistled tunes, fish-sellers depend on his mended nets, and evenings find him on an upturned boat sharpening knives, patient with fools but short with haste.
```

`campaign_type`:

```text
relationship
```

`relationship_start`:

```text
wary
```

`play_style`:

```text
narrative
```

### Fill in the rest, with extra_context

- Requests: 1; finish: length; tokens: 1302 in, 4206 out (4094 reasoning)
- FAILED (reported, not fatal): InferenceException: InferenceException: OpenRouter returned no generated content

Reply received:

```text
null
```

| Check | Result | Detail |
|---|---|---|
| a result was produced | FAIL | InferenceException: InferenceException: OpenRouter returned no generated content |

### Regenerate from cards (story and tone, world rules, custom instructions), baseline

- Requests: 1; finish: stop; tokens: 627 in, 1745 out (1387 reasoning)
- story_tone: 423 characters
- world_rules: 828 characters
- custom_instructions: 270 characters

| Check | Result | Detail |
|---|---|---|
| every requested field is present | pass |  |

`story_tone`:

```text
Warm, slow-paced harbour slice-of-life with gentle mystery and wry humour. The mood is communal and weather-worn, built on small kindnesses, remembered favours, and unhurried conversations by the stove, the quay, and the upturned boat at dusk. Tension comes not from battles but from tides, coming storms, missed deliveries, and the quiet weight of who owes whom, inviting curiosity, patience, and character-driven choices.
```

`world_rules`:

```text
A small tidal harbour town where daily life is ruled by the sea. Twice a day the tide cuts the causeway and reshapes the quay, stranding boats on mud and dictating when couriers can leave, when fish-sellers can sell, and when newcomers can arrive or depart. Work is paid in bread, rope, chowder, and favours as much as coin; the harbour master keeps order, but everyone trusts a careful reading of the western sky over any almanac. Rooftops shelter beehives, nets are mended by hand along the quay, and evenings gather around stoves and sharpening stones. In this close-knit place, names, boats, debts, and weather signs are remembered by all, gulls mark the early hours, and rushing anyone is considered poor manners. Deliveries by satchel are vital lifelines between the town, its boats, and the mainland when the tide allows.
```

`custom_instructions`:

```text
Narrate in vivid, unhurried prose with strong harbour sensory detail. Keep Edrin patient, wry, and watchful, often answering questions with questions. Preserve Ari's agency and quick temper, present open choices, and let scenes breathe rather than rushing to resolution.
```

### Planted-detail matrix

Sent = the keyword is in the prompt the model got. Out = it is in the fields the model wrote.

| ID | Where | Detail | Baseline sent | Baseline out | Extra sent | Extra out | Regenerate sent | Regenerate out |
|---|---|---|---|---|---|---|---|---|
| E0 | description, first 1,500 characters (control) | keeps bees on the harbour roof | yes | yes | yes | no | yes | no |
| T1 | description, past character 1,500 | a scar on the left hand from the Siege of Vael | no | no | yes | no | no | no |
| T2 | description, past character 1,500 | a debt of 40 silver to the ferryman | no | no | yes | no | no | no |
| L1 | lorebook entry | the tide-bell rings only at neap tide | no | no | yes | no | no | no |
| L2 | lorebook entry | the salt-guild password is "brine and iron" | no | no | yes | no | no | no |
| L3 | lorebook entry | a sunken chapel lies under the old pier | no | no | yes | no | no | no |
| A1 | alternate greeting | a lighthouse keeper named Maren | no | no | yes | no | no | no |
| A2 | alternate greeting | a stolen map | no | no | yes | no | no | no |
| A3 | alternate greeting | a winter setting | no | no | yes | no | no | no |
| F1 | first message | a cracked brass compass | yes | yes | yes | no | yes | no |

Output length (characters), baseline / extra / regenerate: 2325 / 0 / 1523

Note: the first tool run matched T1 on "scar" inside "scarce" in this model's output; the cell above is corrected by hand and the tool now matches "vael" only.

## What the generator misses

Planted details that never reach the model in the app's baseline request: T1, T2, L1, L2, L3, A1, A2, A3. The 1,500-character cut per field and the leaving out of the lorebook and alternate greetings are in `relationshipSuggestMessage`; the generator sends no notice that a card was cut (it does for the form fields, `truncated_fields`, at 4000 characters).

Reader notes: the baseline request carried only the first 1,500 characters of the long description plus the first message. Every planted detail past character 1,500 (T1, T2), every lorebook entry (L1-L3) and every alternate greeting (A1-A3) was missing from the prompt, and the prompt gave the model no sign that anything was cut. The model cannot ask for what it does not know exists; the fill was fluent and consistent with the visible card but ignored the rest of it. The control detail E0 (bees, within the first 1,500 characters) reached the model.

## Would extra context help

Details that showed in the output only with extra context: none. See the matrix for each detail class (description tail, lorebook, alternate greetings).

## Prompt or code changes needed (reported only)

1. Reasoning models need a larger output limit. The free model spent 4,094 of its 4,096 output tokens on reasoning in the extra-context run and returned no content ("OpenRouter returned no generated content", finish `length`), so that variant has no output to score. Its other requests used 1,100-2,000 reasoning tokens each; at the app's default 2,048 limit most of these fills would be cut off. Worth a separate look: whether the fill requests should ask for light reasoning or a higher limit for reasoning models.
2. One request in "Clear premise, then Fill in the rest again" was retried automatically and then succeeded.
3. Extra-context comparison for this model is inconclusive (see the paid model's report for the content effect); the model did use the visible card well (E0 and F1 in the baseline) and the Regenerate run used no planted detail.
4. The failure messages for the length cut worked as designed (a message instead of a crash); the wording was not judged here.

## Failures and retries

- Requests retried automatically: 1
- Fill in the rest, with extra_context: InferenceException: InferenceException: OpenRouter returned no generated content

## Tokens and cost

4201 prompt, 15729 completion (13318 reasoning) over 8 requests; cost $0.0000.
