import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:azerpg_client/services/local_database.dart';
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
    );

    final chunks = await client
        .streamTurn(campaignId: campaignId, playerInput: 'look around')
        .toList();
    final turns = await client.loadTurns(campaignId);

    expect(chunks.join(), contains('look around'));
    expect(turns, hasLength(1));
    expect(turns.single['sequence'], 1);
    expect(await client.loadRecap(campaignId), contains('1 turn'));
    await database.close();
  });
}
