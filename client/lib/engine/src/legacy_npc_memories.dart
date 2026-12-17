/// Moving the memories an NPC's own state kept before schema v14 (#600)
/// into the campaign's facts.
///
/// Until then a turn's NPC memory was appended to the state's `memories`,
/// beside the campaign facts (#241). Now an NPC's memory is a memory fact
/// owned by the NPC, so the prompt, pinning, the NPC state page and every
/// copy of a campaign (backup, restore, export) read one list. The memory
/// moves as it is: its ID, visibility, importance and created time are
/// kept, and the fact is not pinned, as the memory could not be.
///
/// These work on stored rows (JSON), because an old row is read before it
/// can be validated as the current model: the database upgrade, a snapshot
/// restore and a bundle import each call them.
library;

import 'campaign_facts.dart';
import 'errors.dart';
import 'models.dart';

/// What [moveNpcMemories] made of one NPC state row.
class MovedNpcMemories {
  const MovedNpcMemories(this.npcState, this.facts);

  /// The `npc_states` row, with the memories that moved taken out of its
  /// `state`. The same row, unchanged, when nothing moved.
  final Map<String, dynamic> npcState;

  /// The `campaign_facts` rows made of the memories that moved.
  final List<Map<String, dynamic>> facts;

  bool get moved => facts.isNotEmpty;
}

/// [row], a stored `npc_states` row, with its state's `memories` moved
/// into fact rows. A memory whose ID is in [knownFactIds] (a fact row ID,
/// `<campaign>:<memory>`) is already a fact: it is taken out of the state and
/// not made again. A memory the engine cannot read stays in the state, so
/// nothing is lost; a row with no memories, or that is not an NPC state
/// row, is returned as it is.
MovedNpcMemories moveNpcMemories(
  Map<String, dynamic> row, {
  Set<String> knownFactIds = const {},
}) {
  final state = row['state'];
  final campaignId = row['campaign_id'];
  if (state is! Map<String, dynamic> ||
      campaignId is! String ||
      campaignId.isEmpty) {
    return MovedNpcMemories(row, const []);
  }
  final memories = state['memories'];
  final owner = state['character_id'];
  if (memories is! List || memories.isEmpty || owner is! String) {
    return MovedNpcMemories(row, const []);
  }
  final facts = <Map<String, dynamic>>[];
  final kept = <Object?>[];
  final seen = {...knownFactIds};
  for (final memory in memories) {
    final Memory read;
    try {
      read = Memory.validate(memory);
    } on EngineValueError {
      kept.add(memory);
      continue;
    }
    final fact = CampaignFact.memory(campaignId, owner, read);
    // A fact of that ID is already there: the memory is not made twice.
    if (seen.add(fact.rowId)) facts.add(fact.toJson());
  }
  if (kept.length == memories.length && facts.isEmpty) {
    return MovedNpcMemories(row, const []);
  }
  return MovedNpcMemories({
    ...row,
    'state': {...state, 'memories': kept},
  }, facts);
}

/// A snapshot's [state] (the engine state a snapshot keeps) with the memories
/// of its NPC states moved into its `campaign_facts`. The same map when
/// nothing moves.
Map<String, dynamic> moveNpcMemoriesInSnapshotState(
  Map<String, dynamic> state,
) {
  final npcStates = state['npc_states'];
  if (npcStates is! List) return state;
  final facts = state['campaign_facts'];
  final known = <String>{
    if (facts is List)
      for (final fact in facts)
        if (fact is Map && fact['id'] is String) fact['id'] as String,
  };
  var changed = false;
  final rows = <Object?>[];
  final added = <Map<String, dynamic>>[];
  for (final row in npcStates) {
    if (row is! Map<String, dynamic>) {
      rows.add(row);
      continue;
    }
    final moved = moveNpcMemories(row, knownFactIds: known);
    if (identical(moved.npcState, row)) {
      rows.add(row);
      continue;
    }
    changed = true;
    rows.add(moved.npcState);
    added.addAll(moved.facts);
    known.addAll([for (final fact in moved.facts) fact['id'] as String]);
  }
  if (!changed) return state;
  return {
    ...state,
    'npc_states': rows,
    if (added.isNotEmpty || facts is List)
      'campaign_facts': [if (facts is List) ...facts, ...added],
  };
}
