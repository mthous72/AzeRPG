import 'dart:async';

import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

class MemoryStorage extends FlutterSecureStorage {
  final Map<String, String> values = {};
  @override
  Future<String?> read(
          {required String key,
          IOSOptions? iOptions,
          AndroidOptions? aOptions,
          LinuxOptions? lOptions,
          WebOptions? webOptions,
          MacOsOptions? mOptions,
          WindowsOptions? wOptions}) async =>
      values[key];
  @override
  Future<void> write(
      {required String key,
      required String? value,
      IOSOptions? iOptions,
      AndroidOptions? aOptions,
      LinuxOptions? lOptions,
      WebOptions? webOptions,
      MacOsOptions? mOptions,
      WindowsOptions? wOptions}) async {
    if (value != null) values[key] = value;
  }
}

class FakeTurnStreamClient extends TurnStreamClient {
  FakeTurnStreamClient() : super(baseUrl: 'http://test');
  final controller = StreamController<String>();
  String? lastId;
  bool saved = false;
  @override
  Future<List<Map<String, dynamic>>> loadTurns(String campaignId) async => saved
      ? [
          {
            'id': lastId,
            'player_input': 'open the door',
            'narration': 'The door opens.'
          }
        ]
      : [];
  @override
  Future<String> loadRecap(String campaignId) async => '';
  @override
  Stream<String> streamTurn({
    required String campaignId,
    required String playerInput,
    String? turnId,
  }) =>
      controller.stream;
}

class FailingTurnStreamClient extends TurnStreamClient {
  FailingTurnStreamClient() : super(baseUrl: 'http://test');
  @override
  Future<List<Map<String, dynamic>>> loadTurns(String campaignId) async => [];
  @override
  Future<String> loadRecap(String campaignId) async => '';
  @override
  Stream<String> streamTurn({
    required String campaignId,
    required String playerInput,
    String? turnId,
  }) async* {
    throw const TurnStreamException('The turn stream disconnected');
  }
}

class RecoveryClient extends TurnStreamClient {
  RecoveryClient({this.offline = false}) : super(baseUrl: 'http://test');
  bool offline;
  final ids = <String?>[];
  @override
  Future<List<Map<String, dynamic>>> loadTurns(String campaignId) async {
    if (offline) throw const TurnStreamException('offline');
    if (ids.length > 1) {
      return [
        {'id': ids.last, 'player_input': 'look', 'narration': 'Recovered'}
      ];
    }
    return [];
  }

  @override
  Future<String> loadRecap(String campaignId) async => '';
  @override
  Stream<String> streamTurn(
      {required String campaignId,
      required String playerInput,
      String? turnId}) async* {
    ids.add(turnId);
    if (ids.length == 1) {
      yield 'partial';
      throw const TurnStreamException('Disconnected', requestId: 'req-1');
    }
    yield 'Recovered';
  }
}

class SavedHistoryClient extends RecoveryClient {
  @override
  Future<List<Map<String, dynamic>>> loadTurns(String campaignId) async => [
        {
          'id': 'saved-turn',
          'player_input': 'look',
          'narration': 'Saved narration'
        }
      ];
  @override
  Future<String> loadRecap(String campaignId) async => 'Saved recap';
}

class RestartRecoveryClient extends TurnStreamClient {
  RestartRecoveryClient() : super(baseUrl: 'http://test');
  bool persisted = false;
  String? turnId;

  @override
  Future<List<Map<String, dynamic>>> loadTurns(String campaignId) async {
    if (!persisted) return [];
    return [
      {
        'id': turnId,
        'player_input': 'look',
        'narration': 'Recovered after restart',
      }
    ];
  }

  @override
  Future<String> loadRecap(String campaignId) async =>
      persisted ? 'Recovered recap' : '';

  @override
  Stream<String> streamTurn({
    required String campaignId,
    required String playerInput,
    String? turnId,
  }) async* {
    this.turnId = turnId;
    persisted = true;
    yield 'partial';
    throw const TurnStreamException('The turn stream disconnected',
        requestId: 'restart-1');
  }
}

void main() {
  testWidgets('submits actions and renders streamed narration', (tester) async {
    final client = FakeTurnStreamClient();
    await tester.pumpWidget(MaterialApp(
      home: ConversationPage(
        campaignId: 'campaign',
        storage: MemoryStorage(),
        streamClient: client,
      ),
    ));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'open the door');
    await tester.tap(find.byTooltip('Send'));
    await tester.pump();
    client.controller.add('The door');
    client.controller.add(' opens.');
    client.saved = true;
    await client.controller.close();
    await tester.pumpAndSettle();
    await tester.runAsync(
        () async => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    expect(find.text('open the door'), findsOneWidget);
    expect(find.text('The door opens.'), findsOneWidget);
  });

  testWidgets('shows disconnected state and allows dismissal', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: ConversationPage(
        campaignId: 'campaign',
        storage: MemoryStorage(),
        streamClient: FailingTurnStreamClient(),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'wait');
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();
    expect(find.text('The turn stream disconnected'), findsOneWidget);
    await tester.tap(find.text('Dismiss'));
    await tester.pumpAndSettle();
    expect(find.text('The turn stream disconnected'), findsNothing);
  });
  testWidgets('retry keeps the turn id and discards interrupted narration',
      (tester) async {
    final client = RecoveryClient();
    await tester.pumpWidget(MaterialApp(
        home: ConversationPage(
      campaignId: 'campaign',
      streamClient: client,
      storage: MemoryStorage(),
    )));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'look');
    await tester.tap(find.byTooltip('Send'));
    await tester.pump();
    await tester.runAsync(
        () async => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();
    expect(find.textContaining('Disconnected'), findsOneWidget);
    expect(find.textContaining('req-1'), findsOneWidget);
    expect(find.text('partial'), findsNothing);
    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.runAsync(
        () async => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();
    expect(client.ids.length, 2);
    expect(client.ids[0], client.ids[1]);
    expect(find.text('Recovered'), findsOneWidget);
  });

  testWidgets('loads cached history read-only while offline', (tester) async {
    final storage = MemoryStorage();
    storage.values['campaign_history_campaign'] =
        '{"messages":[{"text":"Saved turn","player":false}],"recap":"Saved recap"}';
    final client = RecoveryClient(offline: true);
    await tester.pumpWidget(MaterialApp(
        home: ConversationPage(
      campaignId: 'campaign',
      streamClient: client,
      storage: storage,
    )));
    await tester.pumpAndSettle();
    expect(find.text('Saved turn'), findsOneWidget);
    expect(find.text('Recap: Saved recap'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, false);
    client.offline = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, true);
  });
  testWidgets('allows cancellation while streaming', (tester) async {
    final client = FakeTurnStreamClient();
    await tester.pumpWidget(MaterialApp(
        home: ConversationPage(
      campaignId: 'campaign',
      streamClient: client,
      storage: MemoryStorage(),
    )));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'look');
    await tester.tap(find.byTooltip('Send'));
    await tester.pump();
    client.controller.add('partial');
    await tester.pump();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Status: cancelled'), findsOneWidget);
    expect(find.text('partial'), findsNothing);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('reports an idle stream timeout', (tester) async {
    final client = FakeTurnStreamClient();
    await tester.pumpWidget(MaterialApp(
        home: ConversationPage(
      campaignId: 'campaign',
      streamClient: client,
      storage: MemoryStorage(),
    )));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'look');
    await tester.tap(find.byTooltip('Send'));
    await tester.pump();
    client.controller.addError(TimeoutException('idle timeout'));
    await tester.runAsync(
        () async => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();
    expect(find.text('Status: timed out'), findsOneWidget);
    expect(find.text('The turn timed out.'), findsOneWidget);
  });
  testWidgets('reload resolves a pending turn already saved by the server',
      (tester) async {
    final storage = MemoryStorage();
    storage.values['campaign_pending_campaign'] =
        '{"input":"look","turnId":"saved-turn"}';
    await tester.pumpWidget(MaterialApp(
        home: ConversationPage(
      campaignId: 'campaign',
      streamClient: SavedHistoryClient(),
      storage: storage,
    )));
    await tester.pumpAndSettle();
    expect(find.text('Saved narration'), findsOneWidget);
    expect(find.text('Recap: Saved recap'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, true);
    expect(find.text('Retry'), findsNothing);
  });

  testWidgets('recovers a persisted interrupted turn after widget restart',
      (tester) async {
    final storage = MemoryStorage();
    final client = RestartRecoveryClient();
    await tester.pumpWidget(MaterialApp(
      home: ConversationPage(
        campaignId: 'campaign',
        storage: storage,
        streamClient: client,
      ),
    ));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'look');
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();
    expect(find.textContaining('disconnected'), findsOneWidget);

    // Simulate the process being torn down and the app being started again.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.pumpWidget(MaterialApp(
      home: ConversationPage(
        campaignId: 'campaign',
        storage: storage,
        streamClient: client,
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Recovered after restart'), findsOneWidget);
    expect(find.text('Recap: Recovered recap'), findsOneWidget);
    expect(find.textContaining('interrupted'), findsNothing);
  });
}
