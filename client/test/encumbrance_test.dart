// Encumbrance (#1135), from the SRD 5.2.1 (`rules-glossary.md`, Carrying
// Capacity; `equipment.md`, Armor, Strength).
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engine/srd_support.dart' as srd;

final rules = SrdRules.fromJson(
  jsonDecode(File('assets/srd/srd-5.2.1.json').readAsStringSync())
      as Map<String, dynamic>,
);

MechanicalState state(List<String> items, {int strength = 10}) =>
    MechanicalState.validate({
      'inventory': items,
      'ability_scores': {
        'strength': strength,
        'dexterity': 10,
        'constitution': 10,
        'intelligence': 10,
        'wisdom': 10,
        'charisma': 10,
      },
    }, const EngineEnv());

void main() {
  test('items, loose arrows and coins are weighed', () {
    expect(carriedWeight(state(['Chain Mail', 'Shield']), rules), 61);
    expect(carriedWeight(state(['+1 Chain Mail']), rules), 55);
    expect(carriedWeight(state(['Arrows (20)']), rules), 1);
    expect(carriedWeight(state(['Arrows (x10)']), rules), 0.5);
    expect(carriedWeight(state(['100 GP', 'Odd Trinket']), rules), 2);
  });

  test('over capacity slows, and Powerful Build carries twice as much', () {
    final heavy = state(['Chain Mail (x3)']);
    expect(encumbrance(heavy, srd.sheet(), rules).speed, 5);
    expect(
      encumbrance(heavy, srd.sheet(species: 'goliath'), rules).speed,
      isNull,
    );
    expect(encumbrance(state(['Rope']), srd.sheet(), rules).notes, isEmpty);
  });

  test('armor too heavy for the wearer slows by 10 feet', () {
    final sheet = srd.sheet(
      equipment: [srd.item('chain-mail', 'Chain Mail', equipped: true)],
    );
    expect(encumbrance(state(const []), sheet, rules).slower, 10);
    expect(encumbrance(state(const [], strength: 13), sheet, rules).slower, 0);
  });

  test('the Sheet line says so only with the rule on', () {
    final sheet = srd.sheet();
    final heavy = state(['Chain Mail (x3)']);
    expect(
      sheetSummary(heavy, sheet, rules: rules),
      isNot(contains('carrying capacity')),
    );
    expect(
      sheetSummary(heavy, sheet, rules: rules, encumbered: true),
      contains('over carrying capacity: Speed 5 ft.'),
    );
  });

  test('the rule is off until a campaign turns it on', () {
    expect(EngineRules.standard.encumbrance, isFalse);
    final on = EngineRules.standard.copyWith(encumbrance: true);
    expect(EngineRules.fromJson(on.toJson()), on);
    expect(on.isStandard, isFalse);
  });
}
