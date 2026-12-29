// The shop in a campaign (#1344): what is bought is saved, and Undo of the
// turn before it takes it back.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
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
import 'support/sse.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a purchase is saved, and undone with the turn before it', () async {
    final database = MemoryDatabase();
    final state = EngineStateStore(database);
    await saveCampaignRows(database, 'c');
    await state.saveMechanicalState(
      'c',
      'user-c',
      MechanicalState.validate({
        'hit_points_current': 10,
        'hit_points_maximum': 10,
        'inventory': ['10 GP'],
      }),
    );
    final provider = DirectTurnProvider(
      store: LocalTurnStore(database, recapLabel: 'Recap'),
      sx5: Sx5Loader(sourceUrl: ''),
      openRouter: OpenRouterClient(
        keyStore: FakeKeyStore(key: 'sk-test'),
        httpClient: MockClient.streaming((request, body) async {
          await body.drain<void>();
          return sseResponse([
            openRouterDelta(
              jsonEncode({'narration': 'You look about.', 'proposals': []}),
            ),
            openRouterDone,
          ]);
        }),
      ),
    );
    Future<List<String>> carried() async =>
        (await state.mechanicalState('c', 'user-c'))!.inventory;

    await provider
        .stream(
          TurnTrace('r'),
          campaignId: 'c',
          playerInput: 'I look about.',
          turnId: 'turn-1',
        )
        .drain<void>();
    final bought = await provider.shopTrade('c', buy: 'dagger');
    expect(bought!.purse, 800);
    expect(await carried(), ['Dagger', '8 GP']);

    await provider.undoLastTurn('c');
    expect(await carried(), ['10 GP']);
  });
}
