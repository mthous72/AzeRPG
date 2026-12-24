// Checks for NPCs (#848, phase 3 of #784): in a game master story played with
// the rules, the check decision names the NPC who makes the check, the engine
// rolls with that NPC's numbers, and the roll is shown, told to the model,
// saved and reloaded with the NPC's name. Player stories are unchanged, byte
// for byte. Tests build the story rows directly.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/device_turn_engine.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/message_text.dart';
import 'support/engine_rolls.dart';
import 'support/sse.dart';

const campaignId = 'c';
const edrinId = 'npc-c';
const maraId = 'npc-mara';
const teoId = 'npc-teo';
const cast = ['Edrin', 'Mara', 'Teo'];

String ask({String? character = 'Teo', String skill = 'Sleight of Hand'}) =>
    jsonEncode({
      'check': {
        'character': ?character,
        'kind': 'skill',
        'ability': 'dexterity',
        'skill': skill,
        'difficulty': 'moderate',
        'reason': 'The lock is old but fine.',
      },
    });

final teoState = MechanicalState.validate({
  'hit_points_current': 9,
  'hit_points_maximum': 9,
  'proficiency_bonus': 2,
  'ability_scores': {
    'strength': 8,
    'dexterity': 14,
    'constitution': 10,
    'intelligence': 10,
    'wisdom': 10,
    'charisma': 10,
  },
  'skills': {'Sleight of Hand': 4},
});

/// What the engine rolls for [decision] on [turnId] with [stats].
({NarrativeCheckRequest request, RuleCheckResult result}) rolled(
  String reply,
  String turnId,
  CheckStats stats,
) {
  final decision = parseCheckDecision(reply, cast: cast).decision!;
  final request = checkRequest(decision, stats: stats, seed: checkSeed(turnId));
  return (request: request, result: NarrativeCheckEngine().resolve(request));
}

void main() {
  group('the decision reply', () {
    test(
      'names a character of the cast, in any case, in the cast\'s spelling',
      () {
        expect(
          parseCheckDecision(
            ask(character: ' teo '),
            cast: cast,
          ).decision!.character,
          'Teo',
        );
      },
    );

    test('a missing, unknown or mistyped name leaves it null but readable', () {
      for (final reply in [
        ask(character: null),
        ask(character: 'Zed'),
        ask(character: ''),
        jsonEncode({
          'check': {
            'character': 7,
            'kind': 'ability',
            'ability': 'dexterity',
            'difficulty': 'easy',
          },
        }),
      ]) {
        final parsed = parseCheckDecision(reply, cast: cast);
        expect(parsed.readable, isTrue, reason: reply);
        expect(parsed.decision, isNotNull, reason: reply);
        expect(parsed.decision!.character, isNull, reason: reply);
      }
    });

    test('a player story ignores the field', () {
      expect(parseCheckDecision(ask()).decision!.character, isNull);
    });

    test('"no check" is still no check', () {
      expect(
        parseCheckDecision('{"check": null}', cast: cast).decision,
        isNull,
      );
    });
  });

  group('the roll', () {
    test('uses the named NPC\'s numbers, and 10s for one with no sheet', () {
      final reply = ask();
      final teo = rolled(reply, 'turn-1', CheckStats.of(teoState));
      expect(teo.request.abilityScore, 14);
      expect(teo.result.breakdown.abilityModifier, 2);
      // The skill total of 4 is the modifier and 2 more.
      expect(teo.result.breakdown.otherModifier, 2);
      final none = rolled(reply, 'turn-1', CheckStats.none);
      expect(none.request.abilityScore, 10);
      expect(none.result.breakdown.abilityModifier, 0);
      expect(none.result.breakdown.otherModifier, 0);
    });

    test('is the same die for the same turn', () {
      final a = rolled(ask(), 'turn-1', CheckStats.of(teoState));
      final b = rolled(ask(), 'turn-1', CheckStats.of(teoState));
      expect(a.result.breakdown.selectedRoll, b.result.breakdown.selectedRoll);
    });
  });

  group('the text', () {
    final result = rolled(ask(), 'turn-1', CheckStats.of(teoState)).result;
    final roll = result.breakdown;
    final line =
        'Dexterity (Sleight of Hand) check: d20 ${roll.selectedRoll}, '
        'ability +2, other +2 = ${roll.total} against 15. '
        '${roll.success ? 'Success' : 'Failure'}.';

    test('names the actor, and a player\'s text is as it was', () {
      expect(describeCheck(result), line);
      expect(describeCheck(result, actor: 'Teo'), 'Teo: $line');
      expect(describeCheck(result, actor: ''), line);
    });

    test('the prompt tells the model whose action it was', () {
      expect(
        checkResultInstruction(result),
        '[rules result]\n'
        'The engine rolled a check for this action, and its result is final.\n'
        '$line\n'
        'Narrate a ${roll.success ? 'success' : 'failure'} that fits the '
        'scene. Do not roll again, and do not change or contradict the '
        'result.',
      );
      final named = checkResultInstruction(result, actor: 'Teo');
      expect(
        named,
        contains(
          'The engine rolled a check for Teo\'s action, and its result is '
          'final.\nTeo: $line\n',
        ),
      );
    });

    test('a player story\'s decision request is unchanged', () {
      final messages = checkDecisionMessages(
        playerInput: 'slip past the guard',
      );
      expect(messages.first.content, checkDecisionInstructions);
      expect(messages.last.content, 'Player action: slip past the guard');
      expect(messages, hasLength(2));
    });

    test('a game master story\'s asks for a direction and names the cast', () {
      final messages = checkDecisionMessages(
        playerInput: 'Teo tries to pick the lock',
        gameMaster: true,
        cast: cast,
      );
      expect(messages.first.content, checkDecisionInstructionsGameMaster);
      expect(messages.first.content, isNot(contains('player')));
      expect(messages.first.content, contains('"character"'));
      expect(messages[1].content, 'Characters: Edrin, Mara, Teo');
      expect(messages.last.content, 'Direction: Teo tries to pick the lock');
    });

    test('a saved turn reloads the actor, and ignores a bad one', () {
      Map<String, dynamic> saved(Object? actor) => {
        'id': 't',
        'rules_results': [result.json],
        'outcomes': [
          {
            'kind': ruleCheckOutcomeKind,
            'payload': {'actor': ?actor},
          },
        ],
      };
      expect(TurnRecord.fromJson(saved('Teo')).checks, ['Teo: $line']);
      expect(TurnRecord.fromJson(saved(null)).checks, [line]);
      expect(TurnRecord.fromJson(saved(5)).checks, [line]);
      expect(TurnRecord.fromJson(saved('  ')).checks, [line]);
    });
  });

  group('a game master turn', () {
    late MemoryDatabase database;
    late EngineStateStore state;
    late List<Map<String, dynamic>> requests;

    Future<void> story({String style = 'rules'}) async {
      await saveCampaignRows(
        database,
        campaignId,
        campaign: {
          'story_kind': 'game_master',
          'play_style': style,
          'additional_npc_ids': [maraId, teoId],
        },
      );
      for (final (id, name) in [(maraId, 'Mara'), (teoId, 'Teo')]) {
        await database.put('characters', id, {
          'id': id,
          'name': name,
          'role': 'npc',
          'description': 'x',
        });
      }
      final row = (await database.get('campaigns', campaignId))!
        ..remove('user_character_id');
      await database.put('campaigns', campaignId, row);
    }

    DirectTurnProvider direct(List<String> replies) => DirectTurnProvider(
      store: LocalTurnStore(database, recapLabel: 'Recap'),
      sx5: Sx5Loader(sourceUrl: ''),
      narrativeChecks: true,
      openRouter: OpenRouterClient(
        keyStore: FakeKeyStore(key: 'sk-test'),
        httpClient: MockClient.streaming((request, body) async {
          requests.add(
            jsonDecode(await utf8.decoder.bind(body).join())
                as Map<String, dynamic>,
          );
          return sseResponse([
            openRouterDelta(replies[requests.length - 1]),
            openRouterDone,
          ]);
        }),
      ),
    );

    Future<(List<String>, TurnTrace)> play(
      TurnProvider provider,
      String turnId,
      String direction,
    ) async {
      final shown = <String>[];
      final trace = TurnTrace('r');
      await for (final event in provider.stream(
        trace,
        campaignId: campaignId,
        playerInput: direction,
        turnId: turnId,
      )) {
        if (event case TurnStateOutcome(:final summary)) shown.add(summary);
      }
      return (shown, trace);
    }

    String system(int request) =>
        messageText((requests[request]['messages'] as List).first as Object);

    setUp(() {
      database = MemoryDatabase();
      state = EngineStateStore(database);
      requests = [];
    });

    String narrated() => jsonEncode({
      'narration': 'Teo works the pick and the lock gives. Mara is cut.',
      'proposals': [
        {
          'type': 'mechanical_change',
          'updates': {
            'character': 'Mara',
            'change': 'damage',
            'severity': 'minor',
          },
          'reason': 'A spring blade.',
        },
      ],
    });

    test(
      '"Teo tries to pick the lock" rolls for Teo, and Mara is hurt',
      () async {
        await story();
        await state.saveMechanicalState(campaignId, teoId, teoState);
        await state.saveMechanicalState(
          campaignId,
          maraId,
          MechanicalState.validate({
            'hit_points_current': 12,
            'hit_points_maximum': 12,
          }),
        );
        const turnId = 'turn-2';
        const direction = 'Teo tries to pick the lock';
        final expected = rolled(ask(), turnId, CheckStats.of(teoState));
        final text = describeCheck(
          expected.result,
          advantage: checkAdvantageOf(
            parseCheckDecision(ask(), cast: cast).decision!,
            stats: CheckStats.of(teoState),
          ),
          actor: 'Teo',
        );
        expect(text, contains('skill bonus +2'));
        final provider = direct([ask(), narrated()]);

        final (shown, trace) = await play(provider, turnId, direction);

        // The decision asked for a direction and the cast.
        final decision = (requests[0]['messages'] as List)
            .map(messageText)
            .toList();
        expect(decision.first, startsWith(checkDecisionInstructionsGameMaster));
        // The attacks are asked for in the same request (#1081).
        expect(decision.first, contains('Characters: Edrin, Mara, Teo.'));
        expect(decision, contains('Characters: Edrin, Mara, Teo'));
        expect(decision.last, 'Direction: $direction');
        // The roll is Teo's, shown first, and told to the narration.
        expect(requests, hasLength(2));
        final hurt = harmOf(turnId);
        expect(shown, [
          text,
          'Mara takes $hurt damage (${12 - hurt}/12 hit points).',
        ]);
        expect(text, startsWith('Teo: Dexterity (Sleight of Hand) check: '));
        expect(trace.checkRolled, isTrue);
        expect(trace.checkActorUnknown, isFalse);
        expect(
          system(1),
          contains("The engine rolled a check for Teo's action"),
        );
        expect(system(1), contains(text));
        // Saved with the actor, and reloaded as shown.
        final outcomes =
            (await database.list('turns')).single['outcomes'] as List;
        final check = outcomes.firstWhere(
          (o) => (o as Map)['kind'] == ruleCheckOutcomeKind,
        ) as Map;
        expect((check['payload'] as Map)['actor'], 'Teo');
        final record = (await provider.loadTurns(campaignId)).single;
        expect(record.checks, [text]);
        // The damage for Mara applied.
        final mara = (await state.mechanicalState(campaignId, maraId))!;
        expect(mara.hitPointsCurrent, 12 - hurt);
        expect(
          (await state.mechanicalState(campaignId, teoId))!.hitPointsCurrent,
          9,
        );
      },
    );

    test('a named NPC with no sheet rolls with scores of 10', () async {
      await story();
      const turnId = 'turn-2';
      final reply = ask(character: 'edrin');
      final provider = direct([reply, narrated()]);

      final (shown, _) = await play(provider, turnId, 'Edrin forces the door');

      final expected = rolled(
        reply.replaceFirst('edrin', 'Edrin'),
        turnId,
        CheckStats.none,
      );
      expect(shown, [describeCheck(expected.result, actor: 'Edrin')]);
      expect(expected.result.breakdown.abilityModifier, 0);
    });

    test('an unknown or missing actor rolls nothing', () async {
      for (final reply in [ask(character: 'Zed'), ask(character: null)]) {
        database = MemoryDatabase();
        state = EngineStateStore(database);
        requests = [];
        await story();
        final provider = direct([reply, narrated()]);

        final (shown, trace) = await play(
          provider,
          'turn-2',
          'Someone picks it',
        );

        expect(shown, isEmpty, reason: reply);
        expect(trace.checkRolled, isFalse);
        expect(trace.checkActorUnknown, isTrue);
        expect(requests, hasLength(2));
        expect(system(1), isNot(contains('[rules result]')));
        final saved =
            (await database.list('turns')).single['outcomes'] as List?;
        expect(
          (saved ?? const []).where(
            (o) => (o as Map)['kind'] == ruleCheckOutcomeKind,
          ),
          isEmpty,
        );
      }
    });

    // The checks the turn showed, apart from death saves and damage.
    List<String> checksOf(List<String> shown) => [
      for (final text in shown)
        if (text.contains(' check: ')) text,
    ];

    MechanicalState atZero(List<String> conditions) =>
        MechanicalState.validate({
          'hit_points_current': 0,
          'hit_points_maximum': 9,
          'conditions': conditions,
        });

    test('a down NPC is not offered, and a check naming one rolls nothing '
        '(#858)', () async {
      for (final conditions in [
        ['unconscious'],
        ['unconscious', 'stable'],
        ['unconscious', 'dead'],
      ]) {
        database = MemoryDatabase();
        state = EngineStateStore(database);
        requests = [];
        await story();
        await state.saveMechanicalState(campaignId, teoId, atZero(conditions));
        final provider = direct([ask(character: 'Teo'), narrated()]);

        final (shown, trace) = await play(provider, 'turn-2', 'Teo picks it');

        expect(checksOf(shown), isEmpty, reason: '$conditions');
        expect(trace.checkRolled, isFalse);
        expect(trace.checkActorDown, isTrue);
        expect(trace.checkActorUnknown, isFalse);
        final decision = messageText(
          (requests[0]['messages'] as List).last as Object,
        );
        expect(system(0), contains('A character who is down'));
        expect(
          [
            for (final m in requests[0]['messages'] as List)
              messageText(m as Object),
          ].where((text) => text.startsWith('Characters:')),
          ['Characters: Edrin, Mara'],
          reason: decision,
        );
        expect(system(1), isNot(contains('[rules result]')));
      }
    });

    test('a living NPC is still checked beside a down one (#858)', () async {
      await story();
      await state.saveMechanicalState(
        campaignId,
        maraId,
        atZero(['unconscious']),
      );
      await state.saveMechanicalState(campaignId, teoId, teoState);
      final provider = direct([ask(character: 'Teo'), narrated()]);

      final (shown, trace) = await play(provider, 'turn-2', 'Teo picks it');

      expect(trace.checkRolled, isTrue);
      expect(trace.checkActorDown, isFalse);
      expect(checksOf(shown).single, contains('Teo'));
    });

    test('when every NPC is down no decision is asked for (#858)', () async {
      await story();
      for (final id in [edrinId, maraId, teoId]) {
        await state.saveMechanicalState(
          campaignId,
          id,
          atZero(['unconscious']),
        );
      }
      final provider = direct([narrated(), narrated(), narrated()]);

      final (shown, trace) = await play(provider, 'turn-2', 'Anyone');

      expect(checksOf(shown), isEmpty);
      expect(trace.checkRolled, isFalse);
      expect([
        for (var i = 0; i < requests.length; i++) system(i),
      ], everyElement(isNot(contains('rules referee'))));
    });

    test('a decision of no check rolls nothing and is not a miss', () async {
      await story();
      final provider = direct(['{"check": null}', narrated()]);

      final (shown, trace) = await play(provider, 'turn-2', '');

      expect(shown, isEmpty);
      expect(trace.checkActorUnknown, isFalse);
      expect(requests, hasLength(2));
    });

    test('the status line shows the NPCs who are hurt (#784)', () async {
      await story();
      final engine = DeviceTurnEngine(
        LocalTurnStore(database, recapLabel: 'Recap'),
      );
      expect(await engine.status(campaignId), isEmpty);
      await state.saveMechanicalState(
        campaignId,
        maraId,
        MechanicalState.validate({
          'hit_points_current': 7,
          'hit_points_maximum': 12,
          'conditions': ['poisoned'],
        }),
      );
      await state.saveMechanicalState(campaignId, teoId, teoState);
      expect(await engine.status(campaignId), [
        'Mara: 7/12 hit points · poisoned',
      ]);
    });

    test('a narrative game master story shows no status line', () async {
      await story(style: 'narrative');
      await state.saveMechanicalState(
        campaignId,
        maraId,
        MechanicalState.validate({
          'hit_points_current': 7,
          'hit_points_maximum': 12,
        }),
      );
      final engine = DeviceTurnEngine(
        LocalTurnStore(database, recapLabel: 'Recap'),
      );
      expect(await engine.status(campaignId), isEmpty);
    });

    test('a narrative game master story asks nothing', () async {
      await story(style: 'narrative');
      final provider = direct([narrated()]);

      final (shown, _) = await play(provider, 'turn-2', 'Teo picks the lock');

      expect(shown, isEmpty);
      expect(requests, hasLength(1));
    });
  });
}
