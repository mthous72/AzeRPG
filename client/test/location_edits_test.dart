// The player corrects the map by hand (#351): each edit, who owns what it
// touches, the "no new problem" rule, merges and the layout of new places.
import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engine/support.dart';

String id(int n) => '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

Location place(
  int n,
  String name, {
  String source = LocationSource.play,
  int? parent,
  List<Map<String, dynamic>> links = const [],
  List<String> aliases = const [],
  String kind = LocationKind.other,
  String description = '',
  String directorNotes = '',
  String visibility = Visibility.player,
  String discovery = LocationDiscovery.heardOf,
  (double, double)? at,
}) =>
    Location.validate({
      'id': id(n),
      'name': name,
      'aliases': aliases,
      'kind': kind,
      'description': description,
      'director_notes': directorNotes,
      'parent_id': parent == null ? null : id(parent),
      'links': links,
      'visibility': visibility,
      'discovery': discovery,
      'position': at == null ? null : {'x': at.$1, 'y': at.$2},
      'source': source,
      'created_at': '2026-12-01T00:00:0${n % 10}Z',
      'updated_at': '2026-12-01T00:00:0${n % 10}Z',
    });

Map<String, dynamic> link(int to, {String? direction, String? distance}) => {
      'to': id(to),
      'direction': direction,
      'distance': distance,
    };

Location of(LocationEdit edit, int n) =>
    edit.places.firstWhere((place) => place.id == id(n));

Set<String> savedIds(LocationEdit edit) => {
      for (final place in edit.saved) place.id,
    };

void main() {
  final env = TestEnv();

  group('addLocation', () {
    test('adds a player place, laid out and saved with a position', () {
      final village = place(1, 'Village', at: (0, 0));
      final edit = addLocation(
        [village],
        const PlaceFields(
          name: '  Mill ',
          aliases: ['the mill', 'Old Mill', 'old  mill'],
        ),
        route: PlaceRouteFields(toId: id(1), direction: CompassDirection.south),
        env: env,
      );

      final mill = edit.places.last;
      expect(edit.placeId, mill.id);
      expect(mill.name, 'Mill');
      expect(mill.aliases, ['Old Mill']);
      expect(mill.source, LocationSource.player);
      expect(mill.visibility, Visibility.player);
      expect(mill.discovery, LocationDiscovery.heardOf);
      expect(mill.sourceTurnId, isNull);
      expect(mill.links.single.to, id(1));
      // South of it is the village, so the mill is north of the village.
      expect(mill.position!.y, lessThan(0));
      expect(mill.position!.x, 0);
      expect(savedIds(edit), {mill.id});
      expect(edit.struckIds, isEmpty);
      expect(edit.removedIds, isEmpty);
    });

    test('a place inside another is laid out beside it', () {
      final village = place(1, 'Village', at: (10, 10));
      final edit = addLocation(
        [village],
        PlaceFields(
          name: 'Inn',
          kind: LocationKind.building,
          buildingType: BuildingType.inn,
          parentId: id(1),
        ),
        env: env,
      );
      final inn = edit.places.last;
      expect(inn.parentId, id(1));
      expect(inn.buildingType, BuildingType.inn);
      final dx = inn.position!.x - 10, dy = inn.position!.y - 10;
      expect(dx * dx + dy * dy, closeTo(mapChildGap * mapChildGap, 1e-3));
    });

    test('the building type is left out unless it is a building', () {
      final edit = addLocation(
        [],
        const PlaceFields(
          name: 'Field',
          kind: LocationKind.wilderness,
          buildingType: BuildingType.inn,
        ),
        env: env,
      );
      expect(edit.places.single.buildingType, isNull);
    });

    test('the first place sits at the origin', () {
      final edit = addLocation(
        [],
        const PlaceFields(name: 'Village'),
        env: env,
      );
      expect(edit.places.single.position!.x, 0);
      expect(edit.places.single.position!.y, 0);
    });

    test('an unknown parent or route place is refused', () {
      expect(
        () => addLocation(
          [],
          PlaceFields(name: 'Inn', parentId: id(9)),
          env: env,
        ),
        throwsA(isA<LocationNotFoundError>()),
      );
      expect(
        () => addLocation(
          [],
          const PlaceFields(name: 'Inn'),
          route: PlaceRouteFields(toId: id(9)),
          env: env,
        ),
        throwsA(isA<LocationNotFoundError>()),
      );
    });

    test('a blank or taken name is refused', () {
      expect(
        () => addLocation([], const PlaceFields(name: '  '), env: env),
        throwsA(isA<InvalidInputError>()),
      );
      final error = _mapError(
        () => addLocation(
          [
            place(1, 'Village', aliases: ['Hamlet']),
          ],
          const PlaceFields(name: 'the hamlet'),
          env: env,
        ),
      );
      expect(error.problems.single.code, LocationProblemCode.nameTaken);
    });
  });

  group('editLocation', () {
    test('sets the fields and makes the place the player\'s', () {
      final village = place(1, 'Village');
      final mill = place(2, 'Mill', description: 'Old.');
      final edit = editLocation(
        [village, mill],
        id(2),
        PlaceFields(
          name: 'Mill',
          aliases: const ['Watermill'],
          kind: LocationKind.building,
          buildingType: BuildingType.house,
          description: 'A watermill.',
          parentId: id(1),
        ),
        env: env,
      );
      final edited = of(edit, 2);
      expect(edited.kind, LocationKind.building);
      expect(edited.buildingType, BuildingType.house);
      expect(edited.description, 'A watermill.');
      expect(edited.parentId, id(1));
      expect(edited.aliases, ['Watermill']);
      expect(edited.source, LocationSource.player);
      expect(edited.updatedAt, env.now());
      expect(edit.struckIds, {id(2)});
      expect(savedIds(edit), contains(id(2)));
    });

    test('a place not from play is not struck from snapshots', () {
      final edit = editLocation(
        [place(1, 'Village', source: LocationSource.card)],
        id(1),
        const PlaceFields(name: 'Town'),
        env: env,
      );
      expect(of(edit, 1).source, LocationSource.player);
      expect(edit.struckIds, isEmpty);
    });

    test('a rename keeps the old name as another name', () {
      final edit = editLocation(
        [place(1, 'The Mill')],
        id(1),
        const PlaceFields(name: 'Watermill'),
        env: env,
      );
      expect(of(edit, 1).name, 'Watermill');
      expect(of(edit, 1).aliases, ['The Mill']);
    });

    test('renaming "The Mill" to "Mill" adds nothing', () {
      final edit = editLocation(
        [place(1, 'The Mill')],
        id(1),
        const PlaceFields(name: 'Mill'),
        env: env,
      );
      expect(of(edit, 1).name, 'Mill');
      expect(of(edit, 1).aliases, isEmpty);
    });

    test('an edit that changes nothing saves nothing', () {
      final mill = place(1, 'Mill');
      final edit = editLocation([mill], id(1), PlaceFields.of(mill), env: env);
      expect(edit.saved, isEmpty);
      expect(edit.struckIds, isEmpty);
      expect(of(edit, 1).source, LocationSource.play);
    });

    test('an unknown place is refused', () {
      expect(
        () =>
            editLocation([], id(1), const PlaceFields(name: 'Mill'), env: env),
        throwsA(isA<LocationNotFoundError>()),
      );
    });

    test('a loop is refused with only the new problem', () {
      final places = [
        place(1, 'Village'),
        place(2, 'Inn', parent: 1),
        // A name clash the map already has.
        place(3, 'Mill'),
        place(4, 'mill'),
      ];
      final error = _mapError(
        () => editLocation(
          places,
          id(1),
          PlaceFields(name: 'Village', parentId: id(2)),
          env: env,
        ),
      );
      expect(error.problems.map((problem) => problem.code).toSet(), {
        LocationProblemCode.containmentLoop,
      });
    });

    test('a loose place given a parent moves beside it', () {
      final places = [
        place(1, 'Village', at: (0, 0)),
        place(2, 'Inn', at: (20, 0)),
      ];
      final edit = editLocation(
        places,
        id(2),
        PlaceFields(name: 'Inn', parentId: id(1)),
        env: env,
      );
      final inn = of(edit, 2);
      expect(inn.position!.x.abs(), lessThan(2));
      expect(inn.position!.y.abs(), lessThan(2));
    });

    test('a placed, joined place given a parent does not move', () {
      final places = [
        place(1, 'Village', at: (0, 0)),
        place(2, 'Inn', at: (20, 0), links: [link(3)]),
        place(3, 'Road', at: (24, 0)),
      ];
      final edit = editLocation(
        places,
        id(2),
        PlaceFields(name: 'Inn', parentId: id(1)),
        env: env,
      );
      expect(of(edit, 2).position!.x, 20);
    });
  });

  group('connectLocations', () {
    test('adds a route held by the page\'s place when both are from play', () {
      final edit = connectLocations(
        [place(1, 'Village', at: (0, 0)), place(2, 'Mill', at: (0, -4))],
        id(1),
        id(2),
        direction: CompassDirection.north,
        distance: LinkDistance.near,
        env: env,
      );
      final village = of(edit, 1);
      expect(village.links.single.to, id(2));
      expect(village.links.single.direction, CompassDirection.north);
      expect(village.source, LocationSource.player);
      expect(of(edit, 2).source, LocationSource.play);
      expect(edit.struckIds, {id(1)});
      // The mill was joined to nothing, so it is laid out again, north.
      expect(savedIds(edit), {id(1), id(2)});
      expect(of(edit, 2).position!.y, -mapLinkLengths[LinkDistance.near]!);
    });

    test('holds the route on the end not from play, turned round', () {
      final edit = connectLocations(
        [
          place(1, 'Village', at: (0, 0)),
          place(2, 'Mill', at: (0, -4), source: LocationSource.card),
        ],
        id(1),
        id(2),
        direction: CompassDirection.north,
        env: env,
      );
      expect(of(edit, 1).links, isEmpty);
      expect(of(edit, 1).source, LocationSource.play);
      final mill = of(edit, 2);
      expect(mill.links.single.to, id(1));
      expect(mill.links.single.direction, CompassDirection.south);
      expect(mill.source, LocationSource.player);
      expect(edit.struckIds, isEmpty);
    });

    test('changes an existing route on its holder, turned round', () {
      final edit = connectLocations(
        [
          place(1, 'Village', at: (0, 0)),
          place(
            2,
            'Mill',
            at: (0, -4),
            links: [link(1, direction: CompassDirection.south)],
          ),
        ],
        id(1),
        id(2),
        direction: CompassDirection.east,
        distance: LinkDistance.far,
        env: env,
      );
      expect(of(edit, 1).links, isEmpty);
      final held = of(edit, 2).links.single;
      expect(held.direction, CompassDirection.west);
      expect(held.distance, LinkDistance.far);
      expect(of(edit, 2).source, LocationSource.player);
      expect(edit.struckIds, {id(2)});
      // A changed route moves nothing.
      expect(savedIds(edit), {id(2)});
    });

    test('a loose place joined by a new route moves next to its neighbour', () {
      final places = [
        place(1, 'Village', at: (0, 0), links: [link(3)]),
        place(3, 'Road', at: (4, 0)),
        // In the cluster east of the map.
        place(2, 'Mill', at: (10, 0)),
      ];
      final edit = connectLocations(
        places,
        id(1),
        id(2),
        direction: CompassDirection.north,
        env: env,
      );
      final mill = of(edit, 2);
      expect(mill.position!.x, 0);
      expect(mill.position!.y, -mapDefaultLinkLength);
      expect(savedIds(edit), {id(1), id(2)});
      // Moved only: it keeps its source.
      expect(mill.source, LocationSource.play);
    });

    test('when both ends are loose the page\'s place stays', () {
      final places = [
        place(1, 'Village', at: (0, 0)),
        place(2, 'Mill', at: (8, 0)),
      ];
      final edit = connectLocations(
        places,
        id(1),
        id(2),
        direction: CompassDirection.east,
        env: env,
      );
      expect(of(edit, 1).position!.x, 0);
      expect(of(edit, 2).position!.x, mapDefaultLinkLength);
    });

    test('a placed, joined place does not move', () {
      final places = [
        place(1, 'Village', at: (0, 0), links: [link(3)]),
        place(3, 'Road', at: (4, 0), links: [link(2)]),
        place(2, 'Mill', at: (10, 0)),
      ];
      final edit = connectLocations(
        places,
        id(1),
        id(2),
        direction: CompassDirection.north,
        env: env,
      );
      expect(of(edit, 2).position!.x, 10);
    });

    test('unknown places and a route to itself are refused', () {
      expect(
        () => connectLocations([place(1, 'A')], id(1), id(2), env: env),
        throwsA(isA<LocationNotFoundError>()),
      );
      expect(
        () => connectLocations([place(1, 'A')], id(1), id(1), env: env),
        throwsA(isA<InvalidInputError>()),
      );
    });
  });

  group('disconnectLocations', () {
    test('removes the route from its holder', () {
      final edit = disconnectLocations(
        [
          place(1, 'Village'),
          place(2, 'Mill', links: [link(1)]),
        ],
        id(1),
        id(2),
        env: env,
      );
      expect(of(edit, 2).links, isEmpty);
      expect(of(edit, 2).source, LocationSource.player);
      expect(edit.struckIds, {id(2)});
      expect(savedIds(edit), {id(2)});
    });

    test('no route, or an unknown place, is refused', () {
      expect(
        () => disconnectLocations(
          [place(1, 'A'), place(2, 'B')],
          id(1),
          id(2),
          env: env,
        ),
        throwsA(isA<InvalidInputError>()),
      );
      expect(
        () => disconnectLocations([place(1, 'A')], id(1), id(2), env: env),
        throwsA(isA<LocationNotFoundError>()),
      );
    });
  });

  group('mergeLocations', () {
    test('K takes M\'s names, routes, places and turns', () {
      final places = [
        place(1, 'Village', aliases: ['Hamlet'], links: [link(5)]),
        place(2, 'The Mill', at: (0, -4)),
        place(
          3,
          'Old Mill',
          aliases: ['mill', 'Grinder', 'hamlet mill'],
          description: 'Creaky.',
          directorNotes: 'Haunted.',
          visibility: Visibility.director,
          discovery: LocationDiscovery.visited,
          links: [
            link(1, direction: CompassDirection.south), // doubles nothing
            link(2), // the K–M link
            link(4, direction: CompassDirection.east),
          ],
        ),
        place(4, 'Road', links: [link(2)]),
        place(5, 'Bridge', links: [link(3)]),
        place(6, 'Cellar', parent: 3),
        place(7, 'Gate', links: [link(3)]),
      ];
      final edit = mergeLocations(places, id(2), id(3), env: env);
      final kept = of(edit, 2);
      expect(kept.name, 'The Mill');
      expect(kept.aliases, ['Old Mill', 'Grinder', 'hamlet mill']);
      expect(kept.description, 'Creaky.');
      expect(kept.directorNotes, 'Haunted.');
      expect(kept.visibility, Visibility.player);
      expect(kept.discovery, LocationDiscovery.visited);
      expect(kept.position!.y, -4);
      expect(kept.source, LocationSource.player);
      // The village route moves to K; the road already has one with K.
      expect([for (final link in kept.links) link.to], [id(1)]);
      expect(kept.links.single.direction, CompassDirection.south);
      // Routes to M: the bridge's moves to K, the gate's too.
      expect(of(edit, 5).links.single.to, id(2));
      expect(of(edit, 7).links.single.to, id(2));
      expect(of(edit, 4).links.single.to, id(2));
      // Places inside M are inside K, and keep their source.
      expect(of(edit, 6).parentId, id(2));
      expect(of(edit, 6).source, LocationSource.play);
      expect(edit.places.any((place) => place.id == id(3)), isFalse);
      expect(edit.removedIds, {id(3)});
      expect(edit.struckIds, {id(2), id(3)});
      expect(edit.turnPlaces, {id(3): id(2)});
      expect(savedIds(edit), {id(2), id(5), id(6), id(7)});
      expect(LocationMap(edit.places).locations, hasLength(6));
    });

    test('K keeps its description; a route K has wins', () {
      final edit = mergeLocations(
        [
          place(1, 'Village'),
          place(2, 'Mill', description: 'Mine.', links: [link(1)]),
          place(
            3,
            'Mill2',
            description: 'Theirs.',
            links: [link(1, direction: CompassDirection.north)],
          ),
        ],
        id(2),
        id(3),
        env: env,
      );
      expect(of(edit, 2).description, 'Mine.');
      expect(of(edit, 2).links.single.direction, isNull);
    });

    test('a route held to K by another place wins over M\'s', () {
      final edit = mergeLocations(
        [
          place(1, 'Village', links: [link(2)]),
          place(2, 'Mill'),
          place(3, 'Mill2', links: [link(1)]),
        ],
        id(2),
        id(3),
        env: env,
      );
      expect(of(edit, 2).links, isEmpty);
      expect(of(edit, 1).links.single.to, id(2));
      LocationMap(edit.places);
    });

    test('K inside M takes M\'s parent', () {
      final edit = mergeLocations(
        [
          place(1, 'Region'),
          place(2, 'Town', parent: 1),
          place(3, 'Square', parent: 2),
        ],
        id(3),
        id(2),
        env: env,
      );
      expect(of(edit, 3).parentId, id(1));
      final loop = mergeLocations(
        [place(2, 'Town', parent: 3), place(3, 'Square', parent: 2)],
        id(3),
        id(2),
        env: env,
      );
      expect(of(loop, 3).parentId, isNull);
    });

    test('a place not from play is kept out of the struck ids', () {
      final edit = mergeLocations(
        [place(1, 'Mill', source: LocationSource.card), place(2, 'Mill2')],
        id(1),
        id(2),
        env: env,
      );
      expect(edit.struckIds, {id(2)});
    });

    test('a merge repairs a duplicated name on a map that does not fit', () {
      final places = [place(1, 'Mill'), place(2, 'mill')];
      expect(locationProblems(places), isNotEmpty);
      final edit = mergeLocations(places, id(1), id(2), env: env);
      expect(locationProblems(edit.places), isEmpty);
    });

    test('unknown places and a merge with itself are refused', () {
      expect(
        () => mergeLocations([place(1, 'A')], id(1), id(2), env: env),
        throwsA(isA<LocationNotFoundError>()),
      );
      expect(
        () => mergeLocations([place(1, 'A')], id(1), id(1), env: env),
        throwsA(isA<InvalidInputError>()),
      );
    });
  });

  group('removeLocation', () {
    test('drops the place, its routes and its children\'s parent', () {
      final edit = removeLocation(
        [
          place(1, 'Village'),
          place(2, 'Inn', parent: 1),
          place(3, 'Road', links: [link(1)]),
          place(4, 'Mill', source: LocationSource.card),
        ],
        id(1),
        env: env,
      );
      expect(edit.places.map((place) => place.id), [id(2), id(3), id(4)]);
      expect(of(edit, 2).parentId, isNull);
      expect(of(edit, 2).source, LocationSource.play);
      expect(of(edit, 3).links, isEmpty);
      expect(savedIds(edit), {id(2), id(3)});
      expect(edit.removedIds, {id(1)});
      expect(edit.struckIds, {id(1)});
      expect(edit.turnPlaces, {id(1): null});
    });

    test('a remove repairs a map that does not fit', () {
      final places = [place(1, 'Mill'), place(2, 'mill')];
      final edit = removeLocation(places, id(2), env: env);
      expect(locationProblems(edit.places), isEmpty);
    });

    test('an unknown place is refused', () {
      expect(
        () => removeLocation([], id(1), env: env),
        throwsA(isA<LocationNotFoundError>()),
      );
    });
  });

  group('outlineWithPlaceMoved', () {
    OutlineDraft outline() {
      final draft = const DeterministicOutlineProvider().build(
        OutlineRequest.validate({
          'mode': 'guided',
          'brief': 'Reach the harbour.',
          'campaign_id': '1765274400000001',
          'act_count': 1,
          'scenes_per_act': 3,
        }),
      );
      final scenes = draft.json['scenes'] as List;
      return OutlineDraft.validate({
        ...draft.json,
        'scenes': [
          for (final (index, scene) in scenes.indexed)
            {
              ...scene as Map,
              'location_id': [id(1), id(2), null][index],
            },
        ],
      });
    }

    test('moves only the scenes at the place', () {
      final moved = outlineWithPlaceMoved(outline(), id(1), id(3));
      expect(
        [for (final scene in moved.scenes) scene.locationId],
        [id(3), id(2), null],
      );
      expect(moved.version, 1);
    });

    test('is the same object when no scene is there', () {
      final draft = outline();
      expect(
        identical(outlineWithPlaceMoved(draft, id(9), id(3)), draft),
        isTrue,
      );
    });

    test('a removed place leaves its scenes with no place (#352)', () {
      final moved = outlineWithPlaceMoved(outline(), id(1), null);
      expect(
        [for (final scene in moved.scenes) scene.locationId],
        [null, id(2), null],
      );
      expect(moved.version, 1);
    });
  });
}

LocationMapError _mapError(void Function() edit) {
  try {
    edit();
  } on LocationMapError catch (error) {
    return error;
  }
  fail('expected a LocationMapError');
}
