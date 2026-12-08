import 'package:azerpg_client/screens/snapshot_restore_page.dart';
import 'package:azerpg_client/services/campaign_api_client.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('lists snapshots and requires confirmation before restore', (
    tester,
  ) async {
    var restoreCalls = 0;
    final client = CampaignApiClient(
      baseUrl: 'https://example.test',
      httpClient: MockClient((request) async {
        if (request.method == 'GET') {
          return http.Response(
            '[{"id":"snapshot-1","sequence":3,"created_at":"2026-12-07T12:00:00Z"}]',
            200,
          );
        }
        restoreCalls += 1;
        return http.Response('{}', 200);
      }),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: SnapshotRestorePage(campaignId: 'campaign-1', apiClient: client),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Turn 3'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Restore').first);
    await tester.pumpAndSettle();
    expect(find.text('Restore snapshot?'), findsOneWidget);
    expect(restoreCalls, 0);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(restoreCalls, 0);
    await tester.tap(find.widgetWithText(FilledButton, 'Restore').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Restore').last);
    await tester.pumpAndSettle();
    expect(restoreCalls, 1);
    expect(find.text('Snapshot restored successfully.'), findsOneWidget);
  });
}
