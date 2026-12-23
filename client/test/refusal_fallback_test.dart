// A turn the model refuses (#699): a refusal the provider flags, or one in
// plain prose while the campaign is in Explicit mode, is played again once
// on the campaign's fallback for refusals, with the refused text discarded;
// else the turn fails naming who declined, and nothing is saved. All time
// here is fake.
import 'dart:async';
import 'dart:convert';

import 'package:azerpg_client/services/diagnostic_logger.dart';
import 'package:azerpg_client/services/inference_client.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/settings/refusal_flag_store.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/campaign_rows.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';

const _campaignId = 'c';

const _fallbackProvider = InferenceProvider(
  id: 'spicy',
  name: 'Spicy',
  baseUrl: 'https://api.spicy.example/v1',
);

final _story = jsonEncode({'narration': 'Rain falls.', 'proposals': []});

/// A reply that is only the refusal, in plain prose.
const _refusalProse = "I'm sorry, but I can't continue with this scene.";

/// The same refusal, as the narration of a JSON reply, which is shown as it
/// arrives.
final _refusalJson = jsonEncode({
  'narration': _refusalProse,
  'proposals': <Object>[],
});

typedef _Reply = Future<http.StreamedResponse> Function();

/// A body that sends [text], then closes. Like a real connection,
/// cancelling it stops it at once; its async onCancel keeps the cancel in
/// the fake clock's zone (as in transient_retry_test).
Stream<List<int>> _body(String text) {
  late final StreamController<List<int>> body;
  body = StreamController(
    onListen: () => Timer.run(() {
      body.add(utf8.encode(text));
      unawaited(body.close());
    }),
    onCancel: () async {},
  );
  return body.stream;
}

_Reply _streams(List<String> events) =>
    () async => http.StreamedResponse(_body(sseBody(events)), 200);

_Reply _answers(String text) =>
    _streams([openRouterDelta(text), openRouterDone]);

/// A reply the provider flags as filtered, after some text.
_Reply _filtered(String text) => _streams([
  openRouterDelta(text),
  openRouterDelta('', finishReason: 'content_filter'),
]);

/// The campaign's provider, and its fallback for refusals when there is one.
class _Models implements TaskModels {
  _Models(this.main, this.fallback);

  final InferenceClient main;
  final InferenceClient? fallback;
  var fallbackAsked = 0;
  var backupAsked = 0;

  @override
  Future<TaskModel> forCampaign(String campaignId, ModelTask task) async =>
      TaskModel(client: main, defaultModel: main.model);

  @override
  Future<TaskModel> forDefaults(ModelTask task) =>
      forCampaign(_campaignId, task);

  @override
  Future<TurnBackup> backupFor(String campaignId) async {
    backupAsked++;
    return TurnBackup.none;
  }

  @override
  Future<TurnBackup> nsfwFallbackFor(String campaignId) async {
    fallbackAsked++;
    final client = fallback;
    if (client == null) return TurnBackup.none;
    return TurnBackup(
      BackupState.ready,
      providerId: client.provider.id,
      providerName: client.provider.name,
      task: TaskModel(client: client, defaultModel: 'spicy-model'),
    );
  }
}

class _Turn {
  _Turn(
    this.async, {
    required List<_Reply> replies,
    List<_Reply>? fallback,
    bool explicit = true,
    InferenceProvider provider = InferenceProvider.openRouter,
  }) {
    unawaited(
      saveCampaignRows(
        database,
        _campaignId,
        campaign: {
          if (explicit) 'content_limits': {'explicit_mode': true},
        },
      ),
    );
    async.flushMicrotasks();
    models = _Models(
      _client(provider, replies),
      fallback == null ? null : _client(_fallbackProvider, fallback),
    );
    this.provider = DirectTurnProvider(
      store: LocalTurnStore(database, recapLabel: 'Recap'),
      sx5: Sx5Loader(sourceUrl: ''),
      models: models,
      narrativeChecks: false,
      storySummaries: false,
      explicitModeAllowed: true,
      refusalFlags: flags,
    );
  }

  final FakeAsync async;
  final database = MemoryDatabase();
  final sent = <({String host, Map<String, dynamic> body})>[];
  final records = <DiagnosticRecord>[];
  late final _Models models;
  late final flags = RefusalFlagStore(database);
  late final DirectTurnProvider provider;
  final events = <TurnEvent>[];
  Object? error;

  InferenceClient _client(InferenceProvider provider, List<_Reply> replies) {
    var next = 0;
    return InferenceClient(
      provider: provider,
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

  void play() {
    TurnStreamClient.withProvider(
          provider,
          mode: ProviderMode.direct,
          logger: DiagnosticLogger(sink: records.add),
        )
        .streamTurnEvents(
          campaignId: _campaignId,
          playerInput: 'Look around',
          turnId: 't1',
        )
        .listen(events.add, onError: (Object caught) => error ??= caught);
    async.flushMicrotasks();
    async.elapse(const Duration(seconds: 60));
    async.flushMicrotasks();
  }

  String get story => [
    for (final event in events)
      if (event is TurnNarration) event.text,
  ].join();

  /// The story the player is left with: what was shown since the last
  /// restart.
  String get shown {
    var text = '';
    for (final event in events) {
      if (event is TurnRestart) text = '';
      if (event is TurnNarration) text += event.text;
    }
    return text;
  }

  List<String> get notices => [
    for (final event in events)
      if (event is TurnStateOutcome) event.summary,
  ];

  int get restarts => events.whereType<TurnRestart>().length;

  Map<String, Object?> get turnEvent => records
      .map((record) => record.fields)
      .lastWhere((fields) => fields['event'] == 'turn_stream');

  int get savedTurns => (database.tables['turns'] ?? const {}).length;

  TurnStreamException get failure => error! as TurnStreamException;
}

void main() {
  test('a refusal in prose is played again on the fallback', () {
    fakeAsync((async) {
      final turn = _Turn(
        async,
        replies: [_answers(_refusalProse)],
        fallback: [_answers(_story)],
      )..play();

      expect(turn.error, isNull);
      expect(turn.sent.map((request) => request.host).toList(), [
        'openrouter.ai',
        'api.spicy.example',
      ]);
      expect(turn.shown, 'Rain falls.');
      expect(turn.notices.single, contains('declined this turn'));
      expect(turn.notices.single, contains('Spicy'));
      expect(turn.savedTurns, 1);
      expect(turn.models.backupAsked, 0, reason: 'a refusal is not a limit');
      expect(turn.turnEvent['backup_reason'], 'refused');
      expect(turn.turnEvent['refused_provider'], 'openrouter');
      expect(turn.turnEvent['backup'], 'used');
    });
  });

  test('text already shown is discarded before the replay', () {
    fakeAsync((async) {
      final turn = _Turn(
        async,
        replies: [_answers(_refusalJson)],
        fallback: [_answers(_story)],
      )..play();

      expect(turn.error, isNull);
      // In Explicit mode a sentence is shown once it has passed the age check
      // (#1049), so this one, the whole reply, never reached the screen.
      expect(turn.story, isNot(contains("I'm sorry")));
      expect(turn.restarts, 1);
      expect(turn.shown, 'Rain falls.');
      expect(turn.savedTurns, 1);
    });
  });

  test('a refusal the provider flags is played again too', () {
    fakeAsync((async) {
      final turn = _Turn(
        async,
        provider: InferenceProvider.openAi,
        // Even outside Explicit mode: the player named a fallback.
        explicit: false,
        replies: [_filtered('{"narration": "Edrin looks up')],
        fallback: [_answers(_story)],
      )..play();

      expect(turn.error, isNull);
      expect(turn.restarts, 1);
      expect(turn.shown, 'Rain falls.');
      expect(turn.turnEvent['refused_provider'], 'openai');
    });
  });

  test('the fallback declining too fails the turn and saves nothing', () {
    fakeAsync((async) {
      final turn = _Turn(
        async,
        replies: [_answers(_refusalProse)],
        fallback: [_answers(_refusalProse)],
      )..play();

      expect(turn.failure.message, contains('Spicy declined this turn too'));
      expect(turn.sent, hasLength(2));
      expect(turn.savedTurns, 0);
    });
  });

  test('with no fallback the refusal fails the turn and is not saved', () {
    fakeAsync((async) {
      final turn = _Turn(async, replies: [_answers(_refusalProse)])..play();

      expect(turn.failure.message, contains('declined this turn'));
      expect(turn.failure.message, contains('fallback for refusals'));
      expect(turn.sent, hasLength(1));
      expect(turn.savedTurns, 0);
    });
  });

  test('outside Explicit mode a refusal in prose is the story, as before', () {
    fakeAsync((async) {
      final turn = _Turn(
        async,
        explicit: false,
        replies: [_answers(_refusalProse)],
        fallback: [_answers(_story)],
      )..play();

      expect(turn.error, isNull);
      // The follow-up for a reply with no JSON object (#694) is the only
      // other request, and it goes to the same provider.
      expect(turn.sent.map((request) => request.host).toSet(), {
        'openrouter.ai',
      });
      expect(turn.restarts, 0);
      expect(turn.models.fallbackAsked, 0);
    });
  });

  test('a character who says I can\'t is not a refusal', () {
    fakeAsync((async) {
      final reply = jsonEncode({
        'narration': '"I can\'t let you through," Edrin says.',
        'proposals': <Object>[],
      });
      final turn = _Turn(
        async,
        replies: [_answers(reply)],
        fallback: [_answers(_story)],
      )..play();

      expect(turn.error, isNull);
      expect(turn.sent, hasLength(1));
      expect(turn.restarts, 0);
      expect(turn.shown, contains('let you through'));
      expect(turn.models.fallbackAsked, 0);
    });
  });

  group('flagging a model that refused (#700)', () {
    test('a refusal in Explicit mode flags the provider and model', () {
      fakeAsync((async) {
        final turn = _Turn(
          async,
          replies: [_answers(_refusalProse)],
          fallback: [_answers(_story)],
        )..play();

        expect(turn.error, isNull);
        final flagged = turn.flags.flagged;
        expect(flagged.single.provider, 'openrouter');
        expect(turn.database.settings[RefusalFlagStore.key], {
          'openrouter': [flagged.single.model],
        });
      });
    });

    test('a fallback that declines too is flagged as well', () {
      fakeAsync((async) {
        final turn = _Turn(
          async,
          replies: [_answers(_refusalProse)],
          fallback: [_answers(_refusalProse)],
        )..play();

        expect(turn.failure.message, contains('declined this turn too'));
        expect(turn.flags.flagged.map((flag) => flag.provider).toSet(), {
          'openrouter',
          'spicy',
        });
      });
    });

    test('a failed turn with no fallback is still flagged, and warned', () {
      fakeAsync((async) {
        final turn = _Turn(async, replies: [_answers(_refusalProse)])..play();

        expect(turn.failure.message, contains('declined this turn'));
        expect(turn.flags.flagged, hasLength(1));
      });
    });

    test('a refusal outside Explicit mode flags nothing', () {
      fakeAsync((async) {
        final turn = _Turn(
          async,
          explicit: false,
          provider: InferenceProvider.openAi,
          replies: [_filtered('{"narration": "Edrin looks up')],
          fallback: [_answers(_story)],
        )..play();

        expect(turn.error, isNull);
        expect(turn.flags.flagged, isEmpty);
        expect(turn.database.settings, isNot(contains(RefusalFlagStore.key)));
      });
    });

    test('a turn that is not refused flags nothing', () {
      fakeAsync((async) {
        final turn = _Turn(async, replies: [_answers(_story)])..play();

        expect(turn.error, isNull);
        expect(turn.flags.flagged, isEmpty);
      });
    });
  });
}
