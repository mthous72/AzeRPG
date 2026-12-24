// Deleting a campaign removes all of it, or, when that fails, none of it
// (#413). Every test runs against the device database and against the test
// double, so the two cannot drift apart.
import 'package:azerpg_client/services/campaign_setting_keys.dart';
import 'package:azerpg_client/services/campaigns/campaign_deleter.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/speech/clip_cache.dart';
import 'package:azerpg_client/services/speech/wav_clip.dart';
import 'package:flutter_test/flutter_test.dart';

import 'campaign_portability_test.dart' show seedCampaign, seedEngineState;
import 'support/app_storage.dart';
import 'support/fake_clips.dart';
import 'support/memory_database.dart';
import 'support/wav_fixtures.dart';

const _campaignTables = ['turns', 'snapshots', 'recaps', ...EngineTables.all];

List<String> _settingKeys(String id) => [
  for (final key in CampaignSettingKeys.all) key.of(id),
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
        for (final key in _settingKeys(id)) {
          await database.putSetting(key, '{"seeded":"$key"}');
        }
      }

      /// Expects every row and setting of campaign [id] to be stored.
      Future<void> expectIntact(String id) async {
        expect(await database.get('campaigns', id), isNotNull);
        for (final table in _campaignTables) {
          expect(
            await database.listCampaignItems(table, id),
            isNotEmpty,
            reason: '$table of $id',
          );
        }
        for (final key in _settingKeys(id)) {
          expect(
            await database.getSetting<Object>(key),
            isNotNull,
            reason: key,
          );
        }
      }

      setUp(() async {
        database = await open();
        deleter = CampaignDeleter(database);
        await seed('c1');
        await seed('c2');
      });
      tearDown(() => database.close());

      test(
        'drops what else is kept for the deleted campaign (#1088)',
        () async {
          final forgotten = <String>[];
          await CampaignDeleter(
            database,
            forget: (id) async => forgotten.add(id),
          ).delete('c1');
          expect(forgotten, ['c1']);
        },
      );

      test('deletes every row of the campaign and keeps the other', () async {
        await expectIntact('c1');

        await deleter.delete('c1');

        expect(await database.get('campaigns', 'c1'), isNull);
        for (final table in _campaignTables) {
          expect(
            await database.listCampaignItems(table, 'c1'),
            isEmpty,
            reason: table,
          );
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
            database.applyChanges(
              LocalChanges(
                clearedCampaigns: changes.clearedCampaigns,
                deletedRows: changes.deletedRows,
                deletedSettings: changes.deletedSettings,
                rows: [
                  (table: 'no_such_table', id: 'x', payload: const {'id': 'x'}),
                ],
              ),
            ),
            throwsA(anything),
          );

          await expectIntact('c1');
        });
      }

      group('spoken clips (#813)', () {
        late ClipCache cache;
        ClipKey key(String campaign, {String profile = 'kokoro'}) => ClipKey(
          campaignId: campaign,
          text: 'Hello.',
          profileId: profile,
          profileRevision: 1,
          model: 'm',
          voice: 'v',
          settings: const {},
          format: ClipFormat.wav,
        );
        final clip = validateClip(kokoroWav(), ClipFormat.wav);

        setUp(() async {
          cache = ClipCache(root: () async => 'root', files: MemoryClipFiles());
          deleter = CampaignDeleter(database, clipCache: cache);
          await cache.put(key('c1'), clip);
          await cache.put(key('c2'), clip);
          await seed('c3');
          await cache.put(key('c3'), clip);
        });

        test('deleting a campaign purges its clips only', () async {
          await deleter.delete('c1');
          expect(await cache.lookup(key('c1')), isNull);
          expect(await cache.lookup(key('c2')), isNotNull);
        });

        test('cloud voice clips go with their campaign (#770)', () async {
          for (final profile in ['gemini', 'elevenlabs']) {
            await cache.put(key('c1', profile: profile), clip);
            await cache.put(key('c2', profile: profile), clip);
          }
          await deleter.delete('c1');
          for (final profile in ['gemini', 'elevenlabs']) {
            expect(await cache.lookup(key('c1', profile: profile)), isNull);
            expect(await cache.lookup(key('c2', profile: profile)), isNotNull);
          }
        });

        test('deleting several purges each one\'s clips', () async {
          await deleter.deleteAll(['c1', 'c3']);
          expect(await cache.lookup(key('c1')), isNull);
          expect(await cache.lookup(key('c3')), isNull);
          expect(await cache.lookup(key('c2')), isNotNull);
        });

        if (name == 'test double') {
          test('a failed delete keeps the clips', () async {
            (database as MemoryDatabase).failNextChanges = true;
            await expectLater(deleter.delete('c1'), throwsA(anything));
            expect(await cache.lookup(key('c1')), isNotNull);
          });
        }
      });

      test('deleted settings are removed before settings are saved', () async {
        await database.applyChanges(
          const LocalChanges(deletedSettings: {'k'}, settings: {'k': 'v'}),
        );
        expect(await database.getSetting<String>('k'), 'v');

        await database.applyChanges(
          const LocalChanges(deletedSettings: {'missing'}),
        );
        expect(await database.getSetting<Object>('missing'), isNull);
      });
    });
  }
}
