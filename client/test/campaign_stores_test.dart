// Each campaign client uses one store, local or HTTP, for every call (#154).
import 'dart:async';

import 'package:azerpg_client/services/json_http.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/campaigns/campaign_cards.dart';
import 'package:azerpg_client/services/campaigns/campaign_store.dart';
import 'package:azerpg_client/services/local_repositories.dart';
import 'package:azerpg_client/services/campaign_prompt_settings.dart';
import 'package:azerpg_client/services/settings/default_prompt_settings_store.dart';

import 'support/app_storage.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';

const _card =
    '{"name": "Mara", "description": "A cartographer.", '
    '"role": "user"}';

class _MemoryCharacters implements CharacterRepository {
  final rows = <Map<String, dynamic>>[];

  @override
  Future<void> save(Map<String, dynamic> character) async =>
      rows.add(character);

  @override
  Future<List<Map<String, dynamic>>> list() async => rows;
}

void main() {
  useIsolatedAppStorage(perTest: true);

  group('choosing a store', () {
    test('promotes an NPC-only card in the campaign copy (#717)', () async {
      final database = MemoryDatabase();
      final client = LocalCampaignStore.fromDatabase(database);
      final npc = await client.saveCharacter(
        character: {'name': 'Mara', 'role': 'npc', 'description': 'A guide.'},
        expectedRole: 'npc',
      );

      final campaign = await client.createCampaign(
        title: 'Mara',
        premise: '',
        userCharacterId: npc.json['id'] as String,
      );
      final row = await database.get('campaigns', campaign.id);
      final copies = row!['character_copies'] as Map;
      final copy = copies[npc.json['id']] as Map;
      expect(copy['role'], 'user');
      expect(row.containsKey('primary_npc_id'), isFalse);
      final card = await CampaignCards(database)
          .card(campaign.id, npc.json['id']);
      expect(card?['role'], 'user');
    });

    test('a campaign repository alone keeps every call local', () async {
      final campaigns = MemoryCampaignRepository();
      final client = LocalCampaignStore(campaigns: campaigns);

      final card = await client.previewCharacter(
        format: 'json',
        content: _card,
        sourceName: 'mara.json',
      );
      await client.createCampaign(
        title: 'Ash Coast',
        premise: '',
        userCharacterId: 'u',
        primaryNpcId: 'n',
      );

      expect(card.name, 'Mara');
      expect(campaigns.saved, hasLength(1));
    });

    test('promotes an NPC-only card without a database', () async {
      final campaigns = MemoryCampaignRepository();
      final characters = _MemoryCharacters()
        ..rows.add({'id': 'npc', 'name': 'Mara', 'role': 'npc'});
      final client = LocalCampaignStore(
        campaigns: campaigns,
        characters: characters,
      );

      await client.createCampaign(
        title: 'Mara',
        premise: '',
        userCharacterId: 'npc',
      );

      final copies = campaigns.saved.single['character_copies'] as Map;
      expect((copies['npc'] as Map)['role'], 'user');
    });

    test('the chosen opening greeting is stored only when given', () async {
      final campaigns = MemoryCampaignRepository();
      final client = LocalCampaignStore(campaigns: campaigns);

      await client.createCampaign(
        title: 'Chosen',
        premise: '',
        userCharacterId: 'u',
        primaryNpcId: 'n',
        openingGreeting: 2,
      );
      await client.createCampaign(
        title: 'Default',
        premise: '',
        userCharacterId: 'u',
        primaryNpcId: 'n',
      );

      expect(campaigns.saved.first['opening_greeting'], 2);
      expect(campaigns.saved.last.containsKey('opening_greeting'), isFalse);
    });

    test(
      'a greeting from the player card is stored on its own (#477)',
      () async {
        final campaigns = MemoryCampaignRepository();
        final client = LocalCampaignStore(campaigns: campaigns);

        await client.createCampaign(
          title: 'Mine',
          premise: '',
          userCharacterId: 'u',
          primaryNpcId: 'n',
          openingGreeting: 2,
          openingUserGreeting: 1,
        );

        expect(campaigns.saved.single['opening_user_greeting'], 1);
        expect(campaigns.saved.single.containsKey('opening_greeting'), isFalse);
      },
    );

    test('the opening story and tone and world rules go in the prompt settings '
        '(#718)', () async {
      final database = MemoryDatabase();
      final settings = LocalSettingsRepository(database);
      await DefaultPromptSettingsStore(settings).save(
        const CampaignPromptSettings(
          storyTone: 'Default tone',
          worldRules: 'Default rules',
          customInstructions: 'Be brief',
          modelSettings: CampaignModelSettings(model: 'm1', temperature: 0.4),
        ),
      );
      final client = LocalCampaignStore.fromDatabase(database);

      final both = await client.createCampaign(
        title: 'Both',
        premise: '',
        userCharacterId: 'u',
        storyTone: '  Grim  ',
        worldRules: ' No magic ',
      );
      final toneOnly = await client.createCampaign(
        title: 'Tone',
        premise: '',
        userCharacterId: 'u',
        storyTone: 'Hopeful',
      );
      final blank = await client.createCampaign(
        title: 'Blank',
        premise: '',
        userCharacterId: 'u',
        storyTone: ' ',
        worldRules: '',
      );

      Map<String, dynamic> promptOf(CampaignSummary campaign) =>
          (database.tables['campaigns']![campaign.id]!['prompt_settings']
                  as Map)
              .cast<String, dynamic>();
      expect(promptOf(both)['story_tone'], 'Grim');
      expect(promptOf(both)['world_rules'], 'No magic');
      expect(promptOf(both)['custom_instructions'], 'Be brief');
      expect(
        promptOf(both)['model_settings'],
        const CampaignModelSettings(model: 'm1', temperature: 0.4).toJson(),
      );
      expect(promptOf(toneOnly)['story_tone'], 'Hopeful');
      expect(promptOf(toneOnly)['world_rules'], 'Default rules');
      expect(promptOf(blank)['story_tone'], 'Default tone');
      expect(promptOf(blank)['world_rules'], 'Default rules');
    });

    test('without defaults the opening text is stored over the engine defaults '
        '(#718)', () async {
      final database = MemoryDatabase();
      final client = LocalCampaignStore.fromDatabase(database);

      final campaign = await client.createCampaign(
        title: 'Plain',
        premise: '',
        userCharacterId: 'u',
        worldRules: 'Rules',
      );
      final blank = await client.createCampaign(
        title: 'Blank',
        premise: '',
        userCharacterId: 'u',
      );

      final prompt =
          database.tables['campaigns']![campaign.id]!['prompt_settings'] as Map;
      expect(prompt['world_rules'], 'Rules');
      expect(prompt['story_tone'], '');
      expect(
        database.tables['campaigns']![blank.id]!['prompt_settings'],
        isNull,
      );
    });

    test('the NPCs are stored only when given (#432)', () async {
      final campaigns = MemoryCampaignRepository();
      final client = LocalCampaignStore(campaigns: campaigns);

      await client.createCampaign(
        title: 'Alone',
        premise: '',
        userCharacterId: 'u',
      );
      await client.createCampaign(
        title: 'Cast',
        premise: '',
        userCharacterId: 'u',
        primaryNpcId: 'n1',
        additionalNpcIds: ['n2', 'n3'],
      );

      final alone = campaigns.saved.first;
      expect(alone.containsKey('primary_npc_id'), isFalse);
      expect(alone.containsKey('additional_npc_ids'), isFalse);
      final cast = campaigns.saved.last;
      expect(cast['primary_npc_id'], 'n1');
      expect(cast['additional_npc_ids'], ['n2', 'n3']);
    });

    test('other NPCs need a primary NPC, and at most 5 join (#432)', () async {
      final campaigns = MemoryCampaignRepository();
      final client = LocalCampaignStore(campaigns: campaigns);

      await expectLater(
        client.createCampaign(
          title: 'x',
          premise: '',
          userCharacterId: 'u',
          additionalNpcIds: ['n2'],
        ),
        throwsA(isA<CampaignApiException>()),
      );
      await expectLater(
        client.createCampaign(
          title: 'x',
          premise: '',
          userCharacterId: 'u',
          primaryNpcId: 'n1',
          additionalNpcIds: [for (var i = 2; i <= 7; i++) 'n$i'],
        ),
        throwsA(isA<CampaignApiException>()),
      );
      expect(campaigns.saved, isEmpty);

      await client.createCampaign(
        title: 'Full',
        premise: '',
        userCharacterId: 'u',
        primaryNpcId: 'n1',
        additionalNpcIds: [for (var i = 2; i <= 6; i++) 'n$i'],
      );
      expect(campaigns.saved.single['additional_npc_ids'], hasLength(5));
    });

    test(
      'a local call that needs a repository it was not given fails',
      () async {
        final client = LocalCampaignStore(
          campaigns: MemoryCampaignRepository(),
        );

        await expectLater(
          client.saveCharacter(
            character: {'name': 'Mara'},
            expectedRole: 'user',
          ),
          throwsStateError,
        );
      },
    );
  });

  group('json_http', () {
    test('errorDetail reads a string or an object message', () {
      expect(errorDetail('Boom'), 'Boom');
      expect(errorDetail({'detail': 'Bad key'}), 'Bad key');
      expect(errorDetail({'message': 'First', 'detail': 'Second'}), 'First');
      expect(errorDetail({'message': ' '}), isNull);
      expect(errorDetail(42), isNull);
    });

    test('tryDecodeJson returns null for an empty or invalid body', () {
      expect(tryDecodeJson(''), isNull);
      expect(tryDecodeJson('not json'), isNull);
      expect(tryDecodeJson('{"a": 1}'), {'a': 1});
    });

    test('sendWithTimeout maps timeouts and network failures', () async {
      Exception onFailure(HttpFailure failure) =>
          CampaignApiException(failure.name);

      await expectLater(
        sendWithTimeout(
          () => Completer<int>().future,
          timeout: const Duration(milliseconds: 10),
          onFailure: onFailure,
        ),
        throwsA(
          isA<CampaignApiException>().having(
            (e) => e.message,
            'message',
            'timeout',
          ),
        ),
      );
      await expectLater(
        sendWithTimeout<int>(
          () => throw http.ClientException('refused'),
          timeout: const Duration(seconds: 1),
          onFailure: onFailure,
        ),
        throwsA(
          isA<CampaignApiException>().having(
            (e) => e.message,
            'message',
            'unreachable',
          ),
        ),
      );
    });

    test(
      'sendWithTimeout passes other errors on unless anyError is set',
      () async {
        Exception onFailure(HttpFailure failure) =>
            CampaignApiException(failure.name);

        await expectLater(
          sendWithTimeout<int>(
            () => throw const FormatException('odd'),
            timeout: const Duration(seconds: 1),
            onFailure: onFailure,
          ),
          throwsFormatException,
        );
        await expectLater(
          sendWithTimeout<int>(
            () => throw const FormatException('odd'),
            timeout: const Duration(seconds: 1),
            onFailure: onFailure,
            anyError: true,
          ),
          throwsA(isA<CampaignApiException>()),
        );
      },
    );
  });
}
