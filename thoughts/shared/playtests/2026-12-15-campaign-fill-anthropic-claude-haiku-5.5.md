# Campaign fill playtest: anthropic/claude-haiku-5.5 (2026-12-15)

Issue #721, epic #714. Tool: `client/tool/playtest/campaign_fill_playtest_test.dart`. Single samples: anecdotal, not a benchmark.

Reader summary (single sample, after #735): every check passed in S1 and S2 (no failures, no retries). In the S2 baseline, the request the app now sends, the model used all five details past the description cut and from the lorebook (T1, T2, L1-L3): the title "Brine and Iron" is the salt-guild password, and the premise names the tide-bell on the Gannet Steps. The output is coherent and fits the card. Alternate greetings are not sent; added by the harness, one of the three (A2) showed up.

## Settings and estimate vs actual

| Setting | Value |
|---|---|
| Provider | OpenRouter |
| Model | `anthropic/claude-haiku-5.5` |
| Max output tokens | 8192 per fill request (client default 2048) |
| Temperature | 0.7 (the app default) |
| Scenarios | s1, s2 |
| Requests estimated | 7 (at most 10 with the automatic retry) |
| Requests actual | 7 (0 retried) |
| Tokens estimated | about 28000 prompt, 4200 completion |
| Tokens actual | 8572 prompt, 6219 completion (2565 reasoning) |
| Cost | $0.0039 (7 of 7 requests priced) |
| Duration | 37 s |

## S1 one-character start

### Fill in the rest (one short player card)

- Requests: 1; finish: stop; tokens: 499 in, 780 out (245 reasoning)
- title: 26 characters
- premise: 602 characters
- story_tone: 227 characters
- world_rules: 596 characters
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
The Satchel of Ashen Roads
```

`premise`:

```text
Ari, a young courier with a battered satchel and a quick temper, is entrusted with a sealed dispatch that the road-guilds, the city watch, and a shadowy merchant house all want for themselves. The letter's seal is one that was supposed to be broken only in the event of a succession crisis. As Ari carries it across the fractured provinces, every stop brings new pursuers, old debts, and a choice: deliver the message as sworn, read it and risk the consequences, or sell it to whoever pays the most. Ari's temper has already gotten them into trouble, and it may be the thing that decides how this ends.
```

`story_tone`:

```text
Brisk and adventurous, with moments of tension and dry humor. Scenes move quickly across roads, inns, and crowded markets, balancing danger with personal stakes and the small kindnesses that make a traveler's life worth living.
```

`world_rules`:

```text
The setting is a patchwork of river kingdoms linked by old imperial roads. Couriers belong to licensed guilds that carry letters, parcels, and coin under oath, and breaking a courier's oath is treated as a serious crime. Sealed dispatches bearing the crown's old wax may only be opened by the addressee or by a magistrate's writ. Travel between provinces requires waystation passes, and the roads are patrolled unevenly, so bribery, forged papers, and favors are common currency. Magic is rare and mostly limited to hedge-sorcerers and sealed relics, and no single power fully controls the roads.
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

- Requests: 1; finish: stop; tokens: 897 in, 451 out (150 reasoning)
- original: 602 characters, expanded: 906 characters

| Check | Result | Detail |
|---|---|---|
| a premise came back | pass |  |
| expanded text keeps the details of the original | pass | 37 of 40 longer words kept |
| expanded text is not shorter than the original | pass | 602 -> 906 characters |

`premise`:

```text
Ari, a young courier with a battered satchel and a quick temper, is entrusted with a sealed dispatch that the road-guilds, the city watch, and a shadowy merchant house all want for themselves. The letter bears the crown's old wax, the seal reserved for a succession crisis, and by the guild's oath it may be opened only by the addressee or by a magistrate's writ. Ari has neither, and the rumors already moving along the imperial roads suggest that the contents could decide who rules the river kingdoms. As Ari carries it across the fractured provinces, every waystation brings new pursuers, old debts, and forged papers that are harder to trust than they look. Each stop forces a choice: deliver the message as sworn, read it and risk the consequences, or sell it to whoever pays the most. Ari's temper has already gotten them into trouble on the road, and it may be the thing that decides how this ends.
```

Reader judgement: not judged step by step; see the reader summary at the top.

### Expand world rules (player typed "Magic has a cost.")

- Requests: 1; finish: stop; tokens: 706 in, 528 out (188 reasoning)

| Check | Result | Detail |
|---|---|---|
| rules came back | pass |  |
| keeps the typed detail (magic and cost) | pass |  |
| longer than the typed rule | pass | 17 -> 1044 characters |

`world_rules`:

```text
Magic has a cost. Every working of sorcery draws on something paid for in full, and the price is never hidden from the one who casts it, though it is often underestimated. Minor charms, such as warding a door or quickening a horse, usually take a small toll: a night's sleep, a memory of a pleasant afternoon, or the warmth from one's hands for a day. Greater workings demand heavier payment, including years of life, the health of a loved one, or a true name surrendered to a binding. Seals of the old houses, including the one on Ari's dispatch, are bound by oaths so old that the price has been forgotten by everyone except the families who still hold the keys. Road-guilds and the city watch keep ledgers of who has paid what, and a practitioner who cannot pay is said to be 'owed.' Creditors may collect in coin, in service, or in kind, and a debt to the wrong party can follow a traveler from province to province. Magic cannot create something from nothing; it only moves cost from one place to another, and the balance always comes due.
```

Reader judgement: not judged step by step; see the reader summary at the top.

### Clear premise, then Fill in the rest again

- Requests: 1; finish: stop; tokens: 696 in, 506 out (122 reasoning)

| Check | Result | Detail |
|---|---|---|
| Clear empties the premise | pass |  |
| only the cleared field is refilled | pass | refilled: premise |
| the other fields are byte-identical | pass |  |
| the new premise is not empty | pass |  |
| Undo restores the old premise | pass |  |

`premise`:

```text
Ari is a young courier licensed by a river-kingdom guild, carrying letters, parcels, and coin under oath along the old imperial roads. Ari has a satchel, a quick temper, and a habit of answering trouble before thinking it through. On a rain-soaked afternoon at a crowded waystation, Ari is handed a sealed dispatch bearing the crown's old wax, addressed to a magistrate who has not been seen in months. The seal is already cracked, and the courier's oath means Ari cannot simply hand it off and forget it. Before the next dawn, Ari learns that the letter names several provincial officials in a scheme to sell waystation passes, and that a rival courier who once carried the same route has been found dead in a ditch. Forged papers are everywhere, bribes buy silence at every gate, and no single power controls the roads. Ari must decide whom to trust, how far to bend the guild's rules, and whether to deliver the dispatch, reseal it, or use it to bargain for a life. Each stop along the road brings a new favor owed, a new danger, and a chance to prove that an oath still means something in a land where almost everything else is for sale.
```

Reader judgement: not judged step by step; see the reader summary at the top.

## S2 long card

### Fill in the rest, baseline (as the app sends it)

- Requests: 1; finish: stop; tokens: 1921 in, 1293 out (545 reasoning)
- title: 14 characters
- premise: 765 characters
- story_tone: 406 characters
- world_rules: 776 characters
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
Ari, a young courier with a satchel and a quick temper, arrives early at a small tidal harbour town with a parcel that must reach the guildhall before the spring tide. On the quay they meet Edrin, a grey-bearded net-mender who rises before the gulls, keeps bees on the harbour roof, and answers questions with other questions. Edrin is the first to notice that Ari is early, and he seems to know exactly why. As Ari learns the town's rhythms, from the tide-bell on the Gannet Steps to the salt-guild password, Edrin becomes both a reluctant guide and a watchful judge. Ari must earn his trust while uncovering why the parcel matters, what Edrin's scarred left hand and unpaid debt to the ferryman conceal, and what lies beneath the old pier when the water runs low.
```

`story_tone`:

```text
Quiet and atmospheric, with a wry, unhurried warmth. Long stretches of ordinary harbour life (mending nets, shared chowder by the stove, whistled tunes that children follow) give way to sharp moments of tension when secrets surface. Humour comes from Edrin's dry patience and Ari's impatience. The mood stays grounded and melancholy at its edges, shaped by old wars and small debts paid one coin at a time.
```

`world_rules`:

```text
The town sits on a tidal coast where the rhythm of the sea governs daily life. Low water reveals hidden places, such as the door of a sunken chapel beneath the old pier, and neap tides are when the tide-bell on the Gannet Steps rings, though no one knows who winds it. The salt-guild guards its hall with a password, 'brine and iron', and strangers who do not know it are turned away. Trade runs on favours, bread, rope and debts, and the harbour master trusts the sky's signs over almanacs. Coin is scarce and debts are long remembered; Edrin keeps a detailed mental ledger of every name, boat and obligation. The Siege of Vael is a recent, painful memory that the town rarely speaks of. Weather is read from the western horizon, and the sea shapes both livelihoods and fate.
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

Reader judgement: not judged step by step; see the reader summary at the top.

### Fill in the rest, with alternate greetings added

- Requests: 1; finish: stop; tokens: 2023 in, 1300 out (573 reasoning)
- title: 35 characters
- premise: 752 characters
- story_tone: 314 characters
- world_rules: 903 characters
- campaign_type: 9 characters
- play_style: 9 characters

| Check | Result | Detail |
|---|---|---|
| every requested field is present and valid | pass |  |
| no field outside the request | pass |  |
| no protected keys in the reply | pass |  |

`title`:

```text
The Tide-Bell and the Sunken Chapel
```

`premise`:

```text
Ari, a young courier with a satchel and a quick temper, reaches a small tidal harbour town carrying a package that someone is willing to kill for. The first person to greet Ari is Edrin, a grey-bearded net-mender who watches the western sky and seems to know everyone's business. He has a cracked brass compass in his hand and a greeting that is more accusation than welcome: "You are early." Edrin still owes 40 silver to the ferryman and pays it down one coin at a time, and a stolen map he has slid across the table points toward a sunken chapel under the old pier. As the tide turns, Ari must decide whom to trust, learn the town's old customs, and find out who else wants the map and why the tide-bell on the Gannet Steps rang at the wrong moment.
```

`story_tone`:

```text
Quiet and atmospheric, with slow-burning tension, salt-stained melancholy and dry humour. Long stretches of harbour routine, weather-watching and small kindnesses give way to sudden danger when the tide, a debt or an old war comes calling. Edrin's patience and wit set the pace; Ari's impatience provides friction.
```

`world_rules`:

```text
The town sits on a tidal harbour. The tide governs when the quay, the pier and the steps can be reached, and some places are visible or accessible only at low water. The tide-bell on the Gannet Steps rings only at neap tide, and no one living knows who winds it. The salt-guild holds the guildhall, and a stranger who does not know the guild password, "brine and iron", is turned away at the door. Under the old pier lies a sunken chapel whose door can be seen only at low water. Fishermen and net-menders trade in bread, rope and favours rather than strict coin, though silver debts are still recorded and remembered. The harbour master trusts the sky over almanacs, and the weather comes in from the west. The Siege of Vael is a recent, painful memory, and its survivors carry scars that people rarely speak about. Boats, names and debts are tracked by the townsfolk, who keep memory of who owes whom.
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

### Regenerate from cards (story and tone, world rules, custom instructions), baseline

- Requests: 1; finish: stop; tokens: 1830 in, 1361 out (742 reasoning)
- story_tone: 410 characters
- world_rules: 1054 characters
- custom_instructions: 325 characters

| Check | Result | Detail |
|---|---|---|
| every requested field is present | pass |  |

`story_tone`:

```text
Quiet, weathered coastal drama with a slow-burn mystery and dry, understated warmth. The daily rhythms of a tidal harbour (nets, tides, gulls, weak tea, the smell of salt and tar) sit over an undercurrent of old war, unpaid debts and things buried under the water. Tension builds through atmosphere, gossip and small revelations rather than sudden spectacle. Humour is wry and human, and hope has to be earned.
```

`world_rules`:

```text
The setting is a small tidal harbour town on a grey western coast. The tide governs the rhythm of life: boats move on the flood, the quay is walked at low water, and the old pier's sunken chapel shows its door only when the water is out. The Gannet Steps tide-bell rings only at neap tide, and no one living knows who winds it. The salt-guild guildhall admits only those who know the password 'brine and iron'; strangers who lack it are turned away at the door. Weather is read from the western sky, and the harbour master trusts that reading over any almanac. Trade runs on silver coin, but fish-sellers and net-menders also settle accounts in bread or rope. Everyone in town knows the boats, the names and who owes whom a favour, so reputation and debt travel quickly. The Siege of Vael is a recent, painful memory, and its veterans carry visible scars and private silences. Debts are remembered, and they are paid down slowly if at all. Magic, if present, is rare and unexplained, and the town distrusts anything it cannot read in the tide or the sky.
```

`custom_instructions`:

```text
Write in short, concrete sentences with sensory harbour detail. Let guarded characters answer with questions and reveal lore through dialogue, objects and small actions rather than exposition. Keep the pace unhurried. Give the player's character clear choices and visible consequences, and let the town remember what they do.
```

Reader judgement: not judged step by step; see the reader summary at the top.

### Planted-detail matrix

Sent = the keyword is in the prompt the model got. Out = it is in the fields the model wrote.

| ID | Where | Detail | Baseline sent | Baseline out | Extra sent | Extra out | Regenerate sent | Regenerate out |
|---|---|---|---|---|---|---|---|---|
| E0 | description, first 1,500 characters (control) | keeps bees on the harbour roof | yes | yes | yes | no | yes | no |
| T1 | description, past character 1,500 | a scar on the left hand from the Siege of Vael | yes | yes | yes | yes | yes | yes |
| T2 | description, past character 1,500 | a debt of 40 silver to the ferryman | yes | yes | yes | yes | yes | no |
| L1 | lorebook entry | the tide-bell rings only at neap tide | yes | yes | yes | yes | yes | yes |
| L2 | lorebook entry | the salt-guild password is "brine and iron" | yes | yes | yes | yes | yes | yes |
| L3 | lorebook entry | a sunken chapel lies under the old pier | yes | yes | yes | yes | yes | yes |
| A1 | alternate greeting | a lighthouse keeper named Maren | no | no | yes | no | no | no |
| A2 | alternate greeting | a stolen map | no | no | yes | yes | no | no |
| A3 | alternate greeting | a winter setting | no | no | yes | no | no | no |
| F1 | first message | a cracked brass compass | yes | no | yes | yes | yes | no |

Output length (characters), baseline / extra / regenerate: 1992 / 2027 / 1791

## What the generator misses

Planted details that never reach the model in the app's baseline request: A1, A2, A3. Since #735 the description past the 1,500-character cut and the lorebook are sent as `extra_context` (`campaignFillCards`), and `card_text_cut` marks a card not sent in full; alternate greetings are left out on purpose. Form fields are cut at 4000 characters (`truncated_fields`).

## Would alternate greetings help

Details that showed in the output only with the alternate greetings added: A2, F1. See the matrix for each detail class (description tail, lorebook, alternate greetings).

## Prompt or code changes needed (reported only)

1. Issue #735 is confirmed on the app's own request: the description past the cut and the lorebook now reach the model as `extra_context`, and the baseline fill used 5 of the 5 planted tail and lorebook details (T1, T2, L1-L3). Before #735 the baseline sent none of them.
2. Alternate greetings stay out. Added by the harness, they surfaced in the output only for A2 (a stolen map) on this model; they are other openings, not facts about the card, so leaving them out stands.
3. Prompt cost: the S2 baseline prompt is 1,921 tokens with the extra context (it was 1,056 for the paid model before #735, when nothing past the cut was sent).
4. Output limit: the largest fill used 1,361 output tokens (742 reasoning), well under the 8,192 fill limit. No change needed.
5. Single samples per model; not a benchmark.

## Failures and retries

- Requests retried automatically: 0

## Tokens and cost

8572 prompt, 6219 completion (2565 reasoning) over 7 requests; cost $0.0039.
