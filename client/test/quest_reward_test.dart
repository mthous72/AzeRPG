// A finished quest beat pays gold and XP (#1345).
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/engine_campaign.dart'
    show engineRulesKey;
import 'package:azerpg_client/services/engine_state_store.dart';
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
import 'support/sse.dart';

Map<String, dynamic> beat(String status) => {
  'type': 'beat_transition',
  'updates': {'status': status},
  'reason': 'Done.',
};

Map<String, dynamic> gift(Map<String, dynamic> updates) => {
  'type': 'mechanical_change',
  'updates': {'character': 'player', ...updates},
  'reason': 'A reward.',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the amounts by level', () {
    expect(
      [
        for (final level in [1, 5, 11, 17]) questGold(level),
      ],
      [10, 100, 1000, 10000],
    );
    expect(questExperience(1), 75);
  });

  /// Plays one turn of an approved outline whose reply has [proposals].
  Future<(Future<MechanicalState> Function(), DirectTurnProvider)> play(
    List<Map<String, dynamic>> proposals,
  ) async {
    final database = MemoryDatabase();
    final state = EngineStateStore(database);
    await saveCampaignRows(database, 'c');
    final row = (await database.get('campaigns', 'c'))!;
    await database.put('campaigns', 'c', {
      ...row,
      engineRulesKey: {'level_up_by': 'experience'},
    });
    await state.saveMechanicalState(
      'c',
      'user-c',
      MechanicalState.validate({
        'level': 1,
        'hit_points_current': 10,
        'hit_points_maximum': 10,
        'inventory': ['5 GP'],
      }),
    );
    final outlines = OutlineService(
      database: database,
      mode: ProviderMode.offline,
    );
    final draft = await outlines.generate('c', const {
      'mode': 'guided',
      'brief': 'Reach the harbour.',
      'act_count': 1,
    });
    await outlines.review('c', draft.version, accept: true, reason: 'Good.');
    final provider = DirectTurnProvider(
      store: LocalTurnStore(database, recapLabel: 'Recap'),
      sx5: Sx5Loader(sourceUrl: ''),
      openRouter: OpenRouterClient(
        keyStore: FakeKeyStore(key: 'sk-test'),
        httpClient: MockClient.streaming((request, body) async {
          await body.drain<void>();
          return sseResponse([
            openRouterDelta(
              jsonEncode({'narration': 'Done.', 'proposals': proposals}),
            ),
            openRouterDone,
          ]);
        }),
      ),
    );
    await provider
        .stream(
          TurnTrace('r'),
          campaignId: 'c',
          playerInput: 'I finish it.',
          turnId: 'turn-1',
        )
        .drain<void>();
    return (
      () async => (await state.mechanicalState('c', 'user-c'))!,
      provider,
    );
  }

  test(
    'a completed beat pays once, in place of the story, and is undone',
    () async {
      final (player, provider) = await play([
        beat('completed'),
        gift({'change': 'gold_changed', 'amount': 90, 'coin': 'gold'}),
        gift({'change': 'xp_gained', 'amount': 100}),
      ]);
      expect((await player()).inventory, ['15 GP']);
      expect((await player()).experiencePoints, 75);

      await provider.undoLastTurn('c');
      expect((await player()).inventory, ['5 GP']);
      expect((await player()).experiencePoints, isNull);
    },
  );

  test('a skipped beat pays nothing, and the story gives as before', () async {
    final (player, _) = await play([
      beat('skipped'),
      gift({'change': 'gold_changed', 'amount': 3, 'coin': 'gold'}),
    ]);
    expect((await player()).inventory, ['8 GP']);
    expect((await player()).experiencePoints, isNull);
  });
}
