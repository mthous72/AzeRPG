// Random encounters in played turns: off by default; on, the story's score is
// kept with the turn, the next turn rolls against it, and the player is not
// shown either.
import 'dart:convert';
import 'dart:io';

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

import 'engine/srd_support.dart' as srd;
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/message_text.dart';
import 'support/sse.dart';

const campaignId = 'c';

String reply() =>
    jsonEncode({'narration': 'The trees stir.', 'proposals': <Object>[]});

/// An answer to the score request.
String score(String place, String threat, [String? terrain]) =>
    jsonEncode({'place': place, 'threat': threat, 'terrain': ?terrain});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late MemoryDatabase database;
  late List<Map<String, dynamic>> requests;
  late List<Map<String, dynamic>> asked;

  /// Replies in order; a reply of `null` is a refused request. Each score
  /// request is answered with [scored], or refused when it is null.
  DirectTurnProvider provider(
    List<String?> replies, {
    String? scored = 'None.',
  }) => DirectTurnProvider(
    store: LocalTurnStore(database, recapLabel: 'Recap'),
    sx5: Sx5Loader(sourceUrl: ''),
    openRouter: OpenRouterClient(
      keyStore: FakeKeyStore(key: 'sk-test'),
      httpClient: MockClient.streaming((request, body) async {
        final sent = jsonDecode(
          await utf8.decoder.bind(body).join(),
        ) as Map<String, dynamic>;
        final scoring = messageText((sent['messages'] as List).first as Object)
            .startsWith('Say where the characters are');
        (scoring ? asked : requests).add(sent);
        final reply = scoring ? scored : replies[requests.length - 1];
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
    asked = [];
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

  /// A first turn that rolls nothing in the wood it scores.
  String calm() => idThat(
    hits: false,
    scene: const SceneDanger(danger: 1, terrain: 'forest'),
  );

  test('off by default, and off without Advanced features', () async {
    await play(provider([reply()]), 'a');
    expect(requests, hasLength(1));
    expect((await savedTurns()).single.containsKey('outcomes'), isFalse);
    await optionOn(advanced: false);
    requests.clear();
    await play(provider([reply()]), 'b');
    expect(requests, hasLength(1));
  });

  test('the scene is scored before the reply, and rolled on', () async {
    await optionOn();
    await play(provider([reply()], scored: score('refuge', 'none')), 'first');
    expect(asked, hasLength(1));
    expect(requests, hasLength(1));
    expect(system(0), isNot(contains('danger')));

    asked.clear();
    requests.clear();
    await play(
      provider([reply()], scored: score('open', 'sought', 'forest')),
      'second',
    );
    final messages = asked.single['messages'] as List;
    expect(messages, hasLength(2));
    expect(
      messageText(messages.last as Object),
      allOf(contains('The trees stir.'), contains('she will take the letter')),
    );
    // Stored with the turn it was asked before.
    expect(savedSceneDanger(await savedTurns())!.danger, 0.4);

    requests.clear();
    final id = idThat(hits: true, scene: wood);
    final trace = await play(
      provider([reply()], scored: score('enemy', 'close', 'forest')),
      id,
    );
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
      contains(
        'Scene danger 1.0, forest. Place enemy, trouble close. '
        'Encounter chance 48%',
      ),
    );
  });

  test('a score request that fails keeps the old score', () async {
    await optionOn();
    await play(
      provider([reply()], scored: score('open', 'sought', 'forest')),
      'first',
    );
    for (final (id, answer) in [('refused', null), ('prose', 'No idea.')]) {
      asked.clear();
      requests.clear();
      await play(provider([reply()], scored: answer), id);
      expect(asked, hasLength(1));
      expect(savedSceneDanger(await savedTurns())!.danger, 0.4);
    }
    expect(await savedTurns(), hasLength(3));
  });

  test('a companion named with a sheet sizes the encounter (#1130)', () async {
    final monsters = [
      for (final m
          in (jsonDecode(File('assets/srd/monsters.json').readAsStringSync())
                  as Map<String, dynamic>)['monsters']
              as List)
        SrdMonster.fromJson(m as Map<String, dynamic>),
    ];
    List<Object?> drawn(String id, List<int> companions) {
      final e = rollEncounter(
        wood,
        id,
        monsters: monsters,
        level: 3,
        companions: companions,
        requested: true,
      ).encounter!;
      return [e.monster!.name, e.count, e.followers];
    }

    // A turn whose draw differs for a party.
    final id = [for (var i = 0; i < 500; i++) 'turn-$i']
        .firstWhere((id) => '${drawn(id, const [])}' != '${drawn(id, [3])}');
    for (final character in ['user-$campaignId', 'npc-$campaignId']) {
      final card = (await database.get('characters', character))!;
      await database.put('characters', character, {
        ...card,
        'mechanical': {'level': 3},
        'extensions': {
          ...card['extensions'] as Map,
          characterSheetKey: srd.sheet(cls: 'fighter').toJson(),
        },
      });
    }
    await optionOn();
    await EncountersStore(database).request(campaignId, on: true);
    // The action names Edrin.
    await play(
      provider([reply()], scored: score('enemy', 'close', 'forest')),
      id,
    );
    final saved = ((await savedTurns()).single['outcomes'] as List)
        .cast<Map<Object?, Object?>>()
        .firstWhere((o) => o['kind'] == sceneDangerOutcomeKind);
    final encounter = (saved['payload'] as Map)['encounter'] as Map;
    expect([
      encounter['monster'],
      encounter['count'] ?? 1,
      encounter['followers'] ?? 0,
    ], drawn(id, [3]));
  });

  test('encounters off asks for no score', () async {
    await play(provider([reply()]), 'a');
    expect(asked, isEmpty);
  });

  test('a creature from the bundled list reaches the narration', () async {
    await optionOn();
    await play(
      provider([reply()], scored: score('enemy', 'close', 'forest')),
      calm(),
    );
    final id = [for (var i = 0; i < 500; i++) 'turn-$i'].firstWhere(
      (id) => rollEncounter(wood, id).encounter?.kind == EncounterKind.creature,
    );
    requests.clear();
    await play(provider([reply()]), id);
    expect(system(0), contains('of this creature: '));
  });

  test('a safe scene stays quiet whatever the roll', () async {
    await optionOn();
    await play(provider([reply()], scored: score('refuge', 'none')), 'first');
    requests.clear();
    final id = idThat(hits: true, scene: wood);
    expect((await play(provider([reply()]), id)).encounter, '');
    expect(system(0), isNot(contains('Something unexpected')));
  });

  test('a requested encounter comes in the cooldown, once', () async {
    await optionOn();
    final store = EncountersStore(database);
    await play(
      provider([reply()], scored: score('enemy', 'close', 'forest')),
      calm(),
    );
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
    await play(
      provider([reply()], scored: score('open', 'sought', 'forest')),
      'first',
    );
    await store.request(campaignId, on: true);
    requests.clear();
    await play(provider([reply()]), 'asked');
    expect(await store.isRequested(campaignId), isFalse);

    expect(await turns.undoLastTurn(campaignId), isNotNull);
    expect(await store.isRequested(campaignId), isTrue);
    expect(savedSceneDanger(await savedTurns())!.danger, 0.4);
    requests.clear();
    expect((await play(provider([reply()]), 'again')).encounter, 'creature');

    // Turning encounters off drops a request.
    await store.request(campaignId, on: true);
    await store.set(campaignId, on: false);
    expect(await store.isRequested(campaignId), isFalse);
  });
}
