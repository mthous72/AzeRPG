// The map page (#350): places at their positions with their markers and
// routes, the current, heard-of and hidden states, opening a place, the
// spoken labels and touch sizes, zoom and reset, the Map | Places switch,
// and a 100-place map that pans without rebuilding its markers.
import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/map_page.dart';
import 'package:azerpg_client/screens/place_details_page.dart';
import 'package:azerpg_client/screens/places_page.dart';
import 'package:azerpg_client/screens/widgets/map_view.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/places/places_service.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter/gestures.dart' show kLongPressTimeout;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/campaign_rows.dart';
import 'support/memory_database.dart';

const campaignId = 'c';

String placeId(int n) =>
    '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

const phone = Size(412, 915);
const spread = Size(1280, 720);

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
    String discovery = LocationDiscovery.visited,
    String kind = LocationKind.other,
    String? buildingType,
    List<Map<String, dynamic>> links = const [],
    (double, double)? at,
  }) async {
    saved++;
    final place = Location.validate({
      'id': placeId(saved),
      'name': name,
      'kind': kind,
      'building_type': buildingType,
      'source': LocationSource.card,
      'visibility': visible ? 'player' : 'director',
      'discovery': discovery,
      'links': links,
      if (at != null) 'position': {'x': at.$1, 'y': at.$2},
      'created_at': '2026-01-01T00:00:${saved.toString().padLeft(2, '0')}Z',
    });
    await state.saveLocation(campaignId, place);
    return place;
  }

  Future<void> turn(int sequence, {Location? place}) =>
      database.put('turns', 't$sequence', {
        'id': 't$sequence',
        'campaign_id': campaignId,
        'sequence': sequence,
        'player_input': 'act $sequence',
        'narration': 'Result $sequence.',
        if (place != null) 'location_id': place.id,
      });

  /// Pumps [home] in [theme] (the storybook theme by default) at [size].
  Future<void> pump(
    WidgetTester tester,
    Widget home, {
    Size size = spread,
    ThemeData? theme,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(theme: theme ?? storybookTheme(), home: home),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openMap(
    WidgetTester tester, {
    Size size = spread,
    ThemeData? theme,
  }) => pump(
    tester,
    MapPage(campaignId: campaignId, places: places),
    size: size,
    theme: theme,
  );

  Finder marker(Location place) => find.byKey(Key('map-place-${place.id}'));
  Finder glyphOf(Location place) =>
      find.descendant(of: marker(place), matching: find.byType(Image));
  MapViewState mapState(WidgetTester tester) =>
      tester.state<MapViewState>(find.byType(MapView));
  double scaleOf(WidgetTester tester) =>
      mapState(tester).controller.value.getMaxScaleOnAxis();
  MapRoutesPainter routes(WidgetTester tester) =>
      tester
              .widget<CustomPaint>(
                find.byWidgetPredicate(
                  (widget) =>
                      widget is CustomPaint &&
                      widget.painter is MapRoutesPainter,
                ),
              )
              .painter!
          as MapRoutesPainter;

  /// Three places a near link apart, the first linked to the second.
  Future<List<Location>> threePlaces() async {
    final mill = await savePlace('Mill', at: (4, 0));
    final harbour = await savePlace(
      'Harbour',
      kind: LocationKind.settlement,
      at: (0, 0),
      links: [
        {'to': mill.id, 'direction': 'east', 'distance': 'near'},
      ],
    );
    final inn = await savePlace(
      'Inn',
      kind: LocationKind.building,
      buildingType: BuildingType.inn,
      at: (0, 4),
    );
    return [mill, harbour, inn];
  }

  testWidgets('an empty campaign says how places are added', (tester) async {
    await openMap(tester);

    expect(find.byKey(const Key('map-empty')), findsOneWidget);
    expect(find.byType(MapMarker), findsNothing);
    expect(
      tester
          .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.zoom_in))
          .onPressed,
      isNull,
    );
  });

  testWidgets('draws each place with its name, and the routes', (tester) async {
    await threePlaces();
    await openMap(tester);

    expect(find.byType(MapMarker), findsNWidgets(3));
    for (final name in ['Mill', 'Harbour', 'Inn']) {
      expect(
        find.descendant(of: find.byType(MapMarker), matching: find.text(name)),
        findsOneWidget,
        reason: name,
      );
    }
    expect(routes(tester).lines, hasLength(1));
    expect(find.byKey(const Key('map-ungrouped')), findsNothing);
    expect(find.byKey(const Key('map-unplaced')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('marks the current place and fades a heard-of one', (
    tester,
  ) async {
    final harbour = await savePlace('Harbour', at: (0, 0));
    final coast = await savePlace(
      'Coast',
      discovery: LocationDiscovery.heardOf,
      at: (4, 0),
    );
    await turn(1, place: harbour);
    await openMap(tester);

    expect(
      find.descendant(of: marker(harbour), matching: find.text('You are here')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: marker(coast), matching: find.text('Heard of')),
      findsOneWidget,
    );
    final faded = tester.widget<Opacity>(
      find.ancestor(of: glyphOf(coast), matching: find.byType(Opacity)),
    );
    expect(faded.opacity, 0.45);
    expect(
      find.ancestor(of: glyphOf(harbour), matching: find.byType(Opacity)),
      findsNothing,
    );
  });

  testWidgets('a hidden place is drawn only in director mode', (tester) async {
    await savePlace('Harbour', at: (0, 0));
    final vault = await savePlace('Vault', visible: false, at: (4, 0));
    await openMap(tester);
    expect(marker(vault), findsNothing);
    expect(find.byType(MapMarker), findsOneWidget);

    await places.directorMode.set(campaignId, on: true);
    // A fresh page, which reads director mode as it opens.
    await tester.pumpWidget(const SizedBox());
    await openMap(tester);
    expect(marker(vault), findsOneWidget);
    expect(
      find.descendant(of: marker(vault), matching: find.text('Hidden')),
      findsOneWidget,
    );
    expect(find.textContaining('Hidden places are shown.'), findsOneWidget);
  });

  testWidgets('tapping a place opens it; back shows the map, reloaded', (
    tester,
  ) async {
    final [mill, ..._] = await threePlaces();
    await openMap(tester);

    await tester.tap(marker(mill));
    await tester.pumpAndSettle();
    expect(find.byType(PlaceDetailsPage), findsOneWidget);

    final farm = await savePlace('Farm', at: (4, 4));
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(MapPage), findsOneWidget);
    expect(marker(farm), findsOneWidget);
    expect(find.byType(MapMarker), findsNWidgets(4));
  });

  testWidgets('each place reads its name, kind and state', (tester) async {
    final semantics = tester.ensureSemantics();
    final harbour = await savePlace(
      'Harbour',
      kind: LocationKind.settlement,
      at: (0, 0),
    );
    final coast = await savePlace(
      'Coast',
      kind: LocationKind.region,
      discovery: LocationDiscovery.heardOf,
      at: (4, 0),
    );
    await turn(1, place: harbour);
    await openMap(tester);

    expect(
      tester.getSemantics(marker(harbour)),
      isSemantics(isButton: true, label: 'Harbour, Settlement, you are here'),
    );
    expect(
      tester.getSemantics(marker(coast)),
      isSemantics(isButton: true, label: 'Coast, Region, heard of'),
    );
    semantics.dispose();
  });

  testWidgets(
    'every place is a labelled target of 48 or more, zoomed out too',
    (tester) async {
      final semantics = tester.ensureSemantics();
      await threePlaces();
      await openMap(tester, size: phone);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

      for (var press = 0; press < 2; press++) {
        await tester.tap(find.byTooltip('Zoom out'));
        await tester.pumpAndSettle();
      }
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      semantics.dispose();
    },
  );

  testWidgets('zoom in, zoom out and reset', (tester) async {
    await threePlaces();
    await openMap(tester);
    final opening = mapState(tester).controller.value.clone();
    final scale = scaleOf(tester);

    await tester.tap(find.byTooltip('Zoom in'));
    await tester.pumpAndSettle();
    expect(scaleOf(tester), closeTo(scale * mapZoomStep, 1e-9));

    await tester.tap(find.byTooltip('Zoom in'));
    await tester.tap(find.byTooltip('Zoom out'));
    await tester.pumpAndSettle();
    expect(scaleOf(tester), closeTo(scale * mapZoomStep, 1e-9));

    await tester.tap(find.byTooltip('Reset view'));
    await tester.pumpAndSettle();
    expect(mapState(tester).controller.value, opening);
  });

  testWidgets('opens centred on the current place', (tester) async {
    await savePlace('Harbour', at: (0, 0));
    await savePlace('Mill', at: (1, 1));
    final camp = await savePlace('Camp', at: (30, 20));
    await turn(1, place: camp);
    await openMap(tester, size: phone);

    final canvas = tester.getRect(find.byType(MapView)).center;
    final glyph = tester.getCenter(glyphOf(camp));
    expect((glyph - canvas).distance, lessThan(1));
  });

  testWidgets('says when places do not fit or are not on the map', (
    tester,
  ) async {
    await savePlace('Town', at: (0, 0));
    await savePlace('town');
    await openMap(tester);

    expect(find.byKey(const Key('map-ungrouped')), findsOneWidget);
    expect(find.byKey(const Key('map-unplaced')), findsOneWidget);
    expect(find.byType(MapMarker), findsOneWidget);
  });

  testWidgets('places with no saved position are laid out', (tester) async {
    final harbour = await savePlace('Harbour', at: (0, 0));
    final mill = await savePlace(
      'Mill',
      links: [
        {'to': harbour.id, 'direction': 'west', 'distance': 'near'},
      ],
    );
    await openMap(tester);

    expect(marker(mill), findsOneWidget);
    expect(find.byKey(const Key('map-unplaced')), findsNothing);
  });

  for (final size in [phone, spread]) {
    testWidgets('builds at ${size.width.toInt()}x${size.height.toInt()}', (
      tester,
    ) async {
      await threePlaces();
      await openMap(tester, size: size);
      expect(find.byType(MapMarker), findsNWidgets(3));
      expect(find.byKey(const Key('places-view-switch')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('glyphs are inked in by candlelight, as drawn by day', (
    tester,
  ) async {
    final [mill, ..._] = await threePlaces();
    await openMap(tester, theme: candlelightTheme());
    expect(
      tester.widget<Image>(glyphOf(mill)).color,
      candlelightColors.onSurface,
    );
    expect(tester.takeException(), isNull);

    await openMap(tester);
    expect(tester.widget<Image>(glyphOf(mill)).color, isNull);
  });

  testWidgets(
    'the Places switch replaces the map; back goes to the page under',
    (tester) async {
      await threePlaces();
      await pump(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      MapPage(campaignId: campaignId, places: places),
                ),
              ),
              child: const Text('Open map'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open map'));
      await tester.pumpAndSettle();
      expect(find.byType(MapPage), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('places-view-switch')),
          matching: find.text('Places'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(PlacesPage), findsOneWidget);
      expect(find.byType(MapPage), findsNothing);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(PlacesPage), findsNothing);
      expect(find.text('Open map'), findsOneWidget);
    },
  );

  testWidgets('a 100-place map pans and zooms without rebuilding its markers', (
    tester,
  ) async {
    Map<String, dynamic> link(int to, String? direction, String? distance) => {
      'to': placeId(to),
      'direction': direction,
      'distance': distance,
    };
    // The busy-map pattern of test/engine/map_layout_test.dart.
    final busy = [
      for (var n = 1; n <= 100; n++)
        Location.validate({
          'id': placeId(n),
          'name': 'Place $n',
          'parent_id': n % 5 == 0 ? placeId(n - 1) : null,
          'links': [
            if (n % 5 != 0 && n % 7 != 0 && n > 1)
              link(
                (n ~/ 2).clamp(1, n - 1),
                n % 3 == 0
                    ? null
                    : CompassDirection.values[n %
                          CompassDirection.values.length],
                n % 4 == 0
                    ? null
                    : LinkDistance.values[n % LinkDistance.values.length],
              ),
          ],
          'visibility': 'player',
          'discovery': LocationDiscovery.visited,
          'source': LocationSource.card,
        }),
    ];
    for (final place in layOutMap(LocationMap(busy)).map.locations) {
      await state.saveLocation(campaignId, place);
    }
    await turn(1, place: busy[40]);
    await openMap(tester, size: phone);
    expect(find.byType(MapMarker), findsNWidgets(100));
    expect(find.byKey(const Key('map-world')), findsOneWidget);

    var rebuilt = 0;
    debugOnRebuildDirtyWidget = (element, builtOnce) {
      if (element.widget is MapMarker) rebuilt++;
    };
    addTearDown(() => debugOnRebuildDirtyWidget = null);

    final before = mapState(tester).controller.value.getTranslation();
    final scale = scaleOf(tester);
    await tester.timedDragFrom(
      tester.getCenter(find.byType(MapView)),
      const Offset(-200, -150),
      const Duration(milliseconds: 300),
    );
    await tester.pumpAndSettle();

    final after = mapState(tester).controller.value.getTranslation();
    expect(after, isNot(before));
    expect(scaleOf(tester), scale);
    expect(rebuilt, 0);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('Zoom in'));
    await tester.pumpAndSettle();
    expect(scaleOf(tester), greaterThan(scale));
    expect(rebuilt, 0);
    expect(find.byType(MapMarker), findsNWidgets(100));
    expect(tester.takeException(), isNull);
  });

  group('moving a place (#353)', () {
    Future<Location> storedPlace(Location place) async =>
        (await state.locations(campaignId)).firstWhere((p) => p.id == place.id);

    testWidgets('touch and hold, then drag, moves a place and pins it', (
      tester,
    ) async {
      final (mill, _, _) = await threePlaces().then((p) => (p[0], p[1], p[2]));
      await openMap(tester);
      final scale = scaleOf(tester);

      final gesture = await tester.startGesture(tester.getCenter(marker(mill)));
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
      await gesture.moveBy(const Offset(96, 0));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();

      final moved = await storedPlace(mill);
      expect(moved.pinned, isTrue);
      expect(moved.position!.x, closeTo(4 + 96 / scale / mapUnitPixels, 0.05));
      expect(moved.position!.y, closeTo(0, 0.05));
      // Not opened by the drag.
      expect(find.byType(PlaceDetailsPage), findsNothing);
    });

    testWidgets('a place held but not dragged is not moved', (tester) async {
      final (mill, _, _) = await threePlaces().then((p) => (p[0], p[1], p[2]));
      await openMap(tester);

      final gesture = await tester.startGesture(tester.getCenter(marker(mill)));
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
      await gesture.up();
      await tester.pumpAndSettle();

      expect((await storedPlace(mill)).pinned, isFalse);
    });

    testWidgets(
      'a place moves, and goes back, from its page without dragging',
      (tester) async {
        final places3 = await threePlaces();
        final mill = places3[0];
        await pump(
          tester,
          PlaceDetailsPage(
            campaignId: campaignId,
            placeId: mill.id,
            places: places,
          ),
        );

        await tester.tap(find.byKey(const Key('place-more')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('place-move')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('place-unpin')),
          findsNothing,
          reason: 'only a pinned place can be returned',
        );
        await tester.tap(find.byKey(const Key('place-move-east')));
        await tester.pumpAndSettle();

        final moved = await storedPlace(mill);
        expect(moved.pinned, isTrue);
        expect(moved.position!.x, 6);
        expect(find.text('Mill moved.'), findsOneWidget);

        await tester.tap(find.byKey(const Key('place-more')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('place-move')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('place-unpin')));
        await tester.pumpAndSettle();

        expect((await storedPlace(mill)).pinned, isFalse);
      },
    );
  });
}
