// Offline caches live in the database; secure storage only without one (#156).
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_storage.dart';
import 'support/fakes.dart';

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
}
