import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/services/local_database.dart';
import '../lib/services/turn_stream_client.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
    const MethodChannel('plugins.flutter.io/path_provider'),
    (call) async => Directory.systemTemp.path,
  );

  test('offline provider persists deterministic turns and recap', () async {
    final database = await LocalDatabase.open();
    final client = TurnStreamClient(
      baseUrl: '',
      providerMode: 'offline',
      localDatabase: database,
    );

    final chunks = await client
        .streamTurn(campaignId: 'offline-test', playerInput: 'look around')
        .toList();
    final turns = await client.loadTurns('offline-test');

    expect(chunks.join(), contains('look around'));
    expect(turns, hasLength(1));
    expect(turns.single['sequence'], 1);
    expect(await client.loadRecap('offline-test'), contains('1 turn'));
    await database.close();
  });
}
