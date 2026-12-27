// Anthropic's own Messages API (#508, ADR-015): what is sent, how a stream
// is read, its errors, and turns and summaries played on it.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/anthropic_client.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/inference_client.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/app_storage.dart';
import 'support/campaign_rows.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';

const _key = 'sk-ant-api03-test0123456789abcdef';

/// A request the fake answered: its URL, headers and JSON body.
typedef _Sent = ({Uri url, Map<String, String> headers, Object? body});

/// Answers each request with the next of [replies] (the last again when
/// they run out) and keeps what was sent.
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

http.StreamedResponse _status(
  int status, {
  String body = '',
  Map<String, String> headers = const {},
}) => http.StreamedResponse(
  Stream.value(utf8.encode(body)),
  status,
  headers: headers,
);

AnthropicClient _client(
  http.Client httpClient, {
  String model = 'claude-haiku-5-5',
  String? key = _key,
}) => AnthropicClient(
  provider: InferenceProvider.anthropic,
  readKey: () async => key,
  httpClient: httpClient,
  model: model,
);

Map<String, dynamic> _body(_Sent sent) => sent.body as Map<String, dynamic>;

Matcher _failsWith(String code) =>
    throwsA(isA<InferenceException>().having((e) => e.code, 'code', code));

const _prompt = [
  {'role': 'system', 'content': 'You narrate.'},
  {'role': 'system', 'content': 'Third person.'},
  {'role': 'user', 'content': '[Story so far]'},
  {'role': 'user', 'content': '[Recent turns]'},
  {'role': 'user', 'content': 'I look around.'},
];

void main() {
  group('request', () {
    test(
      'the Messages API, its own headers, system hoisted, turns merged',
      () async {
        final sent = <_Sent>[];
        final text = await _client(
          _recording(sent, [
            () => sseResponse(anthropicStream(['Calm.'])),
          ]),
        ).streamChat(messages: _prompt, temperature: 1.2).join();

        expect(text, 'Calm.');
        final request = sent.single;
        expect(request.url.toString(), 'https://api.anthropic.com/v1/messages');
        expect(request.headers['x-api-key'], _key);
        expect(request.headers['anthropic-version'], anthropicApiVersion);
        expect(anthropicApiVersion, '2023-06-01');
        expect(
          request.headers.keys.map((h) => h.toLowerCase()),
          isNot(contains('authorization')),
        );
        expect(_body(request), {
          'model': 'claude-haiku-5-5',
          'system': 'You narrate.\n\nThird person.',
          'messages': [
            {
              'role': 'user',
              'content': '[Story so far]\n\n[Recent turns]\n\nI look around.',
            },
          ],
          'max_tokens': 2048,
          'stream': true,
        });
      },
    );

    test('nothing is added before a prompt that starts with the model', () {
      final (system, turns) = AnthropicClient.toMessages(const [
        {'role': 'assistant', 'content': 'Hello.'},
        {'role': 'user', 'content': 'Hi.'},
      ]);
      expect(system, isEmpty);
      expect(turns.map((m) => m['role']), ['assistant', 'user']);
    });

    test(
      'a story prompt is sent as before, as one system and one user (#527)',
      () {
        // The order a story turn's prompt had before #527: the check result
        // as a trailing system message, and three user messages.
        final before = AnthropicClient.toMessages(const [
          {'role': 'system', 'content': '[engine]\nRules.'},
          {'role': 'user', 'content': '[campaign]\nAsh Coast.'},
          {'role': 'user', 'content': '[Recent turns]\nEarlier.'},
          {'role': 'user', 'content': 'Player action: look'},
          {'role': 'system', 'content': '[rules result]\nA success.'},
        ]);
        final prompt = TurnPrompt([
          ChatMessage.joined('system', [
            '[engine]\nRules.',
            '[rules result]\nA success.',
          ]),
          ChatMessage.joined('user', [
            '[campaign]\nAsh Coast.',
            '[Recent turns]\nEarlier.',
            'Player action: look',
          ]),
        ]);
        final after = AnthropicClient.toMessages([
          for (final message in prompt.messages) message.toJson(),
        ]);
        expect(after.$1, before.$1);
        expect(after.$2, before.$2);
        expect(after.$2, hasLength(1));
      },
    );

    test(
      'a cached prefix makes the system prompt two blocks, one marked (#532)',
      () {
        final message = ChatMessage.joined('system', [
          '[engine]\nRules.',
          '[this turn]\nHidden.',
          'Result.',
        ], cachedParts: 1);
        final (system, turns) = AnthropicClient.toMessages([
          message.toRequest(),
          {'role': 'user', 'content': 'Player action: look'},
        ]);

        expect(system, [
          {
            'type': 'text',
            'text': '[engine]\nRules.',
            'cache_control': {'type': 'ephemeral'},
          },
          {'type': 'text', 'text': '\n\n[this turn]\nHidden.\n\nResult.'},
        ]);
        // The blocks' text is the message's, as it is.
        expect(
          [for (final block in system as List) block['text']].join(),
          message.content,
        );
        // The app's own key is never sent.
        expect(turns, [
          {'role': 'user', 'content': 'Player action: look'},
        ]);
      },
    );

    test('a cached prefix that is the whole system prompt is one block', () {
      final (system, _) = AnthropicClient.toMessages([
        ChatMessage.joined('system', [
          '[engine]\nRules.',
          '',
        ], cachedParts: 1).toRequest(),
      ]);
      expect(system, [
        {
          'type': 'text',
          'text': '[engine]\nRules.',
          'cache_control': {'type': 'ephemeral'},
        },
      ]);
    });

    test(
      'light reasoning in Anthropic form, nothing when reasoning is on',
      () async {
        final sent = <_Sent>[];
        final client = _client(
          _recording(sent, [
            () => sseResponse(anthropicStream(['x'])),
          ]),
        );
        await client
            .streamChat(messages: _prompt, lightReasoning: true)
            .drain();
        await client
            .streamChat(
              messages: _prompt,
              model: 'claude-opus-5-5',
              lightReasoning: true,
            )
            .drain();
        await client.streamChat(messages: _prompt).drain();

        expect(_body(sent[0])['thinking'], {'type': 'disabled'});
        expect(_body(sent[0]).containsKey('output_config'), isFalse);
        expect(_body(sent[1])['output_config'], {'effort': 'low'});
        expect(_body(sent[1]).containsKey('thinking'), isFalse);
        expect(_body(sent[2]).containsKey('thinking'), isFalse);
        expect(_body(sent[2]).containsKey('output_config'), isFalse);
        for (final request in sent) {
          expect(_body(request).containsKey('temperature'), isFalse);
        }
      },
    );

    test('a 400 for the reasoning field is retried once without it', () async {
      final sent = <_Sent>[];
      final client = _client(
        _recording(sent, [
          () => _status(400, body: '{"type":"error"}'),
          () => sseResponse(anthropicStream(['Calm.'])),
        ]),
      );
      expect(
        await client.streamChat(messages: _prompt, lightReasoning: true).join(),
        'Calm.',
      );
      await client.streamChat(messages: _prompt, lightReasoning: true).drain();
      expect(sent, hasLength(3));
      expect(_body(sent[0]).containsKey('thinking'), isTrue);
      expect(_body(sent[1]).containsKey('thinking'), isFalse);
      expect(_body(sent[2]).containsKey('thinking'), isFalse);
    });
  });

  group('stream', () {
    test(
      'text in order, thinking ignored, usage once with input and output',
      () async {
        final usage = <InferenceUsage>[];
        final events = anthropicStream(
          ['The tide', ' turns.'],
          inputTokens: 40,
          outputTokens: 9,
        );
        events.insert(
          3,
          anthropicEvent('content_block_delta', {
            'index': 0,
            'delta': {'type': 'thinking_delta', 'thinking': 'Hmm.'},
          }),
        );
        events.first = anthropicEvent('message_start', {
          'message': {
            'usage': {
              'input_tokens': 40,
              'cache_read_input_tokens': 10,
              'cache_creation_input_tokens': 5,
              'output_tokens': 1,
            },
          },
        });
        final text = await _client(_recording([], [() => sseResponse(events)]))
            .streamChat(messages: _prompt, onUsage: usage.add)
            .join();

        expect(text, 'The tide turns.');
        expect(usage, hasLength(1));
        expect(usage.single.promptTokens, 55);
        // Read apart too (#532); the prompt count is still the total.
        expect(usage.single.cachedTokens, 10);
        expect(usage.single.cacheWriteTokens, 5);
        expect(usage.single.completionTokens, 9);
        expect(usage.single.cost, isNull);
      },
    );

    test('max_tokens: the text, the usage, then provider_truncated', () async {
      final usage = <InferenceUsage>[];
      final text = <String>[];
      await expectLater(
        _client(
          _recording([], [
            () => sseResponse(
              anthropicStream(['Edrin begins'], stopReason: 'max_tokens'),
            ),
          ]),
        ).streamChat(messages: _prompt, onUsage: usage.add).forEach(text.add),
        _failsWith(ChatClient.truncatedCode),
      );
      expect(text.join(), 'Edrin begins');
      expect(usage, hasLength(1));
    });

    test('refusal: provider_refused, not a limit', () async {
      await expectLater(
        _client(
          _recording([], [
            () => sseResponse(anthropicStream(['I'], stopReason: 'refusal')),
          ]),
        ).streamChat(messages: _prompt).drain<void>(),
        throwsA(
          isA<InferenceException>()
              .having((e) => e.code, 'code', ChatClient.refusedCode)
              .having(
                (e) => e.message,
                'message',
                startsWith('Anthropic declined to write this reply.'),
              )
              .having((e) => e.isLimit, 'isLimit', isFalse),
        ),
      );
    });

    test(
      'an error event: a rate limit, overloaded, or another error',
      () async {
        Future<void> withError(Map<String, Object> error) => _client(
          _recording([], [
            () => sseResponse([
              anthropicStream(['x']).first,
              anthropicEvent('error', {'error': error}),
            ]),
          ]),
        ).streamChat(messages: _prompt).drain<void>();

        await expectLater(
          withError({'type': 'rate_limit_error', 'message': 'slow down'}),
          throwsA(
            isA<InferenceException>()
                .having((e) => e.isLimit, 'isLimit', isTrue)
                .having(
                  (e) => e.message,
                  'message',
                  contains("Anthropic's rate limit was reached"),
                ),
          ),
        );
        await expectLater(
          withError({'type': 'overloaded_error'}),
          _failsWith('provider_unavailable'),
        );
        await expectLater(
          withError({'type': 'api_error'}),
          _failsWith('provider_stream_error'),
        );
      },
    );

    test('a stream with no message_stop is disconnected', () async {
      final events = anthropicStream(['x'])..removeLast();
      await expectLater(
        _client(_recording([], [() => sseResponse(events)]))
            .streamChat(messages: _prompt)
            .drain<void>(),
        _failsWith('provider_disconnected'),
      );
    });

    test('malformed JSON is malformed', () async {
      await expectLater(
        _client(
          _recording([], [
            () => sseResponse(['event: content_block_delta\ndata: {nope']),
          ]),
        ).streamChat(messages: _prompt).drain<void>(),
        _failsWith('provider_malformed_stream'),
      );
    });
  });

  group('HTTP errors', () {
    Future<InferenceException> failWith(
      http.StreamedResponse Function() reply,
    ) async {
      try {
        await _client(_recording([], [reply]))
            .streamChat(messages: _prompt)
            .drain<void>();
      } on InferenceException catch (error) {
        return error;
      }
      fail('no error');
    }

    test('401, 429 with retry-after, credit balance, 529', () async {
      expect((await failWith(() => _status(401))).code, 'provider_auth');
      final limit = await failWith(
        () => _status(
          429,
          body: '{"type":"error","error":{"type":"rate_limit_error"}}',
          headers: {'retry-after': '30'},
        ),
      );
      expect(limit.isLimit, isTrue);
      expect(limit.retryAfter, const Duration(seconds: 30));
      expect(limit.message, contains('Try again in 30 seconds.'));
      final credit = await failWith(
        () => _status(
          400,
          body:
              '{"type":"error","error":{"type":"invalid_request_error",'
              '"message":"Your credit balance is too low to access the '
              'Anthropic API."}}',
        ),
      );
      expect(credit.code, 'provider_payment_required');
      expect(
        credit.message,
        startsWith('Your Anthropic account is out of credit.'),
      );
      expect(credit.message, isNot(contains('too low')));
      expect((await failWith(() => _status(400))).code, 'provider_rejected');
      expect((await failWith(() => _status(529))).code, 'provider_unavailable');
    });

    test('no key: nothing is sent', () async {
      final sent = <_Sent>[];
      await expectLater(
        _client(
          _recording(sent, [() => _status(200)]),
          key: null,
        ).streamChat(messages: _prompt).drain<void>(),
        _failsWith(InferenceException.keyMissing),
      );
      expect(sent, isEmpty);
    });
  });

  group('key test and model list', () {
    test('the key test lists one model with the key', () async {
      final requests = <http.Request>[];
      Future<bool> test(int status) => _client(
        MockClient((request) async {
          requests.add(request);
          return http.Response('{"data": []}', status);
        }),
      ).testConnection();

      expect(await test(200), isTrue);
      expect(await test(401), isFalse);
      expect(await test(403), isFalse);
      await expectLater(test(503), _failsWith('provider_unavailable'));
      expect(
        requests.first.url.toString(),
        'https://api.anthropic.com/v1/models?limit=1',
      );
      expect(requests.first.headers['x-api-key'], _key);
      expect(requests.first.headers['anthropic-version'], anthropicApiVersion);
    });

    test('the model list follows its pages and reads display names', () async {
      final requests = <http.Request>[];
      final models = await _client(
        MockClient((request) async {
          requests.add(request);
          final after = request.url.queryParameters['after_id'];
          return http.Response(
            jsonEncode(
              after == null
                  ? {
                      'data': [
                        {
                          'id': 'claude-sonnet-5-5',
                          'display_name': 'Claude Sonnet 5.5',
                          'max_input_tokens': 1000000,
                        },
                      ],
                      'has_more': true,
                      'last_id': 'claude-sonnet-5-5',
                    }
                  : {
                      'data': [
                        {
                          'id': 'claude-haiku-5-5',
                          'display_name': 'Claude Haiku 5.5',
                        },
                        {'id': 'claude-x'},
                      ],
                      'has_more': false,
                      'last_id': 'claude-x',
                    },
            ),
            200,
          );
        }),
      ).listModels();

      expect(requests, hasLength(2));
      expect(requests.first.url.queryParameters, {'limit': '1000'});
      expect(requests.last.url.queryParameters, {
        'limit': '1000',
        'after_id': 'claude-sonnet-5-5',
      });
      expect(
        [for (final m in models) m.name],
        ['Claude Haiku 5.5', 'Claude Sonnet 5.5', 'claude-x'],
      );
      expect(models[1].contextLength, 1000000);
    });

    test('the model list stops after five pages', () async {
      var requests = 0;
      await _client(
        MockClient((request) async {
          requests++;
          return http.Response(
            jsonEncode({
              'data': [
                {'id': 'claude-$requests'},
              ],
              'has_more': true,
              'last_id': 'claude-$requests',
            }),
            200,
          );
        }),
      ).listModels();
      expect(requests, AnthropicClient.maxModelPages);
    });
  });

  group('generate', () {
    test('joins the text blocks', () async {
      final sent = <_Sent>[];
      final text = await _client(
        _recording(sent, [
          () => _status(
            200,
            body: jsonEncode({
              'content': [
                {'type': 'thinking', 'thinking': 'Hmm.'},
                {'type': 'text', 'text': 'Edrin, '},
                {'type': 'text', 'text': 'a sailor.'},
              ],
              'stop_reason': 'end_turn',
            }),
          ),
        ]),
      ).generate(systemPrompt: 'Write a card.', userMessage: 'Edrin');

      expect(text, 'Edrin, a sailor.');
      expect(_body(sent.single), {
        'model': 'claude-haiku-5-5',
        'system': 'Write a card.',
        'messages': [
          {'role': 'user', 'content': 'Edrin'},
        ],
        'max_tokens': 2048,
      });
    });

    test('a refusal is provider_refused; an empty reply says so', () async {
      await expectLater(
        _client(
          _recording([], [
            () => _status(
              200,
              body: jsonEncode({'content': [], 'stop_reason': 'refusal'}),
            ),
          ]),
        ).generate(systemPrompt: 's', userMessage: 'u'),
        _failsWith(ChatClient.refusedCode),
      );
      await expectLater(
        _client(
          _recording([], [
            () => _status(
              200,
              body: jsonEncode({'content': [], 'stop_reason': 'end_turn'}),
            ),
          ]),
        ).generate(systemPrompt: 's', userMessage: 'u'),
        throwsA(
          isA<InferenceException>().having(
            (e) => e.message,
            'message',
            'Anthropic returned no generated content',
          ),
        ),
      );
    });

    test('an empty reply at max_tokens is truncated (#735)', () async {
      await expectLater(
        _client(
          _recording([], [
            () => _status(
              200,
              body: jsonEncode({
                'content': [
                  {'type': 'thinking', 'thinking': 'Hmm.'},
                ],
                'stop_reason': 'max_tokens',
              }),
            ),
          ]),
        ).generate(systemPrompt: 's', userMessage: 'u'),
        _failsWith(ChatClient.truncatedCode),
      );
    });

    test('a model that always thinks: light effort and its limit', () async {
      for (final (asked, limit) in [(null, 4096), (8192, 8192)]) {
        final sent = <_Sent>[];
        final text =
            await _client(
              _recording(sent, [
                () => sseResponse(anthropicStream(['Edrin, ', 'a sailor.'])),
              ]),
            ).generate(
              systemPrompt: 's',
              userMessage: 'u',
              model: 'claude-opus-5-6',
              maxOutputTokens: asked,
            );
        expect(text, 'Edrin, a sailor.');
        expect(_body(sent.single)['max_tokens'], limit);
        expect(_body(sent.single)['output_config'], {'effort': 'low'});
      }
    });

    test('a model that always thinks: a cut-off reply is kept', () async {
      Future<String> cutOff(List<String> text) => _client(
        _recording([], [
          () => sseResponse(anthropicStream(text, stopReason: 'max_tokens')),
        ]),
      ).generate(systemPrompt: 's', userMessage: 'u', model: 'claude-opus-5-6');

      expect(await cutOff(['Edrin, a']), 'Edrin, a');
      await expectLater(cutOff([]), _failsWith(ChatClient.truncatedCode));
    });

    test('sends a one-request output limit (#735)', () async {
      final sent = <_Sent>[];
      await _client(
        _recording(sent, [
          () => _status(
            200,
            body: jsonEncode({
              'content': [
                {'type': 'text', 'text': 'x'},
              ],
              'stop_reason': 'end_turn',
            }),
          ),
        ]),
      ).generate(systemPrompt: 's', userMessage: 'u', maxOutputTokens: 8192);
      expect(_body(sent.single)['max_tokens'], 8192);
    });
  });

  group('turns played on Anthropic', () {
    useIsolatedAppStorage();
    const campaignId = 'c';
    late MemoryDatabase database;
    late LocalTurnStore store;
    late List<Map<String, dynamic>> requests;

    setUp(() async {
      database = MemoryDatabase();
      store = LocalTurnStore(database, recapLabel: 'Recap');
      requests = [];
      await saveCampaignRows(database, campaignId);
    });

    // A story turn's system prompt is text blocks (#532); a summary's is
    // text.
    bool isSummary(Map<String, dynamic> body) => switch (body['system']) {
      final String system => system.startsWith('You keep the story summary'),
      _ => false,
    };

    DirectTurnProvider direct(
      List<String> Function(Map<String, dynamic>) reply, {
      String stopReason = 'end_turn',
    }) {
      final client = _client(
        MockClient.streaming((request, body) async {
          final sent = jsonDecode(
            await utf8.decoder.bind(body).join(),
          ) as Map<String, dynamic>;
          requests.add(sent);
          return sseResponse(
            anthropicStream(
              reply(sent),
              stopReason: isSummary(sent) ? 'end_turn' : stopReason,
              inputTokens: 300,
              outputTokens: 40,
            ),
          );
        }),
      );
      return DirectTurnProvider(
        store: store,
        sx5: Sx5Loader(sourceUrl: ''),
        models: SingleClientModels(client),
        storySummaries: true,
      );
    }

    Future<(String, List<TurnUsage>, TurnTrace)> play(
      DirectTurnProvider provider,
      String input,
    ) async {
      final narration = StringBuffer();
      final usage = <TurnUsage>[];
      final trace = TurnTrace('r');
      await for (final event in provider.stream(
        trace,
        campaignId: campaignId,
        playerInput: input,
      )) {
        switch (event) {
          case TurnNarration(:final text):
            narration.write(text);
          case final TurnUsage used:
            usage.add(used);
          default:
        }
      }
      return (narration.toString(), usage, trace);
    }

    test('narration streams and its usage is recorded', () async {
      final (narration, usage, _) = await play(
        direct(
          (_) => ['{"narration": "The tide', ' turns.", "proposals": []}'],
        ),
        'I look around.',
      );

      expect(narration, 'The tide turns.');
      expect(usage.single.promptTokens, 300);
      expect(usage.single.completionTokens, 40);
      expect(requests.single['model'], 'claude-haiku-5-5');
      expect(requests.single['thinking'], {
        'type': 'disabled',
      }, reason: 'story turns ask for light reasoning');
      expect(requests.single.containsKey('temperature'), isFalse);
    });

    test(
      'the system prompt is blocks, the fixed one marked for caching (#532)',
      () async {
        await play(
          direct((_) => ['{"narration": "Rain.", "proposals": []}']),
          'I look around.',
        );
        await play(
          direct((_) => ['{"narration": "Wind.", "proposals": []}']),
          'I wait.',
        );

        final [first, second] = [
          for (final body in requests) body['system'] as List<dynamic>,
        ];
        // One marker, on the first block, which ends after the safety layer.
        final marked = [
          for (final block in first)
            if ((block as Map).containsKey('cache_control')) block,
        ];
        expect(marked, hasLength(1));
        expect(first.first, same(marked.single));
        expect(marked.single['cache_control'], {'type': 'ephemeral'});
        expect(marked.single['type'], 'text');
        final fixed = marked.single['text'] as String;
        expect(fixed, startsWith('[engine]\n'));
        expect(fixed, contains('\n\n[safety]\n'));
        // The same text on the next turn, so the cache can be read.
        expect((second.first as Map)['text'], fixed);
        expect((second.first as Map)['cache_control'], {'type': 'ephemeral'});
        // What changes from turn to turn follows it, unmarked.
        for (final block in first.skip(1)) {
          expect((block as Map).containsKey('cache_control'), isFalse);
        }
        expect(requests.first['messages'], hasLength(1));
      },
    );

    test('cached tokens are reported with the turn\'s usage (#532)', () async {
      final client = _client(
        MockClient.streaming((request, body) async {
          requests.add(
            jsonDecode(await utf8.decoder.bind(body).join())
                as Map<String, dynamic>,
          );
          final events = anthropicStream([
            '{"narration": "Rain.", "proposals": []}',
          ], outputTokens: 40);
          events.first = anthropicEvent('message_start', {
            'message': {
              'usage': {
                'input_tokens': 120,
                'cache_read_input_tokens': 2000,
                'cache_creation_input_tokens': 0,
                'output_tokens': 1,
              },
            },
          });
          return sseResponse(events);
        }),
      );
      final (_, usage, _) = await play(
        DirectTurnProvider(
          store: store,
          sx5: Sx5Loader(sourceUrl: ''),
          models: SingleClientModels(client),
        ),
        'I look around.',
      );

      expect(usage.single.promptTokens, 2120);
      expect(usage.single.cachedTokens, 2000);
      expect(usage.single.cacheWriteTokens, 0);
    });

    test('a cut-off reply keeps its story (#481)', () async {
      final (narration, _, trace) = await play(
        direct(
          (_) => ['{"narration": "Edrin nods.", "propos'],
          stopReason: 'max_tokens',
        ),
        'ask Edrin',
      );

      expect(narration, 'Edrin nods.');
      expect(trace.cutOff, isTrue);
      expect(
        (await store.listTurns(campaignId)).single['narration'],
        'Edrin nods.',
      );
    });

    test('a reply with no JSON object gets one follow-up for its updates '
        '(#694)', () async {
      final (narration, usage, trace) = await play(
        direct(
          (sent) => (sent['messages'] as List).length == 1
              ? ['Edrin ', 'nods.']
              : [
                  '{"proposals": [{"type": "npc_state", "updates": ',
                  '{"emotions": {"trust": 0.5}}}]}',
                ],
        ),
        'ask Edrin',
      );

      expect(narration, 'Edrin nods.');
      expect(trace.objectMissing, isTrue);
      expect(trace.updatesRecovered, isTrue);
      expect(trace.proposalsRead, 1);
      expect(usage, hasLength(2));
      expect(requests, hasLength(2));
      // In the Messages API's form: the same cached system text, then the
      // narration as the model's turn and the ask as the player's.
      expect(requests[1]['system'], requests[0]['system']);
      final messages = requests[1]['messages'] as List;
      expect(messages.first, (requests[0]['messages'] as List).single);
      expect(messages.skip(1), [
        {'role': 'assistant', 'content': 'Edrin nods.'},
        {'role': 'user', 'content': DirectTurnProvider.recoverUpdatesRequest},
      ]);
      // Light thinking, as the model allows.
      expect(requests[1]['thinking'], {'type': 'disabled'});
      expect(
        (await store.listTurns(campaignId)).single['narration'],
        'Edrin nods.',
      );
    });

    test(
      'a cut-off check answer is asked again with more room (#517)',
      () async {
        await saveCampaignRows(
          database,
          campaignId,
          campaign: {
            'prompt_settings': {
              'model_settings': {'reasoning': true},
            },
          },
        );
        final client = _client(
          MockClient.streaming((request, body) async {
            requests.add(
              jsonDecode(await utf8.decoder.bind(body).join())
                  as Map<String, dynamic>,
            );
            return sseResponse(switch (requests.length) {
              // The check answer, cut off, then whole; then the story.
              1 => anthropicStream([
                '{"check": {"kind": "sk',
              ], stopReason: 'max_tokens'),
              2 => anthropicStream(['{"check": null}']),
              _ => anthropicStream(['{"narration": "Rain.", "proposals": []}']),
            });
          }),
        );
        final provider = DirectTurnProvider(
          store: store,
          sx5: Sx5Loader(sourceUrl: ''),
          models: SingleClientModels(client),
          narrativeChecks: true,
        );

        final (narration, usage, trace) = await play(provider, 'Look around');

        expect(narration, 'Rain.');
        expect(requests, hasLength(3));
        expect(requests[0]['max_tokens'], checkDecisionOutputTokens);
        expect(requests[1]['max_tokens'], checkDecisionRetryOutputTokens);
        // Both check requests ask for light reasoning; the story follows the
        // campaign's setting.
        expect(requests[0]['thinking'], {'type': 'disabled'});
        expect(requests[1]['thinking'], {'type': 'disabled'});
        expect(requests[2].containsKey('thinking'), isFalse);
        expect(usage, hasLength(3));
        expect(trace.checkCutOff, isTrue);
        expect(trace.checkRetried, isTrue);
        expect(trace.checkRolled, isFalse);
        expect(trace.checkDecisionUnreadable, isFalse);
      },
    );

    test(
      'a story summary is written with the Anthropic client (#475)',
      () async {
        for (var n = 1; n <= 17; n++) {
          await store.saveTurn(
            campaignId: campaignId,
            existing: await store.listTurns(campaignId),
            id: 't$n',
            playerInput: 'Action $n',
            narration: 'Result $n.',
          );
        }
        final provider = direct(
          (sent) => isSummary(sent)
              ? ['Ari came ashore and met Edrin.']
              : ['{"narration": "Rain.", "proposals": []}'],
        );

        await play(provider, 'Look around');
        await provider.summariesSettled();

        expect(requests.where(isSummary), hasLength(1));
        final saved = await EngineStateStore(database).storySummary(campaignId);
        expect(saved?.summary, 'Ari came ashore and met Edrin.');
      },
    );
  });
}
