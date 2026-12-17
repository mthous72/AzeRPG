// Correcting the map by hand from the Places pages (#351): add, edit,
// routes, merge and remove, with Cancel and refusals.
import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/place_details_page.dart';
import 'package:azerpg_client/screens/places_page.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/places/places_service.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/campaign_rows.dart';
import 'support/memory_database.dart';

const campaignId = 'c';

String placeId(int n) =>
    '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

void main() {
  late MemoryDatabase database;
  late EngineStateStore state;
  late PlacesService places;
  var saved = 0;

  setUp(() async {
    database = MemoryDatabase();
    state = EngineStateStore(database);
    places = PlacesService(database);
    saved = 0;
    await saveCampaignRows(database, campaignId);
  });

  Future<Location> savePlace(
    String name, {
    bool visible = true,
    List<Map<String, dynamic>> links = const [],
  }) async {
    saved++;
    final place = Location.validate({
      'id': placeId(saved),
      'name': name,
      'source': LocationSource.play,
      'visibility': visible ? 'player' : 'director',
      'links': links,
      'position': {'x': saved * 8.0, 'y': 0.0},
      'created_at': '2026-01-01T00:00:${saved.toString().padLeft(2, '0')}Z',
    });
    await state.saveLocation(campaignId, place);
    return place;
  }

  Future<List<Location>> stored() => state.locations(campaignId);

  Future<void> pump(WidgetTester tester, Widget home) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: storybookTheme(), home: home));
    await tester.pumpAndSettle();
  }

  Future<void> openDetails(WidgetTester tester, Location place) => pump(
    tester,
    PlaceDetailsPage(campaignId: campaignId, placeId: place.id, places: places),
  );

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// Picks [label] in the dropdown [key].
  Future<void> choose(WidgetTester tester, String key, String label) async {
    await tap(tester, find.byKey(Key(key)));
    await tap(tester, find.text(label).last);
  }

  Future<void> more(WidgetTester tester, String action) async {
    await tap(tester, find.byKey(const Key('place-more')));
    await tap(tester, find.text(action));
  }

  testWidgets('adds a place from the Places page and opens it', (tester) async {
    await pump(tester, PlacesPage(campaignId: campaignId, places: places));
    expect(
      find.text(
        'No places yet. Places are added as you play, or add one '
        'with Add place.',
      ),
      findsOneWidget,
    );

    await tap(tester, find.byKey(const Key('places-add')));
    await tester.enterText(find.byKey(const Key('place-name')), 'Village');
    await choose(tester, 'place-kind', 'Settlement');
    await tap(tester, find.byKey(const Key('place-save')));

    final village = (await stored()).single;
    expect(village.name, 'Village');
    expect(village.kind, LocationKind.settlement);
    expect(village.source, LocationSource.player);
    expect(find.byType(PlaceDetailsPage), findsOneWidget);
    expect(find.text('Village'), findsWidgets);

    // Back on the list, the new place is there.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(Key('place-${village.id}')), findsOneWidget);
  });

  testWidgets('edits a place\'s name and kind', (tester) async {
    final mill = await savePlace('Mill');
    await openDetails(tester, mill);

    await tap(tester, find.byKey(const Key('place-edit')));
    await tester.enterText(find.byKey(const Key('place-name')), 'Watermill');
    await choose(tester, 'place-kind', 'Building');
    await choose(tester, 'place-building-type', 'House');
    await tap(tester, find.byKey(const Key('place-save')));

    final edited = (await stored()).single;
    expect(edited.name, 'Watermill');
    expect(edited.aliases, ['Mill']);
    expect(edited.buildingType, BuildingType.house);
    expect(find.text('Place saved.'), findsOneWidget);
    expect(find.text('Watermill'), findsWidgets);
    expect(
      tester.widget<Text>(find.byKey(const Key('place-status'))).data,
      startsWith('House'),
    );
  });

  testWidgets('adds a route, then removes it', (tester) async {
    final village = await savePlace('Village');
    final mill = await savePlace('Mill');
    await openDetails(tester, village);

    await more(tester, 'Add route');
    await choose(tester, 'route-to', 'Mill');
    await choose(tester, 'route-direction', 'North');
    await tap(tester, find.byKey(const Key('route-save')));

    expect(find.byKey(Key('place-route-${mill.id}')), findsOneWidget);
    expect(find.text('North'), findsOneWidget);

    await tap(tester, find.byKey(Key('place-route-menu-${mill.id}')));
    await tap(tester, find.text('Remove route'));
    expect(find.byKey(const Key('place-no-routes')), findsOneWidget);
    expect(
      [for (final place in await stored()) place.links],
      [isEmpty, isEmpty],
    );
  });

  testWidgets('merges a place picked from the list', (tester) async {
    final harbour = await savePlace('Harbour');
    final harbor = await savePlace('Harbor');
    await openDetails(tester, harbour);

    await more(tester, 'Merge another place into this one');
    await tap(tester, find.byKey(Key('merge-choice-${harbor.id}')));
    expect(find.text('Merge Harbor into Harbour?'), findsOneWidget);
    await tap(tester, find.byKey(const Key('merge-confirm')));

    final all = await stored();
    expect([for (final place in all) place.name], ['Harbour']);
    expect(all.single.aliases, ['Harbor']);
    expect(find.text('Harbor merged into Harbour.'), findsOneWidget);
  });

  testWidgets('removes a place and returns to the list', (tester) async {
    final mill = await savePlace('Mill');
    final village = await savePlace('Village');
    await pump(tester, PlacesPage(campaignId: campaignId, places: places));
    await tap(tester, find.byKey(Key('place-${mill.id}')));

    await more(tester, 'Remove place');
    expect(find.text('Remove Mill?'), findsOneWidget);
    await tap(tester, find.byKey(const Key('remove-confirm')));

    expect(find.byType(PlaceDetailsPage), findsNothing);
    expect(find.byKey(Key('place-${mill.id}')), findsNothing);
    expect(find.byKey(Key('place-${village.id}')), findsOneWidget);
    expect([for (final place in await stored()) place.name], ['Village']);
  });

  testWidgets('Cancel changes nothing', (tester) async {
    final mill = await savePlace('Mill');
    await openDetails(tester, mill);

    await tap(tester, find.byKey(const Key('place-edit')));
    await tester.enterText(find.byKey(const Key('place-name')), 'Other');
    await tap(tester, find.text('Cancel'));
    await more(tester, 'Remove place');
    await tap(tester, find.text('Keep'));

    expect((await stored()).single.json, mill.json);
  });

  testWidgets('a refused edit shows its message', (tester) async {
    await savePlace('Town');
    final mill = await savePlace('Mill');
    await openDetails(tester, mill);

    await tap(tester, find.byKey(const Key('place-edit')));
    await tester.enterText(find.byKey(const Key('place-name')), 'town');
    await tap(tester, find.byKey(const Key('place-save')));

    expect(find.text('Two places share a name.'), findsOneWidget);
    expect((await stored()).last.name, 'Mill');
  });

  testWidgets('a blank name is refused in the dialog', (tester) async {
    final mill = await savePlace('Mill');
    await openDetails(tester, mill);

    await tap(tester, find.byKey(const Key('place-edit')));
    await tester.enterText(find.byKey(const Key('place-name')), '  ');
    await tap(tester, find.byKey(const Key('place-save')));

    expect(find.text('Give the place a name.'), findsOneWidget);
  });

  testWidgets('hidden places are offered only in director mode', (
    tester,
  ) async {
    final town = await savePlace('Town');
    final vault = await savePlace('Vault', visible: false);
    await openDetails(tester, town);

    await more(tester, 'Merge another place into this one');
    expect(find.byKey(Key('merge-choice-${vault.id}')), findsNothing);
    expect(find.text('There is no other place to merge.'), findsOneWidget);
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();

    await places.directorMode.set(campaignId, on: true);
    await tap(tester, find.byTooltip('Reload place'));
    await more(tester, 'Merge another place into this one');
    expect(find.byKey(Key('merge-choice-${vault.id}')), findsOneWidget);
  });
}
