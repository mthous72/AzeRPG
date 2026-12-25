// One chat client for any OpenAI-compatible provider (#442, ADR-014).

import 'dart:async';
import 'dart:convert';

import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/app_storage.dart';
import 'support/fakes.dart';
import 'support/sse.dart';

/// A second provider, at its own base URL, with none of OpenRouter's extras.
const _freeProvider = InferenceProvider(
  id: 'free-test',
  name: 'Free Test AI',
  baseUrl: 'https://free.example/v1',
);

/// A request the fake answered: its URL, headers and JSON body.
typedef _Sent = ({Uri url, Map<String, String> headers, Object? body});

InferenceClient _freeClient(
  http.Client httpClient, {
  InferenceProvider provider = _freeProvider,
  String? key = 'free-key',
}) => InferenceClient(
  provider: provider,
  readKey: () async => key,
  httpClient: httpClient,
  model: 'free/model',
);

/// Answers every chat request with [events] and keeps what was sent.
MockClient _streaming(List<_Sent> sent, List<String> events) =>
    MockClient.streaming((request, body) async {
      final text = await utf8.decoder.bind(body).join();
      sent.add((
        url: request.url,
        headers: request.headers,
        body: text.isEmpty ? null : jsonDecode(text),
      ));
      return sseResponse(events);
    });

/// The OpenAI usage-only final chunk, with a [cost] some providers add.
String _usageChunk({double? cost}) =>
    'data: ${jsonEncode({
      'choices': [],
      'usage': {'prompt_tokens': 120, 'completion_tokens': 8, 'total_tokens': 128, 'cost': ?cost},
    })}';

void main() {
  useIsolatedAppStorage();

  test('a second provider at another base URL streams a turn', () async {
    final database = await LocalDatabase.open();
    addTearDown(database.close);
    final sent = <_Sent>[];
    final client = TurnStreamClient(
      mode: ProviderMode.direct,
      localDatabase: database,
      openRouterClient: _freeClient(
        _streaming(sent, [
          openRouterDelta('The tide turns.', finishReason: 'stop'),
          _usageChunk(),
          openRouterDone,
        ]),
      ),
    );
    final campaignId = await seedLocalCampaign(database);

    final events = await client
        .streamTurnEvents(
          campaignId: campaignId,
          playerInput: 'wait',
          turnId: 't-1',
        )
        .toList();

    expect(
      events.whereType<TurnNarration>().map((event) => event.text).join(),
      contains('The tide turns.'),
    );
    expect(sent, isNotEmpty);
    for (final request in sent) {
      expect(
        request.url.toString(),
        'https://free.example/v1/chat/completions',
      );
      expect(request.headers['authorization'], 'Bearer free-key');
    }
    final usage = events.whereType<TurnUsage>().toList();
    expect(usage, isNotEmpty);
    expect(usage.first.promptTokens, 120);
    expect(usage.first.cost, isNull);
  });

  test(
    'OpenRouter-only body fields and headers go only to OpenRouter',
    () async {
      final freeSent = <_Sent>[];
      await _freeClient(_streaming(freeSent, [openRouterDone]))
          .streamGenerate(systemPrompt: 's', userMessage: 'u')
          .drain<void>();
      final routerSent = <_Sent>[];
      await OpenRouterClient(
        keyStore: FakeKeyStore(key: 'sk-or-v1-test'),
        httpClient: _streaming(routerSent, [openRouterDone]),
      ).streamGenerate(systemPrompt: 's', userMessage: 'u').drain<void>();

      final free = freeSent.single;
      final freeBody = free.body as Map<String, dynamic>;
      expect(
        free.headers.keys.map((name) => name.toLowerCase()),
        isNot(contains('x-title')),
      );
      expect(freeBody.containsKey('usage'), isFalse);
      expect(freeBody['stream_options'], {'include_usage': true});
      expect(freeBody['model'], 'free/model');

      final router = routerSent.single;
      final routerBody = router.body as Map<String, dynamic>;
      expect(
        router.url.toString(),
        'https://openrouter.ai/api/v1/chat/completions',
      );
      expect(router.headers['X-Title'], 'AzeRPG');
      expect(routerBody['usage'], {'include': true});
      expect(routerBody.containsKey('stream_options'), isFalse);
    },
  );

  test(
    'light reasoning is asked of OpenRouter only, and only when wanted',
    () async {
      List<Map<String, dynamic>> bodies(List<_Sent> sent) => [
        for (final request in sent) request.body as Map<String, dynamic>,
      ];
      const messages = [
        {'role': 'user', 'content': 'u'},
      ];
      final routerSent = <_Sent>[];
      final router = OpenRouterClient(
        keyStore: FakeKeyStore(key: 'sk-or-v1-test'),
        httpClient: _streaming(routerSent, [openRouterDone]),
      );
      await router.streamChat(messages: messages, lightReasoning: true).drain();
      await router.streamChat(messages: messages).drain();
      final freeSent = <_Sent>[];
      await _freeClient(_streaming(freeSent, [openRouterDone]))
          .streamChat(messages: messages, lightReasoning: true)
          .drain();

      expect(bodies(routerSent).first['reasoning'], {'enabled': false});
      expect(bodies(routerSent).last.containsKey('reasoning'), isFalse);
      expect(bodies(freeSent).single.containsKey('reasoning'), isFalse);
    },
  );

  test(
    'the text in the chunk that says the reply was cut off is given out',
    () async {
      final client = _freeClient(
        _streaming([], [
          openRouterDelta('Edrin begins '),
          openRouterDelta('to speak', finishReason: 'length'),
        ]),
      );
      final text = <String>[];

      await expectLater(
        client
            .streamChat(
              messages: [
                {'role': 'user', 'content': 'u'},
              ],
            )
            .forEach(text.add),
        throwsA(
          isA<InferenceException>().having(
            (error) => error.code,
            'code',
            ChatClient.truncatedCode,
          ),
        ),
      );
      expect(text.join(), 'Edrin begins to speak');
    },
  );

  group('how a stream ends (#523, #524)', () {
    final messages = [
      {'role': 'user', 'content': 'u'},
    ];
    Matcher failsWith(String code) => throwsA(
      isA<InferenceException>().having((error) => error.code, 'code', code),
    );

    test(
      'a stream that closes after a content chunk is a disconnect',
      () async {
        final text = <String>[];
        await expectLater(
          _freeClient(_streaming([], [openRouterDelta('Edrin begins')]))
              .streamChat(messages: messages)
              .forEach(text.add),
          failsWith('provider_disconnected'),
        );
        expect(text, ['Edrin begins']);
      },
    );

    test('a finish_reason without [DONE] is a complete reply', () async {
      final reported = <InferenceUsage>[];
      final text = await _freeClient(
        _streaming([], [
          openRouterDelta('Edrin '),
          openRouterDelta('speaks.', finishReason: 'stop'),
          _usageChunk(),
        ]),
      ).streamChat(messages: messages, onUsage: reported.add).join();
      expect(text, 'Edrin speaks.');
      expect(reported.map((usage) => usage.promptTokens), [120]);
    });

    for (final (name, provider, finish, code) in [
      ('a cut-off', _freeProvider, 'length', ChatClient.truncatedCode),
      (
        'a refusal',
        InferenceProvider.openAi,
        'content_filter',
        ChatClient.refusedCode,
      ),
    ]) {
      test('$name still reports the usage that follows it', () async {
        final reported = <InferenceUsage>[];
        final text = <String>[];
        await expectLater(
          _freeClient(
                _streaming([], [
                  openRouterDelta('Edrin begins', finishReason: finish),
                  openRouterDelta(' more than was allowed'),
                  _usageChunk(),
                  openRouterDone,
                ]),
                provider: provider,
              )
              .streamChat(messages: messages, onUsage: reported.add)
              .forEach(text.add),
          failsWith(code),
        );
        expect(text, ['Edrin begins']);
        expect(reported.map((usage) => usage.promptTokens), [120]);
      });
    }

    test('a cut-off on a stream that stays open ends within the wait', () {
      fakeAsync((async) {
        // Sends a cut-off and its usage, then neither data nor an end.
        final body = StreamController<List<int>>(onCancel: () async {});
        addTearDown(body.close);
        final client = _freeClient(
          MockClient.streaming((_, _) async {
            body.add(
              utf8.encode(
                sseBody([
                  openRouterDelta('Edrin begins', finishReason: 'length'),
                  _usageChunk(),
                ]),
              ),
            );
            return http.StreamedResponse(body.stream, 200);
          }),
        );
        final reported = <InferenceUsage>[];
        final text = <String>[];
        Object? error;
        Duration? failedAt;
        client
            .streamChat(messages: messages, onUsage: reported.add)
            .listen(
              text.add,
              onError: (Object caught) {
                error = caught;
                failedAt = async.elapsed;
              },
            );

        async.elapse(
          ChatClient.usageAfterCutOffWait - const Duration(milliseconds: 1),
        );
        expect(error, isNull);
        async.elapse(const Duration(milliseconds: 1));
        async.flushMicrotasks();

        expect(
          error,
          isA<InferenceException>().having(
            (error) => error.code,
            'code',
            ChatClient.truncatedCode,
          ),
        );
        expect(failedAt, ChatClient.usageAfterCutOffWait);
        expect(text, ['Edrin begins']);
        expect(reported.map((usage) => usage.promptTokens), [120]);
        expect(body.hasListener, isFalse, reason: 'the stream is cancelled');
      });
    });
  });

  test('a provider that rejects usage fields is asked for none', () async {
    final sent = <_Sent>[];
    await _freeClient(
      _streaming(sent, [openRouterDone]),
      provider: const InferenceProvider(
        id: 'strict',
        name: 'Strict',
        baseUrl: 'https://strict.example/v1',
        streamUsage: StreamUsageRequest.none,
      ),
    ).streamGenerate(systemPrompt: 's', userMessage: 'u').drain<void>();

    final body = sent.single.body as Map<String, dynamic>;
    expect(body.containsKey('usage'), isFalse);
    expect(body.containsKey('stream_options'), isFalse);
  });

  test(
    'usage without cost is reported, and cost only where it is reported',
    () async {
      final reported = <InferenceUsage>[];
      // A provider that does not report cost: any `cost` it sends is ignored.
      await _freeClient(
            _streaming([], [_usageChunk(cost: 3.5), openRouterDone]),
          )
          .streamGenerate(
            systemPrompt: 's',
            userMessage: 'u',
            onUsage: reported.add,
          )
          .drain<void>();
      await OpenRouterClient(
            keyStore: FakeKeyStore(key: 'sk-or-v1-test'),
            httpClient: _streaming([], [_usageChunk(), openRouterDone]),
          )
          .streamGenerate(
            systemPrompt: 's',
            userMessage: 'u',
            onUsage: reported.add,
          )
          .drain<void>();
      await OpenRouterClient(
            keyStore: FakeKeyStore(key: 'sk-or-v1-test'),
            httpClient: _streaming([], [
              _usageChunk(cost: 0.002),
              openRouterDone,
            ]),
          )
          .streamGenerate(
            systemPrompt: 's',
            userMessage: 'u',
            onUsage: reported.add,
          )
          .drain<void>();

      expect(reported.map((usage) => usage.promptTokens), [120, 120, 120]);
      expect(reported.map((usage) => usage.cost), [null, null, 0.002]);
    },
  );

  group('key test', () {
    Future<(bool, List<http.Request>)> testKey(
      InferenceProvider provider, {
      int status = 200,
    }) async {
      final requests = <http.Request>[];
      final connected = await _freeClient(
        MockClient((request) async {
          requests.add(request);
          return http.Response('{"data": []}', status);
        }),
        provider: provider,
      ).testConnection();
      return (connected, requests);
    }

    test('uses OpenRouter\'s /key', () async {
      final (connected, requests) = await testKey(InferenceProvider.openRouter);
      expect(connected, isTrue);
      expect(requests.single.method, 'GET');
      expect(requests.single.url.path, '/api/v1/key');
    });

    test('falls back to the model list when there is no /key', () async {
      final (connected, requests) = await testKey(_freeProvider);
      expect(connected, isTrue);
      expect(requests.single.method, 'GET');
      expect(requests.single.url.toString(), 'https://free.example/v1/models');
      expect(requests.single.headers['authorization'], 'Bearer free-key');

      final (rejected, _) = await testKey(_freeProvider, status: 401);
      expect(rejected, isFalse);
    });

    test(
      'sends a one-token request when there is no model list either',
      () async {
        const provider = InferenceProvider(
          id: 'tiny',
          name: 'Tiny',
          baseUrl: 'https://tiny.example/v1',
          keyCheck: KeyCheck.tinyRequest,
          listsModels: false,
        );
        final (connected, requests) = await testKey(provider);
        expect(connected, isTrue);
        expect(requests.single.method, 'POST');
        expect(
          requests.single.url.toString(),
          'https://tiny.example/v1/chat/completions',
        );
        final body = jsonDecode(requests.single.body) as Map<String, dynamic>;
        expect(body['max_tokens'], 1);
        expect(body['model'], 'free/model');

        final (rejected, _) = await testKey(provider, status: 403);
        expect(rejected, isFalse);
      },
    );

    test('a 400 that says the key is wrong is a rejection, as Google AI '
        'Studio answers (#1164)', () async {
      Future<bool> answered(String message) => _freeClient(
        MockClient(
          (_) async => http.Response(
            '{"error": {"code": 400, "message": "$message"}}',
            400,
          ),
        ),
        provider: _freeProvider,
      ).testConnection();

      expect(await answered('Please pass a valid API key'), isFalse);
      expect(
        await answered('API key not valid. Please pass a valid API key.'),
        isFalse,
      );
      // Another 400 says nothing about the key.
      await expectLater(
        answered('Unknown parameter'),
        throwsA(isA<InferenceException>()),
      );
    });

    test('reports an outage with the provider\'s name', () async {
      await expectLater(
        testKey(_freeProvider, status: 503),
        throwsA(
          isA<InferenceException>()
              .having((error) => error.code, 'code', 'provider_unavailable')
              .having(
                (error) => error.message,
                'message',
                'Free Test AI is unavailable. Try again shortly.',
              ),
        ),
      );
    });
  });

  test('a provider with no key saved sends nothing', () async {
    var requests = 0;
    final client = _freeClient(
      MockClient((_) async {
        requests++;
        return http.Response('{}', 200);
      }),
      key: null,
    );

    await expectLater(
      client.testConnection(),
      throwsA(
        isA<InferenceException>().having(
          (error) => error.code,
          'code',
          InferenceException.keyMissing,
        ),
      ),
    );
    await expectLater(
      client.streamGenerate(systemPrompt: 's', userMessage: 'u').drain<void>(),
      throwsA(
        isA<InferenceException>().having(
          (error) => error.message,
          'message',
          'Free Test AI key is not configured',
        ),
      ),
    );
    expect(requests, 0);
  });

  test('a provider with no model list says so without a request', () async {
    var requests = 0;
    final client = _freeClient(
      MockClient((_) async {
        requests++;
        return http.Response('{}', 200);
      }),
      provider: const InferenceProvider(
        id: 'nolist',
        name: 'No List',
        baseUrl: 'https://nolist.example/v1',
        listsModels: false,
      ),
    );

    await expectLater(
      client.listModels(),
      throwsA(
        isA<InferenceException>().having(
          (error) => error.code,
          'code',
          InferenceException.unsupported,
        ),
      ),
    );
    expect(requests, 0);
  });

  test('the OpenRouter client is the built-in OpenRouter provider', () {
    final client = OpenRouterClient(keyStore: FakeKeyStore(key: 'k'));
    expect(client.provider, same(InferenceProvider.openRouter));
    expect(client.baseUrl, 'https://openrouter.ai/api/v1');

    final fake = OpenRouterClient(
      keyStore: FakeKeyStore(key: 'k'),
      baseUrl: 'https://fake.test/v1',
    );
    expect(fake.provider.id, 'openrouter');
    expect(fake.provider.keyCheck, KeyCheck.keyEndpoint);
    expect(fake.provider.reportsCost, isTrue);
    expect(fake.baseUrl, 'https://fake.test/v1');
    expect(
      OpenRouterClient.statusError(401).message,
      'OpenRouter rejected the key. Check it on the Providers page.',
    );
  });
}
