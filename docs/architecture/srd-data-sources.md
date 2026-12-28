# SRD 5.2.1 Data Sources for Character Sheets

Research note for [#406](https://github.com/mthous72/AzeRPG/issues/406): where AzeRPG's fifth edition
character sheet data comes from, and why. The decision is recorded in
[ADR-012](../decisions/ADR-012-srd-character-sheets.md); the attribution and what is bundled are in
[CREDITS.md](../../CREDITS.md#game-rules-content).

## Rules reference for decisions

For any question of a D&D 5e rule or mechanic, read the rule in
[mthous72/dnd-5e-srd-markdown](https://github.com/mthous72/dnd-5e-srd-markdown) before deciding
(owner, 2026-12-26). It is the SRD 5.2.1 text in Markdown, CC-BY-4.0, a fork of
`downfallx/dnd-5e-srd-markdown`. This covers an issue, a plan, an ADR, a review, and any code or
prompt text that states a rule.

- **Quote what you used.** An issue, plan or pull request that decides a rule names the file and
  section it read, so the decision can be checked.
- **Say when the SRD is silent.** Where the text has no rule, the value is AzeRPG's own, as harm
  severities are. Say so, and do not present it as the SRD's. A search of its thirteen
  files on 2026-12-26 found no morale rule and no table of treasure by challenge rating.
- **It is a reference, not a data source.** Nothing from it is bundled. The bundled data still comes
  from Open5e `srd-2024` through the scripts in `tools/srd` ([ADR-012](../decisions/ADR-012-srd-character-sheets.md)),
  and the official SRD 5.2.1 PDF settles a disagreement between sources. Taking text or tables from
  the reference into the app would need its attribution in `CREDITS.md` first.
- **D&D 5e campaigns only.** Story (no dice) campaigns have no rules to look up: their rolls guide
  the story.

Where to look:

| Question | File |
| --- | --- |
| Ability checks, saving throws, attack rolls, advantage, proficiency | `playing-the-game.md`: D20 Tests, Proficiency |
| Actions, bonus actions, reactions, social interaction, hiding, travel | `playing-the-game.md`: Actions, Social Interaction, Exploration |
| Initiative, the order of combat, cover, ranged and melee attacks | `playing-the-game.md`: Combat |
| Damage, critical hits, resistance, healing, dying, temporary hit points | `playing-the-game.md`: Damage and Healing |
| Conditions, rests, concentration, passive Perception, attitudes, the Influence action, opportunity attacks, named hazards such as falling | `rules-glossary.md` |
| Traps, poison, environmental effects, combat encounter difficulty and its XP budget | `gameplay-toolbox.md` |
| Coins, prices, weapons and their properties, armor, tools, gear, attunement | `equipment.md` |
| Stat block parts, challenge rating and its XP, Multiattack, legendary actions | `monsters.md` |
| A creature's own numbers | `monsters-A-Z.md`, `animals.md` |
| Class features and class tables | `classes.md` |
| Spells | `spells.md` |
| Magic items, rarity, charges | `magic-items.md` |
| Level advancement and its XP, multiclassing | `character-creation.md` |
| Species, backgrounds, feats | `character-origins.md`, `feats.md` |

## Sources compared

| Source | License (code / content) | Format | SRD 5.2.1 coverage | Maintenance |
| --- | --- | --- | --- | --- |
| **5e-bits/5e-srd-api**, `packages/5e-database/src/2024/en/` | MIT code; its README still says the material is OGL 1.0a | Flat JSON, one file per type (`5e-SRD-Classes.json`, `5e-SRD-Levels.json`, `5e-SRD-Spells.json`, ...) | Complete: 12 classes, 12 subclasses, 240 class level rows (plus subclass rows), 339 spells, 9 species, 4 backgrounds, 17 feats, equipment | Active monorepo. The older `5e-bits/5e-database` repository was archived on 2026-10-02 |
| **Open5e API v2**, document `srd-2024` | The document is listed as CC-BY-4.0 (`licenses: [{key: cc-by-40}]`) | REST JSON (`/v2/classes/`, `/v2/spells/`, `/v2/species/`, `/v2/backgrounds/`, `/v2/feats/`, `/v2/items/`, `/v2/armor/`, `/v2/weapons/`) | 12 classes and 12 subclasses (with per-level class table columns), 339 spells, 9 species, 4 backgrounds, 17 feats, 13 armor, 38 weapons, items | Volunteer-run. `open5e-2024` is a different, OGL document |
| **foundryvtt/dnd5e**, `packs/_source/*24` | MIT code; the README says the SRD 5.2 material is CC-BY-4.0 | YAML per document, with class features as Foundry "advancements" | 12 class folders and the 2024 compendium packs | Very active. Whether every 2024 pack entry is SRD-only was not verified |
| **SRD 5.2.1 Markdown sites** (dmdocs.vercel.app, rules.omnisgm.com) | State CC-BY-4.0 SRD 5.2.1 | Markdown or HTML pages | Full text, not structured | Third-party sites |
| **OrcPub / Dungeon Master's Vault** | EPL-2.0 | Clojure entity, template and modifier model on Datomic | SRD 5.1-era content | Community; activity not confirmed |
| **Dart packages** (pub.dev `faerun`, `dnd5e`, `fiveesrd`) | Various | An API client, or placeholders | No Flutter character builder found | — |

## Builder data models

Foundry models a class as a list of "advancements" (hit points, item grants, scale values, ability
score improvements, subclass choice) that a character applies level by level. It handles every
case, multiclassing included, but its schema is large and tied to Foundry's document model.

5e-bits and Open5e both give a flat table per class: one row per level with the proficiency bonus,
features gained, spell slots, and cantrip and prepared spell counts. AzeRPG derives a fixed set of
values from these (ADR-012), for one class or several
([multiclass](../decisions/ADR-021-multiclass-sheets.md), #866), so a flat per-level table is all
it needs, with the multiclass fields [below](#multiclass-fields-870).
The bundled asset keeps that shape: each class has `levels[1..20]` with `proficiency_bonus`,
`features`, `cantrips`, `prepared_spells`, `spell_slots` (nine counts) and `asi`.

## Licensing findings

The SRD 5.2.1 is released by Wizards of the Coast under the Creative Commons Attribution 4.0
International License. Its legal page (read from the official PDF,
https://media.dndbeyond.com/compendium-images/srd/5.2/SRD_CC_v5.2.1.pdf) requires this statement,
verbatim:

> This work includes material from the System Reference Document 5.2.1 ("SRD 5.2.1") by Wizards of
> the Coast LLC, available at https://www.dndbeyond.com/srd. The SRD 5.2.1 is licensed under the
> Creative Commons Attribution 4.0 International License, available at
> https://creativecommons.org/licenses/by/4.0/legalcode.

It also asks that no other attribution to Wizards be given, and allows a work to call itself
"compatible with fifth edition". AzeRPG's interface and docs use "fifth edition" and "SRD 5.2.1"
only.

- **Open5e `srd-2024`** lists CC-BY-4.0 in its own document record, so every value converted from
  it is traceable to a source that states the SRD's license.
- **5e-bits** is MIT code, but its README says the material is OGL 1.0a. That text predates the
  2024 data. To keep the bundled data's license plain, nothing from 5e-bits is bundled: it is used
  only to cross-check the conversion.
- **Foundry** was not used.

CC-BY-4.0 also asks that changes be indicated. `client/assets/srd/LICENSE.txt` says what AzeRPG
bundles and that it was converted to JSON by `tools/srd/convert_srd.py`, with the license's
disclaimer.

## Conversion findings

`tools/srd/convert_srd.py` converts Open5e `srd-2024` and compares it with the 5e-bits 2024 data.
On 2026-12-10 the proficiency bonus, spell slots, cantrip and prepared counts of all 240 class
levels, every class's saving throws and spellcasting ability, and all 339 spells (name, level and
class lists) agreed, after two corrections made in the script:

- Open5e's `saving_throws` field lists the primary abilities for Fighter and Monk. The script reads
  the saving throws from each class's core traits table instead, which is also Open5e data.
- Open5e's core traits tables split some words in two (`In sight`, `Ar mor`), from PDF extraction.
  The script fixes the five it finds and prints each fix.

Equipment names that match no item (packs of choice, holy symbols, arcane and druidic foci, the
spellbook) are kept as names, and the script prints them for review.

## Multiclass fields (#870)

[ADR-021](../decisions/ADR-021-multiclass-sheets.md) needs three things the asset did not carry. They
are additive, so `meta.format` stays 1 and an older reader ignores them. Names and numbers only, as
before.

- **Per class, `multiclass`**:
  - `prerequisites`: `{minimum: 13, mode: "all" | "any", abilities}`. Read from the class's Primary
    Ability row; only Fighter (Strength or Dexterity) is `any`.
  - `proficiencies`: what the class gives as a later class (`armor`, `weapons`, `tools`,
    `tool_choices`, `skill_choices`). Typed into the converter from each class's "As a Multiclass
    Character" entry (ADR-021 point 4). Open5e's class records do not carry this entry, so the
    converter proves the table against 5e-bits `multi_classing` instead.
  - `caster_contribution`: `full`, `half` (rounded up) or `none`. Warlock is `none`: Pact Magic is a
    separate pool and its `levels[].spell_slots` stays the Pact table.
- **Top level, `multiclass_spell_slots`**: the SRD's Multiclass Spellcaster table, 20 rows of nine
  slot counts, parsed from the Open5e `srd-2024` rule "Multiclassing > Spellcasting".

The converter stops on any disagreement: prerequisites, proficiencies and skill and tool picks
against 5e-bits; each pooled row against every full caster's slots at that level (the table is the
full caster progression, and those rows are already checked against 5e-bits); and which classes add
to the caster level against the SRD's two sentences naming them. `SrdRules` reads them as
`SrdClass.multiclass` and `SrdRules.multiclassSpellSlots`.

## Concentration spells

`concentrationSpells` in `client/lib/engine/src/concentration.dart` lists the 133 SRD 5.2.1 spells that need concentration, with
level and longest duration in minutes (#1134). It was made on 2026-12-28 from the 5e-bits 2024 spells, and the names and durations
were compared with the owner's SRD text: no difference. It is code, not part of the asset, and holds names and numbers only. A test
checks each name and level against the asset.

`holdingSpells`, in the same file, gives for twelve of them the saving throw, the conditions of a failed one, whether it repeats, what
damage does, and any limit to one kind of creature. Each was read in the owner's SRD text (`spells.md`). It too holds names only.

## Decision

Convert Open5e `srd-2024` (CC-BY-4.0) with a reproducible Python script, cross-check it against
5e-bits, and commit one trimmed JSON asset of names and numbers. See
[ADR-012](../decisions/ADR-012-srd-character-sheets.md).

## SRD 5.1 species

Six species are in the SRD 5.1 (2014 rules, CC-BY-4.0) but not in the SRD 5.2.1: Half-Elf, Half-Orc,
and the subraces High Elf, Hill Dwarf, Lightfoot Halfling and Rock Gnome. They are added to the
asset from the Open5e document `srd-2014` by `convert_srd.py` (or `--add-species-51 FILE` to
refresh only these), and carry `"source": "srd-5.1"`. A subrace record includes its race's ability
bonuses, size, speed and trait names.

- **Ability score increases.** The 5.2.1 species give none (the background does). A 5.1 species
  stores `ability_bonuses` and, for Half-Elf, an `ability_choice` (two +1s to abilities other than
  Charisma). The sheet keeps the result in an optional `species_bonuses` map, omitted for a 5.2.1
  species so its sheet is stored as before; `finalScores` adds it, and `checkSheet` checks it
  against the species.
- **Hill Dwarf** gets Dwarven Toughness (+1 hit point per level), as the 5.2.1 Dwarf does.
- **Not applied yet.** Skill grants (Half-Elf Skill Versatility, Half-Orc Menacing, High Elf Keen
  Senses), weapon and tool proficiencies, languages and extra cantrips are listed as trait names
  but are not put on the sheet; the sheet's skill and proficiency pickers still apply.
- The SRD 5.1 attribution is in `client/assets/srd/LICENSE.txt` and `CREDITS.md`.
