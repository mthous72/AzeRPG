# Issue #834: NPC response rules and random starting prompts

## Scope

1. NPC behaviour rules in `narrationStyleContract` and `gameMasterNarrationContract`.
2. Two starting points dealt per turn from our own list, in the turn-specific protected text.
3. An A/B playtest (current rules, new rules, new rules with prompts) on `anthropic/claude-haiku-5.5` and one free model.
4. Ship the prompts only if the playtest shows a benefit.

The Living World RP Controller has no license: ideas only. Every rule and every prompt is our own wording.

## Design

- `narration_style.dart`: `npcBehaviourRules(userName)` is appended to `narrationStyleContract` (parameter `npcRules`, default true). Five rules: no obligation to answer; keep doing what they were doing; no explaining or scoring commentary; no stock bodily tags; no naming a character before the player character has learned the name. The game master contract gets the four that apply (the name rule is about what the player character has learned, so it does not apply).
- `starting_prompts.dart`: 36 short prompts, `dealStartingPrompts(turnId)` deals `startingPromptCount` (2) distinct ones with `PyRandom` seeded from `checkSeed('<turn id>:starting-prompts')`. The text is framed as optional, never an order, and says to never mention them.
- `context.dart`: `loadCampaignContext(startingPrompts:, npcRules:)`. The text goes last in `ProtectedInstructions.turn`, so `fixedText` (the cached prefix, #532) is unchanged.
- `DeviceTurnEngine` / `DirectTurnProvider`: `npcRules` and `dealPrompts` (default `startingPromptsDefault`), `prompt(turnId:)`.

## Acceptance criteria

| Criterion | Evidence |
|---|---|
| Rules in `narrationStyleContract` and the game master contract, tests updated | `engine_test.dart` (rules on and off), `game_master_prompt_test.dart` unchanged and green |
| Two prompts dealt each turn, fixed prefix the same turn to turn | `engine_test.dart` "starting prompts go in the turn text and leave the fixed prefix alone", `starting_prompts_test.dart` |
| Prompts visible in the Last prompt view | The Last prompt view prints the exact messages sent; the dealt text is in the system message under `[this turn]` |
| Playtest note comparing the three setups | `thoughts/shared/playtests/<date>-npc-agency-*.md` |
| Prompts ship only if the playtest shows a benefit | `startingPromptsDefault` set from the result; the note says why |

## Decisions made autonomously

- **Regenerate deals new prompts.** Regenerate plays the action as a new turn with a new ID (`ConversationController.regenerate`), and the seed uses the turn ID, so it does. A retry of the same turn (same ID) deals the same prompts, which keeps a replay reproducible.
- **"Recorded with the turn" means the Last prompt view, not the turn row.** The turn row and snapshots are unchanged: no schema change, no upgrade step. Because the seed is the turn ID, the prompts are also recomputable from it. Director mode shows the Last prompt view already.
- **Rules apply to the whole narration contract, so the fixed prefix grows by about 157 tokens** (long-campaign baseline 6,167 to 6,324). Recorded in the PR; the baseline is regenerated.
- **The playtest is a heuristic count** (NPC speaks, ends on a question, stock commentary, distinct openings); the raw text is saved so a reader can check it.
- **Switch, not deletion.** If the prompts do not help, `startingPromptsDefault` is set to false and the code stays behind that switch, as the issue allows ("removed or left switched off").
