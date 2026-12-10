import 'dart:async';

import 'package:azerpg_client/screens/resume_campaign_page.dart';
import 'package:azerpg_client/screens/snapshot_restore_page.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:azerpg_client/services/campaigns/campaign_store.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/journal/journal_service.dart';
import 'package:azerpg_client/services/outlines/outline_service.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';

import 'campaign_portability_test.dart' show seedCampaign;
import 'support/fakes.dart';
import 'support/memory_database.dart';

class OfflineCampaignApi extends FakeCampaignStore {
  OfflineCampaignApi();
  @override
  Future<List<CampaignSummary>> listCampaigns() async =>
      throw const CampaignApiException('offline');
  @override
  Future<List<CampaignSnapshot>> listSnapshots(String campaignId) async => [];
}

void main() {
  testWidgets('opens a cached campaign and history while offline',
      (tester) async {
    final storage = MemoryStorage();
    storage.values['campaign_list'] =
        '[{"id":"campaign","title":"Saved campaign"}]';
    storage.values['campaign_history_campaign'] =
        '{"messages":[{"text":"Saved narration","player":false}],"recap":"Recap: Earlier"}';
    await tester.pumpWidget(MaterialApp(
        home: ResumeCampaignPage(
      campaignStore: OfflineCampaignApi(),
      streamClient: RecoveryProvider(offline: true).client,
      cache: SecureStorageCacheStore(storage),
    )));
    await tester.pumpAndSettle();
    expect(
        find.text(
            'Could not load campaigns from this device — showing the last saved list'),
        findsOneWidget);
    await tester.tap(find.text('Saved campaign'));
    await tester.pumpAndSettle();
    expect(find.text('Saved narration'), findsOneWidget);
    expect(find.text('Recap: Earlier'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, false);
  });

  testWidgets('a local-mode load failure is not called offline',
      (tester) async {
    final storage = MemoryStorage();
    storage.values['campaign_list'] =
        '[{"id":"campaign","title":"Saved campaign"}]';
    await tester.pumpWidget(MaterialApp(
        home: ResumeCampaignPage(
      campaignStore: OfflineCampaignApi(),
      streamClient:
          RecoveryProvider(offline: true, mode: ProviderMode.offline).client,
      cache: SecureStorageCacheStore(storage),
    )));
    await tester.pumpAndSettle();
    expect(find.textContaining('Offline'), findsNothing);
    expect(
        find.text('Could not load campaigns from this device — showing '
            'the last saved list'),
        findsOneWidget);
    expect(find.text('Saved campaign'), findsOneWidget);
  });

  testWidgets('opens snapshot restore for the selected campaign',
      (tester) async {
    final storage = MemoryStorage();
    storage.values['campaign_list'] =
        '[{"id":"campaign-7","title":"Saved campaign"}]';
    await tester.pumpWidget(MaterialApp(
        home: ResumeCampaignPage(
      campaignStore: OfflineCampaignApi(),
      streamClient: RecoveryProvider(offline: true).client,
      cache: SecureStorageCacheStore(storage),
    )));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Restore snapshot'));
    await tester.pumpAndSettle();
    final page =
        tester.widget<SnapshotRestorePage>(find.byType(SnapshotRestorePage));
    expect(page.campaignId, 'campaign-7');
  });

  group('book', () {
    const page0 = Key('open-book-page-0');
    const page1 = Key('open-book-page-1');
    const footer = Key('open-book-footer');
    const actions = [
      'Import campaigns',
      'Export all campaigns',
      'Refresh campaigns',
    ];

    void useSize(WidgetTester tester, Size size) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }

    Finder on(Key key, Finder finder) =>
        find.descendant(of: find.byKey(key), matching: finder);

    testWidgets('a wide window shows the intro left, the campaigns right',
        (tester) async {
      useSize(tester, const Size(1280, 800));
      final storage = MemoryStorage();
      storage.values['campaign_list'] =
          '[{"id":"campaign","title":"Saved campaign"}]';
      await tester.pumpWidget(MaterialApp(
          home: ResumeCampaignPage(
        campaignStore: OfflineCampaignApi(),
        streamClient: RecoveryProvider(offline: true).client,
        cache: SecureStorageCacheStore(storage),
        porter: CampaignPorter(MemoryDatabase()),
      )));
      await tester.pumpAndSettle();

      expect(on(page0, find.text(_intro)), findsOneWidget);
      expect(on(page0, find.textContaining('showing the last saved list')),
          findsOneWidget);
      expect(on(page1, find.text('Saved campaign')), findsOneWidget);
      expect(find.byType(AppBar), findsNothing);
      expect(find.text('Resume campaign'), findsOneWidget);
      for (final action in actions) {
        expect(find.byTooltip(action), findsOneWidget, reason: action);
      }
    });

    testWidgets('the progress bar is in the footer while exporting',
        (tester) async {
      useSize(tester, const Size(1280, 800));
      final device = MemoryDatabase();
      await tester.runAsync(() => seedCampaign(device, 'c1'));
      final saving = Completer<bool>();
      await tester.pumpWidget(MaterialApp(
          home: ResumeCampaignPage(
        campaignStore: _ListedCampaigns(
            const [CampaignSummary(id: 'c1', title: 'Marsh Lights')]),
        streamClient: RecoveryProvider(offline: true).client,
        cache: SecureStorageCacheStore(MemoryStorage()),
        porter: CampaignPorter(device),
        saveBundle: (name, bytes) => saving.future,
      )));
      await tester.pumpAndSettle();
      expect(find.byKey(footer), findsNothing);

      await tester.tap(find.byTooltip('Export all campaigns'));
      await tester.pump();
      await tester.pump();

      expect(on(footer, find.byType(LinearProgressIndicator)), findsOneWidget);
      for (final action in actions) {
        expect(
            tester
                .widget<IconButton>(find
                    .ancestor(
                        of: find.byTooltip(action),
                        matching: find.byType(IconButton))
                    .first)
                .onPressed,
            isNull,
            reason: action);
      }

      saving.complete(true);
      await tester.pumpAndSettle();
      expect(find.byKey(footer), findsNothing);
      expect(find.text('Exported "Marsh Lights".'), findsOneWidget);
    });

    testWidgets('a phone at large text shows one page', (tester) async {
      useSize(tester, const Size(412, 915));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final database = MemoryDatabase();
      final titles = [
        for (var index = 1; index <= 8; index++)
          'The long road to the harbour of lights, part $index',
      ];
      await tester.pumpWidget(MaterialApp(
          theme: storybookTheme(),
          home: ResumeCampaignPage(
            campaignStore: _ListedCampaigns([
              for (final (index, title) in titles.indexed)
                CampaignSummary(id: 'c$index', title: title),
            ]),
            streamClient: RecoveryProvider(offline: true).client,
            cache: SecureStorageCacheStore(MemoryStorage()),
            porter: CampaignPorter(database),
            outlines:
                OutlineService(database: database, mode: ProviderMode.offline),
            journal: JournalService(database),
          )));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byKey(page1), findsNothing);
      final last = find.text(titles.last);
      await tester.scrollUntilVisible(last, 200,
          maxScrolls: 200,
          scrollable: on(page0, find.byType(Scrollable)).first);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final restore = find
          .descendant(
              of: find.ancestor(of: last, matching: find.byType(ListTile)),
              matching: find.byTooltip('Restore snapshot'))
          .first;
      await tester.scrollUntilVisible(restore, 100,
          maxScrolls: 200,
          scrollable: on(page0, find.byType(Scrollable)).first);
      await tester.pumpAndSettle();
      await tester.tap(restore);
      await tester.pumpAndSettle();
      final page =
          tester.widget<SnapshotRestorePage>(find.byType(SnapshotRestorePage));
      expect(page.campaignId, 'c7');
      expect(tester.takeException(), isNull);
    });

    testWidgets('the ribbon goes back', (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => ResumeCampaignPage(
                      campaignStore: OfflineCampaignApi(),
                      streamClient: RecoveryProvider(offline: true).client,
                      cache: SecureStorageCacheStore(MemoryStorage()),
                    ))),
            child: const Text('Open'),
          ),
        ),
      ));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.byType(ResumeCampaignPage), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(ResumeCampaignPage), findsNothing);
      expect(find.text('Open'), findsOneWidget);
    });
  });
}

const _intro = 'Choose a campaign to continue where you left off.';

/// A store that lists [campaigns], none with snapshots.
class _ListedCampaigns extends FakeCampaignStore {
  _ListedCampaigns(this.campaigns);

  final List<CampaignSummary> campaigns;

  @override
  Future<List<CampaignSummary>> listCampaigns() async => campaigns;

  @override
  Future<List<CampaignSnapshot>> listSnapshots(String campaignId) async => [];
}
