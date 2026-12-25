/// Turning a model's reply into a saved turn and its state changes: a port
/// of `_build_turn` in `backend/app/engine/turns.py` and of what
/// `backend/app/storage/turn_application.py` does to a turn and its
/// campaign. Storing the result is the caller's work.
library;

import 'dart:convert';

import 'errors.dart';
import 'models.dart';
import 'npc_state.dart';
import 'proposal_applier.dart';
import 'relationship_status.dart';
import 'rules.dart';
import 'schema.dart';
import 'turn_output.dart';

/// The proposal type a turn can apply. Others are skipped.
const npcStateProposal = 'npc_state';

/// The turn from the model's whole reply, [raw]. [shown] is what the
/// player saw while it streamed.
///
/// [parsed] is the reply already read, such as by `readTurnReply` on the
/// device (#407); when it is null [raw] is read with
/// [parseProviderResponse], as the port does.
///
/// A proposal whose envelope is malformed, such as one with a `reason`
/// over 1,000 characters, is passed to [onDropped] and left out, and so is
/// one holding a value that cannot be stored as JSON, such as `1e999`,
/// which reads as infinity (#519). The turn keeps its narration and its
/// other proposals: the story the player read stands either way.
///
/// Throws a [TurnGenerationError] with the code `model_invalid_output`
/// when the reply cannot be read or its narration is not what was shown.
Turn buildTurn({
  required Campaign campaign,
  required String playerInput,
  required String raw,
  required String shown,
  String? turnId,
  EngineEnv env = const EngineEnv(),
  ({String narration, List<Map<String, dynamic>> proposals})? parsed,
  void Function(Map<String, dynamic> proposal)? onDropped,
}) {
  final (narration, proposals) = switch (parsed) {
    (:final narration, :final proposals) => (narration, proposals),
    null => parseProviderResponse(raw),
  };
  if (narration != shown) {
    // For example a duplicated "narration" key: never save text that
    // differs from what the player was shown.
    throw const TurnGenerationError(invalidOutputMessage, code: invalidOutput);
  }
  final proposed = <Map<String, dynamic>>[];
  for (final proposal in proposals) {
    if (_storable(proposal, env) case final valid?) {
      proposed.add(valid);
    } else {
      onDropped?.call(proposal);
    }
  }
  return Turn.validate({
    'id': turnId ?? env.newId(),
    'campaign_id': campaign.id,
    'player_input': playerInput,
    'narration': narration,
    'proposed_updates': proposed,
  }, env);
}

/// [proposal] with its envelope checked, or null when it is malformed or
/// holds a value that cannot be stored as JSON.
Map<String, dynamic>? _storable(Map<String, dynamic> proposal, EngineEnv env) {
  try {
    final valid = TurnProposal.schema.validate(proposal, env);
    jsonEncode(valid);
    return valid;
  } on EngineValueError {
    return null;
  } on JsonUnsupportedObjectError {
    return null;
  }
}

/// The NPC state after [turn]'s proposals, and the IDs of the proposals
/// applied.
///
/// Each applied ID is the proposal's own, so a reader of the turn can match
/// it to the entry in `proposed_updates`. A proposal of another type is
/// passed to [onSkipped] and left out. An NPC proposal the engine refuses,
/// such as one with an unknown field or a score outside -1 to 1, is passed
/// to [onRejected] and left out whole, and the next one is applied to the
/// state as it was before it (#519).
///
/// With [relationshipWith], the name of the other character of a
/// relationship campaign, the score about them moves at most
/// [relationshipStep] from where [state] has it (#1046). A larger change is
/// cut short, and the rest of the proposal stands.
(NpcState state, List<String> applied) applyNpcProposals(
  Turn turn,
  NpcState state, {
  String? relationshipWith,
  double step = relationshipStep,
  double? rise,
  EngineEnv env = const EngineEnv(),
  void Function(TurnProposal proposal)? onSkipped,
  void Function(TurnProposal proposal, ProposalRejection rejection)? onRejected,
}) {
  var next = state;
  // Every proposal of the turn is limited from where the turn began.
  final before = {...state.relationships};
  // A turn that holds a fight or crisis faced together may climb further, and
  // what one brought before is hard to lose (#1142).
  final bonded = turn.proposedUpdates.any(
    (proposal) =>
        proposal.type == npcStateProposal && proposal.reason == bondReason,
  );
  final climb = rise != null && bonded ? rise * bondSteps : rise;
  final floor = relationshipWith == null
      ? null
      : bondFloor(state, relationshipWith);
  final applied = applyProposals(
    turn.proposedUpdates,
    accepts: (proposal) => proposal.type == npcStateProposal,
    onSkipped: onSkipped,
    // An update the model was not allowed to make: dropped whole, never
    // clamped or fixed. A score that moves too fast is allowed, and limited.
    onRejected: (proposal, rejection) => onRejected?.call(proposal, rejection),
    apply: (proposal, _) {
      var updates = proposal.payload;
      final relationships = updates['relationships'];
      if (relationshipWith != null && relationships is Map) {
        updates = {
          ...updates,
          'relationships': limitRelationships(
            relationships,
            before,
            relationshipWith,
            step: step,
            rise: climb,
            floor: floor,
          ),
        };
      }
      final npcProposal = NpcStateUpdateProposal.validate({
        'id': proposal.id,
        'updates': updates,
        'source': proposal.source,
        'reason': proposal.reason.isEmpty
            ? 'accepted turn outcome'
            : proposal.reason,
        'status': NpcProposalStatus.approved,
      }, env);
      next = NpcStateEngine(env: env).apply(next, npcProposal);
      return true;
    },
  );
  return (next, applied);
}

/// A turn with its outcomes worked out, and its campaign after the turn.
class AppliedTurn {
  const AppliedTurn(this.turn, this.campaign);

  final Turn turn;
  final Campaign campaign;
}

/// Applies a generated [turn] to its [campaign]: the NPC proposals change
/// the primary NPC's state, and each of [ruleChecks] is rolled and recorded
/// as a result and an outcome.
///
/// A campaign with no primary NPC (#432) has no NPC state to change: every
/// proposal is passed to [onSkipped], none is applied, and the campaign is
/// returned unchanged. An NPC proposal the engine refuses is passed to
/// [onRejected] (see [applyNpcProposals]). [relationshipWith] limits how
/// far the relationship moves (#1046).
///
/// Nothing is changed in place. Store the two results together.
AppliedTurn applyTurn(
  Turn turn,
  Campaign campaign, {
  List<NarrativeCheckRequest> ruleChecks = const [],
  String? relationshipWith,
  double step = relationshipStep,
  double? rise,
  EngineEnv env = const EngineEnv(),
  void Function(TurnProposal proposal)? onSkipped,
  void Function(TurnProposal proposal, ProposalRejection rejection)? onRejected,
}) {
  final npcId = campaign.primaryNpcId;
  if (npcId == null) {
    for (final proposal in turn.proposedUpdates) {
      onSkipped?.call(proposal);
    }
  }
  final (NpcState? state, List<String> applied) = npcId == null
      ? (null, const <String>[])
      : applyNpcProposals(
          turn,
          campaign.primaryNpcState ??
              NpcState.validate({'character_id': npcId}, env),
          relationshipWith: relationshipWith,
          step: step,
          rise: rise,
          env: env,
          onSkipped: onSkipped,
          onRejected: onRejected,
        );
  final results = [
    for (final check in ruleChecks)
      NarrativeCheckEngine(env: env).resolve(check),
  ];
  return AppliedTurn(
    turn.copyWith({
      'applied_update_ids': applied,
      'rules_results': [for (final result in results) result.json],
      // Validated, so each outcome gets its ID once.
      'outcomes': [
        for (final result in results)
          TurnOutcome.schema.validate({
            'kind': ruleCheckOutcomeKind,
            'payload': _copy(result.json),
          }, env),
      ],
    }),
    state == null
        ? campaign
        : campaign.copyWith({'primary_npc_state': state.json}),
  );
}

/// The kind of the outcome that records a turn's narrative check.
const ruleCheckOutcomeKind = 'rule_check';

/// A copy of JSON that shares no list or map with [value].
Object? _copy(Object? value) => switch (value) {
  final Map<String, dynamic> map => <String, dynamic>{
    for (final entry in map.entries) entry.key: _copy(entry.value),
  },
  final List<dynamic> list => [for (final item in list) _copy(item)],
  _ => value,
};
