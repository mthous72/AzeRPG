// Turn providers per mode, and the typed events they send (#153).

import 'dart:convert';

import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/services/campaigns/campaign_model_settings_service.dart';
import 'package:azerpg_client/services/diagnostic_logger.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:azerpg_client/services/local_cache.dart';

import 'support/app_storage.dart';
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/sse.dart';
import 'support/turn_stream.dart';

/// Plays scripted events and saves the turn under [savedId].
class _ScriptedProvider implements TurnProvider {
  _ScriptedProvider(this.events, {this.savedId});

  final List<TurnEvent> events;
  final String? savedId;

  @override
  Stream<TurnEvent> stream(
    TurnTrace trace, {
    required String campaignId,
    required String playerInput,
    String? turnId,
    bool opening = false,
    Future<void>? abortTrigger,
  }) async* {
    for (final event in events) {
      yield event;
    }
    trace.savedTurnId = savedId;
  }

  @override
  Future<List<TurnRecord>> loadTurns(String campaignId) async => const [];

  @override
  Future<CurrentScene?> loadScene(String campaignId) async => null;

  @override
  Future<String?> loadPlace(String campaignId) async => null;

  @override
  Future<List<String>> loadStatus(String campaignId) async => const [];

  @override
  Future<bool> canUndoLastTurn(String campaignId) async => false;

  @override
  Future<TurnRecord?> undoLastTurn(String campaignId) async => null;

  @override
  Future<String> loadRecap(String campaignId) async => '';
}

void main() {
  useIsolatedAppStorage();

  test(
    'a client logs its provider mode and reports the saved turn ID',
    () async {
      final records = <DiagnosticRecord>[];
      final client = TurnStreamClient.withProvider(
        _ScriptedProvider(const [
          TurnEvent.narration('Hello'),
        ], savedId: 'turn-9'),
        mode: ProviderMode.direct,
        logger: DiagnosticLogger(sink: records.add),
      );

      await client.streamTurn(campaignId: 'c', playerInput: 'hi').drain<void>();

      expect(client.lastRequestId, 'turn-9');
      final event = records.single.fields;
      expect(event['provider_mode'], 'direct');
      expect(event['outcome'], 'ok');
      expect(event['chunks'], 1);
    },
  );

  test(
    'a direct turn logs the model it asked for, read each turn (#334)',
    () async {
      final database = await LocalDatabase.open();
      addTearDown(database.close);
      final keyStore = InMemorySecureKeyStore();
      await keyStore.writeOpenRouterKey('sk-direct');
      final requested = <Object?>[];
      final records = <DiagnosticRecord>[];
      final client = TurnStreamClient(
        mode: ProviderMode.direct,
        localDatabase: database,
        logger: DiagnosticLogger(sink: records.add),
        openRouterClient: OpenRouterClient(
          keyStore: keyStore,
          httpClient: MockClient.streaming((request, body) async {
            final json = jsonDecode(await utf8.decoder.bind(body).join());
            requested.add((json as Map)['model']);
            return sseResponse([
              openRouterDelta(
                storyReply('The tide turns.'),
                finishReason: 'stop',
              ),
              openRouterDone,
            ]);
          }),
        ),
      );
      final campaignId = await seedLocalCampaign(database);
      Future<void> play(String turnId) => client
          .streamTurn(
            campaignId: campaignId,
            playerInput: 'wait',
            turnId: turnId,
          )
          .drain<void>();
      List<Object?> logged() => [
        for (final record in records)
          if (record.fields['event'] == 'turn_stream') record.fields['model'],
      ];

      await play('t-1');
      await CampaignModelSettingsService(database).set(
        campaignId,
        const CampaignModelSettings(model: 'anthropic/claude-3.5-sonnet'),
      );
      await play('t-2');
      // A replayed turn sends no request, so it names no model.
      await play('t-1');

      expect(requested, [
        'deepseek/deepseek-v4.1-flash-1214',
        'anthropic/claude-3.5-sonnet',
      ]);
      expect(logged(), [
        'deepseek/deepseek-v4.1-flash-1214',
        'anthropic/claude-3.5-sonnet',
        null,
      ]);
    },
  );

  test('an offline retry of a saved turn is logged as replayed', () async {
    final database = await LocalDatabase.open();
    final records = <DiagnosticRecord>[];
    final client = TurnStreamClient(
      mode: ProviderMode.offline,
      localDatabase: database,
      logger: DiagnosticLogger(sink: records.add),
    );
    final campaignId = 'replay-${DateTime.now().microsecondsSinceEpoch}';
    await saveCampaignRows(database, campaignId);

    for (var i = 0; i < 2; i++) {
      await client
          .streamTurn(campaignId: campaignId, playerInput: 'look', turnId: 't')
          .drain<void>();
    }

    final turns = records
        .map((record) => record.fields)
        .where((fields) => fields['event'] == 'turn_stream')
        .toList();
    expect(turns.map((fields) => fields['replayed']), [false, true]);
    // Offline turns ask no model.
    expect(turns.map((fields) => fields.containsKey('model')), [true, true]);
    expect(turns.map((fields) => fields['model']), [null, null]);
    expect(client.lastRequestId, 't');
    expect(await client.loadTurns(campaignId), hasLength(1));
  });

  testWidgets('the conversation shows a turn\'s state outcomes', (
    tester,
  ) async {
    final client = TurnStreamClient.withProvider(
      _ScriptedProvider(const [
        TurnEvent.narration('The gate opens.'),
        TurnEvent.stateOutcome('Gate opened'),
      ]),
      mode: ProviderMode.direct,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: ConversationPage(
          campaignId: 'c',
          streamClient: client,
          cache: SecureStorageCacheStore(MemoryStorage()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'open the gate');
    await tester.tap(find.byTooltip('Send'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Gate opened'), findsOneWidget);
  });
}
