import 'dart:async';
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart'
    show explicitModeBuild, nonSexualRule, sexualContentCode, stockNameRule;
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
      'private': 'hidden',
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
    testRouter(
      keys,
      defaults: const CampaignModelSettings(
        provider: 'groq',
        model: 'vision-1',
      ),
      campaigns: const {'abc': CampaignModelSettings(model: 'story/model')},
      httpClient: MockClient((request) async {
        requests.add(request);
        return http.Response(
          jsonEncode({
            'choices': [
              {
                'message': {'content': reply},
              },
            ],
          }),
          200,
        );
      }),
    ),
    campaignId: id,
  );

  // The router's clients take the build's answer (#251): run with
  // --dart-define=AZERPG_EXPLICIT_MODE=false.
  test(
    'a store build fills from no sexual card, and uses no sexual reply',
    skip: explicitModeBuild ? 'needs a build without it' : false,
    () async {
      final refused = throwsA(
        isA<InferenceException>().having(
          (error) => error.code,
          'code',
          sexualContentCode,
        ),
      );
      await expectLater(
        generator().fillEmpty(
          cards: const [
            {'role': 'npc', 'name': 'Mara', 'description': 'A lewd innkeeper'},
          ],
          fields: const {},
        ),
        refused,
      );
      expect(requests, isEmpty);
      reply = jsonEncode({...answer, 'story_tone': 'Sensual and seductive'});
      await expectLater(
        generator().fillEmpty(cards: cards, fields: const {}),
        refused,
      );
      expect(requests.single.body, contains(nonSexualRule));
    },
  );

  test('one card fills all seven fields with the chosen default provider and model', () async {
    final result = await generator().fillEmpty(cards: cards, fields: const {});
    expect(result, {
      for (final field in CampaignField.newCampaignFields)
        field: answer[field.key],
    });
    expect(result.length, 7);
    final request = requests.single;
    expect(request.url.host, 'api.groq.com');
    expect(request.headers['authorization'], 'Bearer groq-key');
    final body = jsonDecode(request.body);
    expect(body['model'], 'vision-1');
    expect(body['messages'].last['content'], contains('A courier'));
    expect(request.body, isNot(contains('hidden')));
  });
  test(
    'only blank fields are returned even when the model proposes overwrites',
    () async {
      final fields = {
        for (final field in CampaignField.newCampaignFields) field: 'kept',
      };
      expect(
        await generator().fillEmpty(cards: cards, fields: fields),
        isEmpty,
      );
      expect(requests, isEmpty);
      fields[CampaignField.premise] = '  ';
      reply = '{"premise":"A letter","title":"overwrite","engine_rules":{}}';
      expect(await generator().fillEmpty(cards: cards, fields: fields), {
        CampaignField.premise: 'A letter',
      });
      expect(fields[CampaignField.title], 'kept');
      expect(fields[CampaignField.premise], '  ');
      expect(requests.single.body, contains('kept'));
    },
  );
  test(
    'expand sends both cards and existing text to the campaign story model',
    () async {
      final value = await generator('abc').suggest(
        CampaignField.premise,
        cards: const [
          ...cards,
          {'name': 'Bryn', 'role': 'npc'},
        ],
        fields: const {CampaignField.premise: 'Ari carries a letter'},
      );
      expect(value, answer['premise']);
      final request = requests.single;
      expect(request.url.host, 'openrouter.ai');
      expect(request.headers['authorization'], 'Bearer router-key');
      expect(jsonDecode(request.body)['model'], 'story/model');
      expect(request.body, contains('Bryn'));
      expect(request.body, contains('Ari carries a letter'));
    },
  );
  test('an empty field can be written independently', () async {
    reply = '{"title":"Islands"}';
    expect(
      await generator().suggest(
        CampaignField.title,
        cards: cards,
        fields: const {},
      ),
      'Islands',
    );
    expect(requests.length, 1);
  });
  test('mixed replies preserve valid suggestions in one call', () async {
    reply = jsonEncode({
      ...answer,
      'relationship_start': 'friendly',
      'story_tone': ' ',
      'play_style': 42,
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

  test(
    'adventure omits relationship start and bounds prompt context',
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
      expect(context['fields_to_write'], [
        'story_tone',
        'world_rules',
        'play_style',
      ]);
      expect(context['truncated_fields'], ['premise']);
      expect(context['fields']['premise'], 'a' * 4000);
      expect(fields[CampaignField.premise], hasLength(5000));
    },
  );

  test(
    'selected relationship keeps its start despite a conflicting model type',
    () async {
      reply = jsonEncode({...answer, 'campaign_type': 'adventure'});
      final result = await generator().fillEmpty(
        cards: cards,
        fields: const {CampaignField.campaignType: 'relationship'},
      );
      expect(result.containsKey(CampaignField.campaignType), isFalse);
      expect(result[CampaignField.relationshipStart], 'wary');
    },
  );

  test('generated adventure discards relationship start', () async {
    reply = jsonEncode({...answer, 'campaign_type': 'adventure'});
    final result = await generator().fillEmpty(cards: cards, fields: const {});
    expect(result[CampaignField.campaignType], 'adventure');
    expect(result.containsKey(CampaignField.relationshipStart), isFalse);
  });

  test('unreadable defaults fall back to the engine story choice', () async {
    final router = testRouter(
      keys,
      readDefaults: () async => throw StateError('unreadable'),
    );
    final task = await router.storyGenerator(null);
    final fallback = await router.forDefaults(ModelTask.turns);
    expect(task.client, same(fallback.client));
    expect(task.modelOrDefault, fallback.defaultModel);
  });

  test('offline services expose no campaign generator', () {
    final services = AppServices(
      mode: ProviderMode.offline,
      database: MemoryDatabase(),
      keyStore: keys,
    );
    addTearDown(services.close);
    expect(services.campaignFillGenerator(), isNull);
  });

  for (final bad in [
    'invalid json',
    '[]',
    '{}',
    '{"play_style":42}',
    '{"play_style":" "}',
    '{"play_style":"unknown"}',
  ]) {
    test('rejects unusable reply $bad', () async {
      reply = bad;
      await expectLater(
        generator().suggest(
          CampaignField.playStyle,
          cards: cards,
          fields: const {},
        ),
        throwsA(
          isA<CampaignFillException>().having(
            (e) => e.kind,
            'kind',
            CampaignFillFailureKind.unreadable,
          ),
        ),
      );
      expect(requests.length, 1);
    });
  }
  group('card context and output limit (#735)', () {
    final npc = {
      'role': 'npc',
      'name': 'Edrin',
      'description': '${'Edrin mends nets. ' * 100}He keeps bees on the roof.',
      'extensions': {
        'alternate_greetings': ['A lighthouse keeper named Maren.'],
        'character_book': {
          'entries': [
            {
              'keys': ['tide-bell'],
              'content': 'The tide-bell rings only at neap tide.',
            },
          ],
        },
      },
    };

    test(
      'sends the description tail and lorebook, not alternate greetings',
      () async {
        await generator().fillEmpty(
          cards: [cards.first, npc],
          fields: const {},
        );
        final body = jsonDecode(requests.single.body);
        final context = jsonDecode(body['messages'].last['content']);
        final sentNpc = (context['cards'] as List).last as Map;
        final extra = sentNpc['extra_context'] as Map;
        expect(extra['description_rest'], contains('keeps bees on the roof'));
        expect(extra['lorebook'], [
          'tide-bell: The tide-bell rings only at neap tide.',
        ]);
        expect(body['messages'].last['content'], isNot(contains('Maren')));
        final system = body['messages'].first['content'] as String;
        expect(system, contains('extra_context'));
        expect(system, contains('card_text_cut'));
      },
    );

    test('asks for the fill output limit', () async {
      await generator().fillEmpty(cards: cards, fields: const {});
      final body = jsonDecode(requests.single.body) as Map;
      expect(
        body['max_completion_tokens'] ?? body['max_tokens'],
        campaignFillMaxOutputTokens,
      );
    });
  });

  group('failures (#720)', () {
    const groq = CampaignModelSettings(provider: 'groq', model: 'vision-1');
    late List<http.Request> sent;
    CampaignFillGenerator build(
      Future<http.Response> Function(http.Request request, int attempt)
      respond, {
      CampaignModelSettings defaults = groq,
    }) {
      sent = [];
      return CampaignFillGenerator(
        testRouter(
          keys,
          defaults: defaults,
          httpClient: MockClient((request) async {
            sent.add(request);
            return respond(request, sent.length);
          }),
        ),
        retryDelay: Duration.zero,
      );
    }

    http.Response ok(String content, {Map<String, dynamic>? message}) =>
        http.Response(
          jsonEncode({
            'choices': [
              {
                'message': message ?? {'content': content},
              },
            ],
          }),
          200,
        );

    Matcher fillFailure(CampaignFillFailureKind kind) =>
        isA<CampaignFillException>().having((e) => e.kind, 'kind', kind);

    Future<Object?> failure(CampaignFillGenerator generator) async {
      try {
        await generator.fillEmpty(cards: cards, fields: const {});
      } catch (error) {
        return error;
      }
      return null;
    }

    test('a missing key is noProvider and nothing is sent', () async {
      keys = InMemorySecureKeyStore();
      final generator = build((_, _) async => ok(reply));
      final error = await failure(generator);
      expect(error, fillFailure(CampaignFillFailureKind.noProvider));
      expect(
        (error as CampaignFillException).message,
        contains('Tools › Providers'),
      );
      expect(sent, isEmpty);
    });

    test('an unknown provider is noProvider', () async {
      final generator = build(
        (_, _) async => ok(reply),
        defaults: const CampaignModelSettings(provider: 'nowhere'),
      );
      final error = await failure(generator);
      expect(error, fillFailure(CampaignFillFailureKind.noProvider));
      expect(
        (error as CampaignFillException).message,
        contains('Tools › Providers'),
      );
      expect(sent, isEmpty);
    });

    test('a missing setup value is noProvider', () async {
      await keys.writeProviderKey('cloudflare-workers-ai', 'cf-key');
      final generator = build(
        (_, _) async => ok(reply),
        defaults: const CampaignModelSettings(
          provider: 'cloudflare-workers-ai',
        ),
      );
      final error = await failure(generator);
      expect(error, fillFailure(CampaignFillFailureKind.noProvider));
      expect(sent, isEmpty);
    });

    test('a hard refusal is refused, worded for text', () async {
      await keys.writeProviderKey('openai', 'oa-key');
      final generator = build(
        (_, _) async => ok('', message: {'refusal': 'I cannot help.'}),
        defaults: const CampaignModelSettings(
          provider: 'openai',
          model: 'gpt-test',
        ),
      );
      final error = await failure(generator);
      expect(error, fillFailure(CampaignFillFailureKind.refused));
      final message = (error as CampaignFillException).message;
      expect(message, contains('reword'));
      expect(message, contains('another model'));
      expect(message, isNot(contains('action')));
      expect(message, contains('OpenAI'));
    });

    test('a soft refusal in prose is refused', () async {
      final generator = build(
        (_, _) async => ok("I can't continue with this scene."),
      );
      expect(
        await failure(generator),
        fillFailure(CampaignFillFailureKind.refused),
      );
    });

    test(
      'an empty reply cut off at the output limit is cutOff (#735)',
      () async {
        final generator = build(
          (_, _) async => http.Response(
            jsonEncode({
              'choices': [
                {
                  'message': {'content': ''},
                  'finish_reason': 'length',
                },
              ],
            }),
            200,
          ),
        );
        final error = await failure(generator);
        expect(error, fillFailure(CampaignFillFailureKind.cutOff));
        expect(
          (error as CampaignFillException).message,
          allOf(contains('output limit'), contains('kept')),
        );
        expect(sent, hasLength(1));
      },
    );

    test('prose that is not JSON is unreadable', () async {
      final generator = build((_, _) async => ok('Here are some ideas.'));
      final error = await failure(generator);
      expect(error, fillFailure(CampaignFillFailureKind.unreadable));
      expect((error as CampaignFillException).message, contains('kept'));
    });

    test('fenced JSON and JSON with surrounding prose still succeed', () async {
      for (final text in [
        '```json\n{"title":"Ash Coast"}\n```',
        'Sure! {"title":"Ash Coast"} Enjoy.',
      ]) {
        final generator = build((_, _) async => ok(text));
        expect(
          await generator.fillEmpty(
            cards: cards,
            fields: const {},
            scope: const [CampaignField.title],
          ),
          {CampaignField.title: 'Ash Coast'},
        );
      }
    });

    test('a 503 then a 200 succeeds after one automatic retry', () async {
      final generator = build(
        (_, attempt) async =>
            attempt == 1 ? http.Response('{}', 503) : ok('{"title":"Ash"}'),
      );
      expect(
        await generator.fillEmpty(
          cards: cards,
          fields: const {},
          scope: const [CampaignField.title],
        ),
        {CampaignField.title: 'Ash'},
      );
      expect(sent.length, 2);
    });

    test('a 503 twice throws the transient error after two requests', () async {
      final generator = build((_, _) async => http.Response('{}', 503));
      expect(
        await failure(generator),
        isA<InferenceException>().having(
          (e) => e.isTransient,
          'isTransient',
          isTrue,
        ),
      );
      expect(sent.length, 2);
    });

    test('a 401 is not retried', () async {
      final generator = build((_, _) async => http.Response('{}', 401));
      expect(
        await failure(generator),
        isA<InferenceException>().having(
          (e) => e.httpStatus,
          'httpStatus',
          401,
        ),
      );
      expect(sent.length, 1);
    });

    for (final (name, error) in [
      ('a timeout', TimeoutException('slow')),
      ('a network error', http.ClientException('offline')),
    ]) {
      test('$name is transient and retried once', () async {
        final generator = build((_, _) async => throw error);
        expect(
          await failure(generator),
          isA<InferenceException>().having(
            (e) => e.isTransient,
            'isTransient',
            isTrue,
          ),
        );
        expect(sent.length, 2);
      });
    }

    test(
      'suggest with its field missing from a valid object is unreadable',
      () async {
        final generator = build((_, _) async => ok('{"title":"Ash"}'));
        await expectLater(
          generator.suggest(
            CampaignField.premise,
            cards: cards,
            fields: const {},
          ),
          throwsA(fillFailure(CampaignFillFailureKind.unreadable)),
        );
      },
    );
  });

  group('campaign settings fields (#719)', () {
    test(
      'the default fillEmpty scope never requests custom instructions',
      () async {
        reply = jsonEncode({...answer, 'custom_instructions': 'Be brief'});
        final result = await generator().fillEmpty(
          cards: cards,
          fields: const {},
        );
        expect(result.containsKey(CampaignField.customInstructions), isFalse);
        final sent = jsonDecode(
          jsonDecode(requests.single.body)['messages'].last['content'],
        ) as Map<String, dynamic>;
        expect(sent['fields_to_write'], isNot(contains('custom_instructions')));
      },
    );

    test(
      'fillEmpty with the settings scope requests only the blank ones',
      () async {
        reply = jsonEncode({
          'story_tone': 'ignored',
          'world_rules': 'Tides rise',
          'custom_instructions': 'Be brief',
        });
        final result = await generator().fillEmpty(
          cards: cards,
          scope: CampaignField.settingsFields,
          fields: const {CampaignField.storyTone: 'Mine'},
        );
        expect(result, {
          CampaignField.worldRules: 'Tides rise',
          CampaignField.customInstructions: 'Be brief',
        });
        final sent = jsonDecode(
          jsonDecode(requests.single.body)['messages'].last['content'],
        ) as Map<String, dynamic>;
        expect(sent['fields_to_write'], ['world_rules', 'custom_instructions']);
      },
    );

    test(
      'regenerate omits the targets from fields and flags truncated others',
      () async {
        reply = jsonEncode({
          'story_tone': 'New tone',
          'world_rules': 'New rules',
          'custom_instructions': 'New style',
        });
        final result = await generator().regenerate(
          targets: CampaignField.settingsFields,
          cards: cards,
          fields: {
            CampaignField.storyTone: 'old tone',
            CampaignField.worldRules: 'old rules',
            CampaignField.customInstructions: 'old style',
            CampaignField.premise: 'p' * 4100,
          },
        );
        expect(result.length, 3);
        final body = requests.single.body;
        expect(body, isNot(contains('old tone')));
        expect(body, isNot(contains('old rules')));
        expect(body, isNot(contains('old style')));
        final sent = jsonDecode(
          jsonDecode(body)['messages'].last['content'],
        ) as Map<String, dynamic>;
        expect(sent['fields_to_write'], [
          'story_tone',
          'world_rules',
          'custom_instructions',
        ]);
        expect(sent['truncated_fields'], ['premise']);
      },
    );

    test('suggest works for custom instructions', () async {
      reply = '{"custom_instructions":"Favor NPC reactions"}';
      expect(
        await generator().suggest(
          CampaignField.customInstructions,
          cards: cards,
          fields: const {},
        ),
        'Favor NPC reactions',
      );
    });

    test(
      'an invented stock name is swapped, a given one kept (#1442)',
      () async {
        reply = jsonEncode({
          ...answer,
          'premise': 'Ari and Bram seek Maren Voss.',
        });
        final result = await generator().fillEmpty(
          cards: const [
            {'role': 'npc', 'name': 'Bram', 'description': 'A cook'},
          ],
          fields: const {CampaignField.title: 'The Voss Letters'},
        );

        expect(
          result[CampaignField.premise],
          matches(RegExp(r'^Ari and Bram seek (?!Maren)\w+ Voss\.$')),
        );
        expect(result[CampaignField.playStyle], 'narrative');
        final system =
            jsonDecode(requests.single.body)['messages'].first['content']
                as String;
        expect(system, contains(stockNameRule(inUse: {'bram', 'voss'})));
      },
    );

    test('the prompt describes custom instructions', () async {
      await generator().suggest(
        CampaignField.playStyle,
        cards: cards,
        fields: const {},
      );
      final system =
          jsonDecode(requests.single.body)['messages'].first['content']
              as String;
      expect(system, contains('Custom instructions are short style'));
      expect(system, contains('never override safety'));
    });
  });
}
