// A stalled relationship scene gives the NPC a move (#1157).
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/engine_campaign.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/outlines/outline_service.dart';
import 'package:azerpg_client/services/provider_mode.dart';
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

void main() {
  test('the move comes on the fifth turn on a beat, then every third', () {
    expect(
      [
        for (var played = 0; played <= 10; played++)
          if (stallMoveDue(played)) played + 1,
      ],
      [5, 8, 11],
    );
  });

  test('the draw leans toward a warm NPC and away from a hostile one', () {
    int leaving(String band) =>
        [for (var i = 0; i < 300; i++) stallMove('turn-$i', band)]
            .where((move) => move.startsWith('says they have to go'))
            .length;

    expect(
      leaving(RelationshipBand.hostile),
      greaterThan(leaving(RelationshipBand.close)),
    );
    expect(stallMove('a', RelationshipBand.close), isNotEmpty);
    expect(
      stallMove('a', RelationshipBand.close),
      stallMove('a', RelationshipBand.close),
    );
  });

  test('the fifth turn of a stalled beat carries the move', () async {
    final db = MemoryDatabase();
    await saveCampaignRows(
      db,
      'c',
      campaign: {campaignTypeKey: CampaignType.relationship},
    );
    final outlines = OutlineService(database: db, mode: ProviderMode.offline);
    final draft = await outlines.generate('c', {
      'mode': 'guided',
      'brief': 'Two strangers at a harbour.',
    });
    await outlines.review('c', draft.version, accept: true, reason: 'Good.');
    final systems = <String>[];
    final provider = DirectTurnProvider(
      store: LocalTurnStore(db, recapLabel: 'Recap'),
      sx5: Sx5Loader(sourceUrl: ''),
      openRouter: OpenRouterClient(
        keyStore: FakeKeyStore(key: 'sk-test'),
        httpClient: MockClient.streaming((request, body) async {
          final sent = jsonDecode(
            await utf8.decoder.bind(body).join(),
          ) as Map<String, dynamic>;
          systems.add((sent['messages'] as List).map(messageText).join());
          return sseResponse([
            openRouterDelta(
              jsonEncode({'narration': 'The tide turns.', 'proposals': []}),
            ),
            openRouterDone,
          ]);
        }),
      ),
    );

    for (var i = 1; i <= 6; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 2));
      await provider
          .stream(
            TurnTrace('t$i'),
            campaignId: 'c',
            playerInput: 'wait',
            turnId: 't$i',
          )
          .drain<void>();
    }

    expect(
      [
        for (final system in systems)
          system.contains('The scene has stayed in one place'),
      ],
      [false, false, false, false, true, false],
    );
  });
}
