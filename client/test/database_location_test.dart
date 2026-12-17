import 'dart:io';

import 'package:azerpg_client/services/legacy_data_migrator.dart';
import 'package:azerpg_client/services/local_database_io.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/app_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final storage = useIsolatedAppStorage(
    perTest: true,
    prefix: 'azerpg-location',
  );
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
      {'id': 'c1', 'title': 'Ash Coast'},
    ]);
    expect(File('${documents.path}/azerpg.sqlite3').existsSync(), isFalse);
    expect(File('${support.path}/azerpg.sqlite3').existsSync(), isTrue);
  });

  group('legacySupportFolders', () {
    const windowsSupport =
        r'C:\Users\p\AppData\Roaming\io.github.mthous72\AzeRPG';
    const windowsEnvironment = {'APPDATA': r'C:\Users\p\AppData\Roaming'};

    test('lists the com.example folders on Windows, newest first', () {
      expect(
        LegacyDataMigrator.legacySupportFolders(
          os: 'windows',
          environment: windowsEnvironment,
          supportFolder: windowsSupport,
        ),
        [
          r'C:\Users\p\AppData\Roaming\com.example\AzeRPG',
          r'C:\Users\p\AppData\Roaming\com.example\azerpg_client',
        ],
      );
    });

    test('uses XDG_DATA_HOME on Linux, or ~/.local/share without it', () {
      expect(
        LegacyDataMigrator.legacySupportFolders(
          os: 'linux',
          environment: {'XDG_DATA_HOME': '/data'},
          supportFolder: '/data/io.github.mthous72.azerpg',
        ),
        ['/data/com.example.azerpg_client'],
      );
      expect(
        LegacyDataMigrator.legacySupportFolders(
          os: 'linux',
          environment: {'HOME': '/home/p'},
          supportFolder: '/home/p/.local/share/io.github.mthous72.azerpg',
        ),
        ['/home/p/.local/share/com.example.azerpg_client'],
      );
    });

    test('lists nothing without the environment or on other platforms', () {
      expect(
        LegacyDataMigrator.legacySupportFolders(
          os: 'windows',
          environment: {},
          supportFolder: windowsSupport,
        ),
        isEmpty,
      );
      expect(
        LegacyDataMigrator.legacySupportFolders(
          os: 'linux',
          environment: {},
          supportFolder: '/home/p/.local/share/io.github.mthous72.azerpg',
        ),
        isEmpty,
      );
      expect(
        LegacyDataMigrator.legacySupportFolders(
          os: 'macos',
          environment: {'HOME': '/Users/p'},
          supportFolder: '/Users/p/Library/Application Support/AzeRPG',
        ),
        isEmpty,
      );
    });

    test('lists nothing on Windows for a test or smoke folder', () {
      for (final folder in [
        r'C:\Users\p\AppData\Local\Temp\azerpg-desktop-smoke',
        r'C:\Users\p\AppData\Local\Temp\azerpg-location123\Support\AzeRPG',
      ]) {
        expect(
          LegacyDataMigrator.legacySupportFolders(
            os: 'windows',
            environment: windowsEnvironment,
            supportFolder: folder,
          ),
          isEmpty,
          reason: folder,
        );
      }
    });

    test('ignores case when the Windows support folder is under APPDATA', () {
      expect(
        LegacyDataMigrator.legacySupportFolders(
          os: 'windows',
          environment: windowsEnvironment,
          supportFolder:
              r'c:\users\P\appdata\roaming\io.github.mthous72'
              r'\AzeRPG',
        ),
        hasLength(2),
      );
    });

    test('lists nothing on Linux for a folder outside the data root', () {
      expect(
        LegacyDataMigrator.legacySupportFolders(
          os: 'linux',
          environment: {'HOME': '/home/p'},
          supportFolder: '/tmp/azerpg-desktop-smoke',
        ),
        isEmpty,
      );
    });

    test('an isolated test folder never reaches the real legacy folders', () {
      // Reads the real environment only; touches no files.
      expect(
        LegacyDataMigrator.legacySupportFolders(
          os: Platform.operatingSystem,
          environment: Platform.environment,
          supportFolder: storage.dir.path,
        ),
        isEmpty,
      );
    });
  });

  group('databaseFile', () {
    late Directory roaming;
    late Directory old;
    late Map<String, String> environment;

    setUp(() {
      roaming = Directory('${root.path}/Roaming');
      old = Directory(
        Platform.isWindows
            ? '${roaming.path}/com.example/AzeRPG'
            : '${roaming.path}/com.example.azerpg_client',
      )..createSync(recursive: true);
      File('${old.path}/azerpg.sqlite3').writeAsStringSync('data');
      File('${old.path}/flutter_secure_storage.dat').writeAsStringSync('keys');
      environment = Platform.isWindows
          ? {'APPDATA': roaming.path}
          : {'XDG_DATA_HOME': roaming.path};
    });

    void pointSupportAt(String folder) {
      storage.pointPathProviderAt((call) async {
        return switch (call.method) {
          'getApplicationDocumentsDirectory' => documents.path,
          'getApplicationSupportDirectory' => folder,
          _ => null,
        };
      });
    }

    test('a test or smoke folder never touches the old folders', () async {
      final smoke = '${root.path}/Temp/azerpg-desktop-smoke';
      pointSupportAt(smoke);

      await LocalDatabase.databaseFile(environment: environment);

      expect(File('${old.path}/azerpg.sqlite3').readAsStringSync(), 'data');
      expect(
        File('${old.path}/flutter_secure_storage.dat').readAsStringSync(),
        'keys',
      );
      expect(File('$smoke/azerpg.sqlite3').existsSync(), isFalse);
      expect(File('$smoke/flutter_secure_storage.dat').existsSync(), isFalse);
    });

    test('a real install moves the old folder', () async {
      final real = Platform.isWindows
          ? '${roaming.path}/io.github.mthous72/AzeRPG'
          : '${roaming.path}/io.github.mthous72.azerpg';
      pointSupportAt(real);

      final file = await LocalDatabase.databaseFile(environment: environment);

      expect(File(file).readAsStringSync(), 'data');
      expect(
        File('$real/flutter_secure_storage.dat').readAsStringSync(),
        'keys',
      );
      expect(File('${old.path}/azerpg.sqlite3').existsSync(), isFalse);
      expect(
        File('${old.path}/flutter_secure_storage.dat').existsSync(),
        isFalse,
      );
    });
  }, skip: !Platform.isWindows && !Platform.isLinux);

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
        await LegacyDataMigrator.migrateLegacyFolder(
          from: old.path,
          to: support.path,
        ),
        isTrue,
      );

      expect(File('${support.path}/azerpg.sqlite3').readAsStringSync(), 'data');
      expect(
        File('${support.path}/azerpg.sqlite3-wal').readAsStringSync(),
        'data-wal',
      );
      expect(
        File('${support.path}/flutter_secure_storage.dat').readAsStringSync(),
        'keys',
      );
      expect(old.listSync(), isEmpty);
    });

    test('leaves everything when the new folder has a database', () async {
      File('${old.path}/azerpg.sqlite3').writeAsStringSync('old');
      File('${old.path}/flutter_secure_storage.dat').writeAsStringSync('old');
      File('${support.path}/azerpg.sqlite3').writeAsStringSync('current');

      expect(
        await LegacyDataMigrator.migrateLegacyFolder(
          from: old.path,
          to: support.path,
        ),
        isFalse,
      );
      expect(
        File('${old.path}/flutter_secure_storage.dat').existsSync(),
        isTrue,
      );
      expect(
        File('${support.path}/flutter_secure_storage.dat').existsSync(),
        isFalse,
      );
    });

    test('keeps saved keys already in the new folder', () async {
      File('${old.path}/azerpg.sqlite3').writeAsStringSync('data');
      File('${old.path}/flutter_secure_storage.dat').writeAsStringSync('old');
      File('${support.path}/flutter_secure_storage.dat')
          .writeAsStringSync('current');

      expect(
        await LegacyDataMigrator.migrateLegacyFolder(
          from: old.path,
          to: support.path,
        ),
        isTrue,
      );
      expect(
        File('${support.path}/flutter_secure_storage.dat').readAsStringSync(),
        'current',
      );
    });

    test('does nothing when the old folder has no database', () async {
      File('${old.path}/flutter_secure_storage.dat').writeAsStringSync('keys');

      expect(
        await LegacyDataMigrator.migrateLegacyFolder(
          from: old.path,
          to: support.path,
        ),
        isFalse,
      );
      expect(
        File('${support.path}/flutter_secure_storage.dat').existsSync(),
        isFalse,
      );
    });

    test('does nothing when the old folder is missing', () async {
      expect(
        await LegacyDataMigrator.migrateLegacyFolder(
          from: '${root.path}/missing',
          to: support.path,
        ),
        isFalse,
      );
    });

    test(
      'keeps the key in the old folder when the database cannot move',
      () async {
        File('${old.path}/azerpg.sqlite3').writeAsStringSync('data');
        File('${old.path}/flutter_secure_storage.dat')
            .writeAsStringSync('keys');
        // A directory is not a File, so the migration runs, and both the
        // rename and the copy onto it fail.
        Directory('${support.path}/azerpg.sqlite3').createSync();

        await expectLater(
          LegacyDataMigrator.migrateLegacyFolder(
            from: old.path,
            to: support.path,
          ),
          throwsA(isA<FileSystemException>()),
        );

        expect(File('${old.path}/azerpg.sqlite3').readAsStringSync(), 'data');
        expect(
          File('${old.path}/flutter_secure_storage.dat').readAsStringSync(),
          'keys',
        );
        expect(
          File('${support.path}/flutter_secure_storage.dat').existsSync(),
          isFalse,
        );
      },
    );

    test('puts back moved side files when the database cannot move', () async {
      File('${old.path}/azerpg.sqlite3').writeAsStringSync('data');
      File('${old.path}/azerpg.sqlite3-wal').writeAsStringSync('data-wal');
      Directory('${support.path}/azerpg.sqlite3').createSync();

      await expectLater(
        LegacyDataMigrator.migrateLegacyFolder(
          from: old.path,
          to: support.path,
        ),
        throwsA(isA<FileSystemException>()),
      );

      expect(
        File('${old.path}/azerpg.sqlite3-wal').readAsStringSync(),
        'data-wal',
      );
      expect(File('${support.path}/azerpg.sqlite3-wal').existsSync(), isFalse);
    });

    test('leaves no copy when an older app holds the database open', () async {
      File('${old.path}/flutter_secure_storage.dat').writeAsStringSync('keys');
      final held = await databaseFactoryFfi.openDatabase(
        '${old.path}/azerpg.sqlite3',
      );
      addTearDown(held.close);
      await held.execute('CREATE TABLE t (v TEXT)');
      await held.insert('t', {'v': 'kept'});

      await expectLater(
        LegacyDataMigrator.migrateLegacyFolder(
          from: old.path,
          to: support.path,
        ),
        throwsA(isA<FileSystemException>()),
      );

      expect(File('${support.path}/azerpg.sqlite3').existsSync(), isFalse);
      expect(
        File('${support.path}/flutter_secure_storage.dat').existsSync(),
        isFalse,
      );
      expect(
        File('${old.path}/flutter_secure_storage.dat').readAsStringSync(),
        'keys',
      );
    }, skip: !Platform.isWindows);
  });

  group('migrateLegacyKeys', () {
    late Directory old;
    late Directory older;

    setUp(() {
      old = Directory('${root.path}/Roaming/com.example/AzeRPG')
        ..createSync(recursive: true);
      older = Directory('${root.path}/Roaming/com.example/azerpg_client')
        ..createSync(recursive: true);
      support.createSync(recursive: true);
    });

    test('copies the key when the new folder has none', () async {
      File('${older.path}/flutter_secure_storage.dat')
          .writeAsStringSync('keys');

      expect(
        await LegacyDataMigrator.migrateLegacyKeys(
          from: [old.path, older.path],
          to: support.path,
        ),
        isTrue,
      );

      expect(
        File('${support.path}/flutter_secure_storage.dat').readAsStringSync(),
        'keys',
      );
      expect(
        File('${older.path}/flutter_secure_storage.dat').readAsStringSync(),
        'keys',
      );
    });

    test('keeps a key already in the new folder', () async {
      File('${old.path}/flutter_secure_storage.dat').writeAsStringSync('old');
      File('${support.path}/flutter_secure_storage.dat')
          .writeAsStringSync('current');

      expect(
        await LegacyDataMigrator.migrateLegacyKeys(
          from: [old.path],
          to: support.path,
        ),
        isFalse,
      );
      expect(
        File('${support.path}/flutter_secure_storage.dat').readAsStringSync(),
        'current',
      );
    });

    test('does nothing without an old key', () async {
      expect(
        await LegacyDataMigrator.migrateLegacyKeys(
          from: [old.path, older.path],
          to: support.path,
        ),
        isFalse,
      );
      expect(
        File('${support.path}/flutter_secure_storage.dat').existsSync(),
        isFalse,
      );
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

      expect(
        await LegacyDataMigrator.migrateLegacyDatabase(from: from, to: to),
        isTrue,
      );

      for (final suffix in ['', '-wal', '-shm', '-journal']) {
        expect(File('$from$suffix').existsSync(), isFalse);
        expect(File('$to$suffix').readAsStringSync(), 'data$suffix');
      }
    });

    test('never overwrites a database already in the new folder', () async {
      File(from).writeAsStringSync('old');
      File(to).writeAsStringSync('current');

      expect(
        await LegacyDataMigrator.migrateLegacyDatabase(from: from, to: to),
        isFalse,
      );
      expect(File(to).readAsStringSync(), 'current');
      expect(File(from).readAsStringSync(), 'old');
    });

    test('finishes a move that stopped part way', () async {
      // The side file moved, then the app stopped before the database did.
      File(from).writeAsStringSync('data');
      File('$to-wal').writeAsStringSync('data-wal');

      expect(
        await LegacyDataMigrator.migrateLegacyDatabase(from: from, to: to),
        isTrue,
      );
      expect(File(to).readAsStringSync(), 'data');
      expect(File('$to-wal').readAsStringSync(), 'data-wal');
    });

    test('does nothing when there is no old database', () async {
      expect(
        await LegacyDataMigrator.migrateLegacyDatabase(from: from, to: to),
        isFalse,
      );
      expect(File(to).existsSync(), isFalse);
    });

    test('does nothing when both paths are the same', () async {
      File(from).writeAsStringSync('data');
      expect(
        await LegacyDataMigrator.migrateLegacyDatabase(from: from, to: from),
        isFalse,
      );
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
        LegacyDataMigrator.migrationSources(
          os: 'windows',
          environment: {
            'FLUTTER_TEST': 'true',
            'APPDATA': r'C:\Users\p\AppData\Roaming',
          },
          supportFolder:
              r'C:\Users\p\AppData\Roaming\io.github.mthous72\AzeRPG',
        ),
        isEmpty,
      );
      expect(
        LegacyDataMigrator.migrationSources(
          os: 'linux',
          environment: {'FLUTTER_TEST': 'true', 'HOME': '/home/p'},
          supportFolder: '/home/p/.local/share/azerpg',
        ),
        isEmpty,
      );
    });

    test('a release build still lists the folders to move from', () {
      expect(
        LegacyDataMigrator.migrationSources(
          os: 'windows',
          environment: {'APPDATA': r'C:\Users\p\AppData\Roaming'},
          supportFolder:
              r'C:\Users\p\AppData\Roaming\io.github.mthous72\AzeRPG',
        ),
        hasLength(2),
      );
    });

    test('refuses a database folder outside the temp folder', () {
      final temp = Directory.systemTemp.path;
      final env = {'FLUTTER_TEST': 'true'};
      expect(
        () => LegacyDataMigrator.checkTestFolder(
          '$temp/azerpg-test-1',
          environment: env,
          tempRoot: temp,
        ),
        returnsNormally,
      );
      expect(
        () => LegacyDataMigrator.checkTestFolder(
          '${Directory.current.path}/RealAppData',
          environment: env,
          tempRoot: temp,
        ),
        throwsStateError,
      );
      expect(
        () => LegacyDataMigrator.checkTestFolder(
          '/anywhere',
          environment: const {},
          tempRoot: temp,
        ),
        returnsNormally,
      );
    });

    test('opening the database outside the temp folder fails before it '
        'reads or moves anything', () async {
      // A folder outside the temp folder, as unmocked path_provider gives
      // on Windows. Nothing is created there: the check runs first.
      final outside = '${Directory.current.path}/not-a-test-folder';
      storage.pointPathProviderAt((call) async => outside);

      await expectLater(LocalDatabase.open(), throwsStateError);
      expect(Directory(outside).existsSync(), isFalse);
    });
  });
}
