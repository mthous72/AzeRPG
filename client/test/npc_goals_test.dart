// The NPC's own goals stay in play on small models (#1150): every few turns
// the narrator is told to bring the NPC back to their pursuit, and the judge
// brings a stale activity line up to date.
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
import 'support/message_text.dart';
import 'support/sse.dart';

void main() {
  test('the pursuit comes up on every third turn', () {
    expect(
      [for (var n = 1; n <= 7; n++) pursuitDue(n)],
      [false, false, true, false, false, true, false],
    );
  });

  test('the third turn tells the narrator the pursuit', () async {
    final db = MemoryDatabase();
    await saveCampaignRows(db, 'c');
    await EngineStateStore(db).saveNpcState(
      'c',
      NpcState.validate({
        'character_id': 'npc-c',
        'pursuit': 'wants Ari to carry the letter',
      }),
    );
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

    for (final id in ['one', 'two', 'three']) {
      await provider
          .stream(TurnTrace(id), campaignId: 'c', playerInput: 'hi', turnId: id)
          .drain<void>();
    }

    final cue = pursuitCue('Edrin', 'wants Ari to carry the letter');
    expect(
      [for (final system in systems) system.contains(cue)],
      [false, false, true],
    );
  });

  group('the judge', () {
    test('is asked about an activity only when there is one', () {
      String system(({String name, String doing})? activity) => judgeMessages(
        playerInput: 'wave',
        narration: 'He leaves.',
        playerName: 'Ari',
        npcName: 'Edrin',
        activity: activity,
      ).first.content;

      expect(system(null), isNot(contains('"activity"')));
      expect(
        system((name: 'Edrin', doing: 'mending a net')),
        contains('"mending a net"'),
      );
    });

    List<Map<String, dynamic>> apply(
      String activity, {
      List<Map<String, dynamic>> proposals = const [],
      bool asked = true,
    }) => applyJudge(
      proposals,
      JudgeReply.read(jsonEncode({'activity': activity}))!,
      offeredBeatId: null,
      playerName: 'Ari',
      activityAsked: asked,
    ).proposals;

    test('brings a stale line up to date, or clears it', () {
      expect(apply('watching the skiff').single['updates'], {
        'current_activity': 'watching the skiff',
      });
      expect(apply('none').single['updates'], {'current_activity': ''});
      expect(apply('same'), isEmpty);
      expect(apply('watching the skiff', asked: false), isEmpty);
    });

    test('leaves a line the story reply set', () {
      final set = {
        'type': 'npc_state',
        'updates': {'current_activity': 'rowing out'},
        'reason': 'The scene.',
      };

      expect(apply('standing', proposals: [set]), [set]);
    });
  });
}
