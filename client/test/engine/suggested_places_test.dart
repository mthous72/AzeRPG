// Suggested and skipped places (#804, ADR-011): with New places on Ask me, a
// turn's new player-visible place is only suggested. It is not on the map
// until it is added, a skipped one is not offered again, and a move to a
// suggested place adds it.
import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

String id(int n) => '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

final village = id(1);
final oak = id(2);
final hollow = id(3);
final keep = id(4);

Location place(
  String id,
  String name, {
  String? parent,
  List<Map<String, dynamic>> links = const [],
  List<String> aliases = const [],
  String visibility = Visibility.player,
  String? suggestion,
  (double, double)? at,
  String discovery = LocationDiscovery.heardOf,
}) => Location.validate({
  'id': id,
  'name': name,
  'aliases': aliases,
  'parent_id': parent,
  'links': links,
  'source': LocationSource.play,
  'visibility': visibility,
  'discovery': discovery,
  'suggestion': suggestion,
  if (at != null) 'position': {'x': at.$1, 'y': at.$2},
  'created_at': '2001-01-01T00:00:00Z',
  'updated_at': '2001-01-01T00:00:00Z',
});

Map<String, dynamic> locate(Map<String, dynamic> updates) => {
  'type': 'location',
  'updates': updates,
  'reason': 'It is there.',
};

Map<String, dynamic> move(String name) => {
  'type': 'move',
  'updates': {'name': name},
  'reason': 'They go.',
};

Turn turn(List<Map<String, dynamic>> proposals) => Turn.validate({
  'id': 'turn-1',
  'campaign_id': 'c',
  'player_input': 'look around',
  'narration': 'The road goes on.',
  'proposed_updates': proposals,
});

LocationChanges ask(
  List<Map<String, dynamic>> proposals, {
  List<Location> existing = const [],
  List<Location> pending = const [],
}) => applyLocationProposals(
  turn(proposals),
  existing: existing,
  pending: pending,
  ask: true,
  env: TestEnv(),
);

Location home() => place(
  village,
  'Saltmarsh',
  at: (0, 0),
  discovery: LocationDiscovery.visited,
);

List<String> problems(LocationChanges changes) => [
  for (final rejected in changes.rejected) rejected.problem,
];

void main() {
  group('Location model', () {
    test('a place on the map has no suggestion, and none is written', () {
      final plain = place(village, 'Saltmarsh', at: (0, 0));
      expect(plain.suggestion, isNull);
      expect(plain.onMap, isTrue);
      expect(plain.json.containsKey('suggestion'), isFalse);
    });

    test('a suggested place keeps it, and may be added to the map', () {
      final suggested = place(
        oak,
        'The Old Oak',
        suggestion: LocationSuggestion.suggested,
      );
      expect(suggested.onMap, isFalse);
      expect(suggested.json['suggestion'], 'suggested');
      expect(suggested.addedToMap.json.containsKey('suggestion'), isFalse);
    });

    test('an unknown suggestion is refused', () {
      expect(
        () => Location.validate({
          ...place(oak, 'The Old Oak').json,
          'suggestion': 'maybe',
        }),
        throwsA(isA<ValidationError>()),
      );
    });
  });

  group('Ask me', () {
    test('a new player-visible place is suggested, not on the map', () {
      final changes = ask(
        [
          locate({'name': 'The Old Oak', 'visibility': 'player'}),
        ],
        existing: [home()],
      );

      expect(changes.rejected, isEmpty);
      expect(changes.appliedIds, hasLength(1));
      final oakPlace = changes.suggested.single;
      expect(oakPlace.name, 'The Old Oak');
      expect(oakPlace.suggestion, LocationSuggestion.suggested);
      expect(oakPlace.position, isNull);
      expect(changes.created, isEmpty);
      expect(changes.map!.locations.map((p) => p.name), ['Saltmarsh']);
      expect(changes.rows, contains(oakPlace));
      expect(changes.summaries, isEmpty);
    });

    test('a hidden new place is added as today', () {
      final changes = ask(
        [
          locate({'name': 'The Secret Keep'}),
        ],
        existing: [home()],
      );

      expect(changes.suggested, isEmpty);
      expect(changes.created.single.name, 'The Secret Keep');
      expect(changes.created.single.position, isNotNull);
      expect(changes.map!.locations, hasLength(2));
    });

    test('an update to a known place applies as today', () {
      final changes = ask(
        [
          locate({
            'name': 'Saltmarsh',
            'aliases': ['the marsh'],
            'description': 'Reeds and mud.',
          }),
        ],
        existing: [home()],
      );

      expect(changes.suggested, isEmpty);
      expect(changes.updated.single.aliases, ['the marsh']);
      expect(changes.map!.find('the marsh')!.id, village);
    });

    test('a skipped name or alias is ignored, not suggested again', () {
      final skipped = place(
        oak,
        'The Old Oak',
        aliases: ['big tree'],
        suggestion: LocationSuggestion.skipped,
      );
      for (final name in ['the old oak', 'Big Tree']) {
        final changes = ask(
          [
            locate({'name': name, 'visibility': 'player'}),
          ],
          existing: [home()],
          pending: [skipped],
        );

        expect(changes.suggested, isEmpty, reason: name);
        expect(changes.created, isEmpty, reason: name);
        expect(problems(changes), ['the player skipped that place']);
        expect(changes.appliedIds, isEmpty);
      }
    });

    test('a place already suggested waits for the player', () {
      final waiting = place(
        oak,
        'The Old Oak',
        suggestion: LocationSuggestion.suggested,
      );
      final changes = ask(
        [
          locate({'name': 'The Old Oak', 'visibility': 'player'}),
        ],
        existing: [home()],
        pending: [waiting],
      );

      expect(changes.suggested, isEmpty);
      expect(problems(changes), [
        'the player has not decided about that place',
      ]);
    });

    test('a suggested place gets the parent and routes proposed', () {
      final changes = ask(
        [
          locate({
            'name': 'The Hollow',
            'visibility': 'player',
            'parent': 'Saltmarsh',
            'links': [
              {'to': 'Saltmarsh', 'direction': 'north'},
            ],
          }),
        ],
        existing: [home()],
      );

      final hollowPlace = changes.suggested.single;
      expect(hollowPlace.parentId, village);
      expect(hollowPlace.links.single.to, village);
      // Nothing on the map refers to it.
      expect(changes.map!.locations.single.links, isEmpty);
    });

    test(
      'a suggested place inside another suggested place keeps its parent',
      () {
        final changes = ask(
          [
            locate({'name': 'The Old Oak', 'visibility': 'player'}),
            locate({
              'name': 'The Hollow',
              'visibility': 'player',
              'parent': 'The Old Oak',
            }),
          ],
          existing: [home()],
        );

        expect(changes.suggested.map((p) => p.name), [
          'The Old Oak',
          'The Hollow',
        ]);
        final byName = {for (final p in changes.suggested) p.name: p};
        expect(byName['The Hollow']!.parentId, byName['The Old Oak']!.id);
        expect(changes.map!.locations, hasLength(1));
      },
    );

    test('a hidden place under a suggested parent loses that parent', () {
      final changes = ask(
        [
          locate({'name': 'The Old Oak', 'visibility': 'player'}),
          locate({'name': 'The Hollow', 'parent': 'The Old Oak'}),
        ],
        existing: [home()],
      );

      final hidden = changes.created.single;
      expect(hidden.name, 'The Hollow');
      expect(hidden.parentId, isNull);
      expect(changes.map!.locations, hasLength(2));
    });

    test('a known place does not gain a route to a suggested one', () {
      final changes = ask(
        [
          locate({
            'name': 'The Old Oak',
            'visibility': 'player',
            'links': [
              {'to': 'Saltmarsh', 'direction': 'east'},
            ],
          }),
          locate({
            'name': 'Saltmarsh',
            'links': [
              {'to': 'The Old Oak', 'direction': 'east'},
            ],
          }),
        ],
        existing: [home()],
      );

      for (final place in changes.map!.locations) {
        expect(place.links, isEmpty, reason: place.name);
      }
    });

    test('without ask, a new player-visible place is added as today', () {
      final changes = applyLocationProposals(
        turn([
          locate({'name': 'The Old Oak', 'visibility': 'player'}),
        ]),
        existing: [home()],
        env: TestEnv(),
      );

      expect(changes.suggested, isEmpty);
      expect(changes.created.single.name, 'The Old Oak');
      expect(changes.map!.locations, hasLength(2));
    });
  });

  group('a move', () {
    LocationMap map() => LocationMap([home()]);

    MoveChanges moveTo(String name, List<Location> pending) =>
        applyMoveProposals(
          turn([move(name)]),
          map: map(),
          pending: pending,
          currentId: village,
          env: TestEnv(),
        );

    test('to a suggested place adds it, visited', () {
      final suggested = place(
        oak,
        'The Old Oak',
        parent: village,
        suggestion: LocationSuggestion.suggested,
      );

      final changes = moveTo('old oak', [suggested]);

      expect(changes.placeId, oak);
      expect(changes.rejected, isEmpty);
      expect(changes.appliedIds, hasLength(1));
      final added = changes.map![oak]!;
      expect(added.onMap, isTrue);
      expect(added.position, isNotNull);
      expect(added.discovery, LocationDiscovery.visited);
      expect(changes.place, isNotNull);
      expect(changes.added.map((p) => p.id), contains(oak));
      expect(changes.added.every((p) => p.onMap), isTrue);
    });

    test('to a suggested place adds its suggested parent too', () {
      final parent = place(
        oak,
        'The Old Oak',
        suggestion: LocationSuggestion.suggested,
      );
      final child = place(
        hollow,
        'The Hollow',
        parent: oak,
        suggestion: LocationSuggestion.suggested,
      );

      final changes = moveTo('hollow', [parent, child]);

      expect(changes.placeId, hollow);
      expect(changes.map![oak], isNotNull);
      expect(changes.map![hollow]!.parentId, oak);
      expect(changes.added.map((p) => p.id), containsAll([oak, hollow]));
    });

    test('to a skipped place is rejected, and stays where it was', () {
      final skipped = place(
        oak,
        'The Old Oak',
        suggestion: LocationSuggestion.skipped,
      );

      final changes = moveTo('The Old Oak', [skipped]);

      expect(changes.placeId, village);
      expect(changes.appliedIds, isEmpty);
      expect(changes.added, isEmpty);
      expect(changes.rejected.single.problem, 'the player skipped that place');
      expect(changes.map!.locations, hasLength(1));
    });

    test('to a known place is as before', () {
      final changes = moveTo('Saltmarsh', [
        place(oak, 'The Old Oak', suggestion: LocationSuggestion.suggested),
      ]);
      expect(changes.placeId, village);
      expect(changes.added, isEmpty);
    });

    test('to a suggested place on an empty map adds it as the first', () {
      final suggested = place(
        oak,
        'The Old Oak',
        suggestion: LocationSuggestion.suggested,
      );
      final changes = applyMoveProposals(
        turn([move('The Old Oak')]),
        pending: [suggested],
        env: TestEnv(),
      );

      expect(changes.placeId, oak);
      expect(changes.map!.locations.single.position, isNotNull);
    });
  });

  group('addSuggested', () {
    test('adds the place and its suggested parent, and lays both out', () {
      final parent = place(
        oak,
        'The Old Oak',
        suggestion: LocationSuggestion.suggested,
      );
      final child = place(
        hollow,
        'The Hollow',
        parent: oak,
        links: [
          {'to': village, 'direction': 'north', 'distance': null},
        ],
        suggestion: LocationSuggestion.suggested,
      );

      final added = addSuggested([home()], [parent, child], [hollow]);

      expect(added.ids, {oak, hollow});
      expect(added.map.locations, hasLength(3));
      for (final p in added.map.locations) {
        expect(p.position, isNotNull, reason: p.name);
        expect(p.onMap, isTrue);
      }
      expect(added.map[hollow]!.parentId, oak);
      expect(added.map[hollow]!.links.single.to, village);
      expect(added.rows.map((p) => p.id), containsAll([oak, hollow]));
      expect(added.rows.map((p) => p.id), isNot(contains(village)));
    });

    test('drops a skipped parent and routes to places not on the map', () {
      final skipped = place(
        oak,
        'The Old Oak',
        suggestion: LocationSuggestion.skipped,
      );
      final other = place(
        keep,
        'The Keep',
        suggestion: LocationSuggestion.suggested,
      );
      final child = place(
        hollow,
        'The Hollow',
        parent: oak,
        links: [
          {'to': keep, 'direction': 'east', 'distance': null},
        ],
        suggestion: LocationSuggestion.suggested,
      );

      final added = addSuggested([home()], [skipped, other, child], [hollow]);

      expect(added.ids, {hollow});
      expect(added.map[hollow]!.parentId, isNull);
      expect(added.map[hollow]!.links, isEmpty);
      expect(added.map[oak], isNull);
    });

    test('adds a skipped place when asked', () {
      final skipped = place(
        oak,
        'The Old Oak',
        suggestion: LocationSuggestion.skipped,
      );
      final added = addSuggested([home()], [skipped], [oak]);
      expect(added.map[oak]!.onMap, isTrue);
    });

    test('an ID that is not pending adds nothing', () {
      expect(
        () => addSuggested([home()], const [], [oak]),
        throwsA(isA<LocationNotFoundError>()),
      );
      expect(
        () => addSuggested([home()], const [], const []),
        throwsA(isA<LocationNotFoundError>()),
      );
    });

    test('a name the map has taken since is refused', () {
      final taken = place(
        oak,
        'Saltmarsh',
        suggestion: LocationSuggestion.suggested,
      );
      expect(
        () => addSuggested([home()], [taken], [oak]),
        throwsA(isA<LocationMapError>()),
      );
    });
  });

  group('skipSuggested', () {
    test('skips the place and the suggested places inside it', () {
      final parent = place(
        oak,
        'The Old Oak',
        suggestion: LocationSuggestion.suggested,
      );
      final child = place(
        hollow,
        'The Hollow',
        parent: oak,
        suggestion: LocationSuggestion.suggested,
      );
      final other = place(
        keep,
        'The Keep',
        suggestion: LocationSuggestion.suggested,
      );

      final skipped = skipSuggested([parent, child, other], [oak]);

      expect(skipped.map((p) => p.id), [oak, hollow]);
      expect(
        skipped.every((p) => p.suggestion == LocationSuggestion.skipped),
        isTrue,
      );
    });

    test('leaves an already skipped place out, and refuses a stranger', () {
      final skipped = place(
        oak,
        'The Old Oak',
        suggestion: LocationSuggestion.skipped,
      );
      expect(skipSuggested([skipped], [oak]), isEmpty);
      expect(
        () => skipSuggested([skipped], [keep]),
        throwsA(isA<LocationNotFoundError>()),
      );
    });
  });

  group('EngineRules.newPlaces', () {
    test('is Add automatically by default, and stored only for Ask me', () {
      expect(EngineRules.standard.newPlaces, NewPlaces.auto);
      expect(EngineRules.standard.asksAboutPlaces, isFalse);
      expect(EngineRules.standard.toJson(), isEmpty);

      final asking = EngineRules.standard.copyWith(newPlaces: NewPlaces.ask);
      expect(asking.asksAboutPlaces, isTrue);
      expect(asking.toJson(), {'new_places': 'ask'});
      expect(EngineRules.fromJson(asking.toJson()), asking);
      expect(asking.isStandard, isFalse);
    });

    test('an unknown value is Add automatically', () {
      expect(
        EngineRules.fromJson({'new_places': 'maybe'}).newPlaces,
        NewPlaces.auto,
      );
      expect(
        EngineRules.standard.copyWith(newPlaces: 'maybe').newPlaces,
        NewPlaces.auto,
      );
    });
  });
}
