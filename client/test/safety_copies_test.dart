// Safety copies (#562): before a delete, a snapshot restore or a Replace
// import, a copy of the campaign is kept on this device for a week, and
// Bring back puts it back as it was. Every test runs against the device
// database and against the test double.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart'
    show ContentLimits, EngineRules;
import 'package:azerpg_client/services/campaigns/campaign_deleter.dart';
import 'package:azerpg_client/services/engine_campaign.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:azerpg_client/services/portable/safety_copies.dart';
import 'package:azerpg_client/services/settings/default_engine_rules_store.dart';
import 'package:azerpg_client/services/settings/default_house_rules_store.dart';
import 'package:azerpg_client/services/settings/explicit_mode_store.dart';
import 'package:flutter_test/flutter_test.dart';

import 'campaign_portability_test.dart'
    show engineStateOf, seedCampaign, seedEngineState, turn;
import 'support/app_storage.dart';
import 'support/memory_database.dart';

/// Everything of campaign [id] a copy must bring back, as JSON.
Future<String> everything(LocalDatabaseApi db, String id) async {
  final rows = <String, Object?>{
    'campaign': await db.get('campaigns', id),
    for (final table in ['turns', 'snapshots', 'recaps'])
      table: await db.listCampaignItems(table, id)
        ..sort((a, b) => '${a['id']}'.compareTo('${b['id']}')),
    'engine': await engineStateOf(db, id, pc: '$id-pc', npc: '$id-npc'),
    'start': await db.getSetting<Object>(CampaignStartState.key(id)),
  };
  return canonicalJson(rows);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  useIsolatedAppStorage(perTest: true, prefix: 'azerpg-safety-copies');

  final databases = <String, Future<LocalDatabaseApi> Function()>{
    'device database': LocalDatabase.open,
    'test double': () async => MemoryDatabase(),
  };

  for (final MapEntry(key: name, value: open) in databases.entries) {
    group(name, () {
      late LocalDatabaseApi database;
      late DateTime now;
      late SafetyCopies copies;
      late CampaignDeleter deleter;

      setUp(() async {
        database = await open();
        now = DateTime.utc(2026, 12, 13, 12);
        var next = 0;
        copies = SafetyCopies(
          database,
          clock: () => now,
          newId: () => 'copy-${++next}',
        );
        deleter = CampaignDeleter(database, safetyCopies: copies);
        // A campaign with every per-campaign setting of the 2026-12-13
        // features, and its state from before its first turn (#546).
        await seedCampaign(database, 'c1', turns: 30, title: 'Marsh Lights');
        await seedEngineState(database, 'c1', turns: 30);
        final row = (await database.get('campaigns', 'c1'))!;
        await database.put('campaigns', 'c1', {
          ...row,
          houseRulesKey: 'Crits explode.',
          engineRulesKey: const EngineRules(armorStealthDisadvantage: false)
              .toJson(),
          relationshipStartKey: 'warming',
          contentLimitsKey: const ContentLimits(explicitMode: true).toJson(),
        });
        await database.putSetting(ExplicitModeStore.key, true);
        await database.putSetting(CampaignStartState.key('c1'), {
          'turn_id': 'c1-t1',
          'state': <String, dynamic>{},
        });
        await database.putSetting(DefaultHouseRulesStore.key, 'No pets.');
        await database.putSetting(
          DefaultEngineRulesStore.key,
          const EngineRules(dcAdjustment: 2).toJson(),
        );
        await seedCampaign(database, 'c2', title: 'Ash Road');
      });
      tearDown(() => database.close());

      test('a deleted campaign is brought back as it was', () async {
        final before = await everything(database, 'c1');

        await deleter.delete('c1');
        expect(await database.get('campaigns', 'c1'), isNull);
        final [copy] = await copies.list();
        expect(copy.reason, SafetyCopyReason.delete);
        expect(copy.titles, ['Marsh Lights']);
        expect(copy.turns, 30);

        await copies.bringBack(copy.id);

        expect(await everything(database, 'c1'), before);
        // Every restore point, not only an export's latest 25.
        expect(
          await database.listCampaignItems('snapshots', 'c1'),
          hasLength(30),
        );
        expect(await copies.list(), isEmpty);
        expect(
          await database.getSetting<Object>(SafetyCopies.copyKey('copy-1')),
          isNull,
        );
      });

      if (name == 'test double') {
        test('a failed delete keeps no copy and changes nothing', () async {
          (database as MemoryDatabase).failNextChanges = true;
          await expectLater(deleter.delete('c1'), throwsA(anything));

          expect(await database.get('campaigns', 'c1'), isNotNull);
          expect(await copies.list(), isEmpty);
        });
      }

      test(
        'a campaign that cannot be copied is not deleted unless asked',
        () async {
          await database.applyChanges(
            const LocalChanges(
              deletedRows: [(table: 'characters', id: 'c1-npc')],
            ),
          );

          await expectLater(
            deleter.delete('c1'),
            throwsA(isA<SafetyCopyException>()),
          );
          expect(await database.get('campaigns', 'c1'), isNotNull);

          await deleter.delete('c1', withoutCopy: true);
          expect(await database.get('campaigns', 'c1'), isNull);
          expect(await copies.list(), isEmpty);
        },
      );

      test('a snapshot restore can be undone with its copy', () async {
        final before = await everything(database, 'c1');

        await copies.keep(['c1'], SafetyCopyReason.restore);
        await database.restoreCampaignTo('c1', 5);
        expect(await database.listCampaignItems('turns', 'c1'), hasLength(5));
        final restored = await everything(database, 'c1');

        final [copy] = await copies.list();
        await copies.bringBack(copy.id);

        expect(await everything(database, 'c1'), before);
        // Bringing it back replaced the restored campaign, so that was
        // copied first.
        final [undo] = await copies.list();
        expect(undo.reason, SafetyCopyReason.bringBack);
        await copies.bringBack(undo.id);
        expect(await everything(database, 'c1'), restored);
      });

      test('an import copies only the campaigns it replaces', () async {
        final porter = CampaignPorter(database);
        final file = CampaignBundle.decode(await porter.export(['c1', 'c2']));
        // The device's copy of c2 has gone on since the file was made.
        await database.put('turns', 'c2-t3', turn('c2', 3));
        final plan = await porter.plan(file);
        final before = await everything(database, 'c2');

        expect(
          await copies.keepBeforeImport(plan, const {
            'c1': ImportChoice.merge,
            'c2': ImportChoice.newCopy,
          }),
          isFalse,
        );
        expect(await copies.list(), isEmpty);

        final choices = {'c2': ImportChoice.replace};
        expect(await copies.keepBeforeImport(plan, choices), isTrue);
        await porter.apply(plan, choices: choices);
        expect(await database.get('turns', 'c2-t3'), isNull);

        final [copy] = await copies.list();
        expect(copy.reason, SafetyCopyReason.replace);
        expect(copy.campaignIds, ['c2']);
        await copies.bringBack(copy.id);
        expect(await everything(database, 'c2'), before);
      });

      test(
        'copies older than a week, or past the limit, are dropped',
        () async {
          for (var i = 0; i < SafetyCopies.maxCopies + 2; i++) {
            await copies.keep(['c2'], SafetyCopyReason.restore);
            now = now.add(const Duration(hours: 1));
          }
          final kept = await copies.list();
          expect(kept, hasLength(SafetyCopies.maxCopies));
          // Newest first; the two oldest went, with their data.
          expect(kept.first.id, 'copy-${SafetyCopies.maxCopies + 2}');
          expect(kept.last.id, 'copy-3');
          for (final id in ['copy-1', 'copy-2']) {
            expect(
              await database.getSetting<Object>(SafetyCopies.copyKey(id)),
              isNull,
            );
          }

          now = now.add(SafetyCopies.keepFor);
          expect(await copies.list(), isEmpty);
          expect(
            await database.getSetting<Object>(SafetyCopies.copyKey('copy-3')),
            isNull,
          );
        },
      );

      test(
        'copies never leave the device: not in an export or a backup',
        () async {
          await copies.keep(['c1'], SafetyCopyReason.restore);
          final porter = CampaignPorter(database);
          for (final bytes in [
            await porter.export(['c1', 'c2']),
            (await porter.backupFile()).bytes,
          ]) {
            final text = utf8.decode(bytes);
            expect(text, isNot(contains(SafetyCopies.indexKey)));
            expect(text, isNot(contains('safety_copy_')));
          }
        },
      );
    });
  }
}
