// A model that reasons before it writes is still working (#520): its
// reasoning, Anthropic's thinking and pings, and keep-alive comments count
// as activity, so the play screen does not time the turn out. A turn that
// is truly silent still does. All time here is fake.
import 'dart:async';
import 'dart:convert';

import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/services/anthropic_client.dart';
import 'package:azerpg_client/services/conversation/conversation_cache.dart';
import 'package:azerpg_client/services/conversation/conversation_controller.dart';
import 'package:azerpg_client/services/inference_client.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/sse_parser.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';

const _campaignId = 'c';

/// Reasoning text that must never reach the story or the database.
const _secret = 'SECRET-REASONING';

/// The story reply every turn here ends with.
final _story = jsonEncode({'narration': 'Rain falls.', 'proposals': []});

/// One part of a fake reply: [text] sent after [after].
typedef _Part = ({Duration after, String text});

/// A streamed reply that sends each of [parts] after its wait. Like a real
/// connection, cancelling it stops it at once.
http.StreamedResponse _timed(List<_Part> parts) {
  late final StreamController<List<int>> body;
  Timer? timer;
  var next = 0;
  void sendNext() {
    if (next == parts.length) {
      unawaited(body.close());
      return;
    }
    final part = parts[next++];
    timer = Timer(part.after, () {
      body.add(utf8.encode(part.text));
      sendNext();
    });
  }

  // An async onCancel: its future belongs to the fake clock's zone, so the
  // cancel completes in fake time.
  body = StreamController(
    onListen: sendNext,
    onCancel: () async => timer?.cancel(),
  );
  return http.StreamedResponse(body.stream, 200);
}

/// [count] parts made by [part], one every [every].
List<_Part> _every(Duration every, int count, String Function(int) part) => [
  for (var i = 0; i < count; i++) (after: every, text: part(i)),
];

/// An OpenRouter chunk with reasoning and no reply text.
String _reasoning(String text) =>
    'data: ${jsonEncode({
      'choices': [
        {
          'delta': {'content': '', 'reasoning': text},
        },
      ],
    })}\n\n';

String _event(String line) => '$line\n\n';

/// An OpenRouter reply that reasons for 60 seconds, a chunk every 2
/// seconds, then answers [answer].
List<_Part> _reasonsThenAnswers(String answer) => [
  ..._every(const Duration(seconds: 2), 30, (_) => _reasoning(_secret)),
  (after: Duration.zero, text: _event(openRouterDelta(answer))),
  (after: Duration.zero, text: _event(openRouterDone)),
];

/// An OpenRouter reply that answers [answer] at once.
List<_Part> _answers(String answer) => [
  (after: Duration.zero, text: _event(openRouterDelta(answer))),
  (after: Duration.zero, text: _event(openRouterDone)),
];

/// A direct turn played on [client] in fake time, under the play screen's
/// silence limit as `ConversationController` applies it: the limit ends the
/// turn when no event arrives for [NetworkTimeouts.turnSilence].
///
/// The conversation itself is covered with a scripted provider below: here
/// a timed-out turn's cancel would wait on the fake connection.
class _Play {
  _Play(this.async, ChatClient client, {bool checks = false}) {
    unawaited(saveCampaignRows(database, _campaignId));
    async.flushMicrotasks();
    provider = DirectTurnProvider(
      store: LocalTurnStore(database, recapLabel: 'Recap'),
      sx5: Sx5Loader(sourceUrl: ''),
      models: SingleClientModels(client),
      narrativeChecks: checks,
      storySummaries: false,
    );
  }

  final FakeAsync async;
  final database = MemoryDatabase();
  late final DirectTurnProvider provider;

  /// Each event, and when it arrived.
  final events = <(Duration, TurnEvent)>[];

  /// What ended the turn with an error, and when.
  Object? error;
  Duration? failedAt;

  void start() {
    TurnStreamClient.withProvider(provider, mode: ProviderMode.direct)
        .streamTurnEvents(
          campaignId: _campaignId,
          playerInput: 'Look around',
          turnId: 'turn-1',
        )
        .timeout(NetworkTimeouts.standard.turnSilence)
        .listen(
          (event) => events.add((async.elapsed, event)),
          onError: (Object caught) {
            error ??= caught;
            failedAt ??= async.elapsed;
          },
        );
    async.flushMicrotasks();
  }

  void wait(Duration duration) {
    async.elapse(duration);
    async.flushMicrotasks();
  }

  /// The story text the turn showed.
  String get story => [
    for (final (_, event) in events)
      if (event is TurnNarration) event.text,
  ].join();

  /// When each activity event arrived.
  List<Duration> get activity => [
    for (final (at, event) in events)
      if (event is TurnActivity) at,
  ];

  /// Everything the database holds, as JSON.
  String saved() => jsonEncode(database.tables);

  /// Whether the turn ended without an error and was saved.
  bool get completed =>
      error == null &&
      jsonEncode(database.tables['turns'] ?? const {}).contains('Rain falls.');
}

/// An OpenRouter client whose requests are answered by [replies] in turn.
/// Its network limit is [timeout].
InferenceClient _openRouter(
  List<List<_Part>> replies, {
  Duration timeout = const Duration(seconds: 30),
}) {
  var next = 0;
  return InferenceClient(
    provider: InferenceProvider.openRouter,
    readKey: () async => 'sk-test',
    timeout: timeout,
    httpClient: MockClient.streaming((request, body) async {
      await body.drain<void>();
      return _timed(replies[next++]);
    }),
  );
}

void main() {
  group('the clients report activity', () {
    test('the SSE parser hands comments to its listener', () async {
      final comments = <String>[];
      final events = await Stream<List<int>>.value(
        utf8.encode(': OPENROUTER PROCESSING\n\ndata: {"a":1}\n\n:ping\n\n'),
      ).transform(SseParser(onComment: comments.add)).toList();

      expect(comments, [' OPENROUTER PROCESSING', 'ping']);
      expect(events.single.data, '{"a":1}');
    });

    test(
      'reasoning chunks and keep-alive comments are activity, never text',
      () async {
        var activity = 0;
        final client = InferenceClient(
          provider: InferenceProvider.openRouter,
          readKey: () async => 'sk-test',
          httpClient: MockClient.streaming(
            (request, body) async => sseResponse([
              ': OPENROUTER PROCESSING',
              _reasoning(_secret).trim(),
              'data: ${jsonEncode({
                'choices': [
                  {
                    'delta': {'reasoning_content': _secret},
                  },
                ],
              })}',
              openRouterDelta('Rain.'),
              openRouterDone,
            ]),
          ),
        );

        final text = await client
            .streamChat(messages: const [], onActivity: () => activity++)
            .join();

        expect(text, 'Rain.');
        expect(activity, 3, reason: 'one comment and two reasoning chunks');
      },
    );

    test(
      'Anthropic thinking deltas and pings are activity, never text',
      () async {
        var activity = 0;
        final client = AnthropicClient(
          provider: InferenceProvider.anthropic,
          readKey: () async => 'sk-ant-test',
          httpClient: MockClient.streaming(
            (request, body) async => sseResponse([
              anthropicEvent('ping'),
              anthropicEvent('content_block_delta', {
                'index': 0,
                'delta': {'type': 'thinking_delta', 'thinking': _secret},
              }),
              ...anthropicStream(['Rain.']),
            ]),
          ),
        );

        final text = await client
            .streamChat(
              messages: const [
                {'role': 'user', 'content': 'Hi'},
              ],
              onActivity: () => activity++,
            )
            .join();

        expect(text, 'Rain.');
        // The ping and thinking above, and the ping inside anthropicStream.
        expect(activity, 3);
      },
    );
  });

  group('a turn', () {
    test('60 seconds of reasoning chunks, then text, completes the turn', () {
      fakeAsync((async) {
        final play = _Play(async, _openRouter([_reasonsThenAnswers(_story)]))
          ..start();

        play.wait(const Duration(seconds: 70));

        expect(play.error, isNull, reason: 'not timed out');
        expect(play.activity, isNotEmpty);
        expect(play.story, 'Rain falls.');
        expect(play.completed, isTrue);
      });
    });

    test('60 seconds of Anthropic thinking, then text, completes the turn', () {
      fakeAsync((async) {
        final thinking = _every(
          const Duration(seconds: 2),
          30,
          (_) => _event(
            anthropicEvent('content_block_delta', {
              'index': 0,
              'delta': {'type': 'thinking_delta', 'thinking': _secret},
            }),
          ),
        );
        final client = AnthropicClient(
          provider: InferenceProvider.anthropic,
          readKey: () async => 'sk-ant-test',
          httpClient: MockClient.streaming((request, body) async {
            await body.drain<void>();
            return _timed([
              ...thinking,
              for (final event in anthropicStream([_story]))
                (after: Duration.zero, text: _event(event)),
            ]);
          }),
        );
        final play = _Play(async, client)..start();

        play.wait(const Duration(seconds: 70));

        expect(play.error, isNull, reason: 'not timed out');
        expect(play.activity, isNotEmpty);
        expect(play.story, 'Rain falls.');
        expect(play.completed, isTrue);
      });
    });

    test('keep-alive comments alone keep the turn alive', () {
      fakeAsync((async) {
        // OpenRouter with the reasoning hidden: nothing but comments for a
        // minute, as measured with DeepSeek-R1.
        final play = _Play(
          async,
          _openRouter([
            [
              ..._every(
                const Duration(seconds: 1),
                60,
                (_) => ': OPENROUTER PROCESSING\n\n',
              ),
              ..._answers(_story),
            ],
          ]),
        )..start();

        play.wait(const Duration(seconds: 70));

        expect(play.error, isNull, reason: 'not timed out');
        expect(play.activity, isNotEmpty);
        expect(play.completed, isTrue);
      });
    });

    test('a check request that reasons for 60 seconds does not time out', () {
      fakeAsync((async) {
        final play = _Play(
          async,
          _openRouter([
            _reasonsThenAnswers('{"check": null}'),
            _answers(_story),
          ]),
          checks: true,
        )..start();

        play.wait(const Duration(seconds: 50));
        expect(play.error, isNull);
        expect(play.story, isEmpty, reason: 'still deciding');
        expect(
          play.activity,
          isNotEmpty,
          reason: 'activity from the check request itself',
        );
        play.wait(const Duration(seconds: 20));

        expect(play.error, isNull, reason: 'not timed out');
        expect(play.completed, isTrue);
      });
    });

    test('a truly silent stream still times out after 45 seconds', () {
      fakeAsync((async) {
        // The network limit is set far off, so only the play screen's
        // silence limit can end the turn.
        final play = _Play(
          async,
          _openRouter([
            [(after: const Duration(minutes: 10), text: '')],
          ], timeout: const Duration(minutes: 20)),
        )..start();

        play.wait(const Duration(seconds: 44));
        expect(play.error, isNull);
        play.wait(const Duration(seconds: 2));

        expect(play.error, isA<TimeoutException>());
        expect(play.failedAt, const Duration(seconds: 45));
        expect(play.activity, isEmpty);
      });
    });

    test(
      'a turn that reasons, then goes silent, times out 45 seconds later',
      () {
        fakeAsync((async) {
          final play = _Play(
            async,
            _openRouter([
              [
                ..._every(
                  const Duration(seconds: 2),
                  10,
                  (_) => _reasoning(_secret),
                ),
                (after: const Duration(minutes: 10), text: ''),
              ],
            ], timeout: const Duration(minutes: 20)),
          )..start();

          play.wait(const Duration(seconds: 90));

          expect(play.error, isA<TimeoutException>());
          // The last activity event is sent by 20 seconds, when the last
          // reasoning arrives.
          final last = play.activity.last;
          expect(last, lessThanOrEqualTo(const Duration(seconds: 20)));
          expect(play.failedAt, last + const Duration(seconds: 45));
        });
      },
    );

    test('activity is never saved and never in the story text', () {
      fakeAsync((async) {
        final play = _Play(async, _openRouter([_reasonsThenAnswers(_story)]))
          ..start();
        play.wait(const Duration(seconds: 70));

        expect(play.activity, isNotEmpty);
        expect(play.story, 'Rain falls.');
        expect(play.saved(), contains('Rain falls.'));
        expect(play.saved(), isNot(contains(_secret)));
        expect(play.saved(), isNot(contains('Thinking')));
        expect(play.saved(), isNot(contains('TurnActivity')));
      });
    });

    test('activity is sent only after five quiet seconds, then at most every '
        'five', () {
      fakeAsync((async) {
        final play = _Play(
          async,
          _openRouter([
            [
              ..._every(
                const Duration(milliseconds: 500),
                60,
                (_) => _reasoning(_secret),
              ),
              ..._answers(_story),
            ],
          ]),
        )..start();
        play.wait(const Duration(seconds: 40));

        // 30 seconds of reasoning every half second: one event at most
        // every five seconds, not sixty.
        final times = play.activity;
        expect(times.length, inInclusiveRange(4, 6));
        expect(times.first, greaterThanOrEqualTo(TurnActivity.interval));
        for (var i = 1; i < times.length; i++) {
          expect(
            times[i] - times[i - 1],
            greaterThanOrEqualTo(TurnActivity.interval),
          );
        }
      });
    });
  });

  group('the conversation', () {
    /// A conversation playing [script] in fake time.
    ConversationController conversation(
      FakeAsync async,
      List<(Duration, TurnEvent?)> script,
    ) {
      final provider = _ScriptedProvider(script);
      final controller = ConversationController(
        campaignId: _campaignId,
        streamClient: provider.client,
        cache: ConversationCache(
          SecureStorageCacheStore(MemoryStorage()),
          _campaignId,
        ),
      );
      unawaited(controller.reload());
      async.flushMicrotasks();
      return controller;
    }

    test('activity resets the silence limit and shows thinking until the '
        'narration', () {
      fakeAsync((async) {
        final controller = conversation(async, [
          (const Duration(seconds: 20), const TurnActivity()),
          (const Duration(seconds: 20), const TurnActivity()),
          (const Duration(seconds: 20), const TurnActivity()),
          (const Duration(seconds: 20), const TurnEvent.narration('Rain.')),
        ]);
        addTearDown(controller.dispose);
        expect(controller.send('Look around'), isTrue);
        async.flushMicrotasks();
        expect(controller.thinking, isFalse, reason: 'no activity yet');

        async.elapse(const Duration(seconds: 70));
        expect(controller.busy, isTrue, reason: '70 s in, not timed out');
        expect(controller.thinking, isTrue);
        expect(controller.partial, isEmpty);

        async.elapse(const Duration(seconds: 15));
        expect(controller.partial, 'Rain.');
        expect(
          controller.thinking,
          isFalse,
          reason: 'the narration replaced it',
        );
        expect(controller.status, TurnStatus.streaming);
        expect(controller.errorMessage, isNull);
      });
    });

    test(
      'true silence still times out 45 seconds after the last event',
      () async {
        final async = FakeAsync();
        late final ConversationController controller;
        async.run((async) {
          controller = conversation(async, [
            (const Duration(seconds: 10), const TurnActivity()),
            // The turn would end at 70 seconds, as a request does when the
            // network limit stops it.
            (const Duration(seconds: 60), null),
          ]);
          controller.send('Look around');
          async.flushMicrotasks();

          async.elapse(const Duration(seconds: 54));
          expect(controller.busy, isTrue);
          expect(controller.thinking, isTrue);
          async.elapse(const Duration(seconds: 20));
        });
        addTearDown(controller.dispose);
        // The timed-out turn is cancelled before the error is shown, and the
        // cancel finishes partly outside the fake clock's zone: let it, with
        // no time passing.
        for (var i = 0; i < 20 && controller.busy; i++) {
          await Future<void>.delayed(Duration.zero);
          async.flushMicrotasks();
        }

        // Timed out at 55 seconds, before the turn's own end at 70.
        expect(controller.status, TurnStatus.timedOut);
        expect(controller.thinking, isFalse);
        expect(controller.errorMessage, startsWith('The turn timed out.'));
      },
    );
  });

  group('the play screen', () {
    testWidgets('shows "Thinking…" during activity, then the narration', (
      tester,
    ) async {
      final provider = _EventsProvider();
      await tester.pumpWidget(
        MaterialApp(
          home: ConversationPage(
            campaignId: 'campaign',
            cache: SecureStorageCacheStore(MemoryStorage()),
            streamClient: provider.client,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'look');
      await tester.tap(find.byTooltip('Send'));
      await tester.pump();
      expect(find.text('Thinking…'), findsNothing, reason: 'no activity yet');

      provider.events.add(const TurnActivity());
      await tester.pump();
      expect(find.text('Thinking…'), findsOneWidget);
      expect(find.bySemanticsLabel('Thinking…'), findsOneWidget);

      provider.events.add(const TurnEvent.narration('Rain falls.'));
      await tester.pump();
      expect(find.text('Thinking…'), findsNothing);
      expect(find.text('Rain falls.'), findsOneWidget);

      provider.events.add(const TurnActivity());
      await tester.pump();
      expect(
        find.text('Thinking…'),
        findsNothing,
        reason: 'the narration stays once it began',
      );
      await provider.events.close();
      await tester.pump();
    });
  });
}

/// Plays each turn's [script]: each event after its wait; a null event ends
/// the turn. Cancelling it stops it at once, as a real connection does.
class _ScriptedProvider extends FakeTurnProvider {
  _ScriptedProvider(this.script);

  final List<(Duration, TurnEvent?)> script;

  @override
  Stream<TurnEvent> play(String playerInput, String? turnId) {
    late final StreamController<TurnEvent> events;
    Timer? timer;
    var next = 0;
    void sendNext() {
      if (next == script.length) return;
      final (after, event) = script[next++];
      timer = Timer(after, () {
        if (event == null) {
          unawaited(events.close());
        } else {
          events.add(event);
          sendNext();
        }
      });
    }

    events = StreamController(
      onListen: sendNext,
      onCancel: () async => timer?.cancel(),
    );
    return events.stream;
  }
}

/// Plays each turn from [events].
class _EventsProvider extends FakeTurnProvider {
  // ignore: close_sinks - the fake's stream, ended by the tests that drive it
  final events = StreamController<TurnEvent>();

  @override
  Stream<TurnEvent> play(String playerInput, String? turnId) => events.stream;
}
