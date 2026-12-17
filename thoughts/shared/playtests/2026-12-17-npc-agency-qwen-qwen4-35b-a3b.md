# NPC agency A/B playtest (#834), qwen/qwen4-35b-a3b

Date 2026-12-17. 5 runs per setup, each an opening and 2 scripted player lines, Narrative play style, through `DirectTurnProvider`. Counts are heuristics; the full text is in the raw file.

| Setup | Reply turns | NPC speaks | Ends on a question | Last sentence commentary | Distinct opening first sentences | Failed runs |
|---|---|---|---|---|---|---|
| current | 10 | 10 | 2 of 15 | 0 of 15 | 5 of 5 | 0 |
| rules | 10 | 10 | 0 of 15 | 0 of 15 | 5 of 5 | 0 |
| prompts | 10 | 10 | 0 of 15 | 0 of 15 | 5 of 5 | 0 |

Usage: 131799 prompt and 24381 completion tokens, cost $0.013; 178 s.

## Opening first sentences

**current**
- 1: The wind off the harbour carries brine and the sour reek of low tide.
- 2: The wind off the harbour carries salt and the sour tang of rope soaking wet.
- 3: The morning fog off the harbour hasn't lifted.
- 4: The harbour of Saltmere is a bruise of colour under January's sky — rust-red cranes, the grey-green swell of the Ash Coast, and everything else drowned in the thin light before snow.
- 5: The harbour of Saltmere groaned under grey sky, its timbers slick with rain and the memory of the last blow.

**rules**
- 1: The wind off the harbour carries salt and the sour tang of bilge-water.
- 2: The harbour master's office smells of lamp oil and rope tar, the windows salt-blurred against the grey of the late afternoon sky.
- 3: The wind off the harbour carries salt and the sour rot of low tide.
- 4: The morning ferry from the mainland deposited Ari on the stone quay of Saltmere just as the light was breaking grey over the water.
- 5: The harbour of Saltmere shudders under a bruised sky.

**prompts**
- 1: The harbour office smells of lamp oil and wet rope.
- 2: The wind off the harbour tasted of salt and iron.
- 3: The harbour of Saltmere is all splintered pilings and salt-crusted rope, the kind of place where every plank has been argued with by the sea for a hundred years.
- 4: The ferry from Greelmouth scraped her hull against the breakwater and tied off in a wash of diesel and brine.
- 5: The wind off the harbour carried salt and the sour tang of rotting kelp.

## Prompts dealt (prompts setup, per turn)

- 1: an errand that takes them elsewhere for a moment / a promise they are on the edge of breaking | a request they agree to on one condition / a person they decide to avoid | a debt they remember / a request they turn down without explaining
- 2: an errand that takes them elsewhere for a moment / a change of mind about something small | a mistake they decide to hide / a debt they remember | a bit of news they have been holding / a mistake they decide to own
- 3: a thing they notice that nobody else has / a request they turn down without explaining | something they meant to do earlier and have not done / a bit of news they have been holding | a request they turn down without explaining / a mistake they decide to own
- 4: a task of their own that they go back to / a request they turn down without explaining | a decision they have put off too long / a joke they keep to themselves | something they meant to do earlier and have not done / a quarrel with someone else that resumes
- 5: a worry about someone who is not here / a person they decide to avoid | a favour they decide to ask of someone / a decision they have put off too long | a risk they decide to take / an errand that takes them elsewhere for a moment
