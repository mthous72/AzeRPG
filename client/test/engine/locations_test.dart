// The Location model and the rules a campaign's places keep (#344,
// ADR-011).
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

String id(int n) => '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

final village = id(1);
final mill = id(2);
final keep = id(3);
final hall = id(4);

Location place(
  String id,
  String name, {
  String? parent,
  List<String> aliases = const [],
  List<Map<String, dynamic>> links = const [],
  String source = LocationSource.play,
}) => Location.validate({
  'id': id,
  'name': name,
  'aliases': aliases,
  'parent_id': parent,
  'links': links,
  'source': source,
}, TestEnv());

Map<String, dynamic> link(String to, {String? direction, String? distance}) => {
  'to': to,
  'direction': direction,
  'distance': distance,
};

List<String> codes(List<Location> locations) => [
  for (final problem in locationProblems(locations)) problem.code,
];

List<String> issues(Map<String, dynamic> input) {
  try {
    Location.validate(input, TestEnv());
  } on ValidationError catch (error) {
    return [for (final issue in error.issues) issue.toString()];
  }
  return const [];
}

void main() {
  group('a location', () {
    test('needs only a name and a source', () {
      final location = Location.validate({
        'name': '  The Rusty Anchor ',
        'source': 'play',
      }, TestEnv());

      expect(location.json, {
        'id': 'aaaaaaaa-0000-4000-8000-000000000001',
        'schema_version': 1,
        'name': 'The Rusty Anchor',
        'aliases': <dynamic>[],
        'kind': 'other',
        'building_type': null,
        'description': '',
        'director_notes': '',
        'parent_id': null,
        'visibility': 'director',
        'discovery': 'heard_of',
        'position': null,
        'pinned': false,
        'links': <dynamic>[],
        'source': 'play',
        'source_turn_id': null,
        'created_at': '2001-01-01T00:00:00Z',
        'updated_at': '2001-01-01T00:00:00Z',
      });
      // A place is the director's until something says the player knows it.
      expect(location.playerVisible, isFalse);
      expect(location.position, isNull);
    });

    test('reads every field back', () {
      final location = Location.validate({
        'id': village.toUpperCase(),
        'name': 'Saltwick',
        'aliases': ['the village', 'Salt Wick'],
        'kind': 'building',
        'building_type': 'tavern',
        'description': 'A harbour village.',
        'director_notes': 'The harbour master is lying.',
        'parent_id': keep,
        'visibility': 'player',
        'discovery': 'visited',
        'position': {'x': 3, 'y': '-1.5'},
        'links': [link(mill, direction: 'north_east', distance: 'far')],
        'source': 'lorebook',
        'source_turn_id': 'turn-7',
      }, TestEnv());

      expect(location.id, village);
      expect(location.name, 'Saltwick');
      expect(location.aliases, ['the village', 'Salt Wick']);
      expect(location.kind, LocationKind.building);
      expect(location.buildingType, BuildingType.tavern);
      expect(location.description, 'A harbour village.');
      expect(location.directorNotes, 'The harbour master is lying.');
      expect(location.parentId, keep);
      expect(location.playerVisible, isTrue);
      expect(location.discovery, LocationDiscovery.visited);
      expect(location.position!.x, 3.0);
      expect(location.position!.y, -1.5);
      final only = location.links.single;
      expect(only.to, mill);
      expect(only.direction, CompassDirection.northEast);
      expect(only.distance, LinkDistance.far);
      expect(location.source, LocationSource.lorebook);
      expect(location.sourceTurnId, 'turn-7');
      // What it holds is already in its normal form.
      expect(Location.validate(location.json).json, location.json);
    });

    test('must say where it came from', () {
      expect(issues({'name': 'Saltwick'}), [
        'source: Field required (missing)',
      ]);
      expect(issues({'name': 'Saltwick', 'source': 'rumour'}), [
        "source: Input should be 'play', 'card', 'lorebook', 'player' or "
            "'story' (enum)",
      ]);
    });

    test('refuses a name that is empty or too long, and unknown words', () {
      expect(issues({'name': '   ', 'source': 'play'}), hasLength(1));
      expect(issues({'name': 'x' * 201, 'source': 'play'}), hasLength(1));
      expect(
        issues({
          'name': 'Saltwick',
          'source': 'play',
          'aliases': [''],
          'kind': 'city',
          'visibility': 'public',
          'discovery': 'seen',
          'links': [link(mill, direction: 'up', distance: 'close')],
          'campaign_id': 'c',
        }),
        hasLength(7),
      );
    });

    test('has a building type only when it is a building', () {
      for (final type in BuildingType.values) {
        final location = Location.validate({
          'name': 'Somewhere',
          'kind': 'building',
          'building_type': type,
          'source': 'play',
        });
        expect(location.buildingType, type);
      }
      expect(
        issues({
          'name': 'Lantern Woods',
          'kind': 'wilderness',
          'building_type': 'inn',
          'source': 'play',
        }),
        [': Value error, only a building has a building type (value_error)'],
      );
      expect(
        issues({
          'name': 'The Rusty Anchor',
          'kind': 'building',
          'building_type': 'shop',
          'source': 'play',
        }),
        hasLength(1),
      );
    });

    test('is not inside itself and does not link to itself', () {
      expect(
        issues({
          'id': village,
          'name': 'V',
          'source': 'play',
          'parent_id': village,
        }),
        [': Value error, a location cannot be inside itself (value_error)'],
      );
      expect(
        issues({
          'id': village,
          'name': 'V',
          'source': 'play',
          'links': [link(village)],
        }),
        [': Value error, a location cannot link to itself (value_error)'],
      );
    });

    test('links to another location only once', () {
      expect(
        issues({
          'id': village,
          'name': 'V',
          'source': 'play',
          'links': [link(mill, direction: 'north'), link(mill)],
        }),
        [
          ': Value error, a location links to another location only once '
              '(value_error)',
        ],
      );
    });

    test('has a position that is finite', () {
      expect(
        issues({
          'name': 'V',
          'source': 'play',
          'position': {'x': 'inf', 'y': 0},
        }),
        // FloatType refuses it (#605).
        ['position.x: Input should be a finite number (finite_number)'],
      );
    });

    test('rolls back with a snapshot only when it came from play', () {
      for (final source in LocationSource.values) {
        expect(
          place(village, 'V', source: source).rollsBackWithSnapshots,
          source == LocationSource.play,
          reason: source,
        );
      }
    });

    test('copies with changes, keeping only its own fields', () {
      final copy = place(
        village,
        'Saltwick',
      ).copyWith({'discovery': 'visited', 'population': 40});

      expect(copy.discovery, LocationDiscovery.visited);
      expect(copy.name, 'Saltwick');
      expect(copy.json.containsKey('population'), isFalse);
    });
  });

  group('a compass direction', () {
    test('has an opposite, which has it as its opposite', () {
      expect(CompassDirection.opposite('north'), 'south');
      expect(CompassDirection.opposite('north_east'), 'south_west');
      expect(CompassDirection.opposite('east'), 'west');
      expect(CompassDirection.opposite('south_east'), 'north_west');
      for (final direction in CompassDirection.values) {
        expect(
          CompassDirection.opposite(CompassDirection.opposite(direction)),
          direction,
        );
      }
      expect(() => CompassDirection.opposite('up'), throwsArgumentError);
    });
  });

  group('a place name', () {
    test('is compared without case, extra spaces or a leading article', () {
      expect(locationKey('The Rusty Anchor'), 'rusty anchor');
      expect(locationKey('  rusty   ANCHOR '), 'rusty anchor');
      expect(locationKey('An Old Mill'), 'old mill');
      expect(locationKey('a well'), 'well');
      // Only a leading article, and only when a name is left.
      expect(locationKey('Over the Hill'), 'over the hill');
      expect(locationKey('The'), 'the');
      expect(locationKey('Theatre'), 'theatre');
    });
  });

  group('the places of a campaign', () {
    test('fit together when parents and link targets exist', () {
      final map = LocationMap([
        place(village, 'Saltwick', links: [link(mill, direction: 'north')]),
        place(mill, 'The Old Mill', aliases: ['the mill']),
        place(keep, 'Saltwick Keep', parent: village),
        place(hall, 'Great Hall', parent: keep),
      ]);

      expect(map.isEmpty, isFalse);
      expect(map[keep]!.name, 'Saltwick Keep');
      expect(map[id(9)], isNull);
      expect(map.parentOf(map[hall]!)!.id, keep);
      expect(map.parentOf(map[village]!), isNull);
      expect([for (final child in map.childrenOf(village)) child.id], [keep]);
      expect(
        [for (final above in map.ancestorsOf(map[hall]!)) above.id],
        [keep, village],
      );
      expect(LocationMap(const []).isEmpty, isTrue);
    });

    test('find a place by its name or an alias', () {
      final map = LocationMap([
        place(village, 'Saltwick'),
        place(mill, 'The Old Mill', aliases: ['the mill']),
      ]);

      expect(map.find('old mill')!.id, mill);
      expect(map.find(' The  MILL ')!.id, mill);
      expect(map.find('saltwick')!.id, village);
      expect(map.find('the keep'), isNull);
    });

    test('need a parent that exists', () {
      final problems = locationProblems([place(keep, 'Keep', parent: village)]);

      expect(problems.single.code, LocationProblemCode.parentMissing);
      expect(problems.single.locationId, keep);
      expect(problems.single.otherId, village);
    });

    test('cannot be inside each other in a loop', () {
      final loop = [
        place(village, 'A', parent: hall),
        place(keep, 'B', parent: village),
        place(hall, 'C', parent: keep),
        // Inside the loop, but not part of it.
        place(mill, 'D', parent: village),
      ];

      final problems = locationProblems(loop);
      expect([
        for (final problem in problems) problem.code,
      ], List.filled(3, LocationProblemCode.containmentLoop));
      expect(
        [for (final problem in problems) problem.locationId],
        [village, keep, hall],
      );
      // A place that is its own parent, which only unvalidated data holds.
      expect(
        codes([
          place(village, 'A').copyWith({'parent_id': village}),
        ]),
        [LocationProblemCode.containmentLoop],
      );
    });

    test('need link targets that exist, and no link to the place itself', () {
      expect(
        codes([
          place(village, 'A', links: [link(mill)]),
        ]),
        [LocationProblemCode.linkTargetMissing],
      );
      expect(
        codes([
          place(village, 'A').copyWith({
            'links': [link(village)],
          }),
        ]),
        [LocationProblemCode.linkToSelf],
      );
    });

    test('are linked once, whichever place holds the link', () {
      final problems = locationProblems([
        place(village, 'A', links: [link(mill, direction: 'north')]),
        place(mill, 'B', links: [link(village, direction: 'south')]),
      ]);

      expect(problems.single.code, LocationProblemCode.linkDuplicate);
      expect(problems.single.locationId, mill);
      expect(problems.single.otherId, village);
    });

    test('have names that differ after normalising', () {
      expect(
        codes([
          place(village, 'The Rusty Anchor'),
          place(mill, 'rusty anchor'),
        ]),
        [LocationProblemCode.nameTaken],
      );
      // An alias is a name too.
      final problems = locationProblems([
        place(village, 'The Rusty Anchor', aliases: ['the tavern']),
        place(mill, 'Tavern', aliases: ['A Tavern']),
      ]);
      expect(problems.single.code, LocationProblemCode.nameTaken);
      expect(problems.single.locationId, mill);
      expect(problems.single.otherId, village);
      // A place may repeat its own name among its aliases.
      expect(
        codes([
          place(village, 'The Rusty Anchor', aliases: ['rusty anchor']),
        ]),
        isEmpty,
      );
    });

    test('each have their own ID', () {
      expect(codes([place(village, 'A'), place(village, 'B')]), [
        LocationProblemCode.duplicateId,
      ]);
    });

    test('are refused together, with every problem listed', () {
      LocationMapError? error;
      try {
        LocationMap([
          place(village, 'Saltwick', parent: keep),
          place(mill, 'saltwick', links: [link(hall)]),
        ]);
      } on LocationMapError catch (caught) {
        error = caught;
      }

      expect(
        [for (final problem in error!.problems) problem.code],
        [
          LocationProblemCode.parentMissing,
          LocationProblemCode.linkTargetMissing,
          LocationProblemCode.nameTaken,
        ],
      );
      // Recoverable as the engine's other bad-input failures are, and its
      // message names no place.
      expect(error, isA<EngineValueError>());
      expect(error.message, 'A place is inside a place that does not exist.');
      for (final problem in error.problems) {
        expect(problem.message.toLowerCase(), isNot(contains('saltwick')));
      }
    });
  });

  group('a place left pointing at one that is gone', () {
    test('loses that parent and link, and keeps the rest', () {
      final kept = withoutMissingReferences([
        place(village, 'Village'),
        place(keep, 'Keep', parent: mill, links: [link(village), link(mill)]),
        place(hall, 'Hall', parent: village),
      ]);

      expect(kept[0].json, place(village, 'Village').json);
      expect(kept[1].parentId, isNull);
      expect([for (final l in kept[1].links) l.to], [village]);
      expect(kept[2].parentId, village);
      expect(LocationMap(kept).locations, hasLength(3));
    });

    test('is returned as it is when nothing is missing', () {
      final places = [
        place(village, 'Village', links: [link(mill)]),
        place(mill, 'Mill', parent: village),
      ];
      final kept = withoutMissingReferences(places);

      expect(identical(kept[0], places[0]), isTrue);
      expect(identical(kept[1], places[1]), isTrue);
    });
  });

  group('a link', () {
    final map = LocationMap([
      place(
        village,
        'Saltwick',
        links: [
          link(mill, direction: 'north', distance: 'near'),
          link(keep),
        ],
      ),
      place(mill, 'Mill'),
      place(keep, 'Keep'),
      place(hall, 'Hall', links: [link(mill, direction: 'south_east')]),
    ]);

    test('is stored on one side and read from both', () {
      final out = map.routeBetween(village, mill)!;
      expect(
        (out.from, out.to, out.direction, out.distance, out.heldBy),
        (village, mill, 'north', 'near', village),
      );

      final back = map.routeBetween(mill, village)!;
      expect(
        (back.from, back.to, back.direction, back.distance, back.heldBy),
        (mill, village, 'south', 'near', village),
      );
      expect(map[mill]!.links, isEmpty);
    });

    test('with no direction has none from either side', () {
      expect(map.routeBetween(village, keep)!.direction, isNull);
      expect(map.routeBetween(keep, village)!.direction, isNull);
      expect(map.routeBetween(keep, village)!.distance, isNull);
    });

    test('is listed for a place: those it holds, then those held to it', () {
      expect(
        [for (final route in map.routesOf(mill)) (route.to, route.direction)],
        [(village, 'south'), (hall, 'north_west')],
      );
      expect(
        [for (final route in map.routesOf(village)) route.to],
        [mill, keep],
      );
      expect(map.routesOf(id(9)), isEmpty);
      expect(map.routeBetween(keep, mill), isNull);
    });
  });

  test('the locations file imports no Flutter', () {
    final source = File('lib/engine/src/locations.dart').readAsStringSync();
    expect(source, isNot(contains('package:flutter')));
    expect(source, isNot(contains('dart:ui')));
    expect(source, isNot(contains('dart:io')));
  });
}
