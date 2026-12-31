import 'dart:convert';
import 'dart:io' show Directory, File, Platform;

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'campaign_restorer.dart';
import 'legacy_data_migrator.dart';
import 'local_database_api.dart';
import 'local_database_migrations.dart';

/// The versioned local persistence boundary used by standalone builds.
class LocalDatabase implements LocalDatabaseApi {
  LocalDatabase._(this.database);

  final Database database;

  static Future<LocalDatabase> open() async {
    if (!Platform.isAndroid && !Platform.isIOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
    final file = await databaseFile();
    Future<Database> openStore() => openDatabase(
      file,
      version: schemaVersion,
      onCreate: (db, _) => LocalDatabaseSchema.create(db),
      onUpgrade: LocalDatabaseSchema.upgrade,
      onDowngrade: (db, storedVersion, _) {
        // A newer build wrote this database. Opening it would lower its
        // version and let this build save rows without the fields it does
        // not know, so it is refused and left as it is (#311).
        throw LocalDatabaseNewerException(storedVersion);
      },
      onOpen: (db) async {
        final result = await db.rawQuery('PRAGMA integrity_check');
        if (result.isEmpty || result.first.values.first != 'ok') {
          throw const LocalDatabaseCorruptException();
        }
      },
    );
    Database database;
    try {
      database = await openStore();
    } catch (error) {
      // A lock, a permissions problem or a failed migration leaves the file
      // in place: setting it aside would hide the player's data. Only a
      // damaged file is moved, so a fresh database can start beside it.
      if (!isCorruption(error) || !await File(file).exists()) rethrow;
      await setAside(file, DateTime.now().millisecondsSinceEpoch);
      database = await openStore();
    }
    return LocalDatabase._(database);
  }

  /// The schema version. 2 added snapshots; 3 added recaps; 4 added the
  /// engine's state: outlines, NPC state, mechanical state and the journal;
  /// 5 added campaign facts; 6 added places (`locations`); 7 added story
  /// summaries (`story_summaries`); 8 stores pin state on campaign facts
  /// (#487); 9 keeps lore on campaign facts (#474); 13 allows a game master
  /// story with no player character (#779); 14 keeps an NPC's memories as
  /// campaign facts, no longer in its state (#600); 15 lets a game master
  /// story play the D&D 5e rules style, with checks and hit points for its
  /// NPCs (#784); 16 names the model of campaigns that left it to the
  /// default, before the default changed (#1192); 17 does so again (#1478).
  static const schemaVersion = 17;

  /// The tables a campaign's rows are deleted from when it is replaced
  /// or deleted.
  static const _campaignTables = [
    'turns',
    'snapshots',
    'recaps',
    ...EngineTables.all,
  ];

  /// The database path. Mobile keeps it in the app's documents directory,
  /// which is private there. Desktop keeps it in the app-support directory,
  /// not the user's Documents folder. The first time it starts, it moves the
  /// data an older version left in an earlier app-support folder or in
  /// Documents.
  ///
  /// [environment] defaults to [Platform.environment]; tests pass their own
  /// to stand in for `APPDATA` or `XDG_DATA_HOME`.
  @visibleForTesting
  static Future<String> databaseFile({Map<String, String>? environment}) async {
    final env = environment ?? Platform.environment;
    final tempRoot = Directory.systemTemp.path;
    if (Platform.isAndroid || Platform.isIOS) {
      final documents = await getApplicationDocumentsDirectory();
      LegacyDataMigrator.checkTestFolder(
        documents.path,
        environment: env,
        tempRoot: tempRoot,
      );
      return path.join(documents.path, LegacyDataMigrator.databaseFileName);
    }
    final support = await getApplicationSupportDirectory();
    final documents = await getApplicationDocumentsDirectory();
    LegacyDataMigrator.checkTestFolder(
      support.path,
      environment: env,
      tempRoot: tempRoot,
    );
    LegacyDataMigrator.checkTestFolder(
      documents.path,
      environment: env,
      tempRoot: tempRoot,
    );
    await support.create(recursive: true);
    await LegacyDataMigrator.migrate(
      environment: env,
      os: Platform.operatingSystem,
      support: support.path,
      documents: documents.path,
    );
    final file = path.join(support.path, LegacyDataMigrator.databaseFileName);
    return file;
  }

  /// Whether [error], from opening the database, means the file is damaged
  /// (SQLITE_CORRUPT or SQLITE_NOTADB, or a failed integrity check).
  @visibleForTesting
  static bool isCorruption(Object error) {
    if (error is LocalDatabaseCorruptException) return true;
    if (error is DatabaseException) {
      final code = error.getResultCode();
      // Extended result codes keep the primary code in the low byte.
      if (code != null && const {11, 26}.contains(code & 0xff)) return true;
      final message = error.toString().toLowerCase();
      return message.contains('malformed') ||
          message.contains('file is not a database');
    }
    return false;
  }

  /// Moves a damaged database [file] and its `-wal`, `-shm` and `-journal`
  /// files to `<name>.corrupt-<stamp>`, keeping them together for recovery.
  @visibleForTesting
  static Future<void> setAside(String file, int stamp) async {
    for (final suffix in const ['', ...LegacyDataMigrator.sideSuffixes]) {
      final source = File('$file$suffix');
      if (await source.exists()) {
        await source.rename('$file.corrupt-$stamp$suffix');
      }
    }
  }

  @override
  Future<void> put(String table, String id, Map<String, dynamic> payload) =>
      database.insert(
        table,
        rowFor(id, payload),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

  /// The row stored for [payload] under [id], stamped as written now.
  static Map<String, Object?> rowFor(
    String id,
    Map<String, dynamic> payload,
  ) => {
    'id': id,
    if (payload['campaign_id'] is String) 'campaign_id': payload['campaign_id'],
    'payload': jsonEncode(payload),
    'updated_at': updatedAtNow(),
  };

  static Map<String, Object?> _setting(String key, Object value) => {
    'key': key,
    'value': jsonEncode(value),
    'updated_at': updatedAtNow(),
  };

  /// The `updated_at` of a row written now, always with six fraction
  /// digits. SQL sorts the column as text (`ORDER BY updated_at`,
  /// `MAX(updated_at)`), and `toIso8601String` leaves out the microseconds
  /// when there are none, so `.250Z` would sort after `.250001Z` (#528).
  /// Rows written before this keep their text; they differ from a later
  /// row by far more than a millisecond.
  @visibleForTesting
  static String updatedAtNow([DateTime? now]) {
    final text = (now ?? DateTime.now()).toUtc().toIso8601String();
    // `2026-12-09T10:00:00.250Z`: milliseconds only.
    return text.length == 24 ? '${text.substring(0, 23)}000Z' : text;
  }

  @override
  Future<List<Map<String, dynamic>>> list(String table) async {
    final rows = await database.query(table, orderBy: 'updated_at DESC');
    return rows
        .map(
          (row) =>
              jsonDecode(row['payload']! as String) as Map<String, dynamic>,
        )
        .toList();
  }

  @override
  Future<Map<String, dynamic>?> get(String table, String id) async {
    final rows = await database.query(
      table,
      columns: ['payload'],
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return jsonDecode(rows.single['payload']! as String)
        as Map<String, dynamic>;
  }

  @override
  Future<List<Map<String, dynamic>>> listCampaignItems(
    String table,
    String campaignId,
  ) async {
    final rows = await database.query(
      table,
      where: 'campaign_id = ?',
      whereArgs: [campaignId],
      // Turn order is the sequence; a later edit to an early turn must
      // not move it.
      orderBy: "json_extract(payload, '\$.sequence') ASC, updated_at ASC",
    );
    return rows
        .map(
          (row) =>
              jsonDecode(row['payload']! as String) as Map<String, dynamic>,
        )
        .toList();
  }

  @override
  Future<List<Map<String, dynamic>>> listCampaignFields(
    String table,
    String campaignId,
    List<String> fields,
  ) async {
    checkFieldNames(fields);
    // Each field is read on its own, so the rest of the payload stays in
    // the database (#550). A field the payload lacks is left out of the row.
    final columns = [
      'id',
      for (final (index, field) in fields.indexed) ...[
        "json_extract(payload, '\$.$field') AS v$index",
        "json_type(payload, '\$.$field') AS t$index",
      ],
    ];
    final rows = await database.query(
      table,
      columns: columns,
      where: 'campaign_id = ?',
      whereArgs: [campaignId],
      orderBy: "json_extract(payload, '\$.sequence') ASC, updated_at ASC",
    );
    return [
      for (final row in rows)
        {
          for (final (index, field) in fields.indexed)
            if (row['t$index'] case final String type)
              field: switch (type) {
                'object' || 'array' => jsonDecode(row['v$index']! as String),
                'true' => true,
                'false' => false,
                _ => row['v$index'],
              },
        },
    ];
  }

  @override
  Future<Map<String, String>> campaignIdsOf(
    String table,
    Iterable<String> ids,
  ) async {
    final owners = <String, String>{};
    for (final batch in idBatches(ids)) {
      final rows = await database.query(
        table,
        columns: ['id', 'campaign_id'],
        where: 'id IN (${List.filled(batch.length, '?').join(', ')})',
        whereArgs: batch,
      );
      for (final row in rows) {
        owners[row['id']! as String] = row['campaign_id']! as String;
      }
    }
    return owners;
  }

  @override
  Future<Map<String, CampaignActivity>> campaignActivity() async {
    final campaigns = await database.query(
      'campaigns',
      columns: ['id', 'updated_at'],
    );
    final turns = await database.rawQuery(
      'SELECT campaign_id, MAX(updated_at) AS last_played, '
      'COUNT(*) AS turn_count FROM turns GROUP BY campaign_id',
    );
    final played = {
      for (final row in turns) row['campaign_id']! as String: row,
    };
    return {
      for (final row in campaigns)
        row['id']! as String: switch (played[row['id']]) {
          final turn? => (
            lastPlayed: DateTime.parse(turn['last_played']! as String),
            turnCount: turn['turn_count']! as int,
          ),
          null => (
            lastPlayed: DateTime.parse(row['updated_at']! as String),
            turnCount: 0,
          ),
        },
    };
  }

  @override
  Future<void> putSetting(String key, Object value) => database.insert(
    'settings',
    _setting(key, value),
    conflictAlgorithm: ConflictAlgorithm.replace,
  );

  @override
  Future<T?> getSetting<T>(String key) async {
    final rows = await database.query(
      'settings',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return jsonDecode(rows.single['value']! as String) as T?;
  }

  // MemoryDatabase, the tests' double, restores over maps; the contract
  // test (test/database_contract_test.dart) runs every rule on both (#582).
  @override
  Future<void> restoreCampaignTo(String campaignId, int sequence) =>
      CampaignRestorer.restore(database, campaignId, sequence);

  @override
  Future<void> applyChanges(LocalChanges changes) async {
    if (changes.isEmpty) return;
    await database.transaction((txn) async {
      for (final campaignId in changes.clearedCampaigns) {
        for (final table in _campaignTables) {
          await txn.delete(
            table,
            where: 'campaign_id = ?',
            whereArgs: [campaignId],
          );
        }
      }
      for (final row in changes.deletedRows) {
        await txn.delete(row.table, where: 'id = ?', whereArgs: [row.id]);
      }
      for (final row in changes.rows) {
        await txn.insert(
          row.table,
          rowFor(row.id, row.payload),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      for (final key in changes.deletedSettings) {
        await txn.delete('settings', where: 'key = ?', whereArgs: [key]);
      }
      for (final MapEntry(:key, :value) in changes.settings.entries) {
        await txn.insert(
          'settings',
          _setting(key, value),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  @override
  Future<void> close() => database.close();
}

/// The database was written by a newer build: its stored version is above
/// [LocalDatabase.schemaVersion]. It is not opened and not changed.
class LocalDatabaseNewerException implements Exception {
  const LocalDatabaseNewerException(this.storedVersion);

  /// The schema version the database was written at.
  final int storedVersion;

  @override
  String toString() =>
      'Local database is at schema version $storedVersion, '
      'newer than ${LocalDatabase.schemaVersion}';
}

class LocalDatabaseCorruptException implements Exception {
  const LocalDatabaseCorruptException();

  @override
  String toString() => 'Local database integrity check failed';
}
