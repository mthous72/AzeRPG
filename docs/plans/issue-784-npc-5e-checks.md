# Plan: D&D 5e checks and hit points for NPCs in game master stories (#784)

Written against `main` at `e1574cd`. Part of epic #778; #779 (ADR-018, data model), #780 (prompt), #781 (creation), #782 (play screen) and #783 (relationships) are merged.

## Outcome

A game master story can be played with the D&D 5e play style (`rules`). The model proposes checks for NPCs and the engine rolls them, seeded like a player's check. Hit points, conditions, death saves, rests, items and resources apply to the NPCs that have a sheet or recorded hit points, by name. The game master sees every roll and result as a margin note, and can ask for a check in a direction ("Teo tries to pick the lock"). Player campaigns, in either play style, are unchanged, including their prompts byte for byte.

## Today

### The refusal (three places, one rule)

- `local_campaign_store.dart:293` refuses to create a game master story whose play style is not `narrative` ("A game master story plays the Story (no dice) style.").
- `engine_campaign.dart:75-110` `storyKindProblem` returns the same problem for a stored row (`playStyleKey != PlayStyle.narrative`, line 107). It runs when a row is read, when a bundle is read (`campaign_bundle.dart:795`) and when the store creates a campaign. The doc comment (line 72) says "Checks and hit points for NPCs wait for #784."
- ADR-018 decision 3 says a game master story plays `narrative` and "the rules style needs a player character to roll for".
- `game_master_story_test.dart:96` pins the refusal (`row(kind: 'game_master', style: 'rules')`); `game_master_creation_page.dart:301` always creates `narrative: true`.
- `PlayStyleService.set` (`play_style_service.dart:46`) does not check the story kind, so a player can already switch a game master story to `rules` from the play screen's play style dialog (`conversation_page.dart:715`). The stored row then fails `storyKindProblem` on the next read. Lifting the rule fixes that latent hole.

### Where mechanics assume a player

- `DeviceTurnEngine.prompt` (`device_turn_engine.dart:358-382`): `mechanics` is `''` when `narrative || user == null`. A game master story has `user == null`, so it never gets the mechanics layer even under `rules`.
- `DeviceTurnEngine._mechanics` (`:1112-1160`): returns null when `user == null`; builds the character map as `player`, `npc` (primary) and each other cast member by name.
- `mechanicsInstructions` (`turn_mechanics.dart:171-199`): `required MechanicalCharacter player`; lists "the player character", "the NPC" and "another NPC"; names targets `"player"`, `"npc"` or an NPC's name. `experienceInstruction(player)` is player only.
- `applyMechanicalProposals` (`turn_mechanics.dart:290-440`): `_read`/`_readRest`/`_readInventory` resolve the target by `_target(characters, name)`, so NPCs by name already work. The player-only parts are:
  - `xp_gained` (line 316) reads `current[MechanicalTarget.player]!`. With `experience: false` it is rejected first (`_readExperience`, line 570), so a game master story must pass `false`.
  - The death save rules at lines 358, 375 and `_atZero(player: player)` (line 409, body `:453-505`): only the player falls into a dying state with `death_saves`, takes a failure for damage at 0, and dies of massive damage. NPCs "keep today's rule: unconscious until healed" (#568 decision 1).
- `death_saves.dart`: `rollDeathSave(name, state, seed:, env:)` is already per character. `deathSaveSeed(turnId)` is `checkSeed('$turnId:death-save')`. `DeviceTurnEngine.deathSave` (`:1170`) rolls for the player only and returns one `DeathSaveRoll?`. `DeathSaveRoll.turnOutcome` (`:203`) saves it as outcome kind `death_save` with a `summary`; `TurnRecord` shows `savedDeathSaves`.
- `rests.dart` is per character already (`short_rest`, `long_rest`, `resource_*` go through `_target`).
- `continuity_warnings.dart:128` reads `MechanicalTarget.player` for the fall and death warnings; with no player there is none.
- `DeviceTurnEngine._mechanicsStatus` / `status` (`:1310`) builds the status line for characters below their maximum; it reads the player and the primary NPC.

### Where checks assume a player

- `decideCheck` (`:549`): `_checkStats(context, campaign.userCharacterId)`; with a null ID it returns `CheckStats.none`, so a game master story would roll for an unnamed average character.
- `checkDecisionInstructions` (`check_decision.dart:56`) says "the player's action" and the JSON has no character field. `parseCheckDecision` (`:197`) reads kind, ability, skill, difficulty, reason and advantage only.
- `checkRequest` (`:272`) takes `CheckStats`, so any character's numbers can be used once the actor is known.
- `TurnCheck` (`device_turn_engine.dart:1682`) holds `request` and `result`; the stored result is `RuleCheckResult` (`rules_results`) with no actor. `NarrativeCheckRequest` has no actor field and is part of the backend-parity schema, so it must not gain one.
- The result reaches the player three ways: `TurnEvent.stateOutcome(check.summary)` live (`direct_turn_provider.dart:387`), the saved turn's `rule_check` outcome whose payload is extended by `check.advantage.json` (`device_turn_engine.dart:778-783`, the precedent for device-only extras), and `TurnRecord._checks` (`turn_record.dart:44-70`) when a turn is reloaded. The play screen shows `isCheck` messages as a margin note, speaker "Check" (`message_list.dart:497-503`, #750).
- `checkResultInstruction` (`check_decision.dart:450`) says "for this action".

### What needs no change

- Storage: NPC mechanical state is already keyed by campaign and character (`engineState.mechanicalState(context.id, characterId)`, `mechanical_states` table; `_mechanicalState` at `:1255` overlays the campaign card's `mechanical` with story state via `campaignMechanicalState`). `_mechanicalCharacter` (`:1226`) builds an NPC's identity and sheet summary exactly as for a player.
- NPC sheets: generated, edited and imported with the same code (ADR-012, `campaign_characters_page.dart`, `campaign_character_editing.dart`). An NPC with no sheet has no numbers and rolls as `CheckStats.none`.
- Margin notes (#750) and `MarginNote` widget; the `Direction:` note (#782).
- The game master prompt layer (#780): `gameMasterWording` already rewrites the protected text (including the mechanics layer, which is in `engine`, via `gameMasterWording(protected.engine)`, `context.dart:571`). Its substitutions replace "the player character" with "a character", which is wrong for new text that says "the player character"; new text is written without that phrase.

## Design

### Who a check belongs to (ADR-018 amendment)

ADR-018 gains a section "Checks and hit points for NPCs (#784)" and decision 3 is rewritten: a game master story plays `narrative` or `rules`.

- **Actor:** in a game master story under `rules`, a check belongs to a named NPC of the cast: the primary NPC or any `additional_npc_ids` member (the same set the mechanics listing uses, at most `maxCampaignNpcs`). Any NPC with a sheet or recorded hit points takes part; an NPC with neither rolls as `CheckStats.none` (every score 10, no bonus), which is the existing rule for a character with no sheet.
- **How the model names it:** the check decision reply gains an optional `"character": "<NPC name>"`, matched case-insensitively against the cast names. In a player story the field is not asked for and is ignored. In a game master story it is required: no name, or a name that is not in the cast, means no check is rolled (the turn goes on, narrated without a result; `TurnTrace.checkActorUnknown` records it).
- **Mechanical proposals** already name a character by name. In a game master story the `"npc"` shorthand still means the primary NPC, and every NPC is also addressable by name; the instructions list names only, so the model has one way to say it.
- **The engine rolls:** `checkRequest` with that NPC's `CheckStats`, seed `checkSeed(turnId)` as today (one check per turn, so one seed; a retried turn rolls the same die).
- **No player target:** the character map has no `"player"` key. `xp_gained` is rejected (experience is off; the game master stories have no XP). Nothing may index `MechanicalTarget.player` with `!` when the key is absent.

### Rolls shown to the game master

The actor's name goes into the shown text without touching `NarrativeCheckRequest`/`RuleCheckResult`:

- `describeCheck(result, advantage:, actor:)` gains an optional `actor`: "Teo: Dexterity (Thieves' tools) check: d20 14, ability +2, proficiency +2 = 18 against 15. Success." Player story text is identical (`actor` null).
- The saved `rule_check` outcome payload gains `actor` (a string), next to `advantage_sources`, as device-only data. `TurnRecord._checks` reads it back (`CheckAdvantage.fromJson` is the pattern: a small `checkActorOf(payload)` that ignores anything that is not a non-empty string). An older build ignores the extra key.
- Hit points, conditions and death saves already show as state outcomes and as the status line (`status`, below). Margin note speaker stays "Check" for rolls; the message list is unchanged because the text carries the name.

### Direction asks for a check

"Teo tries to pick the lock" is a direction. The check decision request is built from the direction exactly as from a player's action (`decideCheck(playerInput: ...)`), but with game master instructions:

- `checkDecisionInstructionsGameMaster`: "Decide whether a character's action in the game master's direction needs a dice check before it is narrated... Name the character who makes the check, from this list: ...". The cast names are in the request as a line `Characters: Teo, Mara, ...` (the check request has no character sheets today and stays small).
- Chosen with `checkDecisionMessages(gameMaster: true, cast: [...])`; the default path is the current instructions, unchanged.
- An empty direction (`(Continue the story.)`) asks the decision model too: the model may decide that a continuing scene contains an uncertain action by an NPC. It is the cheap, one-per-turn call the player campaigns already make. A continue turn that gets `{"check": null}` costs one small request.

### Death saves for NPCs

- **Scope:** in a game master story under `rules`, every NPC with recorded hit points that is dying (`isDying`) rolls a save at the start of the turn, before the narration, in cast order (primary first). The opening turn rolls none (as for the player).
- **Seed:** `deathSaveSeed(turnId, {characterId})`: with no `characterId` exactly today's `checkSeed('$turnId:death-save')`; with one, `checkSeed('$turnId:death-save:$characterId')`. Each NPC rolls its own die; a retried turn repeats.
- **API:** `DeviceTurnEngine.deathSaves({context, turnId})` returns `List<DeathSaveRoll>`: the player's single roll for a player campaign (so `deathSave` stays and is the one-element case), one per dying NPC for a game master story. `prompt(deathSaves:)` and `save(deathSaves:)` take the list (the single `deathSave:` parameters stay as a thin wrapper, so the 568 tests and callers keep compiling).
- **Prompt:** one `[death save]` block per roll in the final message, in the existing framing. A dead NPC: "<name> has died. Narrate their death; they take no further action."
- **Outcomes:** each is a `death_save` outcome saved on the turn, with `character` added to the payload (`DeathSaveRoll.json` already has a name field through its summary; the new key is `character_id`), so `savedDeathSaves` is unchanged in shape.
- **Falls and damage at 0:** `applyMechanicalProposals` gains `bool npcsDie`, true for a game master story under `rules`. When true the `player`-only conditions at lines 358, 375 and `_atZero` apply to every target (a `dyingTargets(characters)` helper), so an NPC who falls starts `death_saves`, takes a failure for damage at 0, can die of massive damage, and stabilizes with `condition_added stable`. When false (every player campaign) behaviour is exactly as today, including the primary NPC being "unconscious until healed".
- **Instruction:** `deathSaveInstruction` is generalized by a parameter, not edited: a new `gameMasterDeathSaveInstruction` replaces "The player character at 0 hit points is dying" with "A character at 0 hit points is dying", used only in a game master story. The player text constant is untouched.

### Rests

No engine change. `short_rest` and `long_rest` already target any character by name (`_readRest`). The game master says "the party camps for the night"; the model proposes `long_rest` for each NPC it lists. `restInstruction` and `sheetSummaryInstruction` are reused. One check: with `npcsDie`, a `long_rest` at 0 hit points stays rejected (#569 decision 9).

### The mechanics layer without a player

`mechanicsInstructions` takes `MechanicalCharacter? player`. With `player == null` (game master story):

- It lists "- Teo (an NPC): ..." for every cast member, with the primary NPC first, and says targets are "the name of a character below".
- `experience` is off, never asked for.
- Everything player-specific is left out; the wording is third person: "When this turn's narration hurts, heals or changes the condition of any of them...".
- With a player the text is byte-identical to today, which `mechanics_prompt_test`-style baselines pin.

`DeviceTurnEngine.prompt` computes `mechanics` as: narrative → `''`; game master and `rules` → the new text from all cast members; player story as today.

### Status line and continuity warnings

- `_mechanicsStatus` is extended, for a game master story, to every cast NPC below maximum hit points or with a condition (the same one-line format the player and primary NPC use). Nothing new is shown for a story with all NPCs well.
- `continuityWarnings` takes `{List<MechanicalCharacter> watched}`; for a game master story it applies the same fall and death warnings to each NPC ("Teo is at 0 hit points and dying.", "Teo has died.") from `mechanics.characters`. The player path is unchanged.

### Validation (lift the refusal)

- `storyKindProblem`: delete the final `playStyleKey != narrative` check; keep the type and relationship checks. Play style values are still validated by `campaign_bundle.dart:829`.
- `LocalCampaignStore.createCampaign`: delete the `gameMaster && playStyle != narrative` refusal. `createGameMasterStory` (`:204`) takes the style through (default `narrative`, as the creation page sets today).
- `PlayStyleService.set`: now works for a game master story as is. Both styles are valid.
- Game master creation page: a "Play style" choice (Story (no dice) default, D&D 5e), shown with the same labels and help as the player flow (`PlayStyleDialog`). A relationship story allows both. The "Director mode on" default and everything else is unchanged.
- ADR-018 and `docs/architecture/data-model.md` updated; the old "refusal" test now asserts the opposite.

### Schema and storage

- No new fields: NPC state uses the existing `mechanical_states` rows with `death_save_*` and resources fields. The `rule_check` payload extra key `actor` is device-only data inside a free-form payload.
- **Database schema 14 → 15, no row change**, as #568 and #569 did: an older build that reads a stored game master story with `rules` fails `storyKindProblem`, so it must refuse the database cleanly (`LocalDatabaseNewerException`) instead. `LocalDatabase.schemaVersion` (`local_database_io.dart:65`) and `CampaignPorter.databaseSchema` follow; tests read the constant.
- **Bundle format:** stays 12. A bundle already is format 12 only when it holds a game master story. An older format-12 build that imports a rules game master story refuses it at `storyKindProblem` with a clear message. That is the only affected file shape. The release notes carry the existing `Database upgrade: back up before installing.` line.
- Backup/restore (snapshots) and branching copy rows as they are; nothing changes.

### Error handling

- Check decision reply naming an unknown or missing character in a game master story: no check, turn continues, trace flag. A reply that cannot be read: as today (retry once, then no check).
- An NPC that cannot be read (card or state) rolls no save and is left out of the mechanics (`_orNull`), like the cast today.
- A mechanical proposal naming an unknown character: rejected with "it names no character of the campaign", turn saved.
- A game master story whose cast is empty cannot exist (creation needs at least two NPCs); if a row had none, no check is rolled.
- Dead NPCs: healing rejected, as for the player.
- Narrative game master stories are untouched: no decision call, no mechanics layer, no saves.

## Phases

Each phase ends with `pwsh tools/check.ps1` (format, analyze, tests).

### Phase 1: NPC actors in the mechanics engine

1. `turn_mechanics.dart`: `npcsDie` parameter; `dyingTargets`; `mechanicsInstructions(player: null, ...)` and `gameMasterDeathSaveInstruction`; no `!` on the player key; `xp_gained` rejected when there is no player.
2. `continuity_warnings.dart`: `watched` characters.
3. Tests (`test/npc_mechanics_test.dart`, new): damage, healing, conditions, a fall to 0 starting `death_saves`, damage at 0 adding a failure, massive damage, `stable`, `dead` blocks healing, `xp_gained` rejected, rests and resources by NPC name, all with a map that has no `"player"`. Player-story regression: the existing `death_saves_test` and `rests_test` pass unchanged, and a primary NPC at 0 is still just unconscious with `npcsDie: false`. Prompt text: baseline pin of the player text, new text for `player: null`.
4. `pwsh tools/check.ps1`.

### Phase 2: NPC death saves in the turn flow

1. `death_saves.dart`: `deathSaveSeed(turnId, {characterId})`; `character_id` in the payload.
2. `DeviceTurnEngine.deathSaves`, `prompt(deathSaves:)` and `save(deathSaves:)`; each roll applied to its NPC before the proposals; the `_mechanics` entry no longer returns null for a missing player when the story is a game master story under `rules`.
3. `DirectTurnProvider`: the roll loop yields each summary as a state outcome before anything else, passes the list to `prompt` and `save`.
4. Tests: a dying NPC rolls a seeded save and the same turn ID rolls the same die; two dying NPCs roll different dice; three failures kill with the death instruction in the prompt; a stable NPC rolls none; opening turn rolls none; a narrative game master story rolls none; a player story is unchanged; the saved turn's outcomes carry `character_id`; `TurnRecord` reloads it.
5. `pwsh tools/check.ps1`.

### Phase 3: Checks for NPCs

1. `check_decision.dart`: `character` in `CheckDecision`; `parseCheckDecision(raw, {cast})`; `checkDecisionInstructionsGameMaster`; `checkDecisionMessages(gameMaster:, cast:)`; `describeCheck(actor:)`; `checkResultInstruction(actor:)` ("The engine rolled a check for Teo's action...").
2. `DeviceTurnEngine.decideCheck`: for a game master story, resolve the named NPC against the cast, `_checkStats(context, npc.id)`, build `TurnCheck(actor:)`. `save` puts `actor` in the `rule_check` payload. `TurnRecord._checks` reads it. `TurnTrace.checkActorUnknown`.
3. `DirectTurnProvider`: runs the decision for a game master story under `rules` (`narrativeChecks` is already app-level true; the story's `narrative` flag gates it).
4. Tests: parse tests for the new field (valid, missing, unknown, wrong type); `checkRequest` with the named NPC's stats (a thieves'-tools proficiency adds to the bonus; an NPC with no sheet rolls with scores of 10); the same turn rolls the same die; the shown text names the actor and a player story's text does not change by a character; unknown name rolls nothing; the prompt carries the actor-named result; `TurnRecord` reload shows the actor.
5. Fixture turn (`fixtures/`, as `game_master_play_test.dart` does for turns): a game master turn "Teo tries to pick the lock" with scripted model replies: the decision names Teo, the engine roll is fixed by seed, the narration reply, a `mechanical_change` damage for Mara. Asserts the stateOutcome check text, the rolled-for NPC, the saved turn's outcomes and Mara's new hit points. `fixtures/` gains the model replies as files if the existing tests use files, else inline like `game_master_play_test.dart`.
6. `pwsh tools/check.ps1`.

### Phase 4: Show it, lift the refusal, document

1. `_mechanicsStatus` and `status` for NPCs of a game master story; check display uses the existing margin note (the text names the actor).
2. Validation lift: `storyKindProblem`, `LocalCampaignStore.createCampaign`; the game master creation page's play style choice; `PlayStyleService` doc comment.
3. Schema 15 (`local_database_io.dart`, `local_database_migrations.dart` no-op, `campaign_porter.dart`), the tests that pin 14 read the constant.
4. Prompt tests for the game master rules layer (`game_master_prompt_test.dart`): under `rules` the engine layer lists the cast with names, says "A character at 0 hit points is dying", has no "player character", no `xp_gained`; the checks decision request has the cast and the game master instructions; narrative story prompts are unchanged.
5. Tests: the old refusal tests flip (`game_master_story_test.dart:96`, `local_campaign_store` create tests, bundle read test: a game master bundle with `rules` round-trips); the play style dialog changes a game master story to `rules` and back; creation page widget test for the choice (Android layout, simple-mode text size, accessibility labels as the player flow has); status line test; a database from schema 14 opens and a downgrade is refused by the version.
6. Docs: ADR-018 (decision 3 rewritten, new section), `docs/architecture/data-model.md` (v15, the rule), README D&D bullet, the roadmap line for #784.
7. `pwsh tools/check.ps1`, then audit each acceptance criterion with evidence in the PR.

## Acceptance criteria → evidence

| Criterion | Evidence |
|---|---|
| Checks in a GM story roll for the right NPC, narration follows the result | Phase 3 parse, `decideCheck`, seed and prompt tests; the fixture turn "Teo tries to pick the lock" |
| HP, conditions, death saves update on NPC sheets | Phase 1 NPC mechanics tests; Phase 2 death save turn-flow tests; saved `mechanical_states` row assertions |
| GM sees rolls and results in margin notes | `describeCheck(actor:)` tests; the check message shows as a `MarginNote` with the actor's name (`margin_notes_test.dart`); `TurnRecord` reload test |
| A direction can ask for a check | Check decision instructions test and the fixture turn |
| Rests and death saves apply to NPCs | Phase 1 rest tests with NPC targets; Phase 2 death save tests |
| Validation lifted | Phase 4 `storyKindProblem`, store, bundle and creation page tests |
| Player D&D 5e campaigns unchanged | The existing `death_saves_test`, `rests_test`, `narrative_checks_test` and prompt baselines pass unmodified; a test pins `describeCheck` text and the player mechanics text byte for byte |
| Tests: NPC actor mechanics, GM rules layer prompt, fixture turn | Phases 1, 4 and 3 |

## Decomposition verdict

The issue is **not one coherent deliverable**. It mixes a decision record, three runtime behaviors with separate testable outcomes (mechanics for NPC actors, death saves in the turn flow, checks with a new model contract), UX (the creation page choice and displays), validation and a schema bump. AGENTS skill step 2 says to decompose before coding. The runtime phases are ordered so the refusal stays in place until everything behind it works, so a partial merge never lets a player start a story that cannot be played.

Child issues (each links #784 and #778; #784 is then revised to "lift the refusal and finish", i.e. child D):

1. **A. NPC actors in the mechanics engine.** In: `applyMechanicalProposals(npcsDie)`, a mechanics layer with no player, NPC falls, death saves bookkeeping, stabilize, dead, rests by name, continuity warnings for NPCs. Out: rolling saves per turn, checks, UI, validation. Depends on nothing. Done when `npc_mechanics_test.dart` passes and no player test changes.
2. **B. NPC death saves in the turn flow.** In: `deathSaves`, per-character seeds, prompt and save wiring, saved outcomes. Out: checks, validation lift. Depends on A. Done when a dying NPC's seeded save is shown, prompted and saved in a fixture turn.
3. **C. Checks for NPCs.** In: `character` in the check decision, game master instructions, actor stats, actor in the shown text and saved payload, direction-triggered checks, the fixture turn. Out: death saves, validation lift. Depends on A (for the cast listing). Done when the fixture turn rolls for the named NPC and reload shows the name.
4. **D. Lift the refusal and finish (stays #784).** In: validation change, creation page choice, status lines, schema 15, ADR-018 and docs, GM rules layer prompt tests. Depends on A, B and C being merged. Done when the acceptance table above is all green.

If the owner prefers a single PR, the phases above are the safe order inside it; the lift is last.

## Decisions Made Autonomously

1. **Decompose into four children (A, B, C, D) with D last.** Choice: runtime pieces land first, behind the existing refusal; the lift ships last. Rationale: the AGENTS skill requires decomposition for mixed architecture, runtime and validation; the order keeps `main` safe. Revisit if the owner wants one PR: the phases are already ordered for that.
2. **The actor is a named NPC of the cast; the model names it in the check decision (`"character"`), required in a game master story, ignored in a player story.** Rationale: the mechanical proposals already name NPCs by name, so one convention. Revisit if models misname often: add fuzzy or alias matching using the cast's `aliases`.
3. **An unknown or missing actor rolls no check, rather than guessing.** Rationale: rolling for the wrong character is worse than narrating without a result. Revisit if the trace shows many misses: fall back to the primary NPC.
4. **No new field on `NarrativeCheckRequest`/`RuleCheckResult`.** The actor is shown text plus a device-only `actor` key in the outcome payload, like `advantage_sources`. Rationale: those models are backend-parity schemas. Revisit if exports or the backend need the actor in the result itself.
5. **One check per turn, as today**, not one per NPC. Rationale: one decision call and one seed; the existing instruction and tests assume it. Revisit if a direction naming two characters ("Teo and Mara both try...") should roll twice.
6. **Death saves roll for every dying NPC each turn, in cast order, with a per-character seed;** the player's seed is unchanged. Rationale: no "turn" belongs to an NPC; the game master's direction is the turn. Revisit if many dying NPCs make turns noisy: cap at a few or roll only for NPCs in the scene.
7. **NPCs in a game master story follow the player's death rules (`npcsDie`), but NPCs in player stories keep "unconscious until healed".** Rationale: the issue requires death saves for NPCs only in game master stories and says player campaigns are unchanged. Revisit if player campaigns should get NPC deaths too (a separate issue).
8. **The `"npc"` shorthand still works in a game master story, but the instructions list names only.** Rationale: one way to say it for the model, no break in stored behavior. Revisit if a prompt baseline shows confusion.
9. **No XP in game master stories.** Rationale: no player character to level; `xp_gained` is already rejected when experience is off. Revisit with an NPC levelling feature.
10. **Rests and resources need no engine change;** the model proposes them per NPC by name. Rationale: `_readRest` already targets by name (#569 decision 4: rests come from the model). Revisit if playtests show the model forgets rests.
11. **Empty (continue) directions still make the check decision call.** Rationale: a continuing scene may contain an NPC's uncertain action; the call is one small request. Revisit to skip it when cost matters or the model keeps returning null.
12. **Database schema 14 → 15 with no row change; bundle format stays 12.** Rationale: a stored game master story with `rules` fails an older build's `storyKindProblem`, so that build must refuse the database (the #568/#569 precedent); only a rules game master bundle is affected and an older format-12 build refuses it with a clear message. Revisit if the export should get its own format bump (13) for a clearer "newer file" message. Renumber if another schema change merges first.
13. **The game master creation page offers both play styles, defaulting to Story (no dice).** Rationale: keeps the current default and the epic's wording; the dialog on the play screen already offers a switch. Revisit if D&D 5e should be the default as it is for player stories.
14. **Margin note display reuses the existing check note with the actor's name in the text,** speaker "Check" kept. Rationale: #750's note and `MarginNote` need no change. Revisit if a distinct icon or the actor name in the screen reader label is wanted.
15. **The shared prompt wording is not edited;** game master text is added as separate constants (`gameMasterDeathSaveInstruction`, game master check instructions). Rationale: player prompt baselines stay byte-identical, and `gameMasterWording` would mangle new "player character" phrases. Revisit if the duplication grows: derive both from one template.
16. **Relationship game master stories also allow `rules`.** Rationale: no technical reason to exclude; the relationship pair are the NPCs the checks apply to. Revisit if the relationship prompt and the mechanics layer interact badly in playtests.
17. **Per-NPC state lives in the existing `mechanical_states` rows.** Rationale: already campaign-and-character keyed; no migration. Revisit if NPC state needs fields that should not exist on a player.
