// Applying an outline's scene places.
// Part of location_proposals.dart.

part of 'location_proposals.dart';

/// What an outline's scene places changed (#352).
class OutlinePlaces {
  const OutlinePlaces({
    required this.placeIds,
    this.created = const [],
    this.rows = const [],
  });

  /// One entry per proposal, in order: the ID of the place the scene is at,
  /// or null when its proposal could not be used.
  final List<String?> placeIds;

  /// The places created, as they are saved.
  final List<Location> created;

  /// The places to save: new ones, and any the layout gave a position.
  final List<Location> rows;
}

/// The fields of an outline's scene place that are read.
const _outlinePlaceFields = ['name', 'kind', 'building_type', 'description'];

/// The places of an outline's scenes, [proposals] in scene order (null for
/// a scene with none), checked against [existing], the campaign's stored
/// places.
///
/// A name or alias that matches a stored place, hidden or not, is that
/// place, unchanged. Otherwise a new place is made from play's source with
/// no turn, hidden from the player and heard of. Only `name`, `kind`,
/// `building_type` and `description` are read. Scenes with the same name
/// share one place. New places are laid out once at the end.
///
/// This never throws for a bad proposal: its scene gets no place.
OutlinePlaces applyOutlinePlaces(
  List<Map<String, dynamic>?> proposals, {
  List<Location> existing = const [],
  EngineEnv env = const EngineEnv(),
}) {
  final placeIds = List<String?>.filled(proposals.length, null);
  LocationMap map;
  try {
    map = LocationMap(existing);
  } on LocationMapError {
    // The engine never builds on a map it cannot check.
    return OutlinePlaces(placeIds: placeIds);
  }
  const origin = _Origin(
    source: LocationSource.play,
    changesPlayFields: false,
    holdsLinksOnPlay: false,
    newVisibility: Visibility.director,
  );
  final createdIds = <String>[];
  for (var i = 0; i < proposals.length; i++) {
    final proposal = proposals[i];
    if (proposal == null) continue;
    final payload = <String, dynamic>{
      for (final key in _outlinePlaceFields)
        if (proposal.containsKey(key)) key: proposal[key],
    };
    final name = payload['name'];
    final matched = name is String ? _find(map, name, origin) : null;
    try {
      final change = _change(
        origin,
        'scene-$i',
        payload,
        map,
        env,
        <DroppedLocationPart>[],
        <LocationContradiction>[],
      );
      final replaced = {
        change.place.id: change.place,
        for (final other in change.others) other.id: other,
      };
      try {
        map = LocationMap([
          for (final location in map.locations)
            replaced[location.id] ?? location,
          if (change.created) change.place,
        ]);
      } on LocationMapError {
        continue;
      }
      if (change.created) createdIds.add(change.place.id);
      placeIds[i] = change.place.id;
    } on ProposalRejection catch (rejection) {
      if (identical(rejection, _unchanged) && matched != null) {
        placeIds[i] = matched.id;
      }
    } on EngineValueError {
      // Not a valid place: the scene has none.
    }
  }

  final placed = <String>{};
  if (createdIds.isNotEmpty) {
    final layout = layOutMap(map);
    map = layout.map;
    placed.addAll([for (final location in layout.placed) location.id]);
  }
  final saved = {...createdIds, ...placed};
  final finalMap = map;
  return OutlinePlaces(
    placeIds: placeIds,
    created: [for (final id in createdIds) finalMap[id]!],
    rows: [
      for (final location in finalMap.locations)
        if (saved.contains(location.id)) location,
    ],
  );
}
