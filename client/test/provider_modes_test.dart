// Creating a campaign and playing one turn in each provider mode (#111).
import 'dart:convert';

import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'support/app_storage.dart';
import 'support/sse.dart';
import 'support/turn_stream.dart';
import 'support/fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  useIsolatedAppStorage();

  test('provider mode parsing: unknown names are offline', () {
    expect(ProviderMode.parse(' Direct '), ProviderMode.direct);
    expect(ProviderMode.parse('offline'), ProviderMode.offline);
    expect(ProviderMode.parse('unknown'), ProviderMode.offline);
    // Every build keeps its campaigns on the device (ADR-010).
    expect(ProviderMode.parse('backend'), ProviderMode.offline);
    expect(ProviderMode.values, [ProviderMode.offline, ProviderMode.direct]);
  });

  test('with no define, debug builds are offline and release builds direct '
      '(#438)', () {
    expect(ProviderMode.resolve('', debugBuild: true), ProviderMode.offline);
    expect(ProviderMode.resolve('', debugBuild: false), ProviderMode.direct);
    expect(ProviderMode.resolve('  ', debugBuild: false), ProviderMode.direct);
    // The define wins in any build.
    expect(
      ProviderMode.resolve('offline', debugBuild: false),
      ProviderMode.offline,
    );
    expect(
      ProviderMode.resolve('direct', debugBuild: true),
      ProviderMode.direct,
    );
    // Any other name is offline, as parse reads it (ADR-010).
    expect(
      ProviderMode.resolve('backend', debugBuild: false),
      ProviderMode.offline,
    );
  });

  test('flutter test runs offline (#438)', () {
    expect(kDebugMode, isTrue);
    expect(configuredProviderMode, isEmpty);
    expect(configuredMode, ProviderMode.offline);
  });

  group('direct mode', () {
    late LocalDatabase database;
    late InMemorySecureKeyStore keyStore;

    setUp(() async {
      database = await LocalDatabase.open();
      keyStore = InMemorySecureKeyStore();
      await keyStore.writeOpenRouterKey('sk-direct');
    });

    tearDown(() => database.close());

    test('streams the turn from OpenRouter and saves it locally', () async {
      final campaignId = await seedLocalCampaign(database);
      final bodies = <Map<String, dynamic>>[];
      final headers = <Map<String, String>>[];
      final openRouter = OpenRouterClient(
        keyStore: keyStore,
        httpClient: MockClient.streaming((request, body) async {
          headers.add(request.headers);
          bodies.add(
            jsonDecode(await utf8.decoder.bind(body).join())
                as Map<String, dynamic>,
          );
          return sseResponse([
            openRouterDelta('{"narration": "Edrin raises '),
            openRouterDelta(
              'the gate.", "proposals": []}',
              finishReason: 'stop',
            ),
            'data: [DONE]',
          ]);
        }),
      );
      final turns = TurnStreamClient(
        mode: ProviderMode.direct,
        localDatabase: database,
        openRouterClient: openRouter,
      );

      final narration = await turns
          .streamTurn(
            campaignId: campaignId,
            playerInput: 'ask Edrin',
            turnId: 't-1',
          )
          .join();

      expect(narration, 'Edrin raises the gate.');
      expect(headers.single['Authorization'], 'Bearer sk-direct');
      final messages = bodies.single['messages'] as List<dynamic>;
      // One system message, then one user message (#527).
      expect([for (final m in messages) m['role']], ['system', 'user']);
      expect(messages[1]['content'], contains('Primary NPC: Edrin'));
      expect(
        messages.last['content'],
        contains('Player action: ask Edrin\n\nDo not echo the player action.'),
      );
      final saved = await turns.loadTurns(campaignId);
      expect(saved.single.narration, 'Edrin raises the gate.');
      expect(await turns.loadRecap(campaignId), contains('1 turn'));

      // Retrying the finished turn replays it without a second request.
      final replay = await turns
          .streamTurn(
            campaignId: campaignId,
            playerInput: 'ask Edrin',
            turnId: 't-1',
          )
          .join();
      expect(replay, 'Edrin raises the gate.');
      expect(bodies, hasLength(1));
    });

    test('a reply cut off after its story keeps the story (#481)', () async {
      final campaignId = await seedLocalCampaign(database);
      final turns = TurnStreamClient(
        mode: ProviderMode.direct,
        localDatabase: database,
        openRouterClient: OpenRouterClient(
          keyStore: keyStore,
          httpClient: MockClient.streaming(
            (_, _) async => sseResponse([
              openRouterDelta('Edrin begins to', finishReason: 'length'),
            ]),
          ),
        ),
      );

      await turns
          .streamTurn(campaignId: campaignId, playerInput: 'wait')
          .drain();

      final saved = await turns.loadTurns(campaignId);
      expect(saved.single.narration, 'Edrin begins to');
    });

    test('a reply cut off before any story fails the turn', () async {
      final campaignId = await seedLocalCampaign(database);
      final turns = TurnStreamClient(
        mode: ProviderMode.direct,
        localDatabase: database,
        openRouterClient: OpenRouterClient(
          keyStore: keyStore,
          httpClient: MockClient.streaming(
            (_, _) async =>
                sseResponse([openRouterDelta('', finishReason: 'length')]),
          ),
        ),
      );

      await expectLater(
        turns.streamTurn(campaignId: campaignId, playerInput: 'wait').drain(),
        throwsA(
          isA<TurnStreamException>().having(
            (e) => e.message,
            'message',
            contains('cut off'),
          ),
        ),
      );
      expect(await turns.loadTurns(campaignId), isEmpty);
    });

    test('without a stored key the turn fails clearly', () async {
      final campaignId = await seedLocalCampaign(database);
      final turns = TurnStreamClient(
        mode: ProviderMode.direct,
        localDatabase: database,
        openRouterClient: OpenRouterClient(keyStore: InMemorySecureKeyStore()),
      );

      await expectLater(
        turns.streamTurn(campaignId: campaignId, playerInput: 'wait').drain(),
        throwsA(
          isA<TurnStreamException>().having(
            (e) => e.message,
            'message',
            contains('not configured'),
          ),
        ),
      );
    });
  });
}
