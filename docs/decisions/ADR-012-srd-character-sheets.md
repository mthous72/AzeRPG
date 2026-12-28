# ADR-012: Fifth-Edition Character Sheets from SRD 5.2.1

## Status

Accepted (2026-12-10). Issue [#406](https://github.com/mthous72/AzeRPG/issues/406). Amended by
[ADR-021](ADR-021-multiclass-sheets.md) (accepted 2026-12-17, built in epic #866): points 3 and 5 no
longer hold for a sheet with more than one class.

## Context

A rules campaign's character has a `mechanical` state (`MechanicalState`): ability scores, armor
class, hit points, level, proficiency bonus, saving throws, skills and so on. Until now the player
typed those numbers in by hand. Players asked for a real fifth edition character sheet: class and
level, species, background, ability score generation, starting equipment and spells, with the
statistics worked out from the rules.

`MechanicalState` and `Character` are parity models. The frozen fixtures in `fixtures/engine`
describe them field by field, and a new field would change every dumped state in four fixture
files. `MechanicalChangeType` is also the list of changes the model may propose in a turn.

The rules content must be redistributable offline, with its license. The research note
[srd-data-sources.md](../architecture/srd-data-sources.md) compares the sources.

## Decision

1. **Dataset.** SRD 5.2.1 (the 2024 rules) only. `tools/srd/convert_srd.py` converts the Open5e API's
   `srd-2024` document, which is listed as CC-BY-4.0, and cross-checks the numbers and spell lists
   against the 5e-bits 2024 data. The generated asset, `client/assets/srd/srd-5.2.1.json`, is
   committed, so builds and tests never use the network. The attribution is in
   `client/assets/srd/LICENSE.txt`, shown under **Tools › Credits and licenses**, and in
   [CREDITS.md](../../CREDITS.md#game-rules-content).
2. **Trimmed content.** Names and numbers only: classes with their 20 levels, subclasses, species,
   backgrounds, feats, equipment, and spell names, levels, schools and class lists. No spell,
   feature, trait or item text. Monsters and magic items are left out
   (amended: `client/assets/srd/monsters.json` has creatures' names, sizes, types, challenge ratings,
   armor classes, hit points, saving throws, passive Perception, one attack and terrains for random encounters and
   fights, and `client/assets/srd/spell_damage.json` has the damage of 50 spells, with no text). A
   test holds the asset to 400 KiB and checks that no spell record carries text.
3. **Data model.** The sheet (the player's choices and overrides) is a device-only engine model,
   `CharacterSheet` in `client/lib/engine/src/character_sheet.dart`, stored at the card's
   `extensions.character_sheet`, as `extensions.story` already is. The values derived from it are
   written into the existing `MechanicalState` fields. No parity model, fixture, `engineSchemas`
   entry or database schema version changes.
4. **Overrides.** A player may override armor class, maximum hit points, speed, each saving throw,
   each skill, spell save DC and spell attack bonus. Overrides are kept in the sheet's `overrides`
   and recorded in its `override_history` (stat, derived value, new value or null when removed,
   source `player`, reason, time), not in `MechanicalState.audit_history`: adding an `override`
   change type would also let the model propose overrides.
5. **What is modelled.** One class per character, or from ADR-021 two or more (up to a total level of
   20, with hit dice by size, a pooled set of spell slots, a separate Pact Magic pool and a spell save
   DC and attack bonus for each casting class); a sheet with one class is stored as it always was.
   Ability scores: standard array, point buy (27
   points), 4d6 drop lowest (the dice are kept in the sheet), or typed in; background bonuses (+2/+1
   or +1/+1/+1 to its three abilities) and Ability Score Improvement points, capped at 20. Hit points
   by the fixed average per level, with Dwarven Toughness and Draconic Resilience. Armor class from
   worn armor and shield, or Barbarian, Monk or Draconic Sorcery Unarmored Defense. Proficiency bonus,
   saves, skills, spell slots, spell save DC and attack bonus. Human Skillful and Elf Keen Senses add
   a skill. Not modelled: third-caster subclasses, feat choices beyond the background's origin feat by name,
   Epic Boons, Fighting Styles, Metamagic, Eldritch Invocations, Weapon Mastery, Expertise, speed
   bonuses, species lineages (kept as text), weapon attacks, encumbrance, spell text, slot spending,
   and always-prepared subclass spells. The player overrides any value these change.
6. **Engine use.** In a rules campaign a narrative check adds the proficiency bonus to a skill or
   saving throw the player character's sheet marks proficient, and the prompt's mechanics line
   starts with an identity such as `level 3 elf wizard (Evoker)`. Spell slots are written to
   `mechanical.resources` as `spell_slots_<n>` but are neither shown to the model nor spent. This
   stays within ADR-004's narrative checks: no new proposal types, advantage or conditions.
7. **Compatibility.** A card without a sheet is edited and saved exactly as before. A narrative
   editor never shows, changes or checks a sheet. A sheet that does not validate is kept on the card
   as data and ignored. An imported card's own `extensions` land under `extensions.extensions`, so
   they are not read as a sheet.
8. **Branding.** The interface and docs say "fifth edition" and "SRD 5.2.1" only. The only mention of
   Wizards of the Coast is the required attribution statement.

## Consequences

- Rules-campaign character setup has **Build sheet from card** (one press, no model, #1350) and **Choose it
  myself**, which opens a builder page (choices
  on the left, the derived sheet with overrides on the right). The editor shows level, proficiency
  bonus, hit dice and ability scores read-only while a sheet is present; armor class, maximum hit
  points and speed may be changed there, which records an override.
- Old builds read a sheet character's numbers as ordinary values and ignore the sheet, so a rollback
  loses nothing.
- A campaign keeps its own copy of a character's mechanical state from its first change on. Building
  or changing a sheet for a character already hurt in a campaign does not reset that campaign's
  state. Amended by [ADR-016](ADR-016-campaign-character-copies.md) (#515): a sheet change made in a campaign now reaches its next turn. The
  campaign's state keeps only the story-tracked values (current hit points, conditions, audit
  history, inventory and resources) from its row; every other value comes from the campaign's
  card.
- The data is regenerated with the script when Open5e changes; a difference from 5e-bits stops the
  script until it is checked against the SRD 5.2.1 PDF and listed in `ALLOWED_DIFFERENCES`.
- Slot spending, combat, feat selection or multiclassing would need a device-only state for them, or
  a deliberate `MechanicalState` change with its fixtures.

## Note (2026-12-24)

Parts of points 5 and 6 are out of date:

- Spell slots, hit dice and class resources are shown to the model and spent, and characters take rests (#569).
- Conditions and armor give advantage or disadvantage (#571).
- NPCs in game master stories roll checks and have hit points, conditions and death saves (#784).
- In D&D 5e campaigns the engine rolls attacks, damage and healing in fights (#1081).

## Amendment: the rules text to decide from (2026-12-26)

A question of a D&D 5e rule or mechanic is decided from the SRD 5.2.1 text in
[mthous72/dnd-5e-srd-markdown](https://github.com/mthous72/dnd-5e-srd-markdown), read before the
decision is made (owner, 2026-12-26). The issue, plan or pull request names the file and section it
used, and says so when the SRD has no rule and the value is AzeRPG's own.

Point 1 is unchanged: the bundled data comes from Open5e `srd-2024`, and nothing from the reference
is bundled. Which file answers which question is in
[srd-data-sources.md](../architecture/srd-data-sources.md#rules-reference-for-decisions).
