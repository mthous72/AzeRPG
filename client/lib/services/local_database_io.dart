import 'dart:convert';
import 'dart:io' show Directory, File, FileSystemException, Platform;

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'campaign_setting_keys.dart';
import '../engine/engine.dart' show LocationSource, pinnedOnUpgrade;
import 'local_database_api.dart';
import 'snapshot_chain.dart';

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
      onCreate: (db, _) async {
        await db.execute(
          'CREATE TABLE characters (id TEXT PRIMARY KEY, payload TEXT NOT NULL, updated_at TEXT NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE campaigns (id TEXT PRIMARY KEY, payload TEXT NOT NULL, updated_at TEXT NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE turns (id TEXT PRIMARY KEY, campaign_id TEXT NOT NULL, payload TEXT NOT NULL, updated_at TEXT NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE snapshots (id TEXT PRIMARY KEY, campaign_id TEXT NOT NULL, payload TEXT NOT NULL, updated_at TEXT NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT NOT NULL, updated_at TEXT NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE schema_meta (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
        );
        await db.execute(
          'CREATE INDEX turns_campaign_id ON turns(campaign_id)',
        );
        await db.execute(_createRecaps);
        await _createEngineTables(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            'CREATE TABLE IF NOT EXISTS schema_meta (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
          );
          await db.execute(
            'CREATE TABLE IF NOT EXISTS snapshots (id TEXT PRIMARY KEY, campaign_id TEXT NOT NULL, payload TEXT NOT NULL, updated_at TEXT NOT NULL)',
          );
          await db.execute(
            'CREATE INDEX IF NOT EXISTS turns_campaign_id ON turns(campaign_id)',
          );
        }
        if (oldVersion < 3) {
          // Version 3 stores each campaign's latest recap. Existing rows are
          // untouched; recaps are built from the turns when first asked for.
          await db.execute(_createRecaps);
        }
        if (oldVersion < 4) {
          // Version 4 adds the engine's tables, empty. A campaign from an
          // earlier version has no engine state until it is next played.
          await _createEngineTables(db);
        }
        if (oldVersion < 5) {
          // Version 5 adds campaign facts, empty. The other engine tables
          // are already there, so only the missing one is made.
          await _createEngineTables(db);
        }
        if (oldVersion < 6) {
          // Version 6 adds places, empty. No existing row changes.
          await _createEngineTables(db);
        }
        if (oldVersion < 7) {
          // Version 7 adds story summaries (#475), empty. No existing row
          // changes.
          await _createEngineTables(db);
        }
        if (oldVersion < 8) {
          // Version 8 keeps pin state on campaign facts (#487). A stored
          // memory with importance of at least 0.9 is pinned, as a new one
          // is; so is its copy in each snapshot, so a restore keeps it. No
          // other row changes.
          await _pinImportantMemories(db);
        }
        if (oldVersion < 9) {
          // Version 9 keeps lore on campaign facts (#474). No row changes:
          // the bump only makes older builds refuse a database whose fact
          // rows they would strip of `lore` when they rewrite them.
        }
        if (oldVersion < 10) {
          // Version 10 keeps a campaign's older snapshots as changes from
          // the one after them (#564). Older builds cannot read those, so
          // they refuse the database.
          await _snapshotsAsChanges(db);
        }
        if (oldVersion < 11) {
          // Version 11 keeps a dying character's death saves on their
          // mechanical state (#568). No row changes: the bump only makes
          // older builds refuse a database with states they cannot read.
        }
        if (oldVersion < 12) {
          // Version 12 keeps what the story spent of a character's
          // resources and hit dice on their mechanical state (#569). No
          // row changes, as for version 11.
        }
        if (oldVersion < 13) {
          // Version 13 lets a campaign be a game master story with no
          // player character (#779). The kind is a key on the campaign's
          // row, absent meaning a player story, so no row changes: the
          // bump only makes an older build refuse this database rather
          // than fail on a story it cannot read.
        }
      },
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
  /// story with no player character (#779).
  static const schemaVersion = 13;

  /// The schema v8 upgrade (#487): pins each stored memory with an
  /// importance of at least 0.9 (see `pinnedOnUpgrade`), in
  /// `campaign_facts` and in each snapshot's copy. A row whose JSON cannot
  /// be read is left as it is.
  static Future<void> _pinImportantMemories(Database db) async {
    Map<String, dynamic>? decoded(Object? payload) {
      if (payload is! String) return null;
      try {
        final value = jsonDecode(payload);
        return value is Map<String, dynamic> ? value : null;
      } on FormatException {
        return null;
      }
    }

    for (final row in await db.query(
      EngineTables.campaignFacts,
      columns: ['id', 'payload'],
    )) {
      final fact = decoded(row['payload']);
      if (fact == null) continue;
      if (pinnedOnUpgrade(fact) case final pinned?) {
        await db.update(
          EngineTables.campaignFacts,
          {'payload': jsonEncode(pinned)},
          where: 'id = ?',
          whereArgs: [row['id']],
        );
      }
    }
    for (final row in await db.query('snapshots', columns: ['id', 'payload'])) {
      final snapshot = decoded(row['payload']);
      final state = snapshot?['state'];
      if (state is! Map<String, dynamic>) continue;
      final facts = state['campaign_facts'];
      if (facts is! List) continue;
      var changed = false;
      final upgraded = <Object?>[];
      for (final fact in facts) {
        final pinned = fact is Map<String, dynamic>
            ? pinnedOnUpgrade(fact)
            : null;
        changed |= pinned != null;
        upgraded.add(pinned ?? fact);
      }
      if (!changed) continue;
      await db.update(
        'snapshots',
        {
          'payload': jsonEncode({
            ...snapshot!,
            'state': {...state, 'campaign_facts': upgraded},
          }),
        },
        where: 'id = ?',
        whereArgs: [row['id']],
      );
    }
  }

  /// The schema v10 upgrade (#564): each campaign's snapshots but the latest
  /// are rewritten to keep only their changes from the one after them
  /// (see `snapshot_chain.dart`). Snapshots are read one at a time, newest
  /// first, so a long campaign is never held whole. A snapshot whose JSON
  /// cannot be read, and the one before it, stay as they are.
  static Future<void> _snapshotsAsChanges(Database db) async {
    final campaigns = await db.rawQuery(
      'SELECT DISTINCT campaign_id FROM snapshots',
    );
    for (final campaign in campaigns) {
      final entries = await db.query(
        'snapshots',
        columns: ['id', "json_extract(payload, '\$.sequence') AS sequence"],
        where: 'campaign_id = ?',
        whereArgs: [campaign['campaign_id']],
      );
      final newestFirst = [
        for (final entry in entries)
          {'id': entry['id'], 'sequence': entry['sequence']},
      ]..sort((a, b) => compareSnapshots(b, a));
      String? newerId;
      Map<String, dynamic>? newerState;
      for (final entry in newestFirst) {
        final id = entry['id']! as String;
        final rows = await db.query(
          'snapshots',
          columns: ['payload'],
          where: 'id = ?',
          whereArgs: [id],
          limit: 1,
        );
        Map<String, dynamic>? snapshot;
        try {
          final value = jsonDecode(rows.single['payload']! as String);
          if (value is Map<String, dynamic> && value['id'] == id) {
            snapshot = value;
          }
        } on FormatException {
          snapshot = null;
        }
        final state = snapshot?['state'];
        final olderState = state is Map
            ? Map<String, dynamic>.from(state)
            : null;
        if (snapshot != null && newerId != null) {
          final compact = snapshotAfter(
            snapshot,
            olderState,
            newerId: newerId,
            newerState: newerState,
          );
          if (compact['changes'] != null) {
            await db.update(
              'snapshots',
              {'payload': jsonEncode(compact)},
              where: 'id = ?',
              whereArgs: [id],
            );
          }
        }
        newerId = snapshot == null ? null : id;
        newerState = olderState;
      }
    }
  }

  /// The tables a campaign's rows are deleted from when it is replaced
  /// or deleted.
  static const _campaignTables = [
    'turns',
    'snapshots',
    'recaps',
    ...EngineTables.all,
  ];

  static Future<void> _createEngineTables(Database db) async {
    for (final table in EngineTables.all) {
      await db.execute(
        'CREATE TABLE IF NOT EXISTS $table (id TEXT PRIMARY KEY, campaign_id TEXT NOT NULL, payload TEXT NOT NULL, updated_at TEXT NOT NULL)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS ${table}_campaign_id ON $table(campaign_id)',
      );
    }
  }

  /// One recap per campaign; `id` is the campaign id.
  static const _createRecaps =
      'CREATE TABLE IF NOT EXISTS recaps (id TEXT PRIMARY KEY, campaign_id TEXT NOT NULL, payload TEXT NOT NULL, updated_at TEXT NOT NULL)';

  static const _fileName = 'azerpg.sqlite3';

  /// The side files SQLite keeps beside a database, which move with it.
  static const _sideSuffixes = ['-wal', '-shm', '-journal'];

  /// The file `flutter_secure_storage` keeps the saved keys in on Windows,
  /// beside the database. It is encrypted for the Windows user, not for the
  /// folder, so it can move with the database.
  static const _keysFileName = 'flutter_secure_storage.dat';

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
      checkTestFolder(documents.path, environment: env, tempRoot: tempRoot);
      return path.join(documents.path, _fileName);
    }
    final support = await getApplicationSupportDirectory();
    final documents = await getApplicationDocumentsDirectory();
    checkTestFolder(support.path, environment: env, tempRoot: tempRoot);
    checkTestFolder(documents.path, environment: env, tempRoot: tempRoot);
    await support.create(recursive: true);
    final file = path.join(support.path, _fileName);
    final legacy = migrationSources(
      os: Platform.operatingSystem,
      environment: env,
      supportFolder: support.path,
    );
    for (final folder in legacy) {
      if (await migrateLegacyFolder(from: folder, to: support.path)) break;
    }
    await migrateLegacyKeys(from: legacy, to: support.path);
    await migrateLegacyDatabase(
      from: path.join(documents.path, _fileName),
      to: file,
    );
    return file;
  }

  /// Whether this process runs under `flutter test`, which sets
  /// `FLUTTER_TEST=true` for the test runner.
  static bool _underTest(Map<String, String> environment) =>
      environment['FLUTTER_TEST'] == 'true';

  /// The earlier app-support folders to move data from at start-up.
  ///
  /// Empty under `flutter test` (#392). A test points `path_provider` at a
  /// temp folder, but `APPDATA`, `XDG_DATA_HOME` and `HOME` are still the
  /// developer's own, so the migration would move the developer's installed
  /// app's data into the test folder, which is then deleted. Tests of the
  /// migration call [legacySupportFolders] and [migrateLegacyFolder] directly.
  @visibleForTesting
  static List<String> migrationSources({
    required String os,
    required Map<String, String> environment,
    required String supportFolder,
  }) => _underTest(environment)
      ? const []
      : legacySupportFolders(
          os: os,
          environment: environment,
          supportFolder: supportFolder,
        );

  /// Under `flutter test`, throws unless [folder] is inside [tempRoot].
  ///
  /// On Windows `path_provider` returns real folders even under
  /// `flutter test`, so a test that opens the database without
  /// `useIsolatedAppStorage` would read and move real files. It fails here
  /// instead (#392).
  @visibleForTesting
  static void checkTestFolder(
    String folder, {
    required Map<String, String> environment,
    required String tempRoot,
  }) {
    if (!_underTest(environment)) return;
    if (path.equals(folder, tempRoot) || path.isWithin(tempRoot, folder)) {
      return;
    }
    throw StateError(
      'A test opened the local database in $folder, outside '
      'the temp folder. Call useIsolatedAppStorage() in the test file.',
    );
  }

  /// The app-support folders earlier builds used on [os], newest first.
  ///
  /// Builds before #369 used Flutter's default organization, `com.example`.
  /// On Windows the folder is `%APPDATA%\<CompanyName>\<ProductName>`, read
  /// from the exe: `com.example\AzeRPG` since #321 named the app, and
  /// `com.example\azerpg_client` before. On Linux it is
  /// `$XDG_DATA_HOME/<application id>`.
  ///
  /// Lists nothing unless [supportFolder], the app-support folder in use, is
  /// inside that data root. A support folder elsewhere, such as a test or
  /// smoke folder under the temp folder, is not a real install: there is
  /// nothing to migrate, and the player's old folders must not be touched
  /// (#389).
  @visibleForTesting
  static List<String> legacySupportFolders({
    required String os,
    required Map<String, String> environment,
    required String supportFolder,
  }) {
    switch (os) {
      case 'windows':
        final appData = environment['APPDATA'];
        if (appData == null || appData.isEmpty) return const [];
        // Only a real install migrates: its folder is %APPDATA%\<org>\<app>.
        // A test or smoke folder (under %TEMP%) must never reach the
        // player's old folders.
        if (!path.windows.isWithin(appData, supportFolder)) return const [];
        return [
          path.windows.join(appData, 'com.example', 'AzeRPG'),
          path.windows.join(appData, 'com.example', 'azerpg_client'),
        ];
      case 'linux':
        final home = environment['HOME'];
        final dataHome =
            environment['XDG_DATA_HOME'] ??
            (home == null ? null : path.posix.join(home, '.local', 'share'));
        if (dataHome == null || dataHome.isEmpty) return const [];
        if (!path.posix.isWithin(dataHome, supportFolder)) return const [];
        return [path.posix.join(dataHome, 'com.example.azerpg_client')];
    }
    return const [];
  }

  /// Moves the database in folder [from], with its side files and the saved
  /// keys, to folder [to]. Does nothing when [from] holds no database or [to]
  /// already holds one. Returns whether it moved one.
  ///
  /// The keys are copied first and removed from [from] only after the
  /// database moved. If the database cannot move (an older AzeRPG still has
  /// it open, say), the copied keys and any moved side files go back, so
  /// [from] keeps everything, nothing is left in [to], and the error is
  /// rethrown. If the app stops between the copy and the move, [from] still
  /// has both files: the next start keeps the keys already in [to] and
  /// finishes the move. The old key file then stays behind, which is
  /// harmless because it is encrypted for the Windows user. Keys already in
  /// [to] are kept.
  @visibleForTesting
  static Future<bool> migrateLegacyFolder({
    required String from,
    required String to,
  }) async {
    if (path.equals(from, to)) return false;
    final source = path.join(from, _fileName);
    final target = path.join(to, _fileName);
    if (await File(target).exists() || !await File(source).exists()) {
      return false;
    }
    final keys = File(path.join(from, _keysFileName));
    final keysTarget = File(path.join(to, _keysFileName));
    var copiedKeys = false;
    if (await keys.exists() && !await keysTarget.exists()) {
      await keys.copy(keysTarget.path);
      copiedKeys = true;
    }
    final bool moved;
    try {
      moved = await migrateLegacyDatabase(from: source, to: target);
    } catch (_) {
      // The old folder keeps its keys and database; nothing is left behind.
      if (copiedKeys && await keysTarget.exists()) await keysTarget.delete();
      rethrow;
    }
    if (moved && copiedKeys) {
      try {
        await keys.delete();
      } on FileSystemException {
        // The old copy stays; it is encrypted for the user, so harmless.
      }
    }
    return moved;
  }

  /// Copies the saved keys from the first folder in [from] that has them to
  /// folder [to], when [to] has none. Returns whether it copied them.
  ///
  /// This covers an old folder with keys but no database to move. The keys
  /// are copied, not moved, so the older build keeps working.
  @visibleForTesting
  static Future<bool> migrateLegacyKeys({
    required List<String> from,
    required String to,
  }) async {
    final target = File(path.join(to, _keysFileName));
    if (await target.exists()) return false;
    for (final folder in from) {
      if (path.equals(folder, to)) continue;
      final keys = File(path.join(folder, _keysFileName));
      if (await keys.exists()) {
        await keys.copy(target.path);
        return true;
      }
    }
    return false;
  }

  /// Moves the database at [from], with its side files, to [to]. Does
  /// nothing when [from] is missing or a database already exists at [to], so
  /// it runs once and never overwrites data. Returns whether it moved one.
  ///
  /// Side files move first and the database last: if the app stops part
  /// way, the database is still at [from] and the next start finishes it.
  /// If a move fails, the side files already moved go back to [from] and the
  /// error is rethrown.
  @visibleForTesting
  static Future<bool> migrateLegacyDatabase({
    required String from,
    required String to,
  }) async {
    if (path.equals(from, to)) return false;
    if (await File(to).exists() || !await File(from).exists()) return false;
    final moved = <String>[];
    try {
      for (final suffix in [..._sideSuffixes, '']) {
        final source = File('$from$suffix');
        if (await source.exists()) {
          await _move(source, '$to$suffix');
          moved.add(suffix);
        }
      }
    } catch (_) {
      for (final suffix in moved) {
        try {
          await _move(File('$to$suffix'), '$from$suffix');
        } on FileSystemException {
          // Best effort: this side file stays in the new folder.
        }
      }
      rethrow;
    }
    return true;
  }

  /// Renames [source] to [target], or copies and deletes it when they are on
  /// different volumes. If the copy works but [source] cannot be deleted,
  /// the copy is removed and the error rethrown, so only one copy is left.
  static Future<void> _move(File source, String target) async {
    try {
      await source.rename(target);
    } on FileSystemException {
      await source.copy(target);
      try {
        await source.delete();
      } on FileSystemException {
        // The source is still in use (an older AzeRPG has it open). Keep one
        // copy only, so the next start tries again instead of forking the
        // data.
        await File(target).delete();
        rethrow;
      }
    }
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
    for (final suffix in const ['', ..._sideSuffixes]) {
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
        _row(id, payload),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

  static Map<String, Object?> _row(String id, Map<String, dynamic> payload) => {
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
  Future<void> restoreCampaignTo(String campaignId, int sequence) async {
    await database.transaction((txn) async {
      // The snapshot kept, rebuilt from the later ones when it keeps only
      // its changes (#564).
      final kept = wholeSnapshotAt([
        for (final row in await txn.query(
          'snapshots',
          columns: ['payload'],
          where:
              "campaign_id = ? AND json_extract(payload, '\$.sequence') >= ?",
          whereArgs: [campaignId, sequence],
        ))
          jsonDecode(row['payload']! as String) as Map<String, dynamic>,
      ], sequence);
      // A row of another campaign is skipped (#556).
      final state = SnapshotState.restoring(
        kept ?? (sequence == 0 ? await _startState(txn, campaignId) : null),
        campaignId,
      );
      // The house rules and engine rules put back (#670), read before the
      // latest snapshot is removed.
      final campaign = await _restoredCampaign(txn, campaignId, state);
      for (final table in ['turns', 'snapshots']) {
        await txn.delete(
          table,
          where: "campaign_id = ? AND json_extract(payload, '\$.sequence') > ?",
          whereArgs: [campaignId, sequence],
        );
      }
      // The kept snapshot is now the latest, which keeps its state whole.
      if (kept case {'id': final String id}) {
        await txn.insert(
          'snapshots',
          _row(id, kept),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      // The recap described the removed turns.
      await txn.delete(
        'recaps',
        where: 'campaign_id = ?',
        whereArgs: [campaignId],
      );
      // A summary that covers removed turns is dropped; an earlier one is
      // kept, with its failed attempts (#500). A row that keeps only failed
      // attempts is dropped when the last was made after the kept turns.
      await txn.delete(
        EngineTables.storySummaries,
        where:
            "campaign_id = ? AND "
            "(json_extract(payload, '\$.through_sequence') > ? OR "
            "(json_extract(payload, '\$.summary') = '' AND "
            "json_extract(payload, '\$.last_attempt_sequence') > ?))",
        whereArgs: [campaignId, sequence, sequence],
      );
      await txn.delete(
        EngineTables.journalEntries,
        where:
            "campaign_id = ? AND json_extract(payload, '\$.turn_id') "
            'NOT IN (SELECT id FROM turns WHERE campaign_id = ?)',
        whereArgs: [campaignId, campaignId],
      );
      await txn.delete(
        EngineTables.outlines,
        where: "campaign_id = ? AND json_extract(payload, '\$.version') > ?",
        whereArgs: [campaignId, state.outlineVersion],
      );
      for (final table in [
        EngineTables.npcStates,
        EngineTables.mechanicalStates,
      ]) {
        await txn.delete(
          table,
          where: 'campaign_id = ?',
          whereArgs: [campaignId],
        );
      }
      // Lore is kept, and the player's pins on the facts put back (#554).
      final liveFacts = [
        for (final row in await txn.query(
          EngineTables.campaignFacts,
          columns: ['payload'],
          where: 'campaign_id = ?',
          whereArgs: [campaignId],
        ))
          jsonDecode(row['payload']! as String) as Map<String, dynamic>,
      ];
      await txn.delete(
        EngineTables.campaignFacts,
        where: "campaign_id = ? AND json_extract(payload, '\$.lore') IS NULL",
        whereArgs: [campaignId],
      );
      // Only places from play roll back; the rest are kept as they are.
      await txn.delete(
        EngineTables.locations,
        where: "campaign_id = ? AND json_extract(payload, '\$.location.source') = ?",
        whereArgs: [campaignId, LocationSource.play],
      );
      for (final (table, rows) in [
        (EngineTables.outlines, state.outlines),
        (EngineTables.npcStates, state.npcStates),
        (EngineTables.mechanicalStates, state.mechanicalStates),
        (
          EngineTables.campaignFacts,
          CampaignFactRows.restored(state.campaignFacts, liveFacts),
        ),
        (EngineTables.locations, state.locations),
      ]) {
        for (final row in rows) {
          await txn.insert(
            table,
            _row(row['id'] as String, row),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }
      // A kept place may point at one the restore removed.
      final places = await txn.query(
        EngineTables.locations,
        columns: ['payload'],
        where: 'campaign_id = ?',
        whereArgs: [campaignId],
      );
      for (final row in LocationRows.repairedAfterRestore([
        for (final place in places)
          jsonDecode(place['payload']! as String) as Map<String, dynamic>,
      ])) {
        await txn.insert(
          row.table,
          _row(row.id, row.payload),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      if (campaign != null) {
        await txn.insert(
          'campaigns',
          _row(campaignId, campaign),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      // The history and pending turn described the removed turns (#555).
      for (final key in CampaignSettingKeys.clearedBy(
        CampaignKeyOperation.restore,
        campaignId,
      )) {
        await txn.delete('settings', where: 'key = ?', whereArgs: [key]);
      }
    });
  }

  /// The campaign row a restore to [state] writes back, or null when it
  /// stays as it is (see [SnapshotState.campaignAfterRestore], #670). Only
  /// the latest snapshot's house rules and engine rules are read, not its
  /// whole state.
  static Future<Map<String, dynamic>?> _restoredCampaign(
    Transaction txn,
    String campaignId,
    SnapshotState state,
  ) async {
    if (state.houseRules == null && state.engineRules == null) return null;
    final rows = await txn.query(
      'campaigns',
      columns: ['payload'],
      where: 'id = ?',
      whereArgs: [campaignId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final latest = await txn.query(
      'snapshots',
      columns: [
        "json_type(payload, '\$.state') AS state_type",
        "json_extract(payload, '\$.state.house_rules') AS house_rules",
        "json_extract(payload, '\$.state.engine_rules') AS engine_rules",
      ],
      where: 'campaign_id = ?',
      whereArgs: [campaignId],
      orderBy: "json_extract(payload, '\$.sequence') DESC",
      limit: 1,
    );
    return state.campaignAfterRestore(
      jsonDecode(rows.single['payload']! as String) as Map<String, dynamic>,
      latestState: latest.isEmpty || latest.single['state_type'] != 'object'
          ? null
          : {
              'house_rules': latest.single['house_rules'],
              // An object is extracted as its JSON text.
              'engine_rules': switch (latest.single['engine_rules']) {
                final String text => jsonDecode(text),
                _ => null,
              },
            },
    );
  }

  /// The campaign's [CampaignStartState], when it was saved before its
  /// current first turn (#546).
  static Future<Map<String, dynamic>?> _startState(
    Transaction txn,
    String campaignId,
  ) async {
    final setting = await txn.query(
      'settings',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [CampaignStartState.key(campaignId)],
      limit: 1,
    );
    if (setting.isEmpty) return null;
    final first = await txn.query(
      'turns',
      columns: ['id'],
      where: "campaign_id = ? AND json_extract(payload, '\$.sequence') = 1",
      whereArgs: [campaignId],
      limit: 1,
    );
    return CampaignStartState.matching(
      jsonDecode(setting.single['value']! as String),
      first.isEmpty ? null : first.single['id'],
    );
  }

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
          _row(row.id, row.payload),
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

/// The local database file failed its integrity check.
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
