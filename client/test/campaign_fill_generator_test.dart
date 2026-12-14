import 'dart:convert';

import 'package:azerpg_client/services/app_services.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/campaign_prompt_settings.dart';
import 'package:azerpg_client/services/campaigns/campaign_fill_generator.dart';
import 'package:azerpg_client/services/inference_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/model_router.dart';

void main() {
  const cards = [
    {
      'role': 'user',
      'name': 'Ari',
      'description': 'A courier',
      'private': 'hidden'
    },
  ];
  const answer = {
    'title': 'Ash Coast',
    'premise': 'Ari carries a letter.',
    'story_tone': 'Quiet',
    'world_rules': 'The tide rises nightly',
    'campaign_type': 'relationship',
    'relationship_start': 'wary',
    'play_style': 'narrative',
    'content_boundaries': 'ignored',
    'explicit': true,
    'heat_level': 3,
    'engine_rules': {},
    'cards': [],
  };
  late InMemorySecureKeyStore keys;
  final requests = <http.Request>[];
  late String reply;
  setUp(() async {
    requests.clear();
    reply = jsonEncode(answer);
    keys = InMemorySecureKeyStore();
    await keys.writeOpenRouterKey('router-key');
    await keys.writeProviderKey('groq', 'groq-key');
  });
  CampaignFillGenerator generator([String? id]) => CampaignFillGenerator(
      testRouter(keys,
          defaults:
              const CampaignModelSettings(provider: 'groq', model: 'vision-1'),
          campaigns: const {'abc': CampaignModelSettings(model: 'story/model')},
          httpClient: MockClient((request) async {
        requests.add(request);
        return http.Response(
            jsonEncode({
              'choices': [
                {
                  'message': {'content': reply}
                }
              ]
            }),
            200);
      })),
      campaignId: id);

  test(
      'one card fills all seven fields with the chosen default provider and model',
      () async {
    final result = await generator().fillEmpty(cards: cards, fields: const {});
    expect(result,
        {for (final field in CampaignField.values) field: answer[field.key]});
    expect(result.length, 7);
    final request = requests.single;
    expect(request.url.host, 'api.groq.com');
    expect(request.headers['authorization'], 'Bearer groq-key');
    final body = jsonDecode(request.body);
    expect(body['model'], 'vision-1');
    expect(body['messages'].last['content'], contains('A courier'));
    expect(request.body, isNot(contains('hidden')));
  });
  test('only blank fields are returned even when the model proposes overwrites',
      () async {
    final fields = {for (final field in CampaignField.values) field: 'kept'};
    expect(await generator().fillEmpty(cards: cards, fields: fields), isEmpty);
    expect(requests, isEmpty);
    fields[CampaignField.premise] = '  ';
    reply = '{"premise":"A letter","title":"overwrite","engine_rules":{}}';
    expect(await generator().fillEmpty(cards: cards, fields: fields),
        {CampaignField.premise: 'A letter'});
    expect(fields[CampaignField.title], 'kept');
    expect(fields[CampaignField.premise], '  ');
    expect(requests.single.body, contains('kept'));
  });
  test('expand sends both cards and existing text to the campaign story model',
      () async {
    final value =
        await generator('abc').suggest(CampaignField.premise, cards: const [
      ...cards,
      {'name': 'Bryn', 'role': 'npc'}
    ], fields: const {
      CampaignField.premise: 'Ari carries a letter'
    });
    expect(value, answer['premise']);
    final request = requests.single;
    expect(request.url.host, 'openrouter.ai');
    expect(request.headers['authorization'], 'Bearer router-key');
    expect(jsonDecode(request.body)['model'], 'story/model');
    expect(request.body, contains('Bryn'));
    expect(request.body, contains('Ari carries a letter'));
  });
  test('an empty field can be written independently', () async {
    reply = '{"title":"Islands"}';
    expect(
        await generator()
            .suggest(CampaignField.title, cards: cards, fields: const {}),
        'Islands');
    expect(requests.length, 1);
  });
  test('mixed replies preserve valid suggestions in one call', () async {
    reply = jsonEncode({
      ...answer,
      'relationship_start': 'friendly',
      'story_tone': ' ',
      'play_style': 42
    });
    final result = await generator().fillEmpty(cards: cards, fields: const {});
    expect(result, {
      CampaignField.title: answer['title'],
      CampaignField.premise: answer['premise'],
      CampaignField.campaignType: 'relationship',
      CampaignField.worldRules: answer['world_rules'],
    });
    expect(requests.length, 1);
  });

  test('adventure omits relationship start and bounds prompt context',
      () async {
    final fields = {
      CampaignField.campaignType: 'adventure',
      CampaignField.premise: 'a' * 5000,
      CampaignField.title: 'b' * 4000,
    };
    final result = await generator().fillEmpty(cards: cards, fields: fields);
    expect(result.containsKey(CampaignField.relationshipStart), isFalse);
    final request = jsonDecode(requests.single.body);
    final context = jsonDecode(request['messages'].last['content']);
    expect(context['fields_to_write'],
        ['story_tone', 'world_rules', 'play_style']);
    expect(context['truncated_fields'], ['premise']);
    expect(context['fields']['premise'], 'a' * 4000);
    expect(fields[CampaignField.premise], hasLength(5000));
  });

  test('selected relationship keeps its start despite a conflicting model type',
      () async {
    reply = jsonEncode({...answer, 'campaign_type': 'adventure'});
    final result = await generator().fillEmpty(cards: cards, fields: const {
      CampaignField.campaignType: 'relationship',
    });
    expect(result.containsKey(CampaignField.campaignType), isFalse);
    expect(result[CampaignField.relationshipStart], 'wary');
  });

  test('generated adventure discards relationship start', () async {
    reply = jsonEncode({...answer, 'campaign_type': 'adventure'});
    final result = await generator().fillEmpty(cards: cards, fields: const {});
    expect(result[CampaignField.campaignType], 'adventure');
    expect(result.containsKey(CampaignField.relationshipStart), isFalse);
  });

  test('unreadable defaults fall back to the engine story choice', () async {
    final router = testRouter(keys,
        readDefaults: () async => throw StateError('unreadable'));
    final task = await router.storyGenerator(null);
    final fallback = await router.forDefaults(ModelTask.turns);
    expect(task.client, same(fallback.client));
    expect(task.modelOrDefault, fallback.defaultModel);
  });

  test('offline services expose no campaign generator', () {
    final services = AppServices(
        mode: ProviderMode.offline, database: MemoryDatabase(), keyStore: keys);
    addTearDown(services.close);
    expect(services.campaignFillGenerator(), isNull);
  });

  for (final bad in [
    'invalid json',
    '[]',
    '{}',
    '{"play_style":42}',
    '{"play_style":" "}',
    '{"play_style":"unknown"}'
  ]) {
    test('rejects unusable reply $bad', () async {
      reply = bad;
      await expectLater(
          generator()
              .suggest(CampaignField.playStyle, cards: cards, fields: const {}),
          throwsFormatException);
      expect(requests.length, 1);
    });
  }
  test('missing provider key fails before sending cards', () async {
    keys = InMemorySecureKeyStore();
    await expectLater(generator().fillEmpty(cards: cards, fields: const {}),
        throwsA(isA<InferenceException>()));
    expect(requests, isEmpty);
  });
}
