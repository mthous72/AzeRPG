# Plan: spend spell slots, hit dice and class resources, and take rests (#569)

Written against `main` at `58b1ff8`.

## Outcome

In a D&D 5e campaign, when the narration has a character cast a levelled spell or use a class resource, the model proposes spending it and the engine takes it off. A short rest lets a character spend hit dice to heal; the engine rolls them. A long rest restores hit points, hit dice, spell slots and resources. What remains shows in the prompt and on the Characters view. Story (no dice) campaigns are unchanged.

## Today

- **Maximums live on the card.** `sheetMechanical` writes a card's spell slots into `mechanical.resources` as `spell_slots_1`…`spell_slots_9`. Those numbers are the maximums. `hit_dice` is text such as `3d8`. Other resource keys are whatever the card editor holds; there is no class-resource data with recharge rules.
- **The story copy goes stale.** `campaignMechanicalState` (#515) lays the story row's `resources` over the card's. No turn changes `resources`, so the story row holds a copy of the card's from when it was first written, and a sheet change (a level-up with more slots) never reaches play.
- **Only four change types.** `mechanical_change` accepts damage, healing, condition_added and condition_removed. `MechanicalChangeRecord.change_type` is that enum, frozen by the backend schema parity test.
- **Where remaining resources show.**
  - The prompt's Sheet line (`sheet_summary.dart`) says "spell slots left 4 of level 1, …" from `state.resources`.
  - The Characters view lists slots under Spellcasting from the sheet's maximums, and other resources under Resources.
  - A character without a sheet shows no resources in the prompt.

## Rules (SRD 5.2.1)

- **Casting a spell:** a levelled spell expends a slot of its level or higher. A cantrip expends none.
- **Short rest:** spend any number of available Hit Point Dice. Each roll gives the die plus the Constitution modifier in hit points, at least 1 each. Warlock Pact Magic slots return.
- **Long rest:** regain all lost hit points and all spent Hit Point Dice; spell slots and other resources return. It can't be started at 0 hit points.

## Design

### State: spent, not remaining

The card keeps the maximums, and the story keeps only what has been spent. That way a sheet change still reaches play, and a rest is simply "nothing spent".

- **New fields** on `MechanicalState`, device-only and left out while unset (`omittedWhenNull`, as #568 did for death saves):
  - `resources_spent`: a map of key → whole number ≥ 0
  - `hit_dice_spent`: a whole number ≥ 0
- **Story-tracked:** both are added to `storyTrackedMechanicalKeys`. `resources` is **removed** from it, so the card is the source of maximums again. The story never changed `resources`, so nothing it did is lost.
- **Getters:** `remainingResources` (each maximum minus what was spent, never below 0), `hitDiceTotal` and `hitDieSize` (parsed from `NdM`; null when the text isn't in that form), and `hitDiceRemaining`.
- **Parity:** `schema_parity_test` `_deviceOnly` gains the two fields.
- **Storage:** the database schema goes from 11 to 12 (a no-op migration, as v11 was), and the bundle's `database_schema` from 11 to 12. Older builds refuse the new state, so they must refuse the export too.

### Proposals

These are new `change` values inside `mechanical_change`, so no new proposal type:

| change | fields | engine |
|---|---|---|
| `resource_spent` | `resource`, `amount` (1–20) | Takes `amount` off the resource; rejected when the character lacks the resource or has too little left. For a spell slot the model names `spell_slots_N` |
| `resource_restored` | `resource`, `amount` | Gives back up to what was spent, for features such as Arcane Recovery or a class resource regained on a short rest |
| `short_rest` | `amount`: the hit dice to spend (0 or more) | Spends up to the hit dice remaining and rolls each seeded, die + Con modifier, at least 1. Heals that much, up to the maximum. Restores the slots of a Pact Magic caster |
| `long_rest` | — | Hit points to maximum; clears `hit_dice_spent` and `resources_spent`. Rejected at 0 hit points or dead |

- **Rolls:** seeded by `checkSeed('<turnId>:hit-dice:<n>')`, where n is the proposal's index, so a retried turn rolls the same.
- **Constitution modifier:** comes from the state's ability scores, 0 when none.
- **Audit history:** healing from a rest is recorded as an ordinary `healing` change (reason "short rest" or "long rest"). Spending and restoring a resource or hit die is **not** added to the audit history: `change_type` is frozen, and an unknown value there would make an older build unable to read the whole state. Each change is still saved on the turn as an outcome and is undone with it.
- **Outcomes, as the player is shown them:**
  - "Ari spends a level 1 spell slot (3 of 4 left)."
  - "Ari takes a short rest and spends 2 hit dice: 7 hit points (12/15)."
  - "Ari takes a long rest: hit points, hit dice, spell slots and resources restored."
- **Pact Magic:** `MechanicalCharacter` gains `shortRestResources`, the keys a short rest restores. `DeviceTurnEngine` sets it to every `spell_slots_*` key when the sheet's class casts with `pact`.

### Prompt

- **Instructions:** `mechanicsInstructions` explains the new changes in one added paragraph. It is added only when a listed character has a resource or hit dice, so the prompt baselines without either stay as they are.
- **Sheet line:** "spell slots left" uses the remaining counts. With nothing spent the text is unchanged.
- **Characters without a sheet:** their line adds "; resources: Ki 3 of 5" when they have resources, and "; hit dice 2 of 3" once any are spent.

### Characters view (`play_sheet.dart`)

- **Spellcasting:** the slots show what remains of each maximum, such as "Slots: level 1 3 of 4". When nothing is spent the text stays as it is.
- **Resources:** each resource shows "Ki: 3 of 5".
- **Vitals:** hit dice show "Hit dice: 2 of 3 (d8)" once any are spent.

### Not changed

- Story campaigns, where the turn already skips mechanics.
- No rest button: a rest is something the player says, and the model proposes it (see Decisions).
- Exhaustion and the other long-rest side effects.

## Steps

1. Schema: add the two fields with `omittedWhenNull`, the getters and the parity list. Update `storyTrackedMechanicalKeys` and `campaignMechanicalState`.
2. Engine (`client/lib/engine/src/rests.dart`, new): spend, restore, short rest (seeded hit dice) and long rest, plus their summaries.
3. `turn_mechanics.dart`:
   - `_read` accepts the new changes, with their own allowed keys and ranges.
   - The apply loop routes them to `rests.dart`.
   - The prompt adds the paragraph, and the resource text for characters without a sheet.
4. `sheet_summary.dart` and `play_sheet.dart`: show remaining counts.
5. `DeviceTurnEngine`: set `shortRestResources` from the sheet's class.
6. Bump the database schema to 12 (local DB and porter) and update the tests that pin 11.
7. Tests (`test/rests_test.dart`, new):
   - Each change type and each rejection.
   - Seeded hit dice, the minimum of 1, healing capped at the maximum.
   - Pact slots on a short rest.
   - A long rest at 0 hit points rejected.
   - A level-up's new slots reaching play after a spend.
   - The prompt and the Characters view.
   - A direct turn that casts, then rests.
   - Older-shape states and exports unchanged while nothing is spent.
8. Docs: README D&D bullet, `docs/architecture/data-model.md` (v12 and the new fields).
9. `pwsh tools/check.ps1`.

## Acceptance criteria → evidence

| Criterion | Evidence |
|---|---|
| Casting a levelled spell spends a slot | `resource_spent spell_slots_N`; rests_test and the direct-turn test |
| A long rest restores slots and HP | `long_rest`; rests_test |
| Spend and restore a resource | `resource_spent` and `resource_restored` tests |
| Short and long rests per SRD 5.2.1 | hit dice rolls, Pact slots, long rest at 0 rejected |
| Remaining resources on the Characters view and in the prompt | play_sheet and prompt tests |

## Decisions made autonomously

1. **Track what was spent, not what remains.** The card's maximums stay authoritative, so a level-up's new slots reach play, and a long rest is "clear spent". *Revisit if* a resource needs a current value above its maximum (temporary extras); that would need a separate bonus field.
2. **`resources` is no longer story-tracked.** The story never changed it, so the stored copy is stale data that hides sheet edits. *Revisit if* any build wrote real story values to it (none does).
3. **No new audit-history change types.** The record's `change_type` is the backend's frozen enum, and an unknown value would make the whole state unreadable in an older build. Rest healing is recorded as `healing`; spending is kept on the turn's outcomes. *Revisit* when the audit schema is next versioned on purpose.
4. **Rests come from the model, with no button.** "We camp for the night" is an action the player types, and the model narrates the rest and proposes it. *Revisit if* playtests show the model forgets to propose rests, by adding a Rest action to the play screen.
5. **The model says how many hit dice to spend** in `short_rest.amount`, and the engine caps it at what remains and rolls them. Players who want a number can say it in their action. *Revisit* with a rest button (decision 4).
6. **Hit dice heal at least 1 each** (die + Con modifier). Con 0 is used when no scores are recorded.
7. **Class resources have no recharge data**, so a long rest restores all of them, and a short rest restores only Pact Magic slots. The model restores a short-rest class resource with `resource_restored`. *Revisit* when class features gain uses and recharge data.
8. **Spending a resource the character does not have, or too much of one, is rejected** like any bad proposal: the turn is still saved, and the existing Sheet-line instruction already asks the model to warn.
9. **A long rest at 0 hit points, or while dead, is rejected.** That's SRD 5.2.1 for 0 hit points. A short rest at 0 is allowed but spends no hit dice; recovery from 0 stays with death saves and healing (#568).
10. **Exhaustion and other long-rest side effects are out of scope.**
11. **Database schema 12.** If #563 (branch a campaign, in another worktree) bumps it first, this renumbers at merge.

## Found while implementing

- **A #568 bug, fixed here.** `death_save_successes` and `death_save_failures` were never in `storyTrackedMechanicalKeys`. So for a character whose campaign card has its own `mechanical` block, which is any character with a stat sheet, `campaignMechanicalState` dropped the counts and the character never rolled death saves. #568's tests used characters without one. Both keys are now story-tracked, with a regression test (`rests_test.dart`, "death saves are the story's, with a card").
- **Pact Magic is keyed on the class `warlock`.** The turn engine has no SRD class data loaded, and in SRD 5.2.1 Warlock is the only class with Pact Magic (`pactMagicClasses` in `rests.dart`).
- **Two tests pinned the old merge.** `hit_points_test` and `sheet_summary_test` had the story's `resources` override the card's. They now spend through `resources_spent`.
