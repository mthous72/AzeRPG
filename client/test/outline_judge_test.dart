// The outline follows the story (#1185): a judge request after the story
// fills in the beat and the relationship score a reply left out, the engine
// still checks both, and a failed judge changes nothing.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/engine_campaign.dart';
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
import 'package:http/http.dart' as http;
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

    test('the schema holds the fields the request asks for (#1297)', () {
      const doing = (name: 'Edrin', doing: 'mending a net');
      for (final beat in [null, 'The gate opens.']) {
        for (final npc in [null, 'Edrin']) {
          for (final direction in [null, 'warmer']) {
            for (final (activity, status) in [
              (null, null),
              (doing, null),
              (null, 'partners'),
              (doing, 'partners'),
            ]) {
              final system = judgeMessages(
                playerInput: 'I wait.',
                narration: 'Nothing happens.',
                playerName: 'Ari',
                beat: beat,
                npcName: npc,
                direction: direction,
                status: status,
                activity: activity,
              ).first.content;
              final schema = judgeReplySchema(
                beat: beat,
                npcName: npc,
                direction: direction,
                status: status,
                activity: activity,
              );
              final asked = [
                for (final match in RegExp(
                  r'^- "(\w+)":',
                  multiLine: true,
                ).allMatches(system))
                  match[1],
              ];
              expect((schema['properties'] as Map).keys, asked);
              expect(schema['required'], asked);
            }
          }
        }
      }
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
      bool filledStatus,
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

    test('with a pace, a small climb above neutral is a whole one (#1142)', () {
      double filled(double from, String move) =>
          scores(
                applyJudge(
                  const [],
                  JudgeReply(move: move),
                  offeredBeatId: null,
                  playerName: 'Ari',
                  npcName: 'Edrin',
                  relationships: {'Ari': from},
                  rise: 0.01,
                ).proposals,
              )['Ari']!
              as double;

      expect(filled(0.0, 'warmer'), 0.01);
      expect(filled(0.2, 'warmer'), 0.21);
      // A fall, and the way back to neutral, are as they were.
      expect(filled(0.2, 'colder'), 0.18);
      expect(filled(-0.2, 'warmer'), -0.125);
    });

    test('knows whether a turn moved the two apart (#1306)', () {
      bool apart(List<Map<String, dynamic>> proposals, [JudgeReply? judge]) =>
          movedApart(
            proposals,
            playerName: 'Ari',
            relationships: const {'Ari': 0.2},
            judge: judge,
          );
      List<Map<String, dynamic>> score(double value) => [
        {
          'type': 'npc_state',
          'updates': {
            'relationships': {'Ari': value},
          },
        },
      ];

      expect(apart(score(0.1)), isTrue);
      expect(apart(score(0.3)), isFalse);
      expect(apart(score(0.3), const JudgeReply(move: 'colder')), isFalse);
      expect(apart(const [], const JudgeReply(move: 'colder')), isTrue);
      expect(apart(const [], const JudgeReply(move: 'warmer')), isFalse);
      expect(apart(const []), isFalse);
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

    test('never skips a beat the story reply did not (#1303)', () {
      final result = applied(
        const JudgeReply(beat: 'skipped', move: 'warmer'),
        [],
      );
      expect(
        result.proposals.where((p) => p['type'] == 'beat_transition'),
        isEmpty,
      );
      expect((result.filledBeat, result.refused), (false, false));
      // The score it gave still counts.
      expect(result.filledScore, isTrue);
    });

    test('an ending changes the status only where the reply gave none '
        '(#1422)', () {
      ({List<Map<String, dynamic>> proposals, bool filled}) ended(
        JudgeReply judge, {
        List<Map<String, dynamic>> said = const [],
        String? status = 'separated',
      }) {
        final result = applyJudge(
          said,
          judge,
          offeredBeatId: null,
          playerName: 'Ari',
          npcName: 'Edrin',
          endedStatus: status,
        );
        return (proposals: result.proposals, filled: result.filledStatus);
      }

      const over = JudgeReply(ended: true);
      expect(ended(over).proposals.single, {
        'type': 'relationship_status',
        'updates': {'status': 'separated'},
        'reason': 'The turn showed it.',
      });
      expect(ended(const JudgeReply()).filled, isFalse);
      expect(ended(over, status: null).proposals, isEmpty);
      final own = {
        'type': 'relationship_status',
        'updates': {'status': 'partners'},
        'reason': 'They made up.',
      };
      expect(ended(over, said: [own]).proposals, [own]);
      expect(JudgeReply.read('{"ended": "Yes"}')!.ended, isTrue);
      expect(JudgeReply.read('{"ended": "no"}')!.ended, isFalse);
    });

    test('knows what each kind becomes when it ends (#1422)', () {
      final ends = {
        for (final kind in RelationshipKind.values)
          for (final status in [null, ...RelationshipStatus.of(kind)])
            '$kind $status': ?endedRelationshipStatus(kind, status),
      };
      expect(ends, {
        'friendship friends': 'estranged',
        'friendship best_friends': 'estranged',
        'romance courting': 'separated',
        'romance partners': 'separated',
        'family close': 'estranged',
        'family distant': 'estranged',
        'family reconciled': 'estranged',
      });
      // The engine lets each through whatever the NPC feels.
      for (final MapEntry(:key, value: to) in ends.entries) {
        final [kind, from] = key.split(' ');
        for (final band in RelationshipBand.values) {
          expect(
            relationshipStatusProblem(kind, from: from, to: to, band: band),
            isNull,
          );
        }
      }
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

    /// Plays one turn. The request numbered [refused], from 1, is answered
    /// 400, as by a host that takes no schema.
    Future<TurnTrace> play(List<String> replies, {int? refused}) async {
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
            if (requests.length == refused) {
              return http.StreamedResponse(
                Stream.value(utf8.encode('{"error":"response_format"}')),
                400,
              );
            }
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

    group('on a beat that does not finish (#1306)', () {
      const warm = '{"beat": "in_play", "move": "warmer", "size": "small"}';
      const cold = '{"beat": "in_play", "move": "colder", "size": "small"}';

      /// Makes the active beat need [direction].
      Future<void> need(String direction) async {
        final outline = (await state.approvedOutline(campaignId))!;
        final active = outlinePosition(outline)!.beat.id;
        await state.saveOutline(
          outline.copyWith({
            'beats': [
              for (final beat in outline.beats)
                {
                  ...beat.json,
                  if (beat.id == active) 'relationship_direction': direction,
                },
            ],
          }),
        );
      }

      Future<List<bool>> passed(int turns, String judged) async => [
        for (var i = 0; i < turns; i++)
          (await play([story(), judged])).beatPassedOver,
      ];

      test('a strain nobody takes up is skipped on its fourth turn', () async {
        await need(BeatDirection.colder);
        final first = await beat();

        expect(await passed(4, warm), [false, false, false, true]);

        final outline = (await state.approvedOutline(campaignId))!;
        final left = outline.beats.firstWhere((beat) => beat.title == first);
        expect(left.status, BeatStatus.skipped);
        expect(left.transitionHistory.last.source, 'engine');
        expect(await beat(), isNot(first));
      });

      test('a strain being played goes on to its eighth turn', () async {
        await need(BeatDirection.colder);

        expect(await passed(8, cold), [
          for (var turn = 1; turn <= 8; turn++) turn == 8,
        ]);
      });

      test('a beat finished on that turn is completed', () async {
        await need(BeatDirection.colder);
        final first = await beat();
        await passed(3, warm);

        final trace = await play([
          story(),
          '{"beat": "completed", "move": "colder", "size": "small"}',
        ]);

        expect(trace.beatPassedOver, isFalse);
        final outline = (await state.approvedOutline(campaignId))!;
        expect(
          outline.beats.firstWhere((beat) => beat.title == first).status,
          BeatStatus.completed,
        );
      });

      test('it is counted with no judge, and with one that fails', () async {
        await need(BeatDirection.colder);
        await passed(2, 'I cannot say.');
        await OutlineJudgeStore(database).set(campaignId, on: false);

        expect((await play([story()])).beatPassedOver, isFalse);
        expect((await play([story()])).beatPassedOver, isTrue);
      });

      test('an undone turn is not counted', () async {
        await need(BeatDirection.colder);
        final first = await beat();
        final turns = LocalTurnStore(database, recapLabel: 'Recap');
        await passed(3, warm);
        await turns.undoLastTurn(campaignId);

        expect(await passed(1, warm), [false]);
        expect(await passed(1, warm), [true]);
        await turns.undoLastTurn(campaignId);
        expect(await beat(), first);
        expect(await passed(1, warm), [true]);
      });

      group('is brought to its point (#1454)', () {
        final cue = closingBeatInstructions('Edrin', 'Ari');

        String sent() => (requests.first['messages'] as List)
            .map((message) => messageText(message as Object))
            .join('\n');

        /// Which of the next [turns] turns, from 1, had the cue.
        Future<List<int>> cued(int turns, [String judged = warm]) async {
          final found = <int>[];
          for (var turn = 1; turn <= turns; turn++) {
            await play([story(), judged]);
            if (sent().contains(cue)) found.add(turn);
          }
          return found;
        }

        for (final direction in [BeatDirection.warmer, BeatDirection.either]) {
          test('from its sixth turn, when it needs $direction', () async {
            await need(direction);
            expect(await cued(8), [6, 7, 8]);
          });
        }

        test('and the next beat starts its own count', () async {
          await need(BeatDirection.warmer);
          await cued(8);
          expect(await cued(2), isEmpty);
        });

        test('but never a strain, even one being played', () async {
          await need(BeatDirection.colder);
          expect(await cued(8, cold), isEmpty);
        });

        test('and an undone turn is not counted', () async {
          await need(BeatDirection.warmer);
          final turns = LocalTurnStore(database, recapLabel: 'Recap');
          expect(await cued(5), isEmpty);
          await turns.undoLastTurn(campaignId);
          expect(await cued(2), [2]);
          await turns.undoLastTurn(campaignId);
          expect(await cued(1), [1]);
        });

        test('with the same cached start of the prompt', () async {
          await need(BeatDirection.warmer);
          await cued(4);
          final starts = <String>[];
          for (final expected in [isNot(contains(cue)), contains(cue)]) {
            await play([story(), warm]);
            expect(sent(), expected);
            starts.add(sent().split('[this turn]').first);
          }
          expect(starts.first, starts.last);
          expect(starts.first, hasLength(greaterThan(1000)));
        });

        test('but not in an adventure or a story of two NPCs', () async {
          await need(BeatDirection.warmer);
          final row = (await database.get('campaigns', campaignId))!;
          for (final other in [
            {'campaign_type': 'adventure'},
            {'story_kind': 'game_master', 'user_character_id': null},
          ]) {
            await database.put('campaigns', campaignId, {...row, ...other});
            for (var turn = 1; turn <= 7; turn++) {
              await play([story(), warm]);
              expect(sent(), isNot(contains('This beat has been in play')));
            }
          }
        });
      });

      test('an adventure and a story the player directs keep it', () async {
        final row = (await database.get('campaigns', campaignId))!;
        for (final other in [
          {'campaign_type': 'adventure'},
          {'story_kind': 'game_master', 'user_character_id': null},
        ]) {
          await database.put('campaigns', campaignId, {...row, ...other});
          expect(await passed(9, warm), everyElement(isFalse));
        }
      });
    });

    group('on a strain nobody has opened (#1453)', () {
      const nobody =
          '{"beat": "in_play", "move": "warmer", "size": "small", "strain": "none"}';

      String judged(
        String strain, {
        String move = 'same',
        String beat = 'in_play',
      }) =>
          '{"beat": "$beat", "move": "$move", "size": "small", "strain": "$strain"}';

      String sent(Map<String, dynamic> request, {String? role}) =>
          (request['messages'] as List)
              .where((one) => role == null || (one as Map)['role'] == role)
              .map((message) => messageText(message as Object))
              .join('\n');

      Future<OutlinePosition> position() async =>
          outlinePosition(await state.approvedOutline(campaignId))!;

      /// Whether the story was told of the strain in the last turn played.
      Future<void> expectTold(bool told, OutlinePosition at) async {
        final prompt = sent(requests.first);
        for (final text in [
          'Beat: ${at.beat.title}',
          at.beat.objective,
          at.scene.objective,
          strainBeatInstructions('Edrin'),
          relationshipBeatContract,
          beatProgressContract,
        ]) {
          expect(
            prompt,
            told ? contains(text) : isNot(contains(text)),
            reason: text,
          );
        }
        final asked = sent(requests.last);
        expect(asked, contains(at.beat.objective), reason: 'the judge is told');
        expect(
          asked,
          told ? isNot(contains('"strain"')) : contains('"strain"'),
        );
      }

      setUp(() async {
        final outline = (await state.approvedOutline(campaignId))!;
        final active = outlinePosition(outline)!.beat.id;
        await state.saveOutline(
          outline.copyWith({
            'beats': [
              for (final beat in outline.beats)
                {
                  ...beat.json,
                  if (beat.id == active)
                    'relationship_direction': BeatDirection.colder,
                },
            ],
          }),
        );
      });

      test(
        'the story is not told of it, and its scene still has a place',
        () async {
          final at = await position();
          final trace = await play([story(), nobody]);

          await expectTold(false, at);
          expect(
            sent(requests.first),
            contains('The outline plans this scene at'),
          );
          expect((trace.strainHeld, trace.strainOpened), (true, false));
        },
      );

      for (final who in ['player', 'character']) {
        test('the $who opens it, and the next turn plays it', () async {
          final at = await position();
          final trace = await play([story(), judged(who)]);
          await expectTold(false, at);
          expect((trace.strainOpened, trace.strainBy), (true, who));

          final next = await play([story(), judged('none', move: 'warmer')]);
          await expectTold(true, at);
          expect(next.strainHeld, isFalse);
        });
      }

      test(
        'the cached start of the prompt is the same, held or open',
        () async {
          final starts = <String>[];
          for (final strain in ['player', 'none']) {
            await play([story(), judged(strain)]);
            starts.add(
              sent(requests.first, role: 'system').split('[this turn]').first,
            );
          }
          expect(starts.first, starts.last);
          expect(starts.first, hasLength(greaterThan(1000)));
        },
      );

      test('a cold reply alone does not open or finish it', () async {
        final at = await position();
        final trace = await play([
          story([finish()]),
          judged('none', move: 'colder', beat: 'completed'),
        ]);
        expect(trace.strainOpened, isFalse);
        expect((await position()).beat.id, at.beat.id);

        await play([story(), nobody]);
        await expectTold(false, at);
      });

      test('without a judge, a falling score opens it', () async {
        final at = await position();
        final fall = {
          'type': 'npc_state',
          'updates': {
            'relationships': {'Ari': -0.1},
          },
          'reason': 'Hurt.',
        };
        await OutlineJudgeStore(database).set(campaignId, on: false);
        expect((await play([story()])).strainOpened, isFalse);
        expect(
          (await play([
            story([fall]),
          ])).strainOpened,
          isTrue,
        );

        await OutlineJudgeStore(database).set(campaignId, on: true);
        await play([story(), nobody]);
        await expectTold(true, at);
      });

      test('undoing the turn that opened it holds it again', () async {
        final at = await position();
        await play([story(), judged('player')]);
        await LocalTurnStore(
          database,
          recapLabel: 'Recap',
        ).undoLastTurn(campaignId);

        expect((await play([story(), nobody])).strainHeld, isTrue);
        await expectTold(false, at);
      });

      test('a quarrel in one turn opens and finishes it', () async {
        final at = await position();
        final trace = await play([
          story(),
          judged('player', move: 'colder', beat: 'completed'),
        ]);

        expect((trace.strainOpened, trace.beatAdvanced), (true, true));
        final outline = (await state.approvedOutline(campaignId))!;
        expect(
          outline.beats.firstWhere((beat) => beat.id == at.beat.id).status,
          BeatStatus.completed,
        );
      });

      test(
        'opened on its fourth turn, it is not passed over at once',
        () async {
          for (var turn = 1; turn <= 3; turn++) {
            await play([story(), nobody]);
          }
          final at = await position();
          expect(
            (await play([story(), judged('character')])).beatPassedOver,
            isFalse,
          );
          await play([story(), judged('none', move: 'colder')]);
          await expectTold(true, at);
        },
      );

      test('a hostile NPC, or a story the player directs, is told', () async {
        await state.saveNpcState(
          campaignId,
          NpcState.validate({
            'character_id': 'npc-c',
            'relationships': {'Ari': -0.6},
          }),
        );
        final at = await position();
        expect((await play([story(), nobody])).strainHeld, isFalse);
        await expectTold(true, at);

        final row = (await database.get('campaigns', campaignId))!;
        for (final other in [
          {'campaign_type': 'adventure'},
          {'story_kind': 'game_master', 'user_character_id': null},
        ]) {
          await database.put('campaigns', campaignId, {...row, ...other});
          expect((await play([story(), nobody])).strainHeld, isFalse);
          expect(sent(requests.first), contains(at.beat.objective));
        }
      });
    });

    test('asks for the judge\'s reply in a schema (#1297)', () async {
      await play([story(), '{"beat": "in_play"}']);

      final format = requests.last['response_format'] as Map;
      expect(format['type'], 'json_schema');
      final schema = (format['json_schema'] as Map)['schema'] as Map;
      expect(
        (schema['properties'] as Map).keys,
        containsAll(['beat', 'move', 'size', 'shared']),
      );
    });

    test('still judges where the schema is refused (#1297)', () async {
      final trace = await play([
        story(),
        '{"beat": "completed", "move": "warmer"}',
      ], refused: 2);

      expect(
        [for (final sent in requests.skip(1)) sent['response_format'] != null],
        [true, false],
      );
      expect(trace.judged, isTrue);
    });

    test('an unreadable judge reply does not fail the turn', () async {
      final first = await beat();

      final trace = await play([story(), 'I cannot say.']);

      expect(trace.judgeFailed, isTrue);
      expect(trace.savedTurnId, isNotNull);
      expect(await beat(), first);
    });

    group('in a friendship (#1422)', () {
      const friendship = RelationshipKind.friendship;

      Future<void> begin(String kind, String? status) async {
        final row = (await database.get('campaigns', campaignId))!;
        await database.put('campaigns', campaignId, {
          ...row,
          relationshipKindKey: kind,
        });
        await state.saveRelationshipStatus(campaignId, 'npc-c', status);
      }

      Future<String?> status() => state.relationshipStatus(campaignId, 'npc-c');

      String asked() => (requests.last['messages'] as List)
          .map((message) => messageText(message as Object))
          .join('\n');

      test('an ending the reply left out is kept, and journalled', () async {
        await begin(friendship, 'best_friends');
        final trace = await play([
          story(),
          '{"beat": "in_play", "move": "colder", "size": "large", "ended": "yes"}',
        ]);
        expect(asked(), contains('Edrin and Ari have been best friends.'));
        expect(trace.judgeFilledStatus, isTrue);
        expect(await status(), 'estranged');
        expect(
          (await state.journal(campaignId)).single.eventType,
          'relationship_status:estranged',
        );
      });

      test('a quarrel, or a judge that fails, changes nothing', () async {
        await begin(friendship, 'friends');
        for (final reply in [
          '{"beat": "in_play", "move": "colder", "size": "large", "ended": "no"}',
          'I cannot say.',
        ]) {
          final trace = await play([story(), reply]);
          expect(trace.savedTurnId, isNotNull);
          expect(await status(), 'friends');
        }
      });

      test('it is not asked where nothing can end', () async {
        for (final (kind, status) in [
          (RelationshipKind.open, null),
          (friendship, null),
          (friendship, 'strangers'),
          (friendship, 'estranged'),
          (RelationshipKind.rivalry, 'allies'),
        ]) {
          await begin(kind, status);
          await play([story(), '{"beat": "in_play", "ended": "yes"}']);
          expect(asked(), isNot(contains('"ended"')), reason: '$kind $status');
          expect(await state.relationshipStatus(campaignId, 'npc-c'), status);
        }
      });
    });

    test('with the setting off, only the story is asked for', () async {
      await OutlineJudgeStore(database).set(campaignId, on: false);

      await play([story()]);

      expect(requests, hasLength(1));
    });
  });
}
