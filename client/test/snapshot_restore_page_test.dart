import 'package:azerpg_client/screens/snapshot_restore_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:azerpg_client/services/campaigns/http_campaign_store.dart';

void main() {
  testWidgets('lists snapshots and requires confirmation before restore', (
    tester,
  ) async {
    var restoreCalls = 0;
    final client = HttpCampaignStore(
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
        home: SnapshotRestorePage(
            campaignId: 'campaign-1', campaignStore: client),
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
    expect(find.text('Restored to turn 3.'), findsOneWidget);
  });
  testWidgets('refreshes the list after a successful restore', (tester) async {
    var restored = false;
    final client = HttpCampaignStore(
      baseUrl: 'https://example.test',
      httpClient: MockClient((request) async {
        if (request.method == 'POST') {
          restored = true;
          return http.Response('{}', 200);
        }
        return http.Response(
          restored
              ? '[{"id":"s1","sequence":1,"created_at":"2026-12-07T12:00:00Z"}]'
              : '[{"id":"s1","sequence":1,"created_at":"2026-12-07T12:00:00Z"},'
                  '{"id":"s2","sequence":2,"created_at":"2026-12-07T12:05:00Z"}]',
          200,
        );
      }),
    );
    await tester.pumpWidget(MaterialApp(
      home:
          SnapshotRestorePage(campaignId: 'campaign-1', campaignStore: client),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Turn 2'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Restore').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Restore').last);
    await tester.pumpAndSettle();

    expect(find.text('Restored to turn 1.'), findsOneWidget);
    expect(find.text('Turn 2'), findsNothing);
  });

  testWidgets('shows readable errors for API and non-API failures',
      (tester) async {
    final client = HttpCampaignStore(
      baseUrl: 'https://example.test',
      httpClient: MockClient((request) async {
        if (request.method == 'POST') {
          throw http.ClientException('socket closed');
        }
        return http.Response(
          '[{"id":"s1","sequence":1,"created_at":"2026-12-07T12:00:00Z"}]',
          200,
        );
      }),
    );
    await tester.pumpWidget(MaterialApp(
      home:
          SnapshotRestorePage(campaignId: 'campaign-1', campaignStore: client),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Restore').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Restore').last);
    await tester.pumpAndSettle();

    expect(find.text('Restore failed: Unable to reach the campaign server'),
        findsOneWidget);
    expect(find.textContaining('socket closed'), findsNothing);

    final failingList = HttpCampaignStore(
      baseUrl: 'https://example.test',
      httpClient: MockClient(
        (_) async => http.Response('{"detail":"campaign not found"}', 404),
      ),
    );
    // Start a fresh page so its initState loads the failing list.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(MaterialApp(
      home: SnapshotRestorePage(
        campaignId: 'campaign-2',
        campaignStore: failingList,
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.textContaining('Unable to load snapshots:'), findsOneWidget);
    expect(find.textContaining('Instance of'), findsNothing);
  });
}
