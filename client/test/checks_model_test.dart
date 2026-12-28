// A campaign's own model for rules checks: it is asked what to roll, the
// story's model writes the story, and when it cannot be used the story's
// model decides, so the turn is never lost.
import 'dart:convert';

import 'package:azerpg_client/services/diagnostic_logger.dart';
import 'package:azerpg_client/services/inference_client.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/campaign_rows.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';

const _campaignId = 'c';
const _storyHost = 'openrouter.ai';
const _checksHost = 'api.referee.example';

const _referee = InferenceProvider(
  id: 'referee',
  name: 'Referee',
  baseUrl: 'https://$_checksHost/v1',
);

final _story = jsonEncode({'narration': 'Rain falls.', 'proposals': []});
final _check = jsonEncode({
  'check': {
    'kind': 'ability',
    'ability': 'strength',
    'skill': null,
    'difficulty': 'moderate',
    'reason': 'The bar is rusted fast.',
  },
});

class _Models implements TaskModels {
  _Models(this.story, this.checks, {this.unusable});

  final InferenceClient story;

  /// The campaign's own client for checks, or null when it names none.
  final InferenceClient? checks;
  final InferenceException? unusable;

  @override
  Future<TaskModel> forCampaign(String campaignId, ModelTask task) async {
    if (task == ModelTask.checks) {
      if (unusable case final error?) throw error;
      if (checks case final client?) {
        return TaskModel(
          client: client,
          defaultModel: 'other',
          model: 'referee-1',
        );
      }
    }
    return TaskModel(client: story, defaultModel: 'teller-1');
  }

  @override
  Future<TaskModel> forDefaults(ModelTask task) =>
      forCampaign(_campaignId, task);

  @override
  Future<TurnBackup> backupFor(String campaignId) async => TurnBackup.none;

  @override
  Future<TurnBackup> nsfwFallbackFor(String campaignId) async =>
      TurnBackup.none;
}

class _Played {
  final asked = <String>[];
  final events = <TurnEvent>[];
  Map<String, Object?> logged = const {};
  Object? error;

  String get story => [
    for (final event in events)
      if (event is TurnNarration) event.text,
  ].join();
  List<String> get lines => [
    for (final event in events)
      if (event is TurnStateOutcome) event.summary,
  ];
  List<String> get paidFor => [
    for (final event in events)
      if (event is TurnUsage) event.model,
  ];
}

/// Plays one turn. [own] answers the campaign's checks model, null for none;
/// [key] is its key.
Future<_Played> _play({
  http.StreamedResponse Function()? own,
  InferenceException? unusable,
  String? key = 'sk-referee',
}) async {
  final played = _Played();
  final database = MemoryDatabase();
  await saveCampaignRows(database, _campaignId, campaign: {});
  InferenceClient client(
    InferenceProvider provider,
    String? key,
    http.StreamedResponse Function(Map<String, dynamic> body) answer,
  ) => InferenceClient(
    provider: provider,
    readKey: () async => key,
    httpClient: MockClient.streaming((request, bytes) async {
      final body = jsonDecode(
        await utf8.decoder.bind(bytes).join(),
      ) as Map<String, dynamic>;
      played.asked.add('${request.url.host} ${body['model']}');
      return answer(body);
    }),
  );
  final story = client(InferenceProvider.openRouter, 'sk-story', (body) {
    final isCheck = jsonEncode(body['messages'])
        .contains('You are the rules referee');
    return _says(isCheck ? _check : _story);
  });
  final records = <DiagnosticRecord>[];
  await TurnStreamClient.withProvider(
        DirectTurnProvider(
          store: LocalTurnStore(database, recapLabel: 'Recap'),
          sx5: Sx5Loader(sourceUrl: ''),
          models: _Models(
            story,
            own == null ? null : client(_referee, key, (_) => own()),
            unusable: unusable,
          ),
          narrativeChecks: true,
          storySummaries: false,
        ),
        mode: ProviderMode.direct,
        logger: DiagnosticLogger(sink: records.add),
      )
      .streamTurnEvents(
        campaignId: _campaignId,
        playerInput: 'I lift the rusted bar.',
        turnId: 't1',
      )
      .forEach(played.events.add)
      .catchError((Object error) {
        played.error = error;
      });
  played.logged = records
      .map((record) => record.fields)
      .lastWhere((fields) => fields['event'] == 'turn_stream');
  return played;
}

http.StreamedResponse _says(String text) => sseResponse([
  openRouterDelta(text, finishReason: 'stop'),
  openRouterUsage(promptTokens: 10, completionTokens: 2),
  openRouterDone,
]);

http.StreamedResponse _fails(int status) => http.StreamedResponse(
  Stream.value(utf8.encode('{"error": {"message": "no"}}')),
  status,
);

void main() {
  test('it is asked what to roll, and the story model writes', () async {
    final turn = await _play(own: () => _says(_check));

    expect(turn.error, isNull);
    expect(turn.asked, ['$_checksHost referee-1', '$_storyHost teller-1']);
    expect(turn.story, 'Rain falls.');
    expect(turn.lines.single, startsWith('Strength check: '));
    expect(turn.paidFor, contains('referee-1'));
    expect(turn.logged['check_provider'], 'referee');
    expect(turn.logged['check_model'], 'referee-1');
    expect(turn.logged['provider'], openRouterProviderId);
    expect(turn.logged['model'], 'teller-1');
  });

  test('without one, the story model does both, as before', () async {
    final turn = await _play();

    expect(turn.asked, ['$_storyHost teller-1', '$_storyHost teller-1']);
    expect(turn.lines.single, startsWith('Strength check: '));
    expect(turn.logged['check_model'], 'teller-1');
  });

  for (final (name, own, key) in [
    ('has no key', () => _says(_check), null),
    ('rejects the key', () => _fails(401), 'sk'),
    ('is at a limit', () => _fails(429), 'sk'),
    ('is down', () => _fails(503), 'sk'),
  ]) {
    test('when it $name, the story model decides, and says so', () async {
      final turn = await _play(own: own, key: key);

      expect(turn.error, isNull);
      // Asked once at most: the turn does not wait to ask it again.
      expect(turn.asked, [
        if (key != null) '$_checksHost referee-1',
        '$_storyHost teller-1',
        '$_storyHost teller-1',
      ]);
      expect(turn.story, 'Rain falls.');
      expect(turn.lines, hasLength(2));
      expect(
        turn.lines.first,
        startsWith('The model for rules and dice could not be used: '),
      );
      expect(turn.lines.last, startsWith('Strength check: '));
      expect(turn.logged['check_model'], 'teller-1');
      expect(turn.logged['request_failures'], startsWith('check:'));
    });
  }

  test('one that is not on this device is passed over too', () async {
    final turn = await _play(
      unusable: const InferenceException(
        'That provider is not on this device.',
        code: InferenceException.unknownProvider,
      ),
    );

    expect(turn.error, isNull);
    expect(turn.asked, ['$_storyHost teller-1', '$_storyHost teller-1']);
    expect(turn.lines.first, contains('not on this device'));
  });
}
