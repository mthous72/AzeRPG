---
date: 2026-12-10
issue: mthous72/AzeRPG#406
branch: feat/issue-406-dnd5e-character-sheets
research: thoughts/shared/research/2026-12-10-issue-406-dnd5e-character-sheets-research.md
status: ready
---

# Fifth-edition character sheets from SRD 5.2.1 (#406): implementation plan

## Overview

Rules-campaign character creation gets a full fifth-edition character sheet: class (with its SRD subclass), level 1 to 20, species, background, ability scores (standard array, point buy, 4d6 drop lowest, or typed in), starting equipment, spells, and derived statistics that the player can override, with every override recorded. The rules data is the SRD 5.2.1 (2024 rules), converted once by a reproducible script into one trimmed JSON asset that ships offline with CC-BY-4.0 attribution. Narrative characters (#287), existing saves, imports and the frozen parity fixtures stay unchanged.

Owner decisions that are fixed and not reopened here: all 20 levels; spells are name, level, school and class lists only (no spell text); SRD 5.2.1 (2024).

## Current State Analysis

- `MechanicalState` (`client/lib/engine/src/models.dart:363-421`) is a parity model that the frozen `fixtures/engine/schemas.json:209-296` describes field by field. Every MechanicalState or Character that `models.json`, `engines.json`, `turns.json` and `coercion.json` dump would change if a field were added (60 `audit_history` occurrences across the fixtures). Unknown keys fail with `extra_forbidden`.
- `Character.extensions` (`models.dart:440`) is `map<any>`. It is the established device-only home for card data the engine's character has no field for. `extensions.story` (background, speech style) is the precedent: `client/lib/engine/src/story_details.dart` reads it, and `CharacterCardEditor._writeStory` (`character_card_editor.dart:478-499`) writes it while keeping other extension keys.
- New engine models that the retired backend never had are device-only and are kept out of `engineSchemas` (`locations.dart:9-11`, ADR-011 decision 1). `fixtures/engine/README.md:52` says new behaviour belongs in device-only engine files with its own tests.
- `MechanicalChangeType` (`models.dart:101-107`) is also the list of changes the model may propose: `turn_mechanics.dart:223` accepts any value in it. A new `override` value would let the LLM propose overrides.
- Checks read only `ability_scores` (`check_decision.dart:180-194`). `NarrativeCheckRequest` already carries `proficient` and `proficiency_bonus`, and `rules.dart` adds the bonus when `proficient` is set. `describeCheck` already prints a proficiency term.
- `decideCheck` (`device_turn_engine.dart:256-309`) skips narrative campaigns and takes scores from `_mechanicalState` (`:781-795`). The prompt's mechanics block is `mechanicsInstructions` with `MechanicalCharacter.summary` (`turn_mechanics.dart:42-92`). Story details reach the prompt through `storyDetailsOf(await _store.character(id))` (`device_turn_engine.dart:189-196`), so the turn engine already reads the card row.
- The editor (`character_card_editor.dart`) works on draft strings per `CardField`. `isDirty` and `hasEditsExcept` compare those strings only. `_characterFromDraft` (`:432-474`) spreads the original character, so keys it does not edit survive. Narrative mode returns before touching `mechanical` (`:444-448`).
- The editor view (`character_card_editor_view.dart:176-192`) shows Mechanics and Ability scores number fields in rules mode. `_CardDetails._preserved` (`:325-343`) lists extension data one level deep.
- `CharacterSetupPage` (`character_setup_page.dart`) owns the editor, the import, randomize and generate buttons, and Attach.
- Assets are declared file by file in `client/pubspec.yaml:36-73`. `bundled_licenses.dart` registers license texts and `bundled_licenses_test.dart` checks they are declared and registered. There is no bundled-JSON loader. There is no SRD content in the repo.
- Card import puts unknown source keys into `extensions` (`local_card_parser.dart:142-154`), so an imported card's own `extensions` object becomes `extensions.extensions`.
- `tools/` holds Python helpers (`tools/art/*.py`). `tools/check.ps1` runs pub get, `dart format --set-exit-if-changed`, `flutter analyze` and `flutter test`.
- Open5e v2 document `srd-2024` is explicitly licensed CC-BY-4.0 (checked: `GET /v2/documents/srd-2024/` returns `licenses: [{key: cc-by-40}]`). It provides, per class: hit die, saving throws, `caster_type` (`FULL`, `HALF`, `PACT`, `NONE`), features with `gained_at` levels, `PROFICIENCY_BONUS` and `SPELL_SLOTS` columns for 20 levels, `CLASS_TABLE_DATA` columns (`Cantrips`, `Prepared Spells`, Warlock `Spell Slots` and `Slot Level`), and a `CORE_TRAITS_TABLE` Markdown table (skill choices, weapon and armor training, starting equipment options). 12 subclasses carry `subclass_of`. Backgrounds carry typed `benefits` (ability scores, equipment, feat, skill proficiencies, tool proficiency). Species carry typed traits (`SIZE`, `SPEED`). Armor (13) has `ac_base`, `ac_add_dexmod`, `ac_cap_dexmod`, `strength_score_required`, `grants_stealth_disadvantage`. Weapons have damage dice and type, properties and `is_simple`. Spells (339) have `name`, `level`, `school`, `classes`.

## Desired End State

- `client/assets/srd/srd-5.2.1.json` holds the trimmed SRD 5.2.1 rules data, produced by `tools/srd/convert_srd.py` from Open5e `srd-2024` and cross-checked against the 5e-bits 2024 data. `client/assets/srd/LICENSE.txt` holds the verbatim SRD 5.2.1 attribution, and the app's Credits and licenses page shows it. `CREDITS.md` has a Game rules section.
- A pure-Dart engine library reads that data (`SrdRules`), validates a `CharacterSheet` (device-only schema, stored at `character.extensions.character_sheet`), generates ability scores, and derives the mechanical statistics.
- In a rules campaign, the character setup page offers **Build character sheet** (or **Edit character sheet**), which opens a builder page. The builder covers class, level, subclass, species, background with its ability bonuses, ability score method, skills, equipment and spells, and shows the derived statistics with overrides. **Use this sheet** returns to the editor, which writes the derived values into the card's `mechanical` state and the sheet into `extensions.character_sheet`.
- Overrides: a derived value the player changes (in the builder's review, or AC, maximum HP and speed in the editor's Mechanics fields) is kept in `sheet.overrides` and appended to `sheet.override_history` with the derived value, the new value, the source `player`, an optional reason and the time.
- Checks in rules campaigns add the proficiency bonus to a skill check or saving throw that the player character's sheet marks proficient. The prompt's mechanics line for a character with a sheet starts with a short identity (`level 3 elf wizard (Evoker)`).
- A card with no sheet behaves exactly as before: same editor fields, same saved JSON, same checks, same prompt. Narrative editors never show, change or check the sheet. `fixtures/engine/*.json` and the upgrade fixtures are unchanged, and no database migration is added.
- Docs: `docs/architecture/srd-data-sources.md` (research note), `docs/decisions/ADR-012-srd-character-sheets.md`, updates to `docs/architecture/data-model.md`, `docs/platform-support.md` and `CREDITS.md`.
- `pwsh -NoProfile -File tools/check.ps1` passes.

### Key Discoveries

- Parity is held field by field against frozen fixtures (`client/test/engine/schema_parity_test.dart:60-94`). Adding a field to `MechanicalState` would mean hand-editing every fixture case that dumps one. `extensions` avoids all of that (`models.dart:440`).
- Device-only engine models use their own `Field`/`Schema` declarations and stay out of `engineSchemas` (`locations.dart:117-209`).
- `turn_mechanics.dart:223` treats `MechanicalChangeType.values` as the LLM's allowed changes, so an override type there would widen what the model may propose.
- `rules.dart:19-44` already adds proficiency when `request.proficient` is true. Only `checkRequest` needs two optional inputs.
- `storyDetailsOf` shows how the turn engine reads the card row's extensions without parity impact (`story_details.dart:18-29`).
- The editor keeps unedited keys by spreading the original map (`character_card_editor.dart:433, 450-451, 480-481`), which the sheet support must keep doing.
- `bundled_licenses_test.dart:12-25` parses `pubspec.yaml` for `- assets/...` lines, so a new license asset must be declared one file per line.

## What We're NOT Doing

- No new field on any parity model (`MechanicalState`, `MechanicalChangeRecord`, `Character`), no change to `fixtures/engine/*.json`, no new `engineSchemas` entry, no database schema version bump, no bundle format change.
- No multiclassing. One class per character.
- No feat choices beyond what is fixed: the background's origin feat is recorded by name, and Ability Score Improvement levels give points to spend on ability scores. Epic Boons, Fighting Styles, Metamagic, Eldritch Invocations, Weapon Mastery choices and Expertise are not modelled (the player overrides affected values).
- No spell text, components, range or description. No spell slot spending or recovery during play. No subclass always-prepared spell lists. No wizard spellbook separate from prepared spells.
- No weapon attack or damage derivation. No encumbrance, carrying capacity or coin conversion beyond a single GP total.
- No species sub-choices with mechanical effect (Elf lineage, Dragonborn ancestry and so on are recorded as text only).
- No new LLM proposal types, no tactical combat, no advantage or condition effects on checks (ADR-004).
- No import mapping of sheets from other formats (Foundry, 5e-bits, SillyTavern). An imported card's data is kept as it is today.
- No Linear transitions.

## Implementation Approach

Keep the parity models frozen and put the sheet beside them, as `extensions.story` already does:

1. The **sheet** (the player's choices plus overrides) is a device-only engine model stored at `character.extensions.character_sheet`.
2. The **derived values** are written into the existing `MechanicalState` fields the engine already reads and stores (`level`, `proficiency_bonus`, `ability_scores`, `armor_class`, `hit_points_*`, `hit_dice`, `speed`, `saving_throws`, `skills`, `proficiencies`, `inventory`, `resources`). Old code paths see an ordinary mechanical state.
3. The **rules data** is one trimmed JSON asset. The engine reads it from a decoded map (pure Dart, ADR-009). A small Flutter service loads the asset with `rootBundle`.
4. The editor gains a sheet draft beside its string drafts. A separate builder page and controller handle the choices. Widgets stay thin and logic lives in testable classes.

Phases are ordered so each ends green under `tools/check.ps1`: data, engine logic, editor service, UI, engine use, docs.

---

## Phase 1: SRD 5.2.1 data asset, conversion script and attribution

### Overview

Produce the bundled data reproducibly, ship it with its license text, and test its integrity.

### Changes Required

#### 1. Conversion script

**File**: `tools/srd/convert_srd.py` (new; Python 3 standard library only, like `tools/art/*.py`)

**Behaviour**:
- Module docstring: purpose, usage, sources, license note, and how to regenerate. (Usage: `python tools/srd/convert_srd.py --out client/assets/srd/srd-5.2.1.json`. Options: `--cache DIR` to keep the raw downloads, `--offline` to convert from a cache, and `--bits-ref <git ref>` with default `main`.)
- Primary source: Open5e API v2 with `document__key=srd-2024`. Endpoints: `/v2/classes/`, `/v2/species/`, `/v2/backgrounds/`, `/v2/feats/`, `/v2/spells/` (`fields=key,name,level,school,classes`), `/v2/armor/`, `/v2/weapons/`, `/v2/items/`. Follow `next` for paging. Send a generic `User-Agent: azerpg-srd-converter`. Before converting, assert that `/v2/documents/srd-2024/` lists the license key `cc-by-40`, and abort otherwise.
- Cross-check source (validation only; nothing from it is written to the output): 5e-bits `https://raw.githubusercontent.com/5e-bits/5e-srd-api/<ref>/packages/5e-database/src/2024/en/` files `5e-SRD-Levels.json`, `5e-SRD-Spells.json` and `5e-SRD-Classes.json`. Compare per class and level: proficiency bonus, slots for levels 1 to 9, cantrips and prepared counts, and saving throws. Compare the spell set (name, level, classes). Any mismatch is printed. The script exits non-zero unless the mismatch is listed in an `ALLOWED_DIFFERENCES` constant with a comment. Start the constant empty, and add entries only after checking the SRD 5.2.1 PDF.
- Counts asserted (exit non-zero on mismatch): 12 classes; 12 subclasses (one per class); 20 level rows per class; 9 species; 4 backgrounds; 17 feats; 339 spells; 13 armor entries including Shield.
- Parsing:
  - Class core traits table (Markdown in the `CORE_TRAITS_TABLE` feature's `desc`):
    - `Skill Proficiencies`: `Choose N: A, B, or C`, or `Choose any N` (Bard), into `{count, from}`. An empty `from` means any skill.
    - `Weapon Proficiencies`, `Armor Training` and `Tool Proficiencies` (when present) are kept as short strings.
    - `Starting Equipment`: `Choose A, B, or C: (A) …; (B) …; or (C) 155 GP` becomes a list of options.
  - Equipment option parsing: split on commas and a final `and`. A leading integer is the quantity (`8 Javelins`, `20 Arrows`). A trailing `N GP` is gold. Match each name to an item key case-insensitively, after removing a plural `s` or `es` and any parenthesised detail. Unmatched names are kept as `{"item": null, "name": <text>, "quantity": n}`. The script prints every unmatched name so a reviewer sees them.
  - Background `benefits` by `type`: `ability_score` gives three ability keys. `equipment` is parsed like class options. `feat` gives a name. `skill_proficiency` gives two skill keys. `tool_proficiency` gives a string.
  - Species traits: `SIZE` gives the first word (`Medium`, `Small`, or `Medium or Small`). `SPEED` gives an integer in feet. All trait names are kept in order. Trait text is not kept.
  - Class level rows: `features` are the names of `CLASS_LEVEL_FEATURE` entries whose `gained_at` includes that level. Subclass features are listed under the subclass in the same way. `proficiency_bonus` comes from `PROFICIENCY_BONUS`. `spell_slots` is nine ints from the `SPELL_SLOTS` columns `1st` to `9th`. For Warlock, `spell_slots` has `Spell Slots` at index `Slot Level − 1`. `cantrips` and `prepared_spells` come from those columns, or 0. `asi` is true when a feature named `Ability Score Improvement` is gained at that level.
  - `spellcasting`: `kind` comes from `caster_type` (`full`, `half`, `pact`, or null for `NONE`). `ability` comes from a constant map in the script (`bard`/`paladin`/`sorcerer`/`warlock` → charisma, `cleric`/`druid`/`ranger` → wisdom, `wizard` → intelligence), cross-checked against 5e-bits `spellcasting.spellcasting_ability`.
  - Skills: an 18-entry constant in the script (key, name, ability), the SRD rules-glossary list.
  - Armor: `{category: light|medium|heavy|shield, base, add_dex, dex_cap, strength, stealth_disadvantage}`. Weapons: `{damage, damage_type, simple, ranged, properties: [names, with versatile/thrown/range detail in parentheses]}`. Weapon duplicates or improvised entries are dropped (`is_improvised`). Other items: name, category, cost in GP, weight.
- Output: deterministic JSON (`sort_keys=True`, `indent=1`, `ensure_ascii=False`, trailing newline), with lists sorted by key. Keys are Open5e keys without the `srd-2024_` prefix (`wizard`, `evoker`, `magic-missile`). A `meta` object records the ruleset, source URLs, license key, the 5e-bits ref used for the cross-check, and the retrieval date. The attribution string is not repeated there: it lives in `LICENSE.txt`.

#### 2. Generated asset (committed)

**File**: `client/assets/srd/srd-5.2.1.json` (generated by the script; committed; target under 400 KiB)

```json
{
 "meta": {"ruleset": "srd-5.2.1", "source": "Open5e API v2, document srd-2024 (CC-BY-4.0)", "cross_check": "5e-bits/5e-srd-api <ref> packages/5e-database/src/2024/en", "retrieved": "2026-12-10", "format": 1},
 "abilities": ["strength", "dexterity", "constitution", "intelligence", "wisdom", "charisma"],
 "skills": [{"key": "acrobatics", "name": "Acrobatics", "ability": "dexterity"}],
 "classes": [{
   "key": "wizard", "name": "Wizard", "hit_die": 6,
   "primary_abilities": ["intelligence"], "saving_throws": ["intelligence", "wisdom"],
   "skill_choices": {"count": 2, "from": ["arcana", "history", "insight", "investigation", "medicine", "nature", "religion"]},
   "weapon_proficiencies": "Simple weapons", "armor_training": "None", "tool_proficiencies": null,
   "starting_equipment": [{"label": "A", "items": [{"item": "quarterstaff", "name": "Quarterstaff", "quantity": 1}], "gold": 5}, {"label": "B", "items": [], "gold": 55}],
   "spellcasting": {"kind": "full", "ability": "intelligence"},
   "subclass": {"key": "evoker", "name": "Evoker", "features": [{"level": 3, "name": "Evocation Savant"}]},
   "levels": [{"level": 1, "proficiency_bonus": 2, "features": ["Spellcasting", "Ritual Adept", "Arcane Recovery"], "cantrips": 3, "prepared_spells": 4, "spell_slots": [2,0,0,0,0,0,0,0,0], "asi": false}]
 }],
 "species": [{"key": "elf", "name": "Elf", "size": "Medium", "speed": 30, "traits": ["Darkvision", "Elven Lineage", "Fey Ancestry", "Keen Senses", "Trance"]}],
 "backgrounds": [{"key": "sage", "name": "Sage", "ability_options": ["constitution", "intelligence", "wisdom"], "feat": "Magic Initiate (Wizard)", "skills": ["arcana", "history"], "tool": "Calligrapher's Supplies", "equipment": [{"label": "A", "items": [], "gold": 8}, {"label": "B", "items": [], "gold": 50}]}],
 "feats": [{"key": "alert", "name": "Alert", "category": "origin"}],
 "items": [{"key": "chain-mail", "name": "Chain Mail", "category": "armor", "cost_gp": 75, "weight": 55, "armor": {"category": "heavy", "base": 16, "add_dex": false, "dex_cap": null, "strength": 13, "stealth_disadvantage": true}, "weapon": null}],
 "spells": [{"key": "magic-missile", "name": "Magic Missile", "level": 1, "school": "evocation", "classes": ["sorcerer", "wizard"]}]
}
```

(The values above show the shape. The real values are whatever the script writes.)

#### 3. License text and registration

**File**: `client/assets/srd/LICENSE.txt` (new), containing:
- The verbatim statement: `This work includes material from the System Reference Document 5.2.1 ("SRD 5.2.1") by Wizards of the Coast LLC, available at https://www.dndbeyond.com/srd. The SRD 5.2.1 is licensed under the Creative Commons Attribution 4.0 International License, available at https://creativecommons.org/licenses/by/4.0/legalcode.`
- A changes notice, as CC-BY-4.0 §3(a)(1)(B) requires: "AzeRPG bundles names and numbers from the SRD 5.2.1 (classes, levels, species, backgrounds, feats, equipment and spell names, levels, schools and class lists), converted to JSON by tools/srd/convert_srd.py from the Open5e API's srd-2024 document. No spell or feature text is included."
- The CC-BY-4.0 Section 5 disclaimer, in summary with the legalcode link. Nothing else names Wizards (as the SRD's terms require).

**File**: `client/lib/services/bundled_licenses.dart`
**Changes**: add `(packages: ['System Reference Document 5.2.1'], asset: 'assets/srd/LICENSE.txt')`. Update the header comment to mention game rules content.

**File**: `client/pubspec.yaml`
**Changes**: under `assets:` add, with a comment `# SRD 5.2.1 rules data (#406), CC-BY-4.0. See CREDITS.md.`:
```yaml
    - assets/srd/LICENSE.txt
    - assets/srd/srd-5.2.1.json
```

**File**: `CREDITS.md`
**Changes**: add a `## Game rules content` section. It gives the verbatim attribution, what is bundled (the two files), the source (Open5e `srd-2024`, CC-BY-4.0), the cross-check (5e-bits, MIT code; data used only for comparison), the regeneration command, the note that no spell text is bundled, and the size budget. Wording: "compatible with fifth edition". No "D&D" branding.

#### 4. Tests

**File**: `client/test/srd_data_test.dart` (new; reads `assets/srd/srd-5.2.1.json` with `dart:io`, since tests run in `client/`)
- Counts: 12 classes, each with a subclass and exactly levels 1..20 in order. 9 species, 4 backgrounds, 17 feats, 339 spells. 13 armor items including one `shield`. 18 skills.
- Proficiency bonus is 2,2,2,2,3,3,3,3,4,4,4,4,5,5,5,5,6,6,6,6 for every class.
- Wizard level 1 slots `[2,0,…]`, cantrips 3, prepared 4. Wizard level 20 slots `[4,3,3,3,3,2,2,1,1]`. Warlock level 5 slots `[0,0,2,0,…]`. Paladin level 1 has 2 first-level slots and 0 cantrips. Barbarian has `spellcasting: null` and all-zero slots.
- Every spell's `classes` names existing class keys. Every spell level is 0..9. Every class with spellcasting has at least one spell at level 0 or 1 (Paladin and Ranger: level 1).
- Every equipment option's `item` is null or an existing item key. Every skill key in classes and backgrounds exists. Every background has 3 ability options and 2 skills.
- No spell record has keys other than `key`, `name`, `level`, `school` and `classes` (guards the "no spell text" decision).
- The file is at most 400 KiB (409,600 bytes).

**File**: `client/test/bundled_licenses_test.dart`
**Changes**: add a test that the `assets/srd` folder's `LICENSE.txt` is registered and its text contains `System Reference Document 5.2.1` and `creativecommons.org/licenses/by/4.0`.

### Success Criteria

#### Automated Verification
- [x] `python tools/srd/convert_srd.py --out client/assets/srd/srd-5.2.1.json` exits 0 (needs network), and running it again gives a byte-identical file except `meta.retrieved`.
- [x] `cd client && flutter test test/srd_data_test.dart test/bundled_licenses_test.dart` passes.
- [x] `pwsh -NoProfile -File tools/check.ps1` passes.

#### Manual Verification
- [ ] Tools › Credits and licenses lists "System Reference Document 5.2.1" with the verbatim attribution.
- [ ] The script's printed list of unmatched equipment names is reviewed and is reasonable (packs and focus items may stay name-only).

**Implementation Note**: if the network or Open5e is unavailable, do not hand-write the asset. Stop and report. Everything later depends on real data.

---

## Phase 2: Engine: rules data model, character sheet schema, ability generation, derivation

### Overview

Pure-Dart engine code (no Flutter imports, ADR-009), device-only (not in `engineSchemas`), with its own tests.

### Changes Required

#### 1. Rules data model

**File**: `client/lib/engine/src/srd_rules.dart` (new)
- `class SrdRules` built by `SrdRules.fromJson(Map<String, dynamic>)`. It checks `meta.ruleset == 'srd-5.2.1'` and `meta.format == 1`, and throws `EngineValueError` (or `FormatException`) on a bad shape.
- Typed read-only views: `SrdClass` (key, name, hitDie, savingThrows, skillChoices, weaponProficiencies, armorTraining, toolProficiencies, startingEquipment, spellcasting, subclass, `level(n)`), `SrdLevel`, `SrdSubclass`, `SrdSpecies`, `SrdBackground`, `SrdItem` (with `SrdArmor` and `SrdWeapon`), `SrdSpell`, `SrdSkill`, `SrdEquipmentOption`.
- Lookups by key: `classNamed`, `speciesNamed`, `backgroundNamed`, `item`, `spell`, `skill`. `spellsFor(classKey, {maxLevel})`.
- Doc comment: SRD 5.2.1 names and numbers only. See `client/assets/srd/LICENSE.txt`.

#### 2. Character sheet model

**File**: `client/lib/engine/src/character_sheet.dart` (new), following `locations.dart`'s own `Field`/`Schema` declarations.

```dart
/// Where a card keeps its sheet.
const characterSheetKey = 'character_sheet';
const characterSheetRuleset = 'srd-5.2.1';

abstract final class AbilityMethod {
  static const standardArray = 'standard_array';
  static const pointBuy = 'point_buy';
  static const rolled = 'rolled';      // 4d6 drop lowest
  static const manual = 'manual';
  static const values = [standardArray, pointBuy, rolled, manual];
}

/// Derived values a player may override: these plus `saving_throws.<ability>`
/// and `skills.<skill key>`.
const overridableStats = ['armor_class', 'hit_points_maximum', 'speed',
    'spell_save_dc', 'spell_attack_bonus'];

class CharacterSheet extends EngineModel  // schema 'CharacterSheet'
  fields:
    schema_version      int, default 1
    ruleset             enum([srd-5.2.1]), required
    class               str[min=1,max=50], required
    subclass            str[max=50]?, default null (set from level 3)
    level               int[ge=1,le=20], required
    species             str[min=1,max=50], required
    species_detail      str[max=100], default ''   // lineage/ancestry, text only
    background          str[min=1,max=50], required
    ability_method      enum(AbilityMethod.values), required
    base_scores         model:AbilityScores (1..30), required
    rolled_sets         list<list<int>>, default []   // the 4d6 rolls kept for the record
    background_bonuses  map<int>, default {}          // ability -> 1 or 2
    improvements        map<int>, default {}          // ASI points per ability
    skill_proficiencies list<str>, default []         // skill keys, class+background+species
    saving_throw_proficiencies list<str>, default []  // ability keys, from the class
    class_equipment     str[max=5]?, default null     // option label chosen
    background_equipment str[max=5]?, default null
    equipment           list<model:SheetItem>, default []
    gold                int[ge=0], default 0
    spells              list<model:SheetSpell>, default []
    other_proficiencies list<str>, default []         // kept from the card, not derived
    overrides           map<int>, default {}          // stat path -> value
    override_history    list<model:SheetOverride>, default []
  after-check: level >= 3 requires subclass, level < 3 requires none;
               background bonuses are {2,1} or {1,1,1} over distinct abilities
               (checked against rules data by `checkSheet`, not here);
               override keys are in overridableStats or `saving_throws.<ability>`
               or `skills.<key>` form.

SheetItem: item str?(key) , name str[min=1,max=200], quantity int[ge=1] default 1,
           equipped bool default false
SheetSpell: spell str[min=1,max=100] (key), prepared bool default true
SheetOverride: stat str[min=1,max=60], derived int?, value int?  (null value = override removed),
               source str[min=1,max=100] default 'player', reason str[max=2000] default '',
               created_at datetime (env.now())
```

- `CharacterSheet? characterSheetOf(Map<String, dynamic>? character)` reads `extensions.character_sheet`. It returns null when the key is missing, or when the value fails validation; it never throws. That covers old cards, imported junk and sheets from a future format.
- `List<String> checkSheet(CharacterSheet sheet, SrdRules rules)` returns the player-facing problems with the choices:
  - class, species and background exist, and the subclass is the class's own;
  - background bonuses use only the background's three abilities, in the shape {+2,+1} or {+1,+1,+1};
  - point buy: base scores 8..15 and at most 27 points (costs 8:0, 9:1, 10:2, 11:3, 12:4, 13:5, 14:7, 15:9); standard array: base scores are a permutation of 15,14,13,12,10,8; rolled: each base score equals the sum of the top 3 of its `rolled_sets` entry;
  - improvement points total at most 2 × (ASI levels reached) and add only to abilities;
  - skill count: the class choices plus background skills, plus 1 for Human (Skillful) and 1 for Elf (Keen Senses, from Insight, Perception or Survival);
  - class skills come from the class list;
  - cantrip and prepared counts stay within the level row; spells are on the class list; leveled spells are no higher than the highest slot level the class has at that level;
  - equipment option labels exist.

#### 3. Ability generation

**File**: `client/lib/engine/src/ability_generation.dart` (new)
- `const standardArray = [15, 14, 13, 12, 10, 8];`
- `const pointBuyBudget = 27;` `const pointBuyCosts = {8:0, 9:1, 10:2, 11:3, 12:4, 13:5, 14:7, 15:9};` `int pointBuyCost(Map<String,int>)`.
- `List<List<int>> rollAbilitySets(PyRandom random)` returns 6 sets of 4d6 (`randint(1,6)`). `int keepHighestThree(List<int>)`. The caller seeds `PyRandom`; the UI uses a time seed, and tests use fixed seeds.
- `Map<String,int> finalScores(CharacterSheet)` = base + background bonus + improvements, each capped at 20 (base itself may be up to 30 only in manual mode).

#### 4. Derivation

**File**: `client/lib/engine/src/sheet_derivation.dart` (new)

```dart
class SheetStats {
  final AbilityScores abilityScores;
  final Map<String, int> modifiers;
  final int proficiencyBonus;          // from the class level row
  final Map<String, int> savingThrows; // ability -> mod (+prof if proficient)
  final Map<String, int> skills;       // skill key -> mod (+prof if proficient)
  final int armorClass;
  final int hitPointsMaximum;
  final String hitDice;                // "<level>d<die>"
  final int speed;
  final int initiative;                // dex mod, shown only
  final int? spellSaveDc;              // 8 + prof + casting mod
  final int? spellAttackBonus;         // prof + casting mod
  final List<int> spellSlots;          // 9 ints
  final List<String> proficiencies;    // class weapon/armor/tool strings + background tool + other_proficiencies
  final List<String> inventory;        // "Name", "Name (x20)", then "<n> GP"; equipped first
  final List<String> features;         // class + subclass features up to level, species traits, origin feat
  /// The value before any override, by stat path, for the override UI.
  final Map<String, int> derived;
}
SheetStats deriveSheet(CharacterSheet sheet, SrdRules rules);
```

Rules (each a short documented function):
- Modifier: `floor((score − 10) / 2)`.
- Hit points: level 1 is the hit die maximum + CON mod. Each later level adds `hit_die / 2 + 1` + CON mod (fixed average), at least 1 per level. Dwarf (Dwarven Toughness) adds +1 per level. Sorcerer with subclass `draconic-sorcery` at level ≥ 3 adds +level (Draconic Resilience).
- Armor class:
  - Wearing armor: the equipped armor item's base, plus DEX (capped at `dex_cap` when one is set) when `add_dex` is true.
  - No armor: 10 + DEX. Barbarian adds CON (Unarmored Defense, shield allowed). Monk adds WIS (only with no armor and no shield). Draconic Sorcery at level ≥ 3 adds CHA (no armor).
  - An equipped shield adds +2.
  - Only the first equipped armor and the first equipped shield count.
- Speed: the species speed.
- Saves and skills: a proficient entry adds the proficiency bonus.
- Spell DC and attack: only when the class has spellcasting.
- Overrides: the derived value is computed first and kept in `derived`. The value in the typed field is the override when one exists (`armorClass`, `hitPointsMaximum`, `speed`, `savingThrows[a]`, `skills[k]`, `spellSaveDc`, `spellAttackBonus`).
- A doc comment lists exactly what is and is not modelled, matching "What We're NOT Doing".

- `Map<String, dynamic> sheetMechanical(SheetStats stats, Map<String, dynamic> existing)` returns the card's new `mechanical` map:
  - starts from `existing` (keeps `conditions`, `languages`, `audit_history` and unknown keys);
  - sets `ability_scores`, `level`, `proficiency_bonus`, `armor_class`, `hit_points_maximum`, `hit_dice`, `speed`, `saving_throws`, `skills`, `proficiencies` and `inventory`;
  - sets `hit_points_current` to the maximum when it was absent or above the new maximum, and keeps it otherwise;
  - in `resources`, removes every `spell_slots_<n>` key, then adds `spell_slots_<n>` for each non-zero slot level, keeping other resources.
  - The result must pass `MechanicalState.validate`.

**File**: `client/lib/engine/engine.dart`
**Changes**: export `src/ability_generation.dart`, `src/character_sheet.dart`, `src/sheet_derivation.dart` and `src/srd_rules.dart`.

#### 5. Tests

**Files**: `client/test/engine/character_sheet_test.dart`, `client/test/engine/sheet_derivation_test.dart`, `client/test/engine/ability_generation_test.dart` (new; load rules from `File('assets/srd/srd-5.2.1.json')`)
- Sheet validation: required fields, enum values, the subclass rule at levels 2 and 3, override keys, round-trip of a valid sheet. `characterSheetOf` returns null for a missing, non-map or invalid sheet, and for a card with `extensions: {}`.
- `checkSheet`: point-buy budget and range, the standard-array permutation, rolled-set agreement, background bonus shapes, skill counts (Human +1, Elf Keen Senses), off-list spells, too many cantrips, a spell above the slot level, ASI point limits at levels 3, 4 and 19.
- Generation: the same seed gives the same sets; `keepHighestThree([1,6,6,6]) == 18`; costs and budget.
- Derivation, worked examples (expected values computed by hand in the test comments):
  - Level 1 human fighter with standard array, chain mail and shield: AC 18, HP 10 + CON mod, saves STR and CON proficient.
  - Level 1 elf wizard, INT 17: spell DC 13, attack +5, slots `[2,0,…]`.
  - Level 5 dwarf cleric: HP, proficiency 3, slots `[4,3,2,0,…]`.
  - Level 20 warlock: slots at level 5 only.
  - Barbarian and monk unarmored AC; Draconic Sorcery at levels 2 and 3.
  - An override replaces the typed value and keeps `derived`.
  - `sheetMechanical` keeps conditions, languages, audit history and non-slot resources, clamps current HP, removes stale slot keys, and its output passes `MechanicalState.validate`.

### Success Criteria

#### Automated Verification
- [x] `cd client && flutter test test/engine/character_sheet_test.dart test/engine/sheet_derivation_test.dart test/engine/ability_generation_test.dart` passes.
- [x] `cd client && flutter test test/engine/schema_parity_test.dart test/engine/parity_test.dart` passes with no fixture changes (`git diff --stat fixtures/` is empty).
- [x] No `package:flutter` import under `client/lib/engine/` (`grep -r "package:flutter" client/lib/engine` is empty).
- [x] `pwsh -NoProfile -File tools/check.ps1` passes.

#### Manual Verification
- [ ] Spot-check three derived examples against the SRD 5.2.1 PDF tables (one full caster, one half caster, Warlock).

---

## Phase 3: Editor service: sheet draft, applying it, overrides, compatibility

### Overview

`CharacterCardEditor` learns to carry a sheet, write its derived values, and record overrides. Cards without a sheet behave byte-for-byte as before.

### Changes Required

#### 1. Rules loader

**File**: `client/lib/services/srd_rules_loader.dart` (new)
- `class SrdRulesLoader { SrdRulesLoader({AssetBundle? bundle}); Future<SrdRules> load(); }` reads `assets/srd/srd-5.2.1.json` with `loadString`, `jsonDecode`, then `SrdRules.fromJson`. The result is cached in the instance. `static final shared = SrdRulesLoader();`

#### 2. Editor

**File**: `client/lib/services/characters/character_card_editor.dart`
**Changes**:
- Constructor and `blank` take optional `SrdRules? rules` and `DateTime Function()? clock` (default `DateTime.now().toUtc()`). Store `_rules`, `_clock`.
- State: `CharacterSheet? _sheetDraft`, loaded in `_loadDraft` from `characterSheetOf(card.character)`. When `narrative` is true, the sheet is never loaded, so narrative mode is untouched.
- New API:
  - `CharacterSheet? get sheet` (the draft).
  - `SheetStats? get sheetStats`: `deriveSheet` when the sheet and `_rules` are both present. A derivation that throws gives null.
  - `void applySheet(CharacterSheet sheet)`:
    - sets the draft;
    - writes the derived (or overridden) values into the draft texts of `level`, `armorClass`, `hitPointsMaximum`, `proficiencyBonus`, `speed`, `hitDice` and the six abilities;
    - sets `hitPointsCurrent` to the maximum when it was blank or above it;
    - marks those fields touched, bumps `_revision`, and notifies.
  - `void removeSheet()`: clears the draft sheet. The number fields keep their current values as plain values.
  - `bool isSheetDriven(CardField f)` is true for `level`, `proficiencyBonus`, `hitDice` and the abilities when a sheet is present. The view shows those read-only.
- `isDirty` and `hasEditsExcept`: also compare the draft sheet's JSON with the saved or original card's sheet JSON (`_sameJson`).
- `errors`: when a sheet is present and `_rules` is set, the `checkSheet` problems go under a new key. Add `Map<String, String> get sheetErrors` and include `sheetErrors.isEmpty` in `isValid`. Do not add a `CardField`, so `card_repair.dart` and its prompts are unaffected.
- `_characterFromDraft` (rules mode only):
  - With no sheet draft and no sheet on the original, the code path is exactly today's.
  - With a sheet draft:
    1. Compute stats.
    2. For each of `armor_class`, `hit_points_maximum` and `speed`, the typed value is compared with `stats.derived[stat]`. If they differ and differ from the current override, set `overrides[stat]` and append a `SheetOverride(stat, derived, value, source: 'player', created_at: clock)`. If the value equals the derived value and an override exists, remove it and append a record with `value: null`. A blank field removes the override and the value reverts to the derived one.
    3. Re-derive with the updated overrides.
    4. `mechanical = sheetMechanical(stats, mechanical)`. Then the draft `hit_points_current` is applied, clamped to the maximum.
    5. `extensions.character_sheet = sheet.toJson()`, keeping the other extension keys (as `_writeStory` does).
  - With the original having a sheet but the draft having none (removed): delete `extensions.character_sheet`, and leave `extensions` absent if it ends empty and was absent before.
- `_resolves`: a diagnostic on `character.extensions.*` resolves when `extensions` changed (existing behaviour, unchanged).
- A builder-side override helper: `CharacterSheet withOverride(CharacterSheet s, String stat, int? value, int derived, {String reason = '', required String now})` in `character_sheet.dart` (engine). The builder page uses it for saves, skills, spell DC and spell attack. It appends the history record the same way.

#### 3. Tests

**File**: `client/test/character_sheet_editor_test.dart` (new), and additions to `client/test/character_card_editor_test.dart`
- **Compatibility (must hold):**
  - For each card in `fixtures/character_cards/*.expected.json` and a hand-made legacy card with `mechanical.inventory: ['rope']`, `resources: {'gold': 5}` and `extensions: {'story': {...}}`: opening an editor (rules and narrative), editing the description and saving gives the same JSON as on `main`, with only the description changed. No `character_sheet` key appears.
  - A narrative editor on a card that has a sheet: `sheet` is null, save keeps `extensions.character_sheet` and `mechanical` byte-identical.
  - A card with an invalid `extensions.character_sheet` (for example `{"class": 5}`): it loads, `sheet` is null, save keeps the invalid value untouched, and no exception is thrown.
- `applySheet` then `save`:
  - `mechanical` holds the derived values;
  - `extensions.character_sheet` validates;
  - `MechanicalState.validate(mechanical)` and `Character.validate(character)` pass;
  - other extensions are kept;
  - existing `conditions` and `languages` are kept.
- Overrides:
  - Editing AC to 20 and saving records one override (derived, value, created_at from the injected clock).
  - Setting it back to the derived value removes the override and records `value: null`.
  - A blank AC reverts to the derived value.
  - Saving twice with no change adds no record.
- `removeSheet` then `save` deletes the key, and the numbers stay.
- `isDirty` is true after `applySheet` and false after `undo`. `reload` restores the original sheet.

### Success Criteria

#### Automated Verification
- [x] `cd client && flutter test test/character_sheet_editor_test.dart test/character_card_editor_test.dart test/narrative_characters_test.dart test/narrative_campaign_characters_test.dart test/card_fixtures_test.dart test/upgrade_fixtures_test.dart` passes.
- [x] `pwsh -NoProfile -File tools/check.ps1` passes.

#### Manual Verification
- [ ] None beyond Phase 4's UI checks.

---

## Phase 4: Builder UI and editor view

### Overview

A builder page for the choices, and editor view changes that show the sheet. The logic lives in a `ChangeNotifier` controller.

### Changes Required

#### 1. Builder controller

**File**: `client/lib/services/characters/character_sheet_builder.dart` (new)
- `class CharacterSheetBuilder extends ChangeNotifier`, constructed with `SrdRules rules`, an optional `CharacterSheet? initial`, an optional `MechanicalState? existing` (to seed ability scores and other proficiencies from a card without a sheet), `int Function() seed` (default time-based), and `String Function() now`.
- Defaults for a new sheet: the first class alphabetically, level from `existing.level` or 1, the first species and background, the standard array assigned in the class's `primary_abilities` order, no skills, no equipment option, and `ability_method` set to `standard_array`. When `existing.ability_scores` is set, the method is `manual` and those are the base scores.
- Setters:
  - `setClass`: resets skills, the equipment option and spells, and sets the subclass for level ≥ 3.
  - `setLevel(1..20)`: sets or clears the subclass and trims spells that are now over the limits.
  - `setSpecies`, `setSpeciesDetail`, `setBackground` (resets bonuses and the background option).
  - `setBackgroundBonuses(map)`.
  - `setMethod(m)`: standard array resets to an unassigned array; point buy sets all to 8; rolled rolls 6 sets with `PyRandom(seed())`, keeps the top three of each, and assigns them in order; manual keeps the current scores.
  - `assignScore(ability, value)` (array and rolled: swap with the ability that holds the value). `setPointBuyScore(ability, value)`. `reroll()`.
  - `setImprovement(ability, points)`.
  - `toggleSkill(key)` (class choices only; background and species fixed skills are always on). `setKeenSenses(key)` for Elf. `setSkillfulSkill(key)` for Human.
  - `chooseClassEquipment(label)` and `chooseBackgroundEquipment(label)` rebuild `equipment` and `gold` from the options, auto-equip the first armor and shield, and keep non-option items the player added. `toggleEquipped(index)`, `addItem(name or key, qty)`, `removeItem(index)`.
  - `toggleSpell(key)`.
  - `override(stat, value, {reason})` uses `withOverride`.
- Getters: `sheet`, `stats` (`deriveSheet`), `problems` (`checkSheet`), `pointsLeft`, `cantripsLeft`, `preparedLeft`, `availableSpells(level)`, `skillChoicesLeft`, `isComplete` (no problems).

#### 2. Builder page

**File**: `client/lib/screens/character_sheet_builder_page.dart` (new)
- `CharacterSheetBuilderPage({required SrdRules rules, CharacterSheet? initial, MechanicalState? existing})` returns `Navigator.pop(context, CharacterSheet)`, or null on Cancel.
- Layout: `OpenBook.pages`, as `CharacterSetupPage` uses, with the storybook theme (`docs/design/storybook-theme.md`, `StorybookSpacing`).
- Left page sections, each with a `_Heading`:
  1. **Class and level**: class dropdown, level dropdown 1..20, and the subclass shown as text ("Subclass at level 3: Evoker").
  2. **Species**: dropdown, a "Lineage or ancestry" text field, and the speed and size shown.
  3. **Background**: dropdown, a bonus pattern toggle (+2/+1 or +1/+1/+1), and ability choosers limited to its three abilities. Shows the origin feat, skills and tool.
  4. **Ability scores**: a method `SegmentedButton` (Standard array, Point buy, Roll 4d6, Type in); per-ability controls (dropdown of the remaining values, point-buy steppers with "N points left", rolled sets shown with the dropped die, number fields for Type in); improvement steppers when ASI points exist; final scores and modifiers.
  5. **Skills**: checkboxes from the class list with "Choose N". Background skills are shown checked and disabled. An Elf or Human extra choice when it applies.
  6. **Equipment**: class option radio (A/B/C, with each option's items and GP), background option radio, an item list with Equipped switches and Remove, and an "Add item" autocomplete over the SRD items or free text.
  7. **Spells** (casters only): cantrips and prepared spells counters, and a list filtered to the class and the allowed levels, grouped by level, with a name filter field. It shows name, level and school only.
- Right page: **Character sheet review**. It shows proficiency bonus, initiative, AC, HP, hit dice, speed, saves, skills, spell DC and attack, slots by level, features by level, proficiencies and inventory. Each overridable value has an edit `IconButton` (tooltip "Override") that opens a dialog with a number field, a reason field, and **Use derived value** / **Save override**. An overridden value shows "(overridden; derived N)". The problems from `checkSheet` are listed, with `ErrorText`.
- Footer: **Use this sheet** (enabled when `isComplete`) and **Cancel**.
- Text says "fifth edition" or "SRD 5.2.1". Never "D&D". Spell and feature text is never shown, because it is not bundled.

#### 3. Editor view and setup page

**File**: `client/lib/screens/character_card_editor_view.dart`
**Changes**:
- `_EditorForm` in rules mode, above Mechanics, adds a **Character sheet** heading:
  - With no sheet: "Build a fifth edition character sheet from the SRD 5.2.1 rules, or fill in the numbers below by hand." and a **Build character sheet** button (key `build-sheet`).
  - With a sheet: a one-line summary ("Level 3 Elf Wizard (Evoker), Sage"), **Edit character sheet** (key `edit-sheet`), and **Remove sheet** (key `remove-sheet`, with a confirm dialog "The numbers stay; the sheet's choices are removed.").
  - The button callback comes from a new optional `onBuildSheet` parameter on `CharacterCardEditorView.form`. When it is null (no rules available, or tests), the section is hidden.
- Sheet-driven fields (`editor.isSheetDriven(field)`) render with `enabled: false` and helper "Set by the character sheet". AC, maximum HP and speed get the helper "Change to override the sheet (derived N)" when the value differs from or equals the derived value.
- `_CardDetails`: add `character_sheet` to the keys skipped in `_preserved` (the form shows it) and add `skills`, `saving_throws`, `proficiencies`, `inventory` and `resources` to a read-only "From the character sheet" list when a sheet exists. Unchanged when there is none.

**File**: `client/lib/screens/character_setup_page.dart`
**Changes**:
- A new optional `SrdRulesLoader? rulesLoader` (default `SrdRulesLoader.shared`).
- In rules mode, load the rules in `initState` (catching errors into `_rulesError`, which shows "Could not load the SRD rules data." in place of the button). Pass the rules to the editor: construct the editor lazily after the rules load, or add `editor.rules = …` as a setter that re-derives. The setter is simpler; use it.
- `_buildSheet()` pushes `CharacterSheetBuilderPage(rules, initial: _editor.sheet, existing: current mechanical)`, then calls `_editor.applySheet(result)` when the result is non-null.
- Narrative mode: no loader call, no button.

#### 4. Tests

**File**: `client/test/character_sheet_builder_test.dart` (new; controller unit tests)
- Changing class resets skills and spells. The level-3 subclass appears and goes away again. Point buy refuses over-budget steps. Standard array swap. Roll with a fixed seed gives known sets. Background bonus shapes. Choosing equipment option A fills items, equips armor, and the derived AC changes. Spell limits. `isComplete` for a valid Level 1 fighter. Overrides append history.

**File**: `client/test/character_sheet_builder_page_test.dart` (new; widget tests with rules loaded from file)
- Build a level 1 fighter through the UI: pick the class, assign the array, check two skills, choose equipment A, press **Use this sheet**, and the page pops a sheet whose `checkSheet` is empty.
- The Override dialog sets AC, and the review shows "(overridden; derived …)".
- A caster shows the Spells section; a fighter does not.

**File**: additions to `client/test/character_onboarding_test.dart` or a new `client/test/character_setup_sheet_test.dart`
- In a rules campaign the setup page shows **Build character sheet**. After a stubbed builder result (inject a `rulesLoader` reading from file, and drive the real builder or push a fake route), attaching saves a character whose `extensions.character_sheet` validates and whose `mechanical` holds the derived values.
- In a narrative campaign there is no such button (`find.byKey(Key('build-sheet'))` finds nothing) and the existing narrative tests are unchanged.

### Success Criteria

#### Automated Verification
- [x] `cd client && flutter test test/character_sheet_builder_test.dart test/character_sheet_builder_page_test.dart test/character_setup_sheet_test.dart test/character_onboarding_test.dart` passes.
- [x] `pwsh -NoProfile -File tools/check.ps1` passes.

#### Manual Verification
- [ ] On desktop, create a rules campaign and build a level 1 character for each ability method. The review numbers match a hand calculation.
- [ ] Build a level 11 wizard: spell lists are limited to level ≤ 6 and slots show 4/3/3/3/2/1.
- [ ] Override AC in the builder, then change HP maximum in the editor. Both show as overridden after reopening the character.
- [ ] A narrative campaign's character page shows no sheet controls. Editing a pre-existing character from an older campaign works unchanged.
- [ ] The layout works on a narrow (phone-width) window: one page, details after the form.

---

## Phase 5: Engine use: proficiency in checks, identity in the prompt

### Overview

Minimal, justified engine use. A rolled check counts proficiency that the sheet records. The prompt names who the character is. No new proposal types, and nothing changes for characters without a sheet. This stays within ADR-004 (narrative checks), because the roll already supports proficiency.

### Changes Required

#### 1. Check request

**File**: `client/lib/engine/src/check_decision.dart`
**Changes**:
- `checkRequest` gains optional `CharacterSheet? sheet` and `int? proficiencyBonus`.
- When `sheet != null` and `proficiencyBonus != null`:
  - `skill` kind: proficient when the normalized `decision.skill` is in `sheet.skill_proficiencies`. Normalizing means lower case, trimmed, and spaces, hyphens and underscores folded to `-`, so `Sleight of Hand` becomes `sleight-of-hand`. Use the rules' skill key form, so the normalizer must produce the same form as the asset keys; verify `animal-handling` and `sleight-of-hand` in the asset.
  - `saving_throw` kind: proficient when `decision.ability` is in `sheet.saving_throw_proficiencies`.
  - `ability` kind: never proficient.
  - Then set `'proficient': true, 'proficiency_bonus': proficiencyBonus`.
- Otherwise the request is exactly as today.
- Doc comment update.

**File**: `client/lib/services/turns/device_turn_engine.dart`
**Changes**: in `decideCheck`, read `characterSheetOf(await _store.character(campaign.userCharacterId))` inside the existing `try`, and pass `sheet` and `state.proficiencyBonus` (from `_mechanicalState`) to `checkRequest`. Update the doc comment at `:247-253`.

#### 2. Prompt identity

**File**: `client/lib/engine/src/turn_mechanics.dart`
**Changes**:
- `MechanicalCharacter` gains an optional `String? identity` (kept by `withState`). `summary` is unchanged. `mechanicsInstructions` writes `- Name (the player character): <identity>; <summary>` when `identity` is non-empty, and the old line otherwise.
- `String sheetIdentity(CharacterSheet sheet)` in `character_sheet.dart` returns e.g. `level 3 elf wizard (Evoker)`. It is formatted from the keys alone: class and species keys with hyphens turned into spaces, and the subclass key in title case. So the turn engine needs no rules asset.

**File**: `client/lib/services/turns/device_turn_engine.dart`
**Changes**: `_mechanicalCharacter` sets `identity: sheetIdentity(...)` from `characterSheetOf(await _store.character(character.id))` when a sheet exists.

#### 3. Tests

- `client/test/narrative_checks_test.dart` (additions):
  - With a sheet proficient in Stealth and `proficiency_bonus: 3`, a skill check named "Stealth" has `proficient: true` and a breakdown proficiency of 3, and `describeCheck` shows "proficiency +3".
  - A non-proficient skill and an ability check add nothing.
  - A saving throw on a class save adds the bonus.
  - A character with no sheet gives the same request as today.
  - Narrative campaigns still roll nothing.
- `client/test/engine/turn_mechanics_test.dart` (or the existing mechanics prompt test file; find it with `grep -l mechanicsInstructions client/test`):
  - the line with identity;
  - the line without identity is byte-identical to today's.
- `client/test/device_turn_engine_test.dart`: a rules campaign whose player card has a sheet. The prompt's mechanics block includes the identity.

### Success Criteria

#### Automated Verification
- [x] `cd client && flutter test test/narrative_checks_test.dart test/device_turn_engine_test.dart test/hit_points_test.dart test/engine` passes.
- [x] `git diff --stat fixtures/` is still empty.
- [x] `pwsh -NoProfile -File tools/check.ps1` passes.

#### Manual Verification
- [ ] Play a turn with a sheet character proficient in Stealth and sneak. The check line shows the proficiency term.

---

## Phase 6: Documentation

### Changes Required

**File**: `docs/architecture/srd-data-sources.md` (new; the research note the acceptance criteria ask for)
- A comparison table of the sources: 5e-bits/5e-srd-api 2024, Open5e v2 `srd-2024`, foundryvtt/dnd5e `packs/_source/*24`, SRD Markdown sites, OrcPub, and Dart packages. Columns: license (code and content), format, SRD 5.2.1 coverage, maintenance. Take it from the research doc's External §1.
- Builder data models compared in a short paragraph (Foundry advancements against 5e-bits flat levels), and why the flat per-level table was chosen.
- The licensing findings and the verbatim attribution.
- The decision, linking ADR-012.

**File**: `docs/decisions/ADR-012-srd-character-sheets.md` (new; `# ADR-012: Fifth-Edition Character Sheets from SRD 5.2.1`, `## Status` Accepted (2026-12-10), `## Context`, `## Decision`, `## Consequences`, in the ADR-011 style). Decisions:
1. **Dataset**: SRD 5.2.1 only. Converted from Open5e `srd-2024` (CC-BY-4.0), cross-checked against 5e-bits, by `tools/srd/convert_srd.py`. The generated asset is committed. Attribution goes in the credits page and `CREDITS.md`.
2. **Trimmed content**: names and numbers only. No spell or feature text.
3. **Data model**: the sheet is a device-only engine model at `character.extensions.character_sheet`. Derived values are written into the existing `MechanicalState` fields. No parity model, fixture or database schema change.
4. **Overrides**: kept and audited in the sheet (`overrides`, `override_history`), not in `MechanicalState.audit_history`, because `MechanicalChangeType` is also the list of changes the model may propose.
5. **What is modelled**: the derivation rules list from Phase 2, and the "not modelled" list.
6. **Engine use**: proficiency in checks and an identity line in the prompt, within ADR-004. No slot spending.
7. **Compatibility**: cards without a sheet are unchanged; narrative mode ignores sheets; an unreadable sheet is kept as data and ignored.
8. **Branding**: "fifth edition" and "SRD 5.2.1" only.

**File**: `docs/architecture/data-model.md`
**Changes**: after the device database table, add a short `## Character sheets` section. It says the `characters` payload may hold `extensions.character_sheet` (fields as in Phase 2, see ADR-012), that the derived values live in `mechanical` as before, and that no table or schema version changed.

**File**: `docs/platform-support.md`
**Changes**: in the checks section (`:148-160`), state that a rules-campaign check adds the proficiency bonus for a skill or save that the character sheet marks proficient. Advantage and conditions are still not used.

**File**: `docs/architecture/domain-contracts.md`
**Changes**: one sentence at `:34-35`, saying that D&D-compatible mechanics may come from an SRD 5.2.1 character sheet (ADR-012). Reword to "fifth-edition-compatible".

**File**: `CREDITS.md` (done in Phase 1; check it here).

### Success Criteria

#### Automated Verification
- [x] `pwsh -NoProfile -File tools/check.ps1` passes (final, whole tree).
- [x] `git status` shows no changes under `fixtures/`.

#### Manual Verification
- [ ] ADR-012 and the research note read correctly and link each other, the issue, and `CREDITS.md`.

---

## Testing Strategy

### Unit Tests
- Data integrity of the asset (counts, tables, references, the no-spell-text guard, the size budget).
- The sheet schema and `checkSheet` rules. Ability generation. Derivation worked examples for each class family (full, half, pact, none). Unarmored defense variants. Overrides.
- Editor compatibility: no-sheet cards and narrative editors give unchanged JSON, and invalid sheets are tolerated.
- Builder controller behaviour.
- Check proficiency and the prompt identity, with and without a sheet.

### Integration Tests
- A widget test of the setup page in a rules campaign, building and attaching a sheet character.
- `device_turn_engine_test` with a sheet character: the prompt identity and the check proficiency.
- The existing `upgrade_fixtures_test`, `card_fixtures_test`, `schema_parity_test` and `parity_test` stay green with untouched fixtures.

### Manual Testing Steps
1. Credits page shows the SRD 5.2.1 attribution.
2. Build a level 1 character with each ability method; compare the numbers by hand.
3. Build a level 11 wizard and a level 5 warlock; check slots and spell levels.
4. Override AC and HP. Reopen the character and confirm the overrides and their history in the preserved details.
5. Open an older campaign's character in the editor and save it without changes. The payload is unchanged.
6. Narrative campaign: no sheet controls.
7. Play a stealth turn with a proficient rogue. The proficiency term shows.

## Performance Considerations

- The asset is decoded once per app run (`SrdRulesLoader.shared` caches it), and only when a rules-campaign setup page opens. At under 400 KiB, decoding takes milliseconds.
- `deriveSheet` is cheap and runs on each builder change.
- The turn engine never loads the asset. The identity and the proficiency use only the sheet and the mechanical state.

## Migration Notes

- No database migration and no bundle format change. A sheet travels inside the character payload, which bundles already carry as JSON.
- Old cards have no `character_sheet` key and are untouched until the player builds a sheet.
- A per-campaign `mechanical_states` row, once written, keeps its own copy, as today. Building a sheet for a character already hurt in a campaign does not reset that campaign's state. This is documented in ADR-012's consequences.
- Rollback: an older build ignores `extensions.character_sheet` (it is free-form data) and reads the derived numbers in `mechanical` as ordinary values.

## Decisions Made Autonomously

1. **Dataset source and license (research OQ 1).**
   - Question: build from the 5e-bits 2024 JSON (most structured, but its README says OGL 1.0a), or from an explicitly CC-BY-4.0 source?
   - Choice: convert from Open5e v2 document `srd-2024`, whose API record lists the license `cc-by-40`. It provides per-level features, proficiency, slot, cantrip and prepared columns, saves, hit dice, species traits, typed background benefits, armor and weapon stats, and 339 spell records. 5e-bits 2024 is used only as an automated cross-check in the script; nothing from it is written to the asset. Foundry was not used.
   - Rationale: every bundled value is traceable to a source that states CC-BY-4.0. Open5e covers all fields we need; only skill choices and starting equipment need parsing from its core-traits table. Foundry's advancement YAML is harder to convert and its packs' SRD-only status is unverified.
   - Revisit if: Open5e's data turns out wrong in places the cross-check flags, or the API goes away. Then switch the script to Foundry's `*24` packs; the asset format stays.

2. **Conversion tooling.**
   - Question: which language, and committed output or build-time generation?
   - Choice: a Python 3 standard-library script at `tools/srd/convert_srd.py`, matching `tools/art/*.py`. Its output (`client/assets/srd/srd-5.2.1.json`) is committed. Builds and tests never touch the network.
   - Rationale: reproducible and reviewable, with offline builds (ADR-010). `check.ps1` stays network-free.
   - Revisit if: the team wants the toolchain in Dart only. Port the script to `client/tool/`.

3. **Where new sheet data lives (research OQ 2).**
   - Question: typed fields on `MechanicalState` (parity fixture changes), or a device-only home?
   - Choice: a device-only engine model `CharacterSheet` stored at `character.extensions.character_sheet`. Derived numbers are written into the existing `MechanicalState` fields. No parity model, fixture, `engineSchemas` entry or database migration changes.
   - Rationale: adding a field to `MechanicalState` changes every dumped state in the frozen `models.json`, `engines.json`, `turns.json` and `coercion.json` (60 places). This follows the `extensions.story` precedent and ADR-011's device-only models. Old builds read the new cards fine.
   - Revisit if: other engine code (combat, slot spending) needs typed access to class or spells in campaign state. Then add a device-only table or a MechanicalState v2 with a deliberate fixture update.

4. **Structured inventory (research OQ 3).**
   - Question: should `inventory` become structured?
   - Choice: no. Structured items (`item` key, name, quantity, equipped) live in the sheet's `equipment` plus `gold`. `mechanical.inventory` stays a list of strings, rewritten from the sheet as `Name`, `Name (x20)` and `<n> GP`. On first build, a card's existing inventory strings are kept as name-only sheet items.
   - Rationale: imports and old cards produce string inventories, and the parity schema stays as it is.
   - Revisit if: play needs to consume items. Then make the engine read the sheet's equipment.

5. **Override audit (research OQ 4).**
   - Question: add an `override` change type to `MechanicalChangeRecord`?
   - Choice: no. Overrides are kept in `sheet.overrides` (stat path to value) and audited in `sheet.override_history` (stat, derived, value or null for "removed", source `player`, reason, created_at).
   - Rationale: `MechanicalChangeType.values` is also the LLM's allowed proposal list (`turn_mechanics.dart:223`). Adding `override` would let the model propose overrides, and it would change a parity enum.
   - Revisit if: the owner wants overrides in the per-campaign mechanical audit. Then add a device-only record list, not the parity enum.

6. **Overridable values.**
   - Question: which derived values can be overridden, and where?
   - Choice: AC, maximum HP and speed (in both the builder and the editor's Mechanics fields), and each saving throw, each skill, spell save DC and spell attack bonus (in the builder review). Level, proficiency bonus, hit dice and ability scores are sheet-driven and read-only in the editor; they change through the builder.
   - Rationale: these are the values the issue lists. Proficiency and hit dice follow from level, and ability scores have their own generation rules.
   - Revisit if: players need to override proficiency or hit dice. Add them to `overridableStats`.

7. **How much engine change (research OQ 5).**
   - Question: should checks and the prompt use the new fields now?
   - Choice: minimal. `checkRequest` sets `proficient` and `proficiency_bonus` for a skill or save the sheet marks proficient, and the prompt's mechanics line gains an identity (`level 3 elf wizard (Evoker)`). Spell slots are written to `resources` as `spell_slots_<n>` but are not put in the prompt and are not spent. There is no advantage, no condition effects and no new proposal types.
   - Rationale: the roll already supports proficiency (`rules.dart`), so this is a few lines and stays within ADR-004's "narrative checks". Telling the model about slots it cannot spend would invite unenforced slot narration.
   - Revisit if: a later issue adds slot spending or combat. Then add a slot-spend proposal and list slots in the prompt.

8. **Feats, Metamagic and Invocations (research OQ 6).**
   - Question: bundle and make them selectable?
   - Choice: bundle the 17 feats as `{key, name, category}` only. The background's origin feat is shown by name. ASI levels give 2 points each, spent on ability scores (cap 20). Epic Boons, Fighting Styles, Metamagic, Eldritch Invocations, Weapon Mastery and Expertise are not chosen or modelled. Metamagic and Invocation options are not bundled.
   - Rationale: they are not in #406's dataset list and have open-ended effects. The override covers any number they change.
   - Revisit if: players ask for feat selection. Add `feats` to the sheet and effects to derivation.

9. **Two "background" fields (research OQ 7).**
   - Question: how to tell the narrative story background from the fifth-edition background?
   - Choice: both stay. The story field keeps the label "Background" in narrative mode (unchanged). The sheet's choice is shown as "Background" inside the Character sheet builder and as e.g. ", Sage" in the sheet summary line. They are stored apart (`extensions.story.background` against `extensions.character_sheet.background`).
   - Rationale: the two never appear on the same form. Narrative mode hides the sheet, and rules mode hides story extras.
   - Revisit if: rules mode later shows story extras. Then relabel the story one "Backstory".

10. **Spell count (research OQ 8).**
    - Question: 339 or 336 spells?
    - Choice: 339. The script asserts 339 from Open5e, and the cross-check requires 5e-bits to agree name by name.
    - Rationale: two independent structured sources agree, and the 336 figure is from a secondary article.
    - Revisit if: a check against the PDF's spell chapter shows otherwise. Then fix the assertion and the test count.

11. **Bundle trimming (research OQ 9).**
    - Question: how much to bundle?
    - Choice: one trimmed file, `client/assets/srd/srd-5.2.1.json`, with names and numbers only. There is no spell text and no feature, trait or item descriptions. Monsters and magic items are excluded. Size budget: 400 KiB, enforced by a test.
    - Rationale: this matches the spell decision, keeps the app small, and gives the asset no prose to keep in sync.
    - Revisit if: feature descriptions are wanted in the review. They are CC-BY and allowed, so add them to the script and raise the budget.

12. **Subclass handling.**
    - Question: how is the subclass chosen?
    - Choice: the SRD has exactly one subclass per class, so it is set automatically from level 3 and cleared below 3. The sheet's check enforces this.
    - Rationale: there is nothing to choose.
    - Revisit if: non-SRD content is ever added. It is not planned, and the license would not allow it.

13. **Species sub-choices.**
    - Question: model Elf lineages, Dragonborn ancestries and the like?
    - Choice: they are recorded as free text (`species_detail`) with no mechanical effect. The modelled species effects are speed, size, Dwarven Toughness (+1 HP per level), Human Skillful (+1 skill) and Elf Keen Senses (one of Insight, Perception or Survival).
    - Rationale: lineage effects are mostly spells and resistances that nothing reads. Wood Elf speed 35 can be overridden.
    - Revisit if: more of them need modelling. Add a parsed lineage table.

14. **Modelled class effects.**
    - Question: which class features change derived numbers?
    - Choice: Barbarian Unarmored Defense (10+DEX+CON, shield allowed), Monk Unarmored Defense (10+DEX+WIS, no armor or shield), and Draconic Sorcery at level 3 or higher (+level HP, unarmored AC 10+DEX+CHA). Speed bonuses (Monk, Barbarian Fast Movement), Expertise and Jack of All Trades are not modelled.
    - Rationale: these three change AC or HP at creation in common builds. The rest are covered by overrides, which keeps derivation small and testable.
    - Revisit if: player feedback shows frequent overrides of the same value.

15. **Hit points above level 1.**
    - Question: roll or average?
    - Choice: the fixed average (`die/2+1`) plus CON per level, at least 1 per level.
    - Rationale: it is deterministic and is the SRD's fixed-value option. A player who rolled overrides maximum HP.
    - Revisit if: players want rolled HP. Add a method and keep the rolls in the sheet.

16. **Starting equipment parsing.**
    - Question: how to get structured options from Open5e's text table?
    - Choice: the script parses "(A) …; (B) …; or (C) N GP" into items with quantities, matched to item keys by name. Unmatched names (packs, foci) are kept as name-only items, and the script prints them for review.
    - Rationale: this keeps a single CC-BY source and loses nothing. Name-only items still reach the inventory.
    - Revisit if: there are too many unmatched names. Add a name-alias table to the script.

17. **Languages and other proficiencies.**
    - Question: should the sheet derive languages?
    - Choice: no. `mechanical.languages` is left as it is. Proficiencies are derived (class weapon, armor and tool strings, plus the background tool), plus `other_proficiencies` seeded from the card's existing list.
    - Rationale: 2024 languages are a free choice. Existing card data must not be lost.
    - Revisit if: a language picker is wanted.

18. **Multiclassing, spell preparation nuances and spellbooks.**
    - Question: support them?
    - Choice: one class only. A caster chooses cantrips and prepared spells up to the level row's counts, from its class list, no higher than its highest slot level. There is no separate wizard spellbook and no domain or oath always-prepared lists.
    - Rationale: keeps scope proportionate. The data allows adding these later.
    - Revisit if: multiclass is requested. That needs a list of classes in the sheet and the multiclass slot table.

19. **Imported sheets.**
    - Question: should card import read sheets from other formats, or AzeRPG sheets nested by import?
    - Choice: no new import mapping. A character whose `extensions.character_sheet` validates is used. Anything else is kept as preserved data, as today. A re-imported JSON card's own `extensions` lands under `extensions.extensions` and is not read as a sheet.
    - Rationale: #406 requires that imports keep working, not that they gain sheets.
    - Revisit if: users export and import sheet characters. Then map `extensions.character_sheet` in `local_card_parser.dart`.

20. **UI structure.**
    - Question: inline sheet fields in the editor, or a separate builder?
    - Choice: a separate `CharacterSheetBuilderPage` (OpenBook pages: choices on the left, review on the right), with logic in a `CharacterSheetBuilder` ChangeNotifier. The editor gets a Character sheet section with Build, Edit and Remove. The form's sheet-driven fields become read-only.
    - Rationale: the existing editor form is already long. A controller is unit-testable, and widgets stay thin.
    - Revisit if: usability testing prefers a stepper. The controller is reusable.

21. **Randomness for 4d6.**
    - Question: which random source?
    - Choice: the engine's `PyRandom` with a seed from the controller (time-based in the app, fixed in tests). The rolled sets are stored in the sheet (`rolled_sets`), so the result can be checked.
    - Rationale: deterministic tests, and a record of the roll.
    - Revisit if: there are concerns about tampering. The rolls are player-side and stored for honesty only.

22. **Naming and trademarks.**
    - Question: what to call it in the UI and docs?
    - Choice: "fifth edition" and "SRD 5.2.1" only. No "D&D", WotC logos or "Compatible with D&D". The only mention of Wizards is the required attribution statement.
    - Rationale: the SRD 5.2.1 legal page forbids other attribution to Wizards and allows "compatible with fifth edition".
    - Revisit if: legal review says otherwise.

23. **Research note location and ADR number.**
    - Question: where do the note and the decision record go?
    - Choice: `docs/architecture/srd-data-sources.md` and `docs/decisions/ADR-012-srd-character-sheets.md`.
    - Rationale: there is no research folder in `docs/`. Architecture holds data-model docs, and ADR-011 is the latest ADR.
    - Revisit if: the owner prefers `docs/product/`.

24. **Parity fixtures in the acceptance criteria.**
    - Question: the issue says "schema parity fixtures are updated". What does that mean when no parity schema changes?
    - Choice: no fixture changes are needed. The plan requires `git diff fixtures/` to be empty and the parity and upgrade tests to stay green.
    - Rationale: the device-only design leaves every parity model as it is, which is the safest reading of "existing saves load unchanged".
    - Revisit if: decision 3 is reversed.

25. **The network dependency of Phase 1.**
    - Question: what if Open5e is unreachable during implementation?
    - Choice: the implementer stops and reports, and does not hand-write data.
    - Rationale: hand-typed rules data would not be traceable to the CC-BY source.
    - Revisit if: the network is blocked in the implementation environment. Then run the script on a networked machine and commit its output.

26. **SOP applicability.**
    - Question: do the Motz SOPs apply to this Flutter project?
    - Choice: the Motz SOPs (Development_Best_Practices.md, UI-Standards.md) target .NET/WPF desktop apps. This Flutter repo follows its own conventions (`tools/check.ps1`, `docs/design/storybook-theme.md`, ADRs), and the plan follows those. This is flagged as a known discrepancy.
    - Rationale: applying WPF/MVVM rules to Dart would conflict with the codebase.
    - Revisit if: the owner publishes a Flutter SOP.

## References

- Issue: https://github.com/mthous72/AzeRPG/issues/406
- Research: `thoughts/shared/research/2026-12-10-issue-406-dnd5e-character-sheets-research.md`
- Device-only engine model precedent: `client/lib/engine/src/locations.dart:9-11, 117-209`; ADR-011 decision 1
- Extensions precedent: `client/lib/engine/src/story_details.dart`, `client/lib/services/characters/character_card_editor.dart:478-499`
- Parity: `client/test/engine/schema_parity_test.dart`, `fixtures/engine/README.md`
- Checks: `client/lib/engine/src/check_decision.dart:180-194`, `client/lib/engine/src/rules.dart:19-44`, `client/lib/services/turns/device_turn_engine.dart:256-309, 765-795`
- Licenses: `client/lib/services/bundled_licenses.dart`, `client/test/bundled_licenses_test.dart`, `CREDITS.md`
- SRD 5.2.1 legal page: https://media.dndbeyond.com/compendium-images/srd/5.2/SRD_CC_v5.2.1.pdf
- Open5e: https://api.open5e.com/v2/documents/srd-2024/
- 5e-bits cross-check: https://github.com/5e-bits/5e-srd-api/tree/main/packages/5e-database/src/2024/en
