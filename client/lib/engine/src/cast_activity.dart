/// What the other NPCs of a campaign are doing and pursuing (#923): the two
/// short lines the primary NPC has in its NPC state (#836), for the members
/// of the cast. A `cast_activity` proposal sets or clears them for one named
/// member, and the prompt's cast text gives them back, so a cast member
/// carries on with what they were doing when the player changes the subject.
///
/// The lines live in the member's mechanical state row (`current_activity`
/// and `pursuit`, device only, omitted while unset), which the story already
/// keeps for each character and Undo already rolls back. The backend has no
/// cast, so this has no parity fixtures.
library;

import 'models.dart';
import 'proposal_applier.dart';
import 'py_text.dart';
import 'turn_mechanics.dart' show MechanicalCharacter;

/// The proposal type that sets or clears a cast member's lines.
const castActivityProposal = 'cast_activity';

/// The most cast activity proposals one turn may apply. The rest are left
/// out.
const maxCastActivityChanges = 6;

/// Added to the cast text of a campaign that has other NPCs.
const castActivityContract =
    'To set what one of them is doing or pursuing, add: '
    '{"type": "cast_activity", "updates": {"character": "<their name>", '
    '"current_activity": "<what they are doing now>", '
    '"pursuit": "<what they are trying to get or protect>"}, "reason": "<why>"}. '
    'Send either line or both, each at most $maxNpcActivityLength characters; '
    'each replaces the old line, and an empty string clears it. '
    'Set them when the scene changes them, not every turn. '
    'A member with a line listed carries on with it unless something truly '
    'interrupts it, and may return to an interrupted pursuit later.';

/// A cast proposal the engine did not apply, and why.
class RejectedCastActivity {
  const RejectedCastActivity(this.proposal, this.problem);

  final TurnProposal proposal;

  /// For logs: it never holds the model's own text.
  final String problem;
}

/// What a turn's cast activity proposals changed.
class CastActivityChanges {
  const CastActivityChanges({
    this.characters = const {},
    this.changed = const {},
    this.appliedIds = const [],
    this.rejected = const [],
  });

  /// Every member as the turn left them, by character ID.
  final Map<String, MechanicalCharacter> characters;

  /// The IDs of the members whose lines the turn changed.
  final Set<String> changed;
  final List<String> appliedIds;
  final List<RejectedCastActivity> rejected;
}

/// Applies [turn]'s `cast_activity` proposals to [cast], the campaign's
/// other NPCs as they are now.
///
/// A proposal names one member, by name without regard to case, and sets
/// `current_activity`, `pursuit` or both: text of at most
/// [maxNpcActivityLength] characters, an empty one clearing the line. Any
/// other field, a name that is no member's (the primary NPC's lines are its
/// NPC state's), a line that is not text or is too long, or a proposal that
/// sets neither line rejects that proposal whole, and the next is applied to
/// the state as it was. A proposal that changes nothing is neither applied
/// nor rejected. This never throws for a bad proposal.
CastActivityChanges applyCastActivity(
  Turn turn,
  List<MechanicalCharacter> cast,
) {
  final current = {for (final member in cast) member.characterId: member};
  final changed = <String>{};
  final rejected = <RejectedCastActivity>[];
  final applied = applyProposals(
    turn.proposedUpdates,
    accepts: (proposal) => proposal.type == castActivityProposal,
    cap: maxCastActivityChanges,
    onRejected: (proposal, rejection) =>
        rejected.add(RejectedCastActivity(proposal, rejection.problem)),
    apply: (proposal, index) {
      final payload = proposal.payload;
      const keys = {'character', 'current_activity', 'pursuit'};
      if (payload.keys.any((key) => !keys.contains(key))) {
        throw const ProposalRejection('it has fields a cast update does not');
      }
      final named = payload['character'];
      final wanted = named is String ? pyStrip(named).toLowerCase() : '';
      final member = wanted.isEmpty
          ? null
          : current.values
                .where((item) => pyStrip(item.name).toLowerCase() == wanted)
                .firstOrNull;
      if (member == null) {
        throw const ProposalRejection('it names no other NPC of the campaign');
      }
      final lines = <String, String>{};
      for (final key in const ['current_activity', 'pursuit']) {
        if (!payload.containsKey(key)) continue;
        final value = payload[key];
        if (value is! String) {
          throw const ProposalRejection('a line is not text');
        }
        final line = pyStrip(value);
        if (line.length > maxNpcActivityLength) {
          throw const ProposalRejection('a line is too long');
        }
        lines[key] = line;
      }
      if (lines.isEmpty) {
        throw const ProposalRejection('it sets neither line');
      }
      final before = member.state;
      final after = before.copyWith({
        for (final entry in lines.entries)
          // An empty line clears it.
          entry.key: entry.value.isEmpty ? null : entry.value,
      });
      if (after.currentActivity == before.currentActivity &&
          after.pursuit == before.pursuit) {
        return false;
      }
      current[member.characterId] = member.withState(after);
      changed.add(member.characterId);
      return true;
    },
  );
  return CastActivityChanges(
    characters: current,
    changed: changed,
    appliedIds: applied,
    rejected: rejected,
  );
}

/// The reasons, for logs, of [changes]'s refused proposals: fixed words only.
Iterable<String> castActivityRejectionReasons(CastActivityChanges changes) => [
  for (final rejected in changes.rejected) rejected.problem,
];
