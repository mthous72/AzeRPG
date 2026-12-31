// The default OpenRouter model changed from Claude Haiku 5.5 to Qwen4 35B
// A3B (#1192), and from that to DeepSeek V4.1 Flash 1214 (#1478): what was
// saved before a change keeps the old default where it had left the model
// blank, and what is made after gets the new one with its profile.
import 'dart:convert';

import 'package:azerpg_client/services/campaign_prompt_settings.dart';
import 'package:azerpg_client/services/character_generator.dart';
import 'package:azerpg_client/services/campaigns/campaign_fill_generator.dart';
import 'package:azerpg_client/services/local_database_io.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/app_storage.dart';
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/model_router.dart';
import 'support/sse.dart';

const _haiku = 'anthropic/claude-haiku-5.5';
const _qwen = 'qwen/qwen4-35b-a3b';

Map<String, dynamic> _models(Object? settings) =>
    (settings! as Map)['model_settings'] as Map<String, dynamic>;

void main() {
  group('a campaign saved before the change', () {
    test('names Haiku where it named no model, even with no settings', () {
      for (final settings in [
        null,
        <String, dynamic>{},
        {'model_settings': null},
        {
          'model_settings': {'model': ' '},
        },
      ]) {
        expect(_models(pinPreviousDefault(settings, _haiku))['model'], _haiku);
      }
    });

    test('names it for the outline, cards, backup and fallback too', () {
      final models = _models(
        pinPreviousDefault({
          'story_tone': 'grim',
          'model_settings': {
            'model': 'openai/gpt-4o-mini',
            'temperature': 0.4,
            'tasks': {
              'outline': {'provider': 'openrouter', 'model': null},
              'characters': {'provider': 'groq', 'model': null},
            },
            'backup': {'model': null},
            'nsfw_fallback': {'provider': 'openrouter', 'model': 'x/y'},
          },
        }, _haiku),
      );
      expect(models, {
        'model': 'openai/gpt-4o-mini',
        'temperature': 0.4,
        'tasks': {
          'outline': {'provider': 'openrouter', 'model': _haiku},
          'characters': {'provider': 'groq', 'model': null},
        },
        'backup': {'model': _haiku},
        'nsfw_fallback': {'provider': 'openrouter', 'model': 'x/y'},
      });
    });

    test('is left alone when nothing is blank, or it is not readable', () {
      for (final settings in <Object>[
        {
          'model_settings': {'model': 'openai/gpt-4o-mini'},
        },
        {
          'model_settings': {'provider': 'groq', 'model': null},
        },
        {'model_settings': 'damaged'},
        'damaged',
      ]) {
        expect(pinPreviousDefault(settings, _haiku), same(settings));
      }
    });
  });

  test('saved defaults keep the new default, but not as its own backup', () {
    final models = _models(
      pinPreviousDefaultBackups({
        'model_settings': {
          'model': null,
          'tasks': {
            'outline': {'provider': 'openrouter', 'model': null},
          },
          'backup': {'provider': 'openrouter', 'model': null},
        },
      }, _haiku),
    );
    expect(models['model'], isNull);
    expect((models['tasks'] as Map)['outline'], containsPair('model', null));
    expect(models['backup'], containsPair('model', _haiku));
  });

  group('the database upgrade', () {
    final storage = useIsolatedAppStorage(perTest: true);

    for (final (from, kept) in [(15, _haiku), (16, _qwen)]) {
      test('from schema $from keeps $kept once, and never again', () async {
        var database = await LocalDatabase.open();
        for (final (id, settings) in [
          ('blank', null),
          (
            'named',
            {
              'model_settings': {'model': 'openai/gpt-4o-mini'},
            },
          ),
          (
            'groq',
            {
              'model_settings': {'provider': 'groq', 'model': null},
            },
          ),
        ]) {
          await database.put('campaigns', id, {
            'id': id,
            'title': id,
            'prompt_settings': ?settings,
          });
        }
        await database.putSetting(defaultCampaignPromptSettingsKey, {
          'model_settings': {
            'model': null,
            'backup': {'provider': 'openrouter', 'model': null},
          },
        });
        await database.close();
        final raw = await databaseFactoryFfi.openDatabase(storage.databasePath);
        await raw.insert('campaigns', {
          'id': 'damaged',
          'payload': '{',
          'updated_at': '2026-01-01T00:00:00Z',
        });
        await raw.setVersion(from);
        await raw.close();

        database = await LocalDatabase.open();
        Future<Object?> model(String id) async => _models(
          (await database.get('campaigns', id))!['prompt_settings'],
        )['model'];
        expect(await model('blank'), kept);
        expect(await model('named'), 'openai/gpt-4o-mini');
        expect(await model('groq'), isNull);
        final defaults = _models(
          await database.getSetting<Map<String, dynamic>>(
            defaultCampaignPromptSettingsKey,
          ),
        );
        expect(defaults['model'], isNull);
        expect(defaults['backup'], containsPair('model', kept));

        // A campaign made since stays blank: it plays the new default.
        await database.put('campaigns', 'new', {'id': 'new', 'title': 'new'});
        await database.close();
        database = await LocalDatabase.open();
        addTearDown(database.close);
        expect(
          (await database.get(
            'campaigns',
            'new',
          ))!.containsKey('prompt_settings'),
          isFalse,
        );
      });
    }
  });

  test(
    'a file keeps the default of its schema; a new one stays blank',
    () async {
      final database = MemoryDatabase();
      await saveCampaignRows(database, 'campaign');
      final document = jsonDecode(
        utf8.decode(await CampaignPorter(database).export(['campaign'])),
      ) as Map<String, dynamic>;
      for (final (schema, expected) in [
        (15, _haiku),
        (16, _qwen),
        (CampaignPorter.databaseSchema, null),
      ]) {
        final read = CampaignBundle.decode(
          utf8.encode(jsonEncode({...document, 'database_schema': schema})),
        );
        final settings = read.campaigns.single.campaign['prompt_settings'];
        expect(
          CampaignPromptSettings.fromJson({
            ...?settings as Map<String, dynamic>?,
          }).modelSettings.model,
          expected,
          reason: 'schema $schema',
        );
      }
    },
  );

  group('a request made outside a story turn', () {
    late List<Map<String, dynamic>> sent;

    MockClient answering(String reply) =>
        MockClient.streaming((request, body) async {
          sent.add(
            jsonDecode(await utf8.decoder.bind(body).join())
                as Map<String, dynamic>,
          );
          return sseResponse([openRouterDelta(reply), openRouterDone]);
        });

    setUp(() => sent = []);

    test(
      'a character is asked for with the default model\'s profile',
      () async {
        final made = await OpenRouterCharacterGenerator(
          OpenRouterClient(
            keyStore: FakeKeyStore(key: 'sk-test'),
            httpClient: answering('{"name": "Ilse"}'),
          ),
        ).generate(role: 'npc', concept: 'a ferryman');

        expect(made['name'], 'Ilse');
        final body = sent.single;
        expect(body['model'], 'deepseek/deepseek-v4.1-flash-1214');
        expect(body['max_tokens'], 2048);
        expect(body['reasoning'], {'enabled': false});
        expect((body['response_format'] as Map)['type'], 'json_schema');
      },
    );

    test('a fill asks for one value from each list', () async {
      final keys = InMemorySecureKeyStore();
      await keys.writeOpenRouterKey('sk-or-v1-test');
      final filled =
          await CampaignFillGenerator(
            testRouter(
              keys,
              httpClient: answering('{"campaign_type": "adventure"}'),
              // A model whose profile asks for a schema.
              defaults: const CampaignModelSettings(model: _qwen),
            ),
          ).fillEmpty(
            cards: const [
              {'name': 'Ilse'},
            ],
            fields: const {},
          );

      expect(filled[CampaignField.campaignType], 'adventure');
      final format = sent.single['response_format'] as Map<String, dynamic>;
      final schema = (format['json_schema'] as Map)['schema'] as Map;
      expect((schema['properties'] as Map)['play_style'], {
        'type': 'string',
        'enum': CampaignField.playStyle.options,
      });
      expect(schema['required'], isNot(contains('relationship_start')));
    });

    test('a Google model thinks as little as it can, with no schema', () async {
      final client = InferenceClient(
        provider: const InferenceProvider(
          id: InferenceProvider.googleAiStudioId,
          name: 'Google AI Studio',
          baseUrl: 'https://example.test/v1',
          reasoning: ReasoningControl.googleEffort,
        ),
        model: 'gemini-3-flash-preview',
        readKey: () async => 'test',
        httpClient: answering('{}'),
      );
      await client.generateStructured(
        systemPrompt: 's',
        userMessage: 'u',
        schema: const {'type': 'object'},
      );
      expect(sent.single['reasoning_effort'], 'minimal');
      expect(sent.single['max_tokens'], 4096);
      expect(sent.single, isNot(contains('response_format')));
    });

    test('another model is asked as before', () async {
      final client = OpenRouterClient(
        model: _haiku,
        keyStore: FakeKeyStore(key: 'sk-test'),
        httpClient: MockClient((request) async {
          sent.add(jsonDecode(request.body) as Map<String, dynamic>);
          return http.Response(
            '{"choices": [{"message": {"content": "{}"}}]}',
            200,
          );
        }),
      );
      await client.generateStructured(
        systemPrompt: 's',
        userMessage: 'u',
        schema: const {'type': 'object'},
      );
      expect(sent.single.keys, {
        'model',
        'messages',
        'temperature',
        'max_tokens',
      });
    });
  });
}
