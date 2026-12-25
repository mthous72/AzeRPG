// The outline follows the story (#1185): a judge request after the story
// fills in the beat and the relationship score a reply left out, the engine
// still checks both, and a failed judge changes nothing.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/outlines/outline_service.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/settings/outline_judge_store.dart';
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

const campaignId = 'c';

String story([List<Object?> proposals = const []]) =>
    jsonEncode({'narration': 'The gate opens.', 'proposals': proposals});

Map<String, dynamic> finish() => {
  'type': 'beat_transition',
  'updates': {'status': 'completed'},
  'reason': 'Done.',
};

void main() {
  group('the reply', () {
    test('is read, and words not allowed are left out', () {
      final judge = JudgeReply.read(
        '```json\n{"beat": "Completed", "needs": "either", "move": "colder", '
        '"size": "large"}\n```',
      )!;
      expect(judge.beat, 'completed');
      expect(judge.needs, isNull);
      expect((judge.move, judge.large), ('colder', true));
      expect(JudgeReply.read('not JSON'), isNull);
      expect(JudgeReply.read('[1]'), isNull);
    });
  });

  group('a beat\'s own direction', () {
    bool moves(
      JudgeReply judge,
      String? direction, {
      double? score,
      double before = 0.2,
      String status = 'completed',
    }) => applyJudge(
      [
        {
          'type': 'beat_transition',
          'updates': {'status': status},
          'reason': 'Done.',
        },
        if (score != null)
          {
            'type': 'npc_state',
            'updates': {
              'relationships': {'Ari': score},
            },
            'reason': 'Done.',
          },
      ],
      judge,
      offeredBeatId: 'beat-1',
      playerName: 'Ari',
      npcName: 'Edrin',
      relationships: {'Ari': before},
      direction: direction,
    ).proposals.any((p) => p['type'] == 'beat_transition');

    test('needs the score to move its way, completed or skipped', () {
      const silent = JudgeReply();
      for (final status in ['completed', 'skipped']) {
        bool at(String direction, double? score) =>
            moves(silent, direction, score: score, status: status);
        expect(at('colder', 0.1), isTrue, reason: status);
        expect(at('colder', 0.3), isFalse, reason: status);
        expect(at('colder', null), isFalse, reason: status);
        expect(at('warmer', 0.3), isTrue, reason: status);
        expect(at('warmer', 0.2), isFalse, reason: status);
      }
    });

    test('goes by the story\'s score over the judge\'s move', () {
      const cooled = JudgeReply(move: 'colder');
      expect(moves(cooled, 'colder'), isTrue);
      expect(moves(cooled, 'colder', score: 0.3), isFalse);
    });

    test('takes the judge\'s move where the score cannot move', () {
      const warmed = JudgeReply(move: 'warmer');
      expect(moves(warmed, 'warmer', before: 1), isTrue);
      expect(moves(const JudgeReply(), 'warmer', before: 1), isFalse);
    });

    test('either way, or none, is judged as before', () {
      const judged = JudgeReply(needs: 'colder', move: 'warmer');
      expect(moves(judged, 'either'), isTrue);
      expect(moves(judged, null), isFalse);
      expect(moves(judged, null, status: 'skipped'), isTrue);
    });

    test('keeps the judge from being asked what the beat needs', () {
      String asked(String? direction) => judgeMessages(
        playerInput: 'Hello.',
        narration: 'Edrin nods.',
        playerName: 'Ari',
        beat: 'The characters disagree.',
        npcName: 'Edrin',
        direction: direction,
      ).first.content;
      expect(asked(null), contains('"needs"'));
      expect(asked('colder'), isNot(contains('"needs"')));
    });

    test('is on every beat of the template arc', () {
      const request = {
        'campaign_id': '00000000-0000-4000-8000-000000000001',
        'mode': 'guided',
        'brief': 'Two strangers.',
        'act_count': 1,
        'scenes_per_act': 5,
        'beats_per_scene': 2,
      };
      final draft = const RelationshipOutlineProvider().build(
        OutlineRequest.validate(request),
      );
      expect(
        draft.beats.map((beat) => beat.relationshipDirection),
        everyElement(isIn(BeatDirection.values)),
      );
    });
  });

  group('the engine', () {
    ({
      List<Map<String, dynamic>> proposals,
      bool filledBeat,
      bool filledScore,
      bool refused,
    })
    applied(
      JudgeReply judge, [
      List<Map<String, dynamic>> proposals = const [],
      Map<String, Object?> relationships = const {'Ari': 0.2, 'Teo': -0.4},
    ]) => applyJudge(
      proposals,
      judge,
      offeredBeatId: 'beat-1',
      playerName: 'Ari',
      npcName: 'Edrin',
      relationships: relationships,
    );

    Map<Object?, Object?> scores(List<Map<String, dynamic>> proposals) =>
        (proposals.last['updates'] as Map)['relationships'] as Map;

    test('fills in a finished beat and a missing score', () {
      final result = applied(
        const JudgeReply(beat: 'completed', move: 'colder', large: true),
      );
      expect((result.filledBeat, result.filledScore), (true, true));
      expect(result.proposals.first['type'], 'beat_transition');
      // The other entries are kept.
      expect(scores(result.proposals), {'Ari': 0.05, 'Teo': -0.4});
    });

    test('a small move is half a step, kept within the scale', () {
      expect(
        scores(applied(const JudgeReply(move: 'warmer')).proposals)['Ari'],
        0.275,
      );
      expect(
        scores(
          applied(const JudgeReply(move: 'warmer', large: true), const [], {
            'Ari': 0.95,
          }).proposals,
        )['Ari'],
        1.0,
      );
    });

    test('leaves what the story reply said', () {
      final said = [
        finish(),
        {
          'type': 'npc_state',
          'updates': {
            'relationships': {'Ari': 0.3},
          },
        },
      ];
      final result = applied(
        const JudgeReply(beat: 'skipped', move: 'warmer'),
        said,
      );
      expect(result.proposals, said);
      expect((result.filledBeat, result.filledScore), (false, false));
    });

    test('refuses a finish the relationship contradicts', () {
      const judge = JudgeReply(
        beat: 'completed',
        needs: 'warmer',
        move: 'colder',
      );
      for (final said in [
        <Map<String, dynamic>>[],
        [finish()],
      ]) {
        final result = applied(judge, said);
        expect(result.refused, isTrue);
        expect(
          result.proposals.where((p) => p['type'] == 'beat_transition'),
          isEmpty,
        );
      }
    });
  });

  group('a played turn', () {
    late MemoryDatabase database;
    late EngineStateStore state;
    late List<Map<String, dynamic>> requests;

    setUp(() async {
      database = MemoryDatabase();
      state = EngineStateStore(database);
      requests = [];
      await saveCampaignRows(
        database,
        campaignId,
        campaign: {'campaign_type': 'relationship'},
      );
      final outlines = OutlineService(
        database: database,
        mode: ProviderMode.offline,
      );
      final draft = await outlines.generate(campaignId, {
        'mode': 'guided',
        'brief': 'Reach the harbour.',
        'act_count': 1,
      });
      await outlines.review(
        campaignId,
        draft.version,
        accept: true,
        reason: 'Good.',
      );
    });

    Future<TurnTrace> play(List<String> replies) async {
      requests = [];
      var next = 0;
      final provider = DirectTurnProvider(
        store: LocalTurnStore(database, recapLabel: 'Recap'),
        sx5: Sx5Loader(sourceUrl: ''),
        outlineJudge: true,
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
      await for (final _ in provider.stream(
        trace,
        campaignId: campaignId,
        playerInput: 'I thank Edrin.',
      )) {}
      return trace;
    }

    Future<String?> beat() async =>
        outlinePosition(await state.approvedOutline(campaignId))?.beat.title;

    test('a reply with no proposals still moves beat and score', () async {
      final first = await beat();

      final trace = await play([
        story(),
        '{"beat": "completed", "needs": "warmer", "move": "warmer", '
            '"size": "large"}',
      ]);

      expect(requests, hasLength(2));
      final asked = (requests.last['messages'] as List)
          .map((message) => messageText(message as Object))
          .join('\n');
      expect(asked, contains('The gate opens.'));
      expect(asked, contains('Edrin'));
      expect(trace.judged, isTrue);
      expect((trace.judgeFilledBeat, trace.judgeFilledScore), (true, true));
      expect(trace.beatAdvanced, isTrue);
      expect(await beat(), isNot(first));
      final npc = (await state.npcState(campaignId, 'npc-c'))!;
      // A turn's climb at the steady pace (#1142).
      expect(playerScore(npc.relationships, 'Ari'), 0.0076);
    });

    test('an unreadable judge reply does not fail the turn', () async {
      final first = await beat();

      final trace = await play([story(), 'I cannot say.']);

      expect(trace.judgeFailed, isTrue);
      expect(trace.savedTurnId, isNotNull);
      expect(await beat(), first);
    });

    test('with the setting off, only the story is asked for', () async {
      await OutlineJudgeStore(database).set(campaignId, on: false);

      await play([story()]);

      expect(requests, hasLength(1));
    });
  });
}
