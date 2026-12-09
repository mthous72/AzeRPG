// Offline caches live in the database; secure storage only without one (#156).
import 'package:azerpg_client/screens/resume_campaign_page.dart';
import 'package:azerpg_client/services/campaign_api_client.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/app_storage.dart';
import 'support/fakes.dart';

class _ListedCampaigns extends CampaignApiClient {
  _ListedCampaigns() : super(baseUrl: 'http://test');

  @override
  Future<List<CampaignSummary>> listCampaigns() async =>
      const [CampaignSummary(id: 'c1', title: 'Ash Coast')];
}

void main() {
  useIsolatedAppStorage(perTest: true);

  test('with a database, cached values go to the database', () async {
    final database = await LocalDatabase.open();
    final storage = MemoryStorage();
    final cache =
        LocalCacheStore.forDevice(database: database, storage: storage);

    await cache.write('campaign_history_c1', '{}');

    expect(await database.getSetting<String>('campaign_history_c1'), '{}');
    expect(storage.values, isEmpty);
  });

  test('without a database, cached values go to secure storage', () async {
    final storage = MemoryStorage();
    final cache = LocalCacheStore.forDevice(storage: storage);

    await cache.write('campaign_list', '[]');

    expect(storage.values['campaign_list'], '[]');
    expect(await cache.read('campaign_list'), '[]');
  });

  group('CampaignListCache', () {
    test('remember puts the campaign first without duplicates', () async {
      final list = CampaignListCache(
          LocalCacheStore.forDevice(storage: MemoryStorage()));

      await list.remember(const CampaignSummary(id: 'a', title: 'First'));
      await list.remember(const CampaignSummary(id: 'b', title: 'Second'));
      await list.remember(const CampaignSummary(id: 'a', title: 'First'));

      expect((await list.load()).map((c) => c.id), ['a', 'b']);
    });

    test('an unreadable list loads as empty', () async {
      final storage = MemoryStorage()..values['campaign_list'] = 'not json';
      final list =
          CampaignListCache(LocalCacheStore.forDevice(storage: storage));

      expect(await list.load(), isEmpty);
    });
  });

  testWidgets('the resume page caches the list in the database',
      (tester) async {
    final database = (await tester.runAsync(LocalDatabase.open))!;
    final storage = MemoryStorage();

    await tester.pumpWidget(MaterialApp(
        home: ResumeCampaignPage(
      apiClient: _ListedCampaigns(),
      streamClient: RecoveryClient(),
      localDatabase: database,
      storage: storage,
    )));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();

    expect(find.text('Ash Coast'), findsOneWidget);
    final cached = await tester
        .runAsync(() => database.getSetting<String>(CampaignListCache.key));
    expect(cached, contains('Ash Coast'));
    expect(storage.values, isEmpty);
  });
}
