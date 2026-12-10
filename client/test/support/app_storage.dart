import 'dart:io';

import 'package:azerpg_client/services/local_database_io.dart'
    show LocalDatabase;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const _pathProvider = MethodChannel('plugins.flutter.io/path_provider');

/// A private app-storage folder for one test file (or one test).
///
/// `flutter test` runs test files in parallel. Files that pointed
/// `path_provider` at the shared system temp folder all opened the same
/// `azerpg.sqlite3` and could lock each other; each file now gets its own.
///
/// It also stops [LocalDatabase.open] looking in the folders earlier builds
/// used, which come from the real environment, not `path_provider` (#391).
class AppStorage {
  Directory? _dir;

  /// The folder `path_provider` reports for every app directory.
  Directory get dir =>
      _dir ?? (throw StateError('AppStorage is used before setUp ran'));

  /// Where [LocalDatabase.open] puts the database when [dir] is used for both
  /// the documents and app-support folders.
  String get databasePath => '${dir.path}${Platform.pathSeparator}'
      'azerpg.sqlite3';

  /// Answers `path_provider` calls with [handler] instead of [dir], for tests
  /// that need separate documents and app-support folders.
  void pointPathProviderAt(Future<Object?> Function(MethodCall) handler) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_pathProvider, handler);
  }

  Future<void> _create(String prefix) async {
    _dir = await Directory.systemTemp.createTemp(prefix);
    pointPathProviderAt((call) async => dir.path);
    // path_provider is mocked, but the folders earlier builds used come from
    // the real environment: a test would move a player's data (#391).
    LocalDatabase.legacyFoldersOverride = const [];
  }

  /// Closes every database file under [dir] a test left open, so the folder
  /// can be deleted. sqflite keeps one shared connection per path, so
  /// opening a path returns the test's connection, and closing it closes
  /// that one.
  Future<void> _closeDatabases() async {
    final root = _dir;
    if (root == null || !root.existsSync()) return;
    for (final file in root.listSync(recursive: true)) {
      if (file is File && file.path.endsWith('.sqlite3')) {
        await (await databaseFactoryFfi.openDatabase(file.path)).close();
      }
    }
  }

  Future<void> _dispose() async {
    await _closeDatabases();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_pathProvider, null);
    final dir = _dir;
    _dir = null;
    try {
      await dir?.delete(recursive: true);
    } on FileSystemException {
      // A file a test left open (Windows locks it); the OS cleans temp later.
    }
  }
}

/// Points `path_provider` at a new temp folder and, afterwards, closes the
/// shared [LocalDatabase] and deletes the folder. It also stops
/// [LocalDatabase.open] looking in the real folders earlier builds used, so
/// a test never moves a player's data (#391).
///
/// Call it at the top of `main()`. By default one folder serves the whole
/// file, so data persists between its tests as it did before; pass
/// [perTest] to give every test a fresh, empty folder.
AppStorage useIsolatedAppStorage({
  bool perTest = false,
  String prefix = 'azerpg-test-',
}) {
  TestWidgetsFlutterBinding.ensureInitialized();
  final storage = AppStorage();
  if (perTest) {
    setUp(() => storage._create(prefix));
    tearDown(storage._dispose);
  } else {
    setUpAll(() => storage._create(prefix));
    tearDownAll(storage._dispose);
  }
  return storage;
}
