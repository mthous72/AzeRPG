// A database saved at schema 12 opens at 13 with its campaigns unchanged and
// reading as player stories (#779). The bump changes no rows: it makes an
// older build refuse the database instead of failing on a game master story.
import 'dart:io';

import 'package:azerpg_client/services/engine_campaign.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/app_storage.dart';

void main() {
  useIsolatedAppStorage(perTest: true);

  test(
    'a schema 12 database upgrades with its campaigns as player stories',
    () async {
      expect(LocalDatabase.schemaVersion, greaterThanOrEqualTo(13));
      final first = await LocalDatabase.open();
      await first.put('characters', 'pc', {'id': 'pc', 'name': 'Mara'});
      await first.put('campaigns', 'c1', {
        'id': 'c1',
        'title': 'Marsh Lights',
        'premise': 'Lights over the marsh.',
        'user_character_id': 'pc',
        'play_style': 'rules',
      });
      await first.close();

      final file = path.join(
        (await getApplicationSupportDirectory()).path,
        'azerpg.sqlite3',
      );
      expect(File(file).existsSync(), isTrue);
      final raw = await databaseFactoryFfi.openDatabase(file);
      await raw.setVersion(12);
      await raw.close();

      final upgraded = await LocalDatabase.open();
      addTearDown(upgraded.close);
      final row = (await upgraded.get('campaigns', 'c1'))!;
      expect(row['title'], 'Marsh Lights');
      expect(row['user_character_id'], 'pc');
      expect(row.containsKey('story_kind'), isFalse);
      expect(campaignStoryKind(row), 'player');
      expect(isGameMasterStory(row), isFalse);
      expect(storyKindProblem(row), isNull);

      final check = await databaseFactoryFfi.openDatabase(file);
      addTearDown(check.close);
      expect(await check.getVersion(), LocalDatabase.schemaVersion);
    },
  );

  test(
    'a schema 14 database upgrades with its game master story unchanged (#784)',
    () async {
      expect(LocalDatabase.schemaVersion, greaterThanOrEqualTo(15));
      final first = await LocalDatabase.open();
      await first.put('campaigns', 'g1', {
        'id': 'g1',
        'title': 'Marsh Lights',
        'premise': 'Lights over the marsh.',
        'story_kind': 'game_master',
        'play_style': 'narrative',
      });
      await first.close();

      final file = path.join(
        (await getApplicationSupportDirectory()).path,
        'azerpg.sqlite3',
      );
      final raw = await databaseFactoryFfi.openDatabase(file);
      await raw.setVersion(14);
      await raw.close();

      final upgraded = await LocalDatabase.open();
      addTearDown(upgraded.close);
      final row = (await upgraded.get('campaigns', 'g1'))!;
      expect(row['title'], 'Marsh Lights');
      expect(row['play_style'], 'narrative');
      expect(isGameMasterStory(row), isTrue);
      // A story may now play the rules style.
      await upgraded.put('campaigns', 'g1', {...row, 'play_style': 'rules'});
      expect(
        storyKindProblem((await upgraded.get('campaigns', 'g1'))!),
        isNull,
      );

      final check = await databaseFactoryFfi.openDatabase(file);
      addTearDown(check.close);
      expect(await check.getVersion(), LocalDatabase.schemaVersion);
    },
  );

  test('a build of schema 14 refuses what this one saves (#784)', () async {
    // The older build's check is the version: a database one above its own
    // is a newer one, so a story that plays the rules is never read by it.
    expect(LocalDatabase.schemaVersion, greaterThan(14));
    final first = await LocalDatabase.open();
    await first.close();
    final file = path.join(
      (await getApplicationSupportDirectory()).path,
      'azerpg.sqlite3',
    );
    final raw = await databaseFactoryFfi.openDatabase(file);
    addTearDown(raw.close);
    expect(await raw.getVersion(), greaterThan(14));
  });
}
