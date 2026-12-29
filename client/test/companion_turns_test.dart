// Companions with a sheet act for themselves in a fight (#1137).
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engine/srd_support.dart' show sheetJson;

const env = EngineEnv();

final rules = SrdRules.fromJson(
  jsonDecode(File('assets/srd/srd-5.2.1.json').readAsStringSync())
      as Map<String, dynamic>,
);

MechanicalCharacter person(
  String name, {
  int hitPoints = 30,
  Map<String, int> resources = const {},
}) => MechanicalCharacter(
  characterId: 'id-$name',
  name: name,
  state: MechanicalState.validate({
    'level': 3,
    'proficiency_bonus': 2,
    'armor_class': 14,
    'hit_points_current': hitPoints,
    'hit_points_maximum': 30,
    'inventory': ['Mace'],
    'resources': resources,
    'ability_scores': {
      'strength': 14,
      'dexterity': 10,
      'constitution': 10,
      'intelligence': 10,
      'wisdom': 16,
      'charisma': 10,
    },
  }, env),
);

final cleric = CharacterSheet.validate(
  sheetJson(
    cls: 'cleric',
    level: 3,
    subclass: 'life-domain',
    spells: [
      {'spell': 'healing-word', 'prepared': true},
    ],
  ),
);

const wolf = Foe(
  name: 'Wolf',
  armorClass: 1,
  hitPoints: 100,
  maximum: 100,
  attack: 'Bite +4, 1d6+2 piercing',
);

FightRound roll({
  int playerHitPoints = 30,
  Map<String, int> resources = const {'spell_slots_1': 2},
  List<PlannedAttack> attacks = const [],
  Set<String> holding = const {},
  Set<String> companions = const {'Mara'},
  CharacterSheet? sheet,
  bool sheeted = true,
  String action = '',
  List<PlannedOrder> orders = const [],
}) {
  final characters = {
    'player': person('Ari', hitPoints: playerHitPoints),
    'npc': person('Mara', resources: resources),
  };
  return rollRound(
    FightPlan(attacks: attacks, holding: holding, orders: orders),
    fight: const Fight([wolf]),
    ready: const {'Wolf'},
    characters: {...characters, 'Wolf': wolf.character(env)},
    sheets: {
      for (final MapEntry(:key, :value) in characters.entries)
        key: FighterSheet(
          sheet: key == 'npc' && sheeted ? sheet ?? cleric : null,
          stats: CheckStats.of(value.state),
        ),
    },
    turnId: 't',
    rules: rules,
    companions: companions,
    action: action,
  );
}

void main() {
  test('a companion attacks without being listed', () {
    final round = roll();
    expect(round.rolls.join('\n'), contains('Mara attacks Wolf'));
    expect(round.allies, contains('Mara'));
  });

  test('a companion heals the fallen instead, and pays for it', () {
    final round = roll(playerHitPoints: 0);
    expect(round.rolls.join('\n'), contains('Mara uses Healing Word on Ari'));
    expect(round.characters['player']!.state.hitPointsCurrent, greaterThan(0));
    expect(
      round.characters['npc']!.state.remainingResources['spell_slots_1'],
      1,
    );
    expect(round.uses.single.source, 'Healing Word');
    expect(round.casters, contains('npc'));
  });

  test('with nothing that heals left they attack', () {
    // Level 1: no Channel Divinity to fall back on.
    final round = roll(
      playerHitPoints: 0,
      resources: const {},
      sheet: CharacterSheet.validate(
        sheetJson(
          cls: 'cleric',
          spells: [
            {'spell': 'healing-word', 'prepared': true},
          ],
        ),
      ),
    );
    expect(round.uses, isEmpty);
    expect(round.rolls.join(), contains('Mara attacks Wolf'));
  });

  test('a direction that names them is left to the plan', () {
    final round = roll(
      playerHitPoints: 0,
      attacks: const [(attacker: 'Mara', target: 'Wolf', using: null)],
      action: 'Mara, kill it!',
    );
    expect(round.uses, isEmpty);
    expect(round.rolls.join('\n'), contains('Mara attacks Wolf'));
  });

  test('nobody is attacked while the foes hold back', () {
    final round = roll(holding: const {'wolf'});
    expect(round.rolls.join('\n'), isNot(contains('Mara attacks')));
  });

  test('one with no sheet, or no companion, acts as before', () {
    expect(roll(sheeted: false).rolls.join(), isNot(contains('Mara attacks')));
    expect(
      roll(companions: const {}).rolls.join(),
      isNot(contains('Mara attacks')),
    );
  });

  test('one told to wait does nothing of their own', () {
    final round = roll(
      playerHitPoints: 0,
      orders: const [(who: 'Mara', wait: true, on: null, using: null)],
    );
    expect(round.uses, isEmpty);
    expect(round.rolls.join(), isNot(contains('Mara')));
  });

  test('one told to heal does, though nobody is down', () {
    final round = roll(
      playerHitPoints: 10,
      orders: const [(who: 'Mara', wait: false, on: 'Ari', using: null)],
    );
    expect(round.rolls.join(), contains('Mara uses Healing Word on Ari'));
    expect(round.rolls.join(), isNot(contains('Mara attacks')));
  });

  test('orders are read, and asked only of an action that speaks to one', () {
    final plan = FightPlan.read(
      '{"orders": [{"who": "Mara", "do": "heal", "on": "Teo"}, '
      '{"who": "Bo", "do": "wait"}, {"who": "Bo", "do": "dance"}]}',
    )!;
    expect(plan.orders, const [
      (who: 'Mara', wait: false, on: 'Teo', using: null),
      (who: 'Bo', wait: true, on: null, using: null),
    ]);
    const names = ['Mara Vell', 'Bo'];
    expect(speaksToCompanions('Mara, heal Teo!', names), isTrue);
    expect(speaksToCompanions('Everyone fall back.', names), isTrue);
    expect(speaksToCompanions('I swing at the wolf.', names), isFalse);
    expect(speaksToCompanions('Mara, help', const []), isFalse);
  });
}
