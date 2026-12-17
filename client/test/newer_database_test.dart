// A database written by a newer build is refused, not opened, and left as
// it is (#311).
import 'dart:io';

import 'package:azerpg_client/main.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/app_storage.dart';

/// The device database file, under the test's app-support folder.
Future<String> _databaseFile() async =>
    path.join((await getApplicationSupportDirectory()).path, 'azerpg.sqlite3');

Future<int> _storedVersion(String file) async {
  final db = await databaseFactoryFfi.openDatabase(file);
  try {
    return await db.getVersion();
  } finally {
    await db.close();
  }
}

void main() {
  useIsolatedAppStorage(perTest: true);

  test('a database from a newer build is refused and left unchanged', () async {
    final first = await LocalDatabase.open();
    await first.put('campaigns', 'c1', {'title': 'Kept'});
    await first.close();
    final file = await _databaseFile();
    final newer = LocalDatabase.schemaVersion + 1;
    final raw = await databaseFactoryFfi.openDatabase(file);
    await raw.setVersion(newer);
    await raw.close();

    await expectLater(
      LocalDatabase.open(),
      throwsA(
        isA<LocalDatabaseNewerException>().having(
          (e) => e.storedVersion,
          'storedVersion',
          newer,
        ),
      ),
    );

    expect(await _storedVersion(file), newer);
    final check = await databaseFactoryFfi.openDatabase(file);
    addTearDown(check.close);
    final rows = await check.query('campaigns');
    expect(rows.single['id'], 'c1');
    // The file stays where it is: it is not set aside as damaged.
    expect(
      Directory(path.dirname(file))
          .listSync()
          .where((f) => f.path.contains('.corrupt-')),
      isEmpty,
    );
  });

  test('a database at the current version still opens', () async {
    final first = await LocalDatabase.open();
    await first.close();
    final again = await LocalDatabase.open();
    addTearDown(again.close);
    expect(
      await _storedVersion(await _databaseFile()),
      LocalDatabase.schemaVersion,
    );
  });

  testWidgets('the startup screen says the data is from a newer version', (
    tester,
  ) async {
    await tester.pumpWidget(
      StartupErrorApp(onRetry: () async {}, newerData: true),
    );

    final message = tester
        .widget<Text>(find.byKey(const Key('startup-error')))
        .data!;
    expect(message, contains('newer version'));
    expect(message, contains('has not been changed'));
    expect(message, isNot(contains('Close other copies')));
  });
}
