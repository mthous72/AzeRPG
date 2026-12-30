// How the relationship is going (#289): in a relationship campaign the
// play screen says how the NPC feels about the player and how the last
// turn moved it, a turn tells the player what changed in plain words
// instead of a count, and the journal marks the turning points of the
// relationship, up and down (#1148). Nothing hidden from the player is told, and
// an adventure is as before.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/screens/journal_page.dart';
import 'package:azerpg_client/services/engine_campaign.dart';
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

const campaignId = 'c';

String reply(String narration, [List<Object?> proposals = const []]) =>
    jsonEncode({'narration': narration, 'proposals': proposals});

Map<String, dynamic> npcUpdate(Map<String, dynamic> updates) => {
  'type': 'npc_state',
  'updates': updates,
  'reason': 'The scene.',
};

/// A state whose update history set the player's score to each of
/// [scores] in turn, one proposal each, with IDs p0, p1 and so on.
NpcState history(List<double?> scores, {String player = 'Ari'}) {
  final proposals = [
    for (var i = 0; i < scores.length; i++)
      {
        'id': '00000000-0000-4000-8000-00000000000$i',
        'updates': {
          'relationships': {if (scores[i] != null) player: scores[i]},
        },
        'source': 'model',
        'reason': 'A turn.',
        'status': 'approved',
      },
  ];
  return NpcState.validate({
    'character_id': 'npc',
    'relationships': {
      if (scores.isNotEmpty && scores.last != null) player: scores.last,
    },
    'update_history': proposals,
  });
}

String pid(int i) => '00000000-0000-4000-8000-00000000000$i';

void main() {
  group('the band', () {
    test('covers the score from hostile to close', () {
      expect(RelationshipBand.of(-1), RelationshipBand.hostile);
      expect(RelationshipBand.of(-0.5), RelationshipBand.hostile);
      expect(RelationshipBand.of(-0.49), RelationshipBand.wary);
      expect(RelationshipBand.of(-0.15), RelationshipBand.wary);
      expect(RelationshipBand.of(-0.1), RelationshipBand.uncertain);
      expect(RelationshipBand.of(0), RelationshipBand.uncertain);
      expect(RelationshipBand.of(null), RelationshipBand.uncertain);
      expect(RelationshipBand.of(0.15), RelationshipBand.warming);
      expect(RelationshipBand.of(0.49), RelationshipBand.warming);
      expect(RelationshipBand.of(0.5), RelationshipBand.close);
      expect(RelationshipBand.of(1), RelationshipBand.close);
    });

    test('is read under the player name, or a stand-in for it', () {
      expect(playerScore({' ari ': 0.4}, 'Ari'), 0.4);
      expect(playerScore({'player': 0.2}, 'Ari'), 0.2);
      expect(playerScore({'You': -0.3, 'Ari': 0.1}, 'Ari'), 0.1);
      expect(playerScore({'Mara': 0.9}, 'Ari'), isNull);
      expect(playerScore(null, 'Ari'), isNull);
    });
  });

  group('what a turn changed', () {
    NpcState state({
      double? score,
      Map<String, double> emotions = const {},
      List<String> notes = const [],
    }) => NpcState.validate({
      'character_id': 'npc',
      'relationships': {'Ari': ?score},
      'emotions': emotions,
      'private_notes': notes,
    });

    test('says the NPC trusts the player more, and a new band', () {
      expect(
        relationshipChanges(
          state(score: 0.1),
          state(score: 0.3),
          'Mara',
          'Ari',
        ),
        ['Mara trusts you more.', 'Mara is now warming to you.'],
      );
      expect(
        relationshipChanges(
          state(score: 0.3),
          state(score: 0.35),
          'Mara',
          'Ari',
        ),
        ['Mara trusts you more.'],
      );
      expect(
        relationshipChanges(
          state(score: 0.3),
          state(score: -0.2),
          'Mara',
          'Ari',
        ),
        ['Mara trusts you less.', 'Mara is now wary of you.'],
      );
      expect(relationshipChanges(null, state(score: 0.6), 'Mara', 'Ari'), [
        'Mara trusts you more.',
        'Mara is now close to you.',
      ]);
    });

    test('tells memories the player may see, and never hidden ones', () {
      // An NPC's memories are the memory facts the turn recorded (#600).
      CampaignFact memory(String content, String visibility, [String? owner]) =>
          CampaignFact.memory(
            'c',
            owner ?? 'npc',
            Memory.validate({'content': content, 'visibility': visibility}),
          );
      final changes = relationshipChanges(
        state(),
        state(notes: ['Plans to leave town.']),
        'Mara',
        'Ari',
        recorded: [
          memory('What you said about the harbour.', 'player'),
          memory('She is the heir.', 'director'),
          memory('Brann saw you.', 'player', 'brann'),
        ],
      );

      expect(changes, ['Mara remembers: What you said about the harbour.']);
      expect(changes.join(), isNot(contains('heir')));
      expect(changes.join(), isNot(contains('leave town')));
      expect(changes.join(), isNot(contains('Brann')));
    });

    test('tells emotions that moved enough, with no numbers', () {
      final changes = relationshipChanges(
        state(emotions: {'hope': 0.1, 'fear': 0.5}),
        state(emotions: {'hope': 0.4, 'fear': 0.45, 'Anger': -0.3}),
        'Mara',
        'Ari',
      );

      expect(changes, ['Mara feels less anger.', 'Mara feels more hope.']);
      expect(changes.join(), isNot(matches(RegExp(r'\d'))));
    });

    test('is nothing when only hidden state changed', () {
      expect(
        relationshipChanges(
          state(score: 0.2),
          state(score: 0.2, notes: ['x']),
          'Mara',
          'Ari',
        ),
        isEmpty,
      );
    });
  });

  group('the last move', () {
    test('compares the turn with the state before it', () {
      final state = history([0.1, 0.2, 0.4]);

      final move = lastRelationshipMove(state, 'Ari', [pid(2)]);
      expect(move.before, 0.2);
      expect(move.after, 0.4);
      expect(move.direction, 1);
      expect(
        relationshipStatusLine('Mara', move),
        'Mara is warming to you (closer this turn)',
      );
    });

    test('has no direction for a turn that changed nothing', () {
      final move = lastRelationshipMove(history([0.6]), 'Ari', const []);

      expect(move.direction, 0);
      expect(relationshipStatusLine('Mara', move), 'Mara is close to you');
    });

    test('reads a cooler turn, and the first one from no score', () {
      expect(
        relationshipStatusLine(
          'Mara',
          lastRelationshipMove(history([0.3, -0.6]), 'Ari', [pid(1)]),
        ),
        'Mara is hostile toward you (more distant this turn)',
      );
      expect(
        lastRelationshipMove(history([0.3]), 'Ari', [pid(0)]).before,
        isNull,
      );
      expect(
        relationshipStatusLine('Mara', lastRelationshipMove(null, 'Ari', [])),
        'Mara is unsure about you',
      );
    });
  });

  group('a milestone', () {
    test('is the first time the relationship reaches a warmer band', () {
      expect(
        isRelationshipMilestone(history([0.1]), history([0.1, 0.2]), 'Ari'),
        isTrue,
      );
      expect(
        isRelationshipMilestone(
          history([0.2, 0.3]),
          history([0.2, 0.3, 0.6]),
          'Ari',
        ),
        isTrue,
      );
    });

    test('is not a return to a band reached before', () {
      expect(
        isRelationshipMilestone(
          history([0.3, -0.2]),
          history([0.3, -0.2, 0.3]),
          'Ari',
        ),
        isFalse,
      );
    });

    test('is not a cooler band, or a move inside one', () {
      expect(
        isRelationshipMilestone(history([0.1]), history([0.1, -0.6]), 'Ari'),
        isFalse,
      );
      expect(
        isRelationshipMilestone(history([0.2]), history([0.2, 0.3]), 'Ari'),
        isFalse,
      );
    });

    test('is marked in the journal', () {
      expect(
        JournalPage.eventLabel(JournalEventType.relationshipMilestone),
        'A milestone in the relationship',
      );
    });
  });

  group('a turning point (#1148)', () {
    const milestone = JournalEventType.relationshipMilestone;
    const setback = JournalEventType.relationshipSetback;
    const recovery = JournalEventType.relationshipRecovery;

    /// Plays [turns], each a change of the state, from [state] with [saved]:
    /// what each turn was, then the state and standing it ended with.
    (List<String?>, NpcState, RelationshipStanding?) run(
      NpcState state,
      List<NpcState Function(NpcState)> turns, {
      RelationshipStanding? saved,
    }) {
      final events = <String?>[];
      for (final turn in turns) {
        final after = turn(state);
        final (:event, :standing) = relationshipTurningPoint(
          state,
          after,
          'Ari',
          saved: saved,
        );
        events.add(event);
        state = after;
        // As it is saved and read back.
        saved = RelationshipStanding.read(
          jsonDecode(jsonEncode(standing?.toJson())),
        );
      }
      return (events, state, saved);
    }

    NpcState Function(NpcState) scored(
      double score, {
      String? id,
      String source = 'llm',
    }) =>
        (state) => const NpcStateEngine().apply(
          state,
          NpcStateUpdateProposal.validate({
            'id': ?id,
            'updates': {
              'relationships': {'Ari': score},
            },
            'source': source,
            'reason': 'A turn.',
            'status': 'approved',
          }),
        );

    final fresh = NpcState.validate({'character_id': 'npc'});

    /// What each of [scores] after the first [played] was.
    List<String?> points(List<double> scores, {int played = 0}) =>
        run(fresh, [for (final s in scores) scored(s)]).$1.sublist(played);

    test('is a fall from close to wary', () {
      expect(points([0.6, -0.3], played: 1), [setback]);
    });

    test('is each colder band on the way down', () {
      expect(points([0.6, 0.4, 0.3, 0.05, -0.25, -0.4, -0.6], played: 1), [
        setback, // warming
        null,
        setback, // uncertain
        setback, // wary
        null,
        setback, // hostile
      ]);
    });

    test('is a recovery to close, though close was reached before', () {
      expect(points([0.6, 0.3, 0.6], played: 1), [setback, recovery]);
    });

    test('is a milestone where a warmer band is new', () {
      expect(points([0.1, 0.2, 0.5]), [null, milestone, milestone]);
      expect(points([-0.3, 0.0, 0.2]), [setback, recovery, milestone]);
    });

    test('is not each step over the edge of a band', () {
      expect(points([0.5, 0.48, 0.5, 0.47, 0.51, 0.46, 0.52]), [
        milestone,
        for (var i = 0; i < 6; i++) null,
      ]);
      // It has to climb as far past the edge as it fell.
      expect(points([0.5, 0.44, 0.5, 0.56], played: 1), [
        setback,
        null,
        recovery,
      ]);
    });

    test('is not a move inside a band, or a turn without one', () {
      expect(points([0.3, 0.2], played: 1), [null]);
      final same = history([0.6]);
      expect(relationshipTurningPoint(same, same, 'Ari').event, isNull);
      expect(relationshipTurningPoint(null, null, 'Ari').event, isNull);
    });

    test('is right in a campaign whose history was cut (#577)', () {
      final hover = [
        for (var i = 0; i < maxUpdateHistory + 10; i++) i.isEven ? 0.51 : 0.52,
      ];
      final quiet = [for (final _ in hover) null];
      expect(points([0.6, 0.44, ...hover, 0.44], played: 1), [
        setback,
        ...quiet,
        null, // it never recovered, so it is no second fall
      ]);
      expect(points([0.6, 0.44, ...hover, 0.56], played: 1), [
        setback,
        ...quiet,
        recovery,
      ]);
    });

    test('is counted from an imported score with no history', () {
      final imported = NpcState.validate({
        'character_id': 'npc',
        'relationships': {'Ari': 0.7},
      });
      expect(
        run(imported, [
          for (final s in [0.47, 0.44, 0.40, 0.56]) scored(s),
        ]).$1,
        // The return is no first time: it began close.
        [null, setback, null, recovery],
      );
    });

    test('is not hidden by a source a model wrote', () {
      expect(
        run(fresh, [
          scored(0.5),
          scored(0.48, source: 'player'),
          scored(0.44),
        ]).$1,
        [milestone, null, setback],
      );
    });

    test('is not hidden by an ID a model used before', () {
      expect(
        run(fresh, [scored(0.6, id: pid(1)), scored(0.3, id: pid(1))]).$1,
        [milestone, setback],
      );
    });

    test('is counted from where the player set the relationship', () {
      final (_, close, saved) = run(fresh, [scored(0.6)]);
      final set = setRelationshipBand(
        close,
        'npc',
        'Ari',
        RelationshipBand.wary,
      );
      List<String?> then(double score) =>
          run(set, [scored(score)], saved: saved).$1;
      expect(then(-0.3), [null]);
      expect(then(-0.6), [setback]);
      expect(then(0.0), [recovery]);
    });

    test('is worked out from the score when what is saved is unreadable', () {
      expect(RelationshipStanding.read(null), isNull);
      expect(
        RelationshipStanding.read({'band': 'fond', 'warmest': 'x', 'score': 1}),
        isNull,
      );
    });

    test('is marked in the journal', () {
      expect(JournalPage.eventLabel(setback), 'A setback in the relationship');
      expect(JournalPage.eventLabel(recovery), 'The relationship is mending');
    });
  });

  group('the prompt', () {
    String system({required bool relationship}) => loadCampaignContext(
      campaign: Campaign.validate({
        'id': campaignId,
        'title': 'Quiet Street',
        'user_character_id': 'u',
        'primary_npc_id': 'n',
      }),
      user: Character.validate({'id': 'u', 'name': 'Ari', 'role': 'user'}),
      npc: Character.validate({'id': 'n', 'name': 'Mara', 'role': 'npc'}),
      sx5Instructions: 'SX-5',
      relationship: relationship,
    ).turnPrompt('hello').messages.first.content;

    test('tells the model where to keep how the NPC feels', () {
      expect(
        system(relationship: true),
        contains(relationshipScoreContract('Mara', 'Ari')),
      );
      expect(system(relationship: true), contains('under the name "Ari"'));
    });

    test('of an adventure is as before', () {
      expect(system(relationship: false), isNot(contains('under the name')));
    });
  });

  group('a direct turn', () {
    late MemoryDatabase database;
    late LocalTurnStore store;
    late EngineStateStore state;

    setUp(() async {
      database = MemoryDatabase();
      store = LocalTurnStore(database, recapLabel: 'Recap');
      state = EngineStateStore(database);
    });

    Future<void> campaign(String type) => saveCampaignRows(
      database,
      campaignId,
      campaign: {campaignTypeKey: type, playStyleKey: PlayStyle.narrative},
    );

    // One warm turn climbs only a little above neutral (#1142), so the
    // score starts just under "warming".
    Future<void> nearlyWarming() => state.saveNpcState(
      campaignId,
      NpcState.validate({
        'character_id': 'npc-$campaignId',
        'relationships': {'Ari': 0.145},
      }),
    );

    DirectTurnProvider direct(List<String> replies) {
      var next = 0;
      return DirectTurnProvider(
        store: store,
        sx5: Sx5Loader(sourceUrl: ''),
        openRouter: OpenRouterClient(
          keyStore: FakeKeyStore(key: 'sk-test'),
          httpClient: MockClient.streaming((request, body) async {
            await body.drain<void>();
            return sseResponse([
              openRouterDelta(replies[next++]),
              openRouterDone,
            ]);
          }),
        ),
      );
    }

    Future<List<String>> play(TurnProvider provider, String turnId) async {
      final outcomes = <String>[];
      await for (final event in provider.stream(
        TurnTrace('r'),
        campaignId: campaignId,
        playerInput: 'talk',
        turnId: turnId,
      )) {
        if (event case TurnStateOutcome(:final summary)) outcomes.add(summary);
      }
      return outcomes;
    }

    final warmer = npcUpdate({
      'relationships': {'Ari': 0.3},
      'memory': {'content': 'You fixed her fence.', 'visibility': 'player'},
      'private_notes': ['She is hiding a letter.'],
    });

    test('in a relationship campaign lists no NPC changes (#479)', () async {
      await campaign(CampaignType.relationship);
      await nearlyWarming();
      final provider = direct([
        reply('Edrin smiles.', [warmer]),
      ]);

      final outcomes = await play(provider, 't1');

      // The story shows the change; the status line tracks it.
      expect(outcomes, isEmpty);
      expect(await provider.loadStatus(campaignId), [
        'Edrin is warming to you (closer this turn)',
      ]);
      final entry = (await state.journal(campaignId)).single;
      expect(entry.eventType, JournalEventType.relationshipMilestone);
    });

    test('journals a setback and then a recovery (#1148)', () async {
      await campaign(CampaignType.relationship);
      await state.saveNpcState(
        campaignId,
        NpcState.validate({
          'character_id': 'npc-$campaignId',
          'relationships': {'Ari': -0.42},
        }),
      );
      Object score(double score) => npcUpdate({
        'relationships': {'Ari': score},
      });
      final provider = direct([
        reply('Edrin slams the door.', [score(-0.56)]),
        reply('Edrin listens.', [score(-0.42)]),
      ]);
      await play(provider, 't1');
      await play(provider, 't2');

      expect(
        {
          for (final entry in await state.journal(campaignId))
            entry.turnId: entry.eventType,
        },
        {
          't1': JournalEventType.relationshipSetback,
          't2': JournalEventType.relationshipRecovery,
        },
      );

      // Undo puts back where the journal had it, beside the state.
      Future<String?> band() async => (await state.relationshipStanding(
        campaignId,
        'npc-$campaignId',
      ))?.band;
      expect(await band(), RelationshipBand.wary);
      expect(await provider.undoLastTurn(campaignId), isNotNull);
      expect(await band(), RelationshipBand.hostile);
    });

    test('shows the relationship with no move after a quiet turn', () async {
      await campaign(CampaignType.relationship);
      await nearlyWarming();
      final provider = direct([
        reply('Edrin smiles.', [warmer]),
        reply('Time passes.'),
      ]);
      await play(provider, 't1');

      final outcomes = await play(provider, 't2');

      expect(outcomes, isEmpty);
      expect(await provider.loadStatus(campaignId), [
        'Edrin is warming to you',
      ]);
      final entries = await state.journal(campaignId);
      expect(entries.last.eventType, JournalEventType.narrative);
    });

    test(
      'in a relationship campaign shows the relationship before any turn',
      () async {
        await campaign(CampaignType.relationship);

        expect(await direct(const []).loadStatus(campaignId), [
          'Edrin is unsure about you',
        ]);
      },
    );

    test('in an adventure is as before', () async {
      await campaign(CampaignType.adventure);
      final provider = direct([
        reply('Edrin smiles.', [warmer]),
      ]);

      final outcomes = await play(provider, 't1');

      expect(outcomes, ['Applied state updates: 1']);
      expect(await provider.loadStatus(campaignId), isEmpty);
      final entry = (await state.journal(campaignId)).single;
      expect(entry.eventType, JournalEventType.stateUpdate);
    });
  });

  testWidgets('the play screen shows the relationship line', (tester) async {
    final provider = FakeTurnProvider()
      ..status = ['Edrin is warming to you (closer this turn)'];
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

    expect(
      find.text('Edrin is warming to you (closer this turn)'),
      findsOneWidget,
    );
    // No numbers, apart from the session's cost.
    final numbers = find.textContaining(RegExp(r'\d'));
    final cost = find.descendant(
      of: find.byKey(const Key('session-cost')),
      matching: numbers,
    );
    expect(numbers.evaluate().length, cost.evaluate().length);
  });
}
