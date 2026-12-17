import 'package:flutter_test/flutter_test.dart';

import 'package:azerpg_client/services/diagnostic_logger.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';

import 'support/app_storage.dart';
import 'support/campaign_rows.dart';
import 'support/turn_stream.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  useIsolatedAppStorage();

  test('offline provider persists deterministic turns and recap', () async {
    final database = await LocalDatabase.open();
    final campaignId = 'offline-test-${DateTime.now().microsecondsSinceEpoch}';
    await saveCampaignRows(database, campaignId);
    final client = TurnStreamClient(
      mode: ProviderMode.offline,
      localDatabase: database,
      offlineSeed: 42,
    );

    final chunks = await client
        .streamTurn(campaignId: campaignId, playerInput: 'look around')
        .toList();
    final turns = await client.loadTurns(campaignId);

    expect(chunks.join(), contains('look around'));
    expect(turns, hasLength(1));
    expect(turns.single.sequence, 1);
    expect(await client.loadRecap(campaignId), contains('1 turn'));

    await client
        .streamTurn(campaignId: campaignId, playerInput: 'walk')
        .toList();
    final snapshots = await database.listCampaignItems('snapshots', campaignId);
    final api = LocalCampaignStore.fromDatabase(database);
    await api.restoreSnapshot(
      campaignId: campaignId,
      snapshotId: snapshots.first['id'] as String,
    );
    expect(await client.loadTurns(campaignId), hasLength(1));
    await database.close();
  });
  test(
    'an offline turn asks no model, so its event names none (#334)',
    () async {
      final database = await LocalDatabase.open();
      addTearDown(database.close);
      final campaignId = 'model-test-${DateTime.now().microsecondsSinceEpoch}';
      await saveCampaignRows(database, campaignId);
      final records = <DiagnosticRecord>[];
      final client = TurnStreamClient(
        mode: ProviderMode.offline,
        localDatabase: database,
        logger: DiagnosticLogger(sink: records.add),
      );

      await client
          .streamTurn(campaignId: campaignId, playerInput: 'look')
          .drain<void>();

      final turn = records.single.fields;
      expect(turn['event'], 'turn_stream');
      expect(turn.containsKey('model'), isTrue);
      expect(turn['model'], isNull);
    },
  );

  test(
    'retrying a saved offline turn replays it without saving it again',
    () async {
      final database = await LocalDatabase.open();
      final campaignId = 'replay-test-${DateTime.now().microsecondsSinceEpoch}';
      await saveCampaignRows(database, campaignId);
      final client = TurnStreamClient(
        mode: ProviderMode.offline,
        localDatabase: database,
        offlineSeed: 3,
      );

      // Stop listening after the first chunk, as an interrupted turn would.
      await client
          .streamTurn(
            campaignId: campaignId,
            playerInput: 'open the gate',
            turnId: 'turn-1',
          )
          .first;
      final retried = await client
          .streamTurn(
            campaignId: campaignId,
            playerInput: 'open the gate',
            turnId: 'turn-1',
          )
          .join();
      final turns = await client.loadTurns(campaignId);

      expect(turns, hasLength(1));
      expect(turns.single.id, 'turn-1');
      expect(turns.single.sequence, 1);
      expect(retried, turns.single.narration);
      expect(
        await database.listCampaignItems('snapshots', campaignId),
        hasLength(1),
      );
      await database.close();
    },
  );
  test('playing after a restore lists one snapshot per turn', () async {
    final database = await LocalDatabase.open();
    final campaignId = 'restore-test-${DateTime.now().microsecondsSinceEpoch}';
    await saveCampaignRows(database, campaignId);
    final client = TurnStreamClient(
      mode: ProviderMode.offline,
      localDatabase: database,
      offlineSeed: 7,
    );
    final api = LocalCampaignStore.fromDatabase(database);
    Future<void> play(String action) =>
        client.streamTurn(campaignId: campaignId, playerInput: action).toList();

    await play('look');
    await play('walk');
    final first = (await api.listSnapshots(campaignId))
        .singleWhere((snapshot) => snapshot.sequence == 1);
    await api.restoreSnapshot(campaignId: campaignId, snapshotId: first.id);

    expect((await api.listSnapshots(campaignId)).map((s) => s.sequence), [1]);

    await play('run');
    await play('hide');

    final sequences = (await api.listSnapshots(
      campaignId,
    )).map((s) => s.sequence).toList()..sort();
    expect(sequences, [1, 2, 3]);
    final turns = await client.loadTurns(campaignId);
    expect(turns.map((turn) => turn.playerInput), ['look', 'run', 'hide']);
    await database.close();
  });

  test(
    'restoring to the opening leaves it, and no second opening plays',
    () async {
      final database = await LocalDatabase.open();
      final campaignId =
          'opening-test-${DateTime.now().microsecondsSinceEpoch}';
      await saveCampaignRows(database, campaignId);
      final client = TurnStreamClient(
        mode: ProviderMode.offline,
        localDatabase: database,
        offlineSeed: 5,
      );
      final api = LocalCampaignStore.fromDatabase(database);
      Future<String> open(String turnId) => client
          .streamTurnEvents(
            campaignId: campaignId,
            playerInput: '',
            turnId: turnId,
            opening: true,
          )
          .map((event) => event is TurnNarration ? event.text : '')
          .join();

      final opening = await open('opening-1');
      await client
          .streamTurn(campaignId: campaignId, playerInput: 'look')
          .toList();
      final first = (await api.listSnapshots(campaignId))
          .singleWhere((snapshot) => snapshot.sequence == 1);
      await api.restoreSnapshot(campaignId: campaignId, snapshotId: first.id);

      final turns = await client.loadTurns(campaignId);
      expect(turns, hasLength(1));
      expect(turns.single.id, 'opening-1');
      expect(turns.single.playerInput, '');
      expect(turns.single.narration, opening);
      expect(opening, startsWith('Offline opening: '));

      expect(await open('opening-2'), isEmpty);
      expect(await client.loadTurns(campaignId), hasLength(1));
      await database.close();
    },
  );
}
