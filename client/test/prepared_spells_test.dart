// Only prepared spells can be cast (#1134).
import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engine/srd_support.dart' show sheetJson;

void main() {
  test('a spell that is not prepared is known, and cannot be cast', () {
    final sheet = CharacterSheet.validate({
      ...sheetJson(),
      'spells': [
        {'spell': 'fireball', 'prepared': false},
        {'spell': 'shield'},
      ],
    });
    expect(sheet.knownSpells.map((one) => one.spell), ['fireball', 'shield']);
    expect(sheet.castableSpells.map((one) => one.spell), ['shield']);
  });
}
