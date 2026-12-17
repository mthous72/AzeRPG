/// The one way the engine applies a turn's proposals: in order, each checked
/// on its own, so a bad one is rejected whole and the others still apply.
library;

import 'errors.dart';
import 'models.dart';

/// What a rejected proposal's problem says when the engine's own checks
/// refused it, and nothing more specific is known.
const notValidChange = 'not a valid change';

/// A proposal the engine refuses. [problem] never holds the model's own text.
///
/// Thrown while a proposal is applied; [applyProposals] turns it into a call
/// to its `onRejected`, and nothing else sees it.
class ProposalRejection implements Exception {
  const ProposalRejection(this.problem, {this.keepsParts = false});

  /// Why the proposal was refused, worded for the player.
  final String problem;

  /// Whether what the proposal got wrong, such as the parts of a place left
  /// out, still counts although it was refused.
  final bool keepsParts;
}

/// Applies each of [proposals] that [accepts], in order, and returns the IDs
/// of those applied.
///
/// [apply] applies one proposal to the caller's state and returns whether it
/// changed anything: false leaves it neither applied nor rejected. It
/// throws a [ProposalRejection], or an [EngineValueError] from a check,
/// to refuse the proposal; [onRejected] then gets it with the rejection (an
/// [EngineValueError] is [notValidChange]) and the next proposal goes on.
/// [apply] must leave the state unchanged when it throws. [index] is the
/// proposal's place among all of [proposals], skipped ones included.
///
/// At most [cap] proposals are applied. Each later one that is [accepts]ed
/// is rejected with [overCap] and not tried. A proposal that is not
/// [accepts]ed goes to [onSkipped] and is left out.
///
/// This never throws for a bad proposal, so the turn can still be saved.
List<String> applyProposals(
  Iterable<TurnProposal> proposals, {
  required bool Function(TurnProposal proposal) accepts,
  required bool Function(TurnProposal proposal, int index) apply,
  required void Function(TurnProposal proposal, ProposalRejection rejection)
      onRejected,
  int? cap,
  String overCap = 'too many in a turn',
  void Function(TurnProposal proposal)? onSkipped,
}) {
  final applied = <String>[];
  for (final (index, proposal) in proposals.indexed) {
    if (!accepts(proposal)) {
      onSkipped?.call(proposal);
      continue;
    }
    if (cap != null && applied.length >= cap) {
      onRejected(proposal, ProposalRejection(overCap));
      continue;
    }
    try {
      if (apply(proposal, index)) applied.add(proposal.id);
    } on ProposalRejection catch (rejection) {
      onRejected(proposal, rejection);
    } on EngineValueError {
      onRejected(proposal, const ProposalRejection(notValidChange));
    }
  }
  return applied;
}
