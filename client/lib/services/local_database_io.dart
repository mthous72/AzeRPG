import 'dart:convert';
import 'dart:io' show Platform;

import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// The versioned local persistence boundary used by standalone builds.
class LocalDatabase {
  LocalDatabase._(this.database);

  static LocalDatabase? current;

  final Database database;

  static Future<LocalDatabase> open() async {
    if (!Platform.isAndroid && !Platform.isIOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
    final directory = await getApplicationDocumentsDirectory();
    final file = path.join(directory.path, 'azerpg.sqlite3');
    final database =
        await openDatabase(file, version: 1, onCreate: (db, _) async {
      await db.execute(
          'CREATE TABLE characters (id TEXT PRIMARY KEY, payload TEXT NOT NULL, updated_at TEXT NOT NULL)');
      await db.execute(
          'CREATE TABLE campaigns (id TEXT PRIMARY KEY, payload TEXT NOT NULL, updated_at TEXT NOT NULL)');
      await db.execute(
          'CREATE TABLE turns (id TEXT PRIMARY KEY, campaign_id TEXT NOT NULL, payload TEXT NOT NULL, updated_at TEXT NOT NULL)');
      await db.execute(
          'CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT NOT NULL, updated_at TEXT NOT NULL)');
    });
    final local = LocalDatabase._(database);
    current = local;
    return local;
  }

  Future<void> put(
      String table, String id, Map<String, dynamic> payload) async {
    await database.insert(
        table,
        {
          'id': id,
          'payload': jsonEncode(payload),
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> list(String table) async {
    final rows = await database.query(table, orderBy: 'updated_at DESC');
    return rows
        .map((row) =>
            jsonDecode(row['payload']! as String) as Map<String, dynamic>)
        .toList();
  }

  Future<void> close() => database.close();
}
