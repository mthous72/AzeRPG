// Shared by the character sheet tests (#406): the bundled SRD 5.2.1 rules,
// read from the asset file, and a sheet builder with sensible defaults.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';

SrdRules? _rules;

/// The bundled rules data. Tests run in `client/`.
SrdRules loadSrdRules() => _rules ??= SrdRules.fromJson(
    jsonDecode(File('assets/srd/srd-5.2.1.json').readAsStringSync())
        as Map<String, dynamic>);

/// Scores in ability order: strength, dexterity, constitution,
/// intelligence, wisdom, charisma.
Map<String, int> scores(List<int> values) =>
    {for (var i = 0; i < 6; i++) abilityKeys[i]: values[i]};

/// A sheet as JSON. Defaults: a level 1 human fighter, soldier, standard
/// array.
Map<String, dynamic> sheetJson({
  String cls = 'fighter',
  String? subclass,
  int level = 1,
  String species = 'human',
  String background = 'soldier',
  String method = AbilityMethod.standardArray,
  List<int> base = const [15, 13, 14, 10, 12, 8],
  Map<String, int> bonuses = const {'strength': 2, 'constitution': 1},
  Map<String, int> improvements = const {},
  List<List<int>> rolledSets = const [],
  List<String> skills = const [
    'athletics',
    'intimidation',
    'perception',
    'survival',
    'stealth',
  ],
  List<String>? saves,
  List<Map<String, dynamic>> equipment = const [],
  int gold = 0,
  List<Map<String, dynamic>> spells = const [],
  Map<String, int> overrides = const {},
  List<String> otherProficiencies = const [],
}) =>
    {
      'ruleset': 'srd-5.2.1',
      'class': cls,
      'subclass': subclass,
      'level': level,
      'species': species,
      'background': background,
      'ability_method': method,
      'base_scores': scores(base),
      'rolled_sets': rolledSets,
      'background_bonuses': bonuses,
      'improvements': improvements,
      'skill_proficiencies': skills,
      'saving_throw_proficiencies':
          saves ?? loadSrdRules().classNamed(cls)?.savingThrows ?? const [],
      'equipment': equipment,
      'gold': gold,
      'spells': spells,
      'other_proficiencies': otherProficiencies,
      'overrides': overrides,
    };

CharacterSheet sheet({
  String cls = 'fighter',
  String? subclass,
  int level = 1,
  String species = 'human',
  String background = 'soldier',
  String method = AbilityMethod.standardArray,
  List<int> base = const [15, 13, 14, 10, 12, 8],
  Map<String, int> bonuses = const {'strength': 2, 'constitution': 1},
  Map<String, int> improvements = const {},
  List<List<int>> rolledSets = const [],
  List<String> skills = const [
    'athletics',
    'intimidation',
    'perception',
    'survival',
    'stealth',
  ],
  List<String>? saves,
  List<Map<String, dynamic>> equipment = const [],
  int gold = 0,
  List<Map<String, dynamic>> spells = const [],
  Map<String, int> overrides = const {},
}) =>
    CharacterSheet.validate(sheetJson(
      cls: cls,
      subclass: subclass,
      level: level,
      species: species,
      background: background,
      method: method,
      base: base,
      bonuses: bonuses,
      improvements: improvements,
      rolledSets: rolledSets,
      skills: skills,
      saves: saves,
      equipment: equipment,
      gold: gold,
      spells: spells,
      overrides: overrides,
    ));

Map<String, dynamic> item(String key, String name,
        {int quantity = 1, bool equipped = false}) =>
    {'item': key, 'name': name, 'quantity': quantity, 'equipped': equipped};

Map<String, dynamic> spell(String key) => {'spell': key, 'prepared': true};
