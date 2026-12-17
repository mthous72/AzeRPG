# #834 playtest note: NPC behaviour rules and starting prompts

Three setups, 5 runs each (an opening and 2 scripted player lines, Narrative play style), through the real `DirectTurnProvider`: **current** (rules as before), **rules** (new NPC behaviour rules), **prompts** (new rules and two dealt starting points per turn). Harness: `client/tool/playtest/npc_agency_playtest_test.dart`. Per-model tables and raw replies are beside this note. A free `:free` model was tried first: `meta/muse-ember-1.1:free` is no longer free, and `google/gemma-4-31b-it:free` failed every request, so the cheap `qwen/qwen4-35b-a3b` stands in for it.

| Model | Setup | Ends on a question (of 15 turns) | NPC speaks in reply (of 10) | Distinct opening first sentences (of 5) |
|---|---|---|---|---|
| claude-haiku-5.5 | current | 2 | 10 | 5 |
| | rules | 1 | 10 | 4 |
| | prompts | 2 | 10 | 3 |
| qwen4-35b-a3b | current | 2 | 10 | 5 |
| | rules | 0 | 10 | 5 |
| | prompts | 0 | 10 | 5 |

Cost: Haiku $0.020 (45 requests, 167 s), Qwen $0.013 (45 requests, 178 s); about 3.7 s per request on average. "Last sentence is commentary" was 0 of 15 in every row, so the heuristic could not separate the setups.

## Reading

- **Rules:** fewer closing questions on both models (2 to 1 on Haiku, 2 to 0 on Qwen) and no regression. Small samples; the direction is the same on both. They ship.
- **Prompts:** no gain on top of the rules. Questions stayed level (Haiku 2, Qwen 0). On Haiku the openings were *less* varied (3 of 5 distinct first sentences against 5), because the opening's first sentence is scenery that the prompts, which are about NPC actions, do not touch. The prompts do not ship: `startingPromptsDefault` is false. The code, the tests and the per-turn text stay behind that switch.
- **Predictability:** the NPC answered every scripted line in all 30 reply turns of every setup. Neither the rules nor the prompts changed that, so NPCs are still predictable in that way. This keeps #835's research gate open (see its dependency: start only if the #834 playtest shows NPCs are still predictable).

## Limits

- The counts are heuristics (a quoted line plus the NPC's name; the narration's last sentence ends in `?`). The raw replies are saved for a reader to check.
- The scripted lines were a confession and a statement. A statement that invites no answer still got one every time on both models.
- 5 runs per cell cannot show small effects.
