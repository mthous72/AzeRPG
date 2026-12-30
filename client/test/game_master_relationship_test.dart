// Relationship campaigns between two NPCs (#783): a game master story can
// follow the relationship between two of its NPCs. Its prompts name the
// pair, its status shows how each feels about the other, its outline is the
// arc between them, and a player's relationship campaign is as it was.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_database_api.dart';
import 'package:azerpg_client/services/campaigns/campaign_store.dart'
    show CampaignApiException;
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/engine_campaign.dart';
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

String _reply(String narration, [List<Object?> proposals = const []]) =>
    jsonEncode({'narration': narration, 'proposals': proposals});

/// Edrin's feelings about Mara, kept in his state.
Map<String, dynamic> _edrinAboutMara(double value) => {
  'type': 'npc_state',
  'updates': {
    'relationships': {'Mara': value},
  },
  'reason': 'The scene.',
};

/// Mara's feelings about Edrin, kept as a relationship fact.
Map<String, dynamic> _maraAboutEdrin(double value) => {
  'type': 'relationship',
  'updates': {
    'from': 'Mara',
    'to': 'Edrin',
    'value': value,
    'label': 'the scene',
    'visibility': 'director',
  },
  'reason': 'The scene.',
};

String _wording(String text) =>
    text.replaceAll('"player"', '').replaceAll('<player or director>', '');

void main() {
  group('the story row', () {
    Map<String, dynamic> row({
      Object? type = 'relationship',
      Object? primary = 'a',
      Object? partner = 'b',
      List<String> others = const ['b', 'c'],
    }) => {
      'story_kind': 'game_master',
      'play_style': 'narrative',
      'campaign_type': ?type,
      'primary_npc_id': ?primary,
      'additional_npc_ids': others,
      'relationship_partner_id': ?partner,
    };

    test('may be a relationship between two of its NPCs', () {
      expect(storyKindProblem(row()), isNull);
      expect(campaignRelationshipPartner(row()), 'b');
      expect(campaignTypeOf(row()), CampaignType.relationship);
    });

    test('needs a main NPC and a different second NPC from its cast', () {
      expect(storyKindProblem(row(primary: null)), contains('main NPC'));
      expect(storyKindProblem(row(partner: null)), contains('second NPC'));
      expect(storyKindProblem(row(partner: 'a')), contains('second NPC'));
      expect(storyKindProblem(row(partner: 'z')), contains('second NPC'));
      expect(campaignRelationshipPartner(row(partner: 'z')), isNull);
      expect(campaignRelationshipPartner(row(partner: 'a')), isNull);
    });

    test('an adventure follows no pair, and a player story has none', () {
      expect(campaignRelationshipPartner(row(type: 'adventure')), isNull);
      expect(storyKindProblem(row(type: 'adventure', partner: null)), isNull);
      expect(
        campaignRelationshipPartner({
          'campaign_type': 'relationship',
          'primary_npc_id': 'a',
          'additional_npc_ids': ['b'],
          'relationship_partner_id': 'b',
        }),
        isNull,
      );
      expect(storyKindProblem(row(type: 'romance')), contains('not known'));
    });
  });

  group('prompts', () {
    test('name the pair, and no player', () {
      final instructions = gameMasterRelationshipInstructions('Edrin', 'Mara');
      expect(instructions, contains('between Edrin and Mara'));
      expect(instructions.toLowerCase(), isNot(contains('player')));
      final reverse = gameMasterRelationshipReverseContract('Edrin', 'Mara');
      expect(reverse, contains('how Mara feels about Edrin'));
      expect(reverse, contains('from "Mara" to "Edrin"'));
      final outline = gameMasterRelationshipOutlineInstructions(
        'Edrin',
        'Mara',
      );
      expect(outline, contains('between Edrin and Mara'));
      expect(outline.toLowerCase(), isNot(contains('player summary')));
      expect(outline, contains('There is no player character'));
    });

    test('the outline prompt plans the arc between the pair', () {
      final campaign = Campaign.validate({
        'id': 'c',
        'title': 't',
        'premise': 'p',
        'user_character_id': 'u',
      });
      final pair = outlineSystemPrompt(
        campaign,
        relationship: true,
        relationshipPair: ('Edrin', 'Mara'),
      );
      expect(pair, contains(outlineInstructions));
      expect(pair, contains('between Edrin and Mara'));
      expect(pair, isNot(contains(relationshipOutlineInstructions)));
      final player = outlineSystemPrompt(campaign, relationship: true);
      expect(player, contains(relationshipOutlineInstructions));
      expect(player, isNot(contains('Mara')));
    });

    test('the template arc tells the pair, not "you"', () {
      final request = OutlineRequest.validate({
        'campaign_id': 'c',
        'mode': 'guided',
        'brief': 'Two people.',
        'act_count': 2,
        'scenes_per_act': 1,
        'beats_per_scene': 1,
      });
      final pair = const RelationshipOutlineProvider(pair: ('Edrin', 'Mara'))
          .build(request);
      final text = jsonEncode(pair.json);
      expect(text, contains('Edrin and Mara grow closer.'));
      expect(text, contains('Something comes between Edrin and Mara.'));
      expect(text, isNot(contains('The two of you')));
      expect(text, isNot(contains('between you')));
      final player = jsonEncode(
        const RelationshipOutlineProvider().build(request).json,
      );
      expect(player, contains('The two of you grow closer.'));
    });
  });

  group('a game master relationship story', () {
    late MemoryDatabase database;
    late LocalCampaignStore campaigns;
    late List<Map<String, dynamic>> requests;

    setUp(() async {
      database = MemoryDatabase();
      campaigns = LocalCampaignStore.fromDatabase(database);
      requests = [];
      for (final (id, name) in [('a', 'Edrin'), ('b', 'Mara'), ('c', 'Teo')]) {
        await database.put('characters', id, {
          'id': id,
          'name': name,
          'role': 'npc',
          'description': 'A person of the harbor.',
        });
      }
    });

    Future<String> create({String? partner = 'b'}) async =>
        (await campaigns.createGameMasterStory(
          title: 'Ash Coast',
          premise: 'A storm is coming.',
          primaryNpcId: 'a',
          additionalNpcIds: const ['c', 'b'],
          relationshipPartnerId: partner,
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
              playerInput: 'They talk.',
              turnId: turnId,
            )
            .drain<void>();

    String systemOf(Map<String, dynamic> request) =>
        messageText((request['messages'] as List).first);

    test('is stored as a relationship with the pair named', () async {
      final id = await create();
      final row = (await database.get('campaigns', id))!;
      expect(row['campaign_type'], 'relationship');
      expect(row['primary_npc_id'], 'a');
      expect(row['relationship_partner_id'], 'b');
      expect(row['additional_npc_ids'], ['c', 'b']);
      expect(row.containsKey('user_character_id'), isFalse);
      expect(storyKindProblem(row), isNull);
    });

    test(
      'with no pair is an adventure, and the pair must be of the cast',
      () async {
        final id = await create(partner: null);
        final row = (await database.get('campaigns', id))!;
        expect(row['campaign_type'], 'adventure');
        expect(row.containsKey('relationship_partner_id'), isFalse);

        for (final partner in ['a', 'zzz']) {
          await expectLater(
            create(partner: partner),
            throwsA(isA<CampaignApiException>()),
          );
        }
      },
    );

    test('plays from a prompt about the pair, with no player', () async {
      final id = await create();
      final provider = direct([_reply('Edrin looks up.')]);
      await play(provider, id, 't1');
      final prompt = _wording(systemOf(requests.single));
      expect(prompt, contains('between Edrin and Mara'));
      expect(
        prompt,
        contains(gameMasterRelationshipInstructions('Edrin', 'Mara')),
      );
      expect(prompt, contains(relationshipScoreContract('Edrin', 'Mara')));
      expect(
        prompt,
        contains(gameMasterRelationshipReverseContract('Edrin', 'Mara')),
      );
      expect(prompt, isNot(contains(relationshipInstructions)));
      expect(
        RegExp('player', caseSensitive: false).hasMatch(prompt),
        isFalse,
        reason: [
          for (final line in prompt.split('\n'))
            if (line.toLowerCase().contains('player')) line,
        ].join('\n'),
      );
    });

    test('shows how each of them feels about the other', () async {
      final id = await create();
      // One warm turn climbs only a little above neutral (#1142), so the
      // score starts just under "warming".
      await EngineStateStore(database).saveNpcState(
        id,
        NpcState.validate({
          'character_id': 'a',
          'relationships': {'Mara': 0.145},
        }),
      );
      final provider = direct([
        _reply('Edrin softens.', [_edrinAboutMara(0.3), _maraAboutEdrin(-0.3)]),
        _reply('Mara stays wary.', [_maraAboutEdrin(-0.4)]),
      ]);
      expect(await provider.loadStatus(id), [
        'Edrin is unsure about Mara',
        'Mara is unsure about Edrin',
      ]);

      await play(provider, id, 't1');
      expect(await provider.loadStatus(id), [
        'Edrin is warming to Mara (closer this turn)',
        'Mara is wary of Edrin (more distant this turn)',
      ]);

      await play(provider, id, 't2');
      // The turn after the move states both feelings as they now are (#1045),
      // each moved one turn's worth of the 0.3 the model asked for (#1046).
      final told = systemOf(requests.last);
      expect(
        told,
        contains('Edrin is warming to Mara (a relationship score of 0.1526).'),
      );
      expect(
        told,
        contains('Mara is wary of Edrin (a relationship score of -0.15).'),
      );
      expect(await provider.loadStatus(id), [
        'Edrin is warming to Mara',
        'Mara is wary of Edrin (more distant this turn)',
      ]);
    });

    test('the second feeling is limited and explained as the first is '
        '(#1159)', () async {
      final id = await create();
      final provider = direct([
        _reply('Mara turns away.', [_maraAboutEdrin(-0.5)]),
        _reply('They sit.'),
      ]);
      await play(provider, id, 't1');
      final state = (await EngineStateStore(database).npcState(id, 'b'))!;
      expect(state.relationships, {'Edrin': -0.15});
      expect(state.updateHistory.single.reason, 'The scene.');

      await play(provider, id, 't2');
      expect(
        systemOf(requests.last),
        contains(
          'Recent changes in how Mara feels about Edrin, oldest first:\n'
          '- More distant: The scene.',
        ),
      );
    });

    test('a story from before keeps the fact\'s score as the start '
        '(#1159)', () async {
      final id = await create();
      final provider = direct([
        _reply('They talk.', [_maraAboutEdrin(-0.1)]),
        _reply('Mara turns away.', [_maraAboutEdrin(-0.9)]),
      ]);
      await play(provider, id, 't1');
      // As a story saved before the history was kept: the fact alone.
      await database.applyChanges(
        LocalChanges(
          deletedRows: [(table: EngineTables.npcStates, id: '$id:b')],
        ),
      );
      await play(provider, id, 't2');
      final state = (await EngineStateStore(database).npcState(id, 'b'))!;
      expect(state.relationships['Edrin'], closeTo(-0.25, 1e-9));
      expect(state.updateHistory, hasLength(2));
    });

    test('a warmer band of the second feeling is journaled (#1159)', () async {
      final id = await create();
      await EngineStateStore(database).saveNpcState(
        id,
        NpcState.validate({
          'character_id': 'b',
          'relationships': {'Edrin': 0.145},
        }),
      );
      final provider = direct([
        _reply('Mara smiles.', [_maraAboutEdrin(0.3)]),
      ]);
      await play(provider, id, 't1');
      expect(
        jsonEncode(await database.list(EngineTables.journalEntries)),
        contains(JournalEventType.relationshipMilestone),
      );
    });

    test('a colder band of the second feeling is journaled (#1148)', () async {
      final id = await create();
      await EngineStateStore(database).saveNpcState(
        id,
        NpcState.validate({
          'character_id': 'b',
          'relationships': {'Edrin': -0.1},
        }),
      );
      final provider = direct([
        _reply('Mara turns away.', [_maraAboutEdrin(-0.25)]),
      ]);
      await play(provider, id, 't1');
      expect(
        jsonEncode(await database.list(EngineTables.journalEntries)),
        contains(JournalEventType.relationshipSetback),
      );
    });

    test('the second feeling is still saved when its history is full '
        '(#1148)', () async {
      final id = await create();
      final store = EngineStateStore(database);
      var state = NpcState.validate({'character_id': 'b'});
      for (var i = 0; i <= maxUpdateHistory + 5; i++) {
        state = const NpcStateEngine().apply(
          state,
          NpcStateUpdateProposal.validate({
            'updates': {
              'relationships': {'Edrin': i.isEven ? -0.1 : -0.12},
            },
            'source': 'llm',
            'reason': 'A turn.',
            'status': 'approved',
          }),
        );
      }
      await store.saveNpcState(id, state);
      final provider = direct([
        _reply('Mara turns away.', [_maraAboutEdrin(-0.25)]),
      ]);
      await play(provider, id, 't1');
      expect(
        (await store.npcState(id, 'b'))!.relationships['Edrin'],
        closeTo(-0.25, 1e-9),
      );
      expect(
        jsonEncode(await database.list(EngineTables.journalEntries)),
        contains(JournalEventType.relationshipSetback),
      );
    });

    test('an adventure story shows no relationship lines', () async {
      final id = await create(partner: null);
      final provider = direct([_reply('Edrin looks up.')]);
      await play(provider, id, 't1');
      expect(await provider.loadStatus(id), isEmpty);
    });
  });

  group('a player relationship campaign', () {
    test('keeps the instructions it always had', () async {
      final database = MemoryDatabase();
      final campaigns = LocalCampaignStore.fromDatabase(database);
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
      final id = (await campaigns.createCampaign(
        title: 'Ash Coast',
        premise: 'A storm is coming.',
        userCharacterId: 'u',
        primaryNpcId: 'n',
        playStyle: PlayStyle.narrative,
        campaignType: CampaignType.relationship,
      )).id;
      final requests = <Map<String, dynamic>>[];
      final provider = DirectTurnProvider(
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
              openRouterDelta(_reply('Edrin smiles.')),
              openRouterDone,
            ]);
          }),
        ),
      );
      await provider
          .stream(
            TurnTrace('r'),
            campaignId: id,
            playerInput: 'talk',
            turnId: 't1',
          )
          .drain<void>();
      final prompt = messageText((requests.single['messages'] as List).first);
      expect(prompt, contains(relationshipInstructions));
      expect(prompt, contains(relationshipScoreContract('Edrin', 'Ari')));
      expect(prompt, isNot(contains('between Edrin and')));
      expect(await provider.loadStatus(id), ['Edrin is unsure about you']);
    });
  });
}
