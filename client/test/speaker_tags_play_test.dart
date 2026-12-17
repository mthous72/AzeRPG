// A speaker tag never shows on the play screen (#895): not while the reply
// streams in (a half-written tag included), and not once the turn is saved.
import 'dart:async';

import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';
import 'support/settle.dart';

const _stored = 'Rain. {{c1}}"Stay here," Mara said. {{?}}"Hm."';
const _clean = 'Rain. "Stay here," Mara said. "Hm."';

class _TaggedProvider extends FakeTurnProvider {
  // ignore: close_sinks - the fake's stream, ended by the test that drives it
  final controller = StreamController<String>();
  bool saved = false;

  @override
  Future<List<TurnRecord>> loadTurns(String campaignId) async => [
    if (saved)
      TurnRecord(id: turnIds.last!, playerInput: 'knock', narration: _stored),
  ];

  @override
  Stream<TurnEvent> play(String playerInput, String? turnId) =>
      controller.stream.map(TurnNarration.new);
}

bool _showsTag(WidgetTester tester) => tester
    .widgetList<RichText>(find.byType(RichText))
    .any((widget) => widget.text.toPlainText().contains('{{'));

void main() {
  testWidgets('hides tags while streaming and after the turn is saved', (
    tester,
  ) async {
    final provider = _TaggedProvider();
    await tester.pumpWidget(
      MaterialApp(
        home: ConversationPage(
          campaignId: 'campaign',
          cache: SecureStorageCacheStore(MemoryStorage()),
          streamClient: provider.client,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'knock');
    await tester.tap(find.byTooltip('Send'));
    await tester.pump();

    provider.controller.add('Rain. {{c');
    await tester.pump();
    expect(_showsTag(tester), isFalse);
    expect(find.textContaining('Rain.', findRichText: true), findsOneWidget);

    provider.controller.add('1}}"Stay here," Mara said. {{?}}"Hm."');
    await tester.pump();
    expect(_showsTag(tester), isFalse);

    provider.saved = true;
    await provider.controller.close();
    await settle(tester);
    expect(_showsTag(tester), isFalse);
    expect(find.text(_clean, findRichText: true), findsOneWidget);
  });
}
