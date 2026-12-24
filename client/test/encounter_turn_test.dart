// Random encounters in played turns: off by default; on, the story's score is
// kept with the turn, the next turn rolls against it, and the player is not
// shown either.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/journal/journal_service.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/settings/advanced_features_store.dart';
import 'package:azerpg_client/services/settings/encounters_store.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/message_text.dart';
import 'support/sse.dart';

const campaignId = 'c';

String reply({double? danger, String? terrain}) => jsonEncode({
  'narration': 'The trees stir.',
  'proposals': [
    if (danger != null)
      {
        'type': 'scene_danger',
        'updates': {'danger': danger, 'terrain': ?terrain},
        'reason': 'The wood is dark.',
      },
  ],
});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late MemoryDatabase database;
  late List<Map<String, dynamic>> requests;

  /// Replies in order; a reply of `null` is a refused request.
  DirectTurnProvider provider(List<String?> replies) => DirectTurnProvider(
    store: LocalTurnStore(database, recapLabel: 'Recap'),
    sx5: Sx5Loader(sourceUrl: ''),
    openRouter: OpenRouterClient(
      keyStore: FakeKeyStore(key: 'sk-test'),
      httpClient: MockClient.streaming((request, body) async {
        requests.add(
          jsonDecode(await utf8.decoder.bind(body).join())
              as Map<String, dynamic>,
        );
        // A score request past the listed replies gets no score.
        final reply = requests.length > replies.length
            ? 'None.'
            : replies[requests.length - 1];
        if (reply == null) {
          return http.StreamedResponse(
            Stream.value(utf8.encode('{"error":{"message":"no"}}')),
            400,
          );
        }
        return sseResponse([
          openRouterDelta(reply),
          openRouterUsage(promptTokens: 10, completionTokens: 5, cost: 0.001),
          openRouterDone,
        ]);
      }),
    ),
  );

  Future<TurnTrace> play(DirectTurnProvider turns, String turnId) async {
    final trace = TurnTrace('r');
    await for (final _ in turns.stream(
      trace,
      campaignId: campaignId,
      playerInput: 'Ari tells Edrin she will take the letter at first light.',
      turnId: turnId,
    )) {}
    return trace;
  }

  String system(int request) =>
      messageText((requests[request]['messages'] as List).first as Object);

  Future<List<Map<String, dynamic>>> savedTurns() =>
      LocalTurnStore(database, recapLabel: 'Recap').listTurns(campaignId);

  setUp(() async {
    database = MemoryDatabase();
    requests = [];
    await saveCampaignRows(database, campaignId);
  });

  Future<void> optionOn({bool advanced = true}) async {
    await database.putSetting(AdvancedFeaturesStore.key, advanced);
    await EncountersStore(database).set(campaignId, on: true);
  }

  /// A turn ID whose roll in [scene] hits, or misses.
  String idThat({required bool hits, required SceneDanger scene}) => [
    for (var i = 0; i < 500; i++) 'turn-$i',
  ].firstWhere((id) => (rollEncounter(scene, id).encounter != null) == hits);

  const wood = SceneDanger(danger: 1, terrain: 'forest', quietTurns: 1);

  test('off by default, and off without Advanced features', () async {
    await play(provider([reply(danger: 1)]), 'a');
    expect(system(0), isNot(contains('scene_danger')));
    expect((await savedTurns()).single.containsKey('outcomes'), isFalse);
    await optionOn(advanced: false);
    requests.clear();
    await play(provider([reply()]), 'b');
    expect(system(0), isNot(contains('scene_danger')));
  });

  test('the story is asked for a score, then the engine rolls on it', () async {
    await optionOn();
    final first = await play(
      provider([reply(danger: 1, terrain: 'forest')]),
      'first',
    );
    expect(first.encounter, '');
    expect(system(0), contains('has not been scored'));

    // The reply brought its score, so nothing more was asked.
    expect(requests, hasLength(1));

    requests.clear();
    final id = idThat(hits: true, scene: wood);
    final trace = await play(provider([reply(danger: 1)]), id);
    expect(requests, hasLength(1));
    expect(trace.encounter, isNotEmpty);
    expect(system(0), contains('Something unexpected happens this turn'));

    final turns = await savedTurns();
    final scene = savedSceneDanger(turns)!;
    expect(scene.danger, 1);
    expect(scene.hadEncounter, isTrue);
    expect(scene.quietTurns, 0);

    final record = TurnRecord.fromJson(turns.last);
    expect(record.checks, isEmpty);
    expect(record.warnings, isEmpty);
    final journal = JournalService(database);
    for (final entry in await journal.load(campaignId)) {
      expect(entry.directorNotes, isEmpty);
    }
    expect(
      [
        for (final e in await journal.load(campaignId, director: true))
          ...e.directorNotes,
      ].join('\n'),
      contains('Scene danger 1.0, forest. Encounter chance 44%'),
    );
  });

  test('a reply without a score is asked for one, in short', () async {
    await optionOn();
    await play(provider([reply(danger: 0.5, terrain: 'forest')]), 'first');
    requests.clear();
    await play(
      provider([reply(), '{"danger": -0.9, "terrain": "urban"}']),
      'second',
    );
    expect(requests, hasLength(2));
    final asked = requests[1]['messages'] as List;
    expect(asked, hasLength(2));
    expect(system(1), startsWith('Score how likely trouble is'));
    expect(
      messageText(asked.last as Object),
      allOf(contains('she will take the letter'), contains('The trees stir.')),
    );
    final scene = savedSceneDanger(await savedTurns())!;
    // Another terrain is a move, so the change goes further.
    expect((scene.danger, scene.said, scene.terrain), (-1.0, -0.9, 'urban'));
  });

  test('a score request that fails keeps the old score', () async {
    await optionOn();
    await play(provider([reply(danger: 0.5, terrain: 'forest')]), 'first');
    for (final (id, answer) in [('refused', null), ('prose', 'No idea.')]) {
      requests.clear();
      await play(provider([reply(), answer]), id);
      expect(requests, hasLength(2));
      expect(savedSceneDanger(await savedTurns())!.danger, 0.5);
    }
    expect(await savedTurns(), hasLength(3));
  });

  test('encounters off asks for no score', () async {
    await play(provider([reply()]), 'a');
    expect(requests, hasLength(1));
  });

  test('a creature from the bundled list reaches the narration', () async {
    await optionOn();
    await play(provider([reply(danger: 1, terrain: 'forest')]), 'first');
    final id = [for (var i = 0; i < 500; i++) 'turn-$i'].firstWhere(
      (id) => rollEncounter(wood, id).encounter?.kind == EncounterKind.creature,
    );
    requests.clear();
    await play(provider([reply()]), id);
    expect(system(0), contains('of this creature: '));
  });

  test('a safe scene stays quiet whatever the roll', () async {
    await optionOn();
    await play(provider([reply(danger: -1)]), 'first');
    requests.clear();
    final id = idThat(hits: true, scene: wood);
    expect((await play(provider([reply()]), id)).encounter, '');
    expect(system(0), contains("The scene's danger is -1.0."));
    expect(system(0), isNot(contains('Something unexpected')));
  });

  test('a requested encounter comes in the cooldown, once', () async {
    await optionOn();
    final store = EncountersStore(database);
    await play(provider([reply(danger: 1, terrain: 'forest')]), 'first');
    requests.clear();
    await play(provider([reply()]), idThat(hits: true, scene: wood));

    await store.request(campaignId, on: true);
    // A turn that fails keeps the request.
    requests.clear();
    await expectLater(play(provider([null]), 'failed'), throwsA(anything));
    expect(await store.isRequested(campaignId), isTrue);

    requests.clear();
    expect((await play(provider([reply()]), 'asked')).encounter, 'creature');
    expect(system(0), contains('asked for by the player'));
    expect(system(0), contains('of this creature: '));
    expect(await store.isRequested(campaignId), isFalse);
    expect(
      savedSceneDangerLine((await savedTurns()).last['outcomes']),
      contains('Encounter asked for: creature ('),
    );

    requests.clear();
    expect((await play(provider([reply()]), 'after')).encounter, '');
  });

  test('a request works before the first score', () async {
    await optionOn();
    await EncountersStore(database).request(campaignId, on: true);
    expect((await play(provider([reply()]), 'a')).encounter, 'creature');
    expect(system(0), contains('has not been scored'));
    final scene = savedSceneDanger(await savedTurns())!;
    expect((scene.danger, scene.hadEncounter), (0, true));
  });

  test('every part of the action is to be shown', () async {
    await play(provider([reply()]), 'a');
    expect(system(0), contains('show the effect of each one, in order'));
    expect(system(0), contains('say what that attack does before a companion'));
  });

  test('undoing the turn keeps the request, so Regenerate has it', () async {
    await optionOn();
    final store = EncountersStore(database);
    final turns = LocalTurnStore(database, recapLabel: 'Recap');
    await play(provider([reply(danger: 0.5, terrain: 'forest')]), 'first');
    await store.request(campaignId, on: true);
    requests.clear();
    await play(provider([reply()]), 'asked');
    expect(await store.isRequested(campaignId), isFalse);

    expect(await turns.undoLastTurn(campaignId), isNotNull);
    expect(await store.isRequested(campaignId), isTrue);
    expect(savedSceneDanger(await savedTurns())!.danger, 0.5);
    requests.clear();
    expect((await play(provider([reply()]), 'again')).encounter, 'creature');

    // Turning encounters off drops a request.
    await store.request(campaignId, on: true);
    await store.set(campaignId, on: false);
    expect(await store.isRequested(campaignId), isFalse);
  });
}
