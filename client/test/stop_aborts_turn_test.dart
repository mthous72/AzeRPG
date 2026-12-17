// Stop closes the turn's request at once, even when nothing is streaming,
// and Retry right after Stop waits for the stopped turn to end (#526).
import 'dart:async';
import 'dart:convert';

import 'package:azerpg_client/services/anthropic_client.dart';
import 'package:azerpg_client/services/conversation/conversation_cache.dart';
import 'package:azerpg_client/services/conversation/conversation_controller.dart';
import 'package:azerpg_client/services/inference_client.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/local_database_api.dart' show LocalRow;
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';
import 'support/settle.dart';

const _campaignId = 'c';

/// How one request is answered: [headers] gives the response, whose body
/// is [body].
typedef _Reply = void Function(
  Completer<http.StreamedResponse> headers,
  StreamController<List<int>> body,
);

/// Never answers: the request waits for its headers.
void _silent(
  Completer<http.StreamedResponse> headers,
  StreamController<List<int>> body,
) {}

/// Answers, then reasons without ever writing reply text.
void _reasons(
  Completer<http.StreamedResponse> headers,
  StreamController<List<int>> body,
) {
  headers.complete(http.StreamedResponse(body.stream, 200));
  body.add(
    utf8.encode(
      'data: ${jsonEncode({
        'choices': [
          {
            'delta': {'content': '', 'reasoning': 'Thinking'},
          },
        ],
      })}\n\n',
    ),
  );
}

/// Answers with [text], whole.
_Reply _answers(String text) => (headers, body) {
  headers.complete(http.StreamedResponse(body.stream, 200));
  body.add(utf8.encode(sseBody([openRouterDelta(text), openRouterDone])));
  unawaited(body.close());
};

/// An HTTP client that, like `IOClient`, closes a request when its abort
/// trigger completes: before the headers the send fails, after them the
/// body ends with the error. It records which requests were aborted.
class _AbortableHttp extends http.BaseClient {
  _AbortableHttp(this.replies);

  final List<_Reply> replies;
  final sent = <http.BaseRequest>[];

  /// The indexes in [sent] of the requests that were aborted.
  final aborted = <int>[];

  /// The indexes in [sent] of the requests whose body was closed.
  final closed = <int>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final index = sent.length;
    sent.add(request);
    await request.finalize().drain<void>();
    final headers = Completer<http.StreamedResponse>();
    final body = StreamController<List<int>>(
      onCancel: () {
        closed.add(index);
      },
    );
    if (request case http.Abortable(:final abortTrigger?)) {
      unawaited(
        abortTrigger.whenComplete(() {
          aborted.add(index);
          final error = http.RequestAbortedException(request.url);
          if (!headers.isCompleted) {
            headers.completeError(error);
          } else if (!body.isClosed) {
            body.addError(error);
            unawaited(body.close());
          }
        }),
      );
    }
    replies[index](headers, body);
    return headers.future;
  }
}

/// A store whose first save waits for [release], so Stop can land while
/// the turn is saving.
class _SlowSaveStore extends LocalTurnStore {
  _SlowSaveStore(super.database) : super(recapLabel: 'Recap');

  final saving = Completer<void>();
  final release = Completer<void>();

  /// The ID of each turn saved, in order.
  final saves = <String>[];

  @override
  Future<void> saveTurn({
    required String campaignId,
    required List<Map<String, dynamic>> existing,
    required String id,
    required String playerInput,
    required String narration,
    List<LocalRow> engineRows = const [],
    Map<String, dynamic> engineTurn = const {},
  }) async {
    saves.add(id);
    if (!saving.isCompleted) {
      saving.complete();
      await release.future;
    }
    await super.saveTurn(
      campaignId: campaignId,
      existing: existing,
      id: id,
      playerInput: playerInput,
      narration: narration,
      engineRows: engineRows,
      engineTurn: engineTurn,
    );
  }
}

/// A direct-mode conversation on [server], whose turns are kept in
/// [database] by the store [storeOf] makes.
class _Game {
  _Game(
    this.server, {
    MemoryDatabase? database,
    LocalTurnStore Function(MemoryDatabase)? storeOf,
    bool checks = false,
  }) : database = database ?? MemoryDatabase() {
    final turns =
        storeOf?.call(this.database) ??
        LocalTurnStore(this.database, recapLabel: 'Recap');
    final client = InferenceClient(
      provider: InferenceProvider.openRouter,
      readKey: () async => 'sk-test',
      httpClient: server,
    );
    controller = ConversationController(
      campaignId: _campaignId,
      streamClient: TurnStreamClient.withProvider(
        DirectTurnProvider(
          store: turns,
          sx5: Sx5Loader(sourceUrl: ''),
          models: SingleClientModels(client),
          narrativeChecks: checks,
          storySummaries: false,
        ),
        mode: ProviderMode.direct,
      ),
      cache: ConversationCache(
        SecureStorageCacheStore(MemoryStorage()),
        _campaignId,
      ),
      newTurnId: () => 'turn-1',
    );
  }

  final _AbortableHttp server;
  final MemoryDatabase database;
  late final ConversationController controller;

  Future<void> start() async {
    await saveCampaignRows(database, _campaignId);
    await controller.reload();
  }

  /// Waits, in real time, until [done] holds.
  static Future<void> until(bool Function() done) => waitUntil(done);

  /// The turns saved, as stored.
  Map<String, dynamic> get savedTurns =>
      Map.of(database.tables['turns'] ?? const <String, dynamic>{});
}

void main() {
  group('the clients close an aborted request', () {
    test('before the headers arrive', () async {
      final server = _AbortableHttp([_silent]);
      final abort = Completer<void>();
      final client = InferenceClient(
        provider: InferenceProvider.openRouter,
        readKey: () async => 'sk-test',
        httpClient: server,
      );
      final done = client
          .streamChat(
            messages: [
              {'role': 'user', 'content': 'Hi'},
            ],
            abortTrigger: abort.future,
          )
          .toList();
      await _Game.until(() => server.sent.isNotEmpty);

      abort.complete();

      await expectLater(
        done,
        throwsA(
          isA<InferenceException>().having(
            (e) => e.code,
            'code',
            ChatClient.abortedCode,
          ),
        ),
      );
      expect(server.aborted, [0]);
      expect(server.sent.single, isA<http.Abortable>());
    });

    test('while the model reasons', () async {
      final server = _AbortableHttp([_reasons]);
      final abort = Completer<void>();
      var activity = 0;
      final client = InferenceClient(
        provider: InferenceProvider.openRouter,
        readKey: () async => 'sk-test',
        httpClient: server,
      );
      final done = client
          .streamChat(
            messages: [
              {'role': 'user', 'content': 'Hi'},
            ],
            onActivity: () => activity++,
            abortTrigger: abort.future,
          )
          .toList();
      await _Game.until(() => activity > 0);

      abort.complete();

      await expectLater(
        done,
        throwsA(
          isA<InferenceException>().having(
            (e) => e.code,
            'code',
            ChatClient.abortedCode,
          ),
        ),
      );
      expect(server.aborted, [0]);
    });

    test("Anthropic's client too, while it thinks", () async {
      final server = _AbortableHttp([
        (headers, body) {
          headers.complete(http.StreamedResponse(body.stream, 200));
          body.add(
            utf8.encode(
              'event: content_block_delta\n'
              'data: ${jsonEncode({
                'type': 'content_block_delta',
                'delta': {'type': 'thinking_delta', 'thinking': 'Hmm'},
              })}\n\n',
            ),
          );
        },
      ]);
      final abort = Completer<void>();
      var activity = 0;
      final client = AnthropicClient(
        provider: InferenceProvider.anthropic,
        readKey: () async => 'sk-ant',
        httpClient: server,
      );
      final done = client
          .streamChat(
            messages: [
              {'role': 'user', 'content': 'Hi'},
            ],
            onActivity: () => activity++,
            abortTrigger: abort.future,
          )
          .toList();
      await _Game.until(() => activity > 0);

      abort.complete();

      await expectLater(
        done,
        throwsA(
          isA<InferenceException>().having(
            (e) => e.code,
            'code',
            ChatClient.abortedCode,
          ),
        ),
      );
      expect(server.aborted, [0]);
    });

    test('a request with no trigger is unchanged', () async {
      final server = _AbortableHttp([_answers('Hello')]);
      final client = InferenceClient(
        provider: InferenceProvider.openRouter,
        readKey: () async => 'sk-test',
        httpClient: server,
      );

      expect(
        await client
            .streamChat(
              messages: [
                {'role': 'user', 'content': 'Hi'},
              ],
            )
            .join(),
        'Hello',
      );
      expect((server.sent.single as http.Abortable).abortTrigger, isNull);
    });
  });

  group('Stop closes the request', () {
    test('during the check request', () async {
      final game = _Game(_AbortableHttp([_silent]), checks: true);
      await game.start();
      expect(game.controller.send('Pick the lock'), isTrue);
      await _Game.until(() => game.server.sent.isNotEmpty);

      // Returns once the stopped turn has ended: nothing keeps it running.
      await game.controller.cancel();

      expect(game.server.aborted, [0]);
      expect(game.server.sent, hasLength(1), reason: 'no narration request');
      expect(game.controller.status, TurnStatus.cancelled);
      expect(game.controller.errorMessage, startsWith('Turn cancelled.'));
      expect(game.savedTurns, isEmpty);
    });

    test('while the story reply is still reasoning', () async {
      final game = _Game(_AbortableHttp([_reasons]));
      await game.start();
      expect(game.controller.send('Look around'), isTrue);
      await _Game.until(() => game.server.sent.isNotEmpty);
      await pumpEventQueue();

      await game.controller.cancel();

      expect(game.server.aborted, [0]);
      expect(game.server.closed, [0], reason: 'the connection was closed');
      expect(game.controller.status, TurnStatus.cancelled);
      expect(game.controller.errorMessage, startsWith('Turn cancelled.'));
      expect(game.controller.errorMessage, isNot(contains('disconnected')));
      expect(game.savedTurns, isEmpty);
    });

    test('and leaving the play screen does too', () async {
      final game = _Game(_AbortableHttp([_reasons]));
      await game.start();
      expect(game.controller.send('Look around'), isTrue);
      await _Game.until(() => game.server.sent.isNotEmpty);

      game.controller.dispose();

      await _Game.until(() => game.server.aborted.isNotEmpty);
      expect(game.server.aborted, [0]);
    });
  });

  test(
    'Retry after Stop during the save waits for it: one consistent turn',
    () async {
      late final _SlowSaveStore store;
      // A second reply is never asked for: the retry replays the saved turn.
      final server = _AbortableHttp([
        _answers(jsonEncode({'narration': 'Rain falls.', 'proposals': []})),
        _answers(jsonEncode({'narration': 'Snow falls.', 'proposals': []})),
      ]);
      final game = _Game(
        server,
        storeOf: (database) => store = _SlowSaveStore(database),
      );
      await game.start();
      expect(game.controller.send('Look around'), isTrue);
      await store.saving.future;

      // Stop lands while the turn is saving, after its narration ended.
      final stopped = game.controller.cancel();
      expect(game.controller.status, TurnStatus.cancelled);
      expect(game.controller.canRetry, isTrue);
      final retried = game.controller.retry();

      expect(
        game.controller.canRetry,
        isFalse,
        reason: 'waiting for the stopped turn',
      );
      expect(game.controller.busy, isFalse);
      await pumpEventQueue();
      expect(server.sent, hasLength(1), reason: 'nothing sent while it saves');

      store.release.complete();
      await stopped;
      await retried;
      await _Game.until(() => game.controller.status == TurnStatus.completed);

      expect(server.sent, hasLength(1), reason: 'the retry replayed it');
      expect(store.saves, ['turn-1'], reason: 'saved once');
      final turns = game.savedTurns;
      expect(turns.keys, ['turn-1']);
      expect((turns['turn-1'] as Map)['narration'], 'Rain falls.');
      expect(
        [for (final m in game.controller.messages) m.text],
        ['Look around', 'Rain falls.'],
      );
      expect(game.controller.canRetry, isFalse);
    },
  );
}
