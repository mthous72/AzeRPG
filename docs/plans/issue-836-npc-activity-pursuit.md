# Issue #836: `current_activity` and `pursuit` in NPC state

## Scope

Two optional short lines on the primary NPC's state: what they are doing now (`current_activity`) and what they are pursuing in this scene (`pursuit`). The model sets them through `npc_state` updates. The turn prompt gives them back with a rule to carry on. The NPC state screen shows them. Old campaigns load with both empty.

## Design

- **Model** (`models_characters.dart`): `NpcState` and `NpcStateUpdates` get `current_activity` and `pursuit`, each a string of at most 200 characters (`maxNpcActivityLength`), `_nullable` and in `omittedWhenNull`. This is the pattern of the death-save and XP fields (#568, #801): a state without them is byte-for-byte what it was, so the parity fixtures (`fixtures/engine`) and the upgrade fixtures are untouched. No `schemaVersion` step: the fields are optional and absent in old rows.
- **Apply** (`npc_state.dart`): like the other fields, an update replaces the old value. An empty string clears it (the key goes). A line over the cap, or a null, rejects the whole proposal, as every NPC update does.
- **Prompt**:
  - `_characterLayer` adds `NPC current activity: …` and `NPC current pursuit: …` only when set, so an unset state reads as before.
  - `npc_activity.dart` holds `npcActivityContract`, a separate part of the engine's fixed instructions, passed with `npcActivity: true` by the device engine only. It is separate because the backend's `structuredOutputContract` is parity-tested text. It says what the two lines are, that each replaces the old one, that an empty string clears it, and the rule: carry on with the activity unless something truly interrupts it, and return to an interrupted pursuit without being prompted.
- **Screen** (`NpcStateView`, `npc_state_page.dart`): "Doing now" and "Pursuing" sections before the goals; the view is empty only when these are unset too.
- **Other NPCs**: not in this issue (see decisions).

## Acceptance criteria

| Criterion | Evidence |
|---|---|
| Updates validated and applied, with tests | `test/npc_activity_test.dart`: set, replace, clear, cap, null, other fields beside them |
| Both in the turn prompt and the NPC state screen | `npc_activity_test.dart` (character layer, contract, view); `npc_state_page.dart` sections |
| Old campaigns and bundles load with the fields empty | `upgrade_fixtures_test.dart` green and unchanged; round-trip of a state without them is byte-identical; `schema_parity_test.dart` and the engine parity tests unchanged apart from the device-only list |
| Short playtest note: an NPC resuming an interrupted activity or pursuit | `thoughts/shared/playtests/2026-12-17-npc-activity-*.md` |
| Plan records the decision on the secondary cast | below |

## Decisions made autonomously

- **Public, not director-only.** `NpcStateView` is defined as the parts of the state the prompt calls public; the activity is observable in the scene and a hidden motive belongs in `private_notes`, which exists for that. Both are listed in the character layer and on the screen.
- **No schema version step.** Optional fields, absent in old rows, omitted when null, as with the death-save fields. The two models' fields are added to `_deviceOnly` in `schema_parity_test.dart`, not to the frozen fixtures.
- **Empty string clears.** The update rule rejects nulls, so "finished" needs another way to say so.
- **Secondary cast: a separate issue.** Only the primary NPC has state today, and the cast members have no state row. Giving them the same two fields means a new stored shape and a prompt section per cast member. Filed as a follow-up (see the PR) and added to the queue.
- **The contract text is a separate constant** so the parity-tested output contract is not edited. It costs about 175 tokens of fixed prompt (long-campaign baseline 6,324 to 6,499, regenerated).
- **200 characters per line**: short like a goal, and bounds the campaign row (#564, #577).
