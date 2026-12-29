// A relationship campaign that follows more than its main NPC (#1158).
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/engine_campaign.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_database_api.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:azerpg_client/screens/campaign_cast_page.dart';
import 'package:azerpg_client/services/campaigns/campaign_cast_service.dart';
import 'package:azerpg_client/services/local_repositories.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/message_text.dart';
import 'support/sse.dart';

Map<String, dynamic> _feels(String from, String to, double value) => {
  'type': 'relationship',
  'updates': {
    'from': from,
    'to': to,
    'value': value,
    'label': 'the scene',
    'visibility': to == 'Ari' ? 'player' : 'director',
  },
  'reason': 'The scene.',
};

void main() {
  late MemoryDatabase database;
  late List<Map<String, dynamic>> requests;

  setUp(() {
    database = MemoryDatabase();
    requests = [];
  });

  Future<String> create({
    List<String> followed = const ['m'],
    String maraAge = '30',
  }) async {
    for (final (id, name, role, age) in [
      ('u', 'Ari', 'user', '25'),
      ('e', 'Edrin', 'npc', '40'),
      ('m', 'Mara', 'npc', maraAge),
    ]) {
      await database.put('characters', id, {
        'id': id,
        'name': name,
        'role': role,
        'description': 'A person of the harbor.',
        'extensions': {
          'story': {'age': age},
        },
      });
    }
    final id = (await LocalCampaignStore.fromDatabase(database).createCampaign(
      title: 'Ash Coast',
      premise: 'A storm is coming.',
      userCharacterId: 'u',
      primaryNpcId: 'e',
      playStyle: PlayStyle.narrative,
      campaignType: CampaignType.relationship,
    )).id;
    final row = (await database.get('campaigns', id))!;
    await database.put('campaigns', id, {
      ...row,
      additionalNpcIdsKey: ['m'],
      if (followed.isNotEmpty) followedNpcIdsKey: followed,
    });
    return id;
  }

  DirectTurnProvider direct(List<List<Object?>> replies) {
    var next = 0;
    return DirectTurnProvider(
      store: LocalTurnStore(database, recapLabel: 'Recap'),
      sx5: Sx5Loader(sourceUrl: ''),
      openRouter: OpenRouterClient(
        keyStore: FakeKeyStore(key: 'sk-test'),
        httpClient: MockClient.streaming((request, body) async {
          requests.add(
            jsonDecode(await utf8.decoder.bind(body).join())
                as Map<String, dynamic>,
          );
          return sseResponse([
            openRouterDelta(
              jsonEncode({
                'narration': 'They talk.',
                'proposals': replies[next++],
              }),
            ),
            openRouterDone,
          ]);
        }),
      ),
    );
  }

  Future<void> play(TurnProvider provider, String id, String turnId) => provider
      .stream(
        TurnTrace('r'),
        campaignId: id,
        playerInput: 'talk',
        turnId: turnId,
      )
      .drain<void>();

  String system() => messageText((requests.last['messages'] as List).first);

  test(
    'a followed character has their own limit, status and reasons',
    () async {
      final id = await create();
      final provider = direct([
        [_feels('Mara', 'Ari', -0.6)],
        [],
      ]);
      await play(provider, id, 't1');
      final state = (await EngineStateStore(database).npcState(id, 'm'))!;
      expect(state.relationships, {'Ari': -0.15});
      expect(await provider.loadStatus(id), [
        'Edrin is unsure about you',
        'Mara is wary of you (more distant this turn)',
      ]);

      await play(provider, id, 't2');
      expect(system(), contains(followedScoreContract('Mara', 'Ari')));
      expect(system(), contains('Recent changes in how Mara feels about Ari'));
    },
  );

  test('a warmer band of a followed character is journaled', () async {
    final id = await create();
    await EngineStateStore(database).saveNpcState(
      id,
      NpcState.validate({
        'character_id': 'm',
        'relationships': {'Ari': 0.145},
      }),
    );
    await play(
      direct([
        [_feels('Mara', 'Ari', 0.4)],
      ]),
      id,
      't1',
    );
    expect(
      jsonEncode(await database.list(EngineTables.journalEntries)),
      contains(JournalEventType.relationshipMilestone),
    );
  });

  test('what the NPCs feel about each other is limited, and hidden', () async {
    final id = await create();
    await play(
      direct([
        [_feels('Mara', 'Edrin', -0.9)],
      ]),
      id,
      't1',
    );
    final facts = await EngineStateStore(database).campaignFacts(id);
    final record = facts.single.record as Relationship;
    expect(record.value, -0.15);
    expect(facts.single.playerVisible, isFalse);
  });

  test('a campaign that follows nobody more plays as before', () async {
    final id = await create(followed: const []);
    final provider = direct([
      [_feels('Mara', 'Ari', -0.6)],
    ]);
    await play(provider, id, 't1');
    expect(system(), isNot(contains('The story also follows')));
    expect(await EngineStateStore(database).npcState(id, 'm'), isNull);
    expect(await provider.loadStatus(id), ['Edrin is unsure about you']);
  });

  test('a child is never followed', () async {
    final id = await create(maraAge: '15');
    final provider = direct([
      [_feels('Mara', 'Ari', -0.6)],
    ]);
    await play(provider, id, 't1');
    expect(system(), isNot(contains('The story also follows')));
    expect(await EngineStateStore(database).npcState(id, 'm'), isNull);
    expect(await provider.loadStatus(id), ['Edrin is unsure about you']);
  });

  CampaignCastService cast() => CampaignCastService(
    database,
    characters: LocalCampaignStore(
      campaigns: LocalCampaignRepository(database),
      characters: LocalCharacterRepository(database),
    ),
  );

  testWidgets('the NPCs page turns following on and off', (tester) async {
    final id = await create(followed: const []);
    await tester.pumpWidget(
      MaterialApp(
        home: CampaignCastPage(campaignId: id, cast: cast()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('cast-follow-m')));
    await tester.pumpAndSettle();
    expect((await database.get('campaigns', id))![followedNpcIdsKey], ['m']);

    await tester.tap(find.byKey(const Key('cast-follow-m')));
    await tester.pumpAndSettle();
    expect(
      (await database.get('campaigns', id))!.containsKey(followedNpcIdsKey),
      isFalse,
    );
  });

  test('a child cannot be chosen to follow', () async {
    final id = await create(followed: const [], maraAge: '15');
    await expectLater(
      cast().follow(id, 'm', following: true),
      throwsA(isA<CastException>()),
    );
  });
}
