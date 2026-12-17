// An import reads only the rows its bundle names (#557): not every turn,
// snapshot and journal entry on the device. Of turns, snapshots and journal
// entries it reads only which campaign each of the bundle's IDs is used by.
import 'dart:typed_data';

import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:flutter_test/flutter_test.dart';

import 'campaign_portability_test.dart'
    show seedCampaign, seedEngineState, turn;
import 'support/app_storage.dart';
import 'support/memory_database.dart';

/// A [MemoryDatabase] that records what is read: each method, table and
/// argument, and every row it returns.
class _SpyDatabase extends MemoryDatabase {
  final reads = <String>[];
  final returned = <Map<String, dynamic>>[];

  void reset() {
    reads.clear();
    returned.clear();
    idLookups.clear();
  }

  @override
  Future<List<Map<String, dynamic>>> list(String table) async {
    reads.add('list $table');
    return (await super.list(table))..forEach(returned.add);
  }

  @override
  Future<Map<String, dynamic>?> get(String table, String id) async {
    reads.add('get $table $id');
    final row = await super.get(table, id);
    if (row != null) returned.add(row);
    return row;
  }

  @override
  Future<List<Map<String, dynamic>>> listCampaignItems(
    String table,
    String campaignId,
  ) async {
    reads.add('listCampaignItems $table $campaignId');
    return (await super.listCampaignItems(table, campaignId))
      ..forEach(returned.add);
  }

  @override
  Future<List<Map<String, dynamic>>> listCampaignFields(
    String table,
    String campaignId,
    List<String> fields,
  ) async {
    reads.add('listCampaignFields $table $campaignId');
    return (await super.listCampaignFields(table, campaignId, fields))
      ..forEach(returned.add);
  }

  @override
  Future<Map<String, String>> campaignIdsOf(
    String table,
    Iterable<String> ids,
  ) async {
    reads.add('campaignIdsOf $table');
    return super.campaignIdsOf(table, ids);
  }
}

/// How many other campaigns the device has in the scale tests.
const _otherCampaigns = 40;

void main() {
  late MemoryDatabase phone;
  late _SpyDatabase desktop;

  setUp(() async {
    phone = MemoryDatabase();
    desktop = _SpyDatabase();
    await seedCampaign(phone, 'c1', turns: 4);
    await seedEngineState(phone, 'c1', turns: 4);
  });

  /// Seeds [_otherCampaigns] campaigns with turns, snapshots, journal
  /// entries and other engine state on [db].
  Future<void> seedOthers(MemoryDatabase db) async {
    for (var i = 0; i < _otherCampaigns; i++) {
      await seedCampaign(db, 'other-$i', turns: 5, title: 'Other $i');
      await seedEngineState(db, 'other-$i', turns: 5);
    }
  }

  CampaignPorter porterOn(LocalDatabaseApi db) =>
      CampaignPorter(db, clock: () => DateTime.utc(2026, 12, 13, 12));

  Future<Uint8List> exportPhone() => porterOn(phone).export(['c1']);

  /// Plans [bytes] on [desktop], then applies it with [choice] while the
  /// spy records only what the import reads.
  Future<CampaignBundle> importToDesktop(
    Uint8List bytes, [
    ImportChoice? choice,
  ]) async {
    final porter = porterOn(desktop);
    final bundle = CampaignBundle.decode(bytes);
    final plan = await porter.plan(bundle);
    desktop.reset();
    await porter.apply(plan, choices: {if (choice != null) 'c1': choice});
    return bundle;
  }

  /// Checks that the import [desktop] recorded read nothing device-wide and
  /// no row of another campaign.
  void expectOnlyBundleRowsRead(CampaignBundle bundle) {
    final campaign = bundle.campaigns.single;
    final characterIds = {
      for (final character in campaign.characters) character['id'],
    };
    expect(
      desktop.reads.where((read) => read.startsWith('list')),
      isEmpty,
      reason: 'no table is listed: ${desktop.reads}',
    );
    for (final read in desktop.reads.where((r) => r.startsWith('get'))) {
      final [_, table, id] = read.split(' ');
      expect(
        table == 'characters' && characterIds.contains(id) ||
            table == 'campaigns' && id == 'c1',
        isTrue,
        reason: read,
      );
    }
    for (final row in desktop.returned) {
      expect(
        row['campaign_id'] == null || row['campaign_id'] == 'c1',
        isTrue,
        reason: 'a row of another campaign was read: ${row['id']}',
      );
    }
    final bundleIds = {
      'turns': {for (final t in campaign.turns) t['id']},
      'snapshots': {for (final s in campaign.snapshots) s['id']},
      EngineTables.journalEntries: {
        for (final e in campaign.engineState.journalEntries) e['id'],
      },
    };
    expect(desktop.idLookups, isNotEmpty);
    for (final lookup in desktop.idLookups) {
      expect(bundleIds.keys, contains(lookup.table));
      expect(
        bundleIds[lookup.table]!.containsAll(lookup.ids),
        isTrue,
        reason: 'only the bundle\'s IDs are looked up in ${lookup.table}',
      );
    }
  }

  group('an import reads no other campaign\'s rows (#557)', () {
    test('onto a device with many other campaigns', () async {
      await seedOthers(desktop);
      final bundle = await importToDesktop(await exportPhone());

      expectOnlyBundleRowsRead(bundle);
      expect(await desktop.listCampaignItems('turns', 'c1'), hasLength(4));
      expect(desktop.tables['campaigns'], hasLength(_otherCampaigns + 1));
    });

    test('merge', () async {
      await seedOthers(desktop);
      await seedCampaign(desktop, 'c1', turns: 2, title: 'Desktop title');
      final bundle = await importToDesktop(
        await exportPhone(),
        ImportChoice.merge,
      );

      expectOnlyBundleRowsRead(bundle);
      expect(desktop.reads, contains('get campaigns c1'));
      final turns = await desktop.listCampaignItems('turns', 'c1');
      expect(
        [for (final t in turns) t['id']],
        ['c1-t1', 'c1-t2', 'c1-t3', 'c1-t4'],
      );
      expect(desktop.tables['campaigns']!['c1']!['title'], 'Desktop title');
    });

    test('replace', () async {
      await seedOthers(desktop);
      await seedCampaign(desktop, 'c1', turns: 6, prefix: 'desk');
      final bundle = await importToDesktop(
        await exportPhone(),
        ImportChoice.replace,
      );

      expectOnlyBundleRowsRead(bundle);
      final turns = await desktop.listCampaignItems('turns', 'c1');
      expect(
        [for (final t in turns) t['id']],
        ['c1-t1', 'c1-t2', 'c1-t3', 'c1-t4'],
      );
    });

    test('keep both', () async {
      await seedOthers(desktop);
      await seedCampaign(desktop, 'c1', turns: 2);
      final bundle = await importToDesktop(
        await exportPhone(),
        ImportChoice.newCopy,
      );

      expectOnlyBundleRowsRead(bundle);
      final copy = desktop.tables['campaigns']!.values.singleWhere(
        (c) => c['title'] == 'Marsh Lights (imported)',
      );
      expect(
        await desktop.listCampaignItems('turns', copy['id']),
        hasLength(4),
      );
      expect(await desktop.listCampaignItems('turns', 'c1'), hasLength(2));
    });
  });

  group('the clash rules still hold (#557)', () {
    test('a turn, snapshot or journal entry ID another campaign uses gets a '
        'new one; the campaign\'s own IDs are kept', () async {
      await seedOthers(desktop);
      await seedCampaign(desktop, 'c1', turns: 2);
      final journalId =
          phone.tables[EngineTables.journalEntries]!.values.firstWhere(
                (e) => e['turn_id'] == 'c1-t3',
              )['id']
              as String;
      final clashes = {
        'turns': ('c1-t3', {...turn('other-0', 9), 'id': 'c1-t3'}),
        'snapshots': (
          'snapshot-c1-t4',
          {'id': 'snapshot-c1-t4', 'campaign_id': 'other-1', 'sequence': 9},
        ),
        EngineTables.journalEntries: (
          journalId,
          {'id': journalId, 'campaign_id': 'other-2', 'turn_id': 'x'},
        ),
      };
      for (final MapEntry(key: table, value: (id, row)) in clashes.entries) {
        await desktop.put(table, id, row);
      }

      await importToDesktop(await exportPhone(), ImportChoice.merge);

      for (final MapEntry(key: table, value: (id, row)) in clashes.entries) {
        expect(desktop.tables[table]![id], row, reason: 'untouched: $id');
      }
      final turns = await desktop.listCampaignItems('turns', 'c1');
      expect(
        [for (final t in turns) t['narration']],
        ['story 1', 'story 2', 'story 3', 'story 4'],
      );
      final ids = [for (final t in turns) t['id']];
      // The device's own turns, and the file's turn 4, keep their IDs.
      expect(ids.take(2), ['c1-t1', 'c1-t2']);
      expect(ids[2], isNot('c1-t3'));
      expect(ids[3], 'c1-t4');
      final snapshots = await desktop.listCampaignItems('snapshots', 'c1');
      expect([for (final s in snapshots) s['sequence']], [1, 2, 3, 4]);
      expect(snapshots[2]['id'], 'snapshot-c1-t3');
      expect(snapshots[3]['id'], isNot('snapshot-c1-t4'));
      final journal = await desktop.listCampaignItems(
        EngineTables.journalEntries,
        'c1',
      );
      final renamed = journal.singleWhere((e) => e['turn_id'] == ids[2]);
      expect(
        renamed['id'],
        isNot(journalId),
        reason: 'its turn is renamed in it too',
      );
    });

    test('replace keeps the campaign\'s own IDs', () async {
      await seedCampaign(desktop, 'c1', turns: 4);
      await seedEngineState(desktop, 'c1', turns: 4);

      await importToDesktop(await exportPhone(), ImportChoice.replace);

      expect(desktop.tables['turns']!.keys.toSet(), {
        for (var i = 1; i <= 4; i++) 'c1-t$i',
      });
      expect(
        desktop.tables[EngineTables.journalEntries]!.keys.toSet(),
        phone.tables[EngineTables.journalEntries]!.keys.toSet(),
      );
    });
  });

  group('a bundle of more than $maxIdsPerQuery turns (#557)', () {
    const turns = 2 * maxIdsPerQuery + 1;

    test('splits the IDs into batches', () {
      final ids = [for (var i = 0; i < turns; i++) 'id-$i', 'id-0'];
      expect(
        [for (final batch in idBatches(ids)) batch.length],
        [maxIdsPerQuery, maxIdsPerQuery, 1],
      );
      expect([...idBatches(ids).expand((batch) => batch)], [...ids.toSet()]);
      expect(idBatches(const []), isEmpty);
    });

    test('imports, looking up its IDs in batches', () async {
      await seedCampaign(phone, 'c1', turns: turns);
      await seedCampaign(desktop, 'other', turns: 0);
      // A clash in the last batch.
      final last = 'c1-t$turns';
      await desktop.put('turns', last, {...turn('other', 1), 'id': last});

      await importToDesktop(await exportPhone());

      expect(
        [
          for (final lookup in desktop.idLookups)
            if (lookup.table == 'turns') lookup.ids.length,
        ],
        [maxIdsPerQuery, maxIdsPerQuery, 1],
      );
      final imported = await desktop.listCampaignItems('turns', 'c1');
      expect(imported, hasLength(turns));
      expect(imported.last['id'], isNot(last));
      expect(desktop.tables['turns']![last]!['campaign_id'], 'other');
    });
  });

  group('local database (#557)', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    useIsolatedAppStorage(perTest: true, prefix: 'azerpg-import-reads');

    test(
      'campaignIdsOf reads each ID\'s campaign, in batches',
      () async {
        final database = await LocalDatabase.open();
        const count = 2 * maxIdsPerQuery + 1;
        await database.applyChanges(
          LocalChanges(
            rows: [
              for (var i = 1; i <= count; i++)
                (
                  table: 'turns',
                  id: 'c${i % 3}-t$i',
                  payload: {...turn('c${i % 3}', i), 'id': 'c${i % 3}-t$i'},
                ),
            ],
          ),
        );

        final owners = await database.campaignIdsOf('turns', [
          for (var i = 1; i <= count; i++) 'c${i % 3}-t$i',
          'missing',
        ]);

        expect(owners, hasLength(count));
        expect(owners['c1-t1'], 'c1');
        expect(owners['c${count % 3}-t$count'], 'c${count % 3}');
        expect(owners, isNot(contains('missing')));
        expect(await database.campaignIdsOf('turns', const []), isEmpty);
      },
      // About a thousand rows written and read back on the real database.
      timeout: const Timeout(Duration(minutes: 2)),
    );

    test(
      'imports a bundle of more than $maxIdsPerQuery turns',
      () async {
        const turns = 2 * maxIdsPerQuery + 1;
        await seedCampaign(phone, 'c1', turns: turns);
        final database = await LocalDatabase.open();
        final last = 'c1-t$turns';
        await database.put('turns', last, {...turn('other', 1), 'id': last});
        final porter = CampaignPorter(database);

        await porter.apply(
          await porter.plan(CampaignBundle.decode(await exportPhone())),
        );

        final imported = await database.listCampaignItems('turns', 'c1');
        expect(imported, hasLength(turns));
        expect(imported.first['id'], 'c1-t1');
        expect(imported.last['id'], isNot(last));
        expect((await database.get('turns', last))!['campaign_id'], 'other');
      },
      // About a thousand turns imported into the real database.
      timeout: const Timeout(Duration(minutes: 2)),
    );
  });
}
