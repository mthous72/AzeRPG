/// What the two characters of a relationship campaign are to each other
/// (#1146): the kind of relationship, chosen by the player, and its status
/// within that kind, such as "partners". How the NPC feels is separate (see
/// `relationship_status.dart`): partners may be cold to each other.
library;

import 'character_age.dart';
import 'models.dart' show Turn;
import 'py_text.dart';
import 'relationship_status.dart' show RelationshipBand;

/// The kind of relationship a campaign is about.
abstract final class RelationshipKind {
  /// No kind chosen: a campaign with none, and every one made before #1146.
  static const open = 'open';
  static const friendship = 'friendship';
  static const romance = 'romance';
  static const rivalry = 'rivalry';
  static const family = 'family';

  static const values = [open, friendship, romance, rivalry, family];

  /// [stored] when it is one of [values], else [open].
  static String of(Object? stored) =>
      stored is String && values.contains(stored) ? stored : open;
}

/// What the two are to each other. Which apply depends on the kind.
abstract final class RelationshipStatus {
  static const strangers = 'strangers';
  static const acquaintances = 'acquaintances';
  static const friends = 'friends';
  static const bestFriends = 'best_friends';
  static const estranged = 'estranged';
  static const courting = 'courting';
  static const partners = 'partners';
  static const separated = 'separated';
  static const rivals = 'rivals';
  static const respectedRivals = 'respected_rivals';
  static const allies = 'allies';
  static const enemies = 'enemies';
  static const close = 'close';
  static const distant = 'distant';
  static const reconciled = 'reconciled';

  /// The statuses of [kind], in the order the player is shown them; none for
  /// [RelationshipKind.open].
  static List<String> of(String kind) => switch (kind) {
    RelationshipKind.friendship => const [
      strangers,
      acquaintances,
      friends,
      bestFriends,
      estranged,
    ],
    RelationshipKind.romance => const [
      strangers,
      friends,
      courting,
      partners,
      separated,
    ],
    RelationshipKind.rivalry => const [
      strangers,
      rivals,
      respectedRivals,
      allies,
      enemies,
    ],
    RelationshipKind.family => const [close, distant, estranged, reconciled],
    _ => const [],
  };

  /// [stored] when it is a status of [kind], else null.
  static String? read(Object? stored, String kind) =>
      stored is String && of(kind).contains(stored) ? stored : null;

  /// [status] as words that follow "they are", such as "best friends".
  static String words(String status) => switch (status) {
    close || distant => '$status family',
    _ => status.replaceAll('_', ' '),
  };
}

/// What a relationship of [kind] becomes when one of the two breaks it off
/// while its status is [status], or null when that does not apply: nothing is
/// there to end, it has ended, or, for a rivalry, no status says so (#1422).
String? endedRelationshipStatus(String kind, String? status) =>
    switch ((kind, RelationshipStatus.read(status, kind))) {
      (
        RelationshipKind.friendship,
        RelationshipStatus.friends || RelationshipStatus.bestFriends,
      ) ||
      (
        RelationshipKind.family,
        RelationshipStatus.close ||
            RelationshipStatus.distant ||
            RelationshipStatus.reconciled,
      ) => RelationshipStatus.estranged,
      (
        RelationshipKind.romance,
        RelationshipStatus.courting || RelationshipStatus.partners,
      ) =>
        RelationshipStatus.separated,
      _ => null,
    };

/// The type of the story reply's proposal that changes the status.
const relationshipStatusProposal = 'relationship_status';

/// Added to the engine's instructions of a campaign with a [kind]: what the
/// relationship is, its statuses, and how the model proposes a change. Empty
/// for [RelationshipKind.open]. [playerIsOne] is false for a game master
/// story, where the two are both NPCs.
String relationshipStatusContract(
  String npcName,
  String otherName,
  String kind, {
  bool playerIsOne = true,
}) {
  final noun = switch (kind) {
    RelationshipKind.friendship => 'a friendship',
    RelationshipKind.romance => 'a romance',
    RelationshipKind.rivalry => 'a rivalry',
    RelationshipKind.family => 'a family relationship',
    _ => '',
  };
  if (noun.isEmpty) return '';
  final statuses = RelationshipStatus.of(kind).map((one) => '"$one"');
  return 'The relationship between $npcName and $otherName is $noun. '
      'Apart from how they feel, what the two are to each other has a status, one of: '
      '${statuses.join(', ')}. '
      'When what happens in this turn changes it, add a proposal: '
      '{"type": "$relationshipStatusProposal", "updates": {"status": "<one of these>"}, "reason": "<why>"}. '
      'Most turns do not change it: one kind word or one quarrel is not enough. '
      'Growing closer takes both of them, shown in the story: on the turn where '
      'the second of them shows or says it too, propose the closer status. '
      'Either one can end it. '
      '${playerIsOne ? 'Never decide it for $otherName. ' : ''}'
      'A change that how $npcName feels does not support is refused.';
}

/// Added to the turn's instructions beside [relationshipStatusContract]: what
/// the two are to each other now, [status] being null when none is set.
String relationshipStatusNowInstructions(
  String npcName,
  String otherName,
  String? status,
) => status == null
    ? 'What $npcName and $otherName are to each other has no status yet: propose the one that '
          'fits what the story has already shown.'
    : 'What $npcName and $otherName are to each other now: ${RelationshipStatus.words(status)}. '
          'Narrate them as that, whatever $npcName feels at the moment. '
          'If the story has already changed that, propose the status that fits now.';

/// What a turn's status proposal does.
typedef RelationshipStatusChange = ({
  /// The new status, or null when it does not change.
  String? status,

  /// The ID of the proposal applied.
  String? appliedId,

  /// The status refused, when it is one of the kind's, and why: fixed words.
  String? refused,
  String? problem,
});

/// The status the last [relationshipStatusProposal] of a saved turn's
/// [proposals] asked for, as the lists have it, or null when it has none.
String? proposedRelationshipStatus(Object? proposals) {
  if (proposals is! List) return null;
  for (final proposal in proposals.reversed) {
    if (proposal case {
      'type': relationshipStatusProposal,
      'payload': final Map<Object?, Object?> payload,
    }) {
      return _statusOf(payload['status']);
    }
  }
  return null;
}

String _statusOf(Object? said) => said is String
    ? pyStrip(said).toLowerCase().replaceAll(RegExp(r'[\s-]+'), '_')
    : '';

/// What the last [relationshipStatusProposal] of [turn] does to a relationship
/// of [kind] whose status is [from], while the NPC feels as [band] has it
/// after the turn (see [relationshipStatusProblem]).
RelationshipStatusChange relationshipStatusAfter(
  Turn turn, {
  required String kind,
  required String? from,
  required String band,
}) {
  const none = (status: null, appliedId: null, refused: null, problem: null);
  if (kind == RelationshipKind.open) return none;
  final proposal = turn.proposedUpdates
      .where((one) => one.type == relationshipStatusProposal)
      .lastOrNull;
  if (proposal == null) return none;
  final to = _statusOf(proposal.payload['status']);
  if (to == RelationshipStatus.read(from, kind)) return none;
  final problem = relationshipStatusProblem(
    kind,
    from: from,
    to: to,
    band: band,
  );
  if (problem == null) {
    return (status: to, appliedId: proposal.id, refused: null, problem: null);
  }
  return (
    status: null,
    appliedId: null,
    refused: RelationshipStatus.read(to, kind),
    problem: problem,
  );
}

/// The continuity warning for a [refused] status, as the player reads it.
String relationshipStatusWarning(
  String npcName,
  String otherName,
  String refused,
  String problem,
) =>
    'The story made what $npcName and $otherName are to each other '
    '"${RelationshipStatus.words(refused)}", but $problem. It was not changed.';

/// Why the story may not move a relationship of [kind] from [from] (null when
/// none is set) to [to] while the NPC feels as [band] has it, or null when it
/// may. It is for what a model proposes (ADR-003): the player may set any
/// status of the kind.
String? relationshipStatusProblem(
  String kind, {
  required String? from,
  required String to,
  required String band,
}) {
  if (!RelationshipStatus.of(kind).contains(to)) {
    return 'it is not a status of this kind of relationship';
  }
  final before = RelationshipStatus.read(from, kind);
  final reachable = switch (to) {
    // Two who know each other do not become strangers again.
    RelationshipStatus.strangers => before == null || before == to,
    RelationshipStatus.separated => const {
      RelationshipStatus.courting,
      RelationshipStatus.partners,
      RelationshipStatus.separated,
    }.contains(before),
    RelationshipStatus.reconciled => const {
      RelationshipStatus.distant,
      RelationshipStatus.estranged,
      RelationshipStatus.reconciled,
    }.contains(before),
    _ => true,
  };
  if (!reachable) return 'it does not follow from what they were';

  const uncertain = RelationshipBand.uncertain;
  const warming = RelationshipBand.warming;
  // Estranged, distant and separated need no feeling: either of the two can
  // break it off, and the score falls too slowly to say so (#1142).
  final (coldest, warmest) = switch (to) {
    RelationshipStatus.acquaintances => (RelationshipBand.wary, null),
    RelationshipStatus.friends ||
    RelationshipStatus.courting ||
    RelationshipStatus.partners ||
    RelationshipStatus.allies ||
    RelationshipStatus.close => (warming, null),
    RelationshipStatus.bestFriends => (RelationshipBand.close, null),
    RelationshipStatus.respectedRivals ||
    RelationshipStatus.reconciled => (uncertain, null),
    RelationshipStatus.enemies => (null, RelationshipBand.wary),
    _ => (null, null),
  };
  final rank = RelationshipBand.rank(band);
  if (coldest != null && rank < RelationshipBand.rank(coldest)) {
    return 'the feeling is too cold for it';
  }
  if (warmest != null && rank > RelationshipBand.rank(warmest)) {
    return 'the feeling is too warm for it';
  }
  return null;
}

/// Why the relationship between the characters of [cards] cannot be a
/// romance, in words the player may see, or null when it can: both must be
/// known adults (#1049), so a missing card or age says no, and the content
/// limits must allow romance ([allowed]).
String? romanceProblem(
  List<Map<String, dynamic>?> cards, {
  bool allowed = true,
}) {
  if (!allowed) return 'The content limits have romance off.';
  final adults =
      cards.length >= 2 &&
      cards.every((card) => characterAge(card) != null && !isMinor(card));
  return adults
      ? null
      : 'Both characters need an adult age (18 or over) on their card.';
}
