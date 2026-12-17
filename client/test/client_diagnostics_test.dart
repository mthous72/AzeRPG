// Client turn diagnostics: correlated, categorised and free of content (#94).
import 'dart:async';
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart' show ChatMessage, TurnPrompt;
import 'package:azerpg_client/services/diagnostic_logger.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/app_storage.dart';
import 'support/turn_stream.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';

const _key = 'sk-or-v1-0123456789abcdef0123456789abcdef';
const _input = 'INPUT-MARKER-oar';
const _narration = 'REPLY-MARKER-harbour';
const _campaignId = 'campaign-marker-7';

class _Records {
  final records = <DiagnosticRecord>[];

  DiagnosticLogger get logger => DiagnosticLogger(sink: records.add);

  List<Map<String, Object?>> events(String name) => [
    for (final record in records)
      if (record.fields['event'] == name) record.fields,
  ];

  Map<String, Object?> get turn => events('turn_stream').single;

  String get output => records.map((record) => record.toJson()).join('\n');

  void expectNoContent() {
    for (final secret in [_key, '0123456789abcdef', _input, _narration]) {
      expect(output, isNot(contains(secret)));
    }
    expect(output, isNot(contains(_campaignId)));
  }
}

/// Plays each turn with the next of [turns].
class _Scripted implements TurnProvider {
  _Scripted(this.turns);

  final List<Stream<TurnEvent> Function(TurnTrace trace)> turns;
  var _next = 0;

  @override
  Stream<TurnEvent> stream(
    TurnTrace trace, {
    required String campaignId,
    required String playerInput,
    String? turnId,
    bool opening = false,
    Future<void>? abortTrigger,
  }) => turns[_next++](trace);

  @override
  Future<List<TurnRecord>> loadTurns(String campaignId) async => const [];

  @override
  Future<CurrentScene?> loadScene(String campaignId) async => null;

  @override
  Future<String?> loadPlace(String campaignId) async => null;

  @override
  Future<List<String>> loadStatus(String campaignId) async => const [];

  @override
  Future<bool> canUndoLastTurn(String campaignId) async => false;

  @override
  Future<TurnRecord?> undoLastTurn(String campaignId) async => null;

  @override
  Future<String> loadRecap(String campaignId) async => '';
}

Stream<String> _turn(TurnStreamClient client, {String? turnId}) => client
    .streamTurn(campaignId: _campaignId, playerInput: _input, turnId: turnId);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  useIsolatedAppStorage();

  group('turn logging', () {
    test('a completed turn logs its mode, outcome and chunks', () async {
      final logs = _Records();
      final client = TurnStreamClient.withProvider(
        _Scripted([
          (_) => Stream.fromIterable(const [
            TurnEvent.narration(_narration),
            TurnEvent.narration('More.'),
          ]),
        ]),
        mode: ProviderMode.direct,
        logger: logs.logger,
      );

      await _turn(client).drain<void>();

      final event = logs.turn;
      expect(event['provider_mode'], 'direct');
      expect(event['outcome'], 'ok');
      expect(event['chunks'], 2);
      expect(event['attempt'], 1);
      expect(event['retry'], false);
      logs.expectNoContent();
    });

    test('a turn logs whether it moved, as counts only (#347)', () async {
      final logs = _Records();
      final client = TurnStreamClient.withProvider(
        _Scripted([
          (trace) {
            trace.moved = true;
            trace.moveProposalsRejected = 2;
            return Stream.value(const TurnEvent.narration(_narration));
          },
        ]),
        mode: ProviderMode.direct,
        logger: logs.logger,
      );

      await _turn(client).drain<void>();

      final event = logs.turn;
      expect(event['moved'], true);
      expect(event['move_proposals_rejected'], 2);
      logs.expectNoContent();
    });

    test('a turn that does not move logs false and 0', () async {
      final logs = _Records();
      final client = TurnStreamClient.withProvider(
        _Scripted([(_) => Stream.value(const TurnEvent.narration(_narration))]),
        mode: ProviderMode.direct,
        logger: logs.logger,
      );

      await _turn(client).drain<void>();

      expect(logs.turn['moved'], false);
      expect(logs.turn['move_proposals_rejected'], 0);
    });

    test('a turn logs what its reply held, as fixed words (#407)', () async {
      final logs = _Records();
      const fields = {
        'reply_format': 'structured_after_text',
        'reply_repairs': 'proposal_type_normalized,text_before_removed',
        'reply_problem': 'cut_off',
        'proposals_read': 3,
        'location_proposals_read': 1,
        'move_proposals_read': 1,
        'unknown_proposal_types': 'lore_note',
        'location_rejection_reasons': 'it names no place',
        'location_drop_reasons': 'kind is not one the engine knows',
        'location_repairs': 'value_case_fixed',
        'move_rejection_reasons': 'no known place has that name',
        'move_repairs': 'move_name_key_fixed',
      };
      final client = TurnStreamClient.withProvider(
        _Scripted([
          (trace) {
            trace
              ..replyFormat = fields['reply_format'] as String
              ..replyRepairs = fields['reply_repairs'] as String
              ..replyProblem = fields['reply_problem'] as String
              ..proposalsRead = fields['proposals_read'] as int
              ..locationProposalsRead = fields['location_proposals_read'] as int
              ..moveProposalsRead = fields['move_proposals_read'] as int
              ..unknownProposalTypes =
                  fields['unknown_proposal_types'] as String
              ..locationRejectionReasons =
                  fields['location_rejection_reasons'] as String
              ..locationDropReasons = fields['location_drop_reasons'] as String
              ..locationRepairs = fields['location_repairs'] as String
              ..moveRejectionReasons =
                  fields['move_rejection_reasons'] as String
              ..moveRepairs = fields['move_repairs'] as String;
            return Stream.value(const TurnEvent.narration(_narration));
          },
        ]),
        mode: ProviderMode.direct,
        logger: logs.logger,
      );

      await _turn(client).drain<void>();

      final event = logs.turn;
      for (final MapEntry(:key, :value) in fields.entries) {
        expect(event[key], value, reason: key);
      }
      logs.expectNoContent();
    });

    test('a turn with no reply read logs no format and 0 proposals', () async {
      final logs = _Records();
      final client = TurnStreamClient.withProvider(
        _Scripted([(_) => Stream.value(const TurnEvent.narration(_narration))]),
        mode: ProviderMode.direct,
        logger: logs.logger,
      );

      await _turn(client).drain<void>();

      expect(logs.turn.containsKey('reply_format'), isTrue);
      expect(logs.turn['reply_format'], isNull);
      expect(logs.turn['proposals_read'], 0);
      expect(logs.turn['unknown_proposal_types'], isNull);
    });

    test(
      "a turn's prompt is never logged (#471), even when it fails",
      () async {
        const sentinel = 'PROMPT-MARKER-drowned-chapel';
        const prompt = TurnPrompt([
          ChatMessage('system', '[engine]\nHidden places: $sentinel'),
          ChatMessage('user', 'Player action: $_input'),
        ]);
        final logs = _Records();
        final client = TurnStreamClient.withProvider(
          _Scripted([
            (_) => Stream.fromIterable(const [
              TurnPromptSent(prompt),
              TurnEvent.narration(_narration),
            ]),
            (_) async* {
              yield const TurnPromptSent(prompt);
              throw const TurnStreamException(
                'Busy.',
                code: 'openrouter_unavailable',
              );
            },
          ]),
          mode: ProviderMode.direct,
          logger: logs.logger,
        );

        await _turn(client).drain<void>();
        await expectLater(
          _turn(client).drain<void>(),
          throwsA(isA<TurnStreamException>()),
        );

        final turns = logs.events('turn_stream');
        expect(turns, hasLength(2));
        expect(turns.first['chunks'], 2, reason: 'counted like any event');
        expect(turns.last['outcome'], 'error');
        expect(logs.output, isNot(contains(sentinel)));
        expect('${const TurnPromptSent(prompt)}', isNot(contains(sentinel)));
        logs.expectNoContent();
      },
    );

    test('a retry of the same turn is counted', () async {
      final logs = _Records();
      final client = TurnStreamClient.withProvider(
        _Scripted([
          (_) => Stream.error(
            const TurnStreamException(
              'Busy.',
              code: 'openrouter_unavailable',
              httpStatus: 503,
            ),
          ),
          (_) => Stream.value(const TurnEvent.narration('Done.')),
        ]),
        mode: ProviderMode.direct,
        logger: logs.logger,
      );

      await expectLater(
        _turn(client, turnId: 't-1').drain<void>(),
        throwsA(isA<TurnStreamException>()),
      );
      await _turn(client, turnId: 't-1').drain<void>();

      final events = logs.events('turn_stream');
      expect([for (final e in events) e['attempt']], [1, 2]);
      expect([for (final e in events) e['retry']], [false, true]);
      expect([for (final e in events) e['outcome']], ['error', 'ok']);
      expect(events.first['category'], 'openrouter_unavailable');
      expect(events.first['http_status'], 503);
    });

    test('cancelling a turn is logged as cancelled', () async {
      final logs = _Records();
      final body = StreamController<TurnEvent>();
      final client = TurnStreamClient.withProvider(
        _Scripted([(_) => body.stream]),
        mode: ProviderMode.direct,
        logger: logs.logger,
      );
      final firstChunk = Completer<void>();
      final subscription = _turn(client).listen((_) {
        if (!firstChunk.isCompleted) firstChunk.complete();
      });
      body.add(const TurnEvent.narration('Partial'));
      await firstChunk.future;

      await subscription.cancel();

      expect(logs.turn['outcome'], 'cancelled');
      expect(logs.turn['category'], isNull);
      expect(logs.turn['chunks'], 1);
      await body.close();
    });
  });

  group('direct mode', () {
    // Kept in memory (#617): the test is about what a failed turn logs, not
    // about storage. On the real database every seed and turn went through
    // sqflite's file I/O; on a loaded machine the test ran past its 30 s
    // timeout, tearDown closed the database, and the test body, still
    // running, then failed with database_closed.
    late MemoryDatabase database;

    setUp(() => database = MemoryDatabase());

    Future<String> campaign() => seedLocalCampaign(database);

    TurnStreamClient direct(_Records logs, int status) => TurnStreamClient(
      mode: ProviderMode.direct,
      localDatabase: database,
      logger: logs.logger,
      openRouterClient: OpenRouterClient(
        keyStore: InMemorySecureKeyStore.withOpenRouterKey(_key),
        httpClient: MockClient.streaming(
          (_, _) async => http.StreamedResponse(
            Stream.value(utf8.encode('{"error": "$_key"}')),
            status,
          ),
        ),
      ),
    );

    test('OpenRouter failures keep their category and status', () async {
      for (final (status, category, message) in [
        (401, 'provider_auth', 'rejected the key'),
        (402, 'provider_payment_required', 'out of credit'),
        (429, 'provider_rate_limited', 'free limit was reached'),
        (502, 'provider_unavailable', 'unavailable'),
        (400, 'provider_rejected', 'request failed'),
      ]) {
        final logs = _Records();
        final client = direct(logs, status);
        final id = await campaign();

        final error = await client
            .streamTurn(
              campaignId: id,
              playerInput: _input,
              turnId: 't-$status',
            )
            .drain<void>()
            .then<Object?>((_) => null, onError: (Object e) => e);

        expect(error, isA<TurnStreamException>());
        final failure = error! as TurnStreamException;
        expect(failure.message, contains(message));
        expect(failure.message, isNot(contains(_key)));
        expect(failure.requestId, logs.turn['request_id']);
        expect(logs.turn['provider_mode'], 'direct');
        expect(logs.turn['category'], category);
        expect(logs.turn['http_status'], status);
        logs.expectNoContent();
      }
    });
  });

  group('redaction', () {
    test('removes credentials and key-like values', () {
      for (final (text, secret) in [
        ('Authorization: Bearer abc.def-123', 'abc.def-123'),
        ('authorization=Basic dXNlcjpwYXNz', 'dXNlcjpwYXNz'),
        ('{"X-OpenRouter-Key": "player-key-value"}', 'player-key-value'),
        ('{"api_key": "abc123"}', 'abc123'),
        ('password=hunter2 next', 'hunter2'),
        ('the key $_key leaked', '0123456789abcdef'),
        ('token ${'Ab9' * 12} here', 'Ab9' * 12),
      ]) {
        final safe = DiagnosticLogger.redact(text);
        expect(safe, isNot(contains(secret)), reason: text);
        expect(safe, contains('[REDACTED]'), reason: text);
      }
    });

    test('keeps identifiers readable', () {
      const text =
          'turn 3f2b8c1e-9d4a-4f6b-8a2e-7c1d5e9f0a3b stream_idle_timeout';
      expect(DiagnosticLogger.redact(text), text);
    });

    // Made-up keys in each provider's shape (#558). None of these is real.
    const fakeKeys = {
      'groq': 'gsk_FakeKeyForTests7xQ2mN8pL4vR9tW3yZ6aB1cD5eF0gH',
      'hugging face': 'hf_FakeKeyForTests7xQ2mN8pL4vR9tW3y',
      'google': 'AIzaFake-Key_ForTests7xQ2mN8pL4vR9tW3',
      'cerebras': 'csk-fakekeyfortests7xq2mn8pl4vr9tw3yz6ab1cd5ef0',
      'xai': 'xai-FakeKeyForTests7xQ2mN8pL4vR9tW3yZ6aB1cD5eF0gH',
      'github': 'ghp_FakeKeyForTests7xQ2mN8pL4vR9tW3yZ6a',
      'github fine-grained': 'github_pat_11FAKEKEY0_ForTests7xQ2mN8pL4vR9tW3y',
      'openai': 'sk-proj-FakeKeyForTests7xQ2mN8pL4vR9tW3',
      'cloudflare': 'Fake-Token_ForTests7xQ2mN8pL4vR9tW3yZ6aB',
      'elevenlabs': 'sk_fakekeyfortests7a1b2c3d4e5f6',
    };

    test('hides the voice provider key headers (#770)', () {
      for (final text in [
        'x-goog-api-key: AIzaFake-Key_ForTests7xQ2mN8pL4vR9tW3',
        'xi-api-key: sk_fakekeyfortests7a1b2c3d4e5f6',
        '{"xi-api-key": "sk_fakekeyfortests7a1b2c3d4e5f6"}',
        'failed with sk_fakekeyfortests7a1b2c3d4e5f6.',
      ]) {
        final safe = DiagnosticLogger.redact(text);
        expect(safe, isNot(contains('fakekeyfortests')), reason: text);
        expect(safe, isNot(contains('ForTests7')), reason: text);
        expect(safe, contains('[REDACTED]'), reason: text);
      }
    });

    test('hides a key in every provider shape, alone and named', () {
      for (final MapEntry(key: provider, value: secret) in fakeKeys.entries) {
        for (final text in [
          'failed for $secret',
          'failed for $secret.',
          '($secret)',
          'key=$secret',
          'https://example.test/v1?key=$secret&x=1',
          '{"key": "$secret"}',
          "{'token': '$secret'}",
          'token = $secret',
        ]) {
          final safe = DiagnosticLogger.redact(text);
          expect(safe, isNot(contains(secret)), reason: '$provider: $text');
          expect(safe, contains('[REDACTED]'), reason: '$provider: $text');
        }
      }
      expect(
        DiagnosticLogger.redact('failed for ${fakeKeys['groq']}'),
        'failed for [REDACTED]',
      );
      expect(
        DiagnosticLogger.redact('key=${fakeKeys['groq']}'),
        'key=[REDACTED]',
      );
    });

    test('a short secret after a bare key or token is hidden', () {
      for (final (text, secret) in [
        ('key=abc12345', 'abc12345'),
        ('GET /v1?KEY = short5ecret&page=2', 'short5ecret'),
        ('{"token": "tok1234x"}', 'tok1234x'),
      ]) {
        final safe = DiagnosticLogger.redact(text);
        expect(safe, isNot(contains(secret)), reason: text);
        expect(safe, contains('[REDACTED]'), reason: text);
      }
    });

    test('leaves IDs, settings and ordinary text unchanged', () {
      for (final text in [
        'turn 3f2b8c1e-9d4a-4f6b-8a2e-7c1d5e9f0a3b',
        'turn-3f2b8c1e-9d4a-4f6b-8a2e-7c1d5e9f0a3b failed',
        '3F2B8C1E-9D4A-4F6B-8A2E-7C1D5E9F0A3B',
        'Request lx3k9z2abcd-1a2b3c4 failed',
        'max_tokens=1000',
        '{"max_tokens": 1000, "keys": 3, "token_count": 12}',
        'stream_idle_timeout provider_request_failed_after_retries',
        'very_long_snake_case_name_without_any_digits_at_all',
        'The key: an old brass one, worn smooth by 1000 hands.',
        'Mara counts 32 coins and 4 keys; the token-maker waits.',
        'The well-worn, twenty-three-year-old, rain-soaked map of 1842.',
        '#0 DirectTurnProvider._run (direct_turn_provider.dart:443:7)',
        '{"key": "time-stop", "token": "fire-bolt", "key": "arrows-20"}',
        "key=wall-of-fire if (key == 'name')",
        'default_campaign_prompt_settings_v2',
        'decisions/ADR-010-standalone-distributions.md',
        'plans/2026-12-12-issue-508-major-providers-plan.md',
        'model deepseek-r1-distill-qwen-32b-preview-v2',
      ]) {
        expect(DiagnosticLogger.redact(text), text);
      }
    });

    test('messages and string fields are redacted and bounded', () {
      final logs = _Records();
      logs.logger.error('failed with Bearer $_key', requestId: 'r-1');
      logs.logger.event('sample', {'note': 'x' * 1000, 'count': 3});

      expect(logs.output, isNot(contains(_key)));
      expect(logs.records.first.fields['request_id'], 'r-1');
      final note = logs.records.last.fields['note']! as String;
      expect(note.length, lessThan(400));
      expect(logs.records.last.fields['count'], 3);
    });
  });
}
