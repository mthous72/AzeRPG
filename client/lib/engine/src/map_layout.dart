/// Where each place of a campaign is drawn on the map (#348, ADR-011).
///
/// Places are known by their relationships ("north of the village",
/// "inside the keep"), not by coordinates. [layOutMap] gives a position to
/// every place that has none, from those relationships. It uses no model
/// and no randomness: the same places always give the same positions.
///
/// A position is in map units. `x` grows to the east and `y` to the south,
/// as a canvas draws, so north of a place is a smaller `y`.
library;

import 'dart:math';

import 'locations.dart';

/// The closest two places are put, centre to centre.
const mapMinimumGap = 1.0;

/// How far a place inside another is put from it, for the first ring of
/// such places. Each further ring is this much further out.
const mapChildGap = 1.25;

/// How far along a link a place is put, for each [LinkDistance].
const mapLinkLengths = {
  LinkDistance.near: 4.0,
  LinkDistance.medium: 7.0,
  LinkDistance.far: 11.0,
};

/// The length of a link that gives no distance.
const mapDefaultLinkLength = 4.0;

/// How far east of the connected places the unconnected ones are put.
const mapClusterMargin = 6.0;

/// How many places a column of the unconnected cluster holds.
const mapClusterRows = 4;

/// The gap between places in the unconnected cluster.
const mapClusterGap = 2.0;

const _diagonal = 0.7071067811865476;

/// One step in each compass direction, with `y` growing to the south.
const _steps = <String, (double, double)>{
  CompassDirection.north: (0, -1),
  CompassDirection.northEast: (_diagonal, -_diagonal),
  CompassDirection.east: (1, 0),
  CompassDirection.southEast: (_diagonal, _diagonal),
  CompassDirection.south: (0, 1),
  CompassDirection.southWest: (-_diagonal, _diagonal),
  CompassDirection.west: (-1, 0),
  CompassDirection.northWest: (-_diagonal, -_diagonal),
};

/// What [layOutMap] gives back.
class MapLayout {
  const MapLayout(this.map, this.placed);

  /// Every place, each with a position.
  final LocationMap map;

  /// The places this run gave a position to, in the order it placed them.
  /// These are the ones to save; the rest are as they were.
  final List<Location> placed;
}

typedef _Point = (double, double);

double _round(double value) {
  final rounded = (value * 1000).roundToDouble() / 1000;
  // Not -0.0, which would be written as "-0.0".
  return rounded == 0 ? 0 : rounded;
}

_Point _at(double x, double y) => (_round(x), _round(y));

double _distanceSquared(_Point a, _Point b) {
  final dx = a.$1 - b.$1;
  final dy = a.$2 - b.$2;
  return dx * dx + dy * dy;
}

/// The spot nearest to ([x], [y]) that is [mapMinimumGap] or more from every
/// place of [map] but [exceptId]: ([x], [y]) itself when it is free, then
/// the points of each ring round it, from north clockwise (#353).
(double, double) nearestFreeSpot(
  LocationMap map,
  String exceptId,
  double x,
  double y,
) {
  final taken = [
    for (final location in map.locations)
      if (location.id != exceptId)
        if (location.position case final position?) (position.x, position.y),
  ];
  const reach = (mapMinimumGap - 1e-6) * (mapMinimumGap - 1e-6);
  bool free(_Point point) =>
      taken.every((other) => _distanceSquared(point, other) >= reach);
  final ideal = _at(x, y);
  if (free(ideal)) return ideal;
  for (var ring = 1; ; ring++) {
    final count = 8 * ring;
    final radius = ring * mapMinimumGap;
    for (var slot = 0; slot < count; slot++) {
      final angle = 2 * pi * slot / count;
      final point = _at(
        ideal.$1 + radius * sin(angle),
        ideal.$2 - radius * cos(angle),
      );
      if (free(point)) return point;
    }
  }
}

/// [map] with a position for every place that had none.
///
/// A place that already has a position keeps it, so adding a place moves
/// no other, and the map does not reshuffle between turns. The rest are
/// placed one at a time, each from places already on the map:
///
/// 1. **Inside a place that is on the map:** on a ring close around it.
///    When it has a link with a direction to a place inside the same
///    place, it goes close beside that one, the way the link says, so
///    "north of the hall" still reads as north. When that spot is taken,
///    or the link is to a place outside, it goes on the ring, on the side
///    the link points to.
/// 2. **Linked to a place that is on the map:** along the link, as far as
///    its distance says, in its direction. A link with no direction takes
///    the first free compass point beside its neighbour, from north
///    clockwise.
/// 3. **Neither:** the first place of all sits at the origin. Any other
///    starts in a cluster east of the connected places, in columns, until
///    play or the player connects it.
///
/// A spot within [mapMinimumGap] of a place already on the map is not
/// free. The new place is pushed out to the nearest spot that is: first
/// further along its link's direction, then in rings around where it
/// would have been.
///
/// Places are taken in [map]'s order, and a place that can be placed from
/// the map as it stands goes before one that would start a new cluster
/// entry.
MapLayout layOutMap(LocationMap map) {
  final positions = <String, _Point>{
    for (final location in map.locations)
      if (location.position case final position?)
        location.id: (position.x, position.y),
  };
  final waiting = [
    for (final location in map.locations)
      if (location.position == null) location,
  ];
  if (waiting.isEmpty) return MapLayout(map, const []);

  final routes = {
    for (final location in map.locations)
      location.id: map.routesOf(location.id),
  };
  final hasChildren = {
    for (final location in map.locations)
      if (location.parentId case final parent?) parent,
  };
  bool connected(Location location) =>
      location.parentId != null ||
      hasChildren.contains(location.id) ||
      routes[location.id]!.isNotEmpty;

  bool free(_Point point) {
    const reach = (mapMinimumGap - 1e-6) * (mapMinimumGap - 1e-6);
    for (final taken in positions.values) {
      if (_distanceSquared(point, taken) < reach) return false;
    }
    return true;
  }

  /// The free spot nearest to [ideal]: [ideal], then the points of each
  /// ring around it, from north clockwise.
  _Point nearestFree(_Point ideal) {
    if (free(ideal)) return ideal;
    for (var ring = 1; ; ring++) {
      final count = 8 * ring;
      final radius = ring * mapMinimumGap;
      for (var slot = 0; slot < count; slot++) {
        final angle = 2 * pi * slot / count;
        final point = _at(
          ideal.$1 + radius * sin(angle),
          ideal.$2 - radius * cos(angle),
        );
        if (free(point)) return point;
      }
    }
  }

  _Point along(_Point from, String direction, double length) {
    final (dx, dy) = _steps[direction]!;
    return _at(from.$1 + dx * length, from.$2 + dy * length);
  }

  double lengthOf(LocationRoute route) =>
      mapLinkLengths[route.distance] ?? mapDefaultLinkLength;

  /// A spot on the rings around [centre], the innermost ring with a free
  /// one: the free spot nearest to [hint], or the first from north
  /// clockwise.
  _Point around(_Point centre, _Point? hint) {
    for (var ring = 1; ; ring++) {
      final count = 6 * ring;
      final radius = ring * mapChildGap;
      _Point? best;
      for (var slot = 0; slot < count; slot++) {
        final angle = 2 * pi * slot / count;
        final point = _at(
          centre.$1 + radius * sin(angle),
          centre.$2 - radius * cos(angle),
        );
        if (!free(point)) continue;
        if (hint == null) return point;
        if (best == null ||
            _distanceSquared(point, hint) < _distanceSquared(best, hint)) {
          best = point;
        }
      }
      if (best != null) return best;
    }
  }

  /// Where [location] goes from the places already on the map, or null
  /// when none of them says.
  _Point? anchored(Location location) {
    final own = routes[location.id]!;
    final parent = location.parentId;
    if (parent != null) {
      final centre = positions[parent];
      // Its parent is placed first, and it then goes around it.
      if (centre == null) return null;
      _Point? hint;
      var beside = false;
      for (final route in own) {
        final other = positions[route.to];
        if (other == null || route.direction == null) continue;
        // Where the link says this place lies from the other.
        final away = CompassDirection.opposite(route.direction!);
        // Kept close when both are inside the one place, or the other is
        // that place.
        beside = route.to == parent || map[route.to]!.parentId == parent;
        hint = along(other, away, beside ? mapChildGap : lengthOf(route));
        break;
      }
      // Beside the place its link names, when there is room there. A link
      // to a place outside only chooses the side of the ring.
      if (hint != null && beside && free(hint)) return hint;
      return around(centre, hint);
    }
    LocationRoute? undirected;
    for (final route in own) {
      final other = positions[route.to];
      if (other == null) continue;
      if (route.direction == null) {
        undirected ??= route;
        continue;
      }
      // The route is read from the new place, so its direction points at
      // the place on the map: the new place lies the other way from it.
      final direction = CompassDirection.opposite(route.direction!);
      final length = lengthOf(route);
      final ideal = along(other, direction, length);
      if (free(ideal)) return ideal;
      // Pushed further the same way, which keeps the direction true.
      for (var step = 1; step <= 4; step++) {
        final further = along(other, direction, length + step * mapMinimumGap);
        if (free(further)) return further;
      }
      return nearestFree(ideal);
    }
    if (undirected != null) {
      final other = positions[undirected.to]!;
      final length = lengthOf(undirected);
      for (final direction in CompassDirection.values) {
        final beside = along(other, direction, length);
        if (free(beside)) return beside;
      }
      return nearestFree(along(other, CompassDirection.east, length));
    }
    return null;
  }

  /// Where a place that nothing on the map anchors goes.
  _Point unanchored() {
    if (positions.isEmpty) return (0, 0);
    // The cluster sits beside the connected places. Its own places are
    // left out of the measure, so the cluster stays where it began.
    final measured = [
      for (final location in map.locations)
        if (positions[location.id] case final point? when connected(location))
          point,
    ];
    final bounds = measured.isEmpty ? positions.values.toList() : measured;
    final left = bounds.map((point) => point.$1).reduce(max) + mapClusterMargin;
    final top = bounds.map((point) => point.$2).reduce(min);
    for (var index = 0; ; index++) {
      final point = _at(
        left + (index ~/ mapClusterRows) * mapClusterGap,
        top + (index % mapClusterRows) * mapClusterGap,
      );
      if (free(point)) return point;
    }
  }

  final placed = <String, Location>{};
  void put(Location location, _Point point) {
    positions[location.id] = point;
    placed[location.id] = location.copyWith({
      'position': <String, dynamic>{'x': point.$1, 'y': point.$2},
    });
    waiting.remove(location);
  }

  while (waiting.isNotEmpty) {
    var moved = false;
    for (final location in waiting) {
      final point = anchored(location);
      if (point == null) continue;
      put(location, point);
      moved = true;
      break;
    }
    if (moved) continue;
    // Nothing on the map anchors what is left. Start with a place that is
    // inside no other: the places inside it follow it. The first place of
    // all is one that others can be placed from, when there is one.
    final roots = [
      for (final location in waiting)
        if (location.parentId == null) location,
    ];
    final start = positions.isEmpty
        ? roots.firstWhere(connected, orElse: () => roots.first)
        : roots.first;
    put(start, unanchored());
  }

  return MapLayout(
    LocationMap([
      for (final location in map.locations) placed[location.id] ?? location,
    ]),
    placed.values.toList(),
  );
}
