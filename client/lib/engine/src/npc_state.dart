/// Applying an approved proposal to an NPC's state: a port of
/// `backend/app/engine/npc_state.py`.
library;

import 'errors.dart';
import 'history_cap.dart';
import 'models.dart';
import 'schema.dart';

/// One readable line for every problem in an NPC update.
String _describe(ValidationError error) {
  final problems = [
    for (final issue in error.issues)
      if (issue.type == 'extra_forbidden')
        'unsupported NPC update field: ${_field(issue)}'
      else
        '${_field(issue)}: ${issue.msg}',
  ];
  return 'invalid NPC update: ${problems.join('; ')}';
}

String _field(ValidationIssue issue) =>
    issue.loc.isEmpty ? 'updates' : issue.loc.join('.');

class NpcStateEngine {
  const NpcStateEngine({this.env = const EngineEnv()});

  final EngineEnv env;

  /// [state] with an approved proposal's updates applied and recorded.
  ///
  /// Throws an [InvalidInputError] when the proposal is not approved or its
  /// updates are not valid [NpcStateUpdates].
  NpcState apply(NpcState state, NpcStateUpdateProposal proposal) {
    if (proposal.status != NpcProposalStatus.approved) {
      throw const InvalidInputError(
          'NPC proposal must be approved before application');
    }
    final NpcStateUpdates updates;
    try {
      updates = NpcStateUpdates.validate(proposal.updates, env);
    } on ValidationError catch (error) {
      throw InvalidInputError(_describe(error));
    }
    // Every field but memory replaces the state field of the same name.
    final values = <String, dynamic>{
      ...state.json,
      for (final entry in updates.json.entries)
        if (entry.value != null && entry.key != 'memory')
          entry.key: entry.value,
    };
    final memory = updates.json['memory'];
    // The stored lists are capped (#577), so a long campaign's row stays
    // bounded; rows saved before the caps are cut on their next update.
    values['memories'] = capMemories([
      ...state.json['memories'] as List,
      if (memory != null) memory,
    ]);
    values['update_history'] = capUpdateHistory([
      ...state.json['update_history'] as List,
      proposal.json,
    ]);
    return NpcState.validate(values, env);
  }
}
