import 'dart:convert';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../engine/engine.dart' show moveNpcMemories, pinnedOnUpgrade;
import 'campaign_prompt_settings.dart';
import 'local_database_api.dart';
import 'local_database_io.dart' show LocalDatabase;
import 'snapshot_chain.dart';

/// One step of the local database's schema history. [run] brings a database
/// that is at [version] - 1 up to [version].
class LocalDatabaseMigration {
  const LocalDatabaseMigration(this.version, this.run);

  final int version;
  final Future<void> Function(Database db) run;
}

/// The schema of the local database: how a new file is created and the steps
/// that bring an older one up to date. `LocalDatabase.schemaVersion` is the
/// version of the last step.
abstract final class LocalDatabaseSchema {
  /// Creates the current schema in an empty database.
  static Future<void> create(Database db) async {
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
    await db.execute('CREATE INDEX turns_campaign_id ON turns(campaign_id)');
    await db.execute(createRecaps);
    await createEngineTables(db);
  }

  /// Brings a database at [oldVersion] up to [newVersion] by running each
  /// step above [oldVersion], oldest first.
  static Future<void> upgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    for (final step in migrations) {
      if (step.version > oldVersion && step.version <= newVersion) {
        await step.run(db);
      }
    }
  }

  /// The steps, oldest first.
  static const migrations = <LocalDatabaseMigration>[
    LocalDatabaseMigration(2, _toVersion2),
    // Versions 4 to 7 each add engine tables, empty: the other tables are
    // already there, so only the missing one is made.
    LocalDatabaseMigration(3, _createRecaps),
    LocalDatabaseMigration(4, createEngineTables),
    LocalDatabaseMigration(5, createEngineTables),
    LocalDatabaseMigration(6, createEngineTables),
    LocalDatabaseMigration(7, createEngineTables),
    LocalDatabaseMigration(8, _pinImportantMemories),
    LocalDatabaseMigration(9, _noRowChanges),
    LocalDatabaseMigration(10, _snapshotsAsChanges),
    LocalDatabaseMigration(11, _noRowChanges),
    LocalDatabaseMigration(12, _noRowChanges),
    LocalDatabaseMigration(13, _noRowChanges),
    LocalDatabaseMigration(14, _npcMemoriesAsFacts),
    LocalDatabaseMigration(15, _noRowChanges),
    LocalDatabaseMigration(16, _keepHaiku),
    LocalDatabaseMigration(17, _keepQwen4),
  ];

  /// Version 2 adds snapshots and the schema table.
  static Future<void> _toVersion2(Database db) async {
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

  /// Version 3 stores each campaign's latest recap. Existing rows are
  /// untouched; recaps are built from the turns when first asked for.
  static Future<void> _createRecaps(Database db) => db.execute(createRecaps);

  /// A step that changes no row. Version 9 keeps lore on campaign facts
  /// (#474), 11 a dying character's death saves (#568), 12 what the story
  /// spent of a character's resources and hit dice (#569) and 13 lets a
  /// campaign be a game master story with no player character (#779) and 15
  /// lets that story play the D&D 5e rules style (#784). The
  /// bump only makes an older build refuse the database rather than strip
  /// or fail on what it cannot read.
  static Future<void> _noRowChanges(Database db) async {}

  static Future<void> _keepHaiku(Database db) =>
      _keepDefaultModel(db, haikuDefaultModel);

  static Future<void> _keepQwen4(Database db) =>
      _keepDefaultModel(db, qwen4DefaultModel);

  /// The schema v16 (#1192) and v17 (#1478) upgrades: a campaign that left
  /// its model to the default names [model], the one it has played on, before
  /// the default changes (see [pinPreviousDefault]). A database from before
  /// 16 runs both, and the second finds no campaign left blank. A row whose
  /// JSON cannot be read is left as it is.
  static Future<void> _keepDefaultModel(Database db, String model) async {
    for (final row in await db.query('campaigns', columns: ['id', 'payload'])) {
      final Object? campaign;
      try {
        campaign = jsonDecode(row['payload']! as String);
      } on FormatException {
        continue;
      }
      if (campaign is! Map<String, dynamic>) continue;
      final before = campaign['prompt_settings'];
      final after = pinPreviousDefault(before, model);
      if (identical(before, after)) continue;
      await db.update(
        'campaigns',
        {
          'payload': jsonEncode({...campaign, 'prompt_settings': after}),
        },
        where: 'id = ?',
        whereArgs: [row['id']],
      );
    }
    for (final row in await db.query(
      'settings',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [defaultCampaignPromptSettingsKey],
    )) {
      final Object? before;
      try {
        before = jsonDecode(row['value']! as String);
      } on FormatException {
        continue;
      }
      final after = pinPreviousDefaultBackups(before, model);
      if (identical(before, after)) continue;
      await db.update(
        'settings',
        {'value': jsonEncode(after)},
        where: 'key = ?',
        whereArgs: [defaultCampaignPromptSettingsKey],
      );
    }
  }

  /// The schema v14 upgrade (#600): the memories of each NPC state move into
  /// the campaign's facts, as memory facts owned by the NPC, keeping their
  /// IDs, visibility, importance and created times (see `moveNpcMemories`).
  /// Snapshots are left as they are: a restore reads their NPC memories as
  /// facts (`SnapshotState.of`). A row whose JSON cannot be read is left as
  /// it is, and a memory the engine cannot read stays in its state.
  static Future<void> _npcMemoriesAsFacts(Database db) async {
    for (final row in await db.query(
      EngineTables.npcStates,
      columns: ['id', 'payload'],
    )) {
      final Map<String, dynamic> state;
      try {
        final value = jsonDecode(row['payload']! as String);
        if (value is! Map<String, dynamic>) continue;
        state = value;
      } on FormatException {
        continue;
      }
      final campaignId = state['campaign_id'];
      if (campaignId is! String) continue;
      final known = {
        for (final fact in await db.query(
          EngineTables.campaignFacts,
          columns: ['id'],
          where: 'campaign_id = ?',
          whereArgs: [campaignId],
        ))
          fact['id']! as String,
      };
      final moved = moveNpcMemories(state, knownFactIds: known);
      if (identical(moved.npcState, state)) continue;
      // The upgrade runs in one transaction, so the facts and the state
      // change together or not at all.
      for (final fact in moved.facts) {
        await db.insert(
          EngineTables.campaignFacts,
          LocalDatabase.rowFor(fact['id'] as String, fact),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
      await db.update(
        EngineTables.npcStates,
        {'payload': jsonEncode(moved.npcState)},
        where: 'id = ?',
        whereArgs: [row['id']],
      );
    }
  }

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

  static Future<void> createEngineTables(Database db) async {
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
  static const createRecaps =
      'CREATE TABLE IF NOT EXISTS recaps (id TEXT PRIMARY KEY, campaign_id TEXT NOT NULL, payload TEXT NOT NULL, updated_at TEXT NOT NULL)';
}
