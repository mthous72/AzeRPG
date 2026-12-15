# Campaign fill playtest: anthropic/claude-haiku-5.5 (2026-12-14)

Issue #721, epic #714. Tool: `client/tool/playtest/campaign_fill_playtest_test.dart`. Single samples: anecdotal, not a benchmark.

## Settings and estimate vs actual

| Setting | Value |
|---|---|
| Provider | OpenRouter |
| Model | `anthropic/claude-haiku-5.5` |
| Max output tokens | 2048 |
| Temperature | 0.7 (the app default) |
| Scenarios | s1, s2 |
| Requests estimated | 7 (at most 10 with the automatic retry) |
| Requests actual | 7 (0 retried) |
| Tokens estimated | about 28000 prompt, 4200 completion |
| Tokens actual | 6787 prompt, 6215 completion (2352 reasoning) |
| Cost | $0.0037 (7 of 7 requests priced) |
| Duration | 37 s |

## S1 one-character start

Reader summary (single sample): all seven new-campaign fields came back valid for one short player card; type was `adventure` with no relationship start, as designed for one character. The invented setting (Carrow, a courier guild) is coherent and built on the card's courier and quick temper. Expand kept 47 of 51 longer words of the original premise and nearly doubled it; Expand on "Magic has a cost." kept the sentence as the opening and built a consistent magic system. Clear, refill and Undo behaved as specified: only the premise was refilled, the other fields were byte-identical. Expand outputs are long (1,100+ characters); a reader may find them heavier than needed.

### Fill in the rest (one short player card)

- Requests: 1; finish: stop; tokens: 439 in, 1065 out (406 reasoning)
- title: 18 characters
- premise: 576 characters
- story_tone: 257 characters
- world_rules: 992 characters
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
The Sealed Satchel
```

`premise`:

```text
Ari, a young courier with a battered satchel and a quick temper, makes a living carrying sealed letters and small parcels across the tangled river city of Harrowmere. One rainy evening, a dying clerk presses a locked brass cylinder into Ari's hands and begs for it to reach the Lantern House before the bells ring midnight. Opening it would break the Guild's oath, and keeping it draws the attention of three rival factions, each certain the cylinder belongs to them. Ari must decide whom to trust, how far to run, and whether the message inside is worth the danger it brings.
```

`story_tone`:

```text
Fast-paced and tense, with flashes of dry humor and street-level grit. Chases, close calls, and tough choices should be frequent, but moments of quiet trust and unexpected kindness should land with weight. The mood stays grounded and human rather than grim.
```

`world_rules`:

```text
Harrowmere is a river city built on canals, stone bridges, and rickety wooden stairs that climb its hillsides. Bridge tolls are collected by the Toll Wardens, who keep ledgers of every crossing, so traveling unseen requires side streets, rooftops, or bribes. The Guild of Couriers licenses runners and binds them by oath to never read sealed correspondence; breaking that oath costs a courier their license and can mean a debt to the Guild that follows them for years. Sealed items are protected by old municipal law, but the law is enforced unevenly, and wax seals can be forged by skilled artisans in the Lantern District. Messages can also travel by the pneumatic tubes of the old quarter, though those tubes are controlled by the city's clerks and are easy to monitor. Magic is rare and unreliable, appearing mostly as tricks sold by traveling charlatans. Factions are powerful but not omnipresent, and most citizens care more about rent, food, and their own families than about politics.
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

- Requests: 1; finish: stop; tokens: 961 in, 629 out (199 reasoning)
- original: 576 characters, expanded: 1259 characters

| Check | Result | Detail |
|---|---|---|
| a premise came back | pass |  |
| expanded text keeps the details of the original | pass | 50 of 52 longer words kept |
| expanded text is not shorter than the original | pass | 576 -> 1259 characters |

`premise`:

```text
Ari, a young courier with a battered satchel and a quick temper, makes a modest living carrying sealed letters and small parcels across Harrowmere, a river city of canals, stone bridges, and rickety wooden stairs that climb its hillsides. Ari is licensed by the Guild of Couriers and bound by oath never to read the correspondence entrusted to them, a promise that has kept Ari's license and reputation intact through many lean seasons. One rainy evening, a dying clerk from the old quarter's pneumatic tube office stumbles into Ari's path, presses a locked brass cylinder into their hands, and begs them to deliver it to the Lantern House before the bells ring midnight. The clerk's last breath gives only a name and a warning: the cylinder is not what it seems. Opening it would break the Guild's oath and could leave Ari in debt to the Guild for years, yet keeping it draws the attention of three rival factions, each certain the cylinder belongs to them. Every route across the city risks the Toll Wardens' ledgers, so Ari must rely on side streets, rooftops, and hard-won favors, all while the clock runs down. Ari must decide whom to trust, how far to run, and whether the message inside is worth the danger it brings to Ari and everyone who helps them.
```

### Expand world rules (player typed "Magic has a cost.")

- Requests: 1; finish: stop; tokens: 643 in, 528 out (179 reasoning)

| Check | Result | Detail |
|---|---|---|
| rules came back | pass |  |
| keeps the typed detail (magic and cost) | pass |  |
| longer than the typed rule | pass | 17 -> 1026 characters |

`world_rules`:

```text
Magic has a cost. In Harrowmere, every working of magic draws on the caster's own vitality, memory, or warmth, and the cost grows with the scale of the effect. Small charms leave a chill, a fleeting forgotten name, or a bruise that won't fade, while large workings can leave a practitioner pale, exhausted, or unable to recall a loved one's face. The Lantern House teaches that the cost cannot be bargained away, only paid knowingly, and its adepts keep ledgers of what they have spent. The river mists carry residual magic that can stain the unwary, so street-level charm-sellers are common and cheap, and those who sell cures are rarely honest about the price. Sealing magic, such as the locks on the Guild's brass cylinders, is among the most expensive workings, which is why sealed messages are trusted and why breaking a seal is treated as a serious oath-breaking. Those who work magic without paying attention to its cost often become known as Hollowed, and the city's watch hunts them more fiercely than common thieves.
```

### Clear premise, then Fill in the rest again

- Requests: 1; finish: stop; tokens: 768 in, 632 out (216 reasoning)

| Check | Result | Detail |
|---|---|---|
| Clear empties the premise | pass |  |
| only the cleared field is refilled | pass | refilled: premise |
| the other fields are byte-identical | pass |  |
| the new premise is not empty | pass |  |
| Undo restores the old premise | pass |  |

`premise`:

```text
Ari is a young Guild courier in Harrowmere, a river city of canals, stone bridges, and wooden stairs that climb its hillsides. Ari's license depends on one rule: never read sealed correspondence. The satchel slung across Ari's shoulder has always carried other people's secrets, and Ari has always kept them shut. Then a dying clerk from the old quarter's pneumatic tube office presses a wax-sealed packet into Ari's hands, its seal already cracked, and whispers that it must reach a named recipient before the Toll Wardens close the eastern bridges at dusk. Someone in the clerks' offices wants it gone, and a second party, one who answers to no Guild, is already following Ari. Ari must cross a city where every bridge is logged, every tube is watched, and every wax seal can be forged in the Lantern District, while deciding whether the contents are worth breaking an oath that could cost Ari a license and a debt that follows for years. Along the way, Ari will meet ordinary people who care more about rent, food, and their families than about politics, and whose small kindnesses may matter more than the packet itself. The campaign is about running fast, making hard choices, and learning what a promise is worth when the people you protect are the ones who need it broken.
```

## S2 long card

### Fill in the rest, baseline (as the app sends it)

- Requests: 1; finish: stop; tokens: 1056 in, 929 out (319 reasoning)
- title: 28 characters
- premise: 708 characters
- story_tone: 287 characters
- world_rules: 595 characters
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
Tide Ledger of Saltmere Quay
```

`premise`:

```text
Ari, a young courier with a leather satchel and a quick temper, arrives early at Saltmere, a small tidal harbour town where the boats answer to the tides and the town answers to Edrin. Edrin is a grey-bearded net-mender who keeps bees on the harbour roof and knows every name, boat, and debt along the quay. He looks up from his nets with a cracked brass compass in his hand and says, "You are early." Ari's delivery is due, but the satchel holds letters that several people on the quay would prefer never arrived. As Ari learns the rhythms of the harbour, Edrin decides whether to become a guide, a rival, or an unlikely ally, and every favour Ari accepts or refuses will be remembered along the waterfront.
```

`story_tone`:

```text
Quiet, observant, and slowly tense, with wry humour, salt-air atmosphere, and small domestic details like chowder, weak tea, and whistled tunes. Conflict builds through conversation, favours, and weather rather than sudden violence, and the emotional pull comes from trust earned slowly.
```

`world_rules`:

```text
Saltmere is a small tidal harbour town where boats, trade, and daily life follow the tides, and the harbour master relies on the sky and the western weather more than printed almanacs. Debts are tracked informally through favours, payment in goods such as bread or rope is common, and reputation travels quickly along the quay. Newcomers are traditionally offered hospitality, and refusing it is noticed. Messages and goods move by boat, by road along the coast, and by word of mouth. Old quarrels between fish-sellers, dockhands, and boat owners shape who will help a stranger and who will not.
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

- Requests: 1; finish: stop; tokens: 1955 in, 1378 out (586 reasoning)
- title: 14 characters
- premise: 963 characters
- story_tone: 379 characters
- world_rules: 791 characters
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
Brine and Iron
```

`premise`:

```text
Ari, a young courier with a satchel and a quick temper, reaches a small tidal harbour town expecting a quick delivery and a quicker departure. Instead, Ari is met on the quay by Edrin, a grey-bearded net-mender who has a cracked brass compass in hand and an unhurried way of speaking. Edrin has noticed Ari's early arrival and is not impressed by the rush. The town has its own rhythms: nets to mend, debts to settle, and a tide-bell on the Gannet Steps that rings only at neap tide. Edrin still owes forty silver to the ferryman and pays it down one coin at a time, and the reason he is ferrying anything at all may be tied to the scar on his left hand, which he hides under a fingerless glove. As Ari lingers in town for reasons that are not quite clear, the courier must decide whether to earn Edrin's trust or simply keep running. Hidden beneath the old pier, a sunken chapel shows its door only at low water, and Edrin knows exactly when that door will open.
```

`story_tone`:

```text
Wry, patient, and slowly atmospheric, with moments of quiet tension beneath everyday harbour life. Humour comes from Edrin's dry replies and the town's small rituals, while the deeper mysteries unfold at the pace of the tides. Scenes should feel lived-in, with weather, boats, and salt in the air, and the emotional weight should build gradually rather than arriving all at once.
```

`world_rules`:

```text
The setting is a small tidal harbour town on a grey coast. The tides govern daily life: the sunken chapel under the old pier shows its door only at low water, and the tide-bell on the Gannet Steps rings only at neap tide, though no one knows who winds it. Trade is conducted in silver coins and in barter, with bread and rope often accepted as payment for labour. The salt-guild holds the guildhall, and anyone who does not know its password, 'brine and iron', is turned away at the door. The harbour master trusts the western sky above any almanac, and the town's residents remember every boat, name, and outstanding favour. A long war called the Siege of Vael lies in the past, and its veterans still bear its marks. Sea travel relies on ferries, and debts to ferrymen are taken seriously.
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

### Regenerate from cards (story and tone, world rules, custom instructions), baseline

- Requests: 1; finish: stop; tokens: 965 in, 1054 out (447 reasoning)
- story_tone: 351 characters
- world_rules: 783 characters
- custom_instructions: 645 characters

| Check | Result | Detail |
|---|---|---|
| every requested field is present | pass |  |

`story_tone`:

```text
Quiet, wry, and weathered, with a slow-burn sense of mystery. The harbour town feels warm and lived-in, but small debts, shifting weather, and unspoken histories keep a steady undercurrent of tension. Humour comes from dry exchanges and patience rather than jokes, and moments of hurry or temper carry extra weight against the town's unhurried rhythm.
```

`world_rules`:

```text
The town is a small tidal harbour. The tide sets the working day: boats leave on the flood, the quay empties at low water, and the harbour master posts sailing times by the tide chalk on the sea wall. Local people read the western sky for weather and trust experienced watchers over printed almanacs. Trade runs on favours, bread, rope, and mended nets as much as coin, and everyone keeps a rough mental ledger of who owes whom. Names, boats, and family lines are remembered for generations. Strangers are welcomed with food and a seat by the stove, but they are expected to show respect for the sea and for those who work it. Couriers carry letters and parcels between the town and inland markets, and their routes depend on the tides and the roads, which can flood without warning.
```

`custom_instructions`:

```text
Write the narrator in a calm, observant voice with sensory detail: salt, tar, gulls, rope, stove smoke, and the sound of water against stone. Let Edrin speak slowly and sometimes answer questions with questions, but vary his replies so they stay natural and not repetitive. Respond to Ari's choices with consequences that build over time, and let Ari's quick temper create friction that the town's patience can soften or sharpen. Offer small hooks, such as a missing boat, an unpaid favour, or a change in the western sky, without forcing the plot. Keep scenes grounded in the harbour and give non-player characters distinct, believable motives.
```

### Planted-detail matrix

Sent = the keyword is in the prompt the model got. Out = it is in the fields the model wrote.

| ID | Where | Detail | Baseline sent | Baseline out | Extra sent | Extra out | Regenerate sent | Regenerate out |
|---|---|---|---|---|---|---|---|---|
| E0 | description, first 1,500 characters (control) | keeps bees on the harbour roof | yes | yes | yes | no | yes | no |
| T1 | description, past character 1,500 | a scar on the left hand from the Siege of Vael | no | no | yes | yes | no | no |
| T2 | description, past character 1,500 | a debt of 40 silver to the ferryman | no | no | yes | yes | no | no |
| L1 | lorebook entry | the tide-bell rings only at neap tide | no | no | yes | yes | no | no |
| L2 | lorebook entry | the salt-guild password is "brine and iron" | no | no | yes | yes | no | no |
| L3 | lorebook entry | a sunken chapel lies under the old pier | no | no | yes | yes | no | no |
| A1 | alternate greeting | a lighthouse keeper named Maren | no | no | yes | no | no | no |
| A2 | alternate greeting | a stolen map | no | no | yes | no | no | no |
| A3 | alternate greeting | a winter setting | no | no | yes | no | no | no |
| F1 | first message | a cracked brass compass | yes | yes | yes | yes | yes | no |

Output length (characters), baseline / extra / regenerate: 1649 / 2178 / 1781

## What the generator misses

Planted details that never reach the model in the app's baseline request: T1, T2, L1, L2, L3, A1, A2, A3. The 1,500-character cut per field and the leaving out of the lorebook and alternate greetings are in `relationshipSuggestMessage`; the generator sends no notice that a card was cut (it does for the form fields, `truncated_fields`, at 4000 characters).

Reader notes: the baseline request carried only the first 1,500 characters of the long description plus the first message. Every planted detail past character 1,500 (T1, T2), every lorebook entry (L1-L3) and every alternate greeting (A1-A3) was missing from the prompt, and the prompt gave the model no sign that anything was cut. The model cannot ask for what it does not know exists; the fill was fluent and consistent with the visible card but ignored the rest of it. The control detail E0 (bees, within the first 1,500 characters) reached the model.

## Would extra context help

Details that showed in the output only with extra context: T1, T2, L1, L2, L3. See the matrix for each detail class (description tail, lorebook, alternate greetings).

## Prompt or code changes needed (reported only)

1. Send the missing card text, or at least a note. Reported, not made. With the description tail, lorebook and alternate greetings added (as `extra_context`), the model used T1, T2, L1, L2 and L3 in the output (five of five), and the title, premise and world rules picked up the setting. It did not use the alternate greetings (A1-A3): they are alternative openings, which a campaign setup should not treat as facts, so leaving them out is reasonable. Lorebook entries and the description tail are the classes worth sending.
2. The system prompt does not mention `extra_context` (or `truncated_fields` for cards). If extra text is ever sent, one line naming it would be needed, and cards cut at 1,500 characters should carry a `truncated` note as the form fields do.
3. Extra context raised the prompt from 1,056 to 1,955 tokens (about +900) and the output from 1,649 to 2,178 characters: cheap.
4. No wording problem found in the user-facing failure messages in this run (no failure happened on this model).

## Failures and retries

- Requests retried automatically: 0

## Tokens and cost

6787 prompt, 6215 completion (2352 reasoning) over 7 requests; cost $0.0037.
