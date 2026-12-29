# ADR-021: Multiclass Character Sheets

## Status

Accepted (2026-12-17). Issue
[#869](https://github.com/mthous72/AzeRPG/issues/869), part of epic
[#866](https://github.com/mthous72/AzeRPG/issues/866). Amends
[ADR-012](ADR-012-srd-character-sheets.md) (points 3 and 5).

## Context

ADR-012 gives a character sheet one class and one level, and lists multiclassing as "not
modelled". A player with a multiclass character has to type every derived number in as an
override.

The rules here are the SRD 5.2.1 (CC-BY-4.0). Every rule below was read from its text, in the
sections named, not taken from another project. The sections are Character Creation ›
Multiclassing, each class's "As a Multiclass Character" entry, Classes › Warlock › Pact Magic and
Rules Glossary › Long Rest.

Choices that are hard to undo once sheets exist on players' devices are made here, before any
code: the stored shape, the hit-dice form, the resource keys, and where prerequisites are checked.

What the code does today, and what the decisions have to keep working:

- `CharacterSheet` has `class`, `subclass` and `level`. `characterSheetOf` returns null for a sheet
  that does not validate, and the card keeps it as data (ADR-012 point 7).
- The derived values are written into the card's `MechanicalState`, so an old build reads a
  sheet character's numbers as ordinary values (ADR-012, Consequences).
- `MechanicalState.hit_dice` is one `NdS` string and `hit_dice_spent` one count. Both are parity
  fields with fixtures in `fixtures/engine`.
- Spell slots are `spell_slots_<n>` in `resources`; what was spent is in `resources_spent`.
- `shortRestResourcesOf(classKey, state)` restores every `spell_slots_<n>` on a short rest when
  the character's one class is a Pact Magic class. With two classes that is wrong: a Warlock 3 /
  Wizard 2 would regain its Wizard slots on a short rest.
- `checkSheet(sheet, rules)` returns the problems a player can act on, apart from the schema.

## Decision

1. **Sheet shape.** A multiclass sheet has `classes`, an ordered list of
   `{class, subclass, level}`. The first entry is the starting class. The total level is the sum
   and is 1 to 20. Each entry has a subclass from its level 3 (the SRD gives every class its
   subclass at level 3) and none below it.
   - A sheet with **one class is stored exactly as today** (`class`, `subclass`, `level`). The list
     form is written only with two or more classes, and then `schema_version` is 2. The reader
     accepts both forms. A sheet that goes back to one class is written in today's form again.
   - The list form does not repeat `class` and `level` at the top for old builds to read. An old
     build that re-derived from a made-up single class and total level would write wrong numbers.
     It sees a sheet that does not validate and keeps it as data. The numbers already in
     `MechanicalState` stay as they were, so a rollback loses nothing.

2. **A level count per class, not an order of levels.** Hit points are the fixed average per
   level, so order does not matter except for the starting class's level 1: the SRD gives a class's
   level 1 hit points "only when your total character level is 1", so only the starting class's
   first level takes the die's maximum. Every other level, of every class, takes die ÷ 2 + 1. Each
   level adds the Constitution modifier, with a minimum of 1 per level, as `hitPointsFor` does.
   Level-up goes to one class at a time and never changes the order of `classes`.

3. **Prerequisites** (Character Creation › Multiclassing). To take a level in a new class, the
   character needs a score of at least 13 in the primary ability of the new class **and of every
   current class**. The SRD lists the primary ability of each class. Fighter is "Strength or
   Dexterity", so one of the two is enough. Monk and Ranger are "Dexterity and Wisdom" and Paladin
   is "Strength and Charisma", so both are needed. Every other class has one ability.
   - The rule is checked when a class is added, in `checkSheet`, as a **problem the player is
     shown**, not as a schema rule. A sheet that broke it (an imported sheet, or a later edit to
     ability improvements) is still read, derived and played. The schema stays loose so an import
     never fails on it.
   - An engine rule, `ignoreMulticlassPrerequisites` (house rules, #670), turns the problem off.
     Default off, like the other engine rules that switch a rule off.

4. **Proficiencies.** Saving throws come from the starting class only. A class taken later gives
   only its "As a Multiclass Character" list, and never its starting equipment. The SRD lists:

   | Class | Gained as a later class |
   |---|---|
   | Barbarian | Martial weapons; Shields |
   | Bard | 1 skill of your choice; 1 Musical Instrument of your choice; Light armor |
   | Cleric | Light and Medium armor; Shields |
   | Druid | Light armor; Shields |
   | Fighter | Martial weapons; Light and Medium armor; Shields |
   | Monk | none |
   | Paladin | Martial weapons; Light and Medium armor; Shields |
   | Ranger | Martial weapons; 1 skill from the Ranger list; Light and Medium armor; Shields |
   | Rogue | 1 skill from the Rogue list; Thieves' Tools; Light armor |
   | Sorcerer | none |
   | Warlock | Light armor |
   | Wizard | none |

   Each class also gives its level 1 features, and then the features of each level gained. The
   skill and tool picks are the player's choices and are kept in `skill_proficiencies` and
   `other_proficiencies`, as for one class.

5. **Spell slots.** (Multiclassing › Spellcasting.)
   - A character with the Spellcasting feature from **one** class uses that class's own table, at
     that class's level, as a single-class character does. This holds for a Paladin or Ranger
     alone.
   - With Spellcasting from **two or more** classes, the caster level is all Bard, Cleric, Druid,
     Sorcerer and Wizard levels plus **half of the Paladin and Ranger levels, rounded up**. The
     slots are the SRD's Multiclass Spellcaster row for that caster level.
   - Warlock's Pact Magic is **a separate pool** and is never added into the caster level.
     Warlock's `levels[].spell_slots` in the asset is the Pact table. The SRD lets either pool
     cast spells from any class the character has prepared; the engine keeps them as two pools.
   - **Resource keys.** The ordinary pool keeps `spell_slots_<n>`. In a list-form sheet the Pact
     pool is `pact_slots_<n>` (there is only ever one `<n>`: all Pact slots are one level). A
     sheet in today's one-class form keeps writing a Warlock's slots as `spell_slots_<n>`, so
     existing campaigns are unchanged. Short rests restore `pact_slots_<n>`, and a long rest
     restores both pools. The short-rest rule reads the key prefix, not the character's class.

6. **Spellcasting per class.** Spells prepared, cantrips known, the spell save DC and the spell
   attack bonus are worked out for each casting class, as for a single-class character of that
   class (the SRD: "each spell you prepare is associated with one of your classes"). Cantrip
   damage and similar scaling use the **total** level. `SheetStats` keeps `spellSaveDc` and
   `spellAttackBonus` for the first casting class in the list, so the fields the state and the old
   builds read keep their meaning, and adds a per-class list that the sheet summary shows when
   there are two or more casting classes.

7. **Hit dice.** (Multiclassing › Hit Points and Hit Point Dice.) Dice of the same size are one
   pool (Fighter 5 / Paladin 5 is ten d10). Different sizes are tracked apart.
   - One size: `hit_dice` is `NdS` and `hit_dice_spent` a count, exactly as today.
   - Two or more sizes: `hit_dice` is the terms joined by `+`, largest die first, one term per
     size (`3d10+2d6`), for display and the total. The per-size maximum and the spent count are
     kept the way spell slots are: `hit_dice_d<size>` in `resources` and in `resources_spent`.
     `hit_dice_spent` stays absent. A long rest regains all spent hit dice (Rules Glossary › Long
     Rest), which the existing reset of `resources_spent` already does.
   - A hit die spent on a short rest heals the roll plus Constitution, **at least 1** (Rules
     Glossary › Short Rest). The player picks the size. When a request does not say, the largest
     size left is used.
   - This changes no `MechanicalState` field. If the child issue finds that `resources_spent`
     rejects a key it did not see in `resources`, the answer is to add the keys to `resources`,
     not to add a field.

8. **Armor class.** The SRD allows one way of working out armor class at a time, and names
   Unarmored Defense and the Sorcerer's Draconic Resilience as examples. The sheet takes the
   highest of the ways its classes give (worn armor, Barbarian Unarmored Defense, Monk Unarmored
   Defense, Draconic Sorcery's armor class) and says which one it used. A shield is not a way of
   working out armor class and is added to any of them that allows it, as today.

9. **Experience and level-up.** XP is by total level (already so: `experienceOf` uses the state's
   level), and the level-up offer (#572, #801) goes one level at a time. The player picks which
   class gets it, defaulting to the class last levelled. It cannot go past a total of 20.

10. **Not modelled** (as ADR-012, now for a multiclass sheet too): third-caster subclasses (the
    SRD 5.2.1 has one subclass per class, and neither Eldritch Knight nor Arcane Trickster is in
    it), 2014 rules, Fighting Styles, Metamagic, Eldritch Invocations, Weapon Mastery,
    Expertise, and the rules that stop Extra Attack stacking. Features are listed by name, so
    nothing needs to stop it stacking. Multiclass NPCs (#784) keep one class.

    Since #1136 a feat can be taken in place of an Ability Score Improvement (Alert, Savage
    Attacker, Skilled, Grappler), and Alert and Savage Attacker also work when a background
    gives them. The other feats are listed by name only.

## Consequences

- A one-class sheet, an old export and an old build are unaffected. A multiclass sheet on an old
  build is kept as data and its numbers are the ones last written to the card.
- The rules data needs three things it does not have (#870): which abilities each class needs and
  whether any one will do, the table in point 4, and the Multiclass Spellcaster table. The data
  already has each class's spellcasting kind (`full`, `half`, `pact`) and level table.
- `MechanicalState` and its fixtures do not change. The new keys are resource keys
  (`pact_slots_<n>`, `hit_dice_d<size>`), which the existing resource rules already handle.
- The golden cases in #871 are worked out from the SRD table, so they check the rules and not
  another engine's reading of them.
- Level-up screens and the builder need a class choice (#873), and the prompt needs every class
  named (#874).

## Follow-up work

- #870 rules data, #871 sheet model and derivation, #872 rests, #873 builder and level-up,
  #874 prompt and summary, #875 compatibility and docs.

## Compatibility, as built (#875)

Tests in `client/test/multiclass_compat_test.dart` hold these to what is written above:

- A one-class sheet from before the epic (`fixtures/multiclass/one_class_sheet.json`) loads and
  saves with identical JSON, uses only the keys it always had, and derives one hit-dice pool. A
  one-class Warlock keeps `spell_slots_<n>`. A sheet taken back to one class is written in the old
  form again.
- A multiclass sheet has no top-level `class` or `level`, so an older build keeps it as data and the
  numbers last written to the card stay.
- A bundle carries the sheet inside the character, so no bundle format was added: a plain campaign
  is still written in the oldest format that holds it, and a multiclass sheet imports unchanged.
- A campaign copy that takes a class keeps the story's hit points, conditions, resources spent and
  experience, and takes the new level, hit dice and slots. One gap was found and fixed: hit dice
  spent when the character had one die size would have come back once a class with another die size
  was added, so `campaignMechanicalState` now moves that count to the old size's
  `hit_dice_d<size>` key.
- An imported card's own `extensions` land under `extensions.extensions`, so a card whose data looks
  like a multiclass sheet is never read as one (ADR-012 point 7).
- Not covered: taking a class **away** inside a campaign that had spent dice of two sizes. The
  per-size counts of the size that is gone are then ignored, so those dice read as unspent.
