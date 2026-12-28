// Attunement, the protection items and charges (#1135), from the SRD 5.2.1
// (`equipment.md`, Attunement; `magic-items.md`).
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engine/srd_support.dart' as srd;

const env = EngineEnv();

final rules = SrdRules.fromJson(
  jsonDecode(File('assets/srd/srd-5.2.1.json').readAsStringSync())
      as Map<String, dynamic>,
);

const _all = [
  'Cloak of Protection',
  'Ring of Protection',
  'Bracers of Defense',
  'Staff of Healing',
  'Wand of Magic Missiles',
  'Amulet of Health',
];

MechanicalCharacter ari({
  List<String> items = _all,
  List<String> attuned = const [],
}) => MechanicalCharacter(
  characterId: 'ari',
  name: 'Ari',
  state: MechanicalState.validate({
    'level': 5,
    'hit_points_current': 10,
    'hit_points_maximum': 40,
    'inventory': items,
    if (attuned.isNotEmpty) 'attuned': attuned,
  }, env),
);

({MechanicalState? state, String? line}) tryAttune(
  MechanicalCharacter who,
  String item, {
  bool on = true,
  Set<String> classes = const {'fighter'},
  bool fighting = false,
}) => attune(who, item, on: on, classes: classes, fighting: fighting);

void main() {
  test('three items can be attuned, and a fourth is refused', () {
    var who = ari();
    for (final item in [
      'Cloak of Protection',
      'Ring of Protection',
      'Bracers of Defense',
    ]) {
      who = who.withState(tryAttune(who, item).state!);
    }
    expect(attunedItems(who.state), hasLength(maxAttuned));
    final fourth = tryAttune(who, 'Amulet of Health');
    expect(fourth.state, isNull);
    expect(fourth.line, contains('already attuned to 3 items'));
    final ended = tryAttune(who, 'Cloak of Protection', on: false);
    expect(ended.state!.attuned, hasLength(2));
  });

  test('not in a fight, and a staff only by its classes', () {
    expect(
      tryAttune(ari(), 'Ring of Protection', fighting: true).line,
      contains('no time for it in a fight'),
    );
    expect(
      tryAttune(ari(), 'Staff of Healing').line,
      contains('only a bard, cleric, druid can'),
    );
    expect(
      tryAttune(ari(), 'Staff of Healing', classes: {'cleric'}).state,
      isNotNull,
    );
    expect(tryAttune(ari(), 'Wand of Magic Missiles').state, isNull);
  });

  test('attuned items add to armor class and saving throws', () {
    final who = ari(attuned: ['cloak of protection', 'ring of protection']);
    expect(itemArmorBonus(who.state, null, rules), 2);
    expect(itemSaveBonus(who.state), 2);
    expect(CheckStats.of(who.state).save('wisdom'), 2);
    expect(itemSaveBonus(ari().state), 0);
    // One no longer carried adds nothing.
    final lost = ari(items: ['Rope'], attuned: ['ring of protection']);
    expect(itemArmorBonus(lost.state, null, rules), 0);
  });

  test('bracers need no armor and no shield', () {
    final who = ari(attuned: ['bracers of defense']);
    final shielded = srd.sheet(
      equipment: [srd.item('shield', 'Shield', equipped: true)],
    );
    expect(itemArmorBonus(who.state, srd.sheet(), rules), 2);
    expect(itemArmorBonus(who.state, shielded, rules), 0);
  });

  test('charges are spent, the last one risked, and they come back', () {
    var state = ari().state;
    for (var at = 0; at < 6; at++) {
      state = spendCharge(state, wandOfMagicMissiles, seed: 's$at').state;
    }
    expect(chargesLeft(state, wandOfMagicMissiles), 1);
    final destroyed = [
      for (var at = 0; at < 200; at++)
        if (spendCharge(state, wandOfMagicMissiles, seed: 'x$at').destroyed) at,
    ];
    expect(destroyed, isNotEmpty);
    expect(destroyed.length, lessThan(40));
    final gone = spendCharge(
      state,
      wandOfMagicMissiles,
      seed: 'x${destroyed.first}',
    );
    expect(gone.state.inventory, isNot(contains('Wand of Magic Missiles')));
    final back = rechargeItems(state, seed: 'dawn');
    expect(chargesLeft(back, wandOfMagicMissiles), greaterThan(2));
  });

  test('a staff heals for a charge only when attuned', () {
    final by = FighterSheet(sheet: srd.sheet(cls: 'cleric', level: 2));
    expect(() => healingCost('Staff of Healing', ari(), by), throwsA(anything));
    final attuned = ari(attuned: ['staff of healing']);
    final cost = healingCost('Staff of Healing', attuned, by);
    expect(chargesLeft(cost.pay(attuned.state, seed: 't'), staffOfHealing), 9);
  });

  test('a model alone does not attune anyone', () {
    final plan = FightPlan.read(
      '{"attune": [{"who": "Ari", "item": "Ring of Protection", "on": true}, '
      '{"who": "Ari", "item": "Cloak of Protection", "on": false}]}',
    )!;
    for (final said in [
      'I put on the Cloak of Protection.',
      'I slip the ring on and tell the rest of them.',
      'I wrestle the chest open.',
    ]) {
      expect(plan.heard(said).attune.map((one) => one.on), [
        false,
      ], reason: said);
    }
    for (final said in [
      'I attune to the ring.',
      'We rest for an hour.',
      'I meditate on it.',
      'I spend the evening bonding with the cloak.',
    ]) {
      expect(plan.heard(said).attune, hasLength(2), reason: said);
    }
  });

  test('the reply says who attunes, and the request what to', () {
    final plan = FightPlan.read(
      '{"attune": [{"who": "Ari", "item": "Ring of Protection", "on": true}]}',
    )!;
    expect(plan.attune, [(name: 'Ari', item: 'Ring of Protection', on: true)]);
    final asked = attunementRequest([attunementChoices(ari())!]);
    expect(asked, contains('Ari can attune to: Cloak of Protection'));
    expect(attunementChoices(ari(items: ['Rope'])), isNull);
  });
}
