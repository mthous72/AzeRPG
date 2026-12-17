// A place the player moved is pinned (#353): the layout leaves it where it
// was put, across new places, turns, restarts and export, until it is
// returned to the automatic layout.
import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/places/places_service.dart';
import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/campaign_rows.dart';
import 'support/memory_database.dart';

const campaignId = 'c';

String id(int n) => '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

Location place(
  int n, {
  List<Map<String, dynamic>> links = const [],
  (double, double)? at,
  String source = LocationSource.play,
}) => Location.validate({
  'id': id(n),
  'name': 'Place $n',
  'links': links,
  'visibility': Visibility.player,
  'position': at == null ? null : {'x': at.$1, 'y': at.$2},
  'source': source,
});

Map<String, dynamic> link(int to, String direction) => {
  'to': id(to),
  'direction': direction,
  'distance': 'near',
};

(double, double) where(LocationEdit edit, int n) {
  final position = edit.places.firstWhere((p) => p.id == id(n)).position!;
  return (position.x, position.y);
}

void main() {
  group('the engine', () {
    final village = place(1, at: (0, 0));
    final mill = place(2, at: (4, 0));

    test('a move puts the place there and pins it', () {
      final edit = moveLocation([village, mill], id(2), 9, 3);

      expect(where(edit, 2), (9, 3));
      final moved = edit.places.firstWhere((p) => p.id == id(2));
      expect(moved.pinned, isTrue);
      expect(
        moved.source,
        LocationSource.player,
        reason: 'a restore must not put it back',
      );
      expect([for (final p in edit.saved) p.id], [id(2)]);
      expect(edit.struckIds, {id(2)});
    });

    test('a place dropped on another goes to the nearest free spot', () {
      final edit = moveLocation([village, mill], id(2), 0.2, 0.1);

      final (x, y) = where(edit, 2);
      expect(x * x + y * y, greaterThanOrEqualTo(mapMinimumGap * 0.999));
    });

    test('a nudge moves from where the map has the place', () {
      final edit = moveLocation([village, mill], id(2), 0, 2, relative: true);

      expect(where(edit, 2), (4, 2));
    });

    test('a move first saves the layout of places that had no position', () {
      final loose = place(3, links: [link(1, CompassDirection.north)]);
      final edit = moveLocation([village, mill, loose], id(2), 9, 3);

      expect(edit.saved.map((p) => p.id).toSet(), {id(2), id(3)});
      expect(edit.places.every((p) => p.position != null), isTrue);
    });

    test('a move to somewhere that is not a place is refused', () {
      expect(
        () => moveLocation([village], id(1), double.nan, 0),
        throwsA(isA<InvalidInputError>()),
      );
      expect(
        () => moveLocation([village], id(9), 1, 1),
        throwsA(isA<LocationNotFoundError>()),
      );
    });

    test('a new place is arranged around a pinned one, which stays', () {
      final pinned = moveLocation([village, mill], id(2), 9, 3).places;
      final added = addLocation(
        pinned,
        const PlaceFields(name: 'Bridge'),
        route: PlaceRouteFields(
          toId: id(2),
          direction: CompassDirection.north,
          distance: 'near',
        ),
      );

      expect(where(added, 2), (9, 3));
      final bridge = added.places.firstWhere((p) => p.name == 'Bridge');
      expect(bridge.position!.x, closeTo(9, 0.01));
      expect(
        bridge.position!.y,
        greaterThan(3),
        reason: 'south of the pinned place, since it is north of the bridge',
      );
    });

    test('joining a pinned place to another leaves it where it is', () {
      final pinned = moveLocation([village, mill], id(2), 9, 3).places;
      final joined = connectLocations(
        pinned,
        id(2),
        id(1),
        direction: CompassDirection.east,
        distance: 'near',
      );

      expect(where(joined, 2), (9, 3));
    });

    test('unpinning gives the place back to the layout', () {
      final pinned = moveLocation([village, mill], id(2), 9, 3).places;
      final edit = unpinLocation(pinned, id(2));

      final freed = edit.places.firstWhere((p) => p.id == id(2));
      expect(freed.pinned, isFalse);
      expect(freed.position, isNotNull, reason: 'laid out again at once');
      expect(
        unpinLocation(edit.places, id(2)).saved,
        isEmpty,
        reason: 'nothing to undo for a place that is not pinned',
      );
    });
  });

  group('saved', () {
    late MemoryDatabase database;
    late PlacesService places;
    late EngineStateStore state;

    setUp(() async {
      database = MemoryDatabase();
      state = EngineStateStore(database);
      places = PlacesService(database);
      await saveCampaignRows(database, campaignId);
      await database.applyChanges(
        LocalChanges(
          rows: [
            EngineStateStore.locationRow(campaignId, place(1, at: (0, 0))),
            EngineStateStore.locationRow(campaignId, place(2, at: (4, 0))),
          ],
        ),
      );
    });

    Future<Location> stored(int n) async =>
        (await state.locations(campaignId)).firstWhere((p) => p.id == id(n));

    test(
      'a dragged place stays where it was put when others are added',
      () async {
        await places.editor.move(campaignId, id(2), 9, 3);
        await places.editor.add(
          campaignId,
          const PlaceFields(name: 'Bridge'),
          route: PlaceRouteFields(
            toId: id(2),
            direction: CompassDirection.north,
            distance: 'near',
          ),
        );

        final mill = await stored(2);
        expect((mill.position!.x, mill.position!.y), (9, 3));
        expect(mill.pinned, isTrue);
        final map = await places.map(campaignId);
        final shown = map.places.firstWhere((p) => p.place.id == id(2));
        expect((shown.x, shown.y), (9, 3));
      },
    );

    test('a nudge and a return to the automatic layout are saved', () async {
      await places.editor.nudge(campaignId, id(2), 0, 2);
      expect((await stored(2)).pinned, isTrue);
      expect((await stored(2)).position!.y, 2);

      await places.editor.unpin(campaignId, id(2));
      expect((await stored(2)).pinned, isFalse);
    });

    test('a pinned place travels with the exported campaign', () async {
      await places.editor.move(campaignId, id(2), 9, 3);

      final bytes = await CampaignPorter(database).export([campaignId]);
      final other = MemoryDatabase();
      final porter = CampaignPorter(other);
      await porter.apply(await porter.plan(CampaignBundle.decode(bytes)));

      final imported = (await other.list('campaigns')).single['id'] as String;
      final mill = (await EngineStateStore(other).locations(imported))
          .firstWhere((p) => p.name == 'Place 2');
      expect((mill.position!.x, mill.position!.y), (9, 3));
      expect(mill.pinned, isTrue);
    });
  });
}
