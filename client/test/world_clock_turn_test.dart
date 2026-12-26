// Time in the story across played turns (#1110): the reply moves it, the next
// prompt states it, and Undo takes it back, with and without dice.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/message_text.dart';
import 'support/sse.dart';

const _campaignId = 'c';

String _reply([String? amount]) => jsonEncode({
  'narration': 'They walk on.',
  'proposals': [
    if (amount != null)
      {
        'type': 'time_passed',
        'updates': {'amount': amount},
        'reason': 'Time passes.',
      },
  ],
});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final style in ['rules', 'narrative']) {
    test('the clock moves, is stated and is undone ($style)', () async {
      final database = MemoryDatabase();
      await saveCampaignRows(
        database,
        _campaignId,
        campaign: {'play_style': style},
      );
      var next = _reply();
      var sent = '';
      final provider = DirectTurnProvider(
        store: LocalTurnStore(database, recapLabel: 'Recap'),
        sx5: Sx5Loader(sourceUrl: ''),
        openRouter: OpenRouterClient(
          keyStore: FakeKeyStore(key: 'sk-test'),
          httpClient: MockClient.streaming((request, body) async {
            final json = jsonDecode(
              await utf8.decoder.bind(body).join(),
            ) as Map<String, dynamic>;
            sent = [
              for (final message in json['messages'] as List)
                messageText(message as Object),
            ].join('\n');
            return sseResponse([
              openRouterDelta(next),
              openRouterUsage(
                promptTokens: 10,
                completionTokens: 5,
                cost: 0.001,
              ),
              openRouterDone,
            ]);
          }),
        ),
      );
      var turn = 0;
      Future<void> play([String line = 'We go.']) async {
        await for (final _ in provider.stream(
          TurnTrace('r'),
          campaignId: _campaignId,
          playerInput: line,
          turnId: 'turn-${++turn}',
        )) {}
      }

      final store = LocalTurnStore(database, recapLabel: 'Recap');
      Future<WorldClock> clock() async =>
          savedWorldClock(await store.listTurns(_campaignId));

      next = _reply('hours');
      await play();
      expect(sent, contains('it is now day 1, morning'));
      expect(await clock(), const WorldClock(minute: 12 * 60));

      // A reply that names no time leaves the clock as it was.
      next = _reply();
      await play();
      expect(sent, contains('it is now day 1, midday'));
      expect(await clock(), const WorldClock(minute: 12 * 60));

      next = _reply('day');
      await play();
      expect((await clock()).day, 2);
      await store.undoLastTurn(_campaignId);
      expect(await clock(), const WorldClock(minute: 12 * 60));

      // A journey the player's line states moves it, whatever the reply says.
      next = _reply('moments');
      await play('We ride all day.');
      expect(await clock(), const WorldClock(minute: 16 * 60));
    });
  }
}
