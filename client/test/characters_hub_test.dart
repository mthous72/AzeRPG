// The Characters hub (#954, merge 5 of 7 under #938): one screen with a tab
// for the characters' sheets, the NPC roster and the main NPC's state, in
// place of three toolbar entries; reachable from Simple and Advanced; New
// dots on the moved entries. Every test keeps its data in memory: no real
// storage is touched (#389, #391, #392).
import 'package:azerpg_client/screens/campaign_cast_page.dart';
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/screens/npc_state_page.dart';
import 'package:azerpg_client/screens/widgets/characters_view.dart';
import 'package:azerpg_client/screens/widgets/new_dot.dart';
import 'package:azerpg_client/services/campaigns/campaign_cast_service.dart';
import 'package:azerpg_client/services/campaigns/campaign_characters_service.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/local_repositories.dart';
import 'package:azerpg_client/services/npc_state/npc_state_service.dart';
import 'package:azerpg_client/services/settings/first_use_store.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'engine/srd_support.dart';
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';

const _id = 'c';

/// The toolbar entries the hub replaced (#954).
const _oldEntries = ['NPC state', 'Campaign NPCs'];

void main() {
  late MemoryDatabase database;
  late FirstUseStore firstUse;

  setUp(() async {
    database = MemoryDatabase();
    await saveCampaignRows(database, _id);
    database.settings[FirstUseStore.versionKey] = '0.3.0';
    database.settings[FirstUseStore.dotsKey] = [
      NewDotIds.charactersHub,
      ...NewDotIds.inCharactersHub,
    ];
    firstUse = FirstUseStore(database);
    addTearDown(firstUse.dispose);
    await firstUse.startUp(
      releases: const [],
      currentVersion: '0.3.0',
      hasCampaigns: true,
    );
  });

  Future<void> openPlay(
    WidgetTester tester, {
    Size size = const Size(1200, 2400),
    double textScale = 1,
    bool advanced = true,
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(
        theme: storybookTheme(),
        home: ConversationPage(
          campaignId: _id,
          cache: SecureStorageCacheStore(MemoryStorage()),
          streamClient: FakeTurnProvider().client,
          characters: CampaignCharactersService(
            database,
            rules: () async => loadSrdRules(),
          ),
          cast: CampaignCastService(
            database,
            characters: LocalCampaignStore(
              campaigns: LocalCampaignRepository(database),
              characters: LocalCharacterRepository(database),
            ),
          ),
          npcState: NpcStateService(database),
          advancedFeatures: advanced,
          firstUse: firstUse,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final open = find.byKey(const Key('open-characters'));
  final sheets = find.byKey(const Key('hub-tab-sheets'));
  final roster = find.byKey(const Key('hub-tab-roster'));
  final mainNpc = find.byKey(const Key('hub-tab-main-npc'));

  testWidgets('Advanced: one entry replaces the three', (tester) async {
    await openPlay(tester);

    expect(open, findsOneWidget);
    for (final label in _oldEntries) {
      expect(find.byTooltip(label), findsNothing, reason: label);
    }
  });

  testWidgets('the hub has a tab for each view and every view works', (
    tester,
  ) async {
    await openPlay(tester);
    await tester.tap(open);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('hub-title')), findsOneWidget);
    expect(sheets, findsOneWidget);
    expect(roster, findsOneWidget);
    expect(mainNpc, findsOneWidget);
    expect(find.byType(CharacterSheetCard), findsWidgets);

    await tester.tap(roster);
    await tester.pumpAndSettle();
    expect(find.byType(CampaignCastPage), findsOneWidget);
    expect(find.byKey(const Key('cast-intro')), findsOneWidget);
    expect(find.byKey(const Key('cast-add')), findsOneWidget);

    await tester.tap(mainNpc);
    await tester.pumpAndSettle();
    expect(find.byType(NpcStatePage), findsOneWidget);
    expect(find.byKey(const Key('npc-name')), findsOneWidget);

    await tester.tap(sheets);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('characters-view')), findsOneWidget);
  });

  testWidgets('Simple mode: Characters opens the hub on the sheets', (
    tester,
  ) async {
    await openPlay(tester, size: const Size(320, 568), advanced: false);
    await tester.tap(open);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('characters-view')), findsOneWidget);
    expect(roster, findsOneWidget);
    expect(mainNpc, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Simple mode: More > Campaign NPCs opens the hub on the roster', (
    tester,
  ) async {
    await openPlay(tester, size: const Size(320, 568), advanced: false);
    await tester.tap(find.byKey(const Key('play-more')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MenuItemButton, 'Campaign NPCs'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('hub-title')), findsOneWidget);
    expect(find.byType(CampaignCastPage), findsOneWidget);
    expect(find.byKey(const Key('cast-intro')), findsOneWidget);
  });

  group('New dots', () {
    testWidgets('the Characters entry carries one until it is opened once', (
      tester,
    ) async {
      await openPlay(tester);
      final dot = find.byKey(const Key('new-dot-characters-hub'));
      expect(dot, findsOneWidget);

      await tester.tap(open);
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(dot, findsNothing);
      expect(firstUse.isNew(NewDotIds.charactersHub), isFalse);
    });

    testWidgets('each moved tab carries one until it is opened', (
      tester,
    ) async {
      await openPlay(tester);
      await tester.tap(open);
      await tester.pumpAndSettle();
      for (final id in NewDotIds.inCharactersHub) {
        expect(find.byKey(Key('new-dot-$id')), findsOneWidget, reason: id);
      }

      await tester.tap(roster);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('new-dot-hub-roster')), findsNothing);
      expect(firstUse.isNew(NewDotIds.hubRoster), isFalse);
      // The other keeps its dot.
      expect(find.byKey(const Key('new-dot-hub-main-npc')), findsOneWidget);
    });
  });

  testWidgets('the Characters coach mark still has its anchor', (tester) async {
    await openPlay(tester);

    expect(find.byKey(const Key('open-characters')), findsOneWidget);
    expect(find.byTooltip('Characters'), findsOneWidget);
  });

  for (final size in const [Size(320, 568), Size(412, 915)]) {
    testWidgets('the hub fits a phone, $size, at large text', (tester) async {
      await openPlay(tester, size: size, textScale: 2);
      await tester.tap(open);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // The tab bar scrolls when the labels do not fit; each tab is reached.
      for (final tab in [roster, mainNpc, sheets]) {
        await tester.ensureVisible(tab);
        await tester.pumpAndSettle();
        await tester.tap(tab);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    });
  }
}
