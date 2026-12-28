/// Which locks are at a place, when the box they are on has been moved (step 5
/// of `docs/plans/dice-and-story-lookup.md`).
///
/// A lock is kept at the place its turn ended at. The story may then drag the
/// box somewhere else, and Standing says so. The lock is looked up there too,
/// so the engine still rolls for it. Nothing new is saved: where it is comes
/// from the records on the turns, so Undo takes it back.
///
/// A lock is only ever added to a place, never taken from its own: a door is
/// often spoken of from the next room, and a door does not move. Each is told
/// with where it was last seen.
library;

import 'place_features.dart';
import 'standing.dart';

final _lockWords = RegExp(
  r'^(?:the )?(?:pad)?lock (?:on|of) |\s+(?:pad)?lock$',
  caseSensitive: false,
);

/// What [lock] is on: "Strongbox lock" is on the strongbox.
String _boxName(PlaceFeature lock) => lock.name.replaceFirst(_lockWords, '');

/// The record in [standing] of the box or door [lock] is on, told since the
/// lock was set, or null.
Standing? _box(PlaceFeature lock, List<Standing> standing) {
  if (lock.kind != FeatureKind.lock) return null;
  final box = thingCalled(standing, _boxName(lock));
  return box == null || box.where.isEmpty || box.age >= lock.age ? null : box;
}

/// The ID of the one of [places], names by ID, that [where] says, the longest
/// name first, or null.
String? _placeSaid(String where, Map<String, List<String>> places) {
  String? found;
  var longest = 0;
  for (final MapEntry(key: id, value: names) in places.entries) {
    for (final name in names) {
      if (name.length > longest && saysName(where, name)) {
        found = id;
        longest = name.length;
      }
    }
  }
  return found;
}

/// The locks and secrets of [features] that are at the place [placeId]: its
/// own, and each lock from elsewhere whose box [standing] puts there. That is
/// one it says is at that place or with the [player], or one last told of
/// there in words that name no place.
///
/// A lock elsewhere is here as well when [said], the narration just before,
/// names its box: what that narration changed is not recorded yet.
///
/// [places] are the known places' names, by ID.
List<PlaceFeature> featuresNow(
  List<PlaceFeature> features, {
  required String? placeId,
  required List<Standing> standing,
  Map<String, List<String>> places = const {},
  String? player,
  String said = '',
}) {
  final here = <PlaceFeature>[];
  for (final one in features) {
    final own = one.placeId == placeId;
    final box = _box(one, standing);
    if (box == null) {
      if (own) here.add(one);
      continue;
    }
    final at = _placeSaid(box.where, places);
    if (own) {
      here.add(at == null || at == placeId ? one : one.seenAt(box.where));
    } else if (at != null && at == placeId ||
        player != null && saysName(box.where, player) ||
        at == null && box.toldAt != null && box.toldAt == placeId ||
        saysName(said, box.name) ||
        saysName(said, _boxName(one))) {
      here.add(one.seenAt(box.where));
    }
  }
  return here;
}
