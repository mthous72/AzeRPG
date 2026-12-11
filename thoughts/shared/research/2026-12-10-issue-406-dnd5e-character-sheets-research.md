---
date: 2026-12-10T21:31:00-05:00
researcher: mhouston-motzengineering
git_commit: fa57f83b3428764c6d1ee8a732d98f925a410336
branch: feat/issue-406-dnd5e-character-sheets
repository: mthous72/AzeRPG
topic: "Issue #406: D&D 5e character sheets in character creation (SRD 5.2.1 classes, species, backgrounds, equipment, spells, derived stats)"
tags: [research, codebase, characters, mechanical-state, character-card-editor, schema-parity, card-import, credits, srd, dnd5e, licensing]
status: complete
last_updated: 2026-12-10
last_updated_by: mhouston-motzengineering
---

# Research: Issue #406, D&D 5e character sheets from SRD 5.2.1

**Date**: 2026-12-10T21:31:00-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: fa57f83b3428764c6d1ee8a732d98f925a410336
**Branch**: feat/issue-406-dnd5e-character-sheets
**Repository**: mthous72/AzeRPG

## Research Question

Issue #406 asks for full D&D 5e character sheets in Rules-campaign character creation: class, subclass, species, background, ability-score generation (standard array, point buy, 4d6 drop lowest), starting equipment, spells and derived stats. Overrides are recorded in the audit history. The data is bundled offline as SRD 5.2.1 JSON under CC-BY-4.0. Narrative characters (#287) and existing saves and imports must keep working.

The owner has already decided three things, and this research does not reopen them:
- All 20 levels are covered.
- Spells are stored as name, level, school and class lists only, with no spell text.
- The rules version is SRD 5.2.1 (2024).

This document maps the code as it is today. It also covers the external sources: open-source builders, datasets, licenses, the attribution wording and the exact SRD 5.2.1 contents.

## Summary

- **Codebase.** Character mechanics live in one schema-validated `MechanicalState` (`client/lib/engine/src/models.dart:363-421`), kept as a nullable `mechanical` field on `Character`. That state holds no class, species, background, spells or structured equipment. `inventory`, `languages` and `proficiencies` are lists of text, and `skills`, `saving_throws` and `resources` are maps of name to int.
- **Validation.** Unknown keys fail with `extra_forbidden` (`engine/src/schema.dart:709-713`); only `Character.extensions` takes free-form data. `fixtures/engine/schemas.json` freezes every engine schema, and `schema_parity_test.dart` compares the two field by field.
- **Checks.** They read only `ability_scores`, defaulting to 10 (`check_decision.dart:180-194`). They never set proficiency, advantage or other modifiers.
- **Prompts.** The prompt context carries only HP and conditions (`turn_mechanics.dart:58-92`).
- **Editor.** It edits 7 mechanics fields and 6 ability fields (`character_card_editor.dart:16-45, 111-113`). Other keys are kept and shown read-only.
- **Assets and credits.** Bundled assets are listed one file at a time in `pubspec.yaml`. The only text-asset loader is the license registration in `services/bundled_licenses.dart`, which feeds `screens/credits_page.dart`. There is no bundled-JSON loader yet, and no SRD, OGL, 5e or spell content anywhere in the repo.
- **Best data source.** The most practical machine-readable SRD 5.2.1 dataset is the 2024 English JSON in **5e-bits/5e-srd-api** (`packages/5e-database/src/2024/en/`). The standalone 5e-database repo was archived on 2026-10-02 and its data moved here. Its counts match SRD 5.2.1 exactly:
  - 12 classes and 12 subclasses
  - 287 level rows: 20 for each class, plus 47 subclass rows
  - per-level `prof_bonus`, `spellcasting.spell_slots_level_1..9`, and `class_specific` values
  - 339 spells, 9 species, 4 backgrounds and 17 feats
  - 182 equipment items: 38 weapons and 13 armor
- **Licensing gap.** The 5e-bits code is MIT, but its README still says the "underlying material is released using the Open Gaming License Version 1.0a". The 2024 files are SRD 5.2.1 material, which WotC releases under CC-BY-4.0. Open5e v2 document `srd-2024` is explicitly marked CC-BY-4.0, with the same counts, and works as a cross-check.
- **Attribution wording.** Verified from the official SRD 5.2.1 PDF (see External §2).

## Detailed Findings: Codebase

All paths are relative to the worktree root. Client code is under `client/lib`.

### 1. Engine models (`client/lib/engine/src/models.dart`)

**How schemas work**
- Models wrap normalized JSON (`EngineModel.json`, :194).
- Each schema is a field list: `_required` (:164), `_optional` (:167), `_nullable` (:170), and `_list`/`_map`, which default to empty (:173-177).
- `schemaVersion = 1` (:16). `_schemaVersion()` (:189) is an optional field that defaults to 1.

**`AbilityScores`** (:287-309) has six required ints, each 1-30.

**`MechanicalState`** (:363-421) has no `schema_version` of its own. Its fields:
- **Nullable:** `ability_scores`, `armor_class`, `hit_points_current`, `hit_points_maximum`, `level` (1-20), `proficiency_bonus` (2-6), `hit_dice` (string up to 50 characters), `speed`.
- **Maps of name to int:** `saving_throws`, `skills`, `resources`.
- **Lists of text:** `languages`, `proficiencies`, `inventory`, `conditions`.
- **Records:** `audit_history` is a list of `MechanicalChangeRecord`.
- **Checks:** an `after` check rejects current HP above maximum (:390-397).

**`MechanicalChangeRecord`** (:336). Its `change_type` is one of `damage`, `healing`, `condition_added` or `condition_removed` (:101). An "override" type does not exist.

**`Character`** (:423-456):
- It has `schema_version`, a nullable `mechanical` field (:438/456), `provenance`, and `extensions` (a map of any value).

**Retired keys.** `Character.source_document_id` and `PromptLayer.version` are silently dropped (`engine/src/schema.dart:675`).

**Unknown keys.** A missing optional key takes its default. A missing required key gives a `missing` error. Any other unknown key gives `extra_forbidden` (`schema.dart:709-713`). The only escape hatch is `extensions`.

**Check enums.** `CheckKind` (ability, skill, saving_throw) and `AdvantageState` are at :130-142. The `NarrativeCheckRequest` defaults are at :1087-1090: proficiency 0, not proficient, other modifier 0, normal roll.

### 2. Checks, rolls and mechanics

**`engine/src/check_decision.dart`**
- Model input: `checkDecisionMessages` (91-108) sends the model only the scene, the last narration and the action.
- Parsing: `parseCheckDecision` (132-173) accepts only these fixed lists:
  - `checkAbilities` (27)
  - `CheckKind.values`
  - `checkDifficulties` (19-24): 10, 15, 20 and 25
- Request: `checkRequest` (180-194) uses `ability_score = scores?.json[ability] ?? defaultAbilityScore` (10 at :37) and sets `dc` from the difficulty.
- Not read by checks: `proficient`, `proficiency_bonus`, `other_modifier` and `advantage` are never set. Skills, saves, conditions and resources on `MechanicalState` are never read.
- Seed: `checkSeed(turnId)` (198) is an FNV-1a hash, so a retried turn gets the same roll.
- Description and result: `describeCheck` is at :214 and `checkResultInstruction` at :238.

**`engine/src/rules.dart:19-44`** (the roll)
- `PyRandom(seed).randint(1,20)` is rolled once, or twice for advantage or disadvantage.
- The modifier is `floor((score-10)/2)`. Proficiency is added only if `request.proficient`.
- Success is `total >= dc`.

**`services/turns/device_turn_engine.dart`** (orchestration)
- `decideCheck` (256-309) returns null in narrative campaigns (268). It reads only `.abilityScores` (274).
- `_mechanicalState` (781-795) picks the state in this order: the stored campaign state, else the card's `mechanical` passed through `validate`, else an empty state.

**`engine/src/mechanics.dart`** is `MechanicalStateEngine`:
- It handles damage (84), heal (92), condition add (102) and condition remove (114).
- Every change needs a source and a reason (40-45). It is appended to `audit_history` (151-164).
- It never rolls dice.

`engine/src/turn_mechanics.dart` applies the LLM's `mechanical_change` proposals. Per ADR-003, the engine validates proposals and the LLM only proposes.

### 3. Play style (narrative vs rules)

- **Definition:** `engine/src/play_style.dart:9-18` defines `PlayStyle.rules` and `PlayStyle.narrative`; `narrativeInstructions` is at :21. It is device-only (:4) and has no parity fixture.
- **Storage:** the style is kept under the campaign row key `play_style` (`services/engine_campaign.dart:56-63`). `campaignPlayStyle` returns narrative only when the row says so, and rules otherwise.
- **Gates in `device_turn_engine.dart`:**
  - `isNarrative` (619)
  - `decideCheck` skips at 268
  - the prompt's `mechanics:` is empty at 175
  - `narrative:` is passed at 206
  - continuity and mechanics are skipped at 394-395
- **Other gates:** `engine/src/context.dart:335`, `services/campaigns/campaign_cast_service.dart:96` and `journal_service.dart:123`.
- **Choosing a style:** `services/campaigns/play_style_service.dart` and `screens/widgets/play_style_choice.dart`.
- **Editor:** `campaign_creation_page.dart:86` computes `narrative` for the editor.

### 4. Prompt context

- No prompt text contains `ability_scores` or `armor_class`.
- `mechanicsInstructions` (`engine/src/turn_mechanics.dart:76-92`) lists only HP and conditions, via `MechanicalCharacter.summary` (58-70).
- It is built at `device_turn_engine.dart:175-180` and joined into the engine layer at `context.dart:325`. `statusLine` is at `device_turn_engine.dart:877`.
- Ability scores reach only the check roll.

### 5. Character card editor

**`services/characters/character_card_editor.dart`**
- **`CardField`** (:16-45) has:
  - the story fields
  - `background` and `speechStyle`, the narrative "story extras"; this `background` is a story text field, not a 5e background
  - 7 mechanics fields: `level`, `armor_class`, both HP fields, `proficiency_bonus`, `speed`, `hit_dice`
  - 6 ability fields
- **Editable sets** (:111-113): narrative edits story plus story extras; rules edits story, mechanics and abilities.
- **Drafts and errors:** fields are held as draft strings. `errors` (:266) checks:
  - name length
  - int parsing, minimums and maximums
  - current HP no higher than maximum
  - all six abilities or none
- **Writing back:** `_characterFromDraft` (:432) writes `mechanical` and `ability_scores`.
  - Keys the form doesn't edit are kept (spread at :465).
  - A blank field removes its key.
  - Narrative mode leaves `mechanical` untouched (:444-448).
- **Saving:** `save()` (:341) sets `provenance.repair_status = 'repaired'`.
- **Not supported:** editing skills, saves, inventory, languages or resources.

**`screens/character_card_editor_view.dart`**
- `_EditorForm` (:176-192) shows `background` and `speechStyle` in narrative campaigns. In rules campaigns it shows the "Mechanics" and "Ability scores" number fields instead.
- `_CardDetails._preserved` (:325-343) lists the mechanical keys the form doesn't edit, read-only, as `mechanical.<key>`. They are hidden in narrative campaigns.
- `_editedMechanics` (:301) names the keys the form edits.

**`screens/character_setup_page.dart`** (:31, 57, 70-71, 159, 243) takes a `narrative` flag and passes it to the editor.

**`services/characters/character_card.dart`**
- `CharacterCard` holds `{character, diagnostics, extra}`, and extra top-level keys are preserved (:106-118).
- `character['mechanical']` is a raw map.
- `CardDiagnostic.isMechanical` (:77) is based on the path. `DiagnosticCode` is at :27.

### 6. Card import (`services/card_import/local_card_parser.dart`)

- **Source keys:** `_mechanicalKeys` (:55) are `mechanical`, `stats` and `system`.
- **JSON:** `_jsonMechanical` (:451) applies `_statAliases` and `_integer` coercion.
- **Validation:** `_validated` (:494) checks level, AC, HP, speed and current HP no higher than maximum. It does not check `proficiency_bonus`.
- **Markdown:** `_markdownMechanical` (:303) uses `_markdownStats` and `_abilities`.
- **Bad abilities:** an incomplete or out-of-range ability set produces a diagnostic and is dropped.
- **Output:** only the normalized numeric keys and `ability_scores` are produced.
- **Other sections:** unknown Markdown sections go to `extensions.markdown_sections` (:239).
- **Card:** `_card` (:359) adds an id and provenance.

### 7. Schema parity

- `fixtures/engine/schemas.json` is frozen. `MechanicalState` is at :209 and `Character` at :297.
- `client/test/engine/schema_parity_test.dart` compares each engine schema against the fixture (:67-94):
  - each field's name, `describe()` type, and required or default status
  - `retired` keys
  - `checks`
- It also pins the set of device-only IDs (`_deviceIds`, :24).
- Any field added to `models.dart` therefore needs a matching fixture entry, unless it lives somewhere device-only, the way `play_style` lives on the campaign row or free-form data lives in `extensions`.

### 8. Persistence and migrations

- `LocalDatabase.schemaVersion = 6` (`services/.../local_database_io.dart:98`).
- Migrations are `onUpgrade` blocks keyed on `oldVersion` (:42-69). `onDowngrade` throws `LocalDatabaseNewerException` (:70).
- The `characters` table (:27) has `id`, `payload` (JSON text) and `updated_at`.
- The engine tables are created at :108-115.
- `mechanical_states`:
  - It is `EngineTables.mechanicalStates` (`local_database_api.dart:77`).
  - Its row id is `campaignId:characterId`, and the payload holds a `state` key (`engine_state_store.dart:129-130`).
  - Reading it calls `MechanicalState.validate`.
  - Per data-model.md:39 it is first written by the first turn that changes HP or conditions. Until then the card holds the starting state.
- Campaign bundles include `mechanical_states` (`portable/campaign_bundle.dart:254, 330`).

### 9. Credits, licenses and assets

- **`CREDITS.md`** has Fonts (SIL OFL) and Art sections, and a note pointing to Tools > Credits and licenses.
- **Asset files:** `client/assets/credits/art.txt`, plus an `OFL.txt` in each of the two folders under `client/assets/fonts/`.
- **License registration:** `services/bundled_licenses.dart`:
  - `bundledLicenses` list (:13-20)
  - `registerBundledLicenses` (:24-32) calls `rootBundle.loadString` (:26-29) and `LicenseRegistry.addLicense`
  - `main.dart:26` calls it
- **Credits screen:** `screens/credits_page.dart:55-57` reads `LicenseRegistry.licenses`. Lines 71-79 put the bundled entries first.
- **Test:** `test/bundled_licenses_test.dart` checks that every bundled license is registered.
- **`client/pubspec.yaml:36-73`** lists each asset file by name, not whole folders. The credits asset is at :40 and the fonts at :77-85.
- **JSON loading:** there is no bundled-JSON loader. The only `loadString` call is `bundled_licenses.dart:29`. `jsonDecode` is used for stored and network data, for example `services/openrouter_model_catalog.dart:34`.

### 10. Local gate (`tools/check.ps1`)

- The default run (:148-196) runs these in `client/`:
  1. `flutter pub get`
  2. `dart format --output=none --set-exit-if-changed .`
  3. `flutter analyze`
  4. `flutter test --reporter failures-only`
- During tests, APPDATA and XDG_DATA_HOME point to a temp stand-in folder that holds decoy files (:157-187). The step fails if a test touched a decoy.
- A passing run writes a stamp of the tree hash (:193-195) for the pre-push hook.
- `-Release` adds the platform builds.
- Run it with `pwsh -NoProfile -File tools/check.ps1`.

## Architecture Documentation (relevant ADRs and docs)

**ADRs.** They live at `docs/decisions/ADR-NNN-kebab-title.md`, and the highest is **ADR-011** (locations and map). Each has `# ADR-NNN: Title`, `## Status`, `## Decision` and `## Consequences`, plus dated `## Amendment:` sections. There is no template file. The ADR that #406's acceptance criteria call for would be ADR-012.

**ADR-003** (llm-authority)
- The engine owns mechanical resolution and the authoritative state. The LLM only proposes.
- Proposals are validated and then applied automatically. A failed proposal rejects the whole turn (:15-24).
- The engine runs on the device (:26-28).

**ADR-004** (mvp-boundaries, :9-13)
- It defers full tactical combat, multiplayer and multiple user-controlled characters.
- The first rules release is narrative checks plus basic conditions.

**ADR-005** (sillytavern-reference-boundary)
- Cards come as JSON, PNG or Markdown, and go through normalization, validation and repair (:24).
- Its licensing section covers only AGPL-3.0 SillyTavern (:26-30). It says nothing about SRD or D&D content.

**`docs/architecture/data-model.md`**
- It keeps narrative, mechanical, structural and director state apart (:6, :19).
- The schema is v6 (:28).
- `characters` holds one JSON payload per row (:34), and campaign rows carry `play_style` (:34).

**`docs/architecture/domain-contracts.md`**
- The character is "optionally with D&D-compatible mechanics and import provenance" (:34-35).
- Card normalization runs JSON, then Markdown, then PNG, then repair, then custom creation (:54-55).
- The engine validates rules (:62-63).

**`docs/platform-support.md`**
- Checks use the ability score, defaulting to 10 (:148-160).
- They do not use proficiency, advantage or conditions yet (:160).
- HP and conditions arrive as `mechanical_change` proposals (:162-185).

**Research notes in `docs/`.** There are no comparison or research notes in docs/ yet. docs/product and docs/design hold product and UI notes only.

## Detailed Findings: External

### 1. Data sources compared

| Source | License (code / content) | Format | SRD 5.2.1 coverage | Maintenance |
|---|---|---|---|---|
| **5e-bits/5e-srd-api**, `packages/5e-database/src/2024/en/` | MIT / README still says OGL 1.0a | Flat JSON, one file per type (`5e-SRD-Classes.json`, `-Levels.json`, `-Spells.json`, …) | Complete, verified by download: see below | Active monorepo, last push 2026-12-10. The old `5e-bits/5e-database` repo was **archived 2026-10-02** |
| **Open5e v2**, document `srd-2024` | Document marked **CC-BY-4.0**, WotC | REST JSON (`/v2/classes`, `/spells`, `/species`, `/backgrounds`, `/feats`, `/items`) | 339 spells, 9 species, 4 backgrounds, 17 feats, 24 class entries (12 classes + 12 subclasses). Slot tables not verified | Volunteer-run. Note: `open5e-2024` is a different, OGL document |
| **foundryvtt/dnd5e**, `packs/_source/classes24`, `spells24`, `feats24`, `origins24`, `equipment24`, … | MIT code. README: "The SRD 5.2 is licensed under the Creative Commons Attribution 4.0 International License" | YAML per document (e.g. `classes24/wizard/wizard.yml`, `evoker.yml`, `class-features/`, `subclass-features/`) | 12 class folders. Features come through Foundry "advancements", a complex schema | Very active, last commit 2026-12-10 |
| **SRD 5.2.1 Markdown** (dmdocs.vercel.app, rules.omnisgm.com/en/dnd/srd-5.2) | States CC-BY-4.0 SRD 5.2.1 | Markdown or HTML pages | Full text, not structured | Third-party sites |
| **OrcPub / Dungeon Master's Vault** (github.com/Orcpub/orcpub) | EPL-2.0 | Clojure/ClojureScript entity, template and modifier model, on Datomic | SRD 5.1-era content | Community; last activity not confirmed |
| **Dart / Flutter** | — | pub.dev `faerun`, `dnd5e` (placeholder 0.0.0), `fiveesrd` (an API client) | No Flutter character builder found | — |

**The 5e-bits 2024 dataset, verified by downloading the files to the scratchpad on 2026-12-10**
- **Record counts:**
  - Classes 12
  - Subclasses 12
  - Levels 287: 20 for each class, plus 47 subclass rows
  - Features 232
  - Spells 339
  - Species 9, plus Subspecies and Traits files
  - Backgrounds 4
  - Feats 17
  - Equipment 182, including 38 weapons and 13 armor
  - Also: Proficiencies, Skills, Languages, Conditions, Magic-Schools, Weapon-Properties, Weapon-Mastery-Properties, Magic-Items, Monsters
- **Level row:** `{index, level, prof_bonus, features[{index,name,url}], spellcasting{cantrips_known, prepared_spells, spell_slots_level_1..9}, class_specific{…}, class{index}}`. Some sample values:
  - Wizard 1 has 3 cantrips, 4 prepared spells and 2 first-level slots.
  - Wizard 20 has slots 4/3/3/3/3/2/2/1/1.
  - Warlock 5 has 2 third-level slots (Pact Magic), and its `class_specific` holds `eldritch_invocations`.
  - Paladin's `class_specific` holds `channel_divinity_charges`.
  - Barbarian has no spellcasting; its `class_specific` holds `rage_count`, `rage_damage_bonus` and `weapon_mastery`.
- **Class:** `class_levels, hit_die, index, multi_classing, name, primary_ability, proficiencies, proficiency_choices, saving_throws, starting_equipment_options, subclasses, url`.
- **Spell:** `name, level, school{name}, classes[{index}]`, plus description, components, range and so on. The text fields would be dropped to match the spell decision.
- **Weapon:** `cost, damage, two_handed_damage, mastery, properties, range, weight, equipment_categories`.
- **Armor:** `armor_class{base, dex_bonus, max_bonus}, str_minimum, stealth_disadvantage, don_time, doff_time`.
- **License caveat:** `packages/5e-database/README.md:60-63` reads: "licensed under the terms of the MIT license. The underlying material is released using the Open Gaming License Version 1.0a". That text predates the 2024 data. The 2024 content is SRD 5.2.1 material, which WotC releases only under CC-BY-4.0.

Sources:
- https://github.com/5e-bits/5e-srd-api
- https://github.com/5e-bits/5e-database (archived)
- https://raw.githubusercontent.com/5e-bits/5e-srd-api/main/packages/5e-database/src/2024/en/5e-SRD-Levels.json
- https://api.open5e.com/v2/documents/?format=json
- https://api.open5e.com/v2/spells/?document__key=srd-2024&limit=1&fields=key
- https://api.open5e.com/v2/classes/?document__key=srd-2024&limit=50&fields=key,name
- https://github.com/foundryvtt/dnd5e/tree/master/packs/_source
- https://raw.githubusercontent.com/foundryvtt/dnd5e/master/README.md
- https://raw.githubusercontent.com/foundryvtt/dnd5e/master/LICENSE.txt
- https://dmdocs.vercel.app/docs
- https://rules.omnisgm.com/en/dnd/srd-5.2/
- https://github.com/Orcpub/orcpub
- https://pub.dev/packages/fiveesrd

### 2. SRD 5.2.1 license and attribution (verified from the official PDF)

These are from the "Legal Information" page of https://media.dndbeyond.com/compendium-images/srd/5.2/SRD_CC_v5.2.1.pdf, read with `pdftotext` on 2026-12-10.

**Required attribution statement (verbatim):**

> This work includes material from the System Reference Document 5.2.1 ("SRD 5.2.1") by Wizards of the Coast LLC, available at https://www.dndbeyond.com/srd. The SRD 5.2.1 is licensed under the Creative Commons Attribution 4.0 International License, available at https://creativecommons.org/licenses/by/4.0/legalcode.

**Further terms (verbatim):**

> Please do not include any other attribution to Wizards or its parent or affiliates other than that provided above. You may, however, include a statement on your work indicating that it is "compatible with fifth edition" or "5E compatible."

The same page also notes the CC-BY-4.0 Section 5 disclaimer of warranties.

**Versions.** Per https://www.dndbeyond.com/srd:
- SRD 5.2.0 was published on 2025-04-22.
- SRD 5.2.1 (English) followed on 2025-05-01 and folds in errata.
- The page does not publish a changelog between the two.
- Foundry's README still cites "SRD 5.2" wording.

**Other official page:** https://dnd.wizards.com/resources/systems-reference-document.

### 3. Foundry dnd5e licensing

- **`LICENSE.txt`** is MIT ("Copyright 2021 Andrew Clayton"). It makes no statement about the SRD.
- **README** says:
  - "The software component of this system is distributed under the MIT license."
  - "This work includes material from the System Reference Document 5.2 ("SRD 5.2") by Wizards of the Coast …"
  - "The SRD 5.2 is licensed under the Creative Commons Attribution 4.0 International License"
  - "Images and other assets are distributed under various terms"
- **Not verified:** whether every 2024 pack entry is SRD-only.

### 4. SRD 5.2.1 contents

Verified against the PDF table of contents, the 5e-bits 2024 files and Open5e `srd-2024`.

**Classes**, with the single subclass each includes:

| Class | Subclass |
|---|---|
| Barbarian | Path of the Berserker |
| Bard | College of Lore |
| Cleric | Life Domain |
| Druid | Circle of the Land |
| Fighter | Champion |
| Monk | Warrior of the Open Hand |
| Paladin | Oath of Devotion |
| Ranger | Hunter |
| Rogue | Thief |
| Sorcerer | Draconic Sorcery |
| Warlock | Fiend Patron |
| Wizard | Evoker |

- The PDF also has per-class spell lists, plus Metamagic options and Eldritch Invocation options.
- There is no Artificer.

**Species (9):** Dragonborn, Dwarf, Elf, Gnome, Goliath, Halfling, Human, Orc, Tiefling.

**Backgrounds (4):** Acolyte, Criminal, Sage, Soldier. The PDF also has "Creating a Background" guidance in the Gameplay Toolbox.

**Feats (17):**
- **Origin:** Alert, Magic Initiate, Savage Attacker, Skilled
- **General:** Ability Score Improvement, Grappler
- **Fighting Style:** Archery, Defense, Great Weapon Fighting, Two-Weapon Fighting
- **Epic Boon:** Combat Prowess, Dimensional Travel, Fate, Irresistible Offense, Spell Recall, the Night Spirit, Truesight

**Spells:** 339, per both Open5e `srd-2024` and the 5e-bits 2024 data. Wargamer's change article says 336 (https://www.wargamer.com/dnd/srd-5-2-changes).

**Equipment:**
- Coins
- Weapons (38, with mastery properties)
- Armor (12, plus Shield = 13)
- Tools
- Adventuring Gear
- Mounts & Vehicles
- Lifestyle Expenses
- Hirelings
- Spellcasting Services
- Magic items, in their own chapter

## Code References

- `client/lib/engine/src/models.dart:287-309` - AbilityScores
- `client/lib/engine/src/models.dart:336,101` - MechanicalChangeRecord and change types
- `client/lib/engine/src/models.dart:363-421` - MechanicalState schema
- `client/lib/engine/src/models.dart:423-456` - Character (mechanical, extensions, schema_version)
- `client/lib/engine/src/schema.dart:675,709-713` - retired keys; extra_forbidden
- `client/lib/engine/src/check_decision.dart:19-37,132-194` - check lists, parsing, request building
- `client/lib/engine/src/rules.dart:19-44` - d20 roll and modifier
- `client/lib/engine/src/mechanics.dart:40-164` - MechanicalStateEngine and audit history
- `client/lib/engine/src/turn_mechanics.dart:58-92` - mechanics in the prompt (HP and conditions only)
- `client/lib/engine/src/play_style.dart:4-21` - PlayStyle
- `client/lib/services/turns/device_turn_engine.dart:175-180,256-309,619,781-795` - prompt, decideCheck, narrative gate, state source
- `client/lib/services/characters/character_card_editor.dart:16-45,111-113,266,341,432-465` - CardField, editable sets, validation, save
- `client/lib/screens/character_card_editor_view.dart:176-192,301,325-343` - form and preserved keys
- `client/lib/screens/character_setup_page.dart:31,57,70-71,159,243` - narrative flag
- `client/lib/services/characters/character_card.dart:27,77,106-118` - card wrapper
- `client/lib/services/card_import/local_card_parser.dart:55,239,303,359,451,494` - import mapping
- `fixtures/engine/schemas.json:209,297` and `client/test/engine/schema_parity_test.dart:24,67-94` - parity
- `client/lib/services/engine_campaign.dart:56-63` - play_style key
- `local_database_io.dart:27,42-70,98,108-115`, `engine_state_store.dart:129-130` - storage and migrations
- `client/lib/services/bundled_licenses.dart:13-32`, `client/lib/screens/credits_page.dart:55-79`, `client/test/bundled_licenses_test.dart` - credits
- `client/pubspec.yaml:36-85` - asset declarations
- `tools/check.ps1:148-196` - local gate

## Historical Context (from thoughts/)

- `thoughts/shared/` has no earlier research on character cards, #245 card repair, #286/#287 or the rules engine.
- Nearest docs:
  - `thoughts/shared/research/2026-12-10-issue-340-setup-flow-into-book-research.md` - character import and play style in the setup UI
  - `thoughts/shared/plans/2026-12-10-issue-340-setup-flow-into-book-plan.md`
  - `thoughts/shared/research/2026-12-10-issue-346-location-proposals-research.md` - the prompt builder reads play style; the proposal pipeline pattern
- `docs/roadmap.md:55-56` tracks #286 and #287.

## Related Research

- `thoughts/shared/research/2026-12-10-issue-340-setup-flow-into-book-research.md`
- `thoughts/shared/research/2026-12-10-issue-334-campaign-model-settings-research.md`

## Open Questions

1. **Dataset license.** The 5e-bits 2024 JSON is the most complete structured source, but its README says OGL 1.0a rather than CC-BY-4.0. Should we take its structure and numbers and attribute only SRD 5.2.1 under CC-BY-4.0? Open5e `srd-2024`, which is explicitly CC-BY, would serve as the cross-check, and MIT credit would go to 5e-bits for the data shaping. Or should we build from Open5e or Foundry only?
2. **Where new fields live.**
   - Option A: typed fields on `MechanicalState`. These need parity fixture updates and possibly a `schema_version` on MechanicalState, which has none today.
   - Option B: a device-only home such as `Character.extensions`.
   - Unknown keys currently fail validation with `extra_forbidden`.
3. **Inventory.** Should `inventory` (list of text) become structured items, or should a new field sit beside it? Existing cards and imports produce string inventories.
4. **Override audit.** `MechanicalChangeRecord.change_type` allows only damage, healing and the two condition changes. Recording overrides needs a new type, which is a parity change.
5. **How much of the engine #406 covers.** Should checks start using proficiency, skills, saves and advantage in this issue, or later? ADR-004 limits the first rules release to narrative checks and basic conditions. Should the prompt context start carrying class, level and spell slots?
6. **Feats and options.** Feats (17), Metamagic and Eldritch Invocations are in SRD 5.2.1 but not named in #406's dataset list. Should they be bundled and selectable?
7. **Two "background" fields.** `CardField.background` is a free-text narrative field, while a 5e background is a structured choice. Do both stay, under different names in the UI?
8. **Spell counts.** The spell count is 339 per Open5e and 5e-bits, but one secondary source says 336. Confirm against the PDF's spell chapter when converting.
9. **Bundle size.** The raw 2024 JSON is about 1.3 MB for the core files, plus Monsters and Magic Items. Should the bundle be trimmed to only the fields the decisions need, with spell text and feature descriptions stripped? Feature descriptions are SRD text and allowed under CC-BY, but the issue bundles only names for spells.
