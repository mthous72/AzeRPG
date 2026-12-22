// One memory system (#600): the memory an `npc_state` proposal carries is
// recorded as a campaign-fact memory owned by the primary NPC, not appended
// to the NPC's own state. The turn contract no longer offers the field, so
// the model proposes a `memory` proposal; an old reply that still sends it
// is read as one.
import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

final ari = Character.validate({
  'id': 'pc',
  'name': 'Ari',
  'role': 'user',
  'description': 'A courier.',
});

final edrin = Character.validate({
  'id': 'npc',
  'name': 'Edrin',
  'role': 'npc',
  'description': 'The harbour master.',
});

Map<String, dynamic> npcUpdate(Map<String, dynamic> updates) => {
  'type': 'npc_state',
  'updates': updates,
  'reason': 'The scene.',
};

Map<String, dynamic> remember(Map<String, dynamic> updates) => {
  'type': 'memory',
  'updates': updates,
  'reason': 'It happened.',
};

Turn turn(List<Map<String, dynamic>> proposals) => Turn.validate({
  'id': 'turn-1',
  'campaign_id': 'c',
  'player_input': 'talk to Edrin',
  'narration': 'Edrin nods.',
  'proposed_updates': proposals,
});

FactChanges apply(
  List<Map<String, dynamic>> proposals, {
  List<CampaignFact> existing = const [],
  String? primaryNpcId = 'npc',
}) => applyFactProposals(
  turn(proposals),
  characters: [ari, edrin],
  primaryNpcId: primaryNpcId,
  existing: existing,
  env: TestEnv(),
);

void main() {
  group('an NPC state proposal with a memory', () {
    test('records a fact the primary NPC owns, with its visibility', () {
      final changes = apply([
        npcUpdate({
          'goals': ['Keep the gate shut'],
          'memory': {'content': 'Ari paid the toll.', 'visibility': 'player'},
        }),
        npcUpdate({
          'memory': {'content': 'The ledger is forged.'},
        }),
      ]);

      expect(changes.rejected, isEmpty);
      expect(changes.appliedIds, hasLength(2));
      final [open, hidden] = changes.recorded;
      expect(open.kind, FactKind.memory);
      expect(open.ownerId, 'npc');
      expect(open.campaignId, 'c');
      expect(open.visibility, Visibility.player);
      expect((open.record as Memory).content, 'Ari paid the toll.');
      expect((open.record as Memory).sourceTurnId, 'turn-1');
      // The visibility is the director's unless the proposal says so, as for
      // any fact.
      expect(hidden.visibility, Visibility.director);
    });

    test('has the default importance, or the proposal\'s', () {
      final changes = apply([
        npcUpdate({
          'memory': {'content': 'A plain memory.'},
        }),
        npcUpdate({
          'memory': {'content': 'A sworn oath.', 'importance': 0.95},
        }),
      ]);

      final [plain, oath] = changes.recorded;
      expect((plain.record as Memory).importance, 0.5);
      expect(plain.pinned, isFalse);
      expect((oath.record as Memory).importance, 0.95);
      // Pinned by its importance, as a memory proposal is (#487).
      expect(oath.pinned, isTrue);
    });

    test('is recorded once, even sent both ways', () {
      final changes = apply([
        npcUpdate({
          'memory': {'content': 'Ari paid the toll.', 'visibility': 'player'},
        }),
        remember({
          'character': 'Edrin',
          'content': 'ari paid the TOLL.',
          'visibility': 'player',
        }),
      ]);

      expect(changes.recorded, hasLength(1));
      expect(
        [for (final r in changes.rejected) r.problem],
        ['it is already recorded'],
      );
      // Nor is a memory the NPC already has recorded again.
      final again = apply([
        npcUpdate({
          'memory': {'content': 'Ari paid the toll.'},
        }),
      ], existing: changes.recorded);
      expect(again.recorded, isEmpty);
      expect(again.rejected, hasLength(1));
    });

    test('is not made a fact by a proposal with no memory', () {
      final changes = apply([
        npcUpdate({
          'goals': ['Wait'],
        }),
      ]);

      expect(changes.recorded, isEmpty);
      expect(changes.appliedIds, isEmpty);
      expect(changes.rejected, isEmpty);
    });

    test('is left alone in a campaign with no primary NPC', () {
      final changes = apply([
        npcUpdate({
          'memory': {'content': 'Ari paid the toll.'},
        }),
      ], primaryNpcId: null);

      expect(changes.recorded, isEmpty);
    });

    test('is not told below the story, as the NPC\'s changes are not', () {
      final changes = apply([
        npcUpdate({
          'memory': {'content': 'Ari paid the toll.', 'visibility': 'player'},
        }),
        remember({
          'character': 'Edrin',
          'content': 'Ari is kind.',
          'visibility': 'player',
        }),
      ]);

      expect(changes.recorded, hasLength(2));
      expect(changes.summaries({'pc': 'Ari', 'npc': 'Edrin'}), [
        'Edrin remembers: Ari is kind.',
      ]);
    });

    test('that cannot be read is refused', () {
      final changes = apply([
        npcUpdate({
          'memory': {'content': '', 'visibility': 'player'},
        }),
        npcUpdate({
          'memory': {'content': 'Fine.', 'surprise': true},
        }),
      ]);

      expect(changes.recorded, isEmpty);
      expect(changes.rejected, hasLength(2));
    });

    test('gets an ID and time of its own, not the model\'s', () {
      final changes = apply([
        npcUpdate({
          'memory': {
            'id': 'my-id',
            'content': 'Ari paid the toll.',
            'created_at': '1999-01-01T00:00:00Z',
          },
        }),
      ]);

      final memory = changes.recorded.single.record as Memory;
      expect(memory.id, isNot('my-id'));
      expect(memory.createdAt, isNot('1999-01-01T00:00:00Z'));
    });
  });

  group('the NPC state engine', () {
    NpcStateUpdateProposal proposal(Map<String, dynamic> updates) =>
        NpcStateUpdateProposal.validate({
          'updates': updates,
          'source': 'llm',
          'reason': 'The scene.',
          'status': 'approved',
        });

    test('keeps no memory in the state, nor in its history', () {
      final state = const NpcStateEngine().apply(
        NpcState.validate({'character_id': 'npc'}),
        proposal({
          'goals': ['Wait'],
          'memory': {'content': 'Ari paid the toll.', 'visibility': 'player'},
        }),
      );

      expect(state.memories, isEmpty);
      expect(state.goals, ['Wait']);
      expect(state.updateHistory.single.updates, {
        'goals': ['Wait'],
      });
    });

    test('still refuses a memory it cannot read', () {
      expect(
        () => const NpcStateEngine().apply(
          NpcState.validate({'character_id': 'npc'}),
          proposal({
            'memory': {'content': ''},
          }),
        ),
        throwsA(isA<InvalidInputError>()),
      );
    });
  });

  group('the turn contract', () {
    test('does not offer a memory in the NPC state fields', () {
      expect(structuredOutputContract, isNot(contains('"memory"')));
      expect(NpcStateUpdates.fieldDescriptions, isNot(contains('memory')));
    });

    test('steers the NPC\'s memories to the memory proposal', () {
      expect(campaignFactsContract, contains('"type": "memory"'));
      expect(campaignFactsContract, contains('primary NPC remembers'));
      expect(campaignFactsContract, contains('never inside an "npc_state"'));
    });

    test('asks for small named details, ahead of what to pin (#1007)', () {
      expect(
        campaignFactsContract,
        contains('${smallDetailsContract}Pin a fact only when'),
      );
    });
  });

  group('the prompt', () {
    final campaign = Campaign.validate({
      'id': 'c',
      'title': 'Ash Coast',
      'user_character_id': 'pc',
      'primary_npc_id': 'npc',
      'primary_npc_state': {
        'character_id': 'npc',
        'goals': ['Keep the gate shut'],
        // As a row saved before schema v14 holds them.
        'memories': [
          {'content': 'A memory in the state.', 'visibility': 'player'},
        ],
      },
    });

    test('has one memory section, from the facts', () {
      final facts = [
        for (var i = 1; i <= 300; i++)
          CampaignFact.memory(
            'c',
            'npc',
            Memory.validate({
              'id': '00000000-0000-4000-8000-${i.toString().padLeft(12, '0')}',
              'content': 'Memory $i.',
              'visibility': 'player',
              'created_at':
                  '2026-01-01T${(i ~/ 60).toString().padLeft(2, '0')}:'
                  '${(i % 60).toString().padLeft(2, '0')}:00Z',
            }),
          ),
      ];
      const names = {'pc': 'Ari', 'npc': 'Edrin'};
      final layers = loadCampaignContext(
        campaign: campaign,
        user: ari,
        npc: edrin,
        sx5Instructions: '',
        campaignFacts: true,
        knownFacts: knownFactsText(facts, names),
      ).assembly.layers;
      final text = [for (final layer in layers) layer.content].join('\n');

      expect(text, isNot(contains('NPC memories')));
      expect(text, isNot(contains('A memory in the state.')));
      // Under the budget of #476: the cap per kind, however many there are.
      expect(
        RegExp(r'Memory \d+\.').allMatches(text),
        hasLength(maxFactsInPrompt),
      );
      expect('Known memories:'.allMatches(text), hasLength(1));
    });
  });
}
