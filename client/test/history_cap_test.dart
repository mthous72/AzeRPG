// The history lists a campaign's rows kept forever are capped (#577): a long
// campaign stores a bounded amount, and what is read from the whole history
// (the warmest band, whether the player set the relationship) gives the
// same results as with the whole history.
import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

NpcStateUpdateProposal proposal(
  Map<String, dynamic> updates, {
  String source = 'model',
  String reason = 'A turn.',
}) =>
    NpcStateUpdateProposal.validate({
      'updates': updates,
      'source': source,
      'reason': reason,
      'status': 'approved',
    });

NpcState play(NpcState state, Iterable<Map<String, dynamic>> turns) {
  const engine = NpcStateEngine();
  for (final updates in turns) {
    state = engine.apply(state, proposal(updates));
  }
  return state;
}

void main() {
  final fresh = NpcState.validate({'character_id': 'npc'});

  group('NPC update history', () {
    test('is bounded however many turns are played', () {
      final state = play(fresh, [
        for (var i = 0; i < maxUpdateHistory * 3; i++)
          {
            'goals': ['goal $i'],
          },
      ]);
      expect(state.updateHistory, hasLength(maxUpdateHistory));
      expect(state.updateHistory.last.updates['goals'], [
        'goal ${maxUpdateHistory * 3 - 1}',
      ]);
    });

    test('keeps the warmest band reached by a dropped proposal', () {
      final turns = [
        {
          'relationships': {'Ari': 0.7},
        },
        {
          'relationships': {'Ari': 0.2},
        },
        for (var i = 0; i < maxUpdateHistory + 20; i++)
          {
            'goals': ['goal $i'],
          },
      ];
      final whole = turns.sublist(0, 2);
      final milestone = play(fresh, whole);
      expect(warmestBand(milestone, 'Ari'), RelationshipBand.close);

      final state = play(fresh, turns);
      expect(state.updateHistory.length, lessThan(turns.length));
      expect(warmestBand(state, 'Ari'), RelationshipBand.close);
      // The score is now the lower one, so the band 'close' is no milestone.
      expect(
        isRelationshipMilestone(
          state,
          play(state, [
            {
              'relationships': {'Ari': 0.6},
            },
          ]),
          'Ari',
        ),
        isFalse,
      );
    });

    test('keeps a name\'s warmest band for each name', () {
      final turns = [
        {
          'relationships': {'Ari': 0.2, 'Bo': -0.4},
        },
        {
          'relationships': {'Ari': 0.1, 'Bo': 0.6},
        },
        for (var i = 0; i < maxUpdateHistory * 2; i++)
          {
            'goals': ['goal $i'],
          },
      ];
      final state = play(fresh, turns);
      expect(warmestBand(state, 'Ari'), RelationshipBand.warming);
      expect(warmestBand(state, 'Bo'), RelationshipBand.close);
    });

    test('keeps who set the relationship last, however long ago', () {
      const engine = NpcStateEngine();
      var state = setRelationshipBand(fresh, 'npc', 'Ari', 'close');
      expect(relationshipSetInstructions(state, 'Teo', 'Ari'), isNotEmpty);
      for (var i = 0; i < maxUpdateHistory * 2; i++) {
        state = engine.apply(
          state,
          proposal({
            'goals': ['goal $i'],
          }),
        );
      }
      expect(relationshipSetInstructions(state, 'Teo', 'Ari'), isNotEmpty);
      expect(warmestBand(state, 'Ari'), RelationshipBand.close);
    });

    test('the last move of a turn reads the recent proposals', () {
      var state = play(fresh, [
        {
          'relationships': {'Ari': 0.0},
        },
        for (var i = 0; i < maxUpdateHistory * 2; i++)
          {
            'goals': ['goal $i'],
          },
      ]);
      final next = proposal({
        'relationships': {'Ari': 0.3},
      });
      state = const NpcStateEngine().apply(state, next);
      final move = lastRelationshipMove(state, 'Ari', [next.id]);
      expect(move.direction, 1);
    });

    test('the history stays bounded with a name whose band keeps changing', () {
      final state = play(fresh, [
        for (var i = 0; i < maxUpdateHistory * 3; i++)
          {
            'relationships': {'Ari': i.isEven ? 0.7 : -0.7},
          },
      ]);
      // The newest ones, and one for the warmest band of the one name.
      expect(
        state.updateHistory.length,
        lessThanOrEqualTo(maxUpdateHistory + 2),
      );
      expect(warmestBand(state, 'Ari'), RelationshipBand.close);
    });
  });

  group('NPC memories', () {
    test('keep the newest and every pinned one', () {
      final state = play(fresh, [
        {
          'memory': {'content': 'pinned', 'importance': 0.95},
        },
        for (var i = 0; i < maxStoredNpcMemories + 30; i++)
          {
            'memory': {'content': 'memory $i', 'importance': 0.3},
          },
      ]);
      final memories = state.memories;
      expect(memories, hasLength(maxStoredNpcMemories));
      expect(memories.first.content, 'pinned');
      expect(memories.last.content, 'memory ${maxStoredNpcMemories + 29}');
    });
  });

  group('mechanical audit history', () {
    test('is bounded and keeps the newest', () {
      const engine = MechanicalStateEngine();
      var state = MechanicalState.validate({
        'hit_points_current': 50,
        'hit_points_maximum': 50,
      });
      for (var i = 0; i < maxAuditHistory + 40; i++) {
        state = engine.apply(
          state,
          MechanicalChange(
            i.isEven
                ? MechanicalChangeType.damage
                : MechanicalChangeType.healing,
            source: 'engine',
            amount: 1,
            reason: 'Turn $i',
          ),
        );
      }
      expect(state.auditHistory, hasLength(maxAuditHistory));
      expect(state.auditHistory.last.reason, 'Turn ${maxAuditHistory + 39}');
    });
  });

  group('capRecent', () {
    test('leaves a short list and cuts a long one to its end', () {
      expect(capRecent([1, 2, 3], 5), [1, 2, 3]);
      expect(capRecent([1, 2, 3, 4], 2), [3, 4]);
    });
  });
}
