import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/campaign_api_client.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
    const MethodChannel('plugins.flutter.io/path_provider'),
    (call) async => Directory.systemTemp.path,
  );

  test('offline provider persists deterministic turns and recap', () async {
    final database = await LocalDatabase.open();
    final campaignId = 'offline-test-${DateTime.now().microsecondsSinceEpoch}';
    final client = TurnStreamClient(
      baseUrl: '',
      providerMode: 'offline',
      localDatabase: database,
      offlineSeed: 42,
    );

    final chunks = await client
        .streamTurn(campaignId: campaignId, playerInput: 'look around')
        .toList();
    final turns = await client.loadTurns(campaignId);

    expect(chunks.join(), contains('look around'));
    expect(turns, hasLength(1));
    expect(turns.single['sequence'], 1);
    expect(await client.loadRecap(campaignId), contains('1 turn'));

    await client
        .streamTurn(campaignId: campaignId, playerInput: 'walk')
        .toList();
    final snapshots = await database.listCampaignItems('snapshots', campaignId);
    final api = CampaignApiClient(baseUrl: '', localDatabase: database);
    await api.restoreSnapshot(
        campaignId: campaignId, snapshotId: snapshots.first['id'] as String);
    expect(await client.loadTurns(campaignId), hasLength(1));
    await database.close();
  });
  test('playing after a restore lists one snapshot per turn', () async {
    final database = await LocalDatabase.open();
    final campaignId = 'restore-test-${DateTime.now().microsecondsSinceEpoch}';
    final client = TurnStreamClient(
      baseUrl: '',
      providerMode: 'offline',
      localDatabase: database,
      offlineSeed: 7,
    );
    final api = CampaignApiClient(baseUrl: '', localDatabase: database);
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

    final sequences = (await api.listSnapshots(campaignId))
        .map((s) => s.sequence)
        .toList()
      ..sort();
    expect(sequences, [1, 2, 3]);
    final turns = await client.loadTurns(campaignId);
    expect(turns.map((turn) => turn['player_input']), ['look', 'run', 'hide']);
    await database.close();
  });
}
