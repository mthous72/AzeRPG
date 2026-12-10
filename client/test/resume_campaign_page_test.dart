import 'package:azerpg_client/screens/resume_campaign_page.dart';
import 'package:azerpg_client/screens/snapshot_restore_page.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:azerpg_client/services/campaigns/campaign_store.dart';
import 'package:azerpg_client/services/local_cache.dart';

import 'support/fakes.dart';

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
}
