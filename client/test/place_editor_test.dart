// Hand edits to a campaign's places are saved in one transaction, keep
// turns, outlines and snapshots in step, and survive every restore (#351).
// Every test runs against the device database and the test double.
import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/journal/journal_service.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/places/place_editor.dart';
import 'package:azerpg_client/services/places/places_service.dart';
import 'package:azerpg_client/services/turns/current_place.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_storage.dart';
import 'support/campaign_rows.dart';
import 'support/memory_database.dart';

const campaignId = '1765274400000001';

String placeId(int n) =>
    '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

/// A place a turn proposed.
Location playPlace(
  int n,
  String name, {
  List<Map<String, dynamic>> links = const [],
  String? turnId,
}) => Location.validate({
  'id': placeId(n),
  'name': name,
  'links': links,
  'visibility': Visibility.player,
  'source': LocationSource.play,
  'source_turn_id': turnId,
  'position': {'x': n * 4.0, 'y': 0.0},
  'created_at': '2026-12-01T00:00:0${n}Z',
  'updated_at': '2026-12-01T00:00:0${n}Z',
});

OutlineDraft outline(
  int version, {
  String status = OutlineReviewStatus.accepted,
  String? sceneAt,
}) {
  final draft = const DeterministicOutlineProvider().build(
    OutlineRequest.validate({
      'mode': 'guided',
      'brief': 'Reach the harbour.',
      'campaign_id': campaignId,
      'act_count': 1,
    }),
  );
  return OutlineDraft.validate({
    ...draft.json,
    'version': version,
    'previous_version': version == 1 ? null : version - 1,
    'review_status': status,
    'scenes': [
      for (final scene in draft.json['scenes'] as List)
        {...scene as Map, 'location_id': sceneAt},
    ],
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  useIsolatedAppStorage(perTest: true, prefix: 'azerpg-edits');

  final databases = <String, Future<LocalDatabaseApi> Function()>{
    'device database': LocalDatabase.open,
    'test double': () async => MemoryDatabase(),
  };

  for (final MapEntry(key: name, value: open) in databases.entries) {
    group(name, () {
      late LocalDatabaseApi database;
      late EngineStateStore state;
      late LocalTurnStore turns;
      late PlacesService places;
      late PlaceEditor editor;

      setUp(() async {
        database = await open();
        state = EngineStateStore(database);
        turns = LocalTurnStore(database, recapLabel: 'Recap');
        places = PlacesService(database);
        editor = places.editor;
        await saveCampaignRows(database, campaignId);
      });
      tearDown(() => database.close());

      /// Plays turn [number], which proposes [proposed] and ends at [at].
      Future<void> play(
        int number, {
        List<Location> proposed = const [],
        Location? at,
      }) async {
        await turns.saveTurn(
          campaignId: campaignId,
          existing: await turns.listTurns(campaignId),
          id: 't$number',
          playerInput: 'Action $number',
          narration: 'Result $number.',
          engineRows: [
            for (final place in proposed)
              EngineStateStore.locationRow(campaignId, place),
          ],
          engineTurn: {if (at != null) placeKey: at.id},
        );
      }

      Future<List<Location>> stored() => state.locations(campaignId);

      Future<Location?> storedPlace(int n) async {
        for (final place in await stored()) {
          if (place.id == placeId(n)) return place;
        }
        return null;
      }

      Future<List<String?>> turnPlaces() async => [
        for (final turn in await turns.listTurns(campaignId))
          turn[placeKey] as String?,
      ];

      Future<void> restoreTo(int sequence) =>
          database.restoreCampaignTo(campaignId, sequence);

      /// Two turns: the first finds the Harbour, the second a duplicate of
      /// it, "The Harbor", where the story is now.
      Future<void> playDuplicate() async {
        await play(
          1,
          proposed: [playPlace(1, 'Harbour', turnId: 't1')],
          at: playPlace(1, 'Harbour'),
        );
        await play(
          2,
          proposed: [playPlace(2, 'The Harbor', turnId: 't2')],
          at: playPlace(2, 'The Harbor'),
        );
      }

      group('saves what the engine says', () {
        test('add returns the new place, laid out', () async {
          final first = await editor.add(
            campaignId,
            const PlaceFields(name: 'Village'),
          );
          final second = await editor.add(
            campaignId,
            const PlaceFields(name: 'Mill'),
            route: PlaceRouteFields(
              toId: first,
              direction: CompassDirection.south,
            ),
          );

          final saved = await stored();
          expect([for (final place in saved) place.name], ['Village', 'Mill']);
          expect(saved.last.id, second);
          expect(saved.every((place) => place.position != null), isTrue);
          expect(
            saved.every((place) => place.source == LocationSource.player),
            isTrue,
          );
        });

        test('edit, connect and disconnect', () async {
          await play(
            1,
            proposed: [playPlace(1, 'Harbour'), playPlace(2, 'Market')],
          );
          await editor.edit(
            campaignId,
            placeId(1),
            const PlaceFields(
              name: 'Harbour',
              description: 'Busy.',
              kind: 'settlement',
            ),
          );
          expect((await storedPlace(1))!.description, 'Busy.');

          await editor.connect(
            campaignId,
            placeId(1),
            placeId(2),
            direction: CompassDirection.east,
          );
          expect((await storedPlace(1))!.links.single.to, placeId(2));

          await editor.disconnect(campaignId, placeId(2), placeId(1));
          expect((await storedPlace(1))!.links, isEmpty);
        });

        test('errors are reported by code', () async {
          await expectLater(
            editor.remove('no-such-campaign', placeId(1)),
            throwsA(
              isA<PlaceEditException>().having(
                (error) => error.code,
                'code',
                PlaceEditException.campaignNotFound,
              ),
            ),
          );
          await expectLater(
            editor.remove(campaignId, placeId(1)),
            throwsA(
              isA<PlaceEditException>().having(
                (error) => error.code,
                'code',
                PlaceEditException.placeNotFound,
              ),
            ),
          );
          await editor.add(campaignId, const PlaceFields(name: 'Harbour'));
          await expectLater(
            editor.add(campaignId, const PlaceFields(name: 'the harbour')),
            throwsA(
              isA<PlaceEditException>()
                  .having(
                    (error) => error.code,
                    'code',
                    PlaceEditException.notValid,
                  )
                  .having(
                    (error) => error.message,
                    'message',
                    'Two places share a name.',
                  ),
            ),
          );
        });
      });

      test(
        'a merge moves turns, the journal and visits to the kept place',
        () async {
          await playDuplicate();
          await play(3, at: playPlace(2, 'The Harbor'));

          await editor.merge(
            campaignId,
            keepId: placeId(1),
            mergeId: placeId(2),
          );

          expect(await storedPlace(2), isNull);
          expect((await storedPlace(1))!.aliases, ['The Harbor']);
          expect(await turnPlaces(), [placeId(1), placeId(1), placeId(1)]);
          final journal = await JournalService(database).load(campaignId);
          expect(
            [for (final item in journal) item.placeId],
            [placeId(1), placeId(1), placeId(1)],
          );
          expect(
            [for (final item in journal) item.placeName],
            ['Harbour', 'Harbour', 'Harbour'],
          );
          final details = await places.details(campaignId, placeId(1));
          expect(details!.current, isTrue);
          expect(details.firstVisit, 1);
          expect(details.lastVisit, 3);
          // The rest of a turn is kept.
          final latest = (await turns.listTurns(campaignId)).last;
          expect(latest['narration'], 'Result 3.');
          expect(latest['recap'], isA<String>());
        },
      );

      test(
        'a merge moves scenes in the latest outline and the one in play',
        () async {
          await playDuplicate();
          await state.saveOutline(outline(1, sceneAt: placeId(2)));
          await state.saveOutline(outline(2, sceneAt: placeId(2)));
          await state.saveOutline(
            outline(3, status: OutlineReviewStatus.draft, sceneAt: placeId(2)),
          );

          await editor.merge(
            campaignId,
            keepId: placeId(1),
            mergeId: placeId(2),
          );

          final versions = await state.outlines(campaignId);
          expect(
            [for (final version in versions) version.scenes.first.locationId],
            [placeId(2), placeId(1), placeId(1)],
          );
          expect([for (final version in versions) version.version], [1, 2, 3]);
        },
      );

      test(
        'a remove clears its scenes in the latest outline and the one in play',
        () async {
          await playDuplicate();
          await state.saveOutline(outline(1, sceneAt: placeId(2)));
          await state.saveOutline(outline(2, sceneAt: placeId(2)));
          await state.saveOutline(
            outline(3, status: OutlineReviewStatus.draft, sceneAt: placeId(2)),
          );

          await editor.remove(campaignId, placeId(2));

          final versions = await state.outlines(campaignId);
          expect(
            [for (final version in versions) version.scenes.first.locationId],
            [placeId(2), null, null],
          );
          expect([for (final version in versions) version.version], [1, 2, 3]);
        },
      );

      group('removeAll (#811)', () {
        test('removes them together and clears the turns', () async {
          await playDuplicate();

          await editor.removeAll(campaignId, [placeId(1), placeId(2)]);

          expect(await stored(), isEmpty);
          expect(await turnPlaces(), [null, null]);
        });

        test('takes their routes, and frees places inside', () async {
          final a = await editor.add(
            campaignId,
            const PlaceFields(name: 'Alder'),
          );
          final b = await editor.add(
            campaignId,
            const PlaceFields(name: 'Birch'),
          );
          final c = await editor.add(
            campaignId,
            const PlaceFields(name: 'Cedar'),
          );
          final d = await editor.add(
            campaignId,
            PlaceFields(name: 'Dell', parentId: a),
          );
          await editor.connect(campaignId, a, b, direction: 'north');
          await editor.connect(campaignId, b, c, direction: 'east');

          await editor.removeAll(campaignId, [a, c]);

          final left = await stored();
          expect({for (final place in left) place.id}, {b, d});
          for (final place in left) {
            expect(place.links, isEmpty, reason: place.name);
          }
          expect(left.firstWhere((place) => place.id == d).parentId, isNull);
        });

        test('a place that is not there removes none', () async {
          await playDuplicate();

          await expectLater(
            editor.removeAll(campaignId, [placeId(1), placeId(99)]),
            throwsA(
              isA<PlaceEditException>().having(
                (e) => e.code,
                'code',
                PlaceEditException.placeNotFound,
              ),
            ),
          );

          expect((await stored()).length, 2);
          expect(await turnPlaces(), [placeId(1), placeId(2)]);
        });

        test('nothing, or the same place twice, is handled', () async {
          await playDuplicate();
          await expectLater(
            editor.removeAll(campaignId, const []),
            throwsA(isA<PlaceEditException>()),
          );
          await editor.removeAll(campaignId, [placeId(1), placeId(1)]);
          expect((await stored()).map((place) => place.id), [placeId(2)]);
        });
      });

      test('a remove clears the place of its turns', () async {
        await playDuplicate();

        await editor.remove(campaignId, placeId(2));

        expect(await turnPlaces(), [placeId(1), null]);
        expect(latestPlaceId(await turns.listTurns(campaignId)), isNull);
        expect(
          (await turns.listTurns(campaignId)).last['narration'],
          'Result 2.',
        );
        final view = await places.load(campaignId);
        expect(view.places.any((item) => item.current), isFalse);
      });

      if (name == 'test double') {
        test('a failed save changes nothing', () async {
          await playDuplicate();
          final before = [for (final place in await stored()) place.json];
          final snapshots = await database.listCampaignItems(
            'snapshots',
            campaignId,
          );
          (database as MemoryDatabase).failNextChanges = true;

          await expectLater(
            editor.merge(campaignId, keepId: placeId(1), mergeId: placeId(2)),
            throwsStateError,
          );

          expect([for (final place in await stored()) place.json], before);
          expect(await turnPlaces(), [placeId(1), placeId(2)]);
          expect(
            await database.listCampaignItems('snapshots', campaignId),
            snapshots,
          );
        });
      }

      group('a hand edit survives every restore', () {
        for (final sequence in [2, 1]) {
          test('merge, restored to turn $sequence', () async {
            await playDuplicate();
            await editor.merge(
              campaignId,
              keepId: placeId(1),
              mergeId: placeId(2),
            );

            await restoreTo(sequence);

            final all = await stored();
            expect([for (final place in all) place.name], ['Harbour']);
            expect(all.single.aliases, ['The Harbor']);
            LocationMap(all);
            expect(await turnPlaces(), [
              placeId(1),
              if (sequence == 2) placeId(1),
            ]);
          });

          test('rename, restored to turn $sequence', () async {
            await playDuplicate();
            await editor.edit(
              campaignId,
              placeId(1),
              const PlaceFields(name: 'Port'),
            );

            await restoreTo(sequence);

            final port = await storedPlace(1);
            expect(port!.name, 'Port');
            expect(port.aliases, ['Harbour']);
            LocationMap(await stored());
          });

          test('remove, restored to turn $sequence', () async {
            await playDuplicate();
            await editor.remove(campaignId, placeId(2));

            await restoreTo(sequence);

            expect(
              [for (final place in await stored()) place.name],
              ['Harbour'],
            );
          });

          test('a route, restored to turn $sequence', () async {
            await playDuplicate();
            await editor.connect(
              campaignId,
              placeId(2),
              placeId(1),
              direction: CompassDirection.west,
            );

            await restoreTo(sequence);

            final map = LocationMap(await stored());
            expect(map.locations, hasLength(2));
            expect(
              map.routeBetween(placeId(1), placeId(2))?.direction,
              CompassDirection.east,
            );
          });
        }

        test(
          'a remove reaches a snapshot that keeps only its changes (#564)',
          () async {
            // The second turn renames the Cove, so the first turn's snapshot,
            // kept as changes, puts the Cove back as it was.
            await play(1, proposed: [playPlace(2, 'Cove', turnId: 't1')]);
            await play(
              2,
              proposed: [playPlace(2, 'Hidden Cove', turnId: 't1')],
            );
            final first = (await database.listCampaignItems(
              'snapshots',
              campaignId,
            )).singleWhere((snapshot) => snapshot['sequence'] == 1);
            expect(first['changes'], isNotNull);

            await editor.remove(campaignId, placeId(2));
            await restoreTo(1);

            expect(await stored(), isEmpty);
          },
        );

        test('a removed name given to a new place does not clash', () async {
          await playDuplicate();
          await editor.remove(campaignId, placeId(1));
          await editor.add(campaignId, const PlaceFields(name: 'Harbour'));

          await restoreTo(1);

          final all = await stored();
          expect([for (final place in all) place.name], ['Harbour']);
          expect(all.single.source, LocationSource.player);
          LocationMap(all);
        });
      });

      test('an offline campaign builds its map by hand', () async {
        final village = await editor.add(
          campaignId,
          const PlaceFields(name: 'Village'),
        );
        await editor.add(
          campaignId,
          const PlaceFields(name: 'Mill'),
          route: PlaceRouteFields(
            toId: village,
            direction: CompassDirection.south,
          ),
        );
        final inn = await editor.add(
          campaignId,
          PlaceFields(name: 'Inn', kind: 'building', parentId: village),
        );
        final bridge = await editor.add(
          campaignId,
          const PlaceFields(name: 'Bridge'),
        );
        await editor.connect(
          campaignId,
          village,
          bridge,
          direction: CompassDirection.east,
        );

        final all = await stored();
        expect(all.every((place) => place.position != null), isTrue);
        final map = await places.map(campaignId);
        expect(map.places, hasLength(4));
        expect(map.routes, hasLength(2));
        final byName = {for (final item in map.places) item.place.name: item};
        expect(byName['Mill']!.y, lessThan(byName['Village']!.y));
        expect(byName['Mill']!.x, byName['Village']!.x);
        expect(byName['Bridge']!.x, greaterThan(byName['Village']!.x));
        expect(byName['Bridge']!.y, byName['Village']!.y);
        expect(byName['Inn']!.place.id, inn);

        // No turn, so no snapshot: a restore changes nothing.
        await restoreTo(0);
        expect(
          [for (final place in await stored()) place.json],
          [for (final place in all) place.json],
        );
      });
    });
  }
}
