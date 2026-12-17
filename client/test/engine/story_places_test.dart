// Applying the places kept from "Build map from the story so far" (#355):
// the engine matches each to a known place or creates a story place, checks
// the map, lays it out and links the turns that ended there.
import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

String id(int n) => '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

Location place(
  int n,
  String name, {
  String source = LocationSource.player,
  bool visible = true,
  String kind = LocationKind.other,
  String description = '',
  int? parent,
  List<Map<String, dynamic>> links = const [],
}) => Location.validate({
  'id': id(n),
  'name': name,
  'source': source,
  'visibility': visible ? Visibility.player : Visibility.director,
  'kind': kind,
  'description': description,
  'parent_id': parent == null ? null : id(parent),
  'links': links,
  'position': {'x': n * 10.0, 'y': 0.0},
  'created_at': '2000-01-01T00:00:00Z',
  'updated_at': '2000-01-01T00:00:00Z',
});

StoryPlaceProposal propose(
  String name, {
  Map<String, dynamic> updates = const {},
  List<int> turns = const [],
}) => StoryPlaceProposal(
  name: name,
  updates: {'name': name, ...updates},
  turns: turns,
);

StoryTurnRef turnRef(int sequence, {String? placeId}) =>
    (id: 't$sequence', sequence: sequence, placeId: placeId);

StoryMapChanges apply(
  List<StoryPlaceProposal> proposals, {
  List<Location> existing = const [],
  List<StoryTurnRef> turns = const [],
  EngineEnv? env,
}) => applyStoryPlaces(
  proposals,
  existing: existing,
  turns: turns,
  env: env ?? TestEnv(),
);

List<String> outcomes(StoryMapChanges changes) => [
  for (final outcome in changes.outcomes) outcome.outcome,
];

Location named(StoryMapChanges changes, String name) =>
    changes.map!.find(name)!;

void main() {
  group('new places', () {
    test('are story places the player knows, laid out', () {
      final changes = apply([
        propose('Saltmarsh', updates: {'kind': 'settlement'}),
        propose('The Mill'),
        propose('Coast', updates: {'kind': 'region'}),
        propose('Old Road', updates: {'kind': 'wilderness'}),
        propose(
          'Keep',
          updates: {'kind': 'building', 'building_type': 'castle'},
        ),
      ]);

      expect(outcomes(changes), List.filled(5, StoryPlaceOutcome.created));
      expect(changes.created, hasLength(5));
      for (final place in changes.created) {
        expect(place.source, LocationSource.story);
        expect(place.sourceTurnId, isNull);
        expect(place.playerVisible, isTrue);
        expect(place.discovery, LocationDiscovery.heardOf);
        expect(place.position, isNotNull);
      }
      expect(changes.rows, hasLength(5));
      expect(changes.updated, isEmpty);
      expect(
        [for (final o in changes.outcomes) o.placeId],
        [for (final place in changes.created) place.id],
      );
    });

    test('a visibility in the proposal is not read', () {
      final changes = apply([
        propose('Vault', updates: {'visibility': 'director'}),
      ]);

      expect(changes.created.single.playerVisible, isTrue);
    });

    test('a child listed before its parent still gets it', () {
      final changes = apply([
        propose('Cellar', updates: {'kind': 'room', 'parent': 'The Inn'}),
        propose('The Inn', updates: {'kind': 'building', 'parent': 'Town'}),
        propose('Town', updates: {'kind': 'settlement'}),
      ]);

      expect(outcomes(changes), List.filled(3, StoryPlaceOutcome.created));
      expect(named(changes, 'Cellar').parentId, named(changes, 'Inn').id);
      expect(named(changes, 'Inn').parentId, named(changes, 'Town').id);
      expect(changes.dropped, isEmpty);
      // The outcomes keep the reply's order.
      expect(changes.outcomes.first.placeId, named(changes, 'Cellar').id);
    });

    test('a link to a later proposal is added', () {
      final changes = apply([
        propose(
          'Village',
          updates: {
            'links': [
              {'to': 'Mill', 'direction': 'north', 'distance': 'near'},
            ],
          },
        ),
        propose('Mill'),
      ]);

      final route = changes.map!.routeBetween(
        named(changes, 'Village').id,
        named(changes, 'Mill').id,
      );
      expect(route?.direction, CompassDirection.north);
      expect(route?.distance, LinkDistance.near);
      expect(changes.dropped, isEmpty);
      expect(outcomes(changes), List.filled(2, StoryPlaceOutcome.created));
    });

    test('a parent cycle drops the bad parent', () {
      final changes = apply([
        propose('A', updates: {'parent': 'B'}),
        propose('B', updates: {'parent': 'A'}),
      ]);

      expect(outcomes(changes), List.filled(2, StoryPlaceOutcome.created));
      expect(changes.dropped.single.part, LocationPart.parent);
      expect(LocationMap(changes.map!.locations).locations, hasLength(2));
    });
  });

  group('known places', () {
    test('a place the player added only gains names and routes', () {
      final existing = [
        place(
          1,
          'Saltmarsh',
          kind: LocationKind.settlement,
          description: 'A grey town.',
        ),
        place(2, 'Mill'),
      ];
      final changes = apply([
        propose(
          'saltmarsh',
          updates: {
            'kind': 'region',
            'description': 'Something else.',
            'aliases': ['the Marsh'],
            'parent': 'Mill',
            'links': [
              {'to': 'Mill', 'direction': 'east'},
            ],
            'discovery': 'visited',
          },
        ),
      ], existing: existing);

      expect(outcomes(changes), [StoryPlaceOutcome.known]);
      final town = changes.updated.single;
      expect(town.id, id(1));
      expect(town.kind, LocationKind.settlement);
      expect(town.description, 'A grey town.');
      expect(town.parentId, isNull);
      expect(town.aliases, ['the Marsh']);
      expect(town.source, LocationSource.player);
      expect(town.discovery, LocationDiscovery.visited);
      expect(
        changes.map!.routeBetween(id(1), id(2))?.direction,
        CompassDirection.east,
      );
      expect(changes.created, isEmpty);
      expect(changes.dropped.single.part, LocationPart.parent);
    });

    test('a place from play keeps its kind, description and parent', () {
      final existing = [
        place(1, 'Coast', source: LocationSource.play),
        place(
          2,
          'Tavern',
          source: LocationSource.play,
          kind: LocationKind.building,
          description: 'Smoky.',
        ),
      ];
      final changes = apply([
        propose(
          'Tavern',
          updates: {
            'kind': 'room',
            'description': 'Quiet.',
            'parent': 'Coast',
            'aliases': ['the Taproom'],
          },
        ),
      ], existing: existing);

      final tavern = changes.updated.single;
      expect(tavern.kind, LocationKind.building);
      expect(tavern.description, 'Smoky.');
      expect(tavern.parentId, isNull);
      expect(tavern.aliases, ['the Taproom']);
      expect(tavern.source, LocationSource.play);
    });

    test('a new link to a place from play is held by the story place', () {
      final changes = apply(
        [
          propose(
            'Mill',
            updates: {
              'links': [
                {'to': 'Coast', 'direction': 'south'},
              ],
            },
          ),
        ],
        existing: [place(1, 'Coast', source: LocationSource.play)],
      );

      expect(named(changes, 'Mill').links.single.to, id(1));
      expect(changes.map![id(1)]!.links, isEmpty);
      expect(changes.updated, isEmpty);
    });

    test('a hidden place is left alone and never named', () {
      final existing = [
        place(1, 'Vault', visible: false, description: 'Secret.'),
        place(2, 'Town'),
      ];
      final changes = apply([
        propose('vault', updates: {'description': 'Found.'}),
        propose(
          'Crypt',
          updates: {
            'aliases': ['The Vault'],
          },
        ),
        propose(
          'Gate',
          updates: {
            'parent': 'Vault',
            'links': [
              {'to': 'Vault', 'direction': 'north'},
              {'to': 'Town', 'direction': 'south'},
            ],
          },
        ),
      ], existing: existing);

      expect(outcomes(changes), [
        StoryPlaceOutcome.hidden,
        StoryPlaceOutcome.hidden,
        StoryPlaceOutcome.created,
      ]);
      expect(changes.outcomes.first.placeId, isNull);
      expect(changes.map![id(1)]!.json, existing.first.json);
      final gate = named(changes, 'Gate');
      expect(gate.parentId, isNull);
      expect([for (final link in gate.links) link.to], [id(2)]);
      expect(
        [for (final part in changes.dropped) part.part],
        [LocationPart.parent, LocationPart.link],
      );
      expect(changes.rows.map((row) => row.id), isNot(contains(id(1))));
    });

    test('running the same proposals again creates nothing', () {
      final proposals = [
        propose('Town', updates: {'kind': 'settlement'}),
        propose(
          'Inn',
          updates: {
            'kind': 'building',
            'parent': 'Town',
            'aliases': ['the Anchor'],
            'links': [
              {'to': 'Mill', 'direction': 'west'},
            ],
          },
        ),
        propose('Mill'),
      ];
      final first = apply(proposals);
      final again = apply(
        proposals,
        existing: first.map!.locations,
        env: TestEnv('b'),
      );

      expect(again.created, isEmpty);
      expect(again.updated, isEmpty);
      expect(again.rows, isEmpty);
      for (final outcome in again.outcomes) {
        expect(
          outcome.outcome,
          anyOf(StoryPlaceOutcome.known, StoryPlaceOutcome.unchanged),
        );
      }
      expect(
        [for (final o in again.outcomes) o.placeId],
        [for (final o in first.outcomes) o.placeId],
      );
    });

    test('a link that contradicts the map is dropped and counted', () {
      final changes = apply(
        [
          propose(
            'Village',
            updates: {
              'links': [
                {'to': 'Mill', 'direction': 'south'},
              ],
            },
          ),
        ],
        existing: [
          place(
            1,
            'Village',
            links: [
              {'to': id(2), 'direction': 'north', 'distance': null},
            ],
          ),
          place(2, 'Mill'),
        ],
      );

      expect(changes.contradictions, hasLength(1));
      expect(changes.dropped.single.part, LocationPart.link);
      expect(outcomes(changes), [StoryPlaceOutcome.unchanged]);
      expect(changes.outcomes.single.placeId, id(1));
    });

    test('a map that does not fit rejects everything and changes nothing', () {
      final changes = apply(
        [propose('Harbour')],
        existing: [place(1, 'Town'), place(2, 'town')],
      );

      expect(outcomes(changes), [StoryPlaceOutcome.rejected]);
      expect(changes.rows, isEmpty);
      expect(changes.map, isNull);
    });
  });

  group('turns', () {
    test('are linked to the places that claim them', () {
      final changes = apply(
        [
          propose(
            'Town',
            updates: {'kind': 'settlement'},
            turns: [1, 2, 3, 99],
          ),
          propose('Tavern', updates: {'parent': 'Town'}, turns: [2]),
          propose('Coast', turns: [4]),
          propose('Cave', turns: [4]),
          propose('Hill', updates: {'discovery': 'visited'}),
          propose('Harbour'),
        ],
        turns: [
          turnRef(1),
          turnRef(2),
          turnRef(3, placeId: id(9)),
          turnRef(4, placeId: ''),
        ],
      );

      expect(changes.turnPlaces, {
        't1': named(changes, 'Town').id,
        // Claimed by the town and its tavern: the inner one.
        't2': named(changes, 'Tavern').id,
      });
      // Two places that are not inside one another.
      expect(changes.turnsUnclear, 1);
      expect(named(changes, 'Town').discovery, LocationDiscovery.visited);
      expect(named(changes, 'Tavern').discovery, LocationDiscovery.visited);
      expect(named(changes, 'Hill').discovery, LocationDiscovery.visited);
      expect(named(changes, 'Harbour').discovery, LocationDiscovery.heardOf);
    });

    test('are never linked to a place from play', () {
      final changes = apply(
        [
          propose(
            'Harbour',
            updates: {
              'aliases': ['the Docks'],
            },
            turns: [1],
          ),
        ],
        existing: [place(1, 'Harbour', source: LocationSource.play)],
        turns: [turnRef(1)],
      );

      expect(outcomes(changes), [StoryPlaceOutcome.known]);
      expect(changes.turnPlaces, isEmpty);
      expect(changes.turnsUnclear, 0);
    });

    test('may be linked to a known place from elsewhere', () {
      final changes = apply(
        [
          propose('Garden', turns: [1]),
        ],
        existing: [place(1, 'Garden')],
        turns: [turnRef(1)],
      );

      expect(outcomes(changes), [StoryPlaceOutcome.unchanged]);
      expect(changes.turnPlaces, {'t1': id(1)});
    });
  });
}
