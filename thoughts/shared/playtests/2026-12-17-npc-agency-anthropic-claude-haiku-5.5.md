# NPC agency A/B playtest (#834), anthropic/claude-haiku-5.5

Date 2026-12-17. 5 runs per setup, each an opening and 2 scripted player lines, Narrative play style, through `DirectTurnProvider`. Counts are heuristics; the full text is in the raw file.

| Setup | Reply turns | NPC speaks | Ends on a question | Last sentence commentary | Distinct opening first sentences | Failed runs |
|---|---|---|---|---|---|---|
| current | 10 | 10 | 2 of 15 | 0 of 15 | 5 of 5 | 0 |
| rules | 10 | 10 | 1 of 15 | 0 of 15 | 4 of 5 | 0 |
| prompts | 10 | 10 | 2 of 15 | 0 of 15 | 3 of 5 | 0 |

Usage: 241609 prompt and 22881 completion tokens, cost $0.020; 167 s.

## Opening first sentences

**current**
- 1: The wind off the Ash Coast rattles the shutters of the harbour office in Saltmere, and the smell of tar and wet rope drifts in with the grey light.
- 2: The wind off the Ash Coast cuts through Saltmere's fish-stink and wet timber, and the harbour is grey under a low sky.
- 3: The wind off the Ash Coast smells of salt and wet timber as Ari climbs the slick stone steps into Saltmere.
- 4: Rain hammers the slate roofs of Saltmere, and the harbour below is a churning grey mess of masts.
- 5: The wind off the Ash Coast smells of salt and wet timber as Ari climbs the stone steps into Saltmere.

**rules**
- 1: The wind off the Ash Coast smells of salt and coal smoke, and the harbour at Saltmere is already half-empty.
- 2: The wind off the Ash Coast smells of salt and coal smoke, and the harbour at Saltmere is already half-empty.
- 3: The wind off the Ash Coast smells of salt and coal smoke, and the wooden planks of Saltmere's harbour groan under the weight of the tide.
- 4: The wind off the Ash Coast smells of salt and coal smoke, and the harbour at Saltmere is already half-shuttered against the coming storms.
- 5: The wind off the Ash Coast smells of salt and coal smoke, and it rattles the shutters of the harbour office at Saltmere.

**prompts**
- 1: The wind off the Ash Coast has teeth tonight.
- 2: The wind off the Ash Coast cuts through the gaps in the harbour shutters, carrying salt and the smell of tar.
- 3: The wind off the Ash Coast smells of salt and coal smoke.
- 4: The wind off the Ash Coast smells of salt and coal smoke.
- 5: The wind off the Ash Coast smells of salt and coal smoke.

## Prompts dealt (prompts setup, per turn)

- 1: an errand that takes them elsewhere for a moment / a promise they are on the edge of breaking | a request they agree to on one condition / a person they decide to avoid | a debt they remember / a request they turn down without explaining
- 2: an errand that takes them elsewhere for a moment / a change of mind about something small | a mistake they decide to hide / a debt they remember | a bit of news they have been holding / a mistake they decide to own
- 3: a thing they notice that nobody else has / a request they turn down without explaining | something they meant to do earlier and have not done / a bit of news they have been holding | a request they turn down without explaining / a mistake they decide to own
- 4: a task of their own that they go back to / a request they turn down without explaining | a decision they have put off too long / a joke they keep to themselves | something they meant to do earlier and have not done / a quarrel with someone else that resumes
- 5: a worry about someone who is not here / a person they decide to avoid | a favour they decide to ask of someone / a decision they have put off too long | a risk they decide to take / an errand that takes them elsewhere for a moment
