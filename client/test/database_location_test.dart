import 'dart:io';

import 'package:azerpg_client/services/local_database_io.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final storage =
      useIsolatedAppStorage(perTest: true, prefix: 'azerpg-location');
  late Directory root;
  late Directory documents;
  late Directory support;

  setUp(() {
    root = storage.dir;
    documents = Directory('${root.path}/Documents')..createSync();
    // Not created: a fresh install has no app-support folder yet.
    support = Directory('${root.path}/Support/AzeRPG');
    storage.pointPathProviderAt((call) async {
      return switch (call.method) {
        'getApplicationDocumentsDirectory' => documents.path,
        'getApplicationSupportDirectory' => support.path,
        _ => null,
      };
    });
  });

  test('a fresh desktop install uses the app-support folder', () async {
    final database = await LocalDatabase.open();
    await database.put('campaigns', 'c1', {'id': 'c1', 'title': 'Ash Coast'});

    expect(File('${support.path}/azerpg.sqlite3').existsSync(), isTrue);
    expect(File('${documents.path}/azerpg.sqlite3').existsSync(), isFalse);
  });

  test('moves a database left in Documents and keeps its data', () async {
    // An older build writes to Documents.
    storage.pointPathProviderAt((call) async => documents.path);
    final old = await LocalDatabase.open();
    await old.put('campaigns', 'c1', {'id': 'c1', 'title': 'Ash Coast'});
    await old.close();

    // The new build looks in the app-support folder.
    storage.pointPathProviderAt((call) async {
      return call.method == 'getApplicationSupportDirectory'
          ? support.path
          : documents.path;
    });
    final migrated = await LocalDatabase.open();

    expect(await migrated.list('campaigns'), [
      {'id': 'c1', 'title': 'Ash Coast'}
    ]);
    expect(File('${documents.path}/azerpg.sqlite3').existsSync(), isFalse);
    expect(File('${support.path}/azerpg.sqlite3').existsSync(), isTrue);
  });

  group('legacySupportFolders', () {
    test('lists the com.example folders on Windows, newest first', () {
      expect(
          LocalDatabase.legacySupportFolders(
              os: 'windows',
              environment: {'APPDATA': r'C:\Users\p\AppData\Roaming'}),
          [
            r'C:\Users\p\AppData\Roaming\com.example\AzeRPG',
            r'C:\Users\p\AppData\Roaming\com.example\azerpg_client',
          ]);
    });

    test('uses XDG_DATA_HOME on Linux, or ~/.local/share without it', () {
      expect(
          LocalDatabase.legacySupportFolders(
              os: 'linux', environment: {'XDG_DATA_HOME': '/data'}),
          ['/data/com.example.azerpg_client']);
      expect(
          LocalDatabase.legacySupportFolders(
              os: 'linux', environment: {'HOME': '/home/p'}),
          ['/home/p/.local/share/com.example.azerpg_client']);
    });

    test('lists nothing without the environment or on other platforms', () {
      expect(LocalDatabase.legacySupportFolders(os: 'windows', environment: {}),
          isEmpty);
      expect(LocalDatabase.legacySupportFolders(os: 'linux', environment: {}),
          isEmpty);
      expect(
          LocalDatabase.legacySupportFolders(
              os: 'macos', environment: {'HOME': '/Users/p'}),
          isEmpty);
    });
  });

  group('migrateLegacyFolder', () {
    late Directory old;

    setUp(() {
      old = Directory('${root.path}/Roaming/com.example/AzeRPG')
        ..createSync(recursive: true);
      support.createSync(recursive: true);
    });

    test('moves the database, its side files and the saved keys', () async {
      File('${old.path}/azerpg.sqlite3').writeAsStringSync('data');
      File('${old.path}/azerpg.sqlite3-wal').writeAsStringSync('data-wal');
      File('${old.path}/flutter_secure_storage.dat').writeAsStringSync('keys');

      expect(
          await LocalDatabase.migrateLegacyFolder(
              from: old.path, to: support.path),
          isTrue);

      expect(File('${support.path}/azerpg.sqlite3').readAsStringSync(), 'data');
      expect(File('${support.path}/azerpg.sqlite3-wal').readAsStringSync(),
          'data-wal');
      expect(
          File('${support.path}/flutter_secure_storage.dat').readAsStringSync(),
          'keys');
      expect(old.listSync(), isEmpty);
    });

    test('leaves everything when the new folder has a database', () async {
      File('${old.path}/azerpg.sqlite3').writeAsStringSync('old');
      File('${old.path}/flutter_secure_storage.dat').writeAsStringSync('old');
      File('${support.path}/azerpg.sqlite3').writeAsStringSync('current');

      expect(
          await LocalDatabase.migrateLegacyFolder(
              from: old.path, to: support.path),
          isFalse);
      expect(
          File('${old.path}/flutter_secure_storage.dat').existsSync(), isTrue);
      expect(File('${support.path}/flutter_secure_storage.dat').existsSync(),
          isFalse);
    });

    test('keeps saved keys already in the new folder', () async {
      File('${old.path}/azerpg.sqlite3').writeAsStringSync('data');
      File('${old.path}/flutter_secure_storage.dat').writeAsStringSync('old');
      File('${support.path}/flutter_secure_storage.dat')
          .writeAsStringSync('current');

      expect(
          await LocalDatabase.migrateLegacyFolder(
              from: old.path, to: support.path),
          isTrue);
      expect(
          File('${support.path}/flutter_secure_storage.dat').readAsStringSync(),
          'current');
    });

    test('does nothing when the old folder has no database', () async {
      File('${old.path}/flutter_secure_storage.dat').writeAsStringSync('keys');

      expect(
          await LocalDatabase.migrateLegacyFolder(
              from: old.path, to: support.path),
          isFalse);
      expect(File('${support.path}/flutter_secure_storage.dat').existsSync(),
          isFalse);
    });

    test('does nothing when the old folder is missing', () async {
      expect(
          await LocalDatabase.migrateLegacyFolder(
              from: '${root.path}/missing', to: support.path),
          isFalse);
    });
  });

  group('migrateLegacyDatabase', () {
    late String from;
    late String to;

    setUp(() {
      from = '${documents.path}/azerpg.sqlite3';
      support.createSync(recursive: true);
      to = '${support.path}/azerpg.sqlite3';
    });

    test('moves the database with its side files', () async {
      for (final suffix in ['', '-wal', '-shm', '-journal']) {
        File('$from$suffix').writeAsStringSync('data$suffix');
      }

      expect(await LocalDatabase.migrateLegacyDatabase(from: from, to: to),
          isTrue);

      for (final suffix in ['', '-wal', '-shm', '-journal']) {
        expect(File('$from$suffix').existsSync(), isFalse);
        expect(File('$to$suffix').readAsStringSync(), 'data$suffix');
      }
    });

    test('never overwrites a database already in the new folder', () async {
      File(from).writeAsStringSync('old');
      File(to).writeAsStringSync('current');

      expect(await LocalDatabase.migrateLegacyDatabase(from: from, to: to),
          isFalse);
      expect(File(to).readAsStringSync(), 'current');
      expect(File(from).readAsStringSync(), 'old');
    });

    test('finishes a move that stopped part way', () async {
      // The side file moved, then the app stopped before the database did.
      File(from).writeAsStringSync('data');
      File('$to-wal').writeAsStringSync('data-wal');

      expect(await LocalDatabase.migrateLegacyDatabase(from: from, to: to),
          isTrue);
      expect(File(to).readAsStringSync(), 'data');
      expect(File('$to-wal').readAsStringSync(), 'data-wal');
    });

    test('does nothing when there is no old database', () async {
      expect(await LocalDatabase.migrateLegacyDatabase(from: from, to: to),
          isFalse);
      expect(File(to).existsSync(), isFalse);
    });

    test('does nothing when both paths are the same', () async {
      File(from).writeAsStringSync('data');
      expect(await LocalDatabase.migrateLegacyDatabase(from: from, to: from),
          isFalse);
      expect(File(from).readAsStringSync(), 'data');
    });
  });

  // #392: tests must never reach the developer's real app data.
  group('under flutter test', () {
    test('flutter test sets FLUTTER_TEST, so the guards are on', () {
      expect(Platform.environment['FLUTTER_TEST'], 'true');
    });

    test('lists no folders to move from', () {
      expect(
          LocalDatabase.migrationSources(os: 'windows', environment: {
            'FLUTTER_TEST': 'true',
            'APPDATA': r'C:\Users\p\AppData\Roaming',
          }),
          isEmpty);
      expect(
          LocalDatabase.migrationSources(
              os: 'linux',
              environment: {'FLUTTER_TEST': 'true', 'HOME': '/home/p'}),
          isEmpty);
    });

    test('a release build still lists the folders to move from', () {
      expect(
          LocalDatabase.migrationSources(
              os: 'windows',
              environment: {'APPDATA': r'C:\Users\p\AppData\Roaming'}),
          hasLength(2));
    });

    test('refuses a database folder outside the temp folder', () {
      final temp = Directory.systemTemp.path;
      final env = {'FLUTTER_TEST': 'true'};
      expect(
          () => LocalDatabase.checkTestFolder('$temp/azerpg-test-1',
              environment: env, tempRoot: temp),
          returnsNormally);
      expect(
          () => LocalDatabase.checkTestFolder(
              '${Directory.current.path}/RealAppData',
              environment: env,
              tempRoot: temp),
          throwsStateError);
      expect(
          () => LocalDatabase.checkTestFolder('/anywhere',
              environment: const {}, tempRoot: temp),
          returnsNormally);
    });

    test(
        'opening the database outside the temp folder fails before it '
        'reads or moves anything', () async {
      // A folder outside the temp folder, as unmocked path_provider gives
      // on Windows. Nothing is created there: the check runs first.
      final outside = '${Directory.current.path}/not-a-test-folder';
      storage.pointPathProviderAt((call) async => outside);

      await expectLater(LocalDatabase.open(), throwsStateError);
      expect(Directory(outside).existsSync(), isFalse);
    });
  });

  // #397: the desktop smoke runs without FLUTTER_TEST and sets the switch.
  group('in the desktop smoke', () {
    tearDown(() => LocalDatabase.underIntegrationTest = false);

    test('the switch is off unless the smoke sets it', () {
      expect(LocalDatabase.underIntegrationTest, isFalse);
    });

    test('lists no folders to move from, without FLUTTER_TEST', () {
      LocalDatabase.underIntegrationTest = true;
      expect(
          LocalDatabase.migrationSources(
              os: 'windows',
              environment: {'APPDATA': r'C:\Users\p\AppData\Roaming'}),
          isEmpty);
      expect(
          LocalDatabase.migrationSources(
              os: 'linux', environment: {'HOME': '/home/p'}),
          isEmpty);
    });

    test('refuses a database folder outside the temp folder', () {
      LocalDatabase.underIntegrationTest = true;
      final temp = Directory.systemTemp.path;
      expect(
          () => LocalDatabase.checkTestFolder('$temp/azerpg-desktop-smoke',
              environment: const {}, tempRoot: temp),
          returnsNormally);
      expect(
          () => LocalDatabase.checkTestFolder(
              '${Directory.current.path}/RealAppData',
              environment: const {},
              tempRoot: temp),
          throwsStateError);
    });
  });
}
