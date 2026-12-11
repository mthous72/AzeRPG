// Turns say where the scene is (#347, ADR-011): a move names a known
// place, which becomes current, revealed and visited.
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

String id(int n) => '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

final village = id(1);
final anchor = id(2);
final cellar = id(3);

Location place(
  String id,
  String name, {
  String visibility = Visibility.player,
  String discovery = LocationDiscovery.heardOf,
  List<String> aliases = const [],
}) =>
    Location.validate({
      'id': id,
      'name': name,
      'aliases': aliases,
      'source': LocationSource.play,
      'visibility': visibility,
      'discovery': discovery,
      'position': {'x': 0.0, 'y': 0.0},
      'created_at': '2000-01-01T00:00:00Z',
      'updated_at': '2000-01-01T00:00:00Z',
    });

Map<String, dynamic> move(Object? name,
        {Map<String, dynamic> extra = const {}}) =>
    {
      'type': 'move',
      'updates': {'name': name, ...extra},
      'reason': 'They walk there.',
    };

Turn turn(List<Map<String, dynamic>> proposals) => Turn.validate({
      'id': 'turn-1',
      'campaign_id': 'c',
      'player_input': 'walk',
      'narration': 'They walk.',
      'proposed_updates': proposals,
    });

LocationMap known() => LocationMap([
      place(village, 'Saltmarsh', discovery: LocationDiscovery.visited),
      place(anchor, 'The Rusty Anchor', aliases: ['the tavern']),
      place(cellar, 'Smugglers Cellar', visibility: Visibility.director),
    ]);

MoveChanges apply(List<Map<String, dynamic>> proposals,
        {LocationMap? map, String? currentId}) =>
    applyMoveProposals(turn(proposals),
        map: map ?? known(), currentId: currentId, env: TestEnv());

List<String> problems(MoveChanges changes) =>
    [for (final rejected in changes.rejected) rejected.problem];

void main() {
  test('a move to a known place makes it current and visited', () {
    final changes = apply([move('rusty anchor')], currentId: village);

    expect(changes.placeId, anchor);
    expect(changes.previousId, village);
    expect(changes.moved, isTrue);
    expect(changes.rejected, isEmpty);
    expect(changes.appliedIds, hasLength(1));
    expect(changes.place!.discovery, LocationDiscovery.visited);
    expect(changes.place!.updatedAt, '2001-01-01T00:00:00Z');
    expect(changes.map![anchor]!.discovery, LocationDiscovery.visited);
    expect(changes.summaries, ['Now at: The Rusty Anchor']);
  });

  test('a move by alias finds the place', () {
    expect(apply([move('The Tavern')]).placeId, anchor);
  });

  test('a move to a hidden place reveals it and marks it visited', () {
    final changes = apply([move('Smugglers Cellar')]);

    expect(changes.placeId, cellar);
    expect(changes.place!.playerVisible, isTrue);
    expect(changes.place!.discovery, LocationDiscovery.visited);
    expect(changes.summaries, ['Now at: Smugglers Cellar']);
  });

  test('a move may name a place the same turn created', () {
    final proposals = [
      {
        'type': 'location',
        'updates': {'name': 'The Mill', 'visibility': 'player'},
        'reason': 'It is there.',
      },
      move('The Mill'),
    ];
    final places = applyLocationProposals(turn(proposals),
        existing: known().locations, env: TestEnv());
    final changes = applyMoveProposals(turn(proposals),
        map: places.map, currentId: village, env: TestEnv());

    final mill = places.created.single;
    expect(changes.placeId, mill.id);
    expect(changes.place!.discovery, LocationDiscovery.visited);
    expect(changes.summaries, ['Now at: The Mill']);
  });

  group('is rejected, and the place stays,', () {
    for (final (label, proposal, problem) in [
      (
        'for an unknown name',
        move('Nowhere Keep'),
        'no known place has that name'
      ),
      ('for a blank name', move('  '), 'it names no place'),
      ('for a name that is not text', move(7), 'it names no place'),
      (
        'for a place under another key that no place has (#407)',
        {
          'type': 'move',
          'updates': {'place': 'Nowhere Keep'},
        },
        'no known place has that name'
      ),
    ]) {
      test(label, () {
        final changes = apply([proposal], currentId: village);

        expect(problems(changes), [problem]);
        expect(changes.placeId, village);
        expect(changes.moved, isFalse);
        expect(changes.appliedIds, isEmpty);
        expect(changes.place, isNull);
        expect(changes.summaries, isEmpty);
        for (final problem in problems(changes)) {
          expect(problem, isNot(contains('Nowhere')));
          expect(problem, isNot(contains('Saltmarsh')));
        }
      });
    }
  });

  group('a loose move (#407)', () {
    test('with an extra field is applied, and the field ignored', () {
      final changes = apply([
        move('The Rusty Anchor', extra: {'discovery': 'visited'}),
      ], currentId: village);

      expect(changes.placeId, anchor);
      expect(changes.rejected, isEmpty);
      expect(changes.repairs, {MoveRepair.fieldsIgnored});
    });

    test('names its place under another key', () {
      for (final key in ['place', 'location', 'destination', 'to']) {
        final changes = apply([
          {
            'type': 'move',
            'updates': {key: 'Saltmarsh'},
          },
        ]);

        expect(changes.placeId, village, reason: key);
        expect(changes.appliedIds, hasLength(1), reason: key);
        expect(changes.repairs, {MoveRepair.nameKeyFixed}, reason: key);
        expect(moveRepairs, containsAll(changes.repairs));
      }
    });

    test('still needs a known place', () {
      final changes = apply([
        {
          'type': 'move',
          'updates': {'place': 'Nowhere Keep', 'why': 'x'},
        },
      ], currentId: village);

      expect(changes.placeId, village);
      expect(problems(changes), ['no known place has that name']);
      expect(
          changes.repairs, {MoveRepair.nameKeyFixed, MoveRepair.fieldsIgnored});
    });
  });

  test('with two good moves the last wins', () {
    final changes =
        apply([move('Saltmarsh'), move('The Rusty Anchor')], currentId: null);

    expect(changes.placeId, anchor);
    expect(problems(changes), ['a later move replaced it']);
    expect(changes.appliedIds, hasLength(1));
  });

  test('a move to the current, visited, visible place changes nothing', () {
    final changes = apply([move('Saltmarsh')], currentId: village);

    expect(changes.placeId, village);
    expect(changes.appliedIds, hasLength(1));
    expect(changes.rejected, isEmpty);
    expect(changes.place, isNull);
    expect(changes.moved, isFalse);
    expect(changes.summaries, isEmpty);
  });

  test('a current place the map no longer has is dropped', () {
    final changes = apply(const [], currentId: id(99));

    expect(changes.previousId, isNull);
    expect(changes.placeId, isNull);
  });

  test('with no move the place stays and nothing is applied', () {
    final changes = apply([
      {
        'type': 'memory',
        'updates': {'content': 'x'}
      },
    ], currentId: anchor);

    expect(changes.placeId, anchor);
    expect(changes.previousId, anchor);
    expect(changes.moved, isFalse);
    expect(changes.appliedIds, isEmpty);
    expect(changes.rejected, isEmpty);
  });

  test('with no places a move is rejected', () {
    final changes =
        applyMoveProposals(turn([move('Saltmarsh')]), env: TestEnv());

    expect(changes.placeId, isNull);
    expect(problems(changes), ['no known place has that name']);
  });

  group('currentPlaceText', () {
    test('names a place the player may know', () {
      expect(
          currentPlaceText(known(), anchor), 'Current place: The Rusty Anchor');
    });

    test('is empty for a hidden, missing or no place', () {
      expect(currentPlaceText(known(), cellar), '');
      expect(currentPlaceText(known(), id(99)), '');
      expect(currentPlaceText(known(), null), '');
      expect(currentPlaceText(null, anchor), '');
    });

    test('cuts a long name to one line', () {
      final long = 'Tower ${'x' * 150}\nTop';
      final text = currentPlaceText(LocationMap([place(anchor, long)]), anchor);

      expect(text, startsWith('Current place: Tower '));
      expect(text, isNot(contains('\n')));
      expect(text, endsWith('...'));
      expect(text.length, 'Current place: '.length + 100);
    });
  });

  test('the move proposals file imports no Flutter', () {
    final source =
        File('lib/engine/src/move_proposals.dart').readAsStringSync();
    expect(source, isNot(contains('package:flutter')));
    expect(source, isNot(contains('dart:ui')));
    expect(source, isNot(contains('dart:io')));
  });
}
