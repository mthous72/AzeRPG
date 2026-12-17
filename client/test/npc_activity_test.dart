// What an NPC is doing and pursuing (#836).
import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/npc_state/npc_state_service.dart';
import 'package:flutter_test/flutter_test.dart';

const _id = '00000000-0000-4000-8000-000000000003';

NpcStateUpdateProposal _proposal(Map<String, dynamic> updates) =>
    NpcStateUpdateProposal.validate({
      'updates': updates,
      'source': 'llm',
      'reason': 'the scene',
      'status': NpcProposalStatus.approved,
    });

NpcState _apply(NpcState state, Map<String, dynamic> updates) =>
    const NpcStateEngine().apply(state, _proposal(updates));

void main() {
  final empty = NpcState.validate({'character_id': _id});

  group('NPC state fields (#836)', () {
    test('an old state has neither field, and its JSON is unchanged', () {
      expect(empty.currentActivity, isNull);
      expect(empty.pursuit, isNull);
      expect(empty.json.containsKey('current_activity'), isFalse);
      expect(empty.json.containsKey('pursuit'), isFalse);
      // Round trip of a stored state without them.
      expect(NpcState.validate(empty.json).json, empty.json);
    });

    test('an update sets both, replacing the old value', () {
      final one = _apply(empty, {
        'current_activity': 'mending a net',
        'pursuit': 'to keep the letter safe',
      });
      expect(one.currentActivity, 'mending a net');
      expect(one.pursuit, 'to keep the letter safe');
      final two = _apply(one, {'current_activity': 'closing the shutters'});
      expect(two.currentActivity, 'closing the shutters');
      expect(two.pursuit, 'to keep the letter safe');
    });

    test('an empty string clears a field and leaves the key out', () {
      final set = _apply(empty, {'current_activity': 'mending a net'});
      final cleared = _apply(set, {'current_activity': ''});
      expect(cleared.currentActivity, isNull);
      expect(cleared.json.containsKey('current_activity'), isFalse);
    });

    test('a line over the cap, or a null, is refused whole', () {
      expect(
        () => _apply(empty, {
          'current_activity': 'x' * (maxNpcActivityLength + 1),
        }),
        throwsA(isA<Object>()),
      );
      expect(() => _apply(empty, {'pursuit': null}), throwsA(isA<Object>()));
      expect(
        _apply(empty, {'pursuit': 'x' * maxNpcActivityLength}).pursuit,
        hasLength(maxNpcActivityLength),
      );
    });

    test('the other fields still work beside them', () {
      final next = _apply(empty, {
        'goals': ['Keep the gate shut'],
        'pursuit': 'the gate key',
      });
      expect(next.goals, ['Keep the gate shut']);
      expect(next.pursuit, 'the gate key');
    });
  });

  group('the prompt (#836)', () {
    LoadedCampaignContext load(NpcState? state, {bool npcActivity = true}) {
      final campaign = Campaign.validate({
        'title': 'T',
        'premise': 'P',
        'user_character_id': 'u',
        'primary_npc_id': 'n',
        if (state != null) 'primary_npc_state': state.json,
      });
      return loadCampaignContext(
        campaign: campaign,
        user: Character.validate({
          'id': 'u',
          'name': 'Mara',
          'role': CharacterRole.user,
        }),
        npc: Character.validate({
          'id': 'n',
          'name': 'Edrin',
          'role': CharacterRole.npc,
        }),
        sx5Instructions: 'SX-5',
        npcActivity: npcActivity,
      );
    }

    test('the character layer lists them only when set', () {
      final plain = load(empty).assembly.contextText;
      expect(plain, isNot(contains('NPC current activity')));
      expect(plain, isNot(contains('NPC current pursuit')));
      final set = load(
        _apply(empty, {
          'current_activity': 'mending a net',
          'pursuit': 'the gate key',
        }),
      ).assembly.contextText;
      expect(set, contains('NPC current activity: mending a net'));
      expect(set, contains('NPC current pursuit: the gate key'));
    });

    test('the contract is in the fixed text, off unless asked for', () {
      final on = load(empty).assembly;
      expect(on.fixedText, contains(npcActivityContract));
      expect(on.fixedText, contains('carries on with that activity'));
      expect(
        load(empty, npcActivity: false).assembly.text,
        isNot(contains('current_activity')),
      );
    });
  });

  group('the NPC state view (#836)', () {
    test('shows both, and a state with only them is not empty', () {
      final state = _apply(empty, {
        'current_activity': 'mending a net',
        'pursuit': 'the gate key',
      });
      final view = NpcStateView.of('Edrin', state);
      expect(view.currentActivity, 'mending a net');
      expect(view.pursuit, 'the gate key');
      expect(view.isEmpty, isFalse);
      expect(NpcStateView.of('Edrin', empty).isEmpty, isTrue);
    });
  });
}
