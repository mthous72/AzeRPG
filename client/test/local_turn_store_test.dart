// A local turn is saved with its snapshot and recap in one transaction,
// looked up by ID, and replayed on retry in one place (#205).
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/offline_turn_provider.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_storage.dart';
import 'support/campaign_rows.dart';
import 'support/memory_database.dart';

/// Counts whole-table reads.
class CountingDatabase extends MemoryDatabase {
  int lists = 0;

  @override
  Future<List<Map<String, dynamic>>> list(String table) {
    lists++;
    return super.list(table);
  }
}

void main() {
  late CountingDatabase database;
  late LocalTurnStore store;
  late OfflineTurnProvider provider;

  setUp(() async {
    database = CountingDatabase();
    await saveCampaignRows(database, 'c');
    store = LocalTurnStore(database, recapLabel: 'Offline recap');
    provider = OfflineTurnProvider(store: store, seed: 3);
  });

  Future<List<String>> play(String input, {String? turnId, TurnTrace? trace}) =>
      provider
          .stream(
            trace ?? TurnTrace('r'),
            campaignId: 'c',
            playerInput: input,
            turnId: turnId,
          )
          .map((event) => (event as TurnNarration).text)
          .toList();

  group('saving a turn', () {
    test('saves the turn, its snapshot and the recap together', () async {
      await play('look', turnId: 't1');

      expect(database.tables['turns']!.keys, ['t1']);
      expect(database.tables['snapshots']!['snapshot-t1']!['sequence'], 1);
      final recap = database.tables['recaps']!['c']!;
      expect(recap['through_sequence'], 1);
      expect(recap['summary'], database.tables['turns']!['t1']!['recap']);
    });

    test(
      'saves nothing when the transaction fails, and a retry plays it once',
      () async {
        database.failNextChanges = true;

        await expectLater(play('look', turnId: 't1'), throwsStateError);
        expect(database.tables['turns'], isNull);
        expect(database.tables['snapshots'], isNull, reason: 'no orphan');
        expect(database.tables['recaps'], isNull);

        await play('look', turnId: 't1');
        expect(database.tables['turns']!.keys, ['t1']);
        expect(database.tables['snapshots']!.keys, ['snapshot-t1']);
      },
    );
  });

  group('replay', () {
    test('a saved turn is replayed, not played again', () async {
      final first = await play('look', turnId: 't1');
      final trace = TurnTrace('retry');

      final again = await play('look', turnId: 't1', trace: trace);

      expect(again.join(), first.join());
      expect(trace.replayed, isTrue);
      expect(trace.savedTurnId, 't1');
      expect(database.tables['turns']!.length, 1);
    });

    test('only a turn of the same campaign is replayed', () {
      final trace = TurnTrace('r');
      final existing = [
        {'id': 't1', 'campaign_id': 'c', 'narration': 'Saved.'},
      ];

      expect(store.replay(trace, existing, null), isNull);
      expect(store.replay(trace, existing, 't2'), isNull);
      expect(trace.replayed, isFalse);
      final event = store.replay(trace, existing, 't1');
      expect((event! as TurnNarration).text, 'Saved.');
      expect(trace.replayed, isTrue);
    });
  });

  test(
    'campaigns and characters are read by ID, not by listing the table',
    () async {
      await database.put('campaigns', 'c', {'id': 'c', 'title': 'Ash Coast'});
      await database.put('characters', 'u', {'id': 'u', 'name': 'Mara'});

      expect((await store.campaign('c'))?['title'], 'Ash Coast');
      expect((await store.character('c', 'u'))?['name'], 'Mara');
      expect(await store.character('c', 'missing'), isNull);
      expect(await store.character('c', null), isNull);
      expect(database.lists, 0);
    },
  );

  group('the device database', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    useIsolatedAppStorage(perTest: true, prefix: 'azerpg-turn-store');

    test('gets a row by ID', () async {
      final local = await LocalDatabase.open();
      await local.put('characters', 'u', {'id': 'u', 'name': 'Mara'});

      expect(await local.get('characters', 'u'), {'id': 'u', 'name': 'Mara'});
      expect(await local.get('characters', 'nobody'), isNull);
    });

    test('saves a turn with its snapshot and recap', () async {
      final local = await LocalDatabase.open();
      await saveCampaignRows(local, 'c');
      final offline = OfflineTurnProvider(
        store: LocalTurnStore(local, recapLabel: 'Offline recap'),
      );

      await offline
          .stream(TurnTrace('r'), campaignId: 'c', playerInput: 'look')
          .drain<void>();

      expect(await local.listCampaignItems('turns', 'c'), hasLength(1));
      expect(await local.listCampaignItems('snapshots', 'c'), hasLength(1));
      expect(await LocalRecapRepository(local).read('c'), isNotNull);
    });
  });
}
