// Turn providers per mode, and the typed events they send (#153).

import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/services/diagnostic_logger.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:azerpg_client/services/local_cache.dart';

import 'support/app_storage.dart';
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/turn_stream.dart';

/// Plays scripted events and saves the turn under [savedId].
class _ScriptedProvider implements TurnProvider {
  _ScriptedProvider(this.events, {this.savedId});

  final List<TurnEvent> events;
  final String? savedId;

  @override
  Stream<TurnEvent> stream(TurnTrace trace,
      {required String campaignId,
      required String playerInput,
      String? turnId,
      bool opening = false}) async* {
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
  Future<List<String>> loadStatus(String campaignId) async => const [];

  @override
  Future<String> loadRecap(String campaignId) async => '';
}

void main() {
  useIsolatedAppStorage();

  test('a client logs its provider mode and reports the saved turn ID',
      () async {
    final records = <DiagnosticRecord>[];
    final client = TurnStreamClient.withProvider(
      _ScriptedProvider(const [TurnEvent.narration('Hello')],
          savedId: 'turn-9'),
      mode: ProviderMode.direct,
      logger: DiagnosticLogger(sink: records.add),
    );

    await client.streamTurn(campaignId: 'c', playerInput: 'hi').drain<void>();

    expect(client.lastRequestId, 'turn-9');
    final event = records.single.fields;
    expect(event['provider_mode'], 'direct');
    expect(event['outcome'], 'ok');
    expect(event['chunks'], 1);
  });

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
    expect(client.lastRequestId, 't');
    expect(await client.loadTurns(campaignId), hasLength(1));
  });

  testWidgets('the conversation shows a turn\'s state outcomes',
      (tester) async {
    final client = TurnStreamClient.withProvider(
      _ScriptedProvider(const [
        TurnEvent.narration('The gate opens.'),
        TurnEvent.stateOutcome('Gate opened'),
      ]),
      mode: ProviderMode.direct,
    );
    await tester.pumpWidget(MaterialApp(
        home: ConversationPage(
            campaignId: 'c',
            streamClient: client,
            cache: SecureStorageCacheStore(MemoryStorage()))));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'open the gate');
    await tester.tap(find.byTooltip('Send'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Gate opened'), findsOneWidget);
  });
}
