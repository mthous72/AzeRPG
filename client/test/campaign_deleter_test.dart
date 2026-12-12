// Deleting a campaign removes all of it, or, when that fails, none of it
// (#413). Every test runs against the device database and against the test
// double, so the two cannot drift apart.
import 'package:azerpg_client/services/campaigns/campaign_deleter.dart';
import 'package:azerpg_client/services/conversation/conversation_cache.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/campaigns/default_models_service.dart';
import 'package:azerpg_client/services/settings/director_mode_store.dart';
import 'package:flutter_test/flutter_test.dart';

import 'campaign_portability_test.dart' show seedCampaign, seedEngineState;
import 'support/app_storage.dart';
import 'support/memory_database.dart';

const _campaignTables = ['turns', 'snapshots', 'recaps', ...EngineTables.all];

List<String> _settingKeys(String id) => [
      ConversationCache.historyKey(id),
      ConversationCache.pendingKey(id),
      DirectorModeStore.key(id),
      DefaultModelsService.dismissedKey(id),
    ];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  useIsolatedAppStorage(perTest: true, prefix: 'azerpg-campaign-deleter');

  final databases = <String, Future<LocalDatabaseApi> Function()>{
    'device database': LocalDatabase.open,
    'test double': () async => MemoryDatabase(),
  };

  for (final MapEntry(key: name, value: open) in databases.entries) {
    group(name, () {
      late LocalDatabaseApi database;
      late CampaignDeleter deleter;

      Future<void> seed(String id) async {
        await seedCampaign(database, id, title: 'Campaign $id');
        await seedEngineState(database, id);
        await database.putSetting(ConversationCache.historyKey(id), '[]');
        await database.putSetting(ConversationCache.pendingKey(id), '{}');
        await database.putSetting(DirectorModeStore.key(id), true);
        await database.putSetting(
            DefaultModelsService.dismissedKey(id), '{"provider":"xai"}');
      }

      /// Expects every row and setting of campaign [id] to be stored.
      Future<void> expectIntact(String id) async {
        expect(await database.get('campaigns', id), isNotNull);
        for (final table in _campaignTables) {
          expect(await database.listCampaignItems(table, id), isNotEmpty,
              reason: '$table of $id');
        }
        for (final key in _settingKeys(id)) {
          expect(await database.getSetting<Object>(key), isNotNull,
              reason: key);
        }
      }

      setUp(() async {
        database = await open();
        deleter = CampaignDeleter(database);
        await seed('c1');
        await seed('c2');
      });
      tearDown(() => database.close());

      test('deletes every row of the campaign and keeps the other', () async {
        await expectIntact('c1');

        await deleter.delete('c1');

        expect(await database.get('campaigns', 'c1'), isNull);
        for (final table in _campaignTables) {
          expect(await database.listCampaignItems(table, 'c1'), isEmpty,
              reason: table);
        }
        for (final key in _settingKeys('c1')) {
          expect(await database.getSetting<Object>(key), isNull, reason: key);
        }
        await expectIntact('c2');
        for (final id in ['c1-pc', 'c1-npc', 'c2-pc', 'c2-npc']) {
          expect(await database.get('characters', id), isNotNull, reason: id);
        }
      });

      if (name == 'test double') {
        test('a failed delete changes nothing', () async {
          (database as MemoryDatabase).failNextChanges = true;

          await expectLater(deleter.delete('c1'), throwsA(anything));

          await expectIntact('c1');
        });
      } else {
        // The deleter cannot be made to fail on the device database, so the
        // same changes are applied with one that fails at the end.
        test('a failed delete changes nothing', () async {
          final changes = CampaignDeleter.changesFor('c1');
          await expectLater(
            database.applyChanges(LocalChanges(
              clearedCampaigns: changes.clearedCampaigns,
              deletedRows: changes.deletedRows,
              deletedSettings: changes.deletedSettings,
              rows: [
                (table: 'no_such_table', id: 'x', payload: const {'id': 'x'}),
              ],
            )),
            throwsA(anything),
          );

          await expectIntact('c1');
        });
      }

      test('deleted settings are removed before settings are saved', () async {
        await database.applyChanges(
            const LocalChanges(deletedSettings: {'k'}, settings: {'k': 'v'}));
        expect(await database.getSetting<String>('k'), 'v');

        await database
            .applyChanges(const LocalChanges(deletedSettings: {'missing'}));
        expect(await database.getSetting<Object>('missing'), isNull);
      });
    });
  }
}
