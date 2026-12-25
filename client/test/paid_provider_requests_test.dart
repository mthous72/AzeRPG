// What each provider is sent (#508): the OpenAI and xAI differences, and the
// invariant that OpenRouter, catalog and custom providers get exactly the
// request they got before the paid providers were added.
import 'dart:convert';

import 'package:azerpg_client/services/app_services.dart';
import 'package:azerpg_client/services/campaign_prompt_settings.dart';
import 'package:azerpg_client/services/custom_providers.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/paid_providers.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/model_router.dart';
import 'support/sse.dart';

/// A request the fake answered: its URL, headers and JSON body.
typedef _Sent = ({Uri url, Map<String, String> headers, Object? body});

const _messages = [
  {'role': 'system', 'content': 's'},
  {'role': 'user', 'content': 'u'},
];

/// Answers each request with the next of [replies] (the last one again
/// when they run out) and keeps what was sent.
MockClient _recording(
  List<_Sent> sent,
  List<http.StreamedResponse Function()> replies,
) {
  var index = 0;
  return MockClient.streaming((request, body) async {
    final text = await utf8.decoder.bind(body).join();
    sent.add((
      url: request.url,
      headers: request.headers,
      body: text.isEmpty ? null : jsonDecode(text),
    ));
    final reply = replies[index < replies.length ? index : replies.length - 1];
    index++;
    return reply();
  });
}

MockClient _streaming(List<_Sent> sent, List<String> events) =>
    _recording(sent, [() => sseResponse(events)]);

ChatClient _client(
  InferenceProvider provider,
  http.Client httpClient, {
  String model = 'test-model',
}) => buildInferenceClient(
  provider,
  readKey: () async => 'test-key',
  httpClient: httpClient,
  model: model,
);

Map<String, dynamic> _body(_Sent sent) => sent.body as Map<String, dynamic>;

/// A chunk with [content] and [finishReason], and a [refusal] delta.
String _delta({String? content, String? finishReason, String? refusal}) =>
    'data: ${jsonEncode({
      'choices': [
        {
          'delta': {'content': ?content, 'refusal': ?refusal},
          'finish_reason': ?finishReason,
        },
      ],
    })}';

String _usageChunk(int prompt, int completion, {String? content}) =>
    'data: ${jsonEncode({
      'choices': [
        if (content != null) {
            'delta': {'content': content},
          },
      ],
      'usage': {'prompt_tokens': prompt, 'completion_tokens': completion, 'total_tokens': prompt + completion},
    })}';

void main() {
  group('invariant: requests to existing providers are unchanged', () {
    Future<List<_Sent>> streamed(
      ChatClient Function(http.Client) build, {
      required bool light,
    }) async {
      final sent = <_Sent>[];
      await build(_streaming(sent, [openRouterDone]))
          .streamChat(messages: _messages, lightReasoning: light)
          .drain<void>();
      return sent;
    }

    Future<_Sent> generated(ChatClient Function(http.Client) build) async {
      final sent = <_Sent>[];
      await build(
        _recording(sent, [
          () => http.StreamedResponse(
            Stream.value(
              utf8.encode(
                jsonEncode({
                  'choices': [
                    {
                      'message': {'content': 'ok'},
                    },
                  ],
                }),
              ),
            ),
            200,
          ),
        ]),
      ).generate(systemPrompt: 's', userMessage: 'u');
      return sent.single;
    }

    test('OpenRouter', () async {
      // A model with no profile (#1162).
      ChatClient build(http.Client http) => OpenRouterClient(
        model: 'anthropic/claude-haiku-5.5',
        keyStore: FakeKeyStore(key: 'sk-or-v1-test'),
        httpClient: http,
      );
      const base = {
        'model': 'anthropic/claude-haiku-5.5',
        'messages': _messages,
        'temperature': 0.7,
        'max_tokens': 2048,
        'stream': true,
        'usage': {'include': true},
      };
      final plain = (await streamed(build, light: false)).single;
      final light = (await streamed(build, light: true)).single;
      final model = _body(plain)['model'];
      expect(_body(plain), {...base, 'model': model});
      expect(_body(light), {
        ...base,
        'model': model,
        // Changed on purpose (#694): "minimal" turned Claude's thinking
        // on through OpenRouter, and replies then often lost their JSON.
        'reasoning': {'enabled': false},
      });
      expect(
        plain.url.toString(),
        'https://openrouter.ai/api/v1/chat/completions',
      );
      expect(plain.headers, {
        'Authorization': 'Bearer sk-or-v1-test',
        'Content-Type': 'application/json',
        'X-Title': 'AzeRPG',
      });
      final generate = await generated(build);
      expect(_body(generate), {
        'model': model,
        'messages': _messages,
        'temperature': 0.7,
        'max_tokens': 2048,
      });
    });

    test('a catalog provider (Groq)', () async {
      final keys = InMemorySecureKeyStore();
      await keys.writeProviderKey('groq', 'gsk-test');
      final groq = testCatalog().provider('groq')!;
      ChatClient build(http.Client http) {
        final services = AppServices(
          mode: ProviderMode.direct,
          database: MemoryDatabase(),
          keyStore: keys,
          httpClient: http,
        );
        addTearDown(services.close);
        return services.clientFor(groq.toInferenceProvider());
      }

      for (final light in [false, true]) {
        final sent = (await streamed(build, light: light)).single;
        expect(_body(sent), {
          'model': _body(sent)['model'],
          'messages': _messages,
          'temperature': 0.7,
          'max_tokens': 2048,
          'stream': true,
          'stream_options': {'include_usage': true},
        });
        expect(
          sent.url.toString(),
          'https://api.groq.com/openai/v1/chat/completions',
        );
        expect(sent.headers, {
          'Authorization': 'Bearer gsk-test',
          'Content-Type': 'application/json',
        });
      }
      final generate = await generated(build);
      expect(_body(generate).keys, [
        'model',
        'messages',
        'temperature',
        'max_tokens',
      ]);
    });

    test('a custom provider', () async {
      const custom = CustomProvider(
        id: 'custom-local',
        name: 'Local',
        baseUrl: 'http://127.0.0.1:11434/v1',
        needsKey: false,
        models: ['llama3'],
      );
      ChatClient build(http.Client http) {
        final services = AppServices(
          mode: ProviderMode.direct,
          database: MemoryDatabase(),
          keyStore: InMemorySecureKeyStore(),
          httpClient: http,
        );
        addTearDown(services.close);
        return services.clientForCustom(custom);
      }

      for (final light in [false, true]) {
        final sent = (await streamed(build, light: light)).single;
        expect(_body(sent), {
          'model': 'llama3',
          'messages': _messages,
          'temperature': 0.7,
          'max_tokens': 2048,
          'stream': true,
          'stream_options': {'include_usage': true},
        });
        expect(sent.headers, {'Content-Type': 'application/json'});
      }
    });

    test('a catalog provider ends a filtered stream as before', () async {
      final text = await _client(
        const InferenceProvider(
          id: 'groq',
          name: 'Groq',
          baseUrl: 'https://g.test/v1',
        ),
        _streaming([], [
          _delta(content: 'Hello', finishReason: 'content_filter'),
          openRouterDone,
        ]),
      ).streamChat(messages: _messages).join();
      expect(text, 'Hello');
    });
  });

  group('OpenAI', () {
    test(
      'max_completion_tokens, no temperature, usage asked, light effort',
      () async {
        final sent = <_Sent>[];
        final http = _streaming(sent, [openRouterDone]);
        final mini = _client(
          InferenceProvider.openAi,
          http,
          model: 'gpt-5.4-mini',
        );
        await mini
            .streamChat(messages: _messages, lightReasoning: true)
            .drain();
        await mini
            .streamChat(
              messages: _messages,
              model: 'gpt-4.1-mini',
              lightReasoning: true,
            )
            .drain();
        await mini.streamChat(messages: _messages).drain();

        expect(_body(sent[0]), {
          'model': 'gpt-5.4-mini',
          'messages': _messages,
          'max_completion_tokens': 2048,
          'stream': true,
          'reasoning_effort': 'none',
          'stream_options': {'include_usage': true},
        });
        expect(
          _body(sent[1]).containsKey('reasoning_effort'),
          isFalse,
          reason: 'gpt-4.1 takes no reasoning effort',
        );
        expect(
          _body(sent[2]).containsKey('reasoning_effort'),
          isFalse,
          reason: 'reasoning left on sends the default',
        );
        expect(
          sent[0].url.toString(),
          'https://api.openai.com/v1/chat/completions',
        );
        expect(sent[0].headers['Authorization'], 'Bearer test-key');
      },
    );

    test('generate sends max_completion_tokens and no temperature', () async {
      final sent = <_Sent>[];
      await _client(
        InferenceProvider.openAi,
        _recording(sent, [
          () => http.StreamedResponse(
            Stream.value(
              utf8.encode(
                jsonEncode({
                  'choices': [
                    {
                      'message': {'content': 'ok'},
                    },
                  ],
                }),
              ),
            ),
            200,
          ),
        ]),
      ).generate(systemPrompt: 's', userMessage: 'u');
      expect(_body(sent.single).keys, [
        'model',
        'messages',
        'max_completion_tokens',
      ]);
    });
  });

  group('xAI', () {
    test(
      'max_tokens, temperature, no usage field, light effort per model',
      () async {
        final sent = <_Sent>[];
        final client = _client(
          InferenceProvider.xai,
          _streaming(sent, [openRouterDone]),
          model: 'grok-4.3',
        );
        for (final model in [
          'grok-4.3',
          'grok-4.7',
          'grok-4.20-0309-non-reasoning',
        ]) {
          await client
              .streamChat(
                messages: _messages,
                model: model,
                lightReasoning: true,
              )
              .drain();
        }

        expect(_body(sent[0]), {
          'model': 'grok-4.3',
          'messages': _messages,
          'temperature': 0.7,
          'max_tokens': 2048,
          'stream': true,
          'reasoning_effort': 'none',
        });
        expect(_body(sent[1])['reasoning_effort'], 'low');
        expect(_body(sent[2]).containsKey('reasoning_effort'), isFalse);
        expect(sent[0].url.toString(), 'https://api.x.ai/v1/chat/completions');
      },
    );

    test('running usage on every chunk is reported once, the last', () async {
      final reported = <InferenceUsage>[];
      final text = await _client(
        InferenceProvider.xai,
        _streaming([], [
          _usageChunk(100, 1, content: 'A'),
          _usageChunk(100, 2, content: 'B'),
          _usageChunk(100, 3),
          openRouterDone,
        ]),
      ).streamChat(messages: _messages, onUsage: reported.add).join();
      expect(text, 'AB');
      expect(reported, hasLength(1));
      expect(reported.single.promptTokens, 100);
      expect(reported.single.completionTokens, 3);
    });

    test('running usage is reported once before a cut-off', () async {
      final reported = <InferenceUsage>[];
      await expectLater(
        _client(
          InferenceProvider.xai,
          _streaming([], [
            _usageChunk(10, 1, content: 'A'),
            _delta(content: 'B', finishReason: 'length'),
          ]),
        ).streamChat(messages: _messages, onUsage: reported.add).drain<void>(),
        throwsA(
          isA<InferenceException>().having(
            (e) => e.code,
            'code',
            ChatClient.truncatedCode,
          ),
        ),
      );
      expect(reported.single.completionTokens, 1);
    });
  });

  group('light reasoning retry', () {
    test('a 400 is retried once without the field, then remembered', () async {
      final sent = <_Sent>[];
      final client = _client(
        InferenceProvider.openAi,
        _recording(sent, [
          () => http.StreamedResponse(
            Stream.value(utf8.encode('{"error":"bad effort"}')),
            400,
          ),
          () => sseResponse([_delta(content: 'Hi'), openRouterDone]),
        ]),
        model: 'gpt-5.4-mini',
      );

      final first = await client
          .streamChat(messages: _messages, lightReasoning: true)
          .join();
      await client
          .streamChat(messages: _messages, lightReasoning: true)
          .drain();

      expect(first, 'Hi');
      expect(sent, hasLength(3));
      expect(_body(sent[0])['reasoning_effort'], 'none');
      expect(_body(sent[1]).containsKey('reasoning_effort'), isFalse);
      expect(
        _body(sent[2]).containsKey('reasoning_effort'),
        isFalse,
        reason: 'the model is remembered',
      );
    });

    test(
      'OpenRouter: a model that must reason is asked for minimal (#705)',
      () async {
        final sent = <_Sent>[];
        final client = _client(
          InferenceProvider.openRouter,
          _recording(sent, [
            () => http.StreamedResponse(
              Stream.value(
                utf8.encode('{"error":{"message":"Reasoning is mandatory"}}'),
              ),
              400,
            ),
            () => sseResponse([_delta(content: 'Hi'), openRouterDone]),
            () => sseResponse([_delta(content: 'Again'), openRouterDone]),
          ]),
          model: 'deepseek/deepseek-r1-0528',
        );

        final first = await client
            .streamChat(messages: _messages, lightReasoning: true)
            .join();
        await client
            .streamChat(messages: _messages, lightReasoning: true)
            .drain();

        expect(first, 'Hi');
        expect(sent, hasLength(3));
        expect(_body(sent[0])['reasoning'], {'enabled': false});
        expect(_body(sent[1])['reasoning'], {'effort': 'minimal'});
        expect(_body(sent[2])['reasoning'], {
          'effort': 'minimal',
        }, reason: 'the model is remembered');
      },
    );

    test('OpenRouter: a 400 to minimal is not retried again', () async {
      final sent = <_Sent>[];
      final client = _client(
        InferenceProvider.openRouter,
        _recording(sent, [
          () => http.StreamedResponse(
            Stream.value(utf8.encode('reasoning is mandatory')),
            400,
          ),
          () => http.StreamedResponse(
            Stream.value(utf8.encode('reasoning is mandatory')),
            400,
          ),
        ]),
        model: 'some/model',
      );
      await expectLater(
        client
            .streamChat(messages: _messages, lightReasoning: true)
            .drain<void>(),
        throwsA(isA<InferenceException>()),
      );
      expect(sent, hasLength(2));
    });

    test('a 400 without reasoning fields is not retried', () async {
      final sent = <_Sent>[];
      await expectLater(
        _client(
          InferenceProvider.openAi,
          _recording(sent, [
            () => http.StreamedResponse(Stream.value([]), 400),
          ]),
        ).streamChat(messages: _messages).drain<void>(),
        throwsA(isA<InferenceException>()),
      );
      expect(sent, hasLength(1));
    });

    group('remembered across clients (#525)', () {
      /// A fake OpenAI that answers 400 to any request carrying
      /// `reasoning_effort`, and keeps what was sent.
      MockClient rejecting(List<_Sent> sent) =>
          MockClient.streaming((request, body) async {
            final text = await utf8.decoder.bind(body).join();
            final json = jsonDecode(text) as Map<String, dynamic>;
            sent.add((url: request.url, headers: request.headers, body: json));
            return json.containsKey('reasoning_effort')
                ? http.StreamedResponse(
                    Stream.value(utf8.encode('{"error":"bad effort"}')),
                    400,
                  )
                : sseResponse([_delta(content: 'Hi'), openRouterDone]);
          });

      Future<AppServices> services(http.Client httpClient) async {
        final keys = InMemorySecureKeyStore();
        await keys.writeProviderKey('openai', 'sk-test');
        final services = AppServices(
          mode: ProviderMode.direct,
          database: MemoryDatabase(),
          keyStore: keys,
          httpClient: httpClient,
        );
        addTearDown(services.close);
        return services;
      }

      /// One story turn on [model], with the client the router gets for it.
      Future<ChatClient> turn(AppServices services, String model) async {
        final task = await services.modelRouter.resolve(
          CampaignModelSettings(provider: 'openai', model: model),
          ModelTask.turns,
        );
        final text = await task.client
            .streamChat(messages: _messages, model: model, lightReasoning: true)
            .join();
        expect(text, 'Hi');
        return task.client;
      }

      test('two turns make 3 requests, not 4', () async {
        final sent = <_Sent>[];
        final app = await services(rejecting(sent));

        final first = await turn(app, 'gpt-5.4-mini');
        final second = await turn(app, 'gpt-5.4-mini');

        expect(second, same(first), reason: 'one client serves every turn');
        expect(sent, hasLength(3));
        expect(_body(sent[0])['reasoning_effort'], 'none');
        expect(_body(sent[1]).containsKey('reasoning_effort'), isFalse);
        expect(
          _body(sent[2]).containsKey('reasoning_effort'),
          isFalse,
          reason: 'the next turn remembers the model',
        );
      });

      test('a client is reused until its setup changes (#576)', () async {
        final app = await services(rejecting([]));
        final openai = paidProvider('openai')!;

        final first = app.clientForPaid(openai);
        expect(app.clientForPaid(openai), same(first));
        expect(
          app.clientFor(openai.provider, model: 'gpt-5.4'),
          isNot(same(first)),
          reason: 'another default model is another client',
        );
        expect(
          app.clientFor(
            openai.provider.withBaseUrl('https://example.test/v1'),
            model: openai.defaultModel,
          ),
          isNot(same(first)),
          reason: 'another base URL is another client',
        );

        app.clearClients();
        expect(app.clientForPaid(openai), isNot(same(first)));
      });

      test('kept per provider and model', () async {
        final sent = <_Sent>[];
        final app = await services(rejecting(sent));

        await turn(app, 'gpt-5.4-mini');
        await turn(app, 'gpt-5.4');

        expect(
          sent,
          hasLength(4),
          reason: 'another model on the provider tries the field once',
        );
        expect(_body(sent[2])['model'], 'gpt-5.4');
        expect(_body(sent[2]).containsKey('reasoning_effort'), isTrue);
        final rejections = app.lightReasoningRejections;
        expect(rejections.contains('openai', 'gpt-5.4-mini'), isTrue);
        expect(rejections.contains('xai', 'gpt-5.4-mini'), isFalse);
      });

      test('a client built alone keeps its own memory', () async {
        final sent = <_Sent>[];
        for (var i = 0; i < 2; i++) {
          await _client(
            InferenceProvider.openAi,
            rejecting(sent),
            model: 'gpt-5.4-mini',
          ).streamChat(messages: _messages, lightReasoning: true).drain<void>();
        }
        expect(sent, hasLength(4));
      });
    });

    test(
      'OpenRouter never retries a 400 that is not about reasoning',
      () async {
        final sent = <_Sent>[];
        await expectLater(
          OpenRouterClient(
            keyStore: FakeKeyStore(key: 'sk-or-v1-test'),
            httpClient: _recording(sent, [
              () => http.StreamedResponse(Stream.value([]), 400),
            ]),
          ).streamChat(messages: _messages, lightReasoning: true).drain<void>(),
          throwsA(isA<InferenceException>()),
        );
        expect(sent, hasLength(1));
      },
    );
  });

  group('refusals', () {
    for (final (name, chunk) in [
      (
        'content_filter',
        _delta(content: ' then', finishReason: 'content_filter'),
      ),
      ('a refusal delta', _delta(refusal: 'I cannot help with that.')),
    ]) {
      test('$name: text first, then provider_refused', () async {
        final text = <String>[];
        await expectLater(
          _client(
            InferenceProvider.openAi,
            _streaming([], [_delta(content: 'Begin'), chunk]),
          ).streamChat(messages: _messages).forEach(text.add),
          throwsA(
            isA<InferenceException>()
                .having((e) => e.code, 'code', ChatClient.refusedCode)
                .having(
                  (e) => e.message,
                  'message',
                  'OpenAI declined to write this reply. Try rewording your '
                      'action, or choose another model.',
                )
                .having((e) => e.isLimit, 'isLimit', isFalse),
          ),
        );
        expect(text.first, 'Begin');
      });
    }
  });

  group('paid wording', () {
    Future<InferenceException> failWith(
      InferenceProvider provider,
      int status, {
      String body = '',
    }) async {
      try {
        await _client(
          provider,
          _recording([], [
            () =>
                http.StreamedResponse(Stream.value(utf8.encode(body)), status),
          ]),
        ).streamChat(messages: _messages).drain<void>();
      } on InferenceException catch (error) {
        return error;
      }
      fail('no error');
    }

    test('rate, quota and credit for a paid account', () async {
      final rate = await failWith(InferenceProvider.xai, 429);
      expect(rate.isLimit, isTrue);
      expect(
        rate.message,
        "xAI (Grok)'s rate limit was reached: too many requests for now. "
        'Wait a minute, then try again.',
      );
      final quota = await failWith(
        InferenceProvider.openAi,
        429,
        body: '{"error":{"code":"insufficient_quota"}}',
      );
      expect(quota.limit, LimitKind.quota);
      expect(
        quota.message,
        'Your OpenAI quota or spending limit is used up. Add credit or '
        "raise the limit on OpenAI's site, or choose another provider.",
      );
      final credit = await failWith(InferenceProvider.openAi, 402);
      expect(credit.code, 'provider_payment_required');
      expect(
        credit.message,
        "Your OpenAI account is out of credit. Add credit on OpenAI's "
        'site, or choose another provider.',
      );
    });

    test('free wording is unchanged for OpenRouter and the catalog', () async {
      final rate = await failWith(
        const InferenceProvider(
          id: 'groq',
          name: 'Groq',
          baseUrl: 'https://g.test/v1',
        ),
        429,
      );
      expect(
        rate.message,
        "Groq's free limit was reached: too many requests for now. Wait a "
        'minute, then try again.',
      );
      final credit = await failWith(InferenceProvider.openRouter, 402);
      expect(credit.message, 'Your OpenRouter account is out of credit.');
    });
  });
}
