// The story summary of a long campaign (#475): requested after a direct
// turn is saved, apart from the turn, saved for the next prompt, retried
// after a failure with a growing wait (#500), counted in the session cost
// and logged.
import 'dart:async';
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart' show storySummaryLabel;
import 'package:azerpg_client/services/campaign_prompt_settings.dart'
    show previousDefaultModel;
import 'package:azerpg_client/services/conversation/conversation_cache.dart';
import 'package:azerpg_client/services/conversation/conversation_controller.dart';
import 'package:azerpg_client/services/diagnostic_logger.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/offline_turn_provider.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/app_storage.dart';
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';
import 'support/message_text.dart';

const _campaignId = 'c';
const _summary = 'Ari came ashore at the Ash Coast and met Edrin.';

/// Whether [body] is a story summary request.
bool _isSummary(Map<String, dynamic> body) =>
    (messageText((body['messages'] as List).first))
        .startsWith('You keep the story summary');

http.StreamedResponse _reply(
  String text, {
  int prompt = 100,
  int completion = 20,
  double cost = 0.001,
}) => sseResponse([
  openRouterDelta(text),
  openRouterUsage(
    promptTokens: prompt,
    completionTokens: completion,
    cost: cost,
  ),
  openRouterDone,
]);

/// A campaign whose turns play on [primary], with [backup] as its ready
/// backup (#448).
class _WithBackup implements TaskModels {
  _WithBackup(this.primary, this.backup);

  final InferenceClient primary;
  final InferenceClient backup;

  @override
  Future<TaskModel> forCampaign(String campaignId, ModelTask task) async =>
      TaskModel(client: primary, defaultModel: 'main/model');

  @override
  Future<TaskModel> forDefaults(ModelTask task) async =>
      TaskModel(client: primary, defaultModel: 'main/model');

  @override
  Future<TurnBackup> nsfwFallbackFor(String campaignId) async =>
      TurnBackup.none;

  @override
  Future<TurnBackup> backupFor(String campaignId) async => TurnBackup(
    BackupState.ready,
    providerId: 'backup',
    providerName: 'Backup',
    task: TaskModel(client: backup, defaultModel: 'backup/model'),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  useIsolatedAppStorage();

  late MemoryDatabase database;
  late LocalTurnStore store;
  late List<Map<String, dynamic>> requests;
  late List<DiagnosticRecord> records;

  /// How the next story summary request is answered.
  late Future<http.StreamedResponse> Function() summaryReply;

  setUp(() async {
    database = MemoryDatabase();
    store = LocalTurnStore(database, recapLabel: 'Recap');
    requests = [];
    records = [];
    summaryReply = () async => _reply(_summary, prompt: 900, completion: 120);
    await saveCampaignRows(database, _campaignId);
  });

  /// Saves [count] played turns, `t1` to `t<count>`.
  Future<void> seed(int count, {String campaignId = _campaignId}) async {
    for (var n = 1; n <= count; n++) {
      await store.saveTurn(
        campaignId: campaignId,
        existing: await store.listTurns(campaignId),
        id: 't$n',
        playerInput: 'Action $n',
        narration: 'Result $n.',
      );
    }
  }

  OpenRouterClient client({http.StreamedResponse Function()? turnReply}) =>
      OpenRouterClient(
        model: previousDefaultModel,
        keyStore: FakeKeyStore(key: 'sk-test'),
        httpClient: MockClient.streaming((request, body) async {
          final sent = jsonDecode(
            await utf8.decoder.bind(body).join(),
          ) as Map<String, dynamic>;
          requests.add(sent);
          if (_isSummary(sent)) return summaryReply();
          return turnReply?.call() ??
              _reply(jsonEncode({'narration': 'Rain.', 'proposals': []}));
        }),
      );

  DirectTurnProvider direct({bool storySummaries = true, TaskModels? models}) =>
      DirectTurnProvider(
        store: store,
        sx5: Sx5Loader(sourceUrl: ''),
        models: models ?? SingleClientModels(client()),
        storySummaries: storySummaries,
        logger: DiagnosticLogger(sink: records.add),
      );

  Future<void> play(
    DirectTurnProvider provider,
    String input, {
    String campaignId = _campaignId,
  }) async {
    await provider
        .stream(TurnTrace('r'), campaignId: campaignId, playerInput: input)
        .drain<void>();
  }

  List<Map<String, dynamic>> summaryRequests() => [
    for (final body in requests)
      if (_isSummary(body)) body,
  ];

  List<Map<String, dynamic>> summaryEvents() => [
    for (final record in records)
      if (record.fields['event'] == 'story_summary') record.fields,
  ];

  /// The turns a summary request sends.
  List<dynamic> sentTurns(Map<String, dynamic> body) {
    final text = messageText((body['messages'] as List).last);
    return jsonDecode(text.substring(text.indexOf('\n[') + 1)) as List;
  }

  /// The earlier turns of the last turn request: the user message from its
  /// first history heading on (#527).
  String history() {
    final turn = requests.lastWhere((body) => !_isSummary(body));
    final user = messageText((turn['messages'] as List).last);
    final at = [
      user.indexOf('\n\n[Story so far]\n'),
      user.indexOf('\n\n[Recent turns]\n'),
    ].where((index) => index >= 0).reduce((a, b) => a < b ? a : b);
    return user.substring(at + 2);
  }

  Future<StoredStorySummary?> stored() =>
      EngineStateStore(database).storySummary(_campaignId);

  test(
    'a due turn is followed by one summary request, saved for the next',
    () async {
      await seed(17);
      final provider = direct();

      await play(provider, 'Look around');
      await provider.summariesSettled();

      expect(_isSummary(requests.first), isFalse);
      expect(summaryRequests(), hasLength(1));
      final body = summaryRequests().single;
      expect(
        [for (final turn in sentTurns(body)) turn['turn']],
        [for (var n = 0; n <= 9; n++) n],
      );
      expect(body['temperature'], 0.3);
      expect(
        messageText((body['messages'] as List).first),
        contains('character is Ari'),
      );
      final saved = await stored();
      expect(saved?.summary, _summary);
      expect(saved?.throughSequence, 10);
      expect(saved?.throughTurnId, 't10');
      expect(
        summaryEvents().single,
        allOf(
          containsPair('outcome', 'saved'),
          containsPair('turns_summarized', 10),
          containsPair('through_sequence', 10),
          containsPair('operation', 'story_summary'),
        ),
      );
      expect(jsonEncode(summaryEvents()), isNot(contains('Ash Coast')));

      await play(provider, 'Walk on');
      await provider.summariesSettled();

      expect(summaryRequests(), hasLength(1), reason: 'not due again yet');
      expect(
        history(),
        startsWith(
          '[Story so far]\n${storySummaryLabel(8)}\n$_summary\n\n'
          '[Recent turns]\nPlayer: Action 11',
        ),
      );
    },
  );

  test('long turns are summarized before the prompt drops one', () async {
    for (var n = 1; n <= 4; n++) {
      await store.saveTurn(
        campaignId: _campaignId,
        existing: await store.listTurns(_campaignId),
        id: 't$n',
        playerInput: 'Action $n',
        narration: 'Result $n. ${'word ' * 380}',
      );
    }
    final provider = direct();
    await play(provider, 'Look around');
    await provider.summariesSettled();

    expect(sentTurns(summaryRequests().single), hasLength(5));
    expect((await stored())?.throughSequence, 5);

    await play(provider, 'Walk on');
    await provider.summariesSettled();
    expect(history(), contains('${storySummaryLabel(0)}\n$_summary'));
    expect(summaryRequests(), hasLength(1), reason: 'not due again yet');
  });

  test('no summary is asked before 18 turns', () async {
    await seed(16);
    final provider = direct();
    await play(provider, 'Look around');
    await provider.summariesSettled();

    expect(summaryRequests(), isEmpty);
    expect(summaryEvents(), isEmpty);
    expect(await stored(), isNull);
  });

  test('the turn ends while the summary is still running', () async {
    await seed(17);
    final held = Completer<http.StreamedResponse>();
    summaryReply = () => held.future;
    final provider = direct();
    final turnClient = TurnStreamClient.withProvider(
      provider,
      mode: ProviderMode.direct,
    );
    final conversation = ConversationController(
      campaignId: _campaignId,
      streamClient: turnClient,
      cache: ConversationCache(
        SecureStorageCacheStore(MemoryStorage()),
        _campaignId,
      ),
      silenceTimeout: const Duration(milliseconds: 100),
    );
    addTearDown(conversation.dispose);
    final other = ConversationController(
      campaignId: 'other',
      streamClient: turnClient,
      cache: ConversationCache(
        SecureStorageCacheStore(MemoryStorage()),
        'other',
      ),
    );
    addTearDown(other.dispose);
    await conversation.reload();

    conversation.send('Look around');
    for (var i = 0; i < 1000 && conversation.busy; i++) {
      await Future<void>.delayed(Duration.zero);
    }
    expect(conversation.status, TurnStatus.completed);
    expect(conversation.sessionCost.requests, 1);
    expect(summaryRequests(), hasLength(1), reason: 'sent, not answered');

    // Well past the silence timeout: the turn is over, so nothing times out.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(conversation.status, TurnStatus.completed);
    expect(await stored(), isNull);

    held.complete(_reply(_summary, prompt: 900, completion: 120, cost: 0.01));
    await provider.summariesSettled();
    await pumpEventQueue();

    expect(conversation.sessionCost.requests, 2);
    expect(conversation.sessionCost.promptTokens, 1000);
    expect(conversation.sessionCost.completionTokens, 140);
    expect(conversation.sessionCost.cost, closeTo(0.011, 1e-9));
    expect(other.sessionCost.requests, 0, reason: 'another campaign');
    expect((await stored())?.summary, _summary);
  });

  test(
    'a failed summary saves nothing and is asked again after a turn',
    () async {
      await seed(17);
      summaryReply = () async => http.StreamedResponse(
        Stream.value(utf8.encode('{"error":"down"}')),
        500,
      );
      final provider = direct();

      await play(provider, 'Look around');
      await provider.summariesSettled();

      expect(await stored(), isNull);
      expect(
        summaryEvents().single,
        allOf(
          containsPair('outcome', 'failed'),
          containsPair('http_status', 500),
          containsPair('failures', 1),
        ),
      );
      expect(summaryEvents().single['category'], isNotNull);
      expect(records.last.level, 'warning');

      summaryReply = () async => _reply(_summary);
      await play(provider, 'Walk on');
      await provider.summariesSettled();

      expect(summaryRequests(), hasLength(2));
      expect((await stored())?.throughSequence, 11);
      expect(summaryEvents().last['outcome'], 'saved');
    },
  );

  test(
    'failed summaries wait 1, 2, 4, then 8 turns; a saved one resets',
    () async {
      await seed(17);
      summaryReply = () async => http.StreamedResponse(
        Stream.value(utf8.encode('{"error":"down"}')),
        500,
      );
      var provider = direct();

      /// Plays turns until [last], and gives the turns after which a summary
      /// was asked for (the 1st played turn is turn 18).
      final asked = <int>[];
      var played = 17;
      Future<void> playTo(int last) async {
        while (played < last) {
          final before = summaryRequests().length;
          await play(provider, 'Action ${++played}');
          await provider.summariesSettled();
          if (summaryRequests().length > before) asked.add(played);
        }
      }

      await playTo(27);
      // A restart: a new provider reads the failures from the summary's row.
      provider = direct();
      await playTo(41);
      expect(asked, [18, 19, 21, 25, 33, 41]);
      expect(
        [for (final event in summaryEvents()) event['failures']],
        [1, 2, 3, 4, 5, 6],
      );
      expect(await stored(), isNull);

      summaryReply = () async => _reply(_summary);
      await playTo(49);
      expect(asked.last, 49);
      expect(
        summaryEvents().last,
        allOf(containsPair('outcome', 'saved'), containsPair('failures', 0)),
      );
      final through = (await stored())!.throughSequence;

      // Failing again starts from a wait of 1 turn.
      summaryReply = () async => _reply(jsonEncode({'narration': 'Rain.'}));
      asked.clear();
      while (asked.isEmpty && played < 80) {
        await playTo(played + 1);
      }
      await playTo(played + 1);
      expect(asked, [asked.first, asked.first + 1]);
      expect(
        [for (final event in summaryEvents().skip(7)) event['failures']],
        [1, 2],
      );
      expect(summaryEvents().last['outcome'], 'unreadable');
      expect((await stored())?.throughSequence, through, reason: 'kept');
    },
  );

  test('a reply in the turn format holds no summary', () async {
    await seed(17);
    summaryReply = () async =>
        _reply(jsonEncode({'narration': 'Rain.', 'proposals': []}));
    final provider = direct();

    await play(provider, 'Look around');
    await provider.summariesSettled();

    expect(await stored(), isNull);
    expect(summaryEvents().single['outcome'], 'unreadable');
  });

  group('reasoning (#499)', () {
    test(
      'a summary request asks OpenRouter for light reasoning, as turns',
      () async {
        await seed(17);
        final provider = direct();

        await play(provider, 'Look around');
        await provider.summariesSettled();

        expect(requests, hasLength(2));
        for (final body in requests) {
          expect(body['reasoning'], {'enabled': false});
        }
        expect((await stored())?.summary, _summary);
      },
    );

    test(
      "with the campaign's reasoning switch on, a summary asks for none",
      () async {
        await saveCampaignRows(
          database,
          _campaignId,
          campaign: {
            'prompt_settings': {
              'model_settings': {'reasoning': true},
            },
          },
        );
        await seed(17);
        final provider = direct();

        await play(provider, 'Look around');
        await provider.summariesSettled();

        expect(summaryRequests(), hasLength(1));
        for (final body in requests) {
          expect(body.containsKey('reasoning'), isFalse);
        }
      },
    );

    test('Qwen4 reasons on a turn but never on a summary (#1187)', () async {
      await saveCampaignRows(
        database,
        _campaignId,
        campaign: {
          'prompt_settings': {
            'model_settings': {
              'model': 'qwen/qwen4-35b-a3b',
              'reasoning': true,
            },
          },
        },
      );
      await seed(17);
      final provider = direct();

      await play(provider, 'Look around');
      await provider.summariesSettled();

      final summary = summaryRequests().single;
      final turn = requests.singleWhere((body) => body != summary);
      expect(turn['reasoning'], {'effort': 'low'});
      expect(turn['max_tokens'], 12288);
      expect(summary['reasoning'], {'enabled': false});
      expect(summary['max_tokens'], 4096);
      expect((await stored())?.summary, _summary);
    });

    test('a summary cut off at the output limit saves nothing', () async {
      await seed(17);
      // Part of a summary arrives, then the limit stops the reply.
      summaryReply = () async => sseResponse([
        openRouterDelta('Ari came ashore at the Ash', finishReason: 'length'),
        openRouterDone,
      ]);
      final provider = direct();

      await play(provider, 'Look around');
      await provider.summariesSettled();

      expect(await stored(), isNull);
      expect(
        summaryEvents().single,
        allOf(
          containsPair('outcome', 'failed'),
          containsPair('category', ChatClient.truncatedCode),
        ),
      );

      summaryReply = () async => _reply(_summary);
      await play(provider, 'Walk on');
      await provider.summariesSettled();

      expect(summaryRequests(), hasLength(2));
      expect((await stored())?.summary, _summary);
    });
  });

  test('one summary at a time for a campaign', () async {
    await seed(17);
    final held = Completer<http.StreamedResponse>();
    summaryReply = () => held.future;
    final provider = direct();

    await play(provider, 'Look around');
    await play(provider, 'Walk on');
    await pumpEventQueue();
    expect(summaryRequests(), hasLength(1));

    held.complete(_reply(_summary));
    await provider.summariesSettled();
    expect((await stored())?.throughSequence, 10);
  });

  test('a turn played on the backup starts no summary', () async {
    await seed(17);
    var limited = true;
    final primary = client(
      turnReply: () => limited
          ? http.StreamedResponse(
              Stream.value(utf8.encode('{"error":"rate limited"}')),
              429,
            )
          : _reply(jsonEncode({'narration': 'Rain.', 'proposals': []})),
    );
    final provider = direct(models: _WithBackup(primary, client()));

    await play(provider, 'Look around');
    await provider.summariesSettled();
    expect(summaryRequests(), isEmpty);
    expect(await store.listTurns(_campaignId), hasLength(18));

    limited = false;
    await play(provider, 'Walk on');
    await provider.summariesSettled();
    expect(summaryRequests(), hasLength(1));
    expect(summaryRequests().single['model'], 'main/model');
  });

  test('turns removed while the request runs leave nothing saved', () async {
    await seed(17);
    final held = Completer<http.StreamedResponse>();
    summaryReply = () => held.future;
    final provider = direct();

    await play(provider, 'Look around');
    await pumpEventQueue();
    await database.restoreCampaignTo(_campaignId, 5);
    held.complete(_reply(_summary));
    await provider.summariesSettled();

    expect(await stored(), isNull);
    expect(summaryEvents().single['outcome'], 'stale');
  });

  test('can be turned off', () async {
    await seed(17);
    final provider = direct(storySummaries: false);
    await play(provider, 'Look around');
    await provider.summariesSettled();
    expect(summaryRequests(), isEmpty);
  });

  test('offline turns never summarize', () async {
    final provider = OfflineTurnProvider(store: store, seed: 3);
    for (var n = 1; n <= 30; n++) {
      await provider
          .stream(
            TurnTrace('r$n'),
            campaignId: _campaignId,
            playerInput: 'Go $n',
          )
          .drain<void>();
    }
    expect(await store.listTurns(_campaignId), hasLength(30));
    expect(database.tables[EngineTables.storySummaries], isNull);
    expect(requests, isEmpty);
    expect(
      TurnStreamClient.withProvider(
        provider,
        mode: ProviderMode.offline,
      ).storySummaryUsage,
      emitsDone,
    );
  });
}
