/// The places of a campaign, and the rules a campaign's places must keep
/// (ADR-011).
///
/// A [Location] is one place. It may be inside another place, and it holds
/// links to other places. A [LocationMap] is a campaign's places together,
/// checked: every parent and link target exists, no place is inside
/// itself, no two places are linked twice, and a name finds one place.
///
/// The backend has no counterpart to this (ADR-009: new engine features
/// are built here), so this has no parity fixtures and its schemas are not
/// in `engineSchemas`.
library;

import 'errors.dart';
import 'models.dart';
import 'py_text.dart';
import 'schema.dart';

/// What kind of place a location is.
abstract final class LocationKind {
  static const region = 'region';
  static const settlement = 'settlement';
  static const building = 'building';
  static const room = 'room';
  static const wilderness = 'wilderness';
  static const other = 'other';
  static const values = [region, settlement, building, room, wilderness, other];
}

/// What a building is, which picks its marker on the map. Only a place
/// whose kind is [LocationKind.building] has one.
abstract final class BuildingType {
  static const castle = 'castle';
  static const manor = 'manor';
  static const house = 'house';
  static const inn = 'inn';
  static const tavern = 'tavern';
  static const values = [castle, manor, house, inn, tavern];
}

/// Whether the player character has been to a place, or only heard of it.
abstract final class LocationDiscovery {
  static const visited = 'visited';
  static const heardOf = 'heard_of';
  static const values = [visited, heardOf];
}

/// Where a location came from.
abstract final class LocationSource {
  /// A turn, or an outline's scene, proposed it.
  static const play = 'play';

  /// It was imported with a character card.
  static const card = 'card';

  /// It was imported from a lorebook.
  static const lorebook = 'lorebook';

  /// The player added it by hand.
  static const player = 'player';

  /// It was kept from "Build map from the story so far".
  static const story = 'story';

  static const values = [play, card, lorebook, player, story];
}

/// The eight compass points a link may give.
abstract final class CompassDirection {
  static const north = 'north';
  static const northEast = 'north_east';
  static const east = 'east';
  static const southEast = 'south_east';
  static const south = 'south';
  static const southWest = 'south_west';
  static const west = 'west';
  static const northWest = 'north_west';

  /// Clockwise from north.
  static const values = [
    north,
    northEast,
    east,
    southEast,
    south,
    southWest,
    west,
    northWest,
  ];

  /// The direction that points the other way: north for south.
  static String opposite(String direction) {
    final index = values.indexOf(direction);
    if (index < 0) {
      throw ArgumentError.value(direction, 'direction', 'not a compass point');
    }
    return values[(index + 4) % values.length];
  }
}

/// Whether the player has decided about a place a turn found (#804): a place
/// they have not decided about is [suggested], one they turned down is
/// [skipped]. A place on the map has neither.
abstract final class LocationSuggestion {
  static const suggested = 'suggested';
  static const skipped = 'skipped';
  static const values = [suggested, skipped];
}

/// How far apart two linked places are, roughly.
abstract final class LinkDistance {
  static const near = 'near';
  static const medium = 'medium';
  static const far = 'far';
  static const values = [near, medium, far];
}

// The class below has a getter named `schemaVersion`, which hides the
// constant inside it.
const _modelVersion = schemaVersion;
const _name = StrType(min: 1, max: 200);
const _longText = StrType(max: 2000);
const _coordinate = FloatType();

Field _nullable(String name, FieldType type) =>
    Field(name, type.nullable, orElse: (_) => null);

/// Where a place is drawn on the map, in map units. The layout sets it.
class MapPosition extends EngineModel {
  const MapPosition.raw(super.json);
  factory MapPosition.validate(
    Object? input, [
    EngineEnv env = const EngineEnv(),
  ]) => MapPosition.raw(schema.validate(input, env));

  // FloatType refuses NaN and infinity (#605), so a position is finite.
  static final schema = Schema('MapPosition', [
    Field('x', _coordinate),
    Field('y', _coordinate),
  ]);

  double get x => (json['x'] as num).toDouble();
  double get y => (json['y'] as num).toDouble();
}

/// A link from the location that holds it to another: a route, or simply
/// that one lies in some direction from the other.
///
/// [direction] is the way from the holder to [to]: a link on the village
/// with `to` the mill and the direction north says the mill is north of
/// the village. It also says the village is south of the mill, so the mill
/// holds no link back (see [LocationMap.routesOf]).
class LocationLink extends EngineModel {
  const LocationLink.raw(super.json);
  factory LocationLink.validate(
    Object? input, [
    EngineEnv env = const EngineEnv(),
  ]) => LocationLink.raw(schema.validate(input, env));

  static final schema = Schema('LocationLink', [
    Field('to', const UuidType()),
    _nullable('direction', const EnumType(CompassDirection.values)),
    _nullable('distance', const EnumType(LinkDistance.values)),
  ]);

  /// The ID of the location this leads to.
  String get to => json['to'] as String;

  /// One of [CompassDirection.values], or null when it is not known.
  String? get direction => json['direction'] as String?;

  /// One of [LinkDistance.values], or null when it is not known.
  String? get distance => json['distance'] as String?;
}

/// A place in a campaign.
///
/// A location alone is checked only against itself: only a building has a
/// building type, it is not its own parent, and it links to another place
/// at most once. Whether its parent
/// and link targets exist is checked by [LocationMap].
class Location extends EngineModel {
  const Location.raw(super.json);
  factory Location.validate(
    Object? input, [
    EngineEnv env = const EngineEnv(),
  ]) => Location.raw(schema.validate(input, env));

  static final schema = Schema(
    'Location',
    [
      Field('id', const UuidType(), orElse: (env) => env.newId()),
      Field('schema_version', const IntType(), orElse: (_) => _modelVersion),
      Field('name', _name),
      Field('aliases', const ListType(_name), orElse: (_) => <dynamic>[]),
      Field(
        'kind',
        const EnumType(LocationKind.values),
        orElse: (_) => LocationKind.other,
      ),
      _nullable('building_type', const EnumType(BuildingType.values)),
      Field('description', _longText, orElse: (_) => ''),
      Field('director_notes', _longText, orElse: (_) => ''),
      _nullable('parent_id', const UuidType()),
      // A place is never shown to the player by default, as with facts.
      Field(
        'visibility',
        const EnumType(Visibility.values),
        orElse: (_) => Visibility.director,
      ),
      Field(
        'discovery',
        const EnumType(LocationDiscovery.values),
        orElse: (_) => LocationDiscovery.heardOf,
      ),
      _nullable('position', ModelType(() => MapPosition.schema)),
      // Set when the player put the place where it is (#353): the layout
      // never moves it.
      Field('pinned', const BoolType(), orElse: (_) => false),
      Field(
        'links',
        ListType(ModelType(() => LocationLink.schema)),
        orElse: (_) => <dynamic>[],
      ),
      // Required: the source decides whether a snapshot restore removes the
      // place, so it is never guessed.
      Field('source', const EnumType(LocationSource.values)),
      _nullable('source_turn_id', const RefType()),
      // Device only (#804): left out of a place on the map.
      _nullable('suggestion', const EnumType(LocationSuggestion.values)),
      Field('created_at', const TimeType(), orElse: (env) => env.now()),
      Field('updated_at', const TimeType(), orElse: (env) => env.now()),
    ],
    after: (value) {
      final id = value['id'];
      if (value['building_type'] != null &&
          value['kind'] != LocationKind.building) {
        return 'only a building has a building type';
      }
      if (value['parent_id'] == id) return 'a location cannot be inside itself';
      final targets = <Object?>{};
      for (final link in value['links'] as List) {
        final to = (link as Map)['to'];
        if (to == id) return 'a location cannot link to itself';
        if (!targets.add(to)) {
          return 'a location links to another location only once';
        }
      }
      return null;
    },
    omittedWhenNull: const {'suggestion'},
  );

  /// This location with [changes] to its fields, not validated.
  Location copyWith(Map<String, dynamic> changes) =>
      Location.raw(schema.updated(json, changes));

  String get id => json['id'] as String;
  int get schemaVersion => json['schema_version'] as int;
  String get name => json['name'] as String;

  /// Other names the place goes by. A mention of any of them means this
  /// place.
  List<String> get aliases => (json['aliases'] as List).cast<String>();

  /// One of [LocationKind.values].
  String get kind => json['kind'] as String;

  /// One of [BuildingType.values], or null: a building of no particular
  /// type, or a place that is not a building.
  String? get buildingType => json['building_type'] as String?;

  /// What the player may read about the place, once they may know of it.
  String get description => json['description'] as String;

  /// Notes for the director only.
  String get directorNotes => json['director_notes'] as String;

  /// The ID of the place this one is inside, or null.
  String? get parentId => json['parent_id'] as String?;

  /// One of [Visibility.values].
  String get visibility => json['visibility'] as String;

  /// Whether the player may know the place exists.
  bool get playerVisible => visibility == Visibility.player;

  /// One of [LocationDiscovery.values].
  String get discovery => json['discovery'] as String;

  /// Where the place is drawn, or null until the layout has placed it.
  MapPosition? get position => _maybe('position', MapPosition.raw);

  /// Whether the player put the place where it is on the map (#353). The
  /// layout leaves a pinned place where it is, and arranges new places
  /// around it.
  bool get pinned => json['pinned'] as bool;

  /// The links this location holds. Links that other locations hold to
  /// this one are not here: read both with [LocationMap.routesOf].
  List<LocationLink> get links => [
    for (final link in json['links'] as List)
      LocationLink.raw(link as Map<String, dynamic>),
  ];

  /// One of [LocationSource.values].
  String get source => json['source'] as String;

  /// Whether restoring a snapshot puts this place back as the snapshot
  /// held it, or removes it when the snapshot is older than the place.
  /// Only places from play are: the rest were made outside the turns.
  bool get rollsBackWithSnapshots => source == LocationSource.play;

  /// One of [LocationSuggestion.values] while the player has not added the
  /// place to the map, or null for a place on the map (#804).
  String? get suggestion => json['suggestion'] as String?;

  /// Whether the place is on the map: the player added it, or it never
  /// asked. A place that is not is kept with the campaign but is not on the
  /// map, in the lists, in the prompt, or in any route or layout.
  bool get onMap => suggestion == null;

  /// This place without its suggestion.
  Location get addedToMap => Location.raw({
    for (final entry in json.entries)
      if (entry.key != 'suggestion') entry.key: entry.value,
  });

  /// The turn that first proposed the place, when a turn did.
  String? get sourceTurnId => json['source_turn_id'] as String?;
  String get createdAt => json['created_at'] as String;
  String get updatedAt => json['updated_at'] as String;

  T? _maybe<T>(String key, T Function(Map<String, dynamic>) wrap) {
    final value = json[key];
    return value == null ? null : wrap(value as Map<String, dynamic>);
  }
}

const _articles = {'the', 'a', 'an'};
final _spaces = RegExp(r'\s+');

/// [name] as two place names are compared: trimmed, in one case, with its
/// spaces run together and a leading "the", "a" or "an" left out. "The
/// Rusty Anchor" and "rusty  anchor" are one name. An article that is the
/// whole name is kept.
String locationKey(String name) {
  final words = pyStrip(name).toLowerCase().split(_spaces);
  if (words.length > 1 && _articles.contains(words.first)) words.removeAt(0);
  return words.join(' ');
}

/// What is wrong between the locations of a campaign.
abstract final class LocationProblemCode {
  static const duplicateId = 'duplicate_id';
  static const parentMissing = 'parent_missing';
  static const containmentLoop = 'containment_loop';
  static const linkTargetMissing = 'link_target_missing';
  static const linkToSelf = 'link_to_self';
  static const linkDuplicate = 'link_duplicate';
  static const nameTaken = 'name_taken';
}

/// One problem [locationProblems] found.
class LocationProblem {
  const LocationProblem(this.code, this.locationId, [this.otherId]);

  /// One of the [LocationProblemCode] words.
  final String code;

  /// The location that has the problem.
  final String locationId;

  /// The other location involved, when there is one: the missing parent
  /// or link target, the other end of a doubled link, or the place that
  /// already has the name.
  final String? otherId;

  /// The problem in words. It names no place, so it is safe to show when
  /// the places came from a model.
  String get message => switch (code) {
    LocationProblemCode.duplicateId => 'Two places have the same ID.',
    LocationProblemCode.parentMissing =>
      'A place is inside a place that does not exist.',
    LocationProblemCode.containmentLoop => 'A place cannot be inside itself.',
    LocationProblemCode.linkTargetMissing =>
      'A route leads to a place that does not exist.',
    LocationProblemCode.linkToSelf =>
      'A route cannot lead from a place back to itself.',
    LocationProblemCode.linkDuplicate =>
      'Two places are joined by more than one route.',
    LocationProblemCode.nameTaken => 'Two places share a name.',
    _ => 'The places do not fit together.',
  };

  @override
  String toString() =>
      '$code: $locationId${otherId == null ? '' : ' ($otherId)'}';
}

/// The locations of a campaign do not fit together. [problems] lists
/// every problem; [message] is the first one's.
class LocationMapError extends InvalidInputError {
  LocationMapError(this.problems) : super(problems.first.message);

  final List<LocationProblem> problems;

  @override
  String toString() => 'LocationMapError: ${problems.join('; ')}';
}

String _pair(String a, String b) => a.compareTo(b) <= 0 ? '$a\n$b' : '$b\n$a';

/// Everything wrong between [locations], a campaign's places, in the order
/// the places are given. Empty when they fit together.
///
/// - Each place has its own ID.
/// - A place's parent exists, and following parents never comes back to
///   the place.
/// - A link's target exists and is another place, and two places are
///   linked at most once, whichever of them holds the link.
/// - A name or alias, compared as [locationKey] gives it, belongs to one
///   place only.
List<LocationProblem> locationProblems(Iterable<Location> locations) {
  final problems = <LocationProblem>[];
  final byId = <String, Location>{};
  final unique = <Location>[];
  for (final location in locations) {
    if (byId.containsKey(location.id)) {
      problems.add(
        LocationProblem(
          LocationProblemCode.duplicateId,
          location.id,
          location.id,
        ),
      );
      continue;
    }
    byId[location.id] = location;
    unique.add(location);
  }

  final linked = <String>{};
  final names = <String, String>{};
  for (final location in unique) {
    final parent = location.parentId;
    if (parent != null && !byId.containsKey(parent)) {
      problems.add(
        LocationProblem(LocationProblemCode.parentMissing, location.id, parent),
      );
    }
    final seen = {location.id};
    for (var next = parent; next != null; next = byId[next]?.parentId) {
      if (next == location.id) {
        problems.add(
          LocationProblem(
            LocationProblemCode.containmentLoop,
            location.id,
            parent,
          ),
        );
        break;
      }
      // A loop further up, which this place is not part of.
      if (!seen.add(next)) break;
    }

    for (final link in location.links) {
      if (link.to == location.id) {
        problems.add(
          LocationProblem(LocationProblemCode.linkToSelf, location.id, link.to),
        );
      } else if (!byId.containsKey(link.to)) {
        problems.add(
          LocationProblem(
            LocationProblemCode.linkTargetMissing,
            location.id,
            link.to,
          ),
        );
      } else if (!linked.add(_pair(location.id, link.to))) {
        problems.add(
          LocationProblem(
            LocationProblemCode.linkDuplicate,
            location.id,
            link.to,
          ),
        );
      }
    }

    final clashes = <String>{};
    for (final name in [location.name, ...location.aliases]) {
      final owner = names.putIfAbsent(locationKey(name), () => location.id);
      if (owner != location.id && clashes.add(owner)) {
        problems.add(
          LocationProblem(LocationProblemCode.nameTaken, location.id, owner),
        );
      }
    }
  }
  return problems;
}

/// [locations] with every parent and link that names a place not among
/// them taken out. A location that loses one is a changed copy; the others
/// are returned as they are, so `identical` tells which changed.
///
/// A snapshot restore uses this: it removes places from play that are
/// newer than the snapshot, and a place it keeps must not point at them.
List<Location> withoutMissingReferences(List<Location> locations) {
  final ids = {for (final location in locations) location.id};
  return [
    for (final location in locations)
      if ((location.parentId != null && !ids.contains(location.parentId)) ||
          location.links.any((link) => !ids.contains(link.to)))
        location.copyWith({
          'parent_id': ids.contains(location.parentId)
              ? location.parentId
              : null,
          'links': [
            for (final link in location.json['links'] as List)
              if (ids.contains((link as Map)['to'])) link,
          ],
        })
      else
        location,
  ];
}

/// A link between two places, read from one of them.
class LocationRoute {
  const LocationRoute({
    required this.from,
    required this.to,
    required this.heldBy,
    this.direction,
    this.distance,
  });

  /// The ID of the place the route is read from.
  final String from;

  /// The ID of the place at the other end.
  final String to;

  /// The way from [from] to [to], one of [CompassDirection.values], or
  /// null when it is not known.
  final String? direction;

  /// One of [LinkDistance.values], or null when it is not known.
  final String? distance;

  /// The ID of the location whose `links` hold the link: [from] or [to].
  /// This is the one record to change when the route changes.
  final String heldBy;
}

/// The places of one campaign, checked by [locationProblems].
class LocationMap {
  /// Throws a [LocationMapError] when [locations] do not fit together.
  factory LocationMap(Iterable<Location> locations) {
    final all = List<Location>.unmodifiable(locations);
    final problems = locationProblems(all);
    if (problems.isNotEmpty) throw LocationMapError(problems);
    return LocationMap._(all);
  }

  LocationMap._(this.locations)
    : _byId = {for (final location in locations) location.id: location},
      _byName = {
        for (final location in locations)
          for (final name in [location.name, ...location.aliases])
            locationKey(name): location,
      };

  /// The places, in the order they were given.
  final List<Location> locations;
  final Map<String, Location> _byId;
  final Map<String, Location> _byName;

  bool get isEmpty => locations.isEmpty;

  /// The place with the ID [id], or null.
  Location? operator [](String id) => _byId[id];

  /// The place [name] means: the one with that name or alias, compared as
  /// [locationKey] gives them. Null when there is none.
  Location? find(String name) => _byName[locationKey(name)];

  /// The place [location] is inside, or null.
  Location? parentOf(Location location) =>
      location.parentId == null ? null : _byId[location.parentId];

  /// The places directly inside the place with the ID [id].
  List<Location> childrenOf(String id) => [
    for (final location in locations)
      if (location.parentId == id) location,
  ];

  /// The places [location] is inside, nearest first.
  List<Location> ancestorsOf(Location location) => [
    for (var next = parentOf(location); next != null; next = parentOf(next))
      next,
  ];

  /// Every link of the place with the ID [id], read from that place:
  /// those it holds, then those other places hold to it, with their
  /// direction turned round.
  List<LocationRoute> routesOf(String id) {
    final place = _byId[id];
    if (place == null) return const [];
    return [
      for (final link in place.links)
        LocationRoute(
          from: id,
          to: link.to,
          heldBy: id,
          direction: link.direction,
          distance: link.distance,
        ),
      for (final other in locations)
        for (final link in other.links)
          if (link.to == id)
            LocationRoute(
              from: id,
              to: other.id,
              heldBy: other.id,
              direction: link.direction == null
                  ? null
                  : CompassDirection.opposite(link.direction!),
              distance: link.distance,
            ),
    ];
  }

  /// The link between the places with the IDs [from] and [to], read from
  /// [from], or null when they are not linked.
  LocationRoute? routeBetween(String from, String to) {
    for (final route in routesOf(from)) {
      if (route.to == to) return route;
    }
    return null;
  }
}
