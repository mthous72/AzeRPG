// Weapon Mastery chosen on the sheet (#1348).
import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engine/srd_support.dart' show sheetJson;

CharacterSheet sheet(String cls, int level, List<String> weapons) =>
    CharacterSheet.validate({
      ...sheetJson(cls: cls, level: level, subclass: null),
      if (weapons.isNotEmpty) 'weapon_masteries': weapons,
    });

void main() {
  test('the classes say how many', () {
    expect(weaponMasteryAllowance(sheet('barbarian', 1, [])), 2);
    expect(weaponMasteryAllowance(sheet('fighter', 1, [])), 3);
    expect(weaponMasteryAllowance(sheet('rogue', 1, [])), 2);
  });

  test('only a chosen weapon within them is mastered', () {
    final one = sheet('rogue', 1, ['rapier', 'mace', 'maul']);
    expect(masteryOf(one, 'rapier'), 'vex');
    expect(masteryOf(one, 'maul'), isNull);
    expect(masteryOf(one, 'longsword'), isNull);
  });
}
