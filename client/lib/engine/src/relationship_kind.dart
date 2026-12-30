/// What the two characters of a relationship campaign are to each other
/// (#1146): the kind of relationship, chosen by the player, and its status
/// within that kind, such as "partners". How the NPC feels is separate (see
/// `relationship_status.dart`): partners may be cold to each other.
library;

import 'character_age.dart';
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
}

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
    RelationshipStatus.estranged ||
    RelationshipStatus.distant => (null, uncertain),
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
