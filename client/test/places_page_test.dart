// The Places pages (#349): the list of known places, a place's details,
// one journal entry, and the way in from the play screen.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart'
    show Location, LocationDiscovery, LocationKind, LocationSource;
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/screens/journal_entry_page.dart';
import 'package:azerpg_client/screens/map_page.dart';
import 'package:azerpg_client/screens/place_details_page.dart';
import 'package:azerpg_client/screens/places_page.dart';
import 'package:azerpg_client/screens/widgets/director_mode.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/places/places_service.dart';
import 'package:azerpg_client/services/places/story_map_builder.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/offline_turn_provider.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';
import 'support/story_map_reply.dart';
import 'support/settle.dart';
import 'support/diagnostics.dart';

const campaignId = 'c';

String placeId(int n) =>
    '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

const wide = Size(900, 2400);
const narrow = Size(400, 2400);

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
    String description = '',
    Location? parent,
    List<Map<String, dynamic>> links = const [],
  }) async {
    saved++;
    final place = Location.validate({
      'id': placeId(saved),
      'name': name,
      'kind': kind,
      'description': description,
      'source': LocationSource.card,
      'visibility': visible ? 'player' : 'director',
      'discovery': discovery,
      'parent_id': parent?.id,
      'links': links,
      'director_notes': 'Notes on $name.',
      'created_at': '2026-01-01T00:00:${saved.toString().padLeft(2, '0')}Z',
    });
    await state.saveLocation(campaignId, place);
    return place;
  }

  Future<void> turn(int sequence, {Location? place, String? input}) =>
      database.put('turns', 't$sequence', {
        'id': 't$sequence',
        'campaign_id': campaignId,
        'sequence': sequence,
        'player_input': input ?? 'act $sequence',
        'narration': 'Result $sequence.',
        if (place != null) 'location_id': place.id,
      });

  /// Pumps [home] in the storybook theme at [size].
  Future<void> pump(
    WidgetTester tester,
    Widget home, {
    Size size = wide,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: storybookTheme(), home: home));
    await tester.pumpAndSettle();
  }

  Future<void> openList(WidgetTester tester, {Size size = wide}) => pump(
    tester,
    PlacesPage(campaignId: campaignId, places: places),
    size: size,
  );

  Future<void> openDetails(WidgetTester tester, Location place) => pump(
    tester,
    PlaceDetailsPage(campaignId: campaignId, placeId: place.id, places: places),
  );

  ListTile tile(WidgetTester tester, Location place) =>
      tester.widget<ListTile>(find.byKey(Key('place-${place.id}')));

  /// The first line block of a list tile's subtitle.
  String subtitle(WidgetTester tester, Location place) => tester
      .widget<Text>(
        find
            .descendant(
              of: find.byKey(Key('place-${place.id}')),
              matching: find.byType(Text),
            )
            .at(1),
      )
      .data!;

  group('select and remove several (#811)', () {
    Future<void> tapKey(WidgetTester tester, String key) async {
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
    }

    Future<List<String>> placeNames() async =>
        [for (final place in await state.locations(campaignId)) place.name]
          ..sort();

    testWidgets('Select is hidden with no places', (tester) async {
      await openList(tester);
      expect(find.byKey(const Key('places-select')), findsNothing);
    });

    testWidgets('removes the selected with one confirmation', (tester) async {
      final alder = await savePlace('Alder');
      final birch = await savePlace(
        'Birch',
        links: [
          {'to': alder.id, 'direction': 'north'},
        ],
      );
      await savePlace('Cedar');
      await openList(tester);

      await tapKey(tester, 'places-select');
      expect(find.text('0 selected'), findsOneWidget);
      await tapKey(tester, 'place-select-${alder.id}');
      await tapKey(tester, 'place-select-${birch.id}');
      await tapKey(tester, 'selection-delete');
      expect(find.text('Remove 2 places?'), findsOneWidget);
      expect(find.textContaining('Alder and Birch.'), findsOneWidget);
      await tapKey(tester, 'selection-confirm');
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();

      expect((await tester.runAsync(placeNames))!, ['Cedar']);
      expect(find.text('2 places removed.'), findsOneWidget);
      expect(find.byKey(const Key('selection-count')), findsNothing);
      expect(find.byKey(Key('place-${alder.id}')), findsNothing);
    });

    testWidgets('keeping at the confirmation removes nothing', (tester) async {
      final alder = await savePlace('Alder');
      await openList(tester);
      await tapKey(tester, 'places-select');
      await tapKey(tester, 'place-select-${alder.id}');
      await tapKey(tester, 'selection-delete');
      await tester.tap(find.text('Keep'));
      await tester.pumpAndSettle();

      expect((await tester.runAsync(placeNames))!, ['Alder']);
      expect(find.text('1 selected'), findsOneWidget);
    });

    testWidgets('select all, then Cancel', (tester) async {
      await savePlace('Alder');
      await savePlace('Birch');
      await openList(tester);
      await tapKey(tester, 'places-select');
      await tapKey(tester, 'selection-all');
      expect(find.text('2 selected'), findsOneWidget);
      await tapKey(tester, 'selection-cancel');
      expect(find.byKey(const Key('selection-count')), findsNothing);
    });

    testWidgets('a tap opens a place; a long press selects', (tester) async {
      final alder = await savePlace('Alder');
      await openList(tester);
      await tester.longPress(find.byKey(Key('place-${alder.id}')));
      await tester.pumpAndSettle();
      expect(find.text('1 selected'), findsOneWidget);
      expect(find.byType(PlaceDetailsPage), findsNothing);
    });
  });

  group('list', () {
    testWidgets('says how places are added when there are none', (
      tester,
    ) async {
      await openList(tester);

      expect(find.byKey(const Key('places-empty')), findsOneWidget);
      expect(
        find.text(
          'No places yet. Places are added as you play, or add one '
          'with Add place.',
        ),
        findsOneWidget,
      );
      expect(find.byType(ListTile), findsNothing);
      expect(find.byKey(const Key('places-ungrouped')), findsNothing);
    });

    testWidgets('lists places in tree order, marking current and heard of', (
      tester,
    ) async {
      final town = await savePlace('Town', kind: LocationKind.settlement);
      final inn = await savePlace(
        'Inn',
        kind: LocationKind.building,
        parent: town,
      );
      final coast = await savePlace(
        'Coast',
        kind: LocationKind.region,
        discovery: LocationDiscovery.heardOf,
      );
      await turn(1, place: inn);
      await openList(tester);

      final tiles = tester.widgetList<ListTile>(find.byType(ListTile)).toList();
      expect(
        [for (final tile in tiles) (tile.title! as Text).data],
        ['Town', 'Inn', 'Coast'],
      );
      expect(subtitle(tester, town), 'Settlement');
      expect(subtitle(tester, inn), 'Building\nIn Town\nYou are here');
      expect(subtitle(tester, coast), 'Region\nHeard of');
      expect(
        tile(tester, inn).contentPadding,
        const EdgeInsets.only(left: StorybookSpacing.page),
      );
      expect(find.byType(DirectorOnly), findsNothing);
    });

    testWidgets('director mode lists hidden places, marked, and is saved', (
      tester,
    ) async {
      await savePlace('Town');
      final vault = await savePlace('Vault', visible: false);
      await openList(tester);
      expect(find.byKey(Key('place-${vault.id}')), findsNothing);

      await tester.tap(find.byKey(const Key('director-mode')));
      await tester.pumpAndSettle();

      expect(find.byKey(Key('place-${vault.id}')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(Key('place-${vault.id}')),
          matching: find.text('Director only: Hidden from the player'),
        ),
        findsOneWidget,
      );
      expect(await places.directorMode.isOn(campaignId), isTrue);

      await tester.tap(find.byKey(const Key('director-mode')));
      await tester.pumpAndSettle();
      expect(find.byKey(Key('place-${vault.id}')), findsNothing);
    });

    testWidgets('says when places are listed without grouping', (tester) async {
      await savePlace('Town');
      await savePlace('town');
      await openList(tester);

      expect(find.byKey(const Key('places-ungrouped')), findsOneWidget);
      expect(
        find.textContaining('Remove or merge a place to fix this.'),
        findsOneWidget,
      );
      expect(find.byType(ListTile), findsNWidgets(2));
    });

    testWidgets('reports places it cannot read, and tries again', (
      tester,
    ) async {
      await pump(tester, PlacesPage(campaignId: 'gone', places: places));

      expect(find.byKey(const Key('places-error')), findsOneWidget);
      expect(find.text('This campaign is not on this device.'), findsOneWidget);

      await saveCampaignRows(database, 'gone');
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('places-empty')), findsOneWidget);
    });

    testWidgets('the title is the page heading', (tester) async {
      final semantics = tester.ensureSemantics();
      await openList(tester);

      // The first: the Map | Places switch also says Places.
      expect(
        tester.getSemantics(find.text('Places').first),
        isSemantics(label: 'Places', isHeader: true, namesRoute: true),
      );
      semantics.dispose();
    });

    testWidgets('one page still shows the list after the intro', (
      tester,
    ) async {
      final town = await savePlace('Town');
      await openList(tester, size: narrow);

      expect(find.byKey(const Key('open-book-page-1')), findsNothing);
      final intro = tester.getRect(find.textContaining('reached or heard of'));
      final place = tester.getRect(find.byKey(Key('place-${town.id}')));
      expect(place.top, greaterThan(intro.bottom));
      expect(tester.takeException(), isNull);
    });

    testWidgets('Tab reaches every place in order', (tester) async {
      final town = await savePlace('Town');
      final inn = await savePlace('Inn', parent: town);
      final coast = await savePlace('Coast');
      await openList(tester);

      Key? focused() => FocusManager.instance.primaryFocus?.context
          ?.findAncestorWidgetOfExactType<ListTile>()
          ?.key;
      final visited = <Key>[];
      for (var step = 0; step < 14; step++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        if (focused() case final key? when !visited.contains(key)) {
          visited.add(key);
        }
      }
      expect(visited, [
        Key('place-${town.id}'),
        Key('place-${inn.id}'),
        Key('place-${coast.id}'),
      ]);

      // Enter on a focused place opens it.
      while (focused() != Key('place-${town.id}')) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.byType(PlaceDetailsPage), findsOneWidget);
    });

    testWidgets('the Map switch replaces the list with the map', (
      tester,
    ) async {
      await savePlace('Town');
      await openList(tester);

      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('places-view-switch')),
          matching: find.text('Map'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(MapPage), findsOneWidget);
      expect(find.byType(PlacesPage), findsNothing);
    });

    testWidgets('tapping a place opens its details', (tester) async {
      final town = await savePlace('Town', description: 'A grey town.');
      await openList(tester);

      await tester.tap(find.byKey(Key('place-${town.id}')));
      await tester.pumpAndSettle();

      expect(find.byType(PlaceDetailsPage), findsOneWidget);
      expect(find.text('A grey town.'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(PlacesPage), findsOneWidget);
    });
  });

  group('details', () {
    testWidgets('shows what is known of the place', (tester) async {
      final semantics = tester.ensureSemantics();
      final coast = await savePlace('Coast', kind: LocationKind.region);
      final town = await savePlace(
        'Town',
        kind: LocationKind.settlement,
        parent: coast,
        description: 'A grey town on the cliffs.',
      );
      final inn = await savePlace('Inn', parent: town);
      await turn(1, place: town, input: 'arrive');
      await turn(2, place: inn);
      await turn(3, place: town, input: 'leave');
      await openDetails(tester, town);

      expect(
        tester.getSemantics(find.text('Town').first),
        isSemantics(label: 'Town', isHeader: true, namesRoute: true),
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('place-status'))).data,
        'Settlement\nYou are here\nVisited',
      );
      expect(find.text('A grey town on the cliffs.'), findsOneWidget);
      expect(find.byKey(Key('place-inside-${coast.id}')), findsOneWidget);
      expect(find.byKey(Key('place-contains-${inn.id}')), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('place-visits'))).data,
        'First visit: turn 1\nLast visit: turn 3',
      );
      expect(find.byKey(const Key('place-entry-t1')), findsOneWidget);
      expect(find.byKey(const Key('place-entry-t2')), findsNothing);
      expect(find.byKey(const Key('place-entry-t3')), findsOneWidget);
      expect(find.byKey(const Key('place-no-routes')), findsOneWidget);
      for (final heading in ['Inside', 'Contains', 'Visits', 'Routes']) {
        expect(
          tester.getSemantics(find.text(heading)),
          isSemantics(label: heading, isHeader: true),
          reason: heading,
        );
      }
      // Director notes are never shown without director mode.
      expect(find.textContaining('Notes on Town'), findsNothing);
      semantics.dispose();
    });

    testWidgets('a heard-of place says it is not visited yet', (tester) async {
      final coast = await savePlace(
        'Coast',
        discovery: LocationDiscovery.heardOf,
      );
      await openDetails(tester, coast);

      expect(
        find.text('Nothing is written about this place yet.'),
        findsOneWidget,
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('place-visits'))).data,
        'Not visited yet',
      );
      expect(find.byKey(const Key('place-no-entries')), findsOneWidget);
    });

    testWidgets('a visited place with no turn on record says so', (
      tester,
    ) async {
      final town = await savePlace('Town');
      await openDetails(tester, town);

      expect(
        tester.widget<Text>(find.byKey(const Key('place-visits'))).data,
        'No turn on record ends here',
      );
    });

    testWidgets('a hidden place is not known to the player', (tester) async {
      final vault = await savePlace('Vault', visible: false);
      await openDetails(tester, vault);

      expect(find.byKey(const Key('place-unknown')), findsOneWidget);
      expect(find.text('Vault'), findsNothing);
    });

    testWidgets('director mode shows a hidden place and its notes, marked', (
      tester,
    ) async {
      final vault = await savePlace('Vault', visible: false);
      await places.directorMode.set(campaignId, on: true);
      await openDetails(tester, vault);

      expect(find.byKey(const Key('place-hidden')), findsOneWidget);
      expect(find.text('Director only: Notes on Vault.'), findsOneWidget);
    });

    testWidgets('a route is read aloud and opens the other place', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final mill = await savePlace('Mill', description: 'A mill.');
      final village = await savePlace(
        'Village',
        links: [
          {'to': mill.id, 'direction': 'north_east', 'distance': 'near'},
        ],
      );
      await openDetails(tester, village);

      final route = find.byKey(Key('place-route-${mill.id}'));
      expect(route, findsOneWidget);
      expect(
        find.descendant(of: route, matching: find.text('North-east, near')),
        findsOneWidget,
      );
      expect(tester.getSemantics(route).label, contains('Route to Mill'));

      await tester.tap(route);
      await tester.pumpAndSettle();
      expect(find.text('A mill.'), findsOneWidget);
      // Read from the mill, the route points back the other way.
      expect(find.text('South-west, near'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('an entry opens in full', (tester) async {
      final town = await savePlace('Town');
      await turn(1, place: town, input: 'ring the bell');
      await openDetails(tester, town);

      await tester.tap(find.byKey(const Key('place-entry-t1')));
      await tester.pumpAndSettle();

      expect(find.byType(JournalEntryPage), findsOneWidget);
      expect(find.text('Turn 1'), findsOneWidget);
      expect(find.text('Turn: ring the bell'), findsOneWidget);
      expect(find.text('Place: Town'), findsOneWidget);
      expect(find.text('Result 1.'), findsOneWidget);
    });

    testWidgets('one page shows the routes after the place', (tester) async {
      final town = await savePlace('Town');
      await pump(
        tester,
        PlaceDetailsPage(
          campaignId: campaignId,
          placeId: town.id,
          places: places,
        ),
        size: narrow,
      );

      expect(find.byKey(const Key('open-book-page-1')), findsNothing);
      expect(
        tester.getRect(find.text('Routes')).top,
        greaterThan(tester.getRect(find.byKey(const Key('place-visits'))).top),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('a journal entry that cannot be read leaves the place', (
      tester,
    ) async {
      final town = await savePlace('Town');
      await turn(1, place: town);
      await database.put(EngineTables.journalEntries, 'bad', {
        'id': 'bad',
        'campaign_id': campaignId,
        'turn_id': 't1',
        'title': '',
      });
      await openDetails(tester, town);

      expect(find.byKey(const Key('place-no-entries')), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('place-visits'))).data,
        'First visit: turn 1\nLast visit: turn 1',
      );
    });
  });

  group('play screen', () {
    Future<void> openPlay(WidgetTester tester, {PlacesService? places}) async {
      await tester.binding.setSurfaceSize(wide);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: ConversationPage(
            campaignId: campaignId,
            cache: SecureStorageCacheStore(MemoryStorage()),
            streamClient: TurnStreamClient.withProvider(
              OfflineTurnProvider(
                store: LocalTurnStore(database, recapLabel: 'Recap'),
              ),
              mode: ProviderMode.offline,
            ),
            places: places,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('Map and places opens the places when they were shown last', (
      tester,
    ) async {
      final harbour = await savePlace('Harbour');
      await turn(1, place: harbour);
      await places.rememberView('places');
      await openPlay(tester, places: places);

      await tester.tap(find.byTooltip('Map and places'));
      await tester.pumpAndSettle();

      expect(find.byType(PlacesPage), findsOneWidget);
      expect(find.text('Harbour'), findsOneWidget);
      expect(find.textContaining('You are here'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(PlacesPage), findsNothing);
      expect(find.byType(ConversationPage), findsOneWidget);
    });

    testWidgets('Map and places opens the map first', (tester) async {
      final harbour = await savePlace('Harbour');
      await turn(1, place: harbour);
      await openPlay(tester, places: places);

      await tester.tap(find.byTooltip('Map and places'));
      await tester.pumpAndSettle();

      expect(find.byType(MapPage), findsOneWidget);
      expect(find.text('Harbour'), findsOneWidget);
      expect(find.text('You are here'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(MapPage), findsNothing);
      expect(find.byType(ConversationPage), findsOneWidget);
    });

    testWidgets('without a places service there is no way in', (tester) async {
      await openPlay(tester);

      expect(find.byTooltip('Map and places'), findsNothing);
      expect(await reloadOffered(tester), isTrue);
    });
  });
  group('build map from the story', () {
    late List<Map<String, dynamic>> requests;

    setUp(() => requests = []);

    /// Places whose story map's model answers with [reply].
    PlacesService direct({String reply = storyMapReply}) => PlacesService(
      database,
      storyMap: StoryMapBuilder(
        database: database,
        openRouter: OpenRouterClient(
          keyStore: FakeKeyStore(key: 'sk-test'),
          httpClient: MockClient.streaming((request, body) async {
            requests.add(
              jsonDecode(await utf8.decoder.bind(body).join())
                  as Map<String, dynamic>,
            );
            return sseResponse([openRouterDelta(reply), openRouterDone]);
          }),
        ),
      ),
    );

    Future<void> openDirect(WidgetTester tester, PlacesService service) =>
        pump(tester, PlacesPage(campaignId: campaignId, places: service));

    /// Taps [finder] in real time: the action started by the request goes
    /// on outside fake time. Waits until [until] holds; by default the
    /// request was answered and the progress bar is gone.
    Future<void> tapReal(
      WidgetTester tester,
      Finder finder, {
      bool Function()? until,
    }) async {
      await tester.runAsync(() async {
        await tester.tap(finder);
      });
      await waitFor(
        tester,
        until ??
            () =>
                requests.isNotEmpty &&
                find.byKey(const Key('story-map-progress')).evaluate().isEmpty,
        reason: 'the story map request to finish',
      );
      await tester.pumpAndSettle();
    }

    Future<void> build(WidgetTester tester) =>
        tapReal(tester, find.byKey(const Key('places-build-from-story')));

    testWidgets('is not offered without a story map', (tester) async {
      await openList(tester);

      expect(find.byKey(const Key('places-build-from-story')), findsNothing);
    });

    testWidgets('adds the places the player keeps', (tester) async {
      await saveStoryTurns(database, campaignId, 50);
      await openDirect(tester, direct());
      expect(
        find.text(
          'No places yet. Places are added as you play. Add one '
          'with Add place, or build them from the story so far.',
        ),
        findsOneWidget,
      );
      expect(find.byTooltip('Build map from the story so far'), findsOneWidget);

      await build(tester);

      expect(find.text('Places in the story so far'), findsOneWidget);
      expect(find.byType(CheckboxListTile), findsNWidgets(8));
      expect(requests, hasLength(1));
      expect(find.byKey(const Key('story-map-progress')), findsNothing);

      await tester.tap(find.byKey(const Key('story-map-item-7')));
      await tester.pumpAndSettle();
      await tapReal(
        tester,
        find.byKey(const Key('story-map-keep')),
        until: () =>
            find.text('Added 7 places to the map.').evaluate().isNotEmpty,
      );

      expect(find.text('Added 7 places to the map.'), findsOneWidget);
      final kept = {
        for (final place in await state.locations(campaignId))
          place.name: place,
      };
      expect(kept, hasLength(7));
      expect(kept.containsKey("The King's Road"), isFalse);
      expect(find.byType(ListTile), findsNWidgets(7));
      expect(subtitle(tester, kept['The Rusty Anchor']!), 'Inn\nIn Saltmarsh');
      expect(
        subtitle(tester, kept["The Anchor's Cellar"]!),
        'Room\nIn The Rusty Anchor',
      );
      expect(
        subtitle(tester, kept['Saltmarsh']!),
        'Settlement\nIn The Grey Marches',
      );
    });

    testWidgets('Cancel in the review saves nothing', (tester) async {
      await saveStoryTurns(database, campaignId, 50);
      await openDirect(tester, direct());

      await build(tester);
      await tester.tap(find.text('Cancel'));
      await settle(
        tester,
        until: () =>
            tester
                .widget<IconButton>(
                  find.byKey(const Key('places-build-from-story')),
                )
                .onPressed !=
            null,
      );

      expect(find.text('Places in the story so far'), findsNothing);
      expect(await state.locations(campaignId), isEmpty);
      expect(find.byKey(const Key('places-empty')), findsOneWidget);
      expect(
        tester
            .widget<IconButton>(
              find.byKey(const Key('places-build-from-story')),
            )
            .onPressed,
        isNotNull,
      );
    });

    testWidgets('a failed request says so and saves nothing', (tester) async {
      await saveStoryTurns(database, campaignId, 50);
      await openDirect(tester, direct(reply: 'Here are the places.'));

      await build(tester);

      expect(find.byKey(const Key('story-map-progress')), findsNothing);
      expect(find.text('Places in the story so far'), findsNothing);
      expect(
        find.text(
          'The model returned places that could not be used. Try again.',
        ),
        findsOneWidget,
      );
      expect(await state.locations(campaignId), isEmpty);
      expect(find.byKey(const Key('places-empty')), findsOneWidget);
    });

    testWidgets('each place in the review is a checkbox named for it', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await saveStoryTurns(database, campaignId, 50);
      await openDirect(tester, direct());

      await build(tester);

      for (final (index, name) in storyPlaceNames.indexed) {
        final tile = find.byKey(Key('story-map-item-$index'));
        expect(tester.getSemantics(tile).label, startsWith(name));
        expect(
          tester.getSemantics(tile),
          isSemantics(hasCheckedState: true, isChecked: true),
        );
      }
      await tester.tap(find.byKey(const Key('story-map-item-0')));
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(find.byKey(const Key('story-map-item-0'))),
        isSemantics(hasCheckedState: true, isChecked: false),
      );
      semantics.dispose();
    });
  });
}
