// One Map and places entry on the play screen (#950, merge 1 of 7 under
// #938): it opens the view used last, carries a New dot until opened once,
// and Recap no longer shares Send's quill.
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/screens/map_page.dart';
import 'package:azerpg_client/screens/places_page.dart';
import 'package:azerpg_client/screens/widgets/new_dot.dart';
import 'package:azerpg_client/screens/widgets/play/play_actions.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/places/places_service.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/settings/first_use_store.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/offline_turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';

const _id = 'c';
const _entry = 'Map and places';

void main() {
  late MemoryDatabase database;
  late PlacesService places;
  late FirstUseStore firstUse;

  setUp(() async {
    database = MemoryDatabase();
    places = PlacesService(database);
    await saveCampaignRows(database, _id);
    database.settings[FirstUseStore.versionKey] = '0.3.0';
    database.settings[FirstUseStore.dotsKey] = [NewDotIds.mapAndPlaces];
    firstUse = FirstUseStore(database);
    addTearDown(firstUse.dispose);
    await firstUse.startUp(
      releases: const [],
      currentVersion: '0.3.0',
      hasCampaigns: true,
    );
  });

  Future<void> openPlay(WidgetTester tester, Size size) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: ConversationPage(
          campaignId: _id,
          cache: SecureStorageCacheStore(MemoryStorage()),
          streamClient: TurnStreamClient.withProvider(
            OfflineTurnProvider(
              store: LocalTurnStore(database, recapLabel: 'Recap'),
            ),
            mode: ProviderMode.offline,
          ),
          places: places,
          firstUse: firstUse,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('there is one entry, and no separate Map or Places', (
    tester,
  ) async {
    await openPlay(tester, const Size(900, 2400));

    expect(find.byTooltip(_entry), findsOneWidget);
    expect(find.byTooltip('Map'), findsNothing);
    expect(find.byTooltip('Places'), findsNothing);
  });

  testWidgets('it opens the view used last, and the switch reaches both', (
    tester,
  ) async {
    await openPlay(tester, const Size(900, 2400));

    await tester.tap(find.byTooltip(_entry));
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
    expect(await places.lastView(), 'places');

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(_entry));
    await tester.pumpAndSettle();
    expect(find.byType(PlacesPage), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('places-view-switch')),
        matching: find.text('Map'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(MapPage), findsOneWidget);
    expect(await places.lastView(), 'map');
  });

  testWidgets('a view that cannot be read opens the map', (tester) async {
    database.settings[PlacesService.lastViewKey] = 42;
    await openPlay(tester, const Size(900, 2400));

    await tester.tap(find.byTooltip(_entry));
    await tester.pumpAndSettle();
    expect(find.byType(MapPage), findsOneWidget);
  });

  testWidgets('the New dot clears once the entry is opened', (tester) async {
    await openPlay(tester, const Size(900, 2400));
    final dot = find.byKey(const Key('new-dot-map-and-places'));
    expect(dot, findsOneWidget);

    await tester.tap(find.byTooltip(_entry));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(dot, findsNothing);
    expect(firstUse.isNew(NewDotIds.mapAndPlaces), isFalse);
  });

  testWidgets('on a phone the dot shows without overflow', (tester) async {
    await openPlay(tester, const Size(360, 640));

    expect(find.byKey(const Key('new-dot-map-and-places')), findsOneWidget);
    expect(find.byTooltip(_entry), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('under More the item and the More button carry the dot', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: AppBar(
            actions: [
              MoreActions(
                groups: [
                  [
                    PlayAction(
                      _entry,
                      Icons.explore_outlined,
                      () {},
                      firstUse: firstUse,
                      newDotId: NewDotIds.mapAndPlaces,
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('new-dot-more')), findsOneWidget);

    await tester.tap(find.byKey(const Key('play-more')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('new-dot-map-and-places')), findsOneWidget);

    await tester.tap(find.widgetWithText(MenuItemButton, _entry));
    await tester.pumpAndSettle();
    expect(firstUse.isNew(NewDotIds.mapAndPlaces), isFalse);
    expect(find.byKey(const Key('new-dot-more')), findsNothing);
  });

  testWidgets('Recap and Send use different icons', (tester) async {
    await openPlay(tester, const Size(900, 2400));

    Icon icon(Finder button) => tester.widget<Icon>(
      find.descendant(of: button, matching: find.byType(Icon)),
    );
    final recap = icon(find.byKey(const Key('open-recap')));
    final send = icon(find.widgetWithIcon(IconButton, Icons.history_edu));
    expect(recap.icon, isNot(send.icon));
    expect(find.byTooltip('Send'), findsOneWidget);
  });
}
