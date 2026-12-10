/// The turn payload key that holds the ID of the place the turn ended at
/// (#347). Every turn saved while the campaign has a current place carries
/// it, so the current place is the latest turn's, and a restore puts the
/// earlier place back with the turns it keeps.
const placeKey = 'location_id';

/// The place the latest of [turns] (oldest first) ended at, or null.
///
/// Only the latest turn counts: every new turn carries the place forward,
/// so an older turn's key is never newer than the latest's.
String? latestPlaceId(List<Map<String, dynamic>> turns) => turns.isEmpty
    ? null
    : switch (turns.last[placeKey]) {
        final String id when id.isNotEmpty => id,
        _ => null,
      };
