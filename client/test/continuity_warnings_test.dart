// Continuity warnings (#243): the engine notes where a turn contradicts
// what the campaign has established, the model may report others, and the
// warnings are saved with the turn and shown after its narration without
// blocking play.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';
import 'support/engine_rolls.dart';
import 'support/message_text.dart';

const campaignId = 'c';
const userId = 'user-c';
const npcId = 'npc-c';

Map<String, dynamic> warning(Object? problem) => {
  'type': 'continuity_warning',
  'updates': {'problem': problem},
  'reason': 'The player has no rope.',
};

Map<String, dynamic> change(
  String character,
  String type, {
  int? amount,
  String? severity,
  String? condition,
}) => {
  'type': 'mechanical_change',
  'updates': {
    'character': character,
    'change': type,
    'amount': ?amount,
    'severity': ?severity,
    'condition': ?condition,
  },
  'reason': 'The story says so.',
};

String reply(String narration, [List<Object?> proposals = const []]) =>
    jsonEncode({'narration': narration, 'proposals': proposals});

MechanicalState hp(
  int current,
  int maximum, {
  List<String> conditions = const [],
}) => MechanicalState.validate({
  'hit_points_current': current,
  'hit_points_maximum': maximum,
  'conditions': conditions,
});

Turn turnWith(List<Map<String, dynamic>> proposals) => Turn.validate({
  'campaign_id': campaignId,
  'player_input': 'climb',
  'narration': 'You climb.',
  'proposed_updates': proposals,
});

MechanicalCharacter ari(MechanicalState state) =>
    MechanicalCharacter(characterId: userId, name: 'Ari', state: state);

MechanicalCharacter edrin(MechanicalState state) =>
    MechanicalCharacter(characterId: npcId, name: 'Edrin', state: state);

void main() {
  group('engine', () {
    MechanicalResult mechanics(Turn turn, {MechanicalState? player}) =>
        applyMechanicalProposals(turn, {
          MechanicalTarget.player: ari(player ?? hp(10, 10)),
          MechanicalTarget.npc: edrin(hp(8, 8)),
        });

    test('a turn with nothing to note has no warnings', () {
      final turn = turnWith(const []);

      final result = continuityWarnings(
        turn,
        player: ari(hp(10, 10)),
        mechanics: null,
      );

      expect(result.warnings, isEmpty);
      expect(result.rejected, isEmpty);
    });

    test('a player the turn takes to 0 hit points is noted (#567)', () {
      final turn = turnWith([change('player', 'damage', amount: 12)]);

      final result = continuityWarnings(
        turn,
        player: ari(hp(5, 10)),
        mechanics: mechanics(turn, player: hp(5, 10)),
      );

      expect(result.warnings, [
        const ContinuityWarning(
          'Ari is at 0 hit points and dying.',
          source: WarningSource.engine,
        ),
      ]);
    });

    test('a player who stays at 0 hit points is not noted again (#567)', () {
      final down = hp(0, 10, conditions: ['unconscious']);
      final idle = turnWith(const []);
      final hurt = turnWith([change('player', 'damage', amount: 3)]);

      expect(continuityWarnings(idle, player: ari(down)).warnings, isEmpty);
      expect(
        continuityWarnings(
          hurt,
          player: ari(down),
          mechanics: mechanics(hurt, player: down),
        ).warnings,
        isEmpty,
      );
    });

    test('an NPC taken to 0 hit points is not noted', () {
      final turn = turnWith([change('npc', 'damage', amount: 20)]);

      final applied = mechanics(turn);

      expect(applied.characters['npc']!.state.conditions, ['unconscious']);
      expect(
        continuityWarnings(
          turn,
          player: ari(hp(10, 10)),
          mechanics: applied,
        ).warnings,
        isEmpty,
      );
    });

    test('a player healed in the same turn is not noted', () {
      final turn = turnWith([change('player', 'healing', amount: 3)]);

      final result = continuityWarnings(
        turn,
        player: ari(hp(0, 10)),
        mechanics: mechanics(turn, player: hp(0, 10)),
      );

      expect(result.warnings, isEmpty);
    });

    test('a player with no hit points recorded is not noted', () {
      final result = continuityWarnings(
        turnWith(const []),
        player: ari(MechanicalState.validate(const {})),
      );

      expect(result.warnings, isEmpty);
    });

    test('removing a condition a character does not have is noted', () {
      final turn = turnWith([
        change('npc', 'condition_removed', condition: 'Poisoned'),
        change('player', 'condition_added', condition: 'prone'),
      ]);

      final applied = mechanics(turn);
      final result = continuityWarnings(
        turn,
        player: ari(hp(10, 10)),
        mechanics: applied,
      );

      expect(applied.missingConditions, [
        (target: MechanicalTarget.npc, condition: 'poisoned'),
      ]);
      expect(result.warnings, [
        const ContinuityWarning(
          'The story said Edrin is no longer poisoned, '
          'but Edrin was not poisoned.',
          source: WarningSource.engine,
        ),
      ]);
    });

    test('the model\'s warnings are kept, trimmed', () {
      final result = continuityWarnings(
        turnWith([
          warning('  Ari has no rope to climb with. '),
          {
            'type': 'npc_state',
            'updates': {
              'goals': ['Wait'],
            },
          },
        ]),
      );

      expect(result.warnings, [
        const ContinuityWarning(
          'Ari has no rope to climb with.',
          source: WarningSource.model,
        ),
      ]);
      expect(result.rejected, isEmpty);
    });

    test('a warning the engine cannot use is refused', () {
      final proposals = [
        warning(''),
        warning('   '),
        warning('x' * (maxWarningLength + 1)),
        warning(7),
        {
          ...warning('Ari is in two places.'),
          'updates': {'problem': 'Ari is in two places.', 'severity': 'high'},
        },
        {...warning('none'), 'updates': <String, dynamic>{}},
        warning('Ari has no rope.'),
        warning('ari has no rope.'),
      ];

      final result = continuityWarnings(turnWith(proposals));

      expect(
        [for (final warning in result.warnings) warning.message],
        ['Ari has no rope.'],
      );
      expect(result.rejected, hasLength(proposals.length - 1));
      for (final rejected in result.rejected) {
        expect(rejected.problem, isNotEmpty);
      }
    });

    test('the model reports at most a few a turn', () {
      final result = continuityWarnings(
        turnWith([
          for (var i = 0; i < maxModelWarnings + 2; i++) warning('Problem $i.'),
        ]),
      );

      expect(result.warnings, hasLength(maxModelWarnings));
      expect(result.rejected, hasLength(2));
    });

    test('a warning is saved as an outcome that changes nothing', () {
      final outcome = const ContinuityWarning(
        'Ari has no rope.',
        source: WarningSource.model,
      ).outcome();

      expect(outcome.kind, continuityOutcomeKind);
      expect(outcome.authoritative, isFalse);
      expect(outcome.payload, {
        'message': 'Ari has no rope.',
        'source': 'model',
      });
    });

    test('saved warnings are read back, skipping what cannot be read', () {
      expect(
        savedWarnings([
          {
            'kind': continuityOutcomeKind,
            'payload': {'message': 'Ari has no rope.'},
          },
          {
            'kind': 'check',
            'payload': {'message': 'Not a warning.'},
          },
          {'kind': continuityOutcomeKind, 'payload': 'damaged'},
          {
            'kind': continuityOutcomeKind,
            'payload': {'message': '  '},
          },
          'damaged',
        ]),
        ['Ari has no rope.'],
      );
      expect(savedWarnings(null), isEmpty);
      expect(savedWarnings('x'), isEmpty);
    });

    test('the instructions describe the warning proposal', () {
      expect(continuityContract, contains('"type": "continuity_warning"'));
    });

    test('the instructions leave the 0 hit points warning to the engine', () {
      // The engine warns once on the fall (#567); asking the model to
      // report a character at 0 hit points acting would repeat it (#659).
      expect(continuityContract, isNot(contains('hit points')));
      expect(continuityContract, contains('an unconscious character acting'));
      expect(continuityContract, contains('an item a character does not have'));
      expect(continuityContract, contains('a known world fact'));
      expect(narrativeContinuityContract, isNot(contains('hit points')));
    });
  });

  group('a direct turn', () {
    late MemoryDatabase database;
    late LocalTurnStore store;
    late EngineStateStore state;
    late List<Map<String, dynamic>> requests;

    setUp(() async {
      database = MemoryDatabase();
      store = LocalTurnStore(database, recapLabel: 'Recap');
      state = EngineStateStore(database);
      requests = [];
      await saveCampaignRows(database, campaignId);
    });

    DirectTurnProvider direct(List<String> replies, {bool checks = false}) {
      var next = 0;
      return DirectTurnProvider(
        store: store,
        sx5: Sx5Loader(sourceUrl: ''),
        narrativeChecks: checks,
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
    }

    Future<(List<String>, TurnTrace)> play(
      TurnProvider provider,
      String input, {
      String turnId = 't1',
    }) async {
      final trace = TurnTrace('r');
      final outcomes = <String>[];
      await for (final event in provider.stream(
        trace,
        campaignId: campaignId,
        playerInput: input,
        turnId: turnId,
      )) {
        if (event case TurnStateOutcome(:final summary)) outcomes.add(summary);
      }
      return (outcomes, trace);
    }

    String system(int request) =>
        messageText((requests[request]['messages'] as List).first);

    test('asks the model to report contradictions', () async {
      await play(direct([reply('You wait.')]), 'wait');

      expect(system(0), contains(continuityContract));
    });

    test('saves the warnings with the turn and does not block it', () async {
      await state.saveMechanicalState(campaignId, userId, hp(5, 12));
      final provider = direct([
        reply('You cannot find a rope.', [
          warning('Ari has no rope to climb with.'),
          warning(''),
          change('npc', 'condition_removed', condition: 'blinded'),
          change('player', 'damage', severity: 'serious'),
        ]),
      ]);

      final (_, trace) = await play(provider, 'climb the rope');

      final turns = await provider.loadTurns(campaignId);
      expect(turns.single.narration, 'You cannot find a rope.');
      expect(turns.single.warnings, [
        'Ari is at 0 hit points and dying.',
        'The story said Edrin is no longer blinded, '
            'but Edrin was not blinded.',
        'Ari has no rope to climb with.',
      ]);
      expect(trace.continuityWarnings, 3);
      expect(trace.continuityWarningsRejected, 1);
      final outcomes =
          database.tables['turns']!.values.single['outcomes'] as List<dynamic>;
      expect([
        for (final outcome in outcomes) (outcome as Map)['authoritative'],
      ], everyElement(isFalse));
      // A warning is not a state update: only the damage is.
      expect(
        database.tables['turns']!.values.single['applied_update_ids'],
        hasLength(1),
      );
    });

    test('a refused change is shown and saved as a warning (#917)', () async {
      final provider = direct([
        reply('Ari tosses the lantern to Edrin.', [
          {
            'type': 'mechanical_change',
            'updates': {
              'character': 'player',
              'change': 'item_lost',
              'item': 'Moonlit Lantern',
            },
            'reason': 'Ari gave it away.',
          },
        ]),
      ]);

      final (_, trace) = await play(provider, 'toss the lantern');

      final turns = await provider.loadTurns(campaignId);
      expect(turns.single.warnings, [
        'The story took an item from Ari, but the engine did not apply it: '
            'the character does not have it.',
      ]);
      expect(trace.continuityWarnings, 1);
      expect(trace.mechanicalRejected, 1);
    });

    test('a fall to 0 warns once, and healing wakes the player (#567)', () async {
      await state.saveMechanicalState(campaignId, userId, hp(5, 12));
      final provider = direct([
        reply('The bolt strikes you down.', [
          change('player', 'damage', severity: 'serious'),
        ]),
        reply('You lie still.'),
        reply('You lie still.', [
          change('player', 'damage', severity: 'minor'),
        ]),
        reply('Edrin bandages you and you wake.', [
          change('player', 'healing'),
          change('player', 'condition_removed', condition: 'Unconscious'),
        ]),
      ]);

      final (fall, _) = await play(provider, 'charge');
      // Ari is dying (#568): turn t2's death save rolls 5, a failure; t3's
      // rolls 13, a success, and its damage at 0 is a second failure.
      final (second, _) = await play(provider, 'get up', turnId: 't2');
      final (third, _) = await play(provider, 'get up', turnId: 't3');
      expect(second, ['Death save: 5, a failure (0 successes, 1 failure).']);
      expect(third, [
        'Death save: 13, a success (1 success, 1 failure).',
        'Ari takes ${harmOf('t3')} damage while dying: a failed death save (2 failures).',
      ]);
      final ari = (await state.mechanicalState(campaignId, userId))!;
      expect(ari.hitPointsCurrent, 0);
      expect(ari.conditions, ['unconscious']);
      expect((ari.deathSaveSuccesses, ari.deathSaveFailures), (1, 2));
      expect(
        await provider.loadStatus(campaignId),
        contains('Ari: 0/12 hit points · unconscious'),
      );
      expect(
        fall,
        contains(
          'Ari takes ${harmOf('t1', severity: 'serious')} damage and falls unconscious '
          '(0/12 hit points), dying.',
        ),
      );
      final turns = await provider.loadTurns(campaignId);
      expect(
        [for (final turn in turns) turn.warnings],
        [
          ['Ari is at 0 hit points and dying.'],
          isEmpty,
          isEmpty,
        ],
      );

      // Turn t5's save rolls 12, a success; then the healing wakes Ari.
      final (woke, _) = await play(provider, 'wake', turnId: 't5');

      final healing = healingOf('t5');
      expect(woke, [
        'Death save: 12, a success (2 successes, 2 failures).',
        'Ari recovers $healing hit points ($healing/12) and is no longer unconscious.',
      ]);
      final healed = (await state.mechanicalState(campaignId, userId))!;
      expect(healed.hitPointsCurrent, healing);
      expect(healed.conditions, isEmpty);
      expect(healed.deathSaveFailures, isNull);
      // The model's own removal is not a contradiction.
      expect((await provider.loadTurns(campaignId)).last.warnings, isEmpty);

      // Undo of the healing brings the condition back with the hit points.
      await database.restoreCampaignTo(campaignId, 3);
      final restored = (await state.mechanicalState(campaignId, userId))!;
      expect(restored.hitPointsCurrent, 0);
      expect(restored.conditions, ['unconscious']);
    });

    test('keeps a check\'s outcomes beside the warnings', () async {
      final provider = direct([
        '{"check": {"kind": "ability", "ability": "strength", '
            '"difficulty": "easy"}}',
        reply('You heave.', [warning('Ari already broke the door.')]),
      ], checks: true);

      await play(provider, 'break the door');

      final turn = (await provider.loadTurns(campaignId)).single;
      expect(turn.checks, hasLength(1));
      expect(turn.warnings, ['Ari already broke the door.']);
      final kinds = [
        for (final outcome
            in database.tables['turns']!.values.single['outcomes']
                as List<dynamic>)
          (outcome as Map)['kind'],
      ];
      expect(kinds, contains(continuityOutcomeKind));
      expect(kinds.where((kind) => kind != continuityOutcomeKind), isNotEmpty);
    });

    test('a turn with nothing to note saves no outcomes', () async {
      final (_, trace) = await play(direct([reply('You wait.')]), 'wait');

      expect(
        database.tables['turns']!.values.single.containsKey('outcomes'),
        isFalse,
      );
      expect(trace.continuityWarnings, 0);
    });
  });

  group('conversation screen', () {
    testWidgets('shows a warning after the narration it belongs to', (
      tester,
    ) async {
      final provider = FakeTurnProvider(
        turns: [
          const TurnRecord(
            id: 't1',
            playerInput: 'climb the rope',
            narration: 'You cannot find a rope.',
            warnings: ['Ari has no rope to climb with.'],
          ),
          const TurnRecord(id: 't2', playerInput: 'look', narration: 'Dark.'),
        ],
      );
      await tester.pumpWidget(
        MaterialApp(
          home: ConversationPage(
            campaignId: 'campaign',
            cache: SecureStorageCacheStore(MemoryStorage()),
            streamClient: provider.client,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('continuity-warning')), findsOneWidget);
      expect(find.byIcon(Icons.warning_amber_outlined), findsOneWidget);
      final narration = tester.getTopLeft(find.text('You cannot find a rope.'));
      final shown = tester.getTopLeft(
        find.text('Ari has no rope to climb with.'),
      );
      final next = tester.getTopLeft(find.text('look'));
      expect(narration.dy, lessThan(shown.dy));
      expect(shown.dy, lessThan(next.dy));
      // Play goes on.
      expect(find.byType(TextField), findsOneWidget);
    });

    test('a cached warning keeps its kind', () {
      const message = ConversationMessage(
        text: 'Ari has no rope.',
        isPlayer: false,
        isWarning: true,
      );

      final read = ConversationMessage.fromJson(message.toJson());

      expect(read.isWarning, isTrue);
      expect(read.isCheck, isFalse);
      expect(
        const ConversationMessage(
          text: 'x',
          isPlayer: true,
        ).toJson().containsKey('warning'),
        isFalse,
      );
    });
  });
}
