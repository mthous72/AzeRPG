// Magic Initiate's spells and free cast (#1364).
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/characters/character_sheet_builder.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engine/srd_support.dart' show sheetJson;

const env = EngineEnv();

final sheet = CharacterSheet.validate({
  ...sheetJson(),
  'magic_initiate': {
    'list': 'cleric',
    'ability': 'wisdom',
    'cantrips': ['guidance', 'spare-the-dying'],
    'spell': 'cure-wounds',
  },
});

void main() {
  builderTests();

  test('its spells are known, and the level 1 one is free once', () {
    expect(sheet.knownSpells.map((one) => one.spell), contains('cure-wounds'));
    final key = initiateResource('cure-wounds');
    expect(classResourcesOf(sheet)[key], 1);
    final full = MechanicalState.validate({
      'resources': {key: 1},
    }, env);
    expect(slotFor(full, 1, 'cure wounds'), key);
    final spent = MechanicalState.validate({
      'resources': {key: 1},
      'resources_spent': {key: 1},
    }, env);
    expect(slotFor(spent, 1, 'cure wounds'), isNull);
  });

  test('the story cannot give the free cast back', () {
    expect(ruledResource(initiateResource('cure-wounds')), isTrue);
  });
}

/// The builder's choices, and what drops them.
void builderTests() {
  final rules = SrdRules.fromJson(
    jsonDecode(File('assets/srd/srd-5.2.1.json').readAsStringSync())
        as Map<String, dynamic>,
  );

  test('the choices are kept while the feat is, and dropped with it', () {
    final builder = CharacterSheetBuilder(rules: rules);
    builder.setClass('fighter');
    builder.setLevel(4);
    builder.completeSheet();
    // The Soldier's own feat is another one.
    builder.setBackground('soldier');
    for (final ability in builder.improvements.keys.toList()) {
      builder.setImprovement(ability, 0);
    }
    expect(builder.addFeat('magic-initiate'), isTrue);
    builder.setInitiate(list: 'druid', ability: 'wisdom', cantrip: 'guidance');
    expect(builder.sheet.magicInitiate?.cantrips, ['guidance']);
    builder.removeFeat(0);
    expect(builder.sheet.magicInitiate, isNull);
  });
}
