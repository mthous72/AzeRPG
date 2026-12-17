import 'dart:io' show File, FileSystemException;

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:path/path.dart' as path;

/// Moves what an earlier build left in other folders to where this one keeps
/// its data: the database, its side files and the saved keys. Nothing here
/// runs under `flutter test` except through the functions the tests call
/// directly (#389, #392).
abstract final class LegacyDataMigrator {
  /// The database file's name.
  static const databaseFileName = 'azerpg.sqlite3';

  /// The side files SQLite keeps beside a database, which move with it.
  static const sideSuffixes = ['-wal', '-shm', '-journal'];

  /// The file `flutter_secure_storage` keeps the saved keys in on Windows,
  /// beside the database. It is encrypted for the Windows user, not for the
  /// folder, so it can move with the database.
  static const keysFileName = 'flutter_secure_storage.dat';

  /// Moves the data an older version left in an earlier app-support folder
  /// or in [documents] to [support].
  static Future<void> migrate({
    required Map<String, String> environment,
    required String os,
    required String support,
    required String documents,
  }) async {
    final legacy = migrationSources(
      os: os,
      environment: environment,
      supportFolder: support,
    );
    for (final folder in legacy) {
      if (await migrateLegacyFolder(from: folder, to: support)) break;
    }
    await migrateLegacyKeys(from: legacy, to: support);
    await migrateLegacyDatabase(
      from: path.join(documents, databaseFileName),
      to: path.join(support, databaseFileName),
    );
  }

  /// Whether this process runs under `flutter test`, which sets
  /// `FLUTTER_TEST=true` for the test runner.
  static bool underTest(Map<String, String> environment) =>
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
  }) => underTest(environment)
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
  static void checkTestFolder(
    String folder, {
    required Map<String, String> environment,
    required String tempRoot,
  }) {
    if (!underTest(environment)) return;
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
    final source = path.join(from, databaseFileName);
    final target = path.join(to, databaseFileName);
    if (await File(target).exists() || !await File(source).exists()) {
      return false;
    }
    final keys = File(path.join(from, keysFileName));
    final keysTarget = File(path.join(to, keysFileName));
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
    final target = File(path.join(to, keysFileName));
    if (await target.exists()) return false;
    for (final folder in from) {
      if (path.equals(folder, to)) continue;
      final keys = File(path.join(folder, keysFileName));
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
      for (final suffix in [...sideSuffixes, '']) {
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
}
