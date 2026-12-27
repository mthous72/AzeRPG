// A turn that fails before any narration on an error that may clear (#530):
// a 5xx, a 408 or timeout, a network failure or a dropped stream is sent
// again once, after a short wait, then the campaign's backup plays the
// turn, else it fails as before. Never after narration was shown, never for
// a limit, a rejected key, missing credit, a refusal or a cut-off. All time
// here is fake.
import 'dart:async';
import 'dart:convert';

import 'package:azerpg_client/services/diagnostic_logger.dart';
import 'package:azerpg_client/services/inference_client.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/campaign_rows.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';

const _campaignId = 'c';

const _groq = InferenceProvider(
  id: 'groq',
  name: 'Groq',
  baseUrl: 'https://api.groq.com/openai/v1',
);

/// The story reply a turn that plays ends with.
final _story = jsonEncode({'narration': 'Rain falls.', 'proposals': []});

const _noCheck = '{"check": null}';

/// How one request is answered. It may throw, as a failed connection does.
typedef _Reply = Future<http.StreamedResponse> Function();

/// A body that sends [text], then ends with [error] when one is given,
/// else closes. Like a real connection, cancelling it stops it at once.
Stream<List<int>> _body(String text, {Object? error}) {
  late final StreamController<List<int>> body;
  // An async onCancel: its future belongs to the fake clock's zone, so the
  // cancel completes in fake time (as in reasoning_activity_test).
  body = StreamController(
    onListen: () => Timer.run(() {
      if (text.isNotEmpty) body.add(utf8.encode(text));
      if (error != null) body.addError(error);
      unawaited(body.close());
    }),
    onCancel: () async {},
  );
  return body.stream;
}

/// An error [status] with no body: a body would be read through
/// `Stream.timeout`, whose `await for` never ends in fake time.
_Reply _status(int status, {Map<String, String> headers = const {}}) =>
    () async =>
        http.StreamedResponse(const Stream.empty(), status, headers: headers);

/// A whole reply of [events].
_Reply _streams(List<String> events) =>
    () async => http.StreamedResponse(_body(sseBody(events)), 200);

_Reply _answers(String text) =>
    _streams([openRouterDelta(text), openRouterDone]);

/// The connection is reset before any response.
_Reply _resetBeforeReply() =>
    () async => throw http.ClientException('Connection reset by peer');

/// The stream sends [events], then the connection is reset.
_Reply _resetAfter(List<String> events) =>
    () async => http.StreamedResponse(
      _body(
        sseBody(events),
        error: http.ClientException('Connection reset by peer'),
      ),
      200,
    );

/// One request a fake provider received.
typedef _Sent = ({String host, Map<String, dynamic> body});

/// The campaign's provider, and its backup when there is one.
class _Models implements TaskModels {
  _Models(this.main, this.backup, this.backupModel);

  final InferenceClient main;
  final InferenceClient? backup;
  final String backupModel;
  var backupAsked = 0;

  @override
  Future<TaskModel> forCampaign(String campaignId, ModelTask task) async =>
      TaskModel(client: main, defaultModel: main.model);

  @override
  Future<TaskModel> forDefaults(ModelTask task) =>
      forCampaign(_campaignId, task);

  @override
  Future<TurnBackup> nsfwFallbackFor(String campaignId) async =>
      TurnBackup.none;

  @override
  Future<TurnBackup> backupFor(String campaignId) async {
    backupAsked++;
    final client = backup;
    if (client == null) return TurnBackup.none;
    return TurnBackup(
      BackupState.ready,
      providerId: client.provider.id,
      providerName: client.provider.name,
      task: TaskModel(client: client, defaultModel: backupModel),
    );
  }
}

/// One turn, played in fake time.
class _Turn {
  _Turn(
    this.async, {
    required List<_Reply> replies,
    List<_Reply>? backup,
    bool checks = false,
    InferenceProvider provider = InferenceProvider.openRouter,
    InferenceProvider? backupProvider,
    String backupModel = 'llama',
    int? maxOutputTokens,
  }) {
    unawaited(
      saveCampaignRows(
        database,
        _campaignId,
        campaign: {
          if (maxOutputTokens != null)
            'prompt_settings': {
              'model_settings': {'max_output_tokens': maxOutputTokens},
            },
        },
      ),
    );
    async.flushMicrotasks();
    models = _Models(
      _client(provider, replies),
      backup == null ? null : _client(backupProvider ?? _groq, backup),
      backupModel,
    );
    this.provider = DirectTurnProvider(
      store: LocalTurnStore(database, recapLabel: 'Recap'),
      sx5: Sx5Loader(sourceUrl: ''),
      models: models,
      narrativeChecks: checks,
      storySummaries: false,
    );
  }

  final FakeAsync async;
  final database = MemoryDatabase();
  final sent = <_Sent>[];
  final records = <DiagnosticRecord>[];
  late final _Models models;
  late final DirectTurnProvider provider;

  /// Each event, and when it arrived.
  final events = <(Duration, TurnEvent)>[];
  Object? error;
  bool ended = false;
  Duration? endedAt;

  InferenceClient _client(InferenceProvider provider, List<_Reply> replies) {
    var next = 0;
    return InferenceClient(
      provider: provider,
      // A model with no profile, so no reply schema is asked for (#1162).
      model: 'anthropic/claude-haiku-5.5',
      readKey: () async => 'sk-test',
      httpClient: MockClient.streaming((request, body) async {
        sent.add((
          host: request.url.host,
          body: jsonDecode(
            await utf8.decoder.bind(body).join(),
          ) as Map<String, dynamic>,
        ));
        return replies[next++]();
      }),
    );
  }

  void start({Future<void>? abortTrigger}) {
    TurnStreamClient.withProvider(
          provider,
          mode: ProviderMode.direct,
          logger: DiagnosticLogger(sink: records.add),
        )
        .streamTurnEvents(
          campaignId: _campaignId,
          playerInput: 'Look around',
          turnId: 'turn-1',
          abortTrigger: abortTrigger,
        )
        // The play screen's silence limit, as reasoning_activity_test
        // applies it (#520).
        .timeout(NetworkTimeouts.standard.turnSilence)
        .listen(
          (event) => events.add((async.elapsed, event)),
          onError: (Object caught) {
            error ??= caught;
            end();
          },
          onDone: end,
        );
    async.flushMicrotasks();
  }

  /// A failed turn counts as ended at its error: through `Stream.timeout`
  /// its done event does not arrive in fake time.
  void end() {
    if (ended) return;
    ended = true;
    endedAt = async.elapsed;
  }

  void wait(Duration duration) {
    async.elapse(duration);
    async.flushMicrotasks();
  }

  /// Plays the turn to its end.
  void play() {
    start();
    wait(const Duration(seconds: 60));
  }

  String get story => [
    for (final (_, event) in events)
      if (event is TurnNarration) event.text,
  ].join();

  List<String> get notices => [
    for (final (_, event) in events)
      if (event is TurnStateOutcome) event.summary,
  ];

  List<Duration> get activity => [
    for (final (at, event) in events)
      if (event is TurnActivity) at,
  ];

  List<String> get hosts => [for (final request in sent) request.host];

  TurnStreamException get failure => error! as TurnStreamException;

  Map<String, Object?> get turnEvent => records
      .map((record) => record.fields)
      .lastWhere((fields) => fields['event'] == 'turn_stream');

  /// The saved turns' IDs.
  List<String> get savedTurns =>
      (database.tables['turns'] ?? const {}).keys.toList();
}

void main() {
  test('which failures may clear (#530)', () {
    for (final status in [500, 502, 503, 504, 408]) {
      expect(
        InferenceException.forStatus(status, 'X').isTransient,
        isTrue,
        reason: '$status',
      );
    }
    for (final status in [400, 401, 402, 403, 404, 429]) {
      expect(
        InferenceException.forStatus(status, 'X').isTransient,
        isFalse,
        reason: '$status',
      );
    }
    expect(
      const InferenceException('x', code: 'provider_network').isTransient,
      isTrue,
    );
    expect(
      const InferenceException('x', code: 'provider_disconnected').isTransient,
      isTrue,
    );
    expect(ChatClient.truncated.isTransient, isFalse);
    expect(ChatClient.aborted.isTransient, isFalse);
    expect(
      const InferenceException('x', code: ChatClient.refusedCode).isTransient,
      isFalse,
    );
    expect(
      InferenceException.forStatus(
        503,
        'X',
        retryAfter: const Duration(seconds: 3),
      ).retryAfter,
      const Duration(seconds: 3),
      reason: 'a 5xx keeps its Retry-After',
    );
  });

  group('a story turn', () {
    test('a 503, then a good reply: plays after one retry, no error shown', () {
      fakeAsync((async) {
        final turn = _Turn(async, replies: [_status(503), _answers(_story)])
          ..start();

        turn.wait(const Duration(milliseconds: 1900));
        expect(turn.sent, hasLength(1), reason: 'waiting about 2 seconds');
        turn.wait(const Duration(milliseconds: 200));
        expect(turn.sent, hasLength(2));
        turn.wait(const Duration(seconds: 5));

        expect(turn.error, isNull);
        expect(turn.story, 'Rain falls.');
        expect(turn.notices, isEmpty);
        expect(turn.sent[1].body['messages'], turn.sent[0].body['messages']);
        expect(turn.savedTurns, ['turn-1'], reason: 'the same turn ID, once');
        expect(turn.models.backupAsked, 0);
        expect(turn.turnEvent['outcome'], 'ok');
        expect(turn.turnEvent['transient_retries'], 1);
        expect(turn.turnEvent.containsKey('backup'), isFalse);
      });
    });

    test('a 503 twice with a backup: plays on the backup, with the notice', () {
      fakeAsync((async) {
        final turn = _Turn(
          async,
          replies: [_status(503), _status(503)],
          backup: [_answers(_story)],
        )..play();

        expect(turn.error, isNull);
        expect(turn.hosts, ['openrouter.ai', 'openrouter.ai', 'api.groq.com']);
        expect(turn.sent[2].body['model'], 'llama');
        expect(turn.story, 'Rain falls.');
        expect(turn.notices, [
          'OpenRouter is unavailable right now, so this turn is played with '
              'Groq.',
        ]);
        expect(turn.savedTurns, ['turn-1']);
        final event = turn.turnEvent;
        expect(event['outcome'], 'ok');
        expect(event['provider'], 'groq');
        expect(event['transient_retries'], 1);
        expect(event['backup'], 'used');
        expect(event['backup_reason'], 'transient');
        expect(event['backup_provider'], 'groq');
        expect(event.containsKey('limit'), isFalse);
      });
    });

    test('a 503 twice without a backup: fails with today\'s message', () {
      fakeAsync((async) {
        final turn = _Turn(async, replies: [_status(503), _status(503)])
          ..play();

        expect(turn.sent, hasLength(2));
        expect(turn.failure.code, 'provider_unavailable');
        expect(turn.failure.httpStatus, 503);
        expect(
          turn.failure.message,
          'OpenRouter is unavailable. Try again shortly.',
        );
        expect(turn.savedTurns, isEmpty);
        final event = turn.turnEvent;
        expect(event['outcome'], 'error');
        expect(event['transient_retries'], 1);
        expect(event['backup'], 'none');
        expect(event['backup_reason'], 'transient');
      });
    });

    test('a story reply on the backup gets the backup model\'s limit', () {
      for (final (own, model, sent) in [
        (null, 'anthropic/claude-opus-5.6', 4096),
        (1000, 'anthropic/claude-opus-5.6', 1000),
        (null, 'anthropic/claude-haiku-5.5', 2048),
      ]) {
        fakeAsync((async) {
          final turn = _Turn(
            async,
            replies: [_status(503), _status(503)],
            backup: [_answers(_story)],
            backupProvider: InferenceProvider.openRouter,
            backupModel: model,
            maxOutputTokens: own,
          )..play();

          expect(turn.error, isNull);
          expect(turn.sent.last.body['model'], model);
          expect(
            turn.sent.last.body['max_tokens'],
            sent,
            reason: '$own $model',
          );
        });
      }
    });

    test('a backup that fails too: no second switch', () {
      fakeAsync((async) {
        final turn = _Turn(
          async,
          replies: [_status(503), _status(502)],
          backup: [_status(500)],
        )..play();

        expect(turn.hosts, ['openrouter.ai', 'openrouter.ai', 'api.groq.com']);
        expect(turn.failure.code, 'provider_unavailable');
        expect(
          turn.failure.message,
          startsWith('Groq is unavailable. Try again shortly.'),
        );
        expect(
          turn.failure.message,
          contains('after OpenRouter was unavailable'),
        );
      });
    });

    test('a connection reset before any reply is retried', () {
      fakeAsync((async) {
        final turn = _Turn(
          async,
          replies: [_resetBeforeReply(), _answers(_story)],
        )..play();

        expect(turn.error, isNull);
        expect(turn.sent, hasLength(2));
        expect(turn.story, 'Rain falls.');
      });
    });

    test('a reset after reply text that showed nothing is retried', () {
      fakeAsync((async) {
        // The JSON before the narration shows nothing yet.
        final turn = _Turn(
          async,
          replies: [
            _resetAfter([openRouterDelta('{"narr')]),
            _answers(_story),
          ],
        )..play();

        expect(turn.error, isNull);
        expect(turn.sent, hasLength(2));
        expect(turn.story, 'Rain falls.');
        expect(turn.savedTurns, ['turn-1']);
        expect(
          jsonEncode(turn.database.tables['turns']),
          isNot(contains('{\\"narr{')),
          reason: 'the dropped text is not kept',
        );
      });
    });

    test('a failure after narration started is not retried', () {
      fakeAsync((async) {
        final turn = _Turn(
          async,
          replies: [
            _resetAfter([openRouterDelta('{"narration": "Rain falls. ')]),
            _answers(_story),
          ],
          backup: [_answers(_story)],
        )..play();

        expect(turn.sent, hasLength(1));
        expect(turn.story.trim(), 'Rain falls.');
        expect(turn.failure.code, 'provider_disconnected');
        expect(turn.savedTurns, isEmpty);
        expect(turn.models.backupAsked, 0);
        expect(turn.turnEvent['transient_retries'], 0);
      });
    });

    for (final (name, reply, code) in [
      ('401', _status(401), 'provider_auth'),
      ('402', _status(402), 'provider_payment_required'),
      ('400', _status(400), 'provider_rejected'),
      (
        'a cut-off',
        _streams([openRouterDelta('', finishReason: 'length'), openRouterDone]),
        ChatClient.truncatedCode,
      ),
    ]) {
      test('$name is not retried', () {
        fakeAsync((async) {
          final turn = _Turn(
            async,
            replies: [reply, _answers(_story)],
            backup: [_answers(_story)],
          )..play();

          expect(turn.sent, hasLength(1));
          expect(turn.failure.code, code);
          expect(turn.models.backupAsked, 0);
          expect(turn.turnEvent['transient_retries'], 0);
        });
      });
    }

    test('a refusal is not retried', () {
      fakeAsync((async) {
        final turn = _Turn(
          async,
          provider: InferenceProvider.openAi,
          replies: [
            _streams([
              openRouterDelta('', finishReason: 'content_filter'),
              openRouterDone,
            ]),
            _answers(_story),
          ],
          backup: [_answers(_story)],
        )..play();

        expect(turn.sent, hasLength(1));
        expect(turn.failure.code, ChatClient.refusedCode);
        expect(turn.models.backupAsked, 0);
      });
    });

    test('a free limit is not retried; it keeps its switch (#448)', () {
      fakeAsync((async) {
        final turn = _Turn(
          async,
          replies: [_status(429), _answers(_story)],
          backup: [_answers(_story)],
        )..play();

        expect(turn.hosts, ['openrouter.ai', 'api.groq.com']);
        expect(turn.error, isNull);
        expect(turn.notices.single, contains('free limit was reached'));
        expect(turn.turnEvent['transient_retries'], 0);
        expect(turn.turnEvent['backup_reason'], 'limit');
      });
    });

    test('Retry-After: 3 waits 3 seconds', () {
      fakeAsync((async) {
        final turn = _Turn(
          async,
          replies: [
            _status(503, headers: {'retry-after': '3'}),
            _answers(_story),
          ],
        )..start();

        turn.wait(const Duration(milliseconds: 2900));
        expect(turn.sent, hasLength(1));
        turn.wait(const Duration(milliseconds: 200));
        expect(turn.sent, hasLength(2));
        turn.wait(const Duration(seconds: 5));
        expect(turn.error, isNull);
        expect(turn.story, 'Rain falls.');
      });
    });

    test("Retry-After: 120 doesn't retry", () {
      fakeAsync((async) {
        final turn = _Turn(
          async,
          replies: [
            _status(503, headers: {'retry-after': '120'}),
            _answers(_story),
          ],
          backup: [_answers(_story)],
        )..start();

        turn.wait(const Duration(milliseconds: 100));
        expect(turn.ended, isTrue, reason: 'fails at once');
        expect(turn.sent, hasLength(1));
        expect(turn.failure.code, 'provider_unavailable');
        expect(turn.models.backupAsked, 0, reason: 'fails as today');
        expect(turn.turnEvent['transient_retries'], 0);
      });
    });

    test('the wait marks activity, so the silence limit does not fire', () {
      fakeAsync((async) {
        final turn = _Turn(
          async,
          replies: [
            _status(503, headers: {'retry-after': '10'}),
            _answers(_story),
          ],
        )..start();

        turn.wait(const Duration(seconds: 9));
        expect(turn.activity, isNotEmpty);
        turn.wait(const Duration(seconds: 5));
        expect(turn.error, isNull);
        expect(turn.story, 'Rain falls.');
      });
    });

    test('Stop during the wait ends the turn at once', () {
      fakeAsync((async) {
        final stop = Completer<void>();
        final turn = _Turn(
          async,
          replies: [_status(503), _answers(_story)],
          backup: [_answers(_story)],
        )..start(abortTrigger: stop.future);

        turn.wait(const Duration(milliseconds: 500));
        expect(turn.ended, isFalse, reason: 'waiting to retry');
        stop.complete();
        turn.wait(Duration.zero);

        expect(turn.ended, isTrue);
        expect(turn.endedAt, const Duration(milliseconds: 500));
        expect(turn.failure.code, turnAbortedCode);
        turn.wait(const Duration(seconds: 10));
        expect(turn.sent, hasLength(1), reason: 'never retried');
        expect(turn.models.backupAsked, 0);
        expect(turn.turnEvent['outcome'], 'cancelled');
        expect(turn.savedTurns, isEmpty);
      });
    });
  });

  group('the check request', () {
    test('a 503, then a good answer: the turn plays after one retry', () {
      fakeAsync((async) {
        final turn = _Turn(
          async,
          checks: true,
          replies: [_status(503), _answers(_noCheck), _answers(_story)],
        )..play();

        expect(turn.error, isNull);
        expect(turn.sent, hasLength(3));
        expect(turn.story, 'Rain falls.');
        expect(turn.turnEvent['transient_retries'], 1);
      });
    });

    test('a 503 twice with a backup: the check and story on the backup', () {
      fakeAsync((async) {
        final turn = _Turn(
          async,
          checks: true,
          replies: [_status(503), _status(503)],
          backup: [_answers(_noCheck), _answers(_story)],
        )..play();

        expect(turn.error, isNull);
        expect(turn.hosts, [
          'openrouter.ai',
          'openrouter.ai',
          'api.groq.com',
          'api.groq.com',
        ]);
        expect(
          turn.notices.where((n) => n.contains('unavailable right now')),
          hasLength(1),
        );
        expect(turn.turnEvent['backup_reason'], 'transient');
      });
    });

    test('Stop during the check wait ends the turn at once', () {
      fakeAsync((async) {
        final stop = Completer<void>();
        final turn = _Turn(
          async,
          checks: true,
          replies: [_status(503), _answers(_noCheck), _answers(_story)],
        )..start(abortTrigger: stop.future);

        turn.wait(const Duration(seconds: 1));
        stop.complete();
        turn.wait(Duration.zero);

        expect(turn.ended, isTrue);
        expect(turn.failure.code, turnAbortedCode);
        turn.wait(const Duration(seconds: 10));
        expect(turn.sent, hasLength(1));
      });
    });
  });
}
