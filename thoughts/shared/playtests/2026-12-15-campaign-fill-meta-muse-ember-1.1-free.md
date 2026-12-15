# Campaign fill playtest: meta/muse-ember-1.1:free (2026-12-15)

Issue #721, epic #714. Tool: `client/tool/playtest/campaign_fill_playtest_test.dart`. Single samples: anecdotal, not a benchmark.

Reader summary (single sample, after #735): the free reasoning model completed all seven fills with the new 8,192-token fill limit. All finished with `stop`, and none came back empty. On 2026-12-14 its extra-context fill used 4,094 of 4,096 tokens on reasoning and returned nothing. Every check passed. In the S2 baseline it used all five tail and lorebook details. The title "Brine and Iron at the Gannet Steps" combines the salt-guild password with the tide-bell's steps. The text is usable, slightly more crowded than the paid model's.

## Settings and estimate vs actual

| Setting | Value |
|---|---|
| Provider | OpenRouter |
| Model | `meta/muse-ember-1.1:free` |
| Max output tokens | 8192 per fill request (client default 2048) |
| Temperature | 0.7 (the app default) |
| Scenarios | s1, s2 |
| Requests estimated | 7 (at most 10 with the automatic retry) |
| Requests actual | 7 (0 retried) |
| Tokens estimated | about 28000 prompt, 4200 completion |
| Tokens actual | 5887 prompt, 18959 completion (15970 reasoning) |
| Cost | $0.0000 (7 of 7 requests priced) |
| Duration | 66 s |

## S1 one-character start

### Fill in the rest (one short player card)

- Requests: 1; finish: stop; tokens: 317 in, 2223 out (1783 reasoning)
- title: 26 characters
- premise: 679 characters
- story_tone: 350 characters
- world_rules: 840 characters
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
Ari's Last Run of the Tide
```

`premise`:

```text
Ari, a young courier with a well-worn satchel and a famously quick temper, has built a reputation in Tarnwick for getting parcels through when no one else will — by arguing with gate wardens, outrunning canal traffic, and refusing to leave a delivery undone. On the morning the tide gates are due to close for the season, the Courier Guild hands Ari a sealed brass tube bound for the dockmaster in the Flooded Lower Wards, with strict orders not to open it and to arrive before the evening bell. Rival runners, guild inspectors, flooded shortcuts, and a city preparing for high water all stand in the way, and every delay threatens not only Ari's record, but the delivery itself.
```

`story_tone`:

```text
Brisk, warm-hearted, and tense by turns: a character-driven adventure about pride, reputation, and learning when to run and when to listen. Expect sharp banter at checkpoints, hurried chases through markets and canals, quiet moments in flooded streets, and escalating stakes as the tide rises and Ari's temper becomes both a liability and a strength.
```

`world_rules`:

```text
Tarnwick is a terraced port city built around a maze of canals, stone bridges, and steep lanes climbing from the Flooded Lower Wards to the High Terrace where the Courier Guildhall stands. There is no instant messaging or teleportation; licensed couriers are the city's lifeline, carrying sealed letters, contracts, medicine, and keys between districts that distrust one another. Guild couriers wear a marked satchel and carry a stamped route pass, checked at tide gates and bridge tolls. Travel is on foot, by handcart, or by flat-bottomed skiff through the canals, and during high-water season the lower streets flood, gates close, and whole neighborhoods become reachable only by boat or by rooftop walkways. In this city, a delivered message can settle a debt, stop a feud, or save a household — and a delayed one can change everything.
```

`campaign_type`:

```text
adventure
```

`play_style`:

```text
narrative
```

Reader judgement: not judged step by step; see the reader summary at the top.

### Expand premise (the filled premise)

- Requests: 1; finish: stop; tokens: 666 in, 1916 out (1580 reasoning)
- original: 679 characters, expanded: 1253 characters

| Check | Result | Detail |
|---|---|---|
| a premise came back | pass |  |
| expanded text keeps the details of the original | pass | 51 of 51 longer words kept |
| expanded text is not shorter than the original | pass | 679 -> 1253 characters |

`premise`:

```text
Ari, a young courier with a well-worn satchel and a famously quick temper, has built a reputation in Tarnwick for getting parcels through when no one else will — by arguing with gate wardens, outrunning canal traffic, and refusing to leave a delivery undone. From the Courier Guildhall on the High Terrace, licensed runners like Ari are the terraced port city's lifeline, carrying sealed letters, contracts, medicine, and keys by foot, handcart, and flat-bottomed skiff between districts that distrust one another, their marked satchels and stamped route passes checked at every tide gate and bridge toll. On the morning the tide gates are due to close for the season, the Guild hands Ari a sealed brass tube bound for the dockmaster in the Flooded Lower Wards, with strict orders not to open it and to arrive before the evening bell. Rival runners, guild inspectors, flooded shortcuts, and a city preparing for high water all stand in the way, as lower streets fill and whole neighborhoods become reachable only by boat or rooftop walkways. Every delay threatens not only Ari's record, but the delivery itself — and in Tarnwick, a message delivered in time can settle a debt, stop a feud, or save a household, while a delayed one can change everything.
```

Reader judgement: not judged step by step; see the reader summary at the top.

### Expand world rules (player typed "Magic has a cost.")

- Requests: 1; finish: stop; tokens: 494 in, 1347 out (1140 reasoning)

| Check | Result | Detail |
|---|---|---|
| rules came back | pass |  |
| keeps the typed detail (magic and cost) | pass |  |
| longer than the typed rule | pass | 17 -> 908 characters |

`world_rules`:

```text
Magic has a cost. In Tarnwick every charm, ward, and tide-engine draws its power from the rise and fall of canal water, and the water always collects payment in return — body heat fading on a cold morning, a name half-forgotten, a lucky minute spent all at once, or time lost to the current. Gate wardens maintain the great tide gates and the smaller sluice-locks with such workings, sealing the Flooded Lower Wards when the season turns and opening only narrow, watched passages between bells. Because magic grows costly and unpredictable as the water rises, most deliveries move by foot, boat, argument, and local knowledge rather than by spell, and the Courier Guild treats tampering with a magical seal as both theft and danger. During high water, flooded streets, submerged shortcuts, and tide-bound wards shift by the hour, so a route that is open at dawn may be closed, guarded, or drowned by evening.
```

Reader judgement: not judged step by step; see the reader summary at the top.

### Clear premise, then Fill in the rest again

- Requests: 1; finish: stop; tokens: 517 in, 1944 out (1709 reasoning)

| Check | Result | Detail |
|---|---|---|
| Clear empties the premise | pass |  |
| only the cleared field is refilled | pass | refilled: premise |
| the other fields are byte-identical | pass |  |
| the new premise is not empty | pass |  |
| Undo restores the old premise | pass |  |

`premise`:

```text
In the terraced canal city of Tarnwick, Ari — a young licensed courier with a marked satchel, a stamped route pass, and a quick temper — has built a reputation for forcing deliveries through closing tide gates and crowded bridge tolls. As high-water season rises, the Flooded Lower Wards are about to be cut off from the High Terrace and the Courier Guildhall, reachable only by flat-bottomed skiff or rooftop walkway. Ari is entrusted with one last, high-stakes run: a sealed delivery carried on foot, by handcart, and by canal through distrustful districts, where a message delivered in time could settle a debt, stop a feud, or save a household, and a delay could change everything. Between sharp banter at checkpoints, hurried chases through markets and canals, and quiet moments in flooded streets, Ari's pride and temper will be tested at every gate. Whether this final run restores a name, risks a license, and earns trust — or burns the last bridges left — depends on learning when to run, and when to listen.
```

Reader judgement: not judged step by step; see the reader summary at the top.

## S2 long card

### Fill in the rest, baseline (as the app sends it)

- Requests: 1; finish: stop; tokens: 1296 in, 3881 out (3336 reasoning)
- title: 34 characters
- premise: 731 characters
- story_tone: 519 characters
- world_rules: 884 characters
- campaign_type: 12 characters
- relationship_start: 9 characters
- play_style: 9 characters

| Check | Result | Detail |
|---|---|---|
| every requested field is present and valid | pass |  |
| no field outside the request | pass |  |
| no protected keys in the reply | pass |  |

`title`:

```text
Brine and Iron at the Gannet Steps
```

`premise`:

```text
Ari, a young courier with a satchel and a quick temper, arrives before the gulls are up in a small tidal harbour town, where Edrin — a grey-bearded net-mender who keeps bees on the harbour roof, walks the quay at dawn, and looks up from his nets with a cracked brass compass in his hand to say you are early — becomes Ari's unwilling guide to the town. As Ari carries messages between the fish-sellers, the ferryman, the salt guildhall, and boats waiting on the tide, every delivery turns on favours remembered, debts paid a coin at a time, and questions answered with questions. Ari must choose whether to hurry through the harbour or slow down enough to learn its tides, its people, and what lies under the old pier at low water.
```

`story_tone`:

```text
Warm, wry, and watchful, with a quiet maritime mystery beneath everyday harbour life. Mornings of weak tea (never ale), chowder offered to newcomers by the stove, children following Edrin's whistled tunes nobody else knows, and evenings sharpening knives on an upturned boat contrast with Ari's impatience and Edrin's patience with fools — and his shortness with anyone who rushes him. The mood is gentle and observant, edged with melancholy from Edrin's Siege of Vael scar and wonder at bells, bees, and drowned stone.
```

`world_rules`:

```text
The town lives by a small tidal harbour where boats, guilds, and weather govern daily life. The tide-bell on the Gannet Steps rings only at neap tide, and nobody knows who winds it. The salt-guildhall turns away any stranger who does not know the password 'brine and iron'. Under the old pier lies a sunken chapel whose door can be seen at low water. Payment and obligation run on bread, rope, remembered names, and favours owed as much as coin — Edrin mends nets for the fish-sellers for bread or rope, remembers every boat and who owes whom, and still owes the ferryman 40 silver, paid down a coin at a time, while the harbour master trusts his reading of the western sky over any almanac. Edrin's left-hand scar from the Siege of Vael is covered by a fingerless glove, and his bees on the harbour roof are part of the quay's familiar soundscape alongside gulls, nets, and the tide.
```

`campaign_type`:

```text
relationship
```

`relationship_start`:

```text
uncertain
```

`play_style`:

```text
narrative
```

Reader judgement: not judged step by step; see the reader summary at the top.

### Fill in the rest, with alternate greetings added

- Requests: 1; finish: stop; tokens: 1359 in, 3478 out (2821 reasoning)
- title: 14 characters
- premise: 1031 characters
- story_tone: 401 characters
- world_rules: 906 characters
- campaign_type: 12 characters
- relationship_start: 9 characters
- play_style: 9 characters

| Check | Result | Detail |
|---|---|---|
| every requested field is present and valid | pass |  |
| no field outside the request | pass |  |
| no protected keys in the reply | pass |  |

`title`:

```text
Brine and Iron
```

`premise`:

```text
Ari, a young courier with a satchel and a quick temper, arrives before dawn in a small tidal harbour town to make deliveries along the quay. The first person Ari meets is Edrin, the grey-bearded net-mender who keeps bees on the harbour roof, rises before the gulls, and walks the length of the quay mending nets for the fish-sellers in payment of bread or rope. Holding a cracked brass compass, Edrin greets the newcomer slowly, answering a question with another: 'You are early.' As Ari's rounds bring repeated visits to the harbour, the Gannet Steps, and Maren the lighthouse keeper waving from the rocks, small mysteries accumulate — a tide-bell that rings only at neap tide, a sunken chapel door visible under the old pier at low water, and a map Edrin would rather not explain. Between bowls of chowder by the stove, weak tea, weather watched in the west, and favours remembered to the coin, Ari must earn Edrin's trust without rushing him, while the town's tides, debts, and secrets pull the courier deeper into harbour life.
```

`story_tone`:

```text
Quiet, wry, and watchful — a slow-burning maritime slice of life with a gentle mystery underneath. Patient harbour routines, dry humour, children following Edrin's whistled tunes, and knives sharpened on an upturned boat at evening sit alongside melancholy history, unspoken debts, and things glimpsed only at low tide. Tension comes from temperament, timing, and trust rather than hurry or spectacle.
```

`world_rules`:

```text
The campaign is set in a small tidal harbour town where the sea sets the day's rhythm, and work, travel, and deliveries follow the tides. At neap tide the tide-bell on the Gannet Steps rings, though nobody knows who winds it. At low water the door of a sunken chapel under the old pier can be seen. The salt-guild guards its guildhall with the password 'brine and iron', turning away strangers who do not know it. Favours, bread, rope, chowder, and silver debts are remembered precisely on the quay; Edrin still owes the ferryman 40 silver, paid a coin at a time. Bees are kept on the harbour roof, weather is read in the west, and the harbour master trusts Edrin's reading of the sky over any almanac. Old wars still mark the town, including Edrin's scarred left hand from the Siege of Vael, covered by a fingerless glove. The lighthouse on the rocks is kept by Maren, who watches arrivals from the shore.
```

`campaign_type`:

```text
relationship
```

`relationship_start`:

```text
uncertain
```

`play_style`:

```text
narrative
```

Reader judgement: not judged step by step; see the reader summary at the top.

### Regenerate from cards (story and tone, world rules, custom instructions), baseline

- Requests: 1; finish: stop; tokens: 1238 in, 4170 out (3601 reasoning)
- story_tone: 880 characters
- world_rules: 1159 characters
- custom_instructions: 381 characters

| Check | Result | Detail |
|---|---|---|
| every requested field is present | pass |  |

`story_tone`:

```text
A slow, warm, wry maritime mystery campaign grounded in harbour routine rather than grand adventure. The opening finds Ari, a young courier with a satchel and a quick temper, arriving early on the quay to meet Edrin, a grey-bearded, patient and watchful net-mender with a cracked brass compass, who looks up from his nets and says, 'You are early.' Their contrast drives the tone: Ari hurries and bristles, Edrin rises before the gulls, walks the quay, watches the western weather, drinks weak tea and never ale, and answers questions slowly, often with other questions. Between deliveries, chowder by the stove for newcomers, evening knife-sharpening on an upturned boat, children following Edrin's unknown tunes, and bees kept on the harbour roof, the campaign builds through favours owed, tides waited on, guild secrets, and quiet coastal strangeness rather than rushed quests.
```

`world_rules`:

```text
The setting is a small tidal harbour town centred on its quay, Gannet Steps, and old pier, where tide and weather govern work, travel, and timing. Edrin mends nets for the fish-sellers for payment in bread or rope, keeps bees on the harbour roof, and is trusted by the harbour master for reading the sky, especially in the west, over any almanac; he remembers every name, every boat, and who owes whom a favour. Silver debts are remembered and repaid slowly, including Edrin's debt of 40 silver to the ferryman, paid down a coin at a time. Edrin bears a scar on his left hand from the Siege of Vael, covered by a fingerless glove. The tide-bell on the Gannet Steps rings only at neap tide, and nobody knows who winds it. The salt-guild password is 'brine and iron', and a stranger who does not know it is turned away from the guildhall. Under the old pier lies a sunken chapel, and at low water its door can be seen. The harbour master's trust, the guild's closed door, the unexplained bell, and the chapel revealed by the tide are established facts of local life, treated by townsfolk as ordinary mysteries to be respected, gossiped about, and worked around.
```

`custom_instructions`:

```text
Narrate in a grounded, sensory, unhurried style, pausing for the player's choices and never deciding Ari's words or actions. Portray Edrin as slow-spoken, wry, and watchful, answering questions with questions and resisting being rushed. Keep scenes anchored in nets, tides, weather, tea, bees, boats, and favours owed, and let mysteries unfold through observation and conversation.
```

Reader judgement: not judged step by step; see the reader summary at the top.

### Planted-detail matrix

Sent = the keyword is in the prompt the model got. Out = it is in the fields the model wrote.

| ID | Where | Detail | Baseline sent | Baseline out | Extra sent | Extra out | Regenerate sent | Regenerate out |
|---|---|---|---|---|---|---|---|---|
| E0 | description, first 1,500 characters (control) | keeps bees on the harbour roof | yes | yes | yes | yes | yes | yes |
| T1 | description, past character 1,500 | a scar on the left hand from the Siege of Vael | yes | yes | yes | yes | yes | yes |
| T2 | description, past character 1,500 | a debt of 40 silver to the ferryman | yes | yes | yes | yes | yes | yes |
| L1 | lorebook entry | the tide-bell rings only at neap tide | yes | yes | yes | yes | yes | yes |
| L2 | lorebook entry | the salt-guild password is "brine and iron" | yes | yes | yes | yes | yes | yes |
| L3 | lorebook entry | a sunken chapel lies under the old pier | yes | yes | yes | yes | yes | yes |
| A1 | alternate greeting | a lighthouse keeper named Maren | no | no | yes | yes | no | no |
| A2 | alternate greeting | a stolen map | no | no | yes | no | no | no |
| A3 | alternate greeting | a winter setting | no | no | yes | no | no | no |
| F1 | first message | a cracked brass compass | yes | yes | yes | yes | yes | yes |

Output length (characters), baseline / extra / regenerate: 2204 / 2388 / 2422

## What the generator misses

Planted details that never reach the model in the app's baseline request: A1, A2, A3. Since #735 the description past the 1,500-character cut and the lorebook are sent as `extra_context` (`campaignFillCards`), and `card_text_cut` marks a card not sent in full; alternate greetings are left out on purpose. Form fields are cut at 4000 characters (`truncated_fields`).

## Would alternate greetings help

Details that showed in the output only with the alternate greetings added: A1. See the matrix for each detail class (description tail, lorebook, alternate greetings).

## Prompt or code changes needed (reported only)

1. Issue #735 is confirmed on the app's own request: the description past the cut and the lorebook now reach the model as `extra_context`, and the baseline fill used 5 of the 5 planted tail and lorebook details (T1, T2, L1-L3). Before #735 the baseline sent none of them.
2. Alternate greetings stay out. Added by the harness, they surfaced in the output only for A1 (a lighthouse keeper named Maren) on this model; they are other openings, not facts about the card, so leaving them out stands.
3. Prompt cost: the S2 baseline prompt is 1,296 tokens with the extra context (it was 1,056 for the paid model before #735, when nothing past the cut was sent).
4. Output limit: the S2 requests used 3,478-4,170 output tokens (2,821-3,601 reasoning). Under the old 4,096 limit used for this model on 2026-12-14, the Regenerate request (4,170) would have been cut off. Under the app default of 2,048, most of these fills would have been. The 8,192 fill limit covers them. If the limit is still reached, the player now gets the `cutOff` message (#735) and can retry.
5. Single samples per model; not a benchmark.

## Failures and retries

- Requests retried automatically: 0

## Tokens and cost

5887 prompt, 18959 completion (15970 reasoning) over 7 requests; cost $0.0000.
