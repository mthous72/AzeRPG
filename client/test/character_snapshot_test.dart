// A character as they stand in a campaign (#1461): what play did to them
// goes into the card taken to the next campaign, and what was passing does
// not.
import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/campaigns/level_up_service.dart';
import 'package:azerpg_client/services/characters/character_snapshot.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engine/srd_support.dart' as srd;
import 'support/memory_database.dart';

void main() {
  final rules = srd.loadSrdRules();

  Map<String, dynamic> card() => cardWithSheet(
    {'id': 'ari', 'name': 'Ari', 'role': 'user'},
    srd.sheet(
      level: 2,
      gold: 10,
      equipment: [
        {
          'item': 'chain-mail',
          'name': 'Chain Mail',
          'quantity': 1,
          'equipped': true,
        },
        {
          'item': 'longsword',
          'name': 'Longsword',
          'quantity': 1,
          'equipped': true,
        },
        {'item': null, 'name': 'Rope', 'quantity': 1, 'equipped': false},
      ],
    ),
    rules,
  );

  /// The state of a character who gained experience, looted, spent money,
  /// attuned an item and is in a bad way.
  MechanicalState played() => MechanicalState.validate({
    'hit_points_current': 1,
    'temporary_hit_points': 3,
    'experience_points': 700,
    'inventory': [
      'Chain Mail',
      'Longsword',
      'Ring of Protection',
      'Arrows (x12)',
      '7 GP',
      '6 SP',
      '5 CP',
    ],
    'attuned': ['ring of protection'],
    'charges_spent': {'wand of magic missiles': 2},
    'gear_worn': {'longsword': false, 'ring of protection': true},
    'conditions': ['poisoned'],
    'resources_spent': {'second_wind': 1},
    'hit_dice_spent': 1,
    'revival_penalty': 2,
  });

  List<Object?> equipment(Map<String, dynamic> card) => [
    for (final item in characterSheetOf(card)!.equipment)
      (item.name, item.quantity, item.equipped),
  ];

  MechanicalState mechanical(Map<String, dynamic> card) =>
      MechanicalState.validate(card['mechanical']);

  test('gear, money, experience and attunement carry over', () {
    final taken = characterSnapshot(card(), played(), rules: rules);

    expect(
      equipment(taken),
      unorderedEquals([
        ('Chain Mail', 1, true),
        ('Longsword', 1, false),
        ('Ring of Protection', 1, true),
        ('Arrows', 12, false),
      ]),
    );
    expect(characterSheetOf(taken)!.gold, 7);
    expect(characterSheetOf(taken)!.silver, 6);
    expect(characterSheetOf(taken)!.copper, 5);
    expect(mechanical(taken).experiencePoints, 700);
    expect(mechanical(taken).attuned, ['ring of protection']);
    expect(copperOf(mechanical(taken)), 765);
    expect(itemsOf(mechanical(taken)), isNot(contains('Rope')));
  });

  test('what was passing starts fresh', () {
    final state = mechanical(characterSnapshot(card(), played(), rules: rules));

    expect(state.hitPointsCurrent, state.hitPointsMaximum);
    expect(state.temporaryHitPoints, 0);
    expect(state.conditions, isEmpty);
    expect(state.resourcesSpent, isEmpty);
    expect(state.hitDiceSpent, 0);
    expect(state.chargesSpent, isEmpty);
    expect(state.revivalPenalty, 0);
    expect(state.gearWorn, isEmpty);
    expect(state.auditHistory, isEmpty);
  });

  test('a level-up afterwards keeps what is carried', () {
    final taken = characterSnapshot(card(), played(), rules: rules);
    final sheet = CharacterSheet.validate({
      ...characterSheetOf(taken)!.json,
      'level': 3,
      'subclass': 'champion',
    });

    final raised = mechanical(cardWithSheet(taken, sheet, rules));

    expect(raised.inventory, mechanical(taken).inventory);
  });

  test('a snapshot of a snapshot is the same', () {
    final once = characterSnapshot(card(), played(), rules: rules);

    expect(characterSnapshot(once, null, rules: rules), once);
  });

  test('experience is never less than the level starts at', () {
    final high = cardWithSheet(
      card(),
      CharacterSheet.validate({
        ...characterSheetOf(card())!.json,
        'level': 5,
        'subclass': 'champion',
      }),
      rules,
    );

    final taken = characterSnapshot(high, played(), rules: rules);

    expect(mechanical(taken).experiencePoints, experienceForLevel(5));
  });

  test('a character with no story keeps their starting gear', () {
    final taken = characterSnapshot(card(), null, rules: rules);

    expect(equipment(taken), equipment(card()));
    expect(characterSheetOf(taken)!.gold, 10);
    expect(mechanical(taken).experiencePoints, isNull);
  });

  test('a character with no sheet keeps what is on their card', () {
    final taken = characterSnapshot({
      'id': 'ari',
      'name': 'Ari',
      'mechanical': {'hit_points_current': 9, 'hit_points_maximum': 9},
    }, played());

    final state = mechanical(taken);
    expect(state.hitPointsCurrent, 9);
    expect(state.inventory, played().inventory);
    expect(state.experiencePoints, 700);
    expect(state.gearWorn, played().gearWorn);
    expect(state.conditions, isEmpty);
  });

  test('a dead character is not taken along', () {
    final dead = MechanicalState.validate({
      'conditions': [deadCondition],
    });

    expect(
      () => characterSnapshot(card(), dead, rules: rules),
      throwsA(isA<CharacterSnapshotException>()),
    );
  });

  test("reads the campaign's copy and story row, and writes nothing", () async {
    final database = MemoryDatabase();
    await database.put('characters', 'ari', card());
    await database.put('campaigns', 'c', {
      'id': 'c',
      'user_character_id': 'ari',
    });
    await EngineStateStore(database).saveMechanicalState('c', 'ari', played());
    final snapshots = CharacterSnapshots(database, rules: () async => rules);

    final taken = await snapshots.player('c');

    expect(characterSheetOf(taken)!.gold, 7);
    expect(await database.get('characters', 'ari'), card());
  });

  test('a campaign with no player character has nobody to take', () async {
    final database = MemoryDatabase();
    await database.put('campaigns', 'c', {'id': 'c'});

    await expectLater(
      CharacterSnapshots(database).player('c'),
      throwsA(isA<CharacterSnapshotException>()),
    );
  });
}
