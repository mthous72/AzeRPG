import 'package:azerpg_client/screens/resume_campaign_page.dart';
import 'package:azerpg_client/screens/snapshot_restore_page.dart';
import 'package:azerpg_client/services/campaign_api_client.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'conversation_page_test.dart' show MemoryStorage, RecoveryClient;

class OfflineCampaignApi extends CampaignApiClient {
  OfflineCampaignApi() : super(baseUrl: 'http://test');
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
        '{"messages":[{"text":"Saved narration","player":false}],"recap":"Earlier"}';
    await tester.pumpWidget(MaterialApp(
        home: ResumeCampaignPage(
      apiClient: OfflineCampaignApi(),
      streamClient: RecoveryClient(offline: true),
      storage: storage,
    )));
    await tester.pumpAndSettle();
    expect(find.text('Offline — showing saved campaigns'), findsOneWidget);
    await tester.tap(find.text('Saved campaign'));
    await tester.pumpAndSettle();
    expect(find.text('Saved narration'), findsOneWidget);
    expect(find.text('Recap: Earlier'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, false);
  });

  testWidgets('opens snapshot restore for the selected campaign',
      (tester) async {
    final storage = MemoryStorage();
    storage.values['campaign_list'] =
        '[{"id":"campaign-7","title":"Saved campaign"}]';
    await tester.pumpWidget(MaterialApp(
        home: ResumeCampaignPage(
      apiClient: OfflineCampaignApi(),
      streamClient: RecoveryClient(offline: true),
      storage: storage,
    )));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Restore snapshot'));
    await tester.pumpAndSettle();
    final page =
        tester.widget<SnapshotRestorePage>(find.byType(SnapshotRestorePage));
    expect(page.campaignId, 'campaign-7');
  });
}
