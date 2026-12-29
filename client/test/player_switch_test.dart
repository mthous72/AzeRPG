// After a death the player can carry on as one of the campaign's other
// characters (#1330).
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/screens/widgets/play/death_note.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:azerpg_client/services/campaigns/campaign_duplicator.dart';
import 'package:azerpg_client/services/campaigns/player_switch.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/device_turn_engine.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'engine/srd_support.dart' as srd;
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';

MechanicalState _state(Map<String, Object?> json) =>
    MechanicalState.validate({'level': 3, 'hit_points_maximum': 20, ...json});

final _dead = _state({
  'hit_points_current': 0,
  'conditions': ['unconscious', 'dead'],
  'inventory': ['Lantern'],
  'experience_points': 1500,
});

final _living = _state({'hit_points_current': 12});

/// Campaign `c`: Ari, dead, with Edrin as the main NPC and Mira as another.
Future<MemoryDatabase> _campaign({
  Map<String, dynamic> campaign = const {},
  int? miraAge = 30,
}) async {
  final database = MemoryDatabase();
  await saveCampaignRows(
    database,
    'c',
    campaign: {
      'additional_npc_ids': ['mira'],
      ...campaign,
    },
  );
  await database.put('characters', 'mira', {
    'id': 'mira',
    'name': 'Mira',
    'role': 'npc',
    'description': 'A scout.',
    if (miraAge != null)
      'extensions': {
        'story': {'age': miraAge},
      },
  });
  final state = EngineStateStore(database);
  await state.saveMechanicalState('c', 'user-c', _dead);
  await state.saveMechanicalState('c', 'mira', _living);
  return database;
}

Future<Map<String, dynamic>> _row(MemoryDatabase database, [String id = 'c']) =>
    database.get('campaigns', id).then((row) => row!);

DirectTurnProvider _provider(MemoryDatabase database, List<String> requests) =>
    DirectTurnProvider(
      store: LocalTurnStore(database, recapLabel: 'Recap'),
      sx5: Sx5Loader(sourceUrl: ''),
      openRouter: OpenRouterClient(
        keyStore: FakeKeyStore(key: 'sk-test'),
        httpClient: MockClient.streaming((request, body) async {
          requests.add(utf8.decode(await body.toBytes()));
          return sseResponse([
            openRouterDelta(
              jsonEncode({'narration': 'The rain goes on.', 'proposals': []}),
            ),
            openRouterDone,
          ]);
        }),
      ),
    );

Future<void> _play(DirectTurnProvider provider, int number) => provider
    .stream(
      TurnTrace('r$number'),
      campaignId: 'c',
      playerInput: 'I wait.',
      turnId: 'turn-$number',
    )
    .drain<void>();

/// Ari has a level 3 fighter's sheet; Tovin is a saved level 1 cleric who is
/// not in the campaign.
Future<void> _withNewcomer(MemoryDatabase database, {int? age = 25}) async {
  Map<String, dynamic> extensions(String cls, int level, int? age) => {
    characterSheetKey: srd
        .sheet(cls: cls, level: level, subclass: level < 3 ? null : 'champion')
        .json,
    if (age != null) 'story': {'age': age},
  };
  final ari = (await database.get('characters', 'user-c'))!;
  await database.put('characters', 'user-c', {
    ...ari,
    'extensions': extensions('fighter', 3, 30),
  });
  await database.put('characters', 'tovin', {
    'id': 'tovin',
    'name': 'Tovin',
    'role': 'user',
    'description': 'A pilgrim.',
    'extensions': extensions('cleric', 1, age),
    'mechanical': {
      'level': 1,
      'hit_points_current': 8,
      'hit_points_maximum': 9,
      'inventory': ['Holy Symbol'],
    },
  });
}

void main() {
  test('the chosen NPC becomes the player, with the XP', () async {
    final database = await _campaign();

    await PlayerSwitches(database).playAs('c', 'mira');

    final row = await _row(database);
    expect(row['user_character_id'], 'mira');
    expect(row['primary_npc_id'], 'npc-c');
    expect(row['additional_npc_ids'], ['user-c']);
    final copies = row['character_copies'] as Map;
    expect((copies['mira'] as Map)['role'], 'user');
    expect((copies['user-c'] as Map)['role'], 'npc');
    final mira = (await EngineStateStore(database)
        .mechanicalState('c', 'mira'))!;
    expect(mira.experiencePoints, 1500);
    expect(mira.hitPointsCurrent, 12);
    expect(mira.inventory, isEmpty);
    // The saved cards stay as they are.
    expect((await database.get('characters', 'mira'))!['role'], 'npc');
  });

  test('taking over the main NPC leaves the campaign without one', () async {
    final database = await _campaign();

    await PlayerSwitches(database).playAs('c', 'npc-c');

    final row = await _row(database);
    expect(row['user_character_id'], 'npc-c');
    expect(row, isNot(contains('primary_npc_id')));
    expect(row['additional_npc_ids'], ['mira', 'user-c']);
  });

  test('only a dead player character is replaced, by a living one', () async {
    final database = await _campaign();
    final switches = PlayerSwitches(database);
    final state = EngineStateStore(database);

    await state.saveMechanicalState('c', 'mira', _dead);
    await expectLater(
      switches.playAs('c', 'mira'),
      throwsA(isA<PlayerSwitchException>()),
    );
    await expectLater(
      switches.playAs('c', 'user-c'),
      throwsA(isA<PlayerSwitchException>()),
    );
    await state.saveMechanicalState('c', 'user-c', _living);
    await expectLater(
      switches.playAs('c', 'npc-c'),
      throwsA(isA<PlayerSwitchException>()),
    );
  });

  test('a relationship campaign keeps its player character', () async {
    final database = await _campaign(
      campaign: {'campaign_type': 'relationship'},
    );

    await expectLater(
      PlayerSwitches(database).playAs('c', 'mira'),
      throwsA(isA<PlayerSwitchException>()),
    );
    final menu = await _provider(database, []).loadUses('c');
    expect(menu?.successors ?? const [], isEmpty);
  });

  test(
    'the menu offers the living, and the next turn says who plays',
    () async {
      final database = await _campaign();
      final requests = <String>[];
      final provider = _provider(database, requests);

      final menu = (await provider.loadUses('c'))!;
      expect(menu.successors.map((one) => one.name), ['Edrin', 'Mira']);

      await _play(provider, 1);
      await provider.playAs('c', 'mira');
      requests.clear();
      await _play(provider, 2);
      expect(requests.join(), contains('[new player character]'));
      expect(requests.join(), contains('Ari has died and stays dead.'));
      expect(requests.join(), contains('the player plays Mira'));

      requests.clear();
      await _play(provider, 3);
      expect(requests.join(), isNot(contains('[new player character]')));
    },
  );

  test('Undo takes the switch back only when it reaches past it', () async {
    final database = await _campaign();
    final provider = _provider(database, []);
    await _play(provider, 1);
    await provider.playAs('c', 'npc-c');
    await _play(provider, 2);
    final state = EngineStateStore(database);

    // The new character's first turn: still theirs, with the XP.
    await provider.undoLastTurn('c');
    expect((await _row(database))['user_character_id'], 'npc-c');
    expect((await state.mechanicalState('c', 'npc-c'))!.experiencePoints, 1500);

    // Past the switch: the old character again.
    await provider.undoLastTurn('c');
    final row = await _row(database);
    expect(row['user_character_id'], 'user-c');
    expect(row['primary_npc_id'], 'npc-c');
    expect(row['additional_npc_ids'], ['mira']);
    expect(row, isNot(contains('player_switches')));
    final copies = row['character_copies'] as Map;
    expect((copies['user-c'] as Map)['role'], 'user');
    expect((copies['npc-c'] as Map)['role'], 'npc');
  });

  test('a copied campaign keeps the switch and can take it back', () async {
    final database = await _campaign();
    final provider = _provider(database, []);
    await _play(provider, 1);
    await provider.playAs('c', 'mira');

    final copy = await CampaignDuplicator(database).branch('c', sequence: 1);

    final row = await _row(database, copy.id);
    final player = row['user_character_id'] as String;
    final dead = (row['additional_npc_ids'] as List).single as String;
    expect((await database.get('characters', player))!['name'], 'Mira');
    expect((await database.get('characters', dead))!['name'], 'Ari');
    final made = playerSwitches(row).single;
    expect((made.to, made.from), (player, dead));
  });

  test('a merge of later turns brings the switch with it', () async {
    final database = await _campaign();
    final provider = _provider(database, []);
    await _play(provider, 1);
    final other = MemoryDatabase();
    Future<void> carryOver() async {
      final porter = CampaignPorter(other);
      final plan = await porter.plan(
        CampaignBundle.decode(await CampaignPorter(database).export(['c'])),
      );
      await porter.apply(plan);
    }

    await carryOver();
    await provider.playAs('c', 'mira');
    await _play(provider, 2);
    await carryOver();

    final row = await _row(other);
    expect(row['user_character_id'], 'mira');
    expect(row['additional_npc_ids'], ['user-c']);
    expect(playerSwitches(row).single.from, 'user-c');
  });

  for (final (age, what) in [(16, 'under 18'), (null, 'of unknown age')]) {
    test('a new player character $what keeps the limits', () async {
      final database = await _campaign(miraAge: age);
      final engine = DeviceTurnEngine(
        LocalTurnStore(database, recapLabel: 'Recap'),
      );

      await PlayerSwitches(database).playAs('c', 'mira');

      final ages = (await engine.loadTurn('c', TurnTrace('ages'))).ages;
      expect(ages.allAdults, isFalse);
      final member = [...ages.minors, ...ages.unknown].single;
      expect((member.id, member.name), ('mira', 'Mira'));
      expect(member.role, CastRole.player);
    });
  }

  test('a saved player character can join at the same level', () async {
    final database = await _campaign();
    await _withNewcomer(database);
    final switches = PlayerSwitches(database);
    // One with a member's name is not offered.
    await database.put('characters', 'other-mira', {
      'id': 'other-mira',
      'name': 'mira',
      'role': 'user',
    });
    expect((await switches.newcomers('c')).map((one) => one.name), ['Tovin']);
    await expectLater(
      switches.playAs('c', 'other-mira'),
      throwsA(isA<PlayerSwitchException>()),
    );

    await switches.playAs('c', 'tovin');

    final row = await _row(database);
    expect(row['user_character_id'], 'tovin');
    expect(row['primary_npc_id'], 'npc-c');
    expect(row['additional_npc_ids'], ['mira', 'user-c']);
    final copy = Map<String, dynamic>.from(
      (row['character_copies'] as Map)['tovin'] as Map,
    );
    expect(characterSheetOf(copy)!.level, 3);
    final mechanical = copy['mechanical'] as Map;
    expect(mechanical['level'], 3);
    expect(mechanical['hit_points_current'], mechanical['hit_points_maximum']);
    final state = await EngineStateStore(database)
        .mechanicalState('c', 'tovin');
    expect(state!.experiencePoints, 1500);
    expect(state.inventory, ['Holy Symbol']);
    // The saved card keeps its level.
    final saved = (await database.get('characters', 'tovin'))!;
    expect(characterSheetOf(saved)!.level, 1);
  });

  test('Undo sends a newcomer away again', () async {
    final database = await _campaign();
    await _withNewcomer(database);
    final requests = <String>[];
    final provider = _provider(database, requests);
    await _play(provider, 1);
    expect((await provider.loadUses('c'))!.canBringNew, isTrue);
    await provider.playAs('c', 'tovin');
    requests.clear();
    await _play(provider, 2);
    expect(requests.join(), contains('who was not with them until now'));

    await provider.undoLastTurn('c');
    await provider.undoLastTurn('c');

    final row = await _row(database);
    expect(row['user_character_id'], 'user-c');
    expect(row['additional_npc_ids'], ['mira']);
    expect(row['character_copies'] as Map, isNot(contains('tovin')));
    expect(await database.get('characters', 'tovin'), isNotNull);
  });

  for (final (age, what) in [(16, 'under 18'), (null, 'of unknown age')]) {
    test('a newcomer $what brings the limits with them', () async {
      final database = await _campaign();
      await _withNewcomer(database, age: age);
      final engine = DeviceTurnEngine(
        LocalTurnStore(database, recapLabel: 'Recap'),
      );
      expect(
        (await engine.loadTurn('c', TurnTrace('ages'))).ages.allAdults,
        isTrue,
      );

      await PlayerSwitches(database).playAs('c', 'tovin');

      final ages = (await engine.loadTurn('c', TurnTrace('ages'))).ages;
      expect(ages.allAdults, isFalse);
      final member = [...ages.minors, ...ages.unknown].single;
      expect((member.id, member.role), ('tovin', CastRole.player));
    });
  }

  testWidgets('on the play screen, a new character takes over', (tester) async {
    final database = await _campaign();
    await _withNewcomer(database);
    final provider = _provider(database, []);
    await tester.runAsync(() => _play(provider, 1));
    await tester.pumpWidget(
      MaterialApp(
        home: ConversationPage(
          campaignId: 'c',
          cache: SecureStorageCacheStore(MemoryStorage()),
          streamClient: TurnStreamClient(
            mode: ProviderMode.direct,
            localDatabase: database,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('death-play-as')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('play-as-new')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('play-as-tovin')));
    await tester.pumpAndSettle();

    expect((await _row(database))['user_character_id'], 'tovin');
    expect(find.byKey(const Key('death-play-as')), findsNothing);
  });

  testWidgets('the death note offers to play someone else', (tester) async {
    var asked = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DeathNote(
            name: 'Ari',
            revivals: const [],
            busy: false,
            onUndo: null,
            onRevive: null,
            onCarryOn: () {},
            onPlayAs: () => asked++,
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('death-play-as')));
    expect(asked, 1);
  });
}
