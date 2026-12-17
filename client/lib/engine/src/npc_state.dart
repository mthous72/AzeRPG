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

/// [proposal] (JSON) without the memory of its updates, which is recorded
/// as a campaign fact and not kept twice (#600).
Map<String, dynamic> _withoutMemory(Map<String, dynamic> proposal) {
  final updates = proposal['updates'];
  if (updates is! Map || !updates.containsKey('memory')) return proposal;
  return {
    ...proposal,
    'updates': {
      for (final entry in updates.entries)
        if (entry.key != 'memory') entry.key: entry.value,
    },
  };
}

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
        'NPC proposal must be approved before application',
      );
    }
    final NpcStateUpdates updates;
    try {
      updates = NpcStateUpdates.validate(proposal.updates, env);
    } on ValidationError catch (error) {
      throw InvalidInputError(_describe(error));
    }
    // Every field but memory replaces the state field of the same name. A
    // memory is not part of the NPC's state (#600): the turn records it as a
    // campaign fact owned by the NPC (see `applyFactProposals`), so it is
    // neither stored here nor kept in the history.
    final values = <String, dynamic>{
      ...state.json,
      for (final entry in updates.json.entries)
        if (entry.value != null && entry.key != 'memory')
          entry.key: entry.value,
    };
    // An empty activity or pursuit clears it (#836).
    for (final key in const ['current_activity', 'pursuit']) {
      if (values[key] == '') values[key] = null;
    }
    // The stored history is capped (#577), so a long campaign's row stays
    // bounded.
    values['update_history'] = capUpdateHistory([
      ...state.json['update_history'] as List,
      _withoutMemory(proposal.json),
    ]);
    return NpcState.validate(values, env);
  }
}
