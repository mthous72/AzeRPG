// What the story may award, and what a listed item costs (#1122).
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

final rules = SrdRules.fromJson(
  jsonDecode(File('assets/srd/srd-5.2.1.json').readAsStringSync())
      as Map<String, dynamic>,
);

const env = EngineEnv();

MechanicalCharacter ari({
  List<String> items = const ['20 GP'],
  int level = 1,
}) => MechanicalCharacter(
  characterId: 'ari',
  name: 'Ari',
  sheet: 'carries a satchel',
  state: MechanicalState.validate({
    'level': level,
    'hit_points_current': 10,
    'hit_points_maximum': 10,
    'inventory': items,
  }, env),
);

Map<String, dynamic> change(String kind, {String? item, int? amount}) => {
  'change': kind,
  'item': ?item,
  'amount': ?amount,
};

MechanicalResult apply(
  List<Map<String, dynamic>> changes, {
  MechanicalCharacter? player,
  bool limits = true,
  String input = 'I look around.',
}) => applyMechanicalProposals(
  Turn.validate({
    'campaign_id': 'c',
    'player_input': input,
    'narration': '-',
    'proposed_updates': [
      for (final one in changes)
        {
          'type': mechanicalChangeProposal,
          'payload': {'character': 'player', ...one},
          'source': 'model',
          'reason': 'the story',
        },
    ],
  }, env),
  {'player': player ?? ari()},
  env: env,
  experience: true,
  payments: true,
  limits: limits,
  priced: rules.items,
);

List<String> held(MechanicalResult result) =>
    result.characters['player']!.state.inventory;

int xp(MechanicalResult result) =>
    experienceOf(result.characters['player']!.state);

void main() {
  test('the limits grow with level', () {
    expect(goldLimitCopper(1), 100 * 100);
    expect(goldLimitCopper(5), 1000 * 100);
    expect(goldLimitCopper(17), 100000 * 100);
    expect(experienceLimit(1), 150);
    expect(experienceLimit(3), 900);
    expect(experienceLimit(5), 3750);
    expect(experienceLimit(20), 25000);
  });

  test('listed prices, plurals and bundles', () {
    expect(listPriceCopper(rules.items, 'Longsword', 1), 1500);
    expect(listPriceCopper(rules.items, 'longswords', 2), 3000);
    expect(listPriceCopper(rules.items, 'Arrows', 20), 100);
    expect(listPriceCopper(rules.items, 'Torches', 5), 5);
    expect(listPriceCopper(rules.items, 'Longsword +1', 1), isNull);
  });

  test('XP above the limit is cut and flagged, as a turn total', () {
    final over = apply([change('xp_gained', amount: 5000)]);
    expect(xp(over), 150);
    expect(over.flags.single, contains('above the limit of 150'));
    final twice = apply([
      change('xp_gained', amount: 100),
      change('xp_gained', amount: 100),
    ]);
    expect(xp(twice), 150);
    final within = apply([change('xp_gained', amount: 150)]);
    expect(within.flags, isEmpty);
    expect(xp(apply([change('xp_gained', amount: 5000)], limits: false)), 5000);
  });

  test('gold above the limit is cut and flagged', () {
    final over = apply([change('gold_changed', amount: 5000)]);
    expect(held(over), ['120 GP']);
    expect(over.flags.single, contains('above the limit of 100 GP'));
    final off = apply([change('gold_changed', amount: 5000)], limits: false);
    expect(held(off), ['5020 GP']);
    // What the player states they are given is not limited.
    final stated = apply(const [], input: 'I receive 500 gold.');
    expect(held(stated), ['520 GP']);
  });

  List<Map<String, dynamic>> buy(String item, int gold) => [
    change('item_gained', item: item),
    change('gold_changed', amount: -gold),
  ];

  test('a purchase near the list price stands', () {
    final result = apply(buy('Longsword', 10));
    expect(held(result), ['Longsword', '10 GP']);
    expect(result.flags, isEmpty);
  });

  test('a figure far from the list price gives way to it', () {
    final result = apply(buy('Club', 10));
    expect(held(result), ['Club', '19 GP', '9 SP']);
    expect(result.flags.single, contains('list price of 1 SP'));
  });

  test('what cannot be paid for is not bought', () {
    for (final turn in [buy('Plate Armor', 1500), buy('Moon Lantern', 90)]) {
      final result = apply(turn);
      expect(held(result), ['20 GP']);
      expect(result.flags.single, contains('nothing was bought'));
    }
    final off = apply(buy('Plate Armor', 1500), limits: false);
    expect(held(off), contains('Plate Armor'));
    // A price the player states, too.
    final stated = apply([
      change('item_gained', item: 'Longsword'),
    ], input: 'I pay 50 gold for the longsword.');
    expect(held(stated), ['20 GP']);
  });

  test('a gift costs nothing', () {
    final result = apply([change('item_gained', item: 'Plate Armor')]);
    expect(held(result), ['Plate Armor', '20 GP']);
    expect(result.flags, isEmpty);
  });

  List<Map<String, dynamic>> sell(String item, int gold) => [
    change('item_lost', item: item),
    change('gold_changed', amount: gold),
  ];

  test('a sale pays up to the list price, else half of it', () {
    final carrying = ari(items: ['Plate Armor', '20 GP']);
    final fair = apply(sell('Plate Armor', 750), player: carrying);
    expect(held(fair), ['770 GP']);
    expect(fair.flags, isEmpty);
    final dear = apply(sell('Plate Armor', 9000), player: carrying);
    expect(held(dear), ['770 GP']);
    expect(dear.flags.single, contains('got half of it, 750 GP'));
  });
}
