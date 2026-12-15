# Plan: death saves and recovery from 0 HP (#568)

Written against `main` at `276929d`.

## Outcome

In a D&D 5e campaign (play style `rules`), a player character at 0 hit points is dying. At the start of each of the player's turns, the engine rolls a death save, seeded by the turn like a check. It shows the result to the player before the narration, and tells the model that the result is final. Three successes make the character stable. Three failures kill them, and the model is told to narrate the death. Healing wakes the character and clears the saves; so does stabilizing, which the model proposes when someone treats them. The Characters view shows the saves. Story (no dice) campaigns are unchanged.

## Today

- `turn_mechanics.dart` (#567): damage that takes a character to 0 hit points adds `unconscious` (engine source); healing from 0 removes it. Damage at 0 changes nothing. The prompt says "A character at 0 hit points is unconscious until healed."
- `continuity_warnings.dart` warns once on the fall.
- Narrative checks are decided and rolled before the narration (`DeviceTurnEngine.decideCheck`, seeded by `checkSeed(turnId)`). The direct provider yields the check's summary as a state outcome, passes the result to `prompt`, and passes the check to `save`, which records it as a rules result and an outcome.
- `MechanicalState` has no field for death saves. The Characters view builds its sections in `play_sheet.dart`.

## Rules (5e SRD)

- **Roll:** d20 with no modifiers. 10 or higher is a success; under 10 is a failure. A 1 counts as two failures. A 20 restores 1 hit point: the character wakes and the saves clear.
- **Three successes:** stable. Still unconscious at 0 hit points, but no more saves.
- **Three failures:** dead.
- **Damage while dying:** one failure (the engine can't tell a critical hit). Damage to a stable character makes them dying again, with one failure.
- **Massive damage:** damage left over after reaching 0 that is at least the character's maximum hit points kills them outright.
- **Healing:** any healing wakes the character and clears the saves, `stable` and `unconscious` (as #567 does today).
- **Stabilizing:** a Medicine check (DC 10), a healer's kit or *spare the dying*, by someone else. The model proposes `condition_added` `stable`.

## Design

### State

- **New field:** `MechanicalState.death_saves`, nullable: `{successes: 0-3, failures: 0-3}`. Present only while the character is dying.
- **Stable and dead:** the conditions `stable` and `dead`, added by the engine (source `engine`) and recorded in the audit history like `unconscious`. They show wherever conditions show today.
- **Database:** schema 10 → 11 with no row change, so older builds refuse a database whose mechanical states they can't read. `CampaignPorter.databaseSchema` becomes 11.

### Engine (`client/lib/engine/src/death_saves.dart`, new)

- `DeathSaveRoll rollDeathSave(MechanicalState state, {required int seed})`:
  - rolls `PyRandom(seed)` d20;
  - returns the die, the outcome (success / failure / two failures / revived), and the state after it (counts, `stable` / `dead` / `unconscious` changes, 1 hit point on a 20).
- `bool isDying(MechanicalState)`: 0 hit points, unconscious, not `stable` or `dead`.
- `deathSaveSeed(turnId)`: `checkSeed('$turnId:death-save')`, so a retried turn rolls the same die and a regenerated turn (new ID) rolls again, as checks do.
- `DeathSaveRoll.summary`: for example "Death save: 7, a failure (1 success, 2 failures)." or "Death save: 20! Ari regains 1 hit point."
- `DeathSaveRoll.instruction`: the line the prompt ends with.

### Turn mechanics (`turn_mechanics.dart`)

- **A fall:** when a player-character proposal takes them to 0, `_atZero` also starts `death_saves {0, 0}`. NPCs keep today's rule (unconscious until healed).
- **Damage at 0** to a dying player character adds a failure, and may kill them. On a stable one it removes `stable` and starts the saves with one failure. Each case gets its own outcome sentence.
- **Massive damage** to the player character adds `dead`.
- **Healing** clears `death_saves` and `stable` along with `unconscious`.
- **`condition_added stable`:** accepted only for a dying character; it clears the saves.
- **A dead character:** `condition_added stable` is ignored, and healing or removing `dead` is rejected ("the character is dead"). Undo is the way back.
- **Prompt text:**
  - The summary line adds `dying (death saves: 1 success, 2 failures)`; stable and dead show as conditions.
  - A new instruction line: "A character at 0 hit points is dying: the engine rolls their death saves. When someone stabilizes a dying character (a DC 10 Medicine check, a healer's kit, spare the dying), propose condition_added "stable". A dead character stays dead."

### Turn flow

- **`DeviceTurnEngine.deathSave({campaign, turnId})`** returns a `DeathSaveRoll?`. It returns null unless all of these hold:
  - the campaign plays by `rules`;
  - this isn't the opening turn;
  - the player character is dying.
- **Direct provider:** calls it before the check decision. It yields the roll's summary as a state outcome, shown before anything else, and passes it to `prompt` and `save`. It rolls whether or not narrative checks are on.
- **`prompt(deathSave:)`:** adds the roll's instruction after the check result, using the same "the result is final" framing. On death: "<name> has died. Narrate their death; they take no further action." The mechanics line is built from the state after the roll.
- **`save(deathSave:)`:** applies the roll's state to the player first. The turn's mechanical proposals then apply on top of it, and the player's row is saved if either changed it. The roll is recorded as an outcome on the turn (kind `death_save`), so the saved turn shows it.

### Continuity warnings

- The fall warning names the state: "is at 0 hit points and dying", replacing "unconscious until healed".
- A turn where the player character dies warns once: "<name> has died."

### Characters view (`play_sheet.dart`)

Vitals add "Death saves: 1 success, 2 failures" while dying. `stable` and `dead` show under Conditions. Nothing shows in Story campaigns or simple mode beyond what is shown today.

### Not changed

- Story (no dice) campaigns: no saves, no prompt lines (mechanics are already skipped).
- The offline provider has no mechanics proposals, so it rolls no saves.
- NPCs at 0 hit points.

## Steps

1. **Engine model:** `death_saves` on `MechanicalState`, plus a schema test.
2. **`death_saves.dart`:** roll, outcomes, summaries and instruction, seeded. Unit tests for 1, 9, 10, 20, three successes, three failures, and the same seed rolling the same die.
3. **`turn_mechanics.dart`:** the fall starts saves for the player; damage at 0, massive damage, healing, `stable`, and the dead. Tests for each.
4. **`DeviceTurnEngine.deathSave`, and `prompt` / `save` parameters.** Tests:
   - the prompt carries the instruction;
   - `save` applies the roll before the proposals and records the outcome;
   - a Story campaign never rolls.
5. **Direct provider:** the roll runs before the check and its outcome is shown first. A test with fake model replies plays a dying character through two failed saves and a third that kills; the model is told.
6. **Continuity warnings and play sheet,** with tests.
7. **Schema bump to 11:** `LocalDatabase.schemaVersion`, `CampaignPorter.databaseSchema`; the version expectations in existing tests read the constant.
8. **Docs:** `docs/architecture/data-model.md` (the `mechanical_states` row and v11), `docs/architecture/rules-engine` or the closest rules doc, README feature list.
9. **`pwsh tools/check.ps1`.**

## Acceptance criteria → evidence

| Criterion | Evidence |
|---|---|
| Death saves roll and are shown | Engine roll tests; direct provider test (state outcome before narration, outcome on the saved turn); play sheet test |
| 3 successes stabilize, 3 failures are told to the model as death | Roll tests for both; prompt test for the death instruction; turn mechanics test that `dead` blocks healing |
| Healing or a Medicine check stabilizes | Turn mechanics tests: healing clears saves; `condition_added stable` from the model |
| Narrative campaigns are unchanged | Device engine test: a Story campaign at 0 HP rolls nothing and its prompt has no death save line |

## Decisions made autonomously

1. **Only the player character rolls.** Turns are the player's, and NPCs at 0 hit points stay "unconscious until healed". *Revisit* if NPC deaths should follow the rules too.
2. **Counts live in a new `MechanicalState.death_saves` field; stable and dead are conditions.** The alternatives were packing counts into `resources`, which #569 will use for class resources, or into the row beside `state`. *Revisit* if a field on the shared model is unwelcome.
3. **Database schema 11; the bundle format stays.** An older app reading a file with a dying character fails validation and refuses the file; that's the only file affected. *Revisit* if the export should get its own format bump and "newer file" message.
4. **The model stabilizes by proposing `condition_added stable`.** The player's own Medicine check can't help, since the player is the one unconscious; an ally treats them in the story. *Revisit* if the player should get a check of their own.
5. **Damage at 0 is always one failure.** The engine has no critical-hit information. *Revisit* if mechanical proposals gain a critical flag.
6. **Massive damage kills (5e rule).** *Revisit* if it proves too harsh in playtests.
7. **The dead stay dead.** Healing is rejected and only Undo brings the character back; revival magic is out of scope. *Revisit* with a resurrection rule.
8. **No engine-rules toggle (#670) for death saves.** *Revisit* if players ask to turn them off.
