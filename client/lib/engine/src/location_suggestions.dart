/// Places a turn found that the player has not added to the map (#804,
/// ADR-011).
///
/// With the campaign's New places setting on **Ask me**, a turn's new,
/// player-visible place is kept as [LocationSuggestion.suggested] instead of
/// going on the map. It is not in the map, the lists, the prompt, any route
/// or the layout until it is added. A place the player skipped is kept as
/// [LocationSuggestion.skipped], so a later turn that names it does not ask
/// again.
library;

import 'location_edits.dart' show LocationNotFoundError;
import 'locations.dart';
import 'map_layout.dart';

/// What adding suggested places to the map changed.
class AddedPlaces {
  const AddedPlaces({required this.map, required this.rows, required this.ids});

  /// The places on the map after, each with a position.
  final LocationMap map;

  /// The places to save: each one added, and each one the layout gave a
  /// position to.
  final List<Location> rows;

  /// The IDs of the places added, the ones asked for and their suggested
  /// parents.
  final Set<String> ids;
}

/// Adds the places [ids] of [pending] to [onMap], and returns the map and
/// what to save. A skipped place may be added too.
///
/// A place whose parent is still only suggested brings the parent, and so
/// on up. A parent that was skipped, or is no longer there, is dropped; so
/// is a route to a place that is not on the map. The places keep the routes
/// they had, and are laid out (see `layOutMap`).
///
/// Throws a [LocationNotFoundError], adding nothing, when an ID is not in
/// [pending], and a [LocationMapError] when the places no longer fit
/// together, such as a name the map has since taken.
AddedPlaces addSuggested(
  List<Location> onMap,
  List<Location> pending,
  Iterable<String> ids,
) {
  final byId = {for (final place in pending) place.id: place};
  final wanted = <String>{};
  void want(String id) {
    final place = byId[id];
    if (place == null) throw const LocationNotFoundError();
    if (!wanted.add(id)) return;
    final parent = byId[place.parentId];
    if (parent != null && parent.suggestion == LocationSuggestion.suggested) {
      want(parent.id);
    }
  }

  ids.forEach(want);
  if (wanted.isEmpty) throw const LocationNotFoundError();
  final kept = {for (final place in onMap) place.id, ...wanted};
  final added = [
    for (final place in pending)
      if (wanted.contains(place.id)) _onMap(place, kept),
  ];
  final map = LocationMap([...onMap, ...added]);
  final layout = layOutMap(map);
  final placed = {for (final place in layout.placed) place.id};
  return AddedPlaces(
    map: layout.map,
    rows: [
      for (final place in layout.map.locations)
        if (wanted.contains(place.id) || placed.contains(place.id)) place,
    ],
    ids: wanted,
  );
}

/// [place] without its suggestion or position, and without a parent or
/// route to a place outside [kept].
Location _onMap(Location place, Set<String> kept) {
  final json = place.addedToMap.json;
  return Location.raw({
    ...json,
    'parent_id': kept.contains(place.parentId) ? place.parentId : null,
    'links': [
      for (final link in json['links'] as List)
        if (kept.contains((link as Map)['to'])) link,
    ],
    'position': null,
  });
}

/// The places [ids] of [pending] as skipped, with the suggested places
/// inside them, which the player turned down with them. A place already
/// skipped is left out of the result. Throws a [LocationNotFoundError] when
/// an ID is not in [pending].
List<Location> skipSuggested(List<Location> pending, Iterable<String> ids) {
  final byId = {for (final place in pending) place.id: place};
  final skipped = <String>{};
  void skip(String id) {
    if (!byId.containsKey(id)) throw const LocationNotFoundError();
    if (!skipped.add(id)) return;
    for (final child in pending) {
      if (child.parentId == id &&
          child.suggestion == LocationSuggestion.suggested) {
        skip(child.id);
      }
    }
  }

  ids.forEach(skip);
  return [
    for (final place in pending)
      if (skipped.contains(place.id) &&
          place.suggestion != LocationSuggestion.skipped)
        place.copyWith({'suggestion': LocationSuggestion.skipped}),
  ];
}
