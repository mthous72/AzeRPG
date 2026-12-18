// Travel from the map (#354): Go here on a place's details takes the player
// back to play with the journey as their next action, sending nothing.
import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/screens/map_page.dart';
import 'package:azerpg_client/screens/place_details_page.dart';
import 'package:azerpg_client/screens/places_page.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/places/places_service.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';

const _campaignId = 'c';
const _spread = Size(1280, 800);

String _placeId(int n) =>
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
    await saveCampaignRows(database, _campaignId);
  });

  Future<Location> savePlace(
    String name, {
    bool visible = true,
    (double, double) at = (0, 0),
  }) async {
    saved++;
    final place = Location.validate({
      'id': _placeId(saved),
      'name': name,
      'kind': LocationKind.other,
      'source': LocationSource.card,
      'visibility': visible ? 'player' : 'director',
      'discovery': LocationDiscovery.visited,
      'links': const <Map<String, dynamic>>[],
      'position': {'x': at.$1, 'y': at.$2},
      'created_at': '2026-01-01T00:00:${saved.toString().padLeft(2, '0')}Z',
    });
    await state.saveLocation(_campaignId, place);
    return place;
  }

  /// Ends turn 1 at [place], which makes it where the player is.
  Future<void> endTurnAt(Location place) => database.put('turns', 't1', {
    'id': 't1',
    'campaign_id': _campaignId,
    'sequence': 1,
    'player_input': 'walk',
    'narration': 'You arrive.',
    'location_id': place.id,
  });

  Future<void> pump(WidgetTester tester, Widget home) async {
    tester.view.physicalSize = _spread;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: storybookTheme(), home: home));
    await tester.pumpAndSettle();
  }

  Finder marker(Location place) => find.byKey(Key('map-place-${place.id}'));
  final goHere = find.byKey(const Key('place-go-here'));

  testWidgets(
    'from play, a place on the map and Go here fill in the next action '
    'in two taps, and send nothing',
    (tester) async {
      final harbour = await savePlace('Harbour');
      final anchor = await savePlace('Rusty Anchor', at: (4, 0));
      await endTurnAt(harbour);
      final provider = FakeTurnProvider();
      await pump(
        tester,
        ConversationPage(
          campaignId: _campaignId,
          cache: SecureStorageCacheStore(MemoryStorage()),
          streamClient: provider.client,
          places: places,
        ),
      );
      await tester.tap(find.byTooltip('Map and places'));
      await tester.pumpAndSettle();
      expect(find.byType(MapPage), findsOneWidget);

      await tester.tap(marker(anchor));
      await tester.pumpAndSettle();
      await tester.tap(goHere);
      await tester.pumpAndSettle();

      expect(find.byType(MapPage), findsNothing);
      expect(find.byType(PlaceDetailsPage), findsNothing);
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller!.text, 'I travel to Rusty Anchor.');
      expect(
        field.controller!.selection.baseOffset,
        'I travel to Rusty Anchor.'.length,
      );
      expect(provider.turnIds, isEmpty);
    },
  );

  testWidgets('Go here replaces an action already typed', (tester) async {
    final anchor = await savePlace('Rusty Anchor');
    await pump(
      tester,
      ConversationPage(
        campaignId: _campaignId,
        cache: SecureStorageCacheStore(MemoryStorage()),
        streamClient: FakeTurnProvider().client,
        places: places,
      ),
    );
    await tester.enterText(find.byType(TextField), 'look around');
    await tester.tap(find.byTooltip('Map and places'));
    await tester.pumpAndSettle();
    await tester.tap(marker(anchor));
    await tester.pumpAndSettle();
    await tester.tap(goHere);
    await tester.pumpAndSettle();

    expect(find.text('I travel to Rusty Anchor.'), findsOneWidget);
    expect(find.text('look around'), findsNothing);
  });

  group('Go here shows', () {
    Location? travelled;
    setUp(() => travelled = null);

    Future<void> openDetails(
      WidgetTester tester,
      Location place, {
      bool fromPlay = true,
    }) => pump(
      tester,
      PlaceDetailsPage(
        campaignId: _campaignId,
        placeId: place.id,
        places: places,
        onTravel: fromPlay ? (to) => travelled = to : null,
      ),
    );

    testWidgets('on a place opened from play', (tester) async {
      final anchor = await savePlace('Rusty Anchor');
      await openDetails(tester, anchor);

      expect(find.text('Go here'), findsOneWidget);
      await tester.tap(goHere);
      expect(travelled?.id, anchor.id);
    });

    testWidgets('not on a place opened elsewhere', (tester) async {
      final anchor = await savePlace('Rusty Anchor');
      await openDetails(tester, anchor, fromPlay: false);

      expect(goHere, findsNothing);
    });

    testWidgets('not where the player is', (tester) async {
      final harbour = await savePlace('Harbour');
      await endTurnAt(harbour);
      await openDetails(tester, harbour);

      expect(find.textContaining('You are here'), findsOneWidget);
      expect(goHere, findsNothing);
    });

    testWidgets('not on a place hidden from the player', (tester) async {
      final mill = await savePlace('Old Mill', visible: false);
      await places.directorMode.set(_campaignId, on: true);
      await openDetails(tester, mill);

      expect(find.byKey(const Key('place-hidden')), findsOneWidget);
      expect(goHere, findsNothing);
    });

    testWidgets('after switching to the Places list', (tester) async {
      final anchor = await savePlace('Rusty Anchor');
      await pump(
        tester,
        MapPage(
          campaignId: _campaignId,
          places: places,
          onTravel: (to) => travelled = to,
        ),
      );
      await tester.tap(find.text('Places'));
      await tester.pumpAndSettle();
      expect(find.byType(PlacesPage), findsOneWidget);

      await tester.tap(find.text('Rusty Anchor'));
      await tester.pumpAndSettle();
      await tester.tap(goHere);
      expect(travelled?.id, anchor.id);
    });
  });
}
