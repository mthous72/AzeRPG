/// The player corrects a campaign's places by hand (#351, ADR-011): edits
/// a place, adds one, adds, changes or removes a route, merges two places
/// and removes a place.
///
/// Each edit works on the campaign's stored places and says what changed
/// ([LocationEdit]); the caller saves it. An edit may not add a problem the
/// places did not already have (see [locationProblems]), so on a map that
/// does not fit the player can still repair it one edit at a time.
///
/// A place whose own fields the player changes becomes the player's
/// ([LocationSource.player]): a restore then never rolls it back, and play
/// no longer changes its kind, description or parent. A place only
/// re-pointed by a merge or remove keeps its source.
///
/// The backend has no counterpart to this (ADR-009), so this has no parity
/// fixtures.
library;

import 'errors.dart';
import 'locations.dart';
import 'map_layout.dart';
import 'models.dart';
import 'py_text.dart';
import 'schema.dart';

/// The longest place name, other name and description (as [Location]).
const _nameLength = 200;
const _descriptionLength = 2000;

/// A place an edit names is not among the campaign's places.
class LocationNotFoundError extends InvalidInputError {
  const LocationNotFoundError() : super('That place no longer exists.');
}

/// The fields of a place the player may set by hand.
class PlaceFields {
  const PlaceFields({
    required this.name,
    this.aliases = const [],
    this.kind = LocationKind.other,
    this.buildingType,
    this.description = '',
    this.parentId,
  });

  final String name;

  /// Other names the place goes by.
  final List<String> aliases;

  /// One of [LocationKind.values].
  final String kind;

  /// One of [BuildingType.values], or null. Left out unless [kind] is a
  /// building.
  final String? buildingType;

  final String description;

  /// The ID of the place this one is inside, or null.
  final String? parentId;

  /// The fields [place] has now.
  factory PlaceFields.of(Location place) => PlaceFields(
    name: place.name,
    aliases: place.aliases,
    kind: place.kind,
    buildingType: place.buildingType,
    description: place.description,
    parentId: place.parentId,
  );
}

/// A route a new place starts with.
class PlaceRouteFields {
  const PlaceRouteFields({required this.toId, this.direction, this.distance});

  /// The ID of the place at the other end.
  final String toId;

  /// The way from the new place to [toId], one of [CompassDirection.values],
  /// or null when it is not known.
  final String? direction;

  /// One of [LinkDistance.values], or null.
  final String? distance;
}

/// What one hand edit changed (#351).
class LocationEdit {
  const LocationEdit({
    required this.places,
    required this.saved,
    required this.placeId,
    this.removedIds = const {},
    this.struckIds = const {},
    this.turnPlaces = const {},
  });

  /// Every place after the edit, in stored order; removed places are gone.
  final List<Location> places;

  /// The places to write: changed, created or newly laid out, in stored
  /// order.
  final List<Location> saved;

  /// The IDs of places the edit deleted.
  final Set<String> removedIds;

  /// The IDs to take out of every snapshot: removed places, and places
  /// that were from play and are now the player's.
  final Set<String> struckIds;

  /// Turn place changes: from a place ID to another, or to null (cleared).
  final Map<String, String?> turnPlaces;

  /// The ID of the place the edit is about (the new one, for add).
  final String placeId;
}

/// Adds a place the player made: player-visible, heard of, from the
/// player. It may be inside a place ([PlaceFields.parentId]) and start with
/// a [route], which the new place holds. It is laid out at once.
LocationEdit addLocation(
  List<Location> places,
  PlaceFields fields, {
  PlaceRouteFields? route,
  EngineEnv env = const EngineEnv(),
}) {
  final byId = _byId(places);
  final parentId = fields.parentId;
  if (parentId != null && !byId.containsKey(parentId)) {
    throw const LocationNotFoundError();
  }
  if (route != null && !byId.containsKey(route.toId)) {
    throw const LocationNotFoundError();
  }
  final (name, aliases) = _names(fields.name, fields.aliases);
  final place = Location.validate({
    'name': name,
    'aliases': aliases,
    'kind': fields.kind,
    'building_type': fields.kind == LocationKind.building
        ? fields.buildingType
        : null,
    'description': _description(fields.description),
    'parent_id': parentId,
    'visibility': Visibility.player,
    'discovery': LocationDiscovery.heardOf,
    'links': [
      if (route != null)
        {
          'to': route.toId,
          'direction': route.direction,
          'distance': route.distance,
        },
    ],
    'source': LocationSource.player,
  }, env);
  return _finish(
    before: places,
    after: [...places, place],
    changed: {place.id},
    placeId: place.id,
    layOut: true,
  );
}

/// Sets the fields of the place [id]. When the name changes, the old name
/// is kept as another name, unless the place already goes by it. The place
/// becomes the player's.
LocationEdit editLocation(
  List<Location> places,
  String id,
  PlaceFields fields, {
  EngineEnv env = const EngineEnv(),
}) {
  final byId = _byId(places);
  final old = byId[id] ?? (throw const LocationNotFoundError());
  final parentId = fields.parentId;
  if (parentId != null && !byId.containsKey(parentId)) {
    throw const LocationNotFoundError();
  }
  var (name, aliases) = _names(fields.name, fields.aliases);
  final keys = {
    locationKey(name),
    for (final alias in aliases) locationKey(alias),
  };
  if (name != old.name && !keys.contains(locationKey(old.name))) {
    aliases = [...aliases, old.name];
  }
  final changes = <String, dynamic>{
    'name': name,
    'aliases': aliases,
    'kind': fields.kind,
    'building_type': fields.kind == LocationKind.building
        ? fields.buildingType
        : null,
    'description': _description(fields.description),
    'parent_id': parentId,
  };
  if (_same({...old.json, ...changes}, old.json)) {
    return LocationEdit(places: places, saved: const [], placeId: id);
  }
  final edited = Location.validate({
    ...old.json,
    ...changes,
    'source': LocationSource.player,
    'updated_at': env.now(),
  }, env);
  // Placed inside a place for the first time: laid out again beside it.
  final joined = parentId != null && _loose(places, old);
  return _finish(
    before: places,
    after: [for (final place in places) place.id == id ? edited : place],
    changed: {id},
    struck: {if (old.rollsBackWithSnapshots) id},
    placeId: id,
    layOut: parentId != null && parentId != old.parentId,
    loose: {if (joined) id},
  );
}

/// Puts the place [id] at ([x], [y]) on the map and pins it there (#353):
/// the layout leaves it where it is from then on. Every place with no
/// position is laid out first, so none shifts after the move. A spot too
/// close to another place is moved to the nearest free one. The place
/// becomes the player's.
///
/// With [relative], ([x], [y]) is how far to move it from where the map
/// has it now, in map units.
LocationEdit moveLocation(
  List<Location> places,
  String id,
  double x,
  double y, {
  bool relative = false,
  EngineEnv env = const EngineEnv(),
}) {
  final byId = _byId(places);
  final old = byId[id] ?? (throw const LocationNotFoundError());
  if (!x.isFinite || !y.isFinite) {
    throw const InvalidInputError('That is not a place on the map.');
  }
  // Laid out as a turn would, so the places that had no position keep the
  // one the map showed.
  final laid = _finish(
    before: places,
    after: places,
    changed: const {},
    placeId: id,
    layOut: true,
  );
  final here = laid.places.firstWhere((place) => place.id == id).position;
  if (relative && here == null) {
    // Places that do not fit together have no layout to move from.
    throw const InvalidInputError('This place is not on the map yet.');
  }
  final (spotX, spotY) = nearestFreeSpot(
    LocationMap(laid.places),
    id,
    relative ? here!.x + x : x,
    relative ? here!.y + y : y,
  );
  final moved = Location.validate({
    ...laid.places.firstWhere((place) => place.id == id).json,
    'position': {'x': spotX, 'y': spotY},
    'pinned': true,
    'source': LocationSource.player,
    'updated_at': env.now(),
  }, env);
  final after = [
    for (final place in laid.places) place.id == id ? moved : place,
  ];
  return LocationEdit(
    places: after,
    saved: [
      for (final place in after)
        if (place.id == id || laid.saved.any((saved) => saved.id == place.id))
          place,
    ],
    struckIds: {if (old.rollsBackWithSnapshots) id},
    placeId: id,
  );
}

/// Returns the place [id] to the automatic layout (#353): it is no longer
/// pinned, and is placed again from its neighbours, as a new place is. A
/// place that is not pinned is left as it is.
LocationEdit unpinLocation(
  List<Location> places,
  String id, {
  EngineEnv env = const EngineEnv(),
}) {
  final byId = _byId(places);
  final old = byId[id] ?? (throw const LocationNotFoundError());
  if (!old.pinned) {
    return LocationEdit(places: places, saved: const [], placeId: id);
  }
  final freed = Location.validate({
    ...old.json,
    'position': null,
    'pinned': false,
    'source': LocationSource.player,
    'updated_at': env.now(),
  }, env);
  return _finish(
    before: places,
    after: [for (final place in places) place.id == id ? freed : place],
    changed: {id},
    struck: {if (old.rollsBackWithSnapshots) id},
    placeId: id,
    layOut: true,
  );
}

/// Adds a route between the places [fromId] and [toId], or changes the one
/// they have. [direction] is the way from [fromId] to [toId].
///
/// A new route is held by the end that is not from play, when one is not,
/// and otherwise by [fromId]. The place that holds the route becomes the
/// player's.
LocationEdit connectLocations(
  List<Location> places,
  String fromId,
  String toId, {
  String? direction,
  String? distance,
  EngineEnv env = const EngineEnv(),
}) {
  final byId = _byId(places);
  final from = byId[fromId] ?? (throw const LocationNotFoundError());
  final to = byId[toId] ?? (throw const LocationNotFoundError());
  if (fromId == toId) {
    throw const InvalidInputError(
      'A route cannot lead from a place back to itself.',
    );
  }
  final held = _heldBy(places, fromId, toId);
  final holder =
      held ??
      (from.source != LocationSource.play || to.source == LocationSource.play
          ? from
          : to);
  final atFrom = holder.id == fromId;
  final link = {
    'to': atFrom ? toId : fromId,
    'direction': direction == null || atFrom
        ? direction
        : CompassDirection.opposite(direction),
    'distance': distance,
  };
  final links = [
    for (final existing in holder.json['links'] as List)
      if ((existing as Map)['to'] == link['to']) link else existing,
    if (held == null) link,
  ];
  final edited = Location.validate({
    ...holder.json,
    'links': links,
    'source': LocationSource.player,
    'updated_at': env.now(),
  }, env);
  // A place the route joins to the map for the first time is laid out
  // again beside the other end. When both ends are loose, the page's
  // place stays where it is.
  final loose = <String>{
    if (held == null && _loose(places, to)) toId,
    if (held == null && !_loose(places, to) && _loose(places, from)) fromId,
  };
  return _finish(
    before: places,
    after: [for (final place in places) place.id == holder.id ? edited : place],
    changed: {holder.id},
    struck: {if (holder.rollsBackWithSnapshots) holder.id},
    placeId: fromId,
    layOut: held == null,
    loose: loose,
  );
}

/// Removes the route between the places [fromId] and [toId]. The place
/// that held it becomes the player's.
LocationEdit disconnectLocations(
  List<Location> places,
  String fromId,
  String toId, {
  EngineEnv env = const EngineEnv(),
}) {
  final byId = _byId(places);
  if (!byId.containsKey(fromId) || !byId.containsKey(toId)) {
    throw const LocationNotFoundError();
  }
  final holder =
      _heldBy(places, fromId, toId) ??
      (throw const InvalidInputError('Those places have no route.'));
  final other = holder.id == fromId ? toId : fromId;
  final edited = Location.validate({
    ...holder.json,
    'links': [
      for (final link in holder.json['links'] as List)
        if ((link as Map)['to'] != other) link,
    ],
    'source': LocationSource.player,
    'updated_at': env.now(),
  }, env);
  return _finish(
    before: places,
    after: [for (final place in places) place.id == holder.id ? edited : place],
    changed: {holder.id},
    struck: {if (holder.rollsBackWithSnapshots) holder.id},
    placeId: fromId,
  );
}

/// Merges the place [mergeId] (M) into the place [keepId] (K), which
/// becomes the player's.
///
/// K keeps its name, kind, building type, position and dates. M's name and
/// other names become other names of K. K's description and director notes
/// are kept, or M's when K's are blank. K is player-visible, or visited,
/// when either was. K keeps its parent, or takes M's when it was inside M.
/// M's routes move to K, except one to a place K already has a route with
/// and the one between them. Places inside M, and routes to it, move to K.
/// Turns that ended at M are to point at K ([LocationEdit.turnPlaces]).
LocationEdit mergeLocations(
  List<Location> places,
  String keepId,
  String mergeId, {
  EngineEnv env = const EngineEnv(),
}) {
  final byId = _byId(places);
  final keep = byId[keepId] ?? (throw const LocationNotFoundError());
  final merge = byId[mergeId] ?? (throw const LocationNotFoundError());
  if (keepId == mergeId) {
    throw const InvalidInputError('A place cannot be merged into itself.');
  }

  final aliases = <String>[];
  final keys = {locationKey(keep.name)};
  for (final alias in [...keep.aliases, merge.name, ...merge.aliases]) {
    if (keys.add(locationKey(alias))) aliases.add(alias);
  }

  // Every place K is linked with, whichever end holds the link.
  final linked = <String>{
    for (final link in keep.links)
      if (link.to != mergeId) link.to,
    for (final other in places)
      if (other.id != keepId && other.id != mergeId)
        if (other.links.any((link) => link.to == keepId)) other.id,
  };
  final keepLinks = [
    for (final link in keep.json['links'] as List)
      if ((link as Map)['to'] != mergeId) link,
  ];
  for (final link in merge.json['links'] as List) {
    final to = (link as Map)['to'] as String;
    if (to == keepId || !linked.add(to)) continue;
    keepLinks.add(link);
  }

  final parentId = keep.parentId == mergeId
      ? (merge.parentId == keepId ? null : merge.parentId)
      : keep.parentId;
  String pick(String own, String theirs) => pyStrip(own).isEmpty ? theirs : own;
  final kept = Location.validate({
    ...keep.json,
    'aliases': aliases,
    'description': pick(keep.description, merge.description),
    'director_notes': pick(keep.directorNotes, merge.directorNotes),
    'parent_id': parentId,
    'visibility': keep.playerVisible || merge.playerVisible
        ? Visibility.player
        : keep.visibility,
    'discovery':
        keep.discovery == LocationDiscovery.visited ||
            merge.discovery == LocationDiscovery.visited
        ? LocationDiscovery.visited
        : keep.discovery,
    'links': keepLinks,
    'source': LocationSource.player,
    'updated_at': env.now(),
  }, env);

  final changed = <String>{keepId};
  final after = <Location>[];
  for (final place in places) {
    if (place.id == mergeId) continue;
    if (place.id == keepId) {
      after.add(kept);
      continue;
    }
    var touched = false;
    final links = <Object?>[];
    for (final link in place.json['links'] as List) {
      if ((link as Map)['to'] != mergeId) {
        links.add(link);
        continue;
      }
      touched = true;
      // A route that doubles one K has is left out.
      if (linked.add(place.id)) {
        links.add(<String, dynamic>{...link, 'to': keepId});
      }
    }
    final inside = place.parentId == mergeId;
    if (!touched && !inside) {
      after.add(place);
      continue;
    }
    changed.add(place.id);
    after.add(
      place.copyWith({
        if (inside) 'parent_id': keepId,
        'links': links,
        'updated_at': env.now(),
      }),
    );
  }
  return _finish(
    before: places,
    after: after,
    changed: changed,
    removed: {mergeId},
    struck: {mergeId, if (keep.rollsBackWithSnapshots) keepId},
    turnPlaces: {mergeId: keepId},
    placeId: keepId,
  );
}

/// Removes the place [id]. Places inside it lose their parent, and routes
/// to it go; those places keep their source. Turns that ended there are to
/// have no place ([LocationEdit.turnPlaces]).
LocationEdit removeLocation(
  List<Location> places,
  String id, {
  EngineEnv env = const EngineEnv(),
}) {
  if (!_byId(places).containsKey(id)) throw const LocationNotFoundError();
  final rest = [
    for (final place in places)
      if (place.id != id) place,
  ];
  final repaired = withoutMissingReferences(rest);
  return _finish(
    before: places,
    after: repaired,
    changed: {
      for (final (index, place) in repaired.indexed)
        if (!identical(place, rest[index])) place.id,
    },
    removed: {id},
    struck: {id},
    turnPlaces: {id: null},
    placeId: id,
  );
}

/// Removes the places [ids] together (#811), as [removeLocation] removes
/// one: places inside them lose their parent, routes to and from them go,
/// and turns that ended there are to have no place. Throws a
/// [LocationNotFoundError], removing nothing, when one is not a place.
LocationEdit removeLocations(
  List<Location> places,
  Iterable<String> ids, {
  EngineEnv env = const EngineEnv(),
}) {
  final wanted = ids.toSet().toList();
  if (wanted.isEmpty) throw const LocationNotFoundError();
  var current = places;
  final saved = <String>{};
  final removed = <String>{};
  final struck = <String>{};
  final turnPlaces = <String, String?>{};
  for (final id in wanted) {
    final edit = removeLocation(current, id, env: env);
    current = edit.places;
    saved.addAll(edit.saved.map((place) => place.id));
    removed.addAll(edit.removedIds);
    struck.addAll(edit.struckIds);
    turnPlaces.addAll(edit.turnPlaces);
  }
  saved.removeAll(removed);
  return LocationEdit(
    places: current,
    saved: [
      for (final place in current)
        if (saved.contains(place.id)) place,
    ],
    removedIds: removed,
    struckIds: struck,
    turnPlaces: turnPlaces,
    placeId: wanted.first,
  );
}

/// [outline] with every scene at the place [fromId] moved to [toId], or
/// to no place when [toId] is null (the place was removed), or the same
/// object when no scene is there. Its version is kept.
OutlineDraft outlineWithPlaceMoved(
  OutlineDraft outline,
  String fromId,
  String? toId,
) {
  final scenes = outline.json['scenes'] as List;
  if (!scenes.any((scene) => (scene as Map)['location_id'] == fromId)) {
    return outline;
  }
  return OutlineDraft.validate({
    ...outline.json,
    'scenes': [
      for (final scene in scenes)
        (scene as Map)['location_id'] == fromId
            ? {...scene, 'location_id': toId}
            : scene,
    ],
  });
}

Map<String, Location> _byId(List<Location> places) {
  final byId = <String, Location>{};
  for (final place in places) {
    byId.putIfAbsent(place.id, () => place);
  }
  return byId;
}

/// The place that holds the link between [a] and [b], or null.
Location? _heldBy(List<Location> places, String a, String b) {
  for (final place in places) {
    if (place.id == a && place.links.any((link) => link.to == b)) return place;
    if (place.id == b && place.links.any((link) => link.to == a)) return place;
  }
  return null;
}

/// Whether [place] is joined to nothing: it has no parent, no routes and
/// nothing inside it.
bool _loose(List<Location> places, Location place) {
  if (place.parentId != null || place.links.isNotEmpty) return false;
  for (final other in places) {
    if (other.id == place.id) continue;
    if (other.parentId == place.id) return false;
    if (other.links.any((link) => link.to == place.id)) return false;
  }
  return true;
}

/// A name and other names, trimmed, with blank and repeated other names
/// and one that is the name left out.
(String, List<String>) _names(String name, List<String> aliases) {
  final trimmed = pyStrip(name);
  if (trimmed.isEmpty) throw const InvalidInputError('A place needs a name.');
  if (pyLen(trimmed) > _nameLength) {
    throw const InvalidInputError(
      'A place name can be at most $_nameLength characters.',
    );
  }
  final keys = {locationKey(trimmed)};
  final kept = <String>[];
  for (final alias in aliases) {
    final other = pyStrip(alias);
    if (other.isEmpty) continue;
    if (pyLen(other) > _nameLength) {
      throw const InvalidInputError(
        'Another name can be at most $_nameLength characters.',
      );
    }
    if (keys.add(locationKey(other))) kept.add(other);
  }
  return (trimmed, kept);
}

String _description(String description) {
  final trimmed = pyStrip(description);
  if (pyLen(trimmed) > _descriptionLength) {
    throw const InvalidInputError(
      'A description can be at most $_descriptionLength characters.',
    );
  }
  return trimmed;
}

String _problemKey(LocationProblem problem) =>
    '${problem.code}\n${problem.locationId}\n${problem.otherId}';

/// The edit from [before] to [after]: refused when it adds a problem, and
/// laid out when [layOut] is set and the places fit. [loose] places lose
/// their position first, so the layout puts them by their new neighbour.
LocationEdit _finish({
  required List<Location> before,
  required List<Location> after,
  required Set<String> changed,
  required String placeId,
  Set<String> removed = const {},
  Set<String> struck = const {},
  Map<String, String?> turnPlaces = const {},
  bool layOut = false,
  Set<String> loose = const {},
}) {
  final known = {
    for (final problem in locationProblems(before)) _problemKey(problem),
  };
  final problems = locationProblems(after);
  final added = [
    for (final problem in problems)
      if (!known.contains(_problemKey(problem))) problem,
  ];
  if (added.isNotEmpty) throw LocationMapError(added);

  var places = after;
  final saved = {...changed};
  if (layOut && problems.isEmpty) {
    final layout = layOutMap(
      LocationMap([
        for (final place in after)
          loose.contains(place.id) && !place.pinned
              ? place.copyWith({'position': null})
              : place,
      ]),
    );
    places = layout.map.locations;
    saved.addAll([for (final place in layout.placed) place.id]);
  }
  return LocationEdit(
    places: places,
    saved: [
      for (final place in places)
        if (saved.contains(place.id)) place,
    ],
    removedIds: removed,
    struckIds: struck,
    turnPlaces: turnPlaces,
    placeId: placeId,
  );
}

bool _same(Object? a, Object? b) {
  if (a is Map && b is Map) {
    return a.length == b.length &&
        a.keys.every((key) => b.containsKey(key) && _same(a[key], b[key]));
  }
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!_same(a[i], b[i])) return false;
    }
    return true;
  }
  return a == b;
}
