// Spells cast from a higher slot (#1134).
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final spells = {
    for (final one
        in (jsonDecode(File('assets/srd/spell_damage.json').readAsStringSync())
                as Map<String, dynamic>)['spells']
            as List)
      (one as Map<String, dynamic>)['name'] as String: SpellDamage.fromJson(
        one,
      ),
  };

  test('a higher slot adds dice, or darts', () {
    final fireball = spells['Fireball']!;
    expect(fireball.damageAt(7).count, 8);
    expect(fireball.damageAt(7, above: 1).count, 9);
    expect(spells['Magic Missile']!.countAt(5, above: 2), 5);
    expect(spells['Disintegrate']!.damageAt(13, above: 1).count, 13);
    expect(spells['Fire Bolt']!.damageAt(5, above: 3).count, 2);
  });

  test('the slot asked for is read from the action', () {
    expect(askedSlotLevel('I cast Fireball with a 4th-level slot'), 4);
    expect(askedSlotLevel('Fireball using a level 5 spell slot!'), 5);
    expect(askedSlotLevel('I cast Magic Missile at level 3'), 3);
    expect(askedSlotLevel('I cast Magic Missile at 3rd level'), 3);
    expect(askedSlotLevel('I attack the 3 wolves at the door'), 0);
    expect(askedSlotLevel('I am a level 5 wizard'), 0);
  });
}
