// Epic Boons taken at level 19 (#1364).
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engine/srd_support.dart' show sheetJson;

final rules = SrdRules.fromJson(
  jsonDecode(File('assets/srd/srd-5.2.1.json').readAsStringSync())
      as Map<String, dynamic>,
);

CharacterSheet sheet(int level, {String? ability = 'strength'}) =>
    CharacterSheet.validate({
      ...sheetJson(level: level, subclass: 'champion'),
      'feats': [
        {'feat': 'boon-of-combat-prowess', 'ability': ?ability},
      ],
    });

void main() {
  test('it needs level 19 and uses no score points there', () {
    expect(
      featBar(sheet(18), 'boon-of-truesight', rules),
      contains('level 19'),
    );
    expect(boonSlots(sheet(19), rules), 1);
    final bare = CharacterSheet.validate(
      sheetJson(level: 19, subclass: 'champion'),
    );
    expect(
      unspentImprovementPoints(sheet(19), rules),
      unspentImprovementPoints(bare, rules),
    );
  });

  test('its score may pass 20, up to 30', () {
    final before = finalScores(
      CharacterSheet.validate(sheetJson(level: 19, subclass: 'champion')),
    )['strength']!;
    expect(finalScores(sheet(19))['strength'], before + 1);
  });

  test('one with no score chosen says so', () {
    expect(
      unspentChoices(sheet(19, ability: null), rules),
      contains(contains('choose the score')),
    );
  });
}
