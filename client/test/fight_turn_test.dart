// A fight across played turns (#1081): it starts with the encounter, the
// engine rolls the attacks and their damage before the narration, Undo brings
// back the foes as they were, and Story campaigns have none.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/settings/advanced_features_store.dart';
import 'package:azerpg_client/services/settings/encounters_store.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'engine/srd_support.dart' as srd;
import 'support/memory_database.dart';
import 'support/message_text.dart';
import 'support/sse.dart';

const campaignId = 'c';

String reply([List<Map<String, dynamic>> proposals = const []]) => jsonEncode({
  'narration': 'The trees stir.',
  'proposals': [
    for (final proposal in proposals) {...proposal, 'reason': 'It happens.'},
  ],
});

/// The answer to a score request.
const scored = '{"place": "enemy", "threat": "none", "terrain": "forest"}';

Map<String, dynamic> hurt(String who, Map<String, dynamic> how) => {
  'type': 'mechanical_change',
  'updates': {'character': who, 'change': 'damage', ...how},
};

/// The reply that says who attacks whom.
String plan(
  List<Map<String, dynamic>> attacks, {
  List<Map<String, dynamic>> foes = const [],
  List<String> holding = const [],
}) => jsonEncode({
  'check': null,
  'attacks': attacks,
  'foes': foes,
  'holding': holding,
});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late MemoryDatabase database;
  late List<Map<String, dynamic>> requests;
  var turnNumber = 0;

  Future<TurnTrace> play(
    List<String> replies, {
    bool checks = false,
    String scoring = 'None.',
    ItemUse? use,
    String input = 'Ari looses an arrow.',
  }) async {
    requests = [];
    final provider = DirectTurnProvider(
      store: LocalTurnStore(database, recapLabel: 'Recap'),
      sx5: Sx5Loader(sourceUrl: ''),
      narrativeChecks: checks,
      openRouter: OpenRouterClient(
        keyStore: FakeKeyStore(key: 'sk-test'),
        httpClient: MockClient.streaming((request, body) async {
          final sent = jsonDecode(
            await utf8.decoder.bind(body).join(),
          ) as Map<String, dynamic>;
          // Score requests are answered apart, so reply indexes hold.
          final isScore = messageText(
            (sent['messages'] as List).first as Object,
          ).startsWith('Say where the characters are');
          if (!isScore) requests.add(sent);
          return sseResponse([
            openRouterDelta(isScore ? scoring : replies[requests.length - 1]),
            openRouterUsage(promptTokens: 10, completionTokens: 5, cost: 0.001),
            openRouterDone,
          ]);
        }),
      ),
    );
    final trace = TurnTrace('r');
    provider.chooseUse('turn-${turnNumber + 1}', use);
    await for (final _ in provider.stream(
      trace,
      campaignId: campaignId,
      playerInput: input,
      turnId: 'turn-${++turnNumber}',
    )) {}
    return trace;
  }

  String sent(int request) => [
    for (final message in requests[request]['messages'] as List)
      messageText(message as Object),
  ].join('\n');

  LocalTurnStore store() => LocalTurnStore(database, recapLabel: 'Recap');
  Future<Fight?> fight() async =>
      savedFight(await store().listTurns(campaignId));

  Future<void> start({String style = 'rules'}) async {
    await saveCampaignRows(
      database,
      campaignId,
      campaign: {'play_style': style},
    );
    await database.putSetting(AdvancedFeaturesStore.key, true);
    final encounters = EncountersStore(database);
    await encounters.set(campaignId, on: true);
    await play([reply()], scoring: scored);
    await encounters.request(campaignId, on: true);
  }

  setUp(() {
    database = MemoryDatabase();
    turnNumber = 0;
  });

  test(
    'a fight the engine starts, and one fought to its end, with Undo',
    () async {
      await start();
      final trace = await play([plan(const []), reply()], checks: true);
      expect(trace.encounter, 'creature');
      final begun = (await fight())!;
      expect(trace.foes, begun.standing.length);
      // Those who have just come neither strike nor are struck.
      expect(trace.attacksRolled, 0);
      final first = begun.foes.first;
      expect(sent(1), contains('- ${first.name}: ${first.hitPoints} of '));
      await store().undoLastTurn(campaignId);
      expect(await fight(), isNull);
      await EncountersStore(database).request(campaignId, on: false);

      await EngineStateStore(database).saveMechanicalState(
        campaignId,
        'user-$campaignId',
        MechanicalState.validate({
          'inventory': ['Longbow'],
          'hit_points_current': 9,
          'hit_points_maximum': 9,
        }, const EngineEnv()),
      );
      var life = 0;
      TurnTrace last;
      do {
        life = (await fight())?.foes.single.hitPoints ?? 0;
        last = await play([
          plan(
            [
              {'attacker': 'Ari', 'target': 'Bandit'},
            ],
            foes: [
              {'name': 'Bandit', 'like': 'Bandit'},
            ],
            holding: ['Bandit'],
          ),
          reply(),
        ], checks: true);
        expect(last.attacksRolled, 1);
      } while (await fight() != null && turnNumber < 40);
      expect(last.fightEnded, 'no foe left');
      final turn = (await store().listTurns(campaignId)).last;
      expect(savedFightLine(turn['outcomes']), endsWith('Over: no foe left.'));
      // The narration was given the roll, and the turn keeps it.
      final roll = savedAttackRolls(turn['outcomes']).single;
      expect(roll, contains('Ari attacks Bandit'));
      expect(sent(1), contains('- $roll'));

      // Undo: the fight is on again, the foe as it was.
      await store().undoLastTurn(campaignId);
      expect((await fight())!.foes.single.hitPoints, life);
    },
  );

  test('foes strike back without being told to, and wounds are kept', () async {
    await start();
    final states = EngineStateStore(database);
    await states.saveMechanicalState(
      campaignId,
      'user-$campaignId',
      MechanicalState.validate({
        'armor_class': 1,
        'hit_points_current': 500,
        'hit_points_maximum': 500,
      }, const EngineEnv()),
    );
    Future<int> life() async => (await states.mechanicalState(
      campaignId,
      'user-$campaignId',
    ))!.hitPointsCurrent!;
    await play([plan(const []), reply()], checks: true);
    // No foe had come yet when this one was asked.
    expect(sent(0), contains(checkNeededRule));
    expect(await life(), 500);
    // A few turns, so that at least one attack hits.
    var lost = 0;
    var ended = '';
    for (var i = 0; i < turnsWithoutAnAttack; i++) {
      expect(ended, '');
      final trace = await play([plan(const []), reply()], checks: true);
      expect(sent(0), contains(checkNeededRuleInFight));
      expect(sent(0), isNot(contains(checkNeededRule)));
      ended = trace.fightEnded;
      expect(trace.attacksRolled, greaterThan(0));
      for (final roll in savedAttackRolls(
        (await store().listTurns(campaignId)).last['outcomes'],
      )) {
        expect(roll, contains(' attacks Ari with '));
        lost += int.parse(RegExp(r'for (\d+) ').firstMatch(roll)?[1] ?? '0');
      }
      expect(await life(), 500 - lost);
      // The narration is given the hit points after the attacks.
      expect(sent(1), contains('${500 - lost}'));
    }
    expect(lost, greaterThan(0));
    // Ari never struck back, so the fight is left behind (#1237).
    expect(ended, FightEnd.leftBehind);
    expect(await fight(), isNull);
    await store().undoLastTurn(campaignId);
    expect(await life(), greaterThanOrEqualTo(500 - lost));
  });

  test(
    'a condition is saved against, kept, and ends in play (#1123)',
    () async {
      await start();
      await EncountersStore(database).request(campaignId, on: false);
      final states = EngineStateStore(database);
      Future<MechanicalState> ari() async =>
          (await states.mechanicalState(campaignId, 'user-$campaignId'))!;
      await states.saveMechanicalState(
        campaignId,
        'user-$campaignId',
        MechanicalState.validate({
          'hit_points_current': 9,
          'hit_points_maximum': 9,
          // Nothing this low can reach a difficulty of 13.
          'saving_throws': {'constitution': -30},
        }, const EngineEnv()),
      );
      await play([
        reply([
          {
            'type': 'mechanical_change',
            'updates': {
              'character': 'player',
              'change': 'condition_added',
              'condition': 'poisoned',
              'save': 'constitution',
              'difficulty': 'moderate',
              'lasts': 'minute',
              'from': 'the dart',
            },
          },
        ]),
      ]);
      expect((await ari()).conditions, ['poisoned']);
      expect((await ari()).conditionTimers.single.turns, minuteTurns);
      for (var turn = 0; turn < minuteTurns; turn++) {
        expect((await ari()).conditions, ['poisoned'], reason: 'turn $turn');
        await play([reply()]);
      }
      expect((await ari()).conditions, isEmpty);
      expect((await ari()).conditionTimers, isEmpty);
      // Undo: it is on again, with its last turn to run.
      await store().undoLastTurn(campaignId);
      expect((await ari()).conditions, ['poisoned']);
    },
  );

  test('healing that names nothing is asked about once (#1124)', () async {
    await start();
    await EncountersStore(database).request(campaignId, on: false);
    final card = (await database.get('characters', 'user-$campaignId'))!;
    await database.put('characters', 'user-$campaignId', {
      ...card,
      'extensions': {
        ...card['extensions'] as Map,
        characterSheetKey: srd.sheet(cls: 'fighter').toJson(),
      },
    });
    final states = EngineStateStore(database);
    Future<void> hurtAri() => states.saveMechanicalState(
      campaignId,
      'user-$campaignId',
      MechanicalState.validate({
        'hit_points_current': 1,
        'hit_points_maximum': 40,
      }, const EngineEnv()),
    );
    Future<int> life() async => (await states.mechanicalState(
      campaignId,
      'user-$campaignId',
    ))!.hitPointsCurrent!;
    Future<List<String>> warned() async =>
        savedWarnings((await store().listTurns(campaignId)).last['outcomes']);
    final healed = reply([
      {
        'type': 'mechanical_change',
        'updates': {'character': 'player', 'change': 'healing'},
      },
    ]);

    await hurtAri();
    await play([healed, '{"healing": [{"size": "small"}]}']);
    expect(requests, hasLength(2));
    expect(sent(1), contains('Healed:'));
    expect(await life(), greaterThan(1));
    expect(await warned(), isEmpty);

    await hurtAri();
    await play([healed, '{}']);
    expect(await life(), 1);
    expect((await warned()).single, contains(unclearHealingProblem));

    await play([healed, '{"healing": [{"nothing": true}]}']);
    expect(await life(), 1);
    expect(await warned(), isEmpty);
  });

  test(
    'a Rage picked or typed is spent once, and ends with the fight (#1132)',
    () async {
      await start();
      final card = (await database.get('characters', 'user-$campaignId'))!;
      await database.put('characters', 'user-$campaignId', {
        ...card,
        'extensions': {
          ...card['extensions'] as Map,
          characterSheetKey: srd.sheet(cls: 'barbarian').toJson(),
        },
      });
      final states = EngineStateStore(database);
      Future<MechanicalState> ari() async =>
          (await states.mechanicalState(campaignId, 'user-$campaignId'))!;
      Future<void> fresh() => states.saveMechanicalState(
        campaignId,
        'user-$campaignId',
        MechanicalState.validate({
          'armor_class': 1,
          'hit_points_current': 500,
          'hit_points_maximum': 500,
          'resources': {'rage': 2},
        }, const EngineEnv()),
      );
      await fresh();
      // Undo goes back to what the turn before kept.
      await play([reply()]);
      final begun = plan(
        [
          {'attacker': 'Ari', 'target': 'Bandit'},
        ],
        foes: [
          {'name': 'Bandit', 'like': 'Bandit'},
        ],
      );
      // The story says it too; it is not spent twice.
      final again = reply([
        {
          'type': 'mechanical_change',
          'updates': {
            'character': 'player',
            'change': 'resource_spent',
            'resource': 'rage',
          },
        },
      ]);

      await play([begun, again], checks: true, use: const ItemUse('Rage'));
      expect((await ari()).remainingResources['rage'], 1);
      expect((await ari()).conditions, ['raging']);
      final turn = (await store().listTurns(campaignId)).last;
      expect(
        savedAttackRolls(turn['outcomes']),
        contains('Ari flies into a Rage.'),
      );
      expect(TurnRecord.fromJson(turn).use!.source, 'Rage');

      await store().undoLastTurn(campaignId);
      expect((await ari()).remainingResources['rage'], 2);
      expect((await ari()).conditions, isEmpty);

      final typed = jsonEncode({
        ...jsonDecode(begun) as Map<String, dynamic>,
        'powers': [
          {'who': 'Ari', 'power': 'rage'},
        ],
      });
      await play([typed, again], checks: true);
      expect(sent(0), contains('Ari can use: rage.'));
      expect((await ari()).remainingResources['rage'], 1);
      expect((await ari()).conditions, ['raging']);
    },
  );

  test('initiative gives a barbarian their Rage back (#1376)', () async {
    await start();
    await EncountersStore(database).request(campaignId, on: false);
    final card = (await database.get('characters', 'user-$campaignId'))!;
    await database.put('characters', 'user-$campaignId', {
      ...card,
      'extensions': {
        ...card['extensions'] as Map,
        characterSheetKey: srd
            .sheet(
              cls: 'barbarian',
              subclass: 'path-of-the-berserker',
              level: 15,
            )
            .toJson(),
      },
    });
    final states = EngineStateStore(database);
    await states.saveMechanicalState(
      campaignId,
      'user-$campaignId',
      MechanicalState.validate({
        'hit_points_current': 100,
        'hit_points_maximum': 100,
        'resources': {'rage': 5, 'persistent_rage': 1},
        'resources_spent': {'rage': 5},
      }, const EngineEnv()),
    );
    await play([reply()]);
    final trace = await play([
      plan(
        const [],
        foes: [
          {'name': 'Bandit', 'like': 'Bandit'},
        ],
      ),
      reply(),
    ], checks: true);
    expect(trace.foes, 1);
    final after = (await states.mechanicalState(
      campaignId,
      'user-$campaignId',
    ))!;
    expect(after.remainingResources['rage'], 5);
    expect(after.remainingResources['persistent_rage'], 0);
    expect(sent(1), contains('Persistent Rage'));
  });

  test('arrows are spent once, and half come back after (#1135)', () async {
    await start();
    await EncountersStore(database).request(campaignId, on: false);
    final card = (await database.get('characters', 'user-$campaignId'))!;
    await database.put('characters', 'user-$campaignId', {
      ...card,
      'extensions': {
        ...card['extensions'] as Map,
        characterSheetKey: srd.sheet(cls: 'fighter').toJson(),
      },
    });
    final states = EngineStateStore(database);
    await states.saveMechanicalState(
      campaignId,
      'user-$campaignId',
      MechanicalState.validate({
        'armor_class': 30,
        'inventory': ['Longbow', 'Arrows (20)'],
        'hit_points_current': 500,
        'hit_points_maximum': 500,
      }, const EngineEnv()),
    );
    // Undo goes back to what the turn before kept.
    await play([reply()]);
    // The story says it too.
    final again = reply([
      {
        'type': 'mechanical_change',
        'updates': {
          'character': 'player',
          'change': 'item_used',
          'item': 'Arrows',
        },
      },
    ]);
    var shots = 0;
    TurnTrace last;
    do {
      last = await play([
        plan(
          [
            {'attacker': 'Ari', 'target': 'Bandit', 'with': 'Longbow'},
          ],
          foes: [
            if (shots == 0) {'name': 'Bandit', 'like': 'Bandit'},
          ],
          holding: ['Bandit'],
        ),
        again,
      ], checks: true);
      shots++;
      final held = (await states.mechanicalState(
        campaignId,
        'user-$campaignId',
      ))!.inventory;
      final spent = last.fightEnded.isEmpty ? shots : shots - shots ~/ 2;
      expect(held, contains('Arrows (x${20 - spent})'), reason: 'shot $shots');
    } while (last.fightEnded.isEmpty && shots < 18);
    expect(last.fightEnded, isNotEmpty);
  });

  test(
    'attuning raises armor class, and a wand spends charges (#1135)',
    () async {
      await start();
      await EncountersStore(database).request(campaignId, on: false);
      final card = (await database.get('characters', 'user-$campaignId'))!;
      await database.put('characters', 'user-$campaignId', {
        ...card,
        'mechanical': {'armor_class': 12},
        'extensions': {
          ...card['extensions'] as Map,
          characterSheetKey: srd.sheet(cls: 'fighter').toJson(),
        },
      });
      final states = EngineStateStore(database);
      Future<MechanicalState> ari() async =>
          (await states.mechanicalState(campaignId, 'user-$campaignId'))!;
      await states.saveMechanicalState(
        campaignId,
        'user-$campaignId',
        MechanicalState.validate({
          'armor_class': 12,
          'hit_points_current': 500,
          'hit_points_maximum': 500,
          'inventory': ['Ring of Protection', 'Wand of Magic Missiles'],
        }, const EngineEnv()),
      );
      await play([reply()]);
      final attuning = jsonEncode({
        'check': null,
        'attune': [
          {'who': 'Ari', 'item': 'Ring of Protection', 'on': true},
        ],
      });
      // Putting it on is not attuning, whatever the model says.
      await play(
        [attuning, reply()],
        checks: true,
        input: 'Ari puts on the ring.',
      );
      expect((await ari()).attuned, isEmpty);

      await play(
        [attuning, reply()],
        checks: true,
        input: 'Ari rests a while, attuning to the ring.',
      );
      expect(sent(0), contains('Ari can attune to: Ring of Protection'));
      expect(sent(1), contains('is attuned to it'));
      expect((await ari()).attuned, ['ring of protection']);
      expect((await ari()).armorClass, 13);

      final used = reply([
        {
          'type': 'mechanical_change',
          'updates': {
            'character': 'player',
            'change': 'item_used',
            'item': 'Wand of Magic Missiles',
          },
        },
      ]);
      await play([
        plan(
          [
            {
              'attacker': 'Ari',
              'target': 'Bandit',
              'with': 'Wand of Magic Missiles',
            },
          ],
          foes: [
            {'name': 'Bandit', 'like': 'Bandit'},
          ],
        ),
        used,
      ], checks: true);
      expect((await ari()).chargesSpent, {'wand of magic missiles': 1});
      expect((await ari()).inventory, contains('Wand of Magic Missiles'));
      // A later turn reads the state again and keeps both (#1460).
      await play([reply()]);
      expect((await ari()).attuned, ['ring of protection']);
      expect((await ari()).chargesSpent, {'wand of magic missiles': 1});
    },
  );

  test('what the player picked is used before the story (#1317)', () async {
    await start();
    await EncountersStore(database).request(campaignId, on: false);
    final card = (await database.get('characters', 'user-$campaignId'))!;
    await database.put('characters', 'user-$campaignId', {
      ...card,
      'extensions': {
        ...card['extensions'] as Map,
        characterSheetKey: srd.sheet(cls: 'fighter').toJson(),
      },
    });
    final states = EngineStateStore(database);
    Future<MechanicalState> ari() async =>
        (await states.mechanicalState(campaignId, 'user-$campaignId'))!;
    await states.saveMechanicalState(
      campaignId,
      'user-$campaignId',
      MechanicalState.validate({
        'hit_points_current': 1,
        'hit_points_maximum': 40,
        'inventory': ['Potion of Healing (x2)'],
      }, const EngineEnv()),
    );

    // Undo goes back to what the turn before kept.
    await play([reply()]);

    // The story says it again; it is done once.
    await play([
      reply([
        {
          'type': 'mechanical_change',
          'updates': {'character': 'player', 'change': 'healing'},
        },
        {
          'type': 'mechanical_change',
          'updates': {
            'character': 'player',
            'change': 'item_used',
            'item': 'Potion of Healing',
          },
        },
      ]),
    ], use: const ItemUse('Potion of Healing'));
    expect(requests, hasLength(1));
    expect(sent(0), contains('[used]'));
    expect((await ari()).inventory, ['Potion of Healing']);
    final healed = (await ari()).hitPointsCurrent!;
    expect(healed, inInclusiveRange(5, 11));
    final turn = TurnRecord.fromJson(
      (await store().listTurns(campaignId)).last,
    );
    expect(turn.use!.source, 'Potion of Healing');
    expect(turn.checks.join(' '), contains('Potion of Healing'));
    expect(turn.warnings, isEmpty);

    await store().undoLastTurn(campaignId);
    expect((await ari()).inventory, ['Potion of Healing (x2)']);
    expect((await ari()).hitPointsCurrent, 1);

    // One they do not carry is not used, and they are told.
    await play([reply()], use: const ItemUse('Potion of Greater Healing'));
    expect((await ari()).hitPointsCurrent, 1);
    expect(sent(0), contains('It did not happen.'));
    expect(
      savedWarnings((await store().listTurns(campaignId)).last['outcomes'])
          .single,
      contains('does not have that potion'),
    );
  });

  test('a rest in the middle of a fight is refused (#1125)', () async {
    await start();
    final states = EngineStateStore(database);
    await states.saveMechanicalState(
      campaignId,
      'user-$campaignId',
      MechanicalState.validate({
        'armor_class': 30,
        'hit_points_current': 5,
        'hit_points_maximum': 500,
      }, const EngineEnv()),
    );
    await play([plan(const []), reply()], checks: true);
    expect(await fight(), isNotNull);
    await play([
      plan(const []),
      reply([
        {
          'type': 'mechanical_change',
          'updates': {'character': 'player', 'change': 'long_rest'},
        },
      ]),
    ], checks: true);
    expect(
      savedWarnings((await store().listTurns(campaignId)).last['outcomes'])
          .single,
      contains('nobody can rest during a fight'),
    );
    final ari = await states.mechanicalState(campaignId, 'user-$campaignId');
    expect(ari!.hitPointsCurrent, lessThanOrEqualTo(5));
    expect(ari.longRestEnded, isNull);
  });

  test('a used breath weapon is kept as used on the turn (#1115)', () async {
    await start();
    await EngineStateStore(database).saveMechanicalState(
      campaignId,
      'user-$campaignId',
      MechanicalState.validate({
        'hit_points_current': 500,
        'hit_points_maximum': 500,
      }, const EngineEnv()),
    );
    final dragon = plan(
      const [],
      foes: [
        {'name': 'Wyrm', 'like': 'Adult Red Dragon'},
      ],
    );
    // Turned on, it acts on the turn it comes.
    await play([dragon, reply()], checks: true);
    final turn = (await store().listTurns(campaignId)).last;
    expect(
      savedAttackRolls(turn['outcomes']),
      contains(contains('attacks Ari with Fire Breath')),
    );
    final foe = (await fight())!.foes.firstWhere((foe) => foe.name == 'Wyrm');
    expect(foe.spent, isTrue);
  });

  test('with Ari down, the foes still fight a companion (#1116)', () async {
    await start();
    await play([plan(const []), reply()], checks: true);
    final foe = (await fight())!.foes.first.name;
    final states = EngineStateStore(database);
    const env = EngineEnv();
    await states.saveMechanicalState(
      campaignId,
      'npc-$campaignId',
      MechanicalState.validate({
        'hit_points_current': 500,
        'hit_points_maximum': 500,
      }, env),
    );
    await play([
      plan([
        {'attacker': 'Edrin', 'target': foe},
      ]),
      reply(),
    ], checks: true);
    expect((await fight())!.allies, {'Edrin'});
    // What a check is against is not asked in a fight.
    expect(sent(0), contains('"attacks"'));
    expect(sent(0), isNot(contains('"against"')));
    await states.saveMechanicalState(
      campaignId,
      'user-$campaignId',
      MechanicalState.validate({
        'hit_points_current': 0,
        'hit_points_maximum': 10,
        'conditions': ['unconscious'],
      }, env),
    );
    // A turn whose death save does not revive Ari.
    turnNumber = 20;
    // No check is asked of one who is dying: the only request is the story.
    final trace = await play([reply()], checks: true);
    expect(requests, hasLength(1));
    expect(trace.attacksRolled, greaterThan(0));
    final rolls = savedAttackRolls(
      (await store().listTurns(campaignId)).last['outcomes'],
    );
    expect(rolls, everyElement(isNot(contains('attacks Ari'))));
  });

  test('a won fight pays XP and coin once, and Undo takes it back', () async {
    // No encounters: only the Bandit the action turns on.
    await saveCampaignRows(
      database,
      campaignId,
      campaign: {
        'play_style': 'rules',
        'engine_rules': {'level_up_by': 'experience'},
      },
    );
    final states = EngineStateStore(database);
    await states.saveMechanicalState(
      campaignId,
      'user-$campaignId',
      MechanicalState.validate({
        'level': 1,
        'inventory': ['Longbow'],
        'hit_points_current': 500,
        'hit_points_maximum': 500,
      }, const EngineEnv()),
    );
    Future<MechanicalState> ari() async =>
        (await states.mechanicalState(campaignId, 'user-$campaignId'))!;
    TurnTrace last;
    do {
      last = await play([
        plan(
          [
            {'attacker': 'Ari', 'target': 'Bandit'},
          ],
          foes: [
            {'name': 'Bandit', 'like': 'Bandit'},
          ],
          holding: ['Bandit'],
        ),
        // The story's own XP for the fight is not counted.
        reply([
          hurt('player', {'change': 'xp_gained', 'amount': 500}),
        ]),
      ], checks: true);
    } while (await fight() != null && turnNumber < 40);
    expect(last.fightEnded, 'no foe left');
    final after = await ari();
    // A Bandit is challenge 1/8: 25 XP, and 2d6 silver.
    expect(after.experiencePoints, 25);
    expect(sent(1), contains('are found on the fallen'));
    expect(after.inventory.join(' '), contains('SP'));

    await store().undoLastTurn(campaignId);
    final before = await ari();
    expect(before.experiencePoints ?? 0, 0);
    expect(before.inventory, ['Longbow']);
  });

  test('XP is split with those who fought beside you (#1130)', () async {
    await saveCampaignRows(
      database,
      campaignId,
      campaign: {
        'play_style': 'rules',
        'engine_rules': {'level_up_by': 'experience'},
      },
    );
    final states = EngineStateStore(database);
    for (final id in ['user-$campaignId', 'npc-$campaignId']) {
      await states.saveMechanicalState(
        campaignId,
        id,
        MechanicalState.validate({
          'level': 1,
          'inventory': ['Longbow'],
          'hit_points_current': 500,
          'hit_points_maximum': 500,
        }, const EngineEnv()),
      );
    }
    do {
      await play([
        plan(
          [
            {'attacker': 'Ari', 'target': 'Bandit'},
            {'attacker': 'Edrin', 'target': 'Bandit'},
          ],
          foes: [
            {'name': 'Bandit', 'like': 'Bandit'},
          ],
          holding: ['Bandit'],
        ),
        reply(),
      ], checks: true);
    } while (await fight() != null && turnNumber < 40);
    final turns = await store().listTurns(campaignId);
    expect(foughtBeside(turns), {'Edrin'});
    // A Bandit's 25 XP, half each, rounded down.
    expect(
      (await states.mechanicalState(
        campaignId,
        'user-$campaignId',
      ))!.experiencePoints,
      12,
    );
  });

  test('damage the model proposes never counts', () async {
    await start();
    await play([plan(const []), reply()], checks: true);
    final foe = (await fight())!.foes.first;
    // An amount of its own is refused, and nothing changes.
    final trace = await play([
      reply([
        hurt(foe.name, {'amount': 5}),
      ]),
    ]);
    expect((await fight())!.foes.first.hitPoints, foe.hitPoints);
    expect(
      trace.mechanicalRejectionReasons,
      contains('the engine rolls damage: it needs a severity'),
    );
    // Harm that is no attack: the engine rolls it, whatever the amount said.
    await play([
      reply([
        hurt(foe.name, {'severity': 'minor', 'amount': 900}),
      ]),
    ]);
    final left = (await fight())!.foes.first.hitPoints;
    expect(foe.hitPoints - left, inInclusiveRange(1, 12));
    // What healing names is passed over on damage.
    final named = await play([
      reply([
        hurt(foe.name, {
          'severity': 'minor',
          'with': 'dart trap',
          'by': 'trap',
        }),
      ]),
    ]);
    expect(named.mechanicalRejectionReasons, isNull);
    final hurtAgain = (await fight())!.foes.first.hitPoints;
    expect(hurtAgain, lessThan(left));
    // Told again after a rolled attack, it is not done twice.
    await play([
      plan(
        [
          {'attacker': 'Ari', 'target': foe.name},
        ],
        holding: [foe.name],
      ),
      reply([
        hurt(foe.name, {'severity': 'deadly'}),
      ]),
    ], checks: true);
    final roll = savedAttackRolls(
      (await store().listTurns(campaignId)).last['outcomes'],
    ).firstWhere((line) => line.startsWith('Ari attacks'));
    final done = int.parse(RegExp(r'for (\d+) ').firstMatch(roll)?[1] ?? '0');
    expect((await fight())?.foes.first.hitPoints ?? 0, hurtAgain - done);
  });

  test(
    'an attack on someone new starts the fight before the narration',
    () async {
      await start();
      await EncountersStore(database).request(campaignId, on: false);
      await play([
        plan(
          [
            {'attacker': 'Ari', 'target': 'Bandit', 'with': 'Longbow'},
          ],
          foes: [
            {'name': 'Bandit', 'like': 'Bandit', 'count': 2},
          ],
        ),
        reply(),
      ], checks: true);
      expect(sent(1), contains('- Bandit 1: '));
      expect(sent(1), contains('Ari attacks Bandit 1'));
      // Both strike back on the same turn, each in its place in the order.
      final turn = (await store().listTurns(campaignId)).last;
      final rolls = savedAttackRolls(turn['outcomes']);
      expect(rolls, hasLength(3));
      expect(
        rolls.where((line) => line.startsWith('Ari attacks')),
        hasLength(1),
      );
      // Both of a kind share one roll, and the order is kept with the fight.
      final begun = (await fight())!;
      expect({for (final foe in begun.foes) foe.initiative}, hasLength(1));
      expect(begun.initiative.keys, contains('Ari'));
      final order = initiativeLine(begun)!;
      expect(order, startsWith('Initiative: '));
      expect(order, contains('Bandit 2 ${begun.foes.last.initiative}'));
      // A later turn, undone, leaves the order as it was.
      await play([plan(const []), reply()], checks: true);
      await store().undoLastTurn(campaignId);
      expect(initiativeLine((await fight())!), order);
      expect((await fight())!.foes, hasLength(2));
    },
  );

  test('no other encounter is rolled while a fight is on', () async {
    await start();
    await play([reply()]);
    final names = [for (final foe in (await fight())!.foes) foe.name];
    // Past the cooldown, with the fight kept alive by damage each turn.
    for (var i = 0; i < 12; i++) {
      final trace = await play([
        reply([
          {
            'type': 'mechanical_change',
            'updates': {
              'character': names.first,
              'change': i.isEven ? 'condition_added' : 'condition_removed',
              'condition': 'prone',
            },
          },
        ]),
      ]);
      expect(trace.encounter, '');
    }
    expect([for (final foe in (await fight())!.foes) foe.name], names);
  });

  test('a Story campaign keeps no fight, and is not told of any', () async {
    await start(style: 'narrative');
    final trace = await play([
      reply([
        {
          'type': 'fight',
          'updates': {
            'change': 'started',
            'foes': [
              {'name': 'Wolf'},
            ],
          },
        },
      ]),
    ]);
    expect(trace.encounter, 'creature');
    expect(sent(0), isNot(contains('Fights: the engine keeps')));
    expect(await fight(), isNull);
  });

  test('with encounters off, fights are still the engine\'s', () async {
    await saveCampaignRows(
      database,
      campaignId,
      campaign: {'play_style': 'rules'},
    );
    final trace = await play([
      plan(
        [
          {'attacker': 'Ari', 'target': 'Bandit'},
        ],
        foes: [
          {'name': 'Bandit', 'like': 'Bandit', 'count': 2},
        ],
      ),
      reply([
        hurt('player', {'amount': 7}),
      ]),
    ], checks: true);
    expect(trace.attacksRolled, 3);
    expect(sent(1), contains('Ari attacks Bandit 1'));
    expect((await fight())!.foes, hasLength(2));
    // Nothing comes on its own.
    expect(trace.encounter, '');
    expect(
      (await play([plan(const []), reply()], checks: true)).attacksRolled,
      2,
    );
  });

  test('a trap attacks once and starts no fight (#1237)', () async {
    await saveCampaignRows(
      database,
      campaignId,
      campaign: {'play_style': 'rules'},
    );
    final attacks = [
      {'attacker': 'Dart Trap', 'target': 'Ari', 'with': 'darts'},
    ];
    final foes = [
      {'name': 'Dart Trap', 'like': 'Trap'},
    ];
    final sprung = await play([
      plan(attacks, foes: foes),
      reply([
        {
          'type': 'fight',
          'updates': {'change': 'started', 'foes': foes},
        },
      ]),
    ], checks: true);
    expect(sprung.attacksRolled, 1);
    expect(sent(1), contains('Dart Trap attacks Ari'));
    expect(await fight(), isNull);
    // It does not strike again by itself.
    expect(
      (await play([plan(const []), reply()], checks: true)).attacksRolled,
      0,
    );

    // A saving throw is the trap's roll: it does not attack as well.
    final saved = await play([
      jsonEncode({
        'check': {
          'kind': 'saving_throw',
          'ability': 'dexterity',
          'skill': null,
          'difficulty': 'moderate',
          'reason': 'Darts fly.',
        },
        'attacks': attacks,
        'foes': foes,
      }),
      reply(),
    ], checks: true);
    expect(saved.checkRolled, isTrue);
    expect(saved.attacksRolled, 0);
  });

  test(
    'an attack that follows a check waits on it, when the reply says so',
    () async {
      await start();
      await EngineStateStore(database).saveMechanicalState(
        campaignId,
        'user-$campaignId',
        MechanicalState.validate({
          'hit_points_current': 500,
          'hit_points_maximum': 500,
        }, const EngineEnv()),
      );
      String leap(bool? needs) => jsonEncode({
        'check': {
          'kind': 'skill',
          'ability': 'strength',
          'skill': 'athletics',
          'difficulty': 'moderate',
          'reason': 'A wide gap.',
        },
        'attacks_need_check': ?needs,
        'attacks': [
          {'attacker': 'Ari', 'target': 'Bandit'},
        ],
        'foes': [
          {'name': 'Bandit', 'like': 'Bandit', 'count': 6},
        ],
        'holding': ['Bandit'],
      });
      Future<(TurnTrace, bool)> turn(bool needs) async {
        final trace = await play([leap(needs), reply()], checks: true);
        expect(trace.checkRolled, isTrue);
        final saved = (await store().listTurns(campaignId)).last;
        final success = '${saved['outcomes']}'.contains('success: true');
        await store().undoLastTurn(campaignId);
        return (trace, success);
      }

      final seen = <bool>{};
      while (seen.length < 2 && turnNumber < 40) {
        final (trace, success) = await turn(true);
        expect(trace.attacksRolled, success ? 1 : 0);
        seen.add(success);
      }
      expect(seen, {true, false});
      // An attack that happens either way is rolled whatever the check gave.
      for (var i = 0; i < 6; i++) {
        expect((await turn(false)).$1.attacksRolled, 1);
      }
      // A reply in the old format: an attack is not a check as well.
      final old = await play([leap(null), reply()], checks: true);
      expect(old.checkRolled, isFalse);
      expect(old.attacksRolled, 1);
      await store().undoLastTurn(campaignId);
      // Unless the action's own words put an obstacle before the attack.
      final results = <bool>{};
      while (results.length < 2 && turnNumber < 80) {
        final trace = await play(
          [leap(null), reply()],
          checks: true,
          input: 'Ari leaps the chasm and stabs the bandit.',
        );
        expect(trace.checkRolled, isTrue);
        final saved = (await store().listTurns(campaignId)).last;
        final success = '${saved['outcomes']}'.contains('success: true');
        expect(trace.attacksRolled, success ? 1 : 0);
        results.add(success);
        await store().undoLastTurn(campaignId);
      }
      expect(results, {true, false});
    },
  );

  test('healing takes no amount from the model', () async {
    await start();
    final states = EngineStateStore(database);
    await states.saveMechanicalState(
      campaignId,
      'user-$campaignId',
      MechanicalState.validate({
        'hit_points_current': 1,
        'hit_points_maximum': 900,
      }, const EngineEnv()),
    );
    await play([
      reply([
        {
          'type': 'mechanical_change',
          'updates': {
            'character': 'player',
            'change': 'healing',
            'with': 'Potion of Healing',
            'amount': 500,
          },
        },
      ]),
    ]);
    final state = await states.mechanicalState(campaignId, 'user-$campaignId');
    expect(state!.hitPointsCurrent, inInclusiveRange(5, 11));
  });
}
