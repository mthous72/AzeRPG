/// The second direction of a game master pair's relationship (#1159): how
/// the second NPC feels about the first, kept with an update history as the
/// first direction is, so it is limited, explained and journaled alike.
library;

import 'campaign_facts.dart' show relationshipProposal;
import 'models.dart';
import 'py_text.dart';
import 'relationship_status.dart';
import 'schema.dart';
import 'turn_resolution.dart';

/// Whether [proposal] says how [from] feels about [to], each named by ID or
/// by name.
bool _feels(TurnProposal proposal, Character from, Character to) {
  bool names(Object? reference, Character character) =>
      reference is String &&
      (reference == character.id ||
          pyStrip(reference).toLowerCase() ==
              pyStrip(character.name).toLowerCase());
  final value = proposal.payload['value'];
  return proposal.type == relationshipProposal &&
      value is num &&
      value >= -1 &&
      value <= 1 &&
      names(proposal.payload['from'], from) &&
      names(proposal.payload['to'], to);
}

/// [before], [partner]'s state, after what [turn] says they feel about
/// [primary], limited as the first direction is ([applyNpcProposals]). With
/// [only], just the proposals with those IDs count.
NpcState partnerFeelingAfter(
  Turn turn,
  NpcState before, {
  required Character partner,
  required Character primary,
  required double step,
  required double? rise,
  Set<String>? only,
  EngineEnv env = const EngineEnv(),
}) {
  final bonded = turn.proposedUpdates.any(
    (p) => p.type == npcStateProposal && p.reason == bondReason,
  );
  final updates = [
    for (final proposal in turn.proposedUpdates)
      if (_feels(proposal, partner, primary) &&
          (only == null || only.contains(proposal.id)))
        TurnProposal.validate({
          'id': proposal.id,
          'type': npcStateProposal,
          'payload': {
            'relationships': {
              ...before.relationships,
              primary.name: proposal.payload['value'],
            },
          },
          'source': proposal.source,
          'reason': bonded ? bondReason : proposal.reason,
        }, env),
  ];
  if (updates.isEmpty) return before;
  return applyNpcProposals(
    turn.copyWith({
      'proposed_updates': [for (final u in updates) u.toJson()],
    }),
    before,
    relationshipWith: primary.name,
    step: step,
    rise: rise,
    env: env,
  ).$1;
}

/// [turn] with each of [partner]'s feelings about [primary] set to the score
/// [after] holds, so the relationship fact agrees with the kept history.
Turn withPartnerFeeling(
  Turn turn,
  NpcState after, {
  required Character partner,
  required Character primary,
}) {
  final score = playerScore(after.relationships, primary.name);
  if (score == null ||
      !turn.proposedUpdates.any((p) => _feels(p, partner, primary))) {
    return turn;
  }
  return turn.copyWith({
    'proposed_updates': [
      for (final proposal in turn.proposedUpdates)
        _feels(proposal, partner, primary)
            ? {
                ...proposal.toJson(),
                'payload': {...proposal.payload, 'value': score},
              }
            : proposal.toJson(),
    ],
  });
}
