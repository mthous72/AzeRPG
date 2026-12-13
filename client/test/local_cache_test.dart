// Offline caches live in the database; secure storage only without one (#156).
import 'package:azerpg_client/screens/resume_campaign_page.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:azerpg_client/services/campaigns/campaign_store.dart';

import 'support/app_storage.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';

class _ListedCampaigns extends FakeCampaignStore {
  _ListedCampaigns();

  @override
  Future<List<CampaignSummary>> listCampaigns() async =>
      const [CampaignSummary(id: 'c1', title: 'Ash Coast')];
}

void main() {
  useIsolatedAppStorage(perTest: true);

  test('with a database, cached values go to the database', () async {
    final database = await LocalDatabase.open();
    final storage = MemoryStorage();
    final cache = LocalCacheStore.forDevice(database: database);

    await cache.write('campaign_history_c1', '{}');

    expect(await database.getSetting<String>('campaign_history_c1'), '{}');
    expect(storage.values, isEmpty);
  });

  test('without a database, cached values go to secure storage', () async {
    final storage = MemoryStorage();
    final cache = SecureStorageCacheStore(storage);

    await cache.write('campaign_list', '[]');

    expect(storage.values['campaign_list'], '[]');
    expect(await cache.read('campaign_list'), '[]');
  });

  group('CampaignListCache', () {
    test('remember puts the campaign first without duplicates', () async {
      final list = CampaignListCache(SecureStorageCacheStore(MemoryStorage()));

      await list.remember(const CampaignSummary(id: 'a', title: 'First'));
      await list.remember(const CampaignSummary(id: 'b', title: 'Second'));
      await list.remember(const CampaignSummary(id: 'a', title: 'First'));

      expect((await list.load()).map((c) => c.id), ['a', 'b']);
    });

    test('an unreadable list loads as empty', () async {
      final storage = MemoryStorage()..values['campaign_list'] = 'not json';
      final list = CampaignListCache(SecureStorageCacheStore(storage));

      expect(await list.load(), isEmpty);
    });

    test('forget removes only the given campaign', () async {
      final list = CampaignListCache(SecureStorageCacheStore(MemoryStorage()));

      await list.forget('a');
      expect(await list.load(), isEmpty);

      await list.remember(const CampaignSummary(id: 'b', title: 'Second'));
      await list.remember(const CampaignSummary(id: 'a', title: 'First'));
      await list.forget('a');

      expect((await list.load()).map((c) => c.id), ['b']);
    });
  });

  // The page writes through a DatabaseCacheStore; that store's writes to the
  // real database are covered by the first test. Kept in memory (#617): the
  // page waited for sqflite's own isolate, which runs in real time, so the
  // test let 200 ms of real time pass and hoped the write had finished. On a
  // loaded machine it had not, the page's spinner kept running, and
  // pumpAndSettle timed out.
  testWidgets('the resume page caches the list in the database',
      (tester) async {
    final database = MemoryDatabase();
    final storage = MemoryStorage();

    await tester.pumpWidget(MaterialApp(
        home: ResumeCampaignPage(
      campaignStore: _ListedCampaigns(),
      streamClient: RecoveryProvider().client,
      cache: DatabaseCacheStore(database),
    )));
    await tester.pumpAndSettle();

    expect(find.text('Ash Coast'), findsOneWidget);
    expect(await database.getSetting<String>(CampaignListCache.key),
        contains('Ash Coast'));
    expect(storage.values, isEmpty);
  });
}
