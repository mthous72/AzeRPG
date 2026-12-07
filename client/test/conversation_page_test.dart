import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeTurnStreamClient extends TurnStreamClient {
  FakeTurnStreamClient(this._chunks) : super(baseUrl: 'http://test');
  final List<String> _chunks;
  @override
  Stream<TurnStreamUpdate> streamTurn({
    required String campaignId,
    required String playerInput,
  }) async* {
    yield* Stream.fromIterable(
      _chunks.map((chunk) => TurnStreamUpdate(text: chunk)),
    );
  }
}

class RetryingTurnStreamClient extends TurnStreamClient {
  RetryingTurnStreamClient() : super(baseUrl: 'http://test');
  var calls = 0;

  @override
  Stream<String> streamTurn({
    required String campaignId,
    required String playerInput,
  }) async* {
    calls += 1;
    if (calls == 1) {
      throw const TurnStreamException('temporary failure');
    }
    yield const TurnStreamUpdate(text: 'Recovered narration.');
  }
}



class StateTurnStreamClient extends TurnStreamClient {
  StateTurnStreamClient() : super(baseUrl: 'http://test');
  @override
  Stream<TurnStreamUpdate> streamTurn({
    required String campaignId,
    required String playerInput,
  }) async* {
    yield const TurnStreamUpdate(text: 'Narration.');
    yield const TurnStreamUpdate(appliedUpdateIds: ['update']);
  }
}

class FailingTurnStreamClient extends TurnStreamClient {
  FailingTurnStreamClient() : super(baseUrl: 'http://test');
  @override
  Stream<String> streamTurn({
    required String campaignId,
    required String playerInput,
  }) async* {
    throw const TurnStreamException('The turn stream disconnected');
  }
}

void main() {
  testWidgets('submits actions and renders streamed narration', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: ConversationPage(
        campaignId: 'campaign',
        streamClient: FakeTurnStreamClient(['The door', ' opens.']),
      ),
    ));
    await tester.enterText(find.byType(TextField), 'open the door');
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();
    expect(find.text('open the door'), findsOneWidget);
    expect(find.text('The door opens.'), findsOneWidget);
  });

  testWidgets('shows disconnected state and allows dismissal', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: ConversationPage(
        campaignId: 'campaign',
        streamClient: FailingTurnStreamClient(),
      ),
    ));
    await tester.enterText(find.byType(TextField), 'wait');
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();
    expect(find.text('The turn stream disconnected'), findsOneWidget);
    await tester.tap(find.text('Dismiss'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('The turn stream disconnected'), findsNothing);
  });

  testWidgets(
    'retry replaces the failed attempt instead of duplicating it',
    (tester) async {
      final client = RetryingTurnStreamClient();
      await tester.pumpWidget(MaterialApp(
        home: ConversationPage(
          campaignId: 'campaign',
          streamClient: client,
        ),
      ));
      await tester.enterText(find.byType(TextField), 'try again');
      await tester.tap(find.byTooltip('Send'));
      await tester.pumpAndSettle();
      expect(find.text('try again'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('try again'), findsOneWidget);
      expect(find.text('Recovered narration.'), findsOneWidget);
    },
  );
  testWidgets(
    'renders structured state outcomes separately',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ConversationPage(
            campaignId: 'campaign',
            streamClient: StateTurnStreamClient(),
          ),
        ),
      );
      await tester.enterText(find.byType(TextField), 'open the gate');
      await tester.tap(find.byTooltip('Send'));
      await tester.pumpAndSettle();
      expect(find.text('Narration.'), findsOneWidget);
      expect(find.text('State outcomes'), findsOneWidget);
      expect(find.text('Applied state updates: 1'), findsOneWidget);
    },
  );
}
