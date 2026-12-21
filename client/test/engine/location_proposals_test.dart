// Turns propose new and updated places (#346, ADR-011): the engine matches
// each proposal to a known place, checks it against the map, lays new
// places out and keeps the good ones. The prompt lists the places.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

String id(int n) => '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

final village = id(1);
final mill = id(2);
final anchor = id(3);
final cellar = id(4);

Location place(
  String id,
  String name, {
  String? parent,
  List<String> aliases = const [],
  List<Map<String, dynamic>> links = const [],
  String source = LocationSource.play,
  String visibility = Visibility.player,
  String kind = LocationKind.other,
  String? buildingType,
  String description = '',
  (double, double)? at = (0, 0),
  String time = '2001-01-01T00:00:00Z',
  String? created,
}) => Location.validate({
  'id': id,
  'name': name,
  'aliases': aliases,
  'parent_id': parent,
  'links': links,
  'source': source,
  'visibility': visibility,
  'kind': kind,
  'building_type': buildingType,
  'description': description,
  if (at != null) 'position': {'x': at.$1, 'y': at.$2},
  'created_at': created ?? time,
  'updated_at': time,
});

Map<String, dynamic> link(String to, {String? direction, String? distance}) => {
  'to': to,
  'direction': direction,
  'distance': distance,
};

Map<String, dynamic> locate(Map<String, dynamic> updates) => {
  'type': 'location',
  'updates': updates,
  'reason': 'It is there.',
};

Turn turn(List<Map<String, dynamic>> proposals, {String id = 'turn-1'}) =>
    Turn.validate({
      'id': id,
      'campaign_id': 'c',
      'player_input': 'look around',
      'narration': 'The road goes on.',
      'proposed_updates': proposals,
    });

LocationChanges apply(
  List<Map<String, dynamic>> proposals, {
  List<Location> existing = const [],
  EngineEnv? env,
}) => applyLocationProposals(
  turn(proposals),
  existing: existing,
  env: env ?? TestEnv(),
);

List<String> problems(LocationChanges changes) => [
  for (final rejected in changes.rejected) rejected.problem,
];

void main() {
  group('a new place', () {
    test('is created from play, hidden and heard of, and laid out', () {
      final changes = apply([
        locate({'name': ' The Rusty Anchor '}),
        {
          'type': 'memory',
          'updates': {'content': 'x'},
        },
      ]);

      expect(changes.rejected, isEmpty);
      expect(changes.appliedIds, hasLength(1));
      final created = changes.created.single;
      expect(created.name, 'The Rusty Anchor');
      expect(created.source, LocationSource.play);
      expect(created.sourceTurnId, 'turn-1');
      expect(created.visibility, Visibility.director);
      expect(created.discovery, LocationDiscovery.heardOf);
      expect(created.kind, LocationKind.other);
      expect(created.position, isNotNull);
      expect(changes.rows, [created]);
      expect(changes.updated, isEmpty);
      expect(changes.map!.locations, [created]);
      // A hidden place is never mentioned.
      expect(changes.summaries, isEmpty);
    });

    test('keeps a building type only on a building', () {
      final changes = apply([
        locate({
          'name': 'The Rusty Anchor',
          'kind': 'building',
          'building_type': 'tavern',
          'visibility': 'player',
        }),
        locate({'name': 'Cellar', 'kind': 'room', 'building_type': 'inn'}),
      ]);

      final [anchor, cellar] = changes.created;
      expect(anchor.buildingType, BuildingType.tavern);
      // The cellar is kept as a room, without the building type (#407).
      expect(cellar.kind, LocationKind.room);
      expect(cellar.buildingType, isNull);
      expect(changes.rejected, isEmpty);
      expect(
        [for (final part in changes.dropped) part.problem],
        ['only a building has a building type'],
      );
      expect(changes.summaries, ['New place: The Rusty Anchor']);
    });

    test('with no proposals changes nothing', () {
      final changes = apply([
        {
          'type': 'memory',
          'updates': {'content': 'x'},
        },
      ]);
      expect(changes.appliedIds, isEmpty);
      expect(changes.rows, isEmpty);
      expect(changes.map, isNull);
    });
  });

  group('a known place', () {
    test('is found by its name without case or a leading article', () {
      final saltmarsh = place(village, 'Saltmarsh', at: (3, 4));
      final changes = apply(
        [
          locate({'name': 'the  SALTMARSH', 'description': 'A fishing town.'}),
        ],
        existing: [saltmarsh],
      );

      expect(changes.created, isEmpty);
      final updated = changes.updated.single;
      expect(updated.id, village);
      expect(updated.name, 'Saltmarsh');
      expect(updated.description, 'A fishing town.');
      expect(updated.position!.x, 3);
      expect(updated.position!.y, 4);
      expect(changes.rows, [updated]);
    });

    test('is found by an alias', () {
      final changes = apply(
        [
          locate({'name': 'The tavern', 'kind': 'building'}),
        ],
        existing: [
          place(anchor, 'The Rusty Anchor', aliases: ['the tavern']),
        ],
      );

      expect(changes.updated.single.id, anchor);
      expect(changes.updated.single.kind, LocationKind.building);
    });

    test('from play takes a new kind, and loses a building type with it', () {
      final changes = apply(
        [
          locate({
            'name': 'The Rusty Anchor',
            'kind': 'room',
            'description': ' ',
          }),
        ],
        existing: [
          place(
            anchor,
            'The Rusty Anchor',
            kind: LocationKind.building,
            buildingType: BuildingType.tavern,
            description: 'Smoky.',
          ),
        ],
      );

      final updated = changes.updated.single;
      expect(updated.kind, LocationKind.room);
      expect(updated.buildingType, isNull);
      // A blank description leaves the stored one.
      expect(updated.description, 'Smoky.');
    });

    test('from play gets a parent only when it has none', () {
      final changes = apply(
        [
          locate({'name': 'Cellar', 'parent': 'The Rusty Anchor'}),
          locate({'name': 'The Rusty Anchor', 'parent': 'The Mill'}),
        ],
        existing: [
          place(village, 'Saltmarsh'),
          place(mill, 'The Mill', at: (5, 5)),
          place(anchor, 'The Rusty Anchor', parent: village, at: (1, 1)),
          place(cellar, 'Cellar', at: (2, 2)),
        ],
      );

      expect(changes.updated.single.parentId, anchor);
      expect(problems(changes), ['it changes nothing']);
      expect(
        [for (final part in changes.dropped) part.problem],
        ['it already has a parent'],
      );
    });

    test('not from play keeps its details, but is revealed and given more', () {
      final changes = apply(
        [
          locate({
            'name': 'The Rusty Anchor',
            'description': 'Rebuilt.',
            'kind': 'room',
            'parent': 'Saltmarsh',
            'visibility': 'player',
            'discovery': 'visited',
            'aliases': ['the inn'],
            'links': [link('Saltmarsh', direction: 'north')],
          }),
        ],
        existing: [
          place(village, 'Saltmarsh', source: LocationSource.card, at: (9, 9)),
          place(
            anchor,
            'The Rusty Anchor',
            source: LocationSource.card,
            visibility: Visibility.director,
            kind: LocationKind.building,
            description: 'An old inn.',
          ),
        ],
      );

      final updated = changes.updated.single;
      expect(updated.source, LocationSource.card);
      expect(updated.description, 'An old inn.');
      expect(updated.kind, LocationKind.building);
      expect(updated.parentId, isNull);
      expect(updated.visibility, Visibility.player);
      expect(updated.discovery, LocationDiscovery.visited);
      expect(updated.aliases, ['the inn']);
      // Neither place is from play, so the place the proposal names holds
      // the link.
      expect(updated.links.single.to, village);
      expect(updated.links.single.direction, CompassDirection.north);
      expect(
        [for (final part in changes.dropped) part.problem],
        ['the place is not from play'],
      );
      expect(changes.revealedIds, {anchor});
      expect(changes.summaries, ['Place revealed: The Rusty Anchor']);
    });

    test('is revealed one way only', () {
      final existing = [
        place(anchor, 'The Rusty Anchor', visibility: Visibility.director),
        place(mill, 'The Mill', at: (5, 5), visibility: Visibility.player),
      ];
      final changes = apply([
        locate({'name': 'The Rusty Anchor', 'visibility': 'player'}),
        locate({'name': 'The Mill', 'visibility': 'director'}),
      ], existing: existing);

      expect(changes.revealedIds, {anchor});
      expect(changes.updated.single.playerVisible, isTrue);
      expect(problems(changes), ['it changes nothing']);
      expect(changes.summaries, ['Place revealed: The Rusty Anchor']);
    });

    test('that was visited is never only heard of again', () {
      final existing = [
        Location.validate({
          ...place(anchor, 'The Rusty Anchor').json,
          'discovery': LocationDiscovery.visited,
        }),
      ];
      final changes = apply([
        locate({'name': 'The Rusty Anchor', 'discovery': 'heard_of'}),
      ], existing: existing);

      expect(problems(changes), ['it changes nothing']);
      expect(changes.rows, isEmpty);
    });
  });

  group('an alias', () {
    test('another place has is left out, and the place is kept', () {
      final changes = apply(
        [
          locate({
            'name': 'The Gull',
            'aliases': ['the tavern', 'Gull Inn', 'the gull', 'gull inn'],
          }),
        ],
        existing: [
          place(anchor, 'The Rusty Anchor', aliases: ['the tavern']),
        ],
      );

      expect(changes.created.single.aliases, ['Gull Inn']);
      final dropped = changes.dropped.single;
      expect(dropped.part, LocationPart.alias);
      expect(dropped.problem, 'another place has it');
      expect(dropped.problem, isNot(contains('tavern')));
      expect(dropped.proposalId, changes.appliedIds.single);
    });
  });

  group('a parent or link', () {
    test('names a place by name, including one the turn created', () {
      final changes = apply([
        locate({'name': 'Saltmarsh', 'kind': 'settlement'}),
        locate({
          'name': 'The Mill',
          'parent': 'Nowhere',
          'links': [link('saltmarsh', direction: 'south', distance: 'near')],
        }),
        locate({
          'name': 'The Rusty Anchor',
          'parent': 'Saltmarsh',
          'links': [link('Nowhere')],
        }),
      ]);

      expect(changes.rejected, isEmpty);
      final [saltmarsh, theMill, theAnchor] = changes.created;
      expect(theMill.parentId, isNull);
      expect(theMill.links.single.to, saltmarsh.id);
      expect(theMill.links.single.direction, CompassDirection.south);
      expect(theMill.links.single.distance, LinkDistance.near);
      expect(theAnchor.parentId, saltmarsh.id);
      expect(theAnchor.links, isEmpty);
      expect(
        [for (final part in changes.dropped) part.part],
        [LocationPart.parent, LocationPart.link],
      );
      expect(
        {for (final part in changes.dropped) part.problem},
        {'no known place has that name'},
      );
      // All three are laid out.
      expect([
        for (final row in changes.rows) row.position,
      ], everyElement(isNotNull));
    });

    test('from a place not from play is held by the place from play', () {
      final changes = apply(
        [
          locate({
            'name': 'Old Keep',
            'links': [link('Saltmarsh', direction: 'north', distance: 'far')],
          }),
        ],
        existing: [
          place(village, 'Saltmarsh', at: (0, 0)),
          place(mill, 'Old Keep', source: LocationSource.card, at: (0, 9)),
        ],
      );

      final updated = changes.updated.single;
      expect(updated.id, village);
      final held = updated.links.single;
      expect(held.to, mill);
      expect(held.direction, CompassDirection.south);
      expect(held.distance, LinkDistance.far);
      expect(
        changes.map!.routeBetween(mill, village)!.direction,
        CompassDirection.north,
      );
    });

    test(
      'fills in the direction the map lacks, on the place that holds it',
      () {
        final changes = apply(
          [
            locate({
              'name': 'The Mill',
              'links': [
                link('Saltmarsh', direction: 'south', distance: 'near'),
              ],
            }),
          ],
          existing: [
            place(village, 'Saltmarsh', links: [link(mill)]),
            place(mill, 'The Mill', at: (4, 0)),
          ],
        );

        final updated = changes.updated.single;
        expect(updated.id, village);
        expect(updated.links.single.direction, CompassDirection.north);
        expect(updated.links.single.distance, LinkDistance.near);
      },
    );
  });

  group('a link that contradicts the map', () {
    List<Location> map({bool millVisible = true}) => [
      place(
        village,
        'Saltmarsh',
        links: [link(mill, direction: 'north', distance: 'near')],
      ),
      place(
        mill,
        'The Mill',
        at: (0, -4),
        visibility: millVisible ? Visibility.player : Visibility.director,
      ),
    ];

    test('is left out with a warning naming both places', () {
      for (final (way, words) in [('south', 'south'), ('east', 'east')]) {
        final changes = apply([
          locate({
            'name': 'Saltmarsh',
            'links': [link('The Mill', direction: way)],
          }),
        ], existing: map());

        expect(problems(changes), ['it changes nothing']);
        expect(changes.rows, isEmpty);
        final contradiction = changes.contradictions.single;
        expect(contradiction.fromId, village);
        expect(contradiction.toId, mill);
        expect(contradiction.stored, CompassDirection.north);
        expect(contradiction.proposed, way);
        expect(changes.dropped.single.problem, 'it contradicts the map');
        expect(changes.warnings, [
          ContinuityWarning(
            'The story put The Mill $words of Saltmarsh, but the map has '
            'it north; the map was kept.',
            source: WarningSource.engine,
          ),
        ]);
      }
    });

    test('gives no warning when a place is hidden', () {
      final changes = apply([
        locate({
          'name': 'Saltmarsh',
          'links': [link('The Mill', direction: 'south')],
        }),
      ], existing: map(millVisible: false));

      expect(changes.contradictions, hasLength(1));
      expect(changes.warnings, isEmpty);
    });

    test('is only near the map one step away, with no warning', () {
      final changes = apply([
        locate({
          'name': 'Saltmarsh',
          'description': 'A town.',
          'links': [link('The Mill', direction: 'north_east')],
        }),
      ], existing: map());

      expect(changes.appliedIds, hasLength(1));
      expect(changes.contradictions, isEmpty);
      expect(changes.warnings, isEmpty);
      expect(changes.dropped.single.problem, 'it is already on the map');
      expect(
        changes.updated.single.links.single.direction,
        CompassDirection.north,
      );
    });
  });

  group('a turn', () {
    test('applies at most three', () {
      final changes = apply([
        for (final name in ['A', 'B', 'C', 'D']) locate({'name': name}),
      ]);

      expect(changes.appliedIds, hasLength(maxLocationsPerTurn));
      expect(problems(changes), ['more than 3 in a turn']);
    });

    test('on places that do not fit together applies none', () {
      final changes = apply(
        [
          locate({'name': 'A'}),
          locate({'name': 'B'}),
        ],
        existing: [
          place(village, 'Saltmarsh'),
          place(mill, 'saltmarsh', at: (4, 4)),
        ],
      );

      expect(changes.appliedIds, isEmpty);
      expect(problems(changes), [
        "the campaign's places do not fit together",
        "the campaign's places do not fit together",
      ]);
    });

    test('never quotes the proposals in a problem', () {
      final changes = apply(
        [
          locate({'name': 'Zzq Keep', 'zzq_field': 'zzq'}),
          locate({
            'name': 'Zzq Tower',
            'aliases': ['Zzq Saltmarsh'],
            'parent': 'Zzq Nowhere',
            'links': [link('Zzq Elsewhere')],
          }),
          // Before the third place, so the cap does not refuse it first.
          locate({'name': ''}),
          locate({'name': 'Zzq Hall', 'kind': 'zzq'}),
          locate({'name': 'Zzq Gate', 'links': 'zzq'}),
        ],
        existing: [
          place(village, 'Saltmarsh', aliases: ['Zzq Saltmarsh']),
        ],
      );

      // The stray field and the unknown kind are left out, and their places
      // kept (#407).
      expect(
        [for (final place in changes.created) place.name],
        ['Zzq Keep', 'Zzq Tower', 'Zzq Hall'],
      );
      expect(problems(changes), ['it names no place', 'more than 3 in a turn']);
      expect(
        [for (final part in changes.dropped) part.part],
        [
          LocationPart.field,
          LocationPart.alias,
          LocationPart.parent,
          LocationPart.link,
          LocationPart.value,
        ],
      );
      for (final problem in [
        ...problems(changes),
        for (final part in changes.dropped) part.problem,
      ]) {
        expect(problem.toLowerCase(), isNot(contains('zzq')));
      }
    });

    test('never moves a place, and saves those the layout placed', () {
      final unplaced = place(
        mill,
        'Old Keep',
        source: LocationSource.card,
        at: null,
      );
      final changes = apply(
        [
          locate({'name': 'The Rusty Anchor', 'visibility': 'player'}),
        ],
        existing: [
          place(village, 'Saltmarsh', at: (2, 3)),
          unplaced,
        ],
      );

      expect(
        [for (final row in changes.rows) row.id],
        [mill, changes.created.single.id],
      );
      expect(changes.updated, isEmpty);
      final saltmarsh = changes.map![village]!;
      expect((saltmarsh.position!.x, saltmarsh.position!.y), (2.0, 3.0));
      expect(changes.map![mill]!.position, isNotNull);
      expect(changes.summaries, ['New place: The Rusty Anchor']);
    });

    test('tells only of places the player may know', () {
      final changes = apply(
        [
          locate({'name': 'Saltmarsh', 'visibility': 'player'}),
          locate({'name': 'The Vault'}),
          locate({'name': 'The Rusty Anchor', 'visibility': 'player'}),
        ],
        existing: [
          place(anchor, 'The Rusty Anchor', visibility: Visibility.director),
        ],
      );

      expect(changes.summaries, [
        'New place: Saltmarsh',
        'Place revealed: The Rusty Anchor',
      ]);
    });
  });

  group('a loose proposal (#407)', () {
    test('reads enum values in another case or spelling', () {
      final changes = apply([
        locate({
          'name': 'Saltmarsh',
          'kind': 'Settlement',
          'visibility': 'Player',
          'discovery': 'heard of',
        }),
      ]);

      final created = changes.created.single;
      expect(created.kind, LocationKind.settlement);
      expect(created.visibility, Visibility.player);
      expect(created.discovery, LocationDiscovery.heardOf);
      expect(changes.dropped, isEmpty);
      expect(changes.repairs, {LocationRepair.valueCaseFixed});
    });

    test('ignores blank, null and placeholder fields', () {
      final changes = apply([
        locate({
          'name': 'The Rusty Anchor',
          'aliases': null,
          'kind': '',
          'building_type': '',
          'description': null,
          'parent': '',
          'links': 'none',
          'visibility': null,
          'discovery': 'N/A',
        }),
      ]);

      final created = changes.created.single;
      expect(created.kind, LocationKind.other);
      expect(created.buildingType, isNull);
      expect(created.visibility, Visibility.director);
      expect(created.discovery, LocationDiscovery.heardOf);
      expect(created.parentId, isNull);
      expect(changes.dropped, isEmpty);
      expect(changes.repairs, {LocationRepair.blankValueIgnored});
    });

    test('makes a place with a building type and no kind a building', () {
      final changes = apply([
        locate({'name': 'The Rusty Anchor', 'building_type': 'tavern'}),
      ]);

      final created = changes.created.single;
      expect(created.kind, LocationKind.building);
      expect(created.buildingType, BuildingType.tavern);
      expect(changes.repairs, {LocationRepair.kindFromBuildingType});
    });

    test('drops a kind the engine does not know, and the place is other', () {
      final changes = apply([
        locate({'name': 'Saltmarsh', 'kind': 'town'}),
      ]);

      expect(changes.created.single.kind, LocationKind.other);
      final dropped = changes.dropped.single;
      expect(dropped.part, LocationPart.value);
      expect(dropped.problem, 'kind is not one the engine knows');
    });

    test('reads a single alias', () {
      final changes = apply([
        locate({'name': 'The Rusty Anchor', 'aliases': 'the tavern'}),
      ]);

      expect(changes.created.single.aliases, ['the tavern']);
      expect(changes.repairs, {LocationRepair.aliasesWrapped});
    });

    test('reads a single link, and compass words in other forms', () {
      for (final (way, expected) in [
        ('north-east', CompassDirection.northEast),
        ('NE', CompassDirection.northEast),
        ('northeast', CompassDirection.northEast),
        ('South West', CompassDirection.southWest),
      ]) {
        final changes = apply(
          [
            locate({
              'name': 'The Mill',
              'links': {
                'to': 'Saltmarsh',
                'direction': way,
                'distance': 'Near',
              },
            }),
          ],
          existing: [place(village, 'Saltmarsh')],
        );

        final held = changes.created.single.links.single;
        expect(held.to, village, reason: way);
        expect(held.direction, expected, reason: way);
        expect(held.distance, LinkDistance.near, reason: way);
        expect(changes.dropped, isEmpty, reason: way);
        expect(changes.repairs, {
          LocationRepair.linksWrapped,
          LocationRepair.valueCaseFixed,
        }, reason: way);
      }
    });

    test('keeps a link without a distance it does not know', () {
      final changes = apply(
        [
          locate({
            'name': 'The Mill',
            'links': [
              {'to': 'Saltmarsh', 'direction': 'north', 'distance': 'close'},
            ],
          }),
        ],
        existing: [place(village, 'Saltmarsh')],
      );

      final held = changes.created.single.links.single;
      expect(held.direction, CompassDirection.north);
      expect(held.distance, isNull);
      final dropped = changes.dropped.single;
      expect(dropped.part, LocationPart.link);
      expect(dropped.problem, 'its distance is not one the engine knows');
    });

    test('ignores a reason inside updates', () {
      final changes = apply([
        locate({'name': 'The Mill', 'reason': 'Ari saw it.'}),
      ]);

      expect(changes.created.single.name, 'The Mill');
      expect(changes.dropped, isEmpty);
      expect(changes.repairs, {LocationRepair.reasonInUpdatesIgnored});
    });

    test('drops a field a place does not have, and keeps the place', () {
      final changes = apply([
        locate({'name': 'The Ferry', 'owner': 'Edrin'}),
      ]);

      expect(changes.created.single.name, 'The Ferry');
      final dropped = changes.dropped.single;
      expect(dropped.part, LocationPart.field);
      expect(dropped.problem, 'a place has no such field');
    });

    test('reads a field name in camel case', () {
      final changes = apply([
        locate({
          'name': 'The Rusty Anchor',
          'kind': 'building',
          'buildingType': 'inn',
        }),
      ]);

      expect(changes.created.single.buildingType, BuildingType.inn);
      expect(changes.repairs, {LocationRepair.keyFixed});
    });

    test('records only repairs it lists', () {
      final changes = apply(
        [
          locate({
            'Name': 'The Rusty Anchor',
            'Kind': 'Building',
            'building-type': 'Tavern',
            'aliases': 'the tavern',
            'parent': '',
            'links': {'to': 'Saltmarsh', 'direction': 'NE', 'way': 'road'},
            'reason': 'x',
          }),
          locate({'name': 'Cellar', 'building_type': 'inn'}),
        ],
        existing: [place(village, 'Saltmarsh')],
      );

      expect(changes.rejected, isEmpty);
      expect(changes.repairs, isNotEmpty);
      expect(locationRepairs, containsAll(changes.repairs));
      expect(changes.repairs, {
        LocationRepair.keyFixed,
        LocationRepair.reasonInUpdatesIgnored,
        LocationRepair.blankValueIgnored,
        LocationRepair.valueCaseFixed,
        LocationRepair.kindFromBuildingType,
        LocationRepair.aliasesWrapped,
        LocationRepair.linksWrapped,
      });
    });

    test('still creates a hidden place hidden', () {
      final changes = apply([
        locate({'name': 'The Vault', 'visibility': 'Director'}),
      ]);

      expect(changes.created.single.playerVisible, isFalse);
      expect(changes.summaries, isEmpty);
    });

    test('never reveals a place for a visibility it does not know', () {
      final changes = apply(
        [
          locate({'name': 'The Vault', 'visibility': 'everyone'}),
          locate({
            'name': 'The Rusty Anchor',
            'visibility': 'everyone',
            'description': 'Smoky.',
          }),
        ],
        existing: [
          place(anchor, 'The Rusty Anchor', visibility: Visibility.director),
        ],
      );

      expect(changes.created.single.playerVisible, isFalse);
      expect(changes.updated.single.playerVisible, isFalse);
      expect(changes.revealedIds, isEmpty);
      expect(changes.summaries, isEmpty);
      expect(
        {for (final part in changes.dropped) part.problem},
        {'visibility is not one the engine knows'},
      );
    });
  });

  group('the contracts', () {
    /// The example object in [contract], with each `"<...>"` placeholder
    /// as `"x"`.
    Object? example(String contract) {
      final start = contract.indexOf('{');
      final end = balancedObjectEnd(contract, start)!;
      final object = contract
          .substring(start, end)
          .replaceAll(RegExp(r'"<[^"]*>"'), '"x"');
      return jsonDecode(object);
    }

    test('give their examples as valid JSON', () {
      for (final contract in [locationContract, moveContract]) {
        expect(
          example(contract),
          isA<Map<String, dynamic>>(),
          reason: contract,
        );
      }
    });

    test('a placeholder copied as written is left out as a value', () {
      final changes = apply([
        locate({
          'name': 'The Rusty Anchor',
          'kind': '<region, settlement, building, room, wilderness or other>',
        }),
      ]);

      expect(changes.created.single.kind, LocationKind.other);
      expect(changes.dropped.single.part, LocationPart.value);
    });
  });

  group('the prompt', () {
    final saltmarsh = place(
      village,
      'Saltmarsh',
      kind: LocationKind.settlement,
      time: '2001-01-01T00:00:01Z',
    );
    final theMill = place(
      mill,
      'The Mill',
      at: (0, -4),
      time: '2001-01-01T00:00:02Z',
    );
    final theAnchor = place(
      anchor,
      'The Rusty Anchor',
      parent: village,
      aliases: ['the tavern'],
      kind: LocationKind.building,
      buildingType: BuildingType.tavern,
      description: 'A smoky\n\n  tavern.',
      links: [
        link(mill, direction: 'north', distance: 'near'),
        link(cellar, direction: 'south'),
      ],
      at: (1, 1),
      time: '2001-01-01T00:00:00Z',
    );
    final vault = place(
      cellar,
      'Vault of Ashes',
      parent: anchor,
      visibility: Visibility.director,
      description: 'Sealed beneath the chapel.',
      at: (2, 2),
      time: '2001-01-01T00:00:03Z',
    );
    final map = LocationMap([saltmarsh, theMill, theAnchor, vault]);

    test('lists the places the player knows, by relevance', () {
      expect(knownPlacesText(map, focusId: anchor).split('\n'), [
        'Known places:',
        '- The Rusty Anchor (building, tavern; also called the tavern; '
            'inside Saltmarsh; The Mill to the north, near): A smoky tavern.',
        '- Saltmarsh (settlement)',
        '- The Mill (other; The Rusty Anchor to the south, near)',
      ]);
      // With no focus, the latest changed first.
      expect(knownPlacesText(map).split('\n').skip(1), [
        startsWith('- The Mill'),
        startsWith('- Saltmarsh'),
        startsWith('- The Rusty Anchor'),
      ]);
    });

    test('never names a hidden place to the player', () {
      final known = knownPlacesText(map, focusId: cellar);
      expect(known, isNot(contains('Vault')));
      expect(known, isNot(contains('Sealed')));
    });

    test('lists hidden places under their heading', () {
      expect(hiddenPlacesText(map, focusId: anchor).split('\n'), [
        hiddenPlacesHeading,
        '- Vault of Ashes (other; inside The Rusty Anchor; '
            'The Rusty Anchor to the north): Sealed beneath the chapel.',
      ]);
    });

    test('lists nothing when there are no places', () {
      expect(knownPlacesText(null), '');
      expect(hiddenPlacesText(null), '');
      expect(knownPlacesText(LocationMap(const [])), '');
      expect(hiddenPlacesText(LocationMap(const [])), '');
      expect(hiddenPlacesText(LocationMap([saltmarsh])), '');
    });

    test('lists at most a few, each cut short', () {
      final long = 'x' * 300;
      final many = LocationMap([
        for (var i = 1; i <= 20; i++)
          place(
            id(i),
            'Place $i\nline',
            at: (i * 2.0, 0),
            description: long,
            visibility: i.isEven ? Visibility.player : Visibility.director,
          ),
      ]);

      final known = knownPlacesText(many).split('\n');
      expect(known, hasLength(maxKnownPlacesInPrompt - 1));
      expect(known[1], startsWith('- Place 20 line (other): xxx'));
      expect(known[1], endsWith('x...'));
      expect(known[1].length, lessThan(250));
      final hidden = hiddenPlacesText(many).split('\n');
      expect(hidden, hasLength(maxHiddenPlacesInPrompt + 1));
    });

    test('caps the places the player knows at twelve', () {
      final many = LocationMap([
        for (var i = 1; i <= 15; i++)
          place(id(i), 'Place $i', at: (i * 2.0, 0)),
      ]);
      expect(
        knownPlacesText(many).split('\n'),
        hasLength(maxKnownPlacesInPrompt + 1),
      );
    });

    test('lists a place the action names, though it is old (#993)', () {
      final many = LocationMap([
        for (var i = 1; i <= 15; i++)
          place(id(i), 'Place $i', at: (i * 2.0, 0)),
        place(
          id(16),
          'The Silver Gate',
          at: (40, 0),
          time: '2000-01-01T00:00:00Z',
        ),
      ]);
      expect(knownPlacesText(many), isNot(contains('Silver Gate')));
      final named = NamesInPlay.find('I go to the silver gate.', [
        const PlayName('The Silver Gate'),
        const PlayName('Place 3'),
      ]);
      final lines = knownPlacesText(many, inPlay: named).split('\n');
      expect(lines, hasLength(maxKnownPlacesInPrompt + 1));
      expect(lines[1], startsWith('- The Silver Gate'));
    });

    test('lists a place the last turns named after the action\'s', () {
      final many = LocationMap([
        for (var i = 1; i <= 15; i++)
          place(id(i), 'Place $i', at: (i * 2.0, 0)),
        place(
          id(16),
          'The Silver Gate',
          at: (40, 0),
          time: '2000-01-01T00:00:00Z',
        ),
        place(
          id(17),
          'The Eelback Channel',
          at: (42, 0),
          time: '2000-01-01T00:00:00Z',
        ),
      ]);
      final text = knownPlacesText(
        many,
        inPlay: NamesInPlay.find('Eelback Channel', [
          const PlayName('The Eelback Channel'),
        ]),
        sticky: NamesInPlay.find('the Silver Gate', [
          const PlayName('The Silver Gate'),
        ]),
      ).split('\n');
      expect(text[1], startsWith('- The Eelback Channel'));
      expect(text[2], startsWith('- The Silver Gate'));
    });

    test('focuses on the place changed last', () {
      expect(latestChangedPlaceId(const []), isNull);
      expect(latestChangedPlaceId(map.locations), cellar);
      expect(
        latestChangedPlaceId([
          place(id(7), 'A', created: '2001-01-01T00:00:01Z'),
          place(id(8), 'B'),
          place(id(6), 'C', created: '2001-01-01T00:00:01Z'),
        ]),
        id(7),
      );
      // A whole second is before a fraction of it (#528).
      expect(
        latestChangedPlaceId([
          place(id(7), 'A', time: '2001-01-01T00:00:00.250000Z'),
          place(id(8), 'B', time: '2001-01-01T00:00:00Z'),
        ]),
        id(7),
      );
      expect(
        latestChangedPlaceId([
          place(id(7), 'A', created: '2001-01-01T00:00:00.250000Z'),
          place(id(8), 'B'),
        ]),
        id(7),
      );
    });

    group('in the turn context', () {
      final campaign = Campaign.validate({
        'title': 'Ash Coast',
        'user_character_id': 'pc',
        'primary_npc_id': 'npc',
      });
      final ari = Character.validate({
        'id': 'pc',
        'name': 'Ari',
        'role': 'user',
        'description': '',
      });
      final edrin = Character.validate({
        'id': 'npc',
        'name': 'Edrin',
        'role': 'npc',
        'description': '',
      });
      LoadedCampaignContext load({
        bool locations = false,
        String known = '',
        String hidden = '',
      }) => loadCampaignContext(
        campaign: campaign,
        user: ari,
        npc: edrin,
        sx5Instructions: 'SX-5',
        campaignFacts: true,
        knownFacts: 'Known world facts:\n- Rain.',
        locations: locations,
        knownPlaces: known,
        hiddenPlaces: hidden,
      );

      test('is unchanged unless the device asks for places', () {
        expect(
          load(known: 'Known places:\n- A', hidden: 'B').assembly.text,
          load().assembly.text,
        );
        expect(
          load().assembly.protectedText,
          isNot(contains('"type": "location"')),
        );
      });

      test('ends the scene with the known places, and hides the rest', () {
        final known = knownPlacesText(map);
        final hidden = hiddenPlacesText(map);
        final assembly = load(
          locations: true,
          known: known,
          hidden: hidden,
        ).assembly;

        // The contracts are fixed text; the hidden places change from
        // turn to turn, so they follow the fixed text (#532).
        expect(
          assembly.fixedText,
          contains(
            '$campaignFactsContract\n\n$locationContract\n\n'
            '$moveContract',
          ),
        );
        expect(assembly.fixedText, isNot(contains(hidden)));
        expect(assembly.turnText, hidden);
        expect(
          assembly.protectedText,
          endsWith('[${ContextAssembly.turnHeading}]\n$hidden'),
        );
        final scene = assembly.layers.singleWhere(
          (layer) => layer.name == PromptLayerName.scene,
        );
        expect(scene.content, 'Known world facts:\n- Rain.\n$known');
        expect(assembly.contextText, isNot(contains('Vault')));
      });
    });
  });

  test('the location proposals file imports no Flutter', () {
    final source = File('lib/engine/src/location_proposals.dart')
        .readAsStringSync();
    expect(source, isNot(contains('package:flutter')));
    expect(source, isNot(contains('dart:ui')));
    expect(source, isNot(contains('dart:io')));
  });
}
