import 'dart:io';

import 'package:azerpg_client/services/local_database_io.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _pathProvider = MethodChannel('plugins.flutter.io/path_provider');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory root;
  late Directory documents;
  late Directory support;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('azerpg-location');
    documents = Directory('${root.path}/Documents')..createSync();
    // Not created: a fresh install has no app-support folder yet.
    support = Directory('${root.path}/Support/AzeRPG');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_pathProvider, (call) async {
      return switch (call.method) {
        'getApplicationDocumentsDirectory' => documents.path,
        'getApplicationSupportDirectory' => support.path,
        _ => null,
      };
    });
  });

  tearDown(() async {
    await LocalDatabase.current?.close();
    LocalDatabase.current = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_pathProvider, null);
    await root.delete(recursive: true);
  });

  test('a fresh desktop install uses the app-support folder', () async {
    final database = await LocalDatabase.open();
    await database.put('campaigns', 'c1', {'id': 'c1', 'title': 'Ash Coast'});

    expect(File('${support.path}/azerpg.sqlite3').existsSync(), isTrue);
    expect(File('${documents.path}/azerpg.sqlite3').existsSync(), isFalse);
  });

  test('moves a database left in Documents and keeps its data', () async {
    // An older build writes to Documents.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            _pathProvider, (call) async => documents.path);
    final old = await LocalDatabase.open();
    await old.put('campaigns', 'c1', {'id': 'c1', 'title': 'Ash Coast'});
    await old.close();
    LocalDatabase.current = null;

    // The new build looks in the app-support folder.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_pathProvider, (call) async {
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
}
