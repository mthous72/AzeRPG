// The map layout: positions from relative places, the same every time,
// with no placed location ever moved (#348, ADR-011).
import 'dart:io';
import 'dart:math';

import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

String id(int n) => '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

Location place(
  int n, {
  int? parent,
  List<Map<String, dynamic>> links = const [],
  (double, double)? at,
}) => Location.validate({
  'id': id(n),
  'name': 'Place $n',
  'parent_id': parent == null ? null : id(parent),
  'links': links,
  'position': at == null ? null : {'x': at.$1, 'y': at.$2},
  'source': 'play',
}, TestEnv());

Map<String, dynamic> link(int to, {String? direction, String? distance}) => {
  'to': id(to),
  'direction': direction,
  'distance': distance,
};

MapLayout layOut(List<Location> locations) => layOutMap(LocationMap(locations));

(double, double) at(MapLayout layout, int n) {
  final position = layout.map[id(n)]!.position!;
  return (position.x, position.y);
}

Map<String, (double, double)> positions(MapLayout layout) => {
  for (final location in layout.map.locations)
    location.id: (location.position!.x, location.position!.y),
};

double distance((double, double) a, (double, double) b) =>
    sqrt(pow(a.$1 - b.$1, 2) + pow(a.$2 - b.$2, 2));

/// The smallest distance between any two places of [layout].
double closest(MapLayout layout) {
  final points = positions(layout).values.toList();
  var least = double.infinity;
  for (var i = 0; i < points.length; i++) {
    for (var j = i + 1; j < points.length; j++) {
      least = min(least, distance(points[i], points[j]));
    }
  }
  return least;
}

/// A map of [count] places with every kind of relationship: directed and
/// undirected links, places inside others, and places joined to nothing.
List<Location> busyMap(int count) => [
  for (var n = 1; n <= count; n++)
    place(
      n,
      parent: n % 5 == 0 ? n - 1 : null,
      links: [
        if (n % 5 != 0 && n % 7 != 0 && n > 1)
          link(
            (n ~/ 2).clamp(1, n - 1),
            direction: n % 3 == 0
                ? null
                : CompassDirection.values[n % CompassDirection.values.length],
            distance: n % 4 == 0
                ? null
                : LinkDistance.values[n % LinkDistance.values.length],
          ),
      ],
    ),
];

void main() {
  test('the first place sits at the origin', () {
    final layout = layOut([place(1)]);

    expect(at(layout, 1), (0.0, 0.0));
    expect(layout.placed.single.id, id(1));
    expect(layOut(const []).placed, isEmpty);
  });

  group('a linked place', () {
    test('goes the way its link points, as far as its distance says', () {
      final layout = layOut([
        place(
          1,
          links: [
            link(2, direction: 'north', distance: 'near'),
            link(3, direction: 'east', distance: 'medium'),
            link(4, direction: 'south_west', distance: 'far'),
            // No distance.
            link(5, direction: 'west'),
          ],
        ),
        place(2),
        place(3),
        place(4),
        place(5),
      ]);

      // North is up the page: a smaller y.
      expect(at(layout, 2), (0.0, -4.0));
      expect(at(layout, 3), (7.0, 0.0));
      expect(at(layout, 4), (-7.778, 7.778));
      expect(at(layout, 5), (-4.0, 0.0));
    });

    test('is placed the same from either end of the link', () {
      // The link is held by the new place: the old one lies south of it.
      final layout = layOut([
        place(1),
        place(
          2,
          links: [link(1, direction: 'south', distance: 'near')],
        ),
      ]);

      expect(at(layout, 2), (0.0, -4.0));
    });

    test(
      'with no direction takes the first free spot beside its neighbour',
      () {
        final layout = layOut([
          place(
            1,
            links: [
              link(2),
              link(3),
              link(4, direction: 'north_east'),
            ],
          ),
          place(2),
          place(3),
          place(4),
        ]);

        // From north, clockwise. North-east is taken by the time 4 is placed
        // only if 4 came first; it did not, so 4 is pushed further out.
        expect(at(layout, 2), (0.0, -4.0));
        expect(at(layout, 3), (2.828, -2.828));
        expect(at(layout, 4), (3.536, -3.536));
      },
    );

    test('is placed through a chain, from places placed in the same run', () {
      final layout = layOut([
        place(
          3,
          links: [link(2, direction: 'west', distance: 'near')],
        ),
        place(
          2,
          links: [link(1, direction: 'west', distance: 'near')],
        ),
        place(1),
      ]);

      // Place 3 is first in order and starts at the origin.
      expect(at(layout, 3), (0.0, 0.0));
      expect(at(layout, 2), (-4.0, 0.0));
      expect(at(layout, 1), (-8.0, 0.0));
    });
  });

  group('a place inside another', () {
    test('sits close around it', () {
      final layout = layOut([
        place(1),
        for (var n = 2; n <= 10; n++) place(n, parent: 1),
      ]);

      for (var n = 2; n <= 7; n++) {
        expect(distance(at(layout, n), at(layout, 1)), closeTo(1.25, 0.001));
      }
      // The first ring is full: the next places go on a second ring.
      for (var n = 8; n <= 10; n++) {
        expect(distance(at(layout, n), at(layout, 1)), closeTo(2.5, 0.001));
      }
      expect(at(layout, 2), (0.0, -1.25));
      expect(closest(layout), greaterThanOrEqualTo(mapMinimumGap - 0.001));
    });

    test('follows its parent, wherever the parent is placed', () {
      final layout = layOut([
        place(3, parent: 2),
        place(
          1,
          links: [link(2, direction: 'east', distance: 'far')],
        ),
        place(2),
      ]);

      expect(at(layout, 2), (11.0, 0.0));
      expect(distance(at(layout, 3), at(layout, 2)), closeTo(1.25, 0.001));
    });

    test('takes the side of its parent a link to its neighbour points to', () {
      final layout = layOut([
        place(1),
        place(2, parent: 1),
        place(3, parent: 1, links: [link(2, direction: 'south')]),
      ]);

      // Place 2 is on the north of its parent, and place 3 is north of it.
      expect(at(layout, 2), (0.0, -1.25));
      expect(distance(at(layout, 3), at(layout, 1)), closeTo(2.5, 0.001));
      expect(at(layout, 3), (0.0, -2.5));
    });
    test('stays by its parent when its link is to a place outside', () {
      final layout = layOut([
        place(1),
        place(
          2,
          links: [link(1, direction: 'west', distance: 'far')],
        ),
        // Inside place 1, and west of place 2, which is far to the east.
        place(3, parent: 1, links: [link(2, direction: 'east')]),
        // Inside place 1, and east of nothing: the first free spot.
        place(4, parent: 1),
      ]);

      expect(at(layout, 2), (11.0, 0.0));
      expect(distance(at(layout, 3), at(layout, 1)), closeTo(1.25, 0.001));
      // On the east side of its parent, which faces place 2.
      expect(at(layout, 3).$1, greaterThan(1.0));
      expect(at(layout, 4), (0.0, -1.25));
    });
  });

  group('a place joined to nothing', () {
    test('goes in a cluster east of the connected places', () {
      final layout = layOut([
        place(
          1,
          links: [link(2, direction: 'east', distance: 'near')],
        ),
        place(2),
        for (var n = 3; n <= 8; n++) place(n),
      ]);

      // East of the easternmost connected place, level with the top.
      expect(at(layout, 3), (10.0, 0.0));
      expect(at(layout, 4), (10.0, 2.0));
      expect(at(layout, 6), (10.0, 6.0));
      // A new column after four.
      expect(at(layout, 7), (12.0, 0.0));
      expect(at(layout, 8), (12.0, 2.0));
    });

    test('joins the cluster where it began, when added later', () {
      final first = layOut([
        place(
          1,
          links: [link(2, direction: 'east', distance: 'near')],
        ),
        place(2),
        place(3),
      ]);

      final second = layOut([...first.map.locations, place(4)]);

      expect(at(second, 3), (10.0, 0.0));
      expect(at(second, 4), (10.0, 2.0));
    });

    test('is not the origin when another place can anchor the map', () {
      final layout = layOut([
        place(1),
        place(2, links: [link(3, direction: 'north')]),
        place(3),
      ]);

      expect(at(layout, 2), (0.0, 0.0));
      expect(at(layout, 3), (0.0, -4.0));
      expect(at(layout, 1), (6.0, -4.0));
    });
  });

  group('places that would overlap', () {
    test('are pushed apart, further along the link first', () {
      final layout = layOut([
        place(1, at: (0, 0)),
        place(2, at: (0, -4)),
        place(
          3,
          links: [link(1, direction: 'south', distance: 'near')],
        ),
      ]);

      // Due north of place 1 still, one gap past the place in the way.
      expect(at(layout, 3), (0.0, -5.0));
    });

    test('take the nearest free spot when the link is blocked all the way', () {
      final layout = layOut([
        place(1, at: (0, 0)),
        for (var n = 0; n <= 4; n++) place(10 + n, at: (0, -4.0 - n)),
        place(
          3,
          links: [link(1, direction: 'south', distance: 'near')],
        ),
      ]);

      expect(closest(layout), greaterThanOrEqualTo(mapMinimumGap - 0.001));
      expect(distance(at(layout, 3), (0, -4)), closeTo(1.0, 0.001));
    });

    test('never end up closer than the minimum gap', () {
      final layout = layOut(busyMap(100));

      expect(positions(layout), hasLength(100));
      expect(closest(layout), greaterThanOrEqualTo(mapMinimumGap - 0.001));
    });
  });

  group('the layout', () {
    test('is the same every time for the same places', () {
      final first = layOut(busyMap(100));
      final second = layOut(busyMap(100));

      expect(positions(second), positions(first));
      expect(
        [for (final location in second.placed) location.id],
        [for (final location in first.placed) location.id],
      );
    });

    test('leaves every placed location where it was when one is added', () {
      var layout = layOut(busyMap(1));
      for (var count = 2; count <= 60; count++) {
        final before = positions(layout);
        final all = busyMap(count);
        // What is saved, and the one new place with no position yet.
        final next = layOut([...layout.map.locations, all.last]);

        expect(next.placed.single.id, all.last.id, reason: 'place $count');
        for (final entry in before.entries) {
          expect(
            positions(next)[entry.key],
            entry.value,
            reason: 'adding place $count moved ${entry.key}',
          );
        }
        layout = next;
      }
      expect(closest(layout), greaterThanOrEqualTo(mapMinimumGap - 0.001));
    });

    test(
      'changes nothing, and places nothing, once every place has a spot',
      () {
        final first = layOut(busyMap(30));
        final again = layOutMap(first.map);

        expect(again.placed, isEmpty);
        expect(positions(again), positions(first));
      },
    );

    test('keeps a saved position, however odd, and changes no other field', () {
      final saved = place(1, at: (123.456789, -0.5));
      final layout = layOut([
        saved,
        place(
          2,
          links: [link(1, direction: 'west', distance: 'near')],
        ),
      ]);

      expect(layout.map[id(1)]!.json, saved.json);
      expect(at(layout, 2), (127.457, -0.5));
      expect(layout.placed.single.id, id(2));
      final placed = layout.placed.single.json;
      expect(
        {...placed}..remove('position'),
        {
          ...place(
            2,
            links: [link(1, direction: 'west', distance: 'near')],
          ).json,
        }..remove('position'),
      );
      // What it writes is a valid location.
      expect(Location.validate(placed).json, placed);
    });
  });

  test('the layout file imports no Flutter', () {
    final source = File('lib/engine/src/map_layout.dart').readAsStringSync();
    expect(source, isNot(contains('package:flutter')));
    expect(source, isNot(contains('dart:ui')));
    expect(source, isNot(contains('dart:io')));
  });
}
