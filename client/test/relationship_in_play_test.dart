// Changing the relationship during play (#648, part 2): on the NPC state
// page the player sets how a relationship campaign's primary NPC feels
// about them, to any of the five bands. Like a director's change, the score
// becomes the band's middle under "player", the status line shows it at
// once, the next turn plays from it, and Undo puts back the status from
// before. It is told as no move and writes no journal milestone. An
// adventure has nothing to set.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/npc_state_page.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/npc_state/npc_state_service.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/message_text.dart';
import 'support/sse.dart';

String reply(String narration, [List<Object?> proposals = const []]) =>
    jsonEncode({'narration': narration, 'proposals': proposals});

Map<String, dynamic> score(double value) => {
  'type': 'npc_state',
  'updates': {
    'relationships': {'Ari': value},
  },
  'reason': 'The scene.',
};

/// [state] after a model's turn set the player's score to [value].
NpcState modelTurn(NpcState? state, double value) =>
    const NpcStateEngine().apply(
      state ?? NpcState.validate({'character_id': 'npc'}),
      NpcStateUpdateProposal.validate({
        'updates': {
          'relationships': {'Ari': value},
        },
        'source': 'model',
        'reason': 'A turn.',
        'status': NpcProposalStatus.approved,
      }),
    );

void main() {
  group('setting the band', () {
    test('replaces every score for the player with the band middle', () {
      final before = NpcState.validate({
        'character_id': 'npc',
        'relationships': {'Ari': 0.6, 'you': 0.4, 'Mira': 0.2},
      });

      final after = setRelationshipBand(
        before,
        'npc',
        'Ari',
        RelationshipBand.wary,
      );

      expect(after.relationships, {'Mira': 0.2, 'player': -0.325});
      expect(
        playerScore(after.json['relationships'] as Map<String, Object?>, 'Ari'),
        -0.325,
      );
      expect(after.updateHistory.last.source, 'player');
    });

    test('Strangers sets the score to 0, and each band reads as itself', () {
      for (final band in RelationshipBand.values) {
        final state = setRelationshipBand(
          modelTurn(null, 0.9),
          'npc',
          ' ari ',
          band,
        );
        expect(
          RelationshipBand.of(
            playerScore(
              state.json['relationships'] as Map<String, Object?>,
              'Ari',
            ),
          ),
          band,
        );
      }
      expect(
        setRelationshipBand(
          null,
          'npc',
          'Ari',
          RelationshipBand.uncertain,
        ).relationships,
        {'player': 0.0},
      );
      expect(
        () => setRelationshipBand(null, 'npc', 'Ari', 'fond'),
        throwsArgumentError,
      );
    });

    test('counts as reached, so a later turn there is no milestone', () {
      final set = setRelationshipBand(
        modelTurn(null, 0.3),
        'npc',
        'Ari',
        RelationshipBand.close,
      );

      expect(warmestBand(set, 'Ari'), RelationshipBand.close);
      expect(isRelationshipMilestone(set, modelTurn(set, 0.8), 'Ari'), isFalse);
    });

    test('is told as no move of the last turn', () {
      final turn = modelTurn(null, 0.3);
      final turnId = turn.updateHistory.last.id;
      expect(lastRelationshipMove(turn, 'Ari', [turnId]).direction, 1);

      final set = setRelationshipBand(
        turn,
        'npc',
        'Ari',
        RelationshipBand.wary,
      );
      final move = lastRelationshipMove(set, 'Ari', [turnId]);

      expect(move.direction, 0);
      expect(relationshipStatusLine('Edrin', move), 'Edrin is wary of you');
    });

    test('is in the turn instructions until a turn moves it on', () {
      final seeded = seedRelationshipStart(null, 'npc', RelationshipBand.close);
      expect(relationshipSetInstructions(seeded, 'Edrin', 'Ari'), isEmpty);
      expect(
        relationshipSetInstructions(modelTurn(null, 0.3), 'Edrin', 'Ari'),
        isEmpty,
      );

      final set = setRelationshipBand(
        modelTurn(null, 0.3),
        'npc',
        'Ari',
        RelationshipBand.wary,
      );
      expect(
        relationshipSetInstructions(set, 'Edrin', 'Ari'),
        'The player has set how Edrin feels about Ari: Edrin is wary of Ari '
        'now (a relationship score of -0.325). Narrate the relationship as '
        'it is now, and change the score from there.',
      );

      expect(
        relationshipSetInstructions(modelTurn(set, -0.2), 'Edrin', 'Ari'),
        isEmpty,
      );
    });
  });

  group('the current feeling in the prompt (#1045)', () {
    TurnPrompt prompt(NpcState? state) => loadCampaignContext(
      campaign: Campaign.validate({
        'id': 'c',
        'title': 'Ash Coast',
        'user_character_id': 'u',
        'primary_npc_id': 'n',
        'primary_npc_state': ?state?.toJson(),
      }),
      user: Character.validate({'id': 'u', 'name': 'Ari', 'role': 'user'}),
      npc: Character.validate({'id': 'n', 'name': 'Edrin', 'role': 'npc'}),
      sx5Instructions: 'SX-5',
      relationship: true,
      relationshipStart: RelationshipBand.close,
    ).turnPrompt('hello');

    test('follows a score the model has moved', () {
      final seeded = seedRelationshipStart(null, 'n', RelationshipBand.close)!;
      final moved = prompt(modelTurn(seeded, -0.2));

      expect(
        moved.messages.first.content,
        contains(
          'How Edrin feels about Ari now: Edrin is wary of Ari '
          '(a relationship score of -0.2).',
        ),
      );
      expect(moved.messages.first.content, isNot(contains('score of 0.75')));
    });

    test('reads as strangers before any score', () {
      expect(
        prompt(null).messages.first.content,
        contains('Edrin is unsure about Ari (a relationship score of 0.0).'),
      );
    });

    test('is in the per-turn text, not the fixed text', () {
      final before = prompt(modelTurn(null, 0.1)).messages.first.content;
      final after = prompt(modelTurn(null, 0.6)).messages.first.content;
      const heading = '[${ContextAssembly.turnHeading}]';

      expect(before.split(heading).first, after.split(heading).first);
      expect(after.split(heading).last, contains('score of 0.6'));
    });
  });

  group('the step a turn may take (#1046)', () {
    Turn turn(List<Map<String, Object?>> relationships) => Turn.validate({
      'campaign_id': 'c',
      'player_input': 'hello',
      'narration': 'Edrin nods.',
      'proposed_updates': [
        for (final scores in relationships)
          {
            'type': 'npc_state',
            'payload': {'relationships': scores},
            'reason': 'A turn.',
          },
      ],
    });

    Map<String, double> after(
      NpcState state,
      List<Map<String, Object?>> relationships,
    ) => applyNpcProposals(
      turn(relationships),
      state,
      relationshipWith: 'Ari',
    ).$1.relationships;

    final close = seedRelationshipStart(null, 'n', RelationshipBand.close)!;

    test('cuts a large move short, from the seeded score', () {
      expect(
        after(close, [
          {'Ari': -1.0},
        ]),
        {'Ari': 0.6},
      );
    });

    test('holds over several proposals of one turn', () {
      expect(
        after(close, [
          {'Ari': 0.6},
          {'Ari': -0.5},
        ]),
        {'Ari': 0.6},
      );
    });

    test('leaves a small move and other characters as they are', () {
      expect(
        after(close, [
          {'player': 0.7, 'Teo': -1.0},
        ]),
        {'player': 0.7, 'Teo': -1.0},
      );
    });

    test('keeps a score a proposal leaves out', () {
      expect(
        after(close, [
          {'Teo': 0.2},
        ]),
        {'Teo': 0.2, 'player': 0.75},
      );
    });

    test('starts from 0.0 when there is no score', () {
      expect(
        after(NpcState.validate({'character_id': 'n'}), [
          {'Ari': 0.9},
        ]),
        {'Ari': 0.15},
      );
    });

    test('still refuses a score out of range', () {
      expect(
        after(close, [
          {'Ari': 4},
        ]),
        {'player': 0.75},
      );
    });

    test('is not applied without a relationship, or to the player', () {
      final adventure = applyNpcProposals(
        turn([
          {'Ari': -1.0},
        ]),
        close,
      );
      expect(adventure.$1.relationships, {'Ari': -1.0});
      expect(
        setRelationshipBand(
          close,
          'n',
          'Ari',
          RelationshipBand.hostile,
        ).relationships,
        {'player': -0.75},
      );
    });
  });

  group('the recent changes in the prompt (#1047)', () {
    NpcState change(NpcState state, double value, String reason) =>
        const NpcStateEngine().apply(
          state,
          NpcStateUpdateProposal.validate({
            'updates': {
              'relationships': {'Ari': value},
            },
            'source': 'model',
            'reason': reason,
            'status': NpcProposalStatus.approved,
          }),
        );

    final start = seedRelationshipStart(null, 'n', RelationshipBand.warming)!;

    test('lists the latest three with their direction, oldest first', () {
      var state = change(start, 0.4, 'first');
      state = change(state, 0.5, 'she kept his secret');
      state = change(state, 0.5, 'nothing moved');
      state = change(state, 0.4, 'he lied');
      state = change(state, 0.45, 'accepted turn outcome');
      state = change(state, 0.55, 'an\napology');

      expect(
        relationshipRecentInstructions(state, 'Edrin', 'Ari'),
        'Recent changes in how Edrin feels about Ari, oldest first:\n'
        '- Closer: she kept his secret\n'
        '- More distant: he lied\n'
        '- Closer: an apology',
      );
    });

    test('is empty before anything has happened', () {
      expect(relationshipRecentInstructions(null, 'Edrin', 'Ari'), isEmpty);
      expect(relationshipRecentInstructions(start, 'Edrin', 'Ari'), isEmpty);
    });

    test('cuts a long reason', () {
      final state = change(start, 0.4, 'a' * 900);

      expect(
        relationshipRecentInstructions(state, 'Edrin', 'Ari').length,
        lessThan(relationshipReasonLength + 100),
      );
    });

    test('reaches the protected text and not the player context', () {
      final context = loadCampaignContext(
        campaign: Campaign.validate({
          'id': 'c',
          'title': 'Ash Coast',
          'user_character_id': 'u',
          'primary_npc_id': 'n',
          'primary_npc_state': change(
            start,
            0.4,
            'she kept his secret',
          ).toJson(),
        }),
        user: Character.validate({'id': 'u', 'name': 'Ari', 'role': 'user'}),
        npc: Character.validate({'id': 'n', 'name': 'Edrin', 'role': 'npc'}),
        sx5Instructions: 'SX-5',
        relationship: true,
      );

      expect(context.assembly.turnText, contains('she kept his secret'));
      expect(context.assembly.contextText, isNot(contains('secret')));
    });
  });

  group('during play', () {
    late MemoryDatabase database;
    late LocalCampaignStore campaigns;
    late NpcStateService npcState;
    late List<Map<String, dynamic>> requests;

    setUp(() async {
      database = MemoryDatabase();
      campaigns = LocalCampaignStore.fromDatabase(database);
      npcState = NpcStateService(database);
      requests = [];
      await database.put('characters', 'u', {
        'id': 'u',
        'name': 'Ari',
        'role': 'user',
        'description': 'A courier.',
      });
      await database.put('characters', 'n', {
        'id': 'n',
        'name': 'Edrin',
        'role': 'npc',
        'description': 'The harbor master.',
      });
    });

    Future<String> create({String type = CampaignType.relationship}) async =>
        (await campaigns.createCampaign(
          title: 'Ash Coast',
          premise: 'A storm is coming.',
          userCharacterId: 'u',
          primaryNpcId: 'n',
          playStyle: PlayStyle.narrative,
          campaignType: type,
        )).id;

    DirectTurnProvider direct(List<String> replies) {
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
              openRouterDelta(replies[next++]),
              openRouterDone,
            ]);
          }),
        ),
      );
    }

    Future<void> play(TurnProvider provider, String id, String turnId) =>
        provider
            .stream(
              TurnTrace('r'),
              campaignId: id,
              playerInput: 'talk',
              turnId: turnId,
            )
            .drain<void>();

    String systemOf(Map<String, dynamic> request) =>
        messageText((request['messages'] as List).first);

    Future<List<JournalEntry>> journal(String id) =>
        EngineStateStore(database).journal(id);

    test('Wary shows "wary of you" at once, with no notice or milestone, and '
        'the next turn plays from it', () async {
      final id = await create();
      // One warm turn climbs only a little above neutral (#1142), so the
      // score starts just under "warming".
      await EngineStateStore(database).saveNpcState(
        id,
        NpcState.validate({
          'character_id': 'n',
          'relationships': {'Ari': 0.145},
        }),
      );
      final provider = direct([
        reply('Edrin smiles.', [score(0.3)]),
        reply('Edrin frowns.'),
      ]);
      await play(provider, id, 't1');
      expect(await provider.loadStatus(id), [
        'Edrin is warming to you (closer this turn)',
      ]);
      expect(systemOf(requests.first), isNot(contains('The player has set')));
      expect(
        systemOf(requests.first),
        contains(relationshipMannerInstructions),
      );
      final entries = await journal(id);

      await npcState.setRelationship(id, RelationshipBand.wary);

      expect(await provider.loadStatus(id), ['Edrin is wary of you']);
      expect((await npcState.load(id)).relationshipBand, RelationshipBand.wary);
      expect(
        (await EngineStateStore(database).npcState(id, 'n'))!.relationships,
        {'player': -0.325},
      );
      expect((await journal(id)).length, entries.length);

      await play(provider, id, 't2');

      expect(
        systemOf(requests.last),
        contains(
          'Edrin is wary of Ari now (a relationship score of '
          '-0.325)',
        ),
      );
      expect(await provider.loadStatus(id), ['Edrin is wary of you']);
      expect([
        for (final entry in await journal(id))
          if (entry.turnId == 't2') entry.eventType,
      ], isNot(contains(JournalEventType.relationshipMilestone)));
    });

    test('a turn back in a band the player set is no milestone', () async {
      final id = await create();
      final provider = direct([
        reply('Edrin smiles.', [score(0.3)]),
        reply('Edrin embraces Ari.', [score(0.8)]),
      ]);
      await play(provider, id, 't1');
      await npcState.setRelationship(id, RelationshipBand.close);
      expect(await provider.loadStatus(id), ['Edrin is close to you']);

      await play(provider, id, 't2');

      expect([
        for (final entry in await journal(id))
          if (entry.turnId == 't2') entry.eventType,
      ], isNot(contains(JournalEventType.relationshipMilestone)));
    });

    test('Undo of the next turn puts back the status from before', () async {
      final id = await create();
      // One warm turn climbs only a little above neutral (#1142), so the
      // score starts just under "warming".
      await EngineStateStore(database).saveNpcState(
        id,
        NpcState.validate({
          'character_id': 'n',
          'relationships': {'Ari': 0.145},
        }),
      );
      final provider = direct([
        reply('Edrin smiles.', [score(0.3)]),
        reply('Edrin frowns.'),
      ]);
      await play(provider, id, 't1');
      await npcState.setRelationship(id, RelationshipBand.hostile);
      await play(provider, id, 't2');
      expect(await provider.loadStatus(id), ['Edrin is hostile toward you']);

      expect(await provider.undoLastTurn(id), isNotNull);

      // As turn 1 left it, which warmed it.
      expect(await provider.loadStatus(id), [
        'Edrin is warming to you (closer this turn)',
      ]);
      expect(
        (await npcState.load(id)).relationshipBand,
        RelationshipBand.warming,
      );
    });

    test('the band it already has changes nothing', () async {
      final id = await create();
      await npcState.setRelationship(id, RelationshipBand.uncertain);

      expect(await EngineStateStore(database).npcState(id, 'n'), isNull);
    });

    test('an adventure has no relationship to set', () async {
      final id = await create(type: CampaignType.adventure);

      expect((await npcState.load(id)).relationshipBand, isNull);
      await expectLater(
        npcState.setRelationship(id, RelationshipBand.wary),
        throwsA(same(NpcStateService.notRelationship)),
      );
      expect(await EngineStateStore(database).npcState(id, 'n'), isNull);
      expect(await direct(const []).loadStatus(id), isEmpty);
    });

    group('the NPC state page', () {
      Future<void> open(WidgetTester tester, String id) async {
        await tester.binding.setSurfaceSize(const Size(900, 2400));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          MaterialApp(
            home: NpcStatePage(campaignId: id, npcState: npcState),
          ),
        );
        await tester.pumpAndSettle();
      }

      testWidgets('sets the relationship to Wary and shows it', (tester) async {
        final id = await tester.runAsync(create);
        await open(tester, id!);
        expect(find.text('Edrin is unsure about you'), findsOneWidget);
        expect(
          find.byKey(const Key('relationship-start-choice')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('relationship-start-wary')));
        await tester.pumpAndSettle();

        expect(find.text('Edrin is wary of you'), findsOneWidget);
        expect(
          find.text('Saved. The next turn plays from it.'),
          findsOneWidget,
        );
        final stored = await tester.runAsync(
          () => EngineStateStore(database).npcState(id, 'n'),
        );
        expect(stored!.relationships, {'player': -0.325});
      });

      testWidgets('offers nothing to set in an adventure', (tester) async {
        final id = await tester.runAsync(
          () => create(type: CampaignType.adventure),
        );
        await open(tester, id!);

        expect(find.byKey(const Key('npc-name')), findsOneWidget);
        expect(find.byKey(const Key('npc-relationship-status')), findsNothing);
        expect(
          find.byKey(const Key('relationship-start-choice')),
          findsNothing,
        );
      });
    });
  });
}
