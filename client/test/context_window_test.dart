// Keeping prompts within the model's context window, and saying when they
// cannot be (#531): a provider's context error gets its own code and
// message; a known context lowers the output limit, then the history, and
// fails before sending when even that is not enough; an unknown context
// changes nothing.
import 'dart:async';
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart' show ChatMessage;
import 'package:azerpg_client/services/anthropic_client.dart';
import 'package:azerpg_client/services/context_fit.dart';
import 'package:azerpg_client/services/diagnostic_logger.dart';
import 'package:azerpg_client/services/inference_client.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/campaign_prompt_settings.dart'
    show CampaignModelSettings;
import 'package:azerpg_client/services/openrouter_models.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart' show InMemorySecureKeyStore;
import 'support/memory_database.dart';
import 'support/model_router.dart';
import 'support/sse.dart';

const _campaignId = 'c';
const _model = 'test/model';
const _modelName = 'Test Model';

/// OpenAI's reply to a prompt too long for the model.
final _openAiOverflow = jsonEncode({
  'error': {
    'message':
        "This model's maximum context length is 8192 tokens. However, "
        'your messages resulted in 9000 tokens.',
    'type': 'invalid_request_error',
    'code': 'context_length_exceeded',
  },
});

/// Anthropic's reply to a prompt too long for the model.
final _anthropicOverflow = jsonEncode({
  'type': 'error',
  'error': {
    'type': 'invalid_request_error',
    'message': 'prompt is too long: 210000 tokens > 200000 maximum',
  },
});

final _story = jsonEncode({'narration': 'Rain falls.', 'proposals': []});

http.StreamedResponse _error(int status, String body) =>
    http.StreamedResponse(Stream.value(utf8.encode(body)), status);

/// The campaign's provider and model, with [context] tokens of context
/// when the device knows it (null: unknown).
class _Models implements TaskModels {
  _Models(this.client, {this.context});

  final InferenceClient client;
  final int? context;

  @override
  Future<TaskModel> forCampaign(String campaignId, ModelTask task) async =>
      TaskModel(
        client: client,
        defaultModel: _model,
        context: (model) async =>
            ModelContext(name: _modelName, contextLength: context),
      );

  @override
  Future<TaskModel> forDefaults(ModelTask task) =>
      forCampaign(_campaignId, task);

  @override
  Future<TurnBackup> nsfwFallbackFor(String campaignId) async =>
      TurnBackup.none;

  @override
  Future<TurnBackup> backupFor(String campaignId) async => TurnBackup.none;
}

/// One turn of a campaign whose player character's card is [description],
/// whose output limit is [outputTokens], after [history] earlier turns.
class _Turn {
  _Turn({
    String description = 'A courier.',
    int outputTokens = 4096,
    int history = 0,
    this.context,
    List<http.StreamedResponse Function()>? replies,
    this.checks = false,
  }) : replies =
           replies ??
           [
             () => sseResponse([openRouterDelta(_story), openRouterDone]),
           ] {
    _ready = _setUp(description, outputTokens, history);
  }

  final int? context;
  final bool checks;
  final List<http.StreamedResponse Function()> replies;
  final database = MemoryDatabase();
  final sent = <Map<String, dynamic>>[];
  final records = <DiagnosticRecord>[];
  final events = <TurnEvent>[];
  late final Future<void> _ready;
  Object? error;

  Future<void> _setUp(String description, int outputTokens, int history) async {
    await saveCampaignRows(
      database,
      _campaignId,
      campaign: {
        'prompt_settings': {
          'model_settings': {
            'model': _model,
            'max_output_tokens': outputTokens,
          },
        },
      },
    );
    await database.put('characters', 'user-$_campaignId', {
      'id': 'user-$_campaignId',
      'name': 'Ari',
      'role': 'user',
      'description': description,
    });
    for (var turn = 1; turn <= history; turn++) {
      await database.put('turns', 'old-$turn', {
        'id': 'old-$turn',
        'campaign_id': _campaignId,
        'sequence': turn,
        'player_input': 'Walk on',
        'narration': 'The road goes on. ' * 80,
      });
    }
  }

  Future<void> play() async {
    await _ready;
    var next = 0;
    final client = InferenceClient(
      provider: InferenceProvider.openRouter,
      readKey: () async => 'sk-test',
      httpClient: MockClient.streaming((request, body) async {
        sent.add(
          jsonDecode(await utf8.decoder.bind(body).join())
              as Map<String, dynamic>,
        );
        return replies[next++]();
      }),
    );
    final provider = DirectTurnProvider(
      store: LocalTurnStore(database, recapLabel: 'Recap'),
      sx5: Sx5Loader(sourceUrl: ''),
      models: _Models(client, context: context),
      narrativeChecks: checks,
      storySummaries: false,
    );
    try {
      await for (final event
          in TurnStreamClient.withProvider(
            provider,
            mode: ProviderMode.direct,
            logger: DiagnosticLogger(sink: records.add),
          ).streamTurnEvents(
            campaignId: _campaignId,
            playerInput: 'Look around',
            turnId: 'turn-1',
          )) {
        events.add(event);
      }
    } catch (caught) {
      error = caught;
    }
  }

  /// The story prompt the turn sent.
  List<ChatMessage> get prompt =>
      events.whereType<TurnPromptSent>().single.prompt.messages;

  TurnStreamException get failure => error! as TurnStreamException;

  Map<String, Object?> get turnEvent => records
      .map((record) => record.fields)
      .lastWhere((fields) => fields['event'] == 'turn_stream');

  bool get saved =>
      (database.tables['turns'] ?? const {}).containsKey('turn-1');
}

/// The estimated tokens of the story prompt [turn] builds, played with an
/// unknown context.
Future<int> _promptTokens(_Turn turn) async {
  await turn.play();
  return estimatePromptTokens(turn.prompt);
}

void main() {
  group('a context error from the provider', () {
    test('is recognised in OpenAI-compatible and Anthropic wording', () {
      for (final body in [
        _openAiOverflow,
        _anthropicOverflow,
        '{"error": {"message": "Input is too long for requested model."}}',
        '{"error": {"message": "Too many tokens: 9000 > 8192"}}',
      ]) {
        final error = InferenceException.forStatus(400, 'X', body: body);
        expect(error.code, InferenceException.contextExceeded, reason: body);
        expect(error.message, contains('too long for the model'));
        expect(error.httpStatus, 400);
        expect(error.isTransient, isFalse);
        expect(error.isLimit, isFalse);
      }
      expect(
        InferenceException.forStatus(413, 'X', body: _openAiOverflow).code,
        InferenceException.contextExceeded,
      );
    });

    test('other 400s keep their message', () {
      for (final body in [
        '',
        '{"error": {"message": "Unknown model: x/y"}}',
        '{"error": {"message": "temperature must be at most 2"}}',
      ]) {
        final error = InferenceException.forStatus(400, 'X', body: body);
        expect(error.code, 'provider_rejected', reason: body);
        expect(error.message, 'X request failed');
      }
      // Only a 400 or 413 is read for it.
      expect(
        InferenceException.forStatus(500, 'X', body: _openAiOverflow).code,
        'provider_unavailable',
      );
    });

    test('an OpenAI-compatible stream reads a 400 body for it', () async {
      Future<InferenceException> streamed(String body) async {
        final client = InferenceClient(
          provider: InferenceProvider.openRouter,
          readKey: () async => 'sk-test',
          httpClient: MockClient.streaming((_, __) async => _error(400, body)),
        );
        try {
          await client
              .streamChat(
                messages: [
                  {'role': 'user', 'content': 'Hi'},
                ],
              )
              .drain<void>();
        } on InferenceException catch (error) {
          return error;
        }
        fail('no error');
      }

      final overflow = await streamed(_openAiOverflow);
      expect(overflow.code, InferenceException.contextExceeded);
      expect(
        overflow.message,
        isNot(contains('maximum context length is')),
        reason: 'the body is never shown',
      );
      final other = await streamed('{"error": {"message": "Bad request"}}');
      expect(other.code, 'provider_rejected');
      expect(other.message, 'OpenRouter request failed');
    });

    test('Anthropic reads a 400 body for it', () async {
      Future<InferenceException> streamed(String body) async {
        final client = AnthropicClient(
          provider: InferenceProvider.anthropic,
          readKey: () async => 'sk-ant-test',
          httpClient: MockClient.streaming((_, __) async => _error(400, body)),
        );
        try {
          await client
              .streamChat(
                messages: [
                  {'role': 'user', 'content': 'Hi'},
                ],
              )
              .drain<void>();
        } on InferenceException catch (error) {
          return error;
        }
        fail('no error');
      }

      expect(
        (await streamed(_anthropicOverflow)).code,
        InferenceException.contextExceeded,
      );
      expect(
        (await streamed(
          '{"type":"error","error":{"type":"invalid_request_error",'
          '"message":"max_tokens: must be at least 1"}}',
        )).code,
        'provider_rejected',
      );
      expect(
        (await streamed(
          '{"error":{"message":"Your credit balance is too '
          'low"}}',
        )).code,
        'provider_payment_required',
        reason: 'out of credit is still told apart (#508)',
      );
    });

    test('fails the turn naming the model and its context', () async {
      final turn = _Turn(
        context: 128000,
        replies: [() => _error(400, _openAiOverflow)],
      );
      await turn.play();

      expect(turn.failure.code, InferenceException.contextExceeded);
      expect(
        turn.failure.message,
        "This campaign's prompt is too long for $_modelName (128,000 "
        'tokens of context). Choose a model with a larger context, or '
        'shorten the character cards.',
      );
      expect(turn.sent, hasLength(1), reason: 'not sent again');
      expect(turn.turnEvent['category'], InferenceException.contextExceeded);
      expect(turn.turnEvent['http_status'], 400);
      expect(turn.saved, isFalse);
    });

    test('with an unknown context, names the model', () async {
      final turn = _Turn(replies: [() => _error(400, _openAiOverflow)]);
      await turn.play();

      expect(turn.failure.code, InferenceException.contextExceeded);
      expect(
        turn.failure.message,
        startsWith("This campaign's prompt is too long for $_modelName. "),
      );
    });

    test('another 400 fails the turn as before', () async {
      final turn = _Turn(
        context: 128000,
        replies: [() => _error(400, '{"error":{"message":"Bad model"}}')],
      );
      await turn.play();

      expect(turn.failure.code, 'provider_rejected');
      expect(turn.failure.message, 'OpenRouter request failed');
    });
  });

  group('a known context', () {
    test('an 8k context, a 6k prompt and a 4k output limit: the output '
        'limit is lowered', () async {
      // A card that brings the prompt to about 6,000 tokens.
      final base = await _promptTokens(_Turn());
      final padding =
          ((6000 - base) / (1 + contextEstimateMargin)).floor() *
          4; // ASCII: four characters a token.
      final card = 'A courier. ${'x' * padding}';
      final turn = _Turn(description: card, context: 8192);
      await turn.play();

      final tokens = estimatePromptTokens(turn.prompt);
      expect(tokens, closeTo(6000, 60));
      final sent = turn.sent.single['max_tokens'] as int;
      expect(sent, 8192 - tokens);
      expect(sent, lessThan(4096));
      expect(sent, greaterThanOrEqualTo(minFittedOutputTokens));
      expect(turn.error, isNull);
      expect(turn.saved, isTrue);
      expect(turn.turnEvent['context_length'], 8192);
      expect(turn.turnEvent['prompt_tokens_estimate'], tokens);
      expect(turn.turnEvent['output_tokens_lowered'], sent);
      expect(turn.turnEvent.containsKey('history_budget_shrunk'), isFalse);
    });

    test('a prompt and output limit that fit are sent as built', () async {
      final turn = _Turn(context: 128000);
      await turn.play();

      expect(turn.sent.single['max_tokens'], 4096);
      expect(turn.turnEvent['context_length'], 128000);
      expect(turn.turnEvent.containsKey('output_tokens_lowered'), isFalse);
      expect(turn.turnEvent.containsKey('history_budget_shrunk'), isFalse);
    });

    test(
      'shrinks the history when the lowest output limit is not enough',
      () async {
        final full = await _promptTokens(_Turn(history: 8));
        // 1,000 tokens over with the lowest output limit.
        final context = full + minFittedOutputTokens - 1000;
        final turn = _Turn(history: 8, context: context);
        await turn.play();

        expect(turn.error, isNull);
        expect(turn.saved, isTrue);
        final tokens = estimatePromptTokens(turn.prompt);
        expect(tokens, lessThan(full - 1000));
        final sent = turn.sent.single['max_tokens'] as int;
        expect(sent, greaterThanOrEqualTo(minFittedOutputTokens));
        expect(tokens + sent, lessThanOrEqualTo(context));
        final budget = turn.turnEvent['history_budget_shrunk'] as int;
        expect(budget, greaterThan(0), reason: 'some history is kept');
        expect(budget, lessThan(3000));
        expect(turn.turnEvent['output_tokens_lowered'], sent);
        final user = turn.prompt.last.content;
        expect(user, contains('[Recent turns]'));
      },
    );

    test('drops the history when shrinking it is not enough', () async {
      final bare = await _promptTokens(_Turn());
      final turn = _Turn(
        history: 8,
        context: bare + minFittedOutputTokens + 100,
      );
      await turn.play();

      expect(turn.error, isNull);
      expect(turn.turnEvent['history_budget_shrunk'], 0);
      expect(turn.prompt.last.content, isNot(contains('[Recent turns]')));
      expect(turn.prompt.last.content, isNot(contains('[Story so far]')));
    });

    test('a prompt that cannot fit fails before sending', () async {
      final turn = _Turn(
        description: 'A courier. ${'x' * 40000}',
        history: 8,
        context: 8192,
      );
      await turn.play();

      expect(turn.sent, isEmpty, reason: 'nothing is paid for');
      expect(turn.failure.code, InferenceException.contextExceeded);
      expect(
        turn.failure.message,
        "This campaign's prompt is too long for $_modelName (8,192 tokens "
        'of context). Choose a model with a larger context, or shorten '
        'the character cards.',
      );
      expect(turn.events.whereType<TurnPromptSent>(), isEmpty);
      expect(turn.saved, isFalse);
      expect(turn.turnEvent['category'], InferenceException.contextExceeded);
      expect(turn.turnEvent['context_length'], 8192);
      expect(turn.turnEvent['history_budget_shrunk'], 0);
    });

    test('the check request that cannot fit fails before sending', () async {
      final turn = _Turn(context: 100, checks: true);
      await turn.play();

      expect(turn.sent, isEmpty);
      expect(turn.failure.code, InferenceException.contextExceeded);
      expect(
        turn.failure.message,
        contains('too long for $_modelName (100 tokens of context)'),
      );
    });

    test('the check request is sent as before when it fits', () async {
      final turn = _Turn(
        context: 128000,
        checks: true,
        replies: [
          () =>
              sseResponse([openRouterDelta('{"check": null}'), openRouterDone]),
          () => sseResponse([openRouterDelta(_story), openRouterDone]),
        ],
      );
      await turn.play();

      expect(turn.error, isNull);
      expect(turn.sent, hasLength(2));
      expect(turn.sent.last['max_tokens'], 4096);
    });
  });

  test('an unknown context changes nothing', () async {
    final turn = _Turn(description: 'A courier. ${'x' * 40000}', history: 8);
    await turn.play();

    expect(turn.error, isNull);
    expect(turn.sent.single['max_tokens'], 4096);
    expect(turn.prompt.last.content, contains('[Recent turns]'));
    for (final field in [
      'context_length',
      'prompt_tokens_estimate',
      'output_tokens_lowered',
      'history_budget_shrunk',
    ]) {
      expect(turn.turnEvent.containsKey(field), isFalse, reason: field);
    }
  });

  group('fitting', () {
    test('estimates other scripts and emoji at a token a character', () {
      expect(estimateRequestTokens('abcd' * 10), 10);
      expect(estimateRequestTokens('日本語のテキスト'), 8);
      expect(estimateRequestTokens('🐉🐉'), 2);
      expect(estimateRequestTokens(''), 1);
      expect(
        estimatePromptTokens([const ChatMessage('user', 'abcd')]),
        ((1 + 4) * (1 + contextEstimateMargin)).ceil(),
        reason: 'the margin and a message overhead are added',
      );
    });

    test('lowers the output limit, but not below the minimum', () {
      expect(
        fitOutputTokens(
          promptTokens: 6000,
          requested: 4096,
          contextLength: 16000,
        ),
        4096,
      );
      expect(
        fitOutputTokens(
          promptTokens: 6000,
          requested: 4096,
          contextLength: 8192,
        ),
        2192,
      );
      expect(
        fitOutputTokens(
          promptTokens: 7500,
          requested: 4096,
          contextLength: 8192,
        ),
        isNull,
        reason: '692 is below the minimum',
      );
      expect(
        fitOutputTokens(
          promptTokens: 7500,
          requested: 512,
          contextLength: 8192,
        ),
        512,
        reason: "a lower limit the player set is kept",
      );
    });

    test('notes cards that take more than half the context', () {
      expect(
        cardsContextNote(
          cardTokens: 5000,
          modelName: 'Small',
          contextLength: 8192,
        ),
        'The character cards take about 5,000 tokens, more than half of '
        "Small's 8,192-token context. Turns may lose their history, or "
        'fail. Choose a model with a larger context, or shorten the cards.',
      );
      expect(
        cardsContextNote(
          cardTokens: 4096,
          modelName: 'Small',
          contextLength: 8192,
        ),
        isNull,
      );
      expect(
        cardsContextNote(
          cardTokens: 50000,
          modelName: 'Small',
          contextLength: null,
        ),
        isNull,
      );
    });
  });

  group('the router', () {
    test("finds a model's context on the device", () async {
      final router = testRouter(InMemorySecureKeyStore());
      final known = await router.modelContextOf('groq', 'vision-1');
      expect(known.name, 'Vision One');
      expect(known.contextLength, 8000);
      expect(
        (await router.modelContextOf('groq', 'live-only')).contextLength,
        isNull,
      );
      expect(
        (await router.modelContextOf('openrouter', 'a/b')).contextLength,
        isNull,
        reason: 'no list kept',
      );
    });

    test(
      "reads an OpenRouter model's context from the kept list only",
      () async {
        final router = testRouter(
          InMemorySecureKeyStore(),
          openRouterModels: OpenRouterModelList(
            models: const [
              OpenRouterModel(
                id: 'small/model',
                name: 'Small Model',
                contextLength: 8192,
              ),
            ],
            fetchedAt: DateTime.utc(2026, 12, 12),
          ),
        );
        final known = await router.modelContextOf('openrouter', 'small/model');
        expect(known.name, 'Small Model');
        expect(known.contextLength, 8192);
        expect(
          (await router.turnsModelContext(
            const CampaignModelSettings(model: 'small/model'),
          ))?.contextLength,
          8192,
        );
        expect(
          (await router.modelContextOf(
            'openrouter',
            'other/model',
          )).contextLength,
          isNull,
        );
      },
    );
  });
}
