import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeTurnStreamClient extends TurnStreamClient {
  FakeTurnStreamClient(this._chunks) : super(baseUrl: 'http://test');
  final List<String> _chunks;
  @override
  Stream<String> streamTurn({
    required String campaignId,
    required String playerInput,
  }) async* {
    yield* Stream.fromIterable(_chunks);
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
}
