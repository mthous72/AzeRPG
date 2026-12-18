// Deleting several campaigns at once (#786, #810): the service, with one
// safety copy that brings them all back, and the Continue page's selection.
import 'package:azerpg_client/screens/resume_campaign_page.dart';
import 'package:azerpg_client/services/campaigns/campaign_deleter.dart';
import 'package:azerpg_client/services/campaigns/campaign_store.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:azerpg_client/services/portable/safety_copies.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/campaign_row_menu.dart';

import 'package:material_ui/material_ui.dart';

import 'campaign_portability_test.dart' show seedCampaign;
import 'support/fakes.dart';
import 'support/memory_database.dart';

class _DeviceCampaigns extends FakeCampaignStore {
  _DeviceCampaigns(this.database);

  final MemoryDatabase database;

  @override
  Future<List<CampaignSummary>> listCampaigns() async => [
    for (final row in await database.list('campaigns'))
      CampaignSummary.fromJson(row),
  ];
}

void main() {
  late MemoryDatabase device;
  late SafetyCopies copies;

  setUp(() {
    device = MemoryDatabase();
    copies = SafetyCopies(device);
  });

  Future<void> seedThree() async {
    await seedCampaign(device, 'c1', title: 'Marsh Lights');
    await seedCampaign(device, 'c2', title: 'Ash Road');
    await seedCampaign(device, 'c3', title: 'Bell Tower');
  }

  Future<List<String>> campaignIds() async =>
      [for (final row in await device.list('campaigns')) row['id'] as String]
        ..sort();

  group('CampaignDeleter.deleteAll', () {
    test('deletes them all, and keeps the others', () async {
      await seedThree();

      await CampaignDeleter(device).deleteAll(['c1', 'c2']);

      expect(await campaignIds(), ['c3']);
      expect(await device.listCampaignItems('turns', 'c1'), isEmpty);
      expect(await device.listCampaignItems('turns', 'c2'), isEmpty);
      expect(await device.listCampaignItems('turns', 'c3'), isNotEmpty);
    });

    test('one safety copy holds every one, and brings them back', () async {
      await seedThree();
      final turns1 = await device.listCampaignItems('turns', 'c1');

      await CampaignDeleter(
        device,
        safetyCopies: copies,
      ).deleteAll(['c1', 'c2']);

      final [copy] = await copies.list();
      expect(copy.reason, SafetyCopyReason.delete);
      expect(copy.campaignIds, unorderedEquals(['c1', 'c2']));
      expect(copy.titles, unorderedEquals(['Marsh Lights', 'Ash Road']));

      await copies.bringBack(copy.id);
      expect(await campaignIds(), ['c1', 'c2', 'c3']);
      expect(await device.listCampaignItems('turns', 'c1'), turns1);
    });

    test('a failure deletes none, and keeps no copy', () async {
      await seedThree();
      device.failNextChanges = true;

      await expectLater(
        CampaignDeleter(device, safetyCopies: copies).deleteAll(['c1', 'c2']),
        throwsA(anything),
      );

      expect(await campaignIds(), ['c1', 'c2', 'c3']);
      expect(await copies.list(), isEmpty);
    });

    test('without a copy, none is kept', () async {
      await seedThree();
      await CampaignDeleter(
        device,
        safetyCopies: copies,
      ).deleteAll(['c1'], withoutCopy: true);
      expect(await campaignIds(), ['c2', 'c3']);
      expect(await copies.list(), isEmpty);
    });

    test('nothing, or a missing campaign, is fine', () async {
      await seedThree();
      final deleter = CampaignDeleter(device);
      await deleter.deleteAll(const []);
      await deleter.deleteAll(['gone']);
      expect(await campaignIds(), ['c1', 'c2', 'c3']);
    });
  });

  group('Continue page', () {
    Future<void> open(WidgetTester tester, {bool deleter = true}) async {
      tester.view
        ..physicalSize = const Size(1280, 1600)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.runAsync(seedThree);
      await tester.pumpWidget(
        MaterialApp(
          theme: storybookTheme(),
          home: ResumeCampaignPage(
            campaignStore: _DeviceCampaigns(device),
            play: PlayServices(
              streamClient: RecoveryProvider(offline: true).client,
              cache: SecureStorageCacheStore(MemoryStorage()),
            ),
            porter: CampaignPorter(device),
            deleter: deleter
                ? CampaignDeleter(device, safetyCopies: copies)
                : null,
            safetyCopies: copies,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> tapKey(WidgetTester tester, String key) async {
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
    }

    testWidgets('Select is hidden without a deleter', (tester) async {
      await open(tester, deleter: false);
      expect(find.byKey(const Key('campaigns-select')), findsNothing);
    });

    testWidgets('deletes the selected with one confirmation and says where '
        'the copies are', (tester) async {
      await open(tester);
      await tapKey(tester, 'campaigns-select');
      expect(find.text('0 selected'), findsOneWidget);
      // The row actions give way to checkboxes.
      expect(rowMenuButton('Marsh Lights'), findsNothing);

      await tapKey(tester, 'campaign-select-c1');
      await tapKey(tester, 'campaign-select-c2');
      await tapKey(tester, 'selection-delete');
      expect(find.text('Delete 2 campaigns?'), findsOneWidget);
      expect(
        find.textContaining('A safety copy is kept for 7 days'),
        findsOneWidget,
      );
      await tapKey(tester, 'selection-confirm');
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();

      expect(await tester.runAsync(campaignIds), ['c3']);
      expect(
        find.text(
          '2 campaigns deleted. Safety copies were kept for 7 '
          'days.',
        ),
        findsOneWidget,
      );
      expect(find.text('Safety copies'), findsOneWidget);
      expect(find.byKey(const Key('selection-count')), findsNothing);
      expect(find.text('Marsh Lights'), findsNothing);
      expect(find.text('Bell Tower'), findsOneWidget);
      expect((await tester.runAsync(copies.list))!, hasLength(1));
    });

    testWidgets('cancelling the confirmation deletes nothing', (tester) async {
      await open(tester);
      await tapKey(tester, 'campaigns-select');
      await tapKey(tester, 'campaign-select-c1');
      await tapKey(tester, 'selection-delete');
      await tester.tap(find.text('Cancel').last);
      await tester.pumpAndSettle();

      expect(await tester.runAsync(campaignIds), ['c1', 'c2', 'c3']);
      expect(find.text('1 selected'), findsOneWidget);
    });

    testWidgets('a failed delete keeps them and says so', (tester) async {
      await open(tester);
      device.failNextChanges = true;
      await tapKey(tester, 'campaigns-select');
      await tapKey(tester, 'selection-all');
      await tapKey(tester, 'selection-delete');
      await tapKey(tester, 'selection-confirm');
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Could not delete the campaigns. Nothing was changed. '
          'Try again.',
        ),
        findsOneWidget,
      );
      expect(await tester.runAsync(campaignIds), ['c1', 'c2', 'c3']);
    });

    testWidgets('a long press starts selecting, and Cancel leaves', (
      tester,
    ) async {
      await open(tester);
      await tester.longPress(find.text('Ash Road'));
      await tester.pumpAndSettle();
      expect(find.text('1 selected'), findsOneWidget);

      await tapKey(tester, 'selection-cancel');
      expect(find.byKey(const Key('selection-count')), findsNothing);
      expect(rowMenuButton('Ash Road'), findsOneWidget);
    });
  });
}
