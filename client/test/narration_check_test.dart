// The story checked against the dice (#1111).
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/settings/narration_check_store.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';

const campaignId = 'c';
const userId = 'user-c';

void main() {
  group('the verdict', () {
    const results = ['Attack: miss.', 'Ari takes 4 damage.'];

    test('names a result, or none', () {
      expect(readNarrationVerdict('{"contradicts": 2}', results), results[1]);
      expect(readNarrationVerdict('{"contradicts": 0}', results), '');
      expect(
        readNarrationVerdict('```json\n{"contradicts": 1}\n```', results),
        results[0],
      );
    });

    test('cannot be read when it names no result', () {
      for (final raw in [
        'No.',
        '{}',
        '{"contradicts": "1"}',
        '{"contradicts": 3}',
        '{"contradicts": -1}',
        '[1]',
      ]) {
        expect(readNarrationVerdict(raw, results), isNull, reason: raw);
      }
    });

    test('is asked with the results numbered', () {
      final messages = narrationCheckMessages(
        results: results,
        narration: 'The blade bites deep.',
      );

      expect(
        messages.last.content,
        'Results:\n1. Attack: miss.\n2. Ari takes 4 damage.\n\n'
        'Story:\nThe blade bites deep.',
      );
    });
  });

  group('a played turn', () {
    late MemoryDatabase database;
    late List<Map<String, dynamic>> requests;

    setUp(() async {
      database = MemoryDatabase();
      requests = [];
      await saveCampaignRows(database, campaignId);
    });

    /// Makes the player dying, so that the turn rolls a death save.
    Future<void> dying() => EngineStateStore(database).saveMechanicalState(
      campaignId,
      userId,
      MechanicalState.validate({
        'hit_points_current': 0,
        'hit_points_maximum': 10,
        'conditions': ['unconscious'],
        'death_save_successes': 0,
        'death_save_failures': 0,
      }),
    );

    Future<({TurnTrace trace, List<String> shown})> play(
      List<String> replies, {
      bool enabled = true,
    }) async {
      var next = 0;
      final provider = DirectTurnProvider(
        store: LocalTurnStore(database, recapLabel: 'Recap'),
        sx5: Sx5Loader(sourceUrl: ''),
        narrationCheck: enabled,
        storySummaries: false,
        openRouter: OpenRouterClient(
          keyStore: FakeKeyStore(key: 'sk-test'),
          httpClient: MockClient.streaming((request, body) async {
            requests.add(
              jsonDecode(await utf8.decoder.bind(body).join())
                  as Map<String, dynamic>,
            );
            return sseResponse([
              openRouterDelta(replies[next++]),
              openRouterDone,
            ]);
          }),
        ),
      );
      final trace = TurnTrace('r');
      final shown = <String>[];
      await for (final event in provider.stream(
        trace,
        campaignId: campaignId,
        playerInput: 'I lie still.',
      )) {
        if (event case TurnStateOutcome(:final summary)) shown.add(summary);
      }
      return (trace: trace, shown: shown);
    }

    final story = jsonEncode({
      'narration': 'Ari springs up, unhurt.',
      'proposals': <Object>[],
    });

    Future<List<String>> warnings() async {
      final turns = await LocalTurnStore(
        database,
        recapLabel: 'Recap',
      ).listTurns(campaignId);
      return savedWarnings(turns.last['outcomes']);
    }

    test('a story against the roll is warned of, and kept', () async {
      await dying();
      await NarrationCheckStore(database).set(campaignId, on: true);

      final played = await play([story, '{"contradicts": 1}']);

      expect(requests, hasLength(2));
      expect(requests.last['temperature'], 0);
      expect(played.trace.narrationContradicts, isTrue);
      final warning =
          'The story may not match this roll: ${played.shown.first}';
      expect(played.shown.last, warning);
      expect(await warnings(), contains(warning));
    });

    test(
      'a story that agrees, or an unreadable answer, warns of nothing',
      () async {
        for (final verdict in ['{"contradicts": 0}', 'Looks fine to me.']) {
          database = MemoryDatabase();
          requests = [];
          await saveCampaignRows(database, campaignId);
          await dying();
          await NarrationCheckStore(database).set(campaignId, on: true);

          final played = await play([story, verdict]);

          expect(requests, hasLength(2));
          expect(played.shown.join(), isNot(contains('may not match')));
          expect(await warnings(), isEmpty);
        }
      },
    );

    test('nothing is asked unless the campaign turned it on', () async {
      await dying();

      await play([story]);

      expect(requests, hasLength(1));
    });

    test('nothing is asked on a turn with no roll', () async {
      await NarrationCheckStore(database).set(campaignId, on: true);

      await play([story]);

      expect(requests, hasLength(1));
    });
  });
}
