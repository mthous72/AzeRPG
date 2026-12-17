import 'package:azerpg_client/services/local_database_io.dart' as native;
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/local_recap.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';

import 'support/app_storage.dart';
import 'support/campaign_rows.dart';
import 'support/turn_stream.dart';

Map<String, dynamic> _turn(int sequence, String input, String narration) => {
  'id': 't$sequence',
  'campaign_id': 'c',
  'sequence': sequence,
  'player_input': input,
  'narration': narration,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Documents and app-support are the same folder, so no move happens.
  final storage = useIsolatedAppStorage(perTest: true, prefix: 'azerpg-recaps');

  /// The schema version stored in the database file, read through a
  /// separate connection.
  Future<int> userVersion() async {
    sqfliteFfiInit();
    // Not the shared instance: closing it must leave the app's connection open.
    final db = await databaseFactoryFfi.openDatabase(
      storage.databasePath,
      options: OpenDatabaseOptions(singleInstance: false, readOnly: true),
    );
    try {
      final rows = await db.rawQuery('PRAGMA user_version');
      return rows.single.values.single! as int;
    } finally {
      await db.close();
    }
  }

  TurnStreamClient offlineClient(LocalDatabase database, {int seed = 7}) =>
      TurnStreamClient(
        mode: ProviderMode.offline,
        localDatabase: database,
        offlineSeed: seed,
      );

  Future<void> play(TurnStreamClient client, String campaignId, String input) =>
      client.streamTurn(campaignId: campaignId, playerInput: input).toList();

  group('schema', () {
    test(
      'a fresh database is at the current version with a recaps table',
      () async {
        final database = await LocalDatabase.open();

        expect(await userVersion(), native.LocalDatabase.schemaVersion);
        await LocalRecapRepository(database)
            .save('c', const StoredRecap(summary: 'S', throughSequence: 1));
        expect((await LocalRecapRepository(database).read('c'))?.summary, 'S');
      },
    );

    test(
      'upgrading a version 2 database keeps its data and adds recaps',
      () async {
        sqfliteFfiInit();
        final v2 = await databaseFactoryFfi.openDatabase(
          storage.databasePath,
          options: OpenDatabaseOptions(
            version: 2,
            onCreate: (db, _) async {
              for (final table in ['characters', 'campaigns']) {
                await db.execute(
                  'CREATE TABLE $table (id TEXT PRIMARY KEY, '
                  'payload TEXT NOT NULL, updated_at TEXT NOT NULL)',
                );
              }
              for (final table in ['turns', 'snapshots']) {
                await db.execute(
                  'CREATE TABLE $table (id TEXT PRIMARY KEY, '
                  'campaign_id TEXT NOT NULL, payload TEXT NOT NULL, '
                  'updated_at TEXT NOT NULL)',
                );
              }
              await db.execute(
                'CREATE TABLE settings (key TEXT PRIMARY KEY, '
                'value TEXT NOT NULL, updated_at TEXT NOT NULL)',
              );
              await db.execute(
                'CREATE TABLE schema_meta (key TEXT PRIMARY '
                'KEY, value TEXT NOT NULL)',
              );
            },
          ),
        );
        await v2.insert('turns', {
          'id': 't1',
          'campaign_id': 'c',
          'payload':
              '{"id":"t1","campaign_id":"c","sequence":1,'
              '"player_input":"look","narration":"A quiet road."}',
          'updated_at': '2026-12-01T00:00:00Z',
        });
        await v2.close();

        final database = await LocalDatabase.open();

        expect(await userVersion(), native.LocalDatabase.schemaVersion);
        final turns = await LocalTurnRepository(database).listForCampaign('c');
        expect(turns.single['narration'], 'A quiet road.');
        // The first request builds the recap from the old turns and stores it.
        final recap = await offlineClient(database).loadRecap('c');
        expect(recap, contains('"look"'));
        expect(
          (await LocalRecapRepository(database).read('c'))?.throughSequence,
          1,
        );
      },
    );
  });

  test('recaps persist across a restart', () async {
    var database = await LocalDatabase.open();
    await saveCampaignRows(database, 'c');
    var client = offlineClient(database);
    for (final action in ['look around', 'walk north', 'open the gate']) {
      await play(client, 'c', action);
    }
    final before = await client.loadRecap('c');
    await database.close();

    database = await LocalDatabase.open();
    final stored = await LocalRecapRepository(database).read('c');
    expect(stored?.summary, before);
    expect(stored?.throughSequence, 3);
    client = offlineClient(database);
    expect(await client.loadRecap('c'), before);
  });

  test('offline recaps summarize the turns and match for one seed', () async {
    final database = await LocalDatabase.open();
    Future<String> playCampaign(String id) async {
      await saveCampaignRows(database, id);
      final client = offlineClient(database, seed: 11);
      for (final action in ['look around', 'walk north', 'open the gate']) {
        await play(client, id, action);
      }
      return client.loadRecap(id);
    }

    final first = await playCampaign('a');
    final second = await playCampaign('b');

    expect(first, startsWith('Offline recap: 3 turns recorded.'));
    expect(first, contains('"look around"'));
    expect(first, contains('Along the way: "walk north".'));
    expect(first, contains('Most recently: "open the gate"'));
    expect(second, first);
  });

  test(
    'restoring a snapshot replaces the recap of the removed turns',
    () async {
      final database = await LocalDatabase.open();
      await saveCampaignRows(database, 'c');
      final client = offlineClient(database);
      await play(client, 'c', 'look around');
      await play(client, 'c', 'walk north');
      final api = LocalCampaignStore.fromDatabase(database);
      final first = (await api.listSnapshots('c'))
          .singleWhere((snapshot) => snapshot.sequence == 1);

      await api.restoreSnapshot(campaignId: 'c', snapshotId: first.id);

      expect(await LocalRecapRepository(database).read('c'), isNull);
      final recap = await client.loadRecap('c');
      expect(recap, startsWith('Offline recap: 1 turn recorded.'));
      expect(recap, isNot(contains('walk north')));
    },
  );

  group('LocalRecap.build', () {
    test('describes an empty campaign', () {
      expect(LocalRecap.build(const [], label: 'Recap'), LocalRecap.empty);
    });

    test('summarizes a single turn', () {
      final recap = LocalRecap.build([
        _turn(1, 'look', 'A quiet road.'),
      ], label: 'Recap');
      expect(recap, startsWith('Recap: 1 turn recorded.'));
      expect(recap, contains('"look"'));
      expect(recap, endsWith('Most recently: A quiet road.'));
    });

    test('names a few middle actions and counts the rest', () {
      final turns = [
        for (var i = 1; i <= 7; i++) _turn(i, 'action $i', 'Result $i.'),
      ];
      final recap = LocalRecap.build(turns, label: 'Recap');
      expect(
        recap,
        contains(
          'Along the way: "action 2", "action 3", "action 4" and 2 more.',
        ),
      );
      expect(recap, contains('Most recently: "action 7" — Result 7.'));
    });

    test('shortens long actions and narration', () {
      final recap = LocalRecap.build([
        _turn(1, 'x' * 200, 'y' * 400),
        _turn(2, 'z' * 200, 'w' * 400),
      ], label: 'Recap');
      expect(recap, contains('…'));
      expect(recap.length, lessThan(400));
    });

    test('is the same for the same turns and seed', () {
      final turns = [_turn(1, 'look', 'Calm.'), _turn(2, 'run', 'Wind.')];
      expect(
        LocalRecap.build(turns, label: 'Recap', seed: 3),
        LocalRecap.build(turns, label: 'Recap', seed: 3),
      );
    });
  });
}
