import 'dart:io' show Platform;

import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// The versioned local persistence boundary used by standalone builds.
class LocalDatabase {
  LocalDatabase._(this.database);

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
    return LocalDatabase._(database);
  }

  Future<void> close() => database.close();
}
