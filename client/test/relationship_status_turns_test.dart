// The story model is told what the two of a relationship campaign are to each
// other (#1146) and may propose a change: the engine checks it against the
// feeling, warns when it refuses one, and the journal marks each change.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/journal_page.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/campaigns/relationship_kind_service.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/message_text.dart';
import 'support/sse.dart';

const _romance = RelationshipKind.romance;

Map<String, dynamic> _status(Object? status) => {
  'type': 'relationship_status',
  'updates': {'status': status},
  'reason': 'The scene.',
};

Map<String, dynamic> _feels(double score) => {
  'type': 'npc_state',
  'updates': {
    'relationships': {'Ari': score},
  },
  'reason': 'The scene.',
};

void main() {
  late MemoryDatabase database;
  late RelationshipKindService service;
  late DirectTurnProvider provider;
  late List<Map<String, dynamic>> proposals;
  late String prompt;
  late TurnTrace trace;
  Future<void> Function()? whileWriting;

  setUp(() {
    database = MemoryDatabase();
    service = RelationshipKindService(database);
    proposals = [];
    whileWriting = null;
    provider = DirectTurnProvider(
      store: LocalTurnStore(database, recapLabel: 'Recap'),
      sx5: Sx5Loader(sourceUrl: ''),
      openRouter: OpenRouterClient(
        keyStore: FakeKeyStore(key: 'sk-test'),
        httpClient: MockClient.streaming((request, body) async {
          final sent = jsonDecode(await body.bytesToString()) as Map;
          prompt = (sent['messages'] as List).map(messageText).join('\n');
          await whileWriting?.call();
          return sseResponse([
            openRouterDelta(
              jsonEncode({
                'narration': 'Edrin smiles.',
                'proposals': proposals,
              }),
            ),
            openRouterDone,
          ]);
        }),
      ),
    );
  });

  /// A campaign of [kind] and [status] in which Edrin feels [score].
  Future<String> create({
    String kind = _romance,
    String? status,
    double? score,
  }) async {
    for (final (id, name, role) in [
      ('u', 'Ari', 'user'),
      ('n', 'Edrin', 'npc'),
    ]) {
      await database.put('characters', id, {
        'id': id,
        'name': name,
        'role': role,
        'extensions': {
          'story': {'age': 30},
        },
      });
    }
    final id = (await LocalCampaignStore.fromDatabase(database).createCampaign(
      title: 'Ash Coast',
      premise: '',
      userCharacterId: 'u',
      primaryNpcId: 'n',
      campaignType: CampaignType.relationship,
      playStyle: PlayStyle.narrative,
    )).id;
    if (score != null) {
      await EngineStateStore(database).saveNpcState(
        id,
        NpcState.validate({
          'character_id': 'n',
          'relationships': {'Ari': score},
        }),
      );
    }
    await service.setKind(id, kind);
    if (status != null) await service.setStatus(id, status);
    return id;
  }

  Future<void> play(
    String id,
    String turnId, [
    List<Map<String, dynamic>> said = const [],
  ]) async {
    proposals = said;
    trace = TurnTrace('r');
    await provider
        .stream(trace, campaignId: id, playerInput: 'wait', turnId: turnId)
        .drain<void>();
  }

  Future<String?> status(String id) async => (await service.load(id))!.status;

  Future<List<String>> warnings(String turnId) async => [
    for (final outcome
        in (await database.get('turns', turnId))!['outcomes'] as List? ??
            const [])
      if ((outcome as Map)['kind'] == continuityOutcomeKind)
        (outcome['payload'] as Map)['message'] as String,
  ];

  Future<Map<String, String>> journal(String id) async => {
    for (final entry in await EngineStateStore(database).journal(id))
      entry.turnId: entry.eventType,
  };

  group('the prompt', () {
    test('of a romance that reached partners says so', () async {
      final id = await create(status: 'partners', score: 0.4);
      await play(id, 't1');
      expect(prompt, contains('between Edrin and Ari is a romance.'));
      expect(
        prompt,
        contains('What Edrin and Ari are to each other now: partners.'),
      );
      expect(prompt, contains('If the story has already changed that'));
      expect(prompt, contains('Never decide it for Ari.'));
    });

    test('asks for a status when none is set', () async {
      final id = await create(kind: RelationshipKind.family);
      await play(id, 't1');
      expect(prompt, contains('has no status yet'));
      expect(prompt, contains('"close", "distant", "estranged", "reconciled"'));
    });

    test('of an open campaign says nothing of it', () async {
      final id = await create(kind: RelationshipKind.open);
      await play(id, 't1', [_status('friends')]);
      expect(prompt, isNot(contains('relationship_status')));
      expect(prompt, isNot(contains('are to each other')));
      expect(await status(id), isNull);
      expect(await warnings('t1'), isEmpty);
    });

    test('says nothing of a romance once an age is not an adult one', () async {
      final id = await create(status: 'courting', score: 0.4);
      final card = (await database.get('characters', 'n'))!;
      await database.put('characters', 'n', {
        ...card,
        'extensions': {
          'story': {'age': 16},
        },
      });
      await play(id, 't1', [_status('partners')]);
      expect(prompt, isNot(contains('is a romance')));
      expect(prompt, isNot(contains('relationship_status')));
      expect(
        await EngineStateStore(database).relationshipStatus(id, 'n'),
        'courting',
      );
    });
  });

  group('a proposed status', () {
    test('the feeling supports is kept and journalled, and Undo puts both '
        'back', () async {
      final id = await create(status: 'courting', score: 0.4);
      // With no other change to the NPC.
      await play(id, 't1', [_status('Partners')]);
      expect(await status(id), 'partners');
      expect(await warnings('t1'), isEmpty);
      expect((await journal(id))['t1'], 'relationship_status:partners');
      final turn = (await database.get('turns', 't1'))!;
      expect(turn['applied_update_ids'], [
        ((turn['proposed_updates'] as List).single as Map)['id'],
      ]);
      expect(
        (await EngineStateStore(database).npcState(id, 'n'))!.relationships,
        {'Ari': 0.4},
      );

      await provider.undoLastTurn(id);
      expect(await status(id), 'courting');
      expect(await journal(id), isEmpty);
    });

    test(
      'the feeling does not support is refused, and warned of once',
      () async {
        final id = await create(status: 'friends', score: -0.6);
        await play(id, 't1', [_status('partners')]);
        expect(await status(id), 'friends');
        expect(await warnings('t1'), [
          'The story made what Edrin and Ari are to each other "partners", but '
              'the feeling is too cold for it. It was not changed.',
        ]);
        expect(
          trace.relationshipStatusRejectionReason,
          'the feeling is too cold for it',
        );
        expect((await journal(id))['t1'], JournalEventType.narrative);
        expect(
          (await database.get('turns', 't1'))!['applied_update_ids'],
          isEmpty,
        );

        await play(id, 't2', [_status('partners')]);
        await play(id, 't3', [_status('partners')]);
        expect(await warnings('t2'), isEmpty);
        expect(await warnings('t3'), isEmpty);
        await play(id, 't4');
        await play(id, 't5', [_status('partners')]);
        expect(await warnings('t5'), hasLength(1));
      },
    );

    test('is checked against the feeling the turn leaves', () async {
      final id = await create(status: 'friends', score: 0.16);
      await play(id, 't1', [_feels(-0.1), _status('partners')]);
      expect(await status(id), 'friends');
      expect(await warnings('t1'), hasLength(1));
    });

    test('that is not one, or is the one they have, changes nothing', () async {
      final id = await create(status: 'courting', score: 0.4);
      await play(id, 't1', [_status('married')]);
      await play(id, 't2', [_status(7)]);
      await play(id, 't3', [_status('courting')]);
      expect(await status(id), 'courting');
      for (final turn in ['t1', 't2', 't3']) {
        expect(await warnings(turn), isEmpty);
        expect((await journal(id))[turn], JournalEventType.narrative);
      }
    });

    test('that is the first is kept, and is no change to journal', () async {
      final id = await create();
      await play(id, 't1', [_status('strangers')]);
      expect(await status(id), 'strangers');
      expect(
        (await journal(id))['t1'],
        isNot(startsWith('relationship_status')),
      );
    });

    test(
      'does not undo one the player sets while the reply is written',
      () async {
        final id = await create(status: 'courting', score: 0.4);
        whileWriting = () => service.setStatus(id, 'separated');
        await play(id, 't1', [_status('partners')]);
        expect(await status(id), 'separated');
        expect(await warnings('t1'), isEmpty);
      },
    );

    test('keeps the saved standing when only the status changes', () async {
      final id = await create(status: 'friends', score: 0.4);
      final store = EngineStateStore(database);
      await play(id, 't1', [_feels(0.41)]);
      final before = await store.relationshipStanding(id, 'n');
      expect(before, isNotNull);
      await play(id, 't2', [_status('courting')]);
      expect(await status(id), 'courting');
      expect(
        (await store.relationshipStanding(id, 'n'))!.toJson(),
        before!.toJson(),
      );
    });
  });

  test('a game master pair has a status too', () async {
    await create();
    await database.put('characters', 'm', {
      'id': 'm',
      'name': 'Mara',
      'role': 'npc',
      'extensions': {
        'story': {'age': 30},
      },
    });
    final id =
        (await LocalCampaignStore.fromDatabase(database).createGameMasterStory(
          title: 'The Pair',
          premise: '',
          primaryNpcId: 'n',
          additionalNpcIds: ['m'],
          relationshipPartnerId: 'm',
        )).id;
    await EngineStateStore(database).saveNpcState(
      id,
      NpcState.validate({
        'character_id': 'n',
        'relationships': {'Mara': 0.4},
      }),
    );
    await service.setKind(id, _romance);
    await service.setStatus(id, 'courting');
    await play(id, 't1', [_status('partners')]);
    expect(
      prompt,
      contains('What Edrin and Mara are to each other now: courting.'),
    );
    expect(prompt, isNot(contains('Never decide it for')));
    expect(await status(id), 'partners');
    expect((await journal(id))['t1'], 'relationship_status:partners');
  });

  test('every status reads as words in the journal', () {
    String? label(String status) =>
        JournalPage.eventLabel(JournalEventType.relationshipStatus(status));
    expect(label('partners'), 'They are now partners');
    expect(label('best_friends'), 'They are now best friends');
    expect(label('distant'), 'They are now distant family');
    for (final kind in RelationshipKind.values) {
      for (final status in RelationshipStatus.of(kind)) {
        expect(label(status), isNot(contains('_')));
      }
    }
  });

  test('a game master story is not told to leave the choice to a player', () {
    final text = relationshipStatusContract(
      'Edrin',
      'Mara',
      _romance,
      playerIsOne: false,
    );
    expect(text, contains('"strangers", "friends", "courting", "partners"'));
    expect(text, isNot(contains('Never decide')));
    expect(relationshipStatusContract('Edrin', 'Mara', 'open'), isEmpty);
  });
}
