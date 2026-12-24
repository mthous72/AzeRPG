// The NPC action draw in a played turn (#835): on by default, but only
// with Advanced features; on, the intent call comes first, the engine draws, only
// the winner reaches the narration, and the draw is stored with the turn and
// shown to the director alone. A call that fails or cannot be read never
// blocks the turn.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/journal/journal_service.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/settings/advanced_features_store.dart';
import 'package:azerpg_client/services/settings/npc_intent_store.dart';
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

final _candidates = jsonEncode({
  'npcs': [
    {
      'name': 'Edrin',
      'candidates': [
        {
          'action': 'Edrin checks the barometer',
          'goal': 'watch the storm',
          'weight': 5,
          'addresses_player': false,
          'asks_player': false,
        },
        {
          'action': 'Edrin mends the torn net',
          'goal': 'keep busy',
          'weight': 3,
          'addresses_player': false,
          'asks_player': false,
        },
        {
          'action': 'Edrin asks Ari who sent the letter',
          'goal': 'learn the sender',
          'weight': 4,
          'addresses_player': true,
          'asks_player': true,
        },
      ],
    },
  ],
});

final _narration = jsonEncode({
  'narration': 'Edrin does something.',
  'proposals': <Object>[],
});

void main() {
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
        final reply = replies[requests.length - 1];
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

  Future<Map<String, dynamic>> savedTurn() async =>
      (await database.listCampaignItems('turns', campaignId)).single;

  setUp(() async {
    database = MemoryDatabase();
    requests = [];
    await saveCampaignRows(database, campaignId, draws: true);
  });

  Future<void> optionOn({bool advanced = true}) async {
    await database.putSetting(AdvancedFeaturesStore.key, advanced);
    await NpcIntentStore(database).set(campaignId, on: true);
  }

  test('without Advanced features: one request, no draw stored', () async {
    final trace = await play(provider([_narration]), 'turn-1');
    expect(requests, hasLength(1));
    expect(system(0), isNot(contains('What the NPCs do this turn')));
    expect((await savedTurn()).containsKey('outcomes'), isFalse);
    expect(trace.npcIntentDrawn, 0);
  });

  test('on by default with Advanced features', () async {
    await database.putSetting(AdvancedFeaturesStore.key, true);
    final trace = await play(provider([_candidates, _narration]), 'turn-1');
    expect(requests, hasLength(2));
    expect(trace.npcIntentDrawn, 1);
  });

  test('turned off for the campaign: no draw', () async {
    await optionOn();
    await NpcIntentStore(database).set(campaignId, on: false);
    await play(provider([_narration]), 'turn-1');
    expect(requests, hasLength(1));
  });

  test('chosen for the campaign but Advanced features off: no draw', () async {
    await optionOn(advanced: false);
    await play(provider([_narration]), 'turn-1');
    expect(requests, hasLength(1));
  });

  test(
    'on: the intent call comes first and only the winner is narrated',
    () async {
      await optionOn();
      final trace = await play(provider([_candidates, _narration]), 'turn-1');

      expect(requests, hasLength(2));
      // The intent call is its own request, with the rules.
      final intentSystem = system(0);
      expect(intentSystem, contains('3 to 5 candidates'));
      // The narration gets the winner and none of the others.
      final draw = drawNpcIntent(
        readNpcIntents(_candidates, names: ['Edrin']).intents.single,
        'turn-1',
      );
      final narration = system(1);
      expect(narration, contains('Edrin does: ${draw.winner.action}'));
      for (final (i, c) in draw.candidates.indexed) {
        if (i != draw.chosen) expect(narration, isNot(contains(c.action)));
      }
      expect(trace.npcIntentDrawn, 1);
      expect(trace.npcIntentFailed, isFalse);
      expect(trace.npcIntentMilliseconds, greaterThanOrEqualTo(0));
    },
  );

  test('the draw is stored with the turn, hidden from the player', () async {
    await optionOn();
    await play(provider([_candidates, _narration]), 'turn-1');

    final turn = await savedTurn();
    final outcomes = turn['outcomes'] as List;
    expect(
      outcomes.where((o) => (o as Map)['kind'] == npcIntentOutcomeKind),
      hasLength(1),
    );
    final record = TurnRecord.fromJson(turn);
    expect(record.checks, isEmpty);
    expect(record.warnings, isEmpty);

    final journal = JournalService(database);
    final player = (await journal.load(campaignId)).single;
    expect(player.directorNotes, isEmpty);
    final director = (await journal.load(campaignId, director: true)).single;
    expect(
      director.directorNotes.single,
      startsWith('NPC action draw. Edrin:'),
    );
    expect(director.directorNotes.single, contains('>> '));
    expect(director.directorNotes.single, contains('Edrin mends the torn net'));
  });

  test('a new turn ID draws again, the same one draws the same', () async {
    await optionOn();
    final intent = readNpcIntents(_candidates, names: ['Edrin']).intents.single;
    final winners = {
      for (var i = 0; i < 30; i++) drawNpcIntent(intent, 'turn-$i').chosen,
    };
    expect(winners.length, greaterThan(1));
    expect(
      drawNpcIntent(intent, 'turn-1').chosen,
      drawNpcIntent(intent, 'turn-1').chosen,
    );
  });

  test('a reply that cannot be read is asked once more, then the turn '
      'goes without a draw', () async {
    await optionOn();
    final trace = await play(
      provider(['not json', 'still not json', _narration]),
      'turn-1',
    );
    expect(requests, hasLength(3));
    expect(system(2), isNot(contains('What the NPCs do this turn')));
    expect((await savedTurn()).containsKey('outcomes'), isFalse);
    expect(trace.npcIntentFailed, isTrue);
    expect(trace.npcIntentDrawn, 0);
  });

  test('a slip on the first reply is mended by the second', () async {
    await optionOn();
    final trace = await play(
      provider(['oops', _candidates, _narration]),
      'turn-1',
    );
    expect(requests, hasLength(3));
    expect(system(2), contains('Edrin does:'));
    expect(trace.npcIntentDrawn, 1);
  });

  test('a refused intent request never blocks the turn', () async {
    await optionOn();
    final trace = await play(provider([null, _narration]), 'turn-1');
    expect(requests, hasLength(2));
    expect(system(1), isNot(contains('What the NPCs do this turn')));
    expect((await savedTurn())['narration'], 'Edrin does something.');
    expect(trace.npcIntentFailed, isTrue);
  });

  test('an NPC who carries on gets no draw', () async {
    await optionOn();
    final carry = jsonEncode({
      'npcs': [
        {'name': 'Edrin', 'candidates': <Object>[]},
      ],
    });
    final trace = await play(provider([carry, _narration]), 'turn-1');
    expect(requests, hasLength(2));
    expect(system(1), isNot(contains('What the NPCs do this turn')));
    expect(trace.npcIntentFailed, isFalse);
    expect(trace.npcIntentDrawn, 0);
  });

  test('the extra call is counted in the session cost', () async {
    await optionOn();
    var usages = 0;
    final turns = provider([_candidates, _narration]);
    await for (final event in turns.stream(
      TurnTrace('r'),
      campaignId: campaignId,
      playerInput: 'Ari waits.',
      turnId: 'turn-1',
    )) {
      if (event is TurnUsage) usages++;
    }
    // One usage report per request the turn sent: the draw and the story.
    expect(usages, 2);
  });
}
