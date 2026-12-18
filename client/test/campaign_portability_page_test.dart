import 'dart:convert';
import 'dart:typed_data';

import 'package:azerpg_client/screens/resume_campaign_page.dart';
import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:azerpg_client/services/picked_file.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/campaign_row_menu.dart';

import 'package:material_ui/material_ui.dart';
import 'package:azerpg_client/services/campaigns/campaign_store.dart';
import 'package:azerpg_client/services/local_cache.dart';

import 'campaign_portability_test.dart' show seedCampaign;
import 'support/fakes.dart';
import 'support/memory_database.dart';

/// Lists the campaigns in [database], as the local store does.
class DatabaseCampaignApi extends FakeCampaignStore {
  DatabaseCampaignApi(this.database);
  final MemoryDatabase database;

  @override
  Future<List<CampaignSummary>> listCampaigns() async => [
    for (final row in await database.list('campaigns'))
      CampaignSummary.fromJson(row),
  ];
}

void main() {
  late MemoryDatabase device;
  late MemoryDatabase other;
  final saved = <(String, Uint8List)>[];
  PickedFile? picked;
  var saveAccepted = true;

  setUp(() async {
    device = MemoryDatabase();
    other = MemoryDatabase();
    saved.clear();
    picked = null;
    saveAccepted = true;
    await seedCampaign(device, 'c1');
  });

  PickedFile fileOf(Uint8List bytes) =>
      PickedFile(name: 'marsh.azerpg.json', size: bytes.length, bytes: bytes);

  Future<void> open(
    WidgetTester tester, {
    bool portable = true,
    int? maxBytes,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ResumeCampaignPage(
          campaignStore: DatabaseCampaignApi(device),
          play: PlayServices(
            streamClient: RecoveryProvider(offline: true).client,
            cache: SecureStorageCacheStore(MemoryStorage()),
          ),
          porter: portable ? CampaignPorter(device, maxBytes: maxBytes) : null,
          pickBundle: () async => picked,
          saveBundle: (name, bytes) async {
            saved.add((name, bytes));
            return saveAccepted;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('exports one campaign to the chosen file', (tester) async {
    await open(tester);

    await tapRowAction(tester, 'Marsh Lights', 'Export campaign');
    await tester.pumpAndSettle();

    final (name, bytes) = saved.single;
    expect(name, 'marsh-lights.azerpg.json');
    expect(CampaignBundle.decode(bytes).campaigns.single.turns.length, 2);
    expect(find.text('Exported "Marsh Lights".'), findsOneWidget);
  });

  testWidgets('exports every campaign, and says nothing when cancelled', (
    tester,
  ) async {
    await seedCampaign(device, 'c2', title: 'Second');
    saveAccepted = false;
    await open(tester);

    await tester.tap(find.byTooltip('Export all campaigns'));
    await tester.pumpAndSettle();

    expect(saved.single.$1, 'azerpg-campaigns.azerpg.json');
    expect(CampaignBundle.decode(saved.single.$2).campaigns.length, 2);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('says when older restore points stay on the device (#552)', (
    tester,
  ) async {
    await seedCampaign(
      device,
      'c3',
      turns: CampaignPorter.exportedSnapshots + 1,
      title: 'Long Road',
    );
    await open(tester);

    await tapRowAction(tester, 'Long Road', 'Export campaign');
    await tester.pumpAndSettle();

    expect(saved, hasLength(1));
    expect(
      find.text(
        'Exported "Long Road". '
        'Older restore points stay on this device.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('an export too large to import is not saved (#552)', (
    tester,
  ) async {
    await open(tester, maxBytes: 1000);

    await tapRowAction(tester, 'Marsh Lights', 'Export campaign');
    await tester.pumpAndSettle();

    expect(saved, isEmpty, reason: 'no file is written');
    expect(
      find.textContaining('This campaign is too large to export'),
      findsOneWidget,
    );
  });

  testWidgets('imports a campaign that is new to this device', (tester) async {
    await seedCampaign(other, 'c9', title: 'From the phone');
    picked = fileOf(await CampaignPorter(other).export(['c9']));
    await open(tester);

    await tester.tap(find.byTooltip('Import campaigns'));
    await tester.pumpAndSettle();

    expect(find.text('Imported "From the phone".'), findsOneWidget);
    expect(find.text('From the phone'), findsOneWidget, reason: 'listed');
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('asks what to do with a campaign already on the device', (
    tester,
  ) async {
    await seedCampaign(other, 'c1', turns: 3);
    picked = fileOf(await CampaignPorter(other).export(['c1']));
    await open(tester);

    await tester.tap(find.byTooltip('Import campaigns'));
    await tester.pumpAndSettle();

    expect(find.text('Campaigns already on this device'), findsOneWidget);
    expect(
      find.text('Adds 1 newer turn to the campaign on this device.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Replace'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Replaces the campaign on this device, and its 2 turns, '
        'with the imported one.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Import'));
    await tester.pumpAndSettle();

    expect(find.text('Imported "Marsh Lights".'), findsOneWidget);
    expect((await device.listCampaignItems('turns', 'c1')).length, 3);
  });

  testWidgets('offers no merge when the turns differ, and cancel changes '
      'nothing', (tester) async {
    await seedCampaign(other, 'c1', prefix: 'phone');
    picked = fileOf(await CampaignPorter(other).export(['c1']));
    await open(tester);
    final before = jsonEncode(device.tables);

    await tester.tap(find.byTooltip('Import campaigns'));
    await tester.pumpAndSettle();

    expect(find.text('Merge'), findsNothing);
    expect(
      find.text(
        'Merge is not available: the two copies have different '
        'turns.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(jsonEncode(device.tables), before);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('explains why a file cannot be imported', (tester) async {
    picked = fileOf(Uint8List.fromList(utf8.encode('{"format":"x"}')));
    await open(tester);

    await tester.tap(find.byTooltip('Import campaigns'));
    await tester.pumpAndSettle();

    expect(
      find.text('This file is not an AzeRPG campaign export.'),
      findsOneWidget,
    );
  });

  testWidgets('a failed import says nothing changed', (tester) async {
    await seedCampaign(other, 'c9');
    picked = fileOf(await CampaignPorter(other).export(['c9']));
    device.failNextChanges = true;
    await open(tester);

    await tester.tap(find.byTooltip('Import campaigns'));
    await tester.pumpAndSettle();

    expect(
      find.text('The import failed and nothing was changed. Try again.'),
      findsOneWidget,
    );
    expect(device.tables['campaigns']!.keys, ['c1']);
  });

  testWidgets('has no export or import when campaigns are not on the device', (
    tester,
  ) async {
    await open(tester, portable: false);

    expect(find.byTooltip('Import campaigns'), findsNothing);
    expect(find.byTooltip('Export all campaigns'), findsNothing);
    expect(find.byTooltip('Export Marsh Lights'), findsNothing);
  });
}
