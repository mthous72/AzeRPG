import 'dart:async';

import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/screens/widgets/play/message_list.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';
import 'support/settle.dart';

/// Streams the narration it is fed, and saves it when the stream closes.
class _StreamingProvider extends FakeTurnProvider {
  // ignore: close_sinks - the fake's stream, ended by the tests that drive it
  final narration = StreamController<String>();
  final _streamed = StringBuffer();

  @override
  Stream<TurnEvent> play(String playerInput, String? turnId) async* {
    await for (final chunk in narration.stream) {
      _streamed.write(chunk);
      yield TurnNarration(chunk);
    }
    turns = [
      ...turns,
      TurnRecord(
        id: turnId!,
        playerInput: playerInput,
        narration: '$_streamed',
      ),
    ];
  }
}

const _first = TurnRecord(
  id: 't1',
  playerInput: 'read the letter',
  narration: '"Trust him," the letter says.',
);
const _second = TurnRecord(
  id: 't2',
  playerInput: 'burn it',
  narration: 'Ash drifts down.',
);

Future<void> _pump(WidgetTester tester, FakeTurnProvider provider) async {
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
}

Finder get _transcript => find.byType(PlayMessageList);

/// The story texts that open with a drop cap.
List<StoryText> _capped(WidgetTester tester) => tester
    .widgetList<StoryText>(find.byType(StoryText))
    .where((text) => text.dropCap)
    .toList();

void main() {
  group('the transcript as book prose (#748)', () {
    testWidgets('has no cards', (tester) async {
      await _pump(tester, FakeTurnProvider(turns: [_first, _second]));

      expect(
        find.descendant(of: _transcript, matching: find.byType(Card)),
        findsNothing,
      );
      expect(find.byType(StoryPassage), findsNWidgets(4));
      final actions = tester
          .widgetList<StoryPassage>(find.byType(StoryPassage))
          .where((passage) => passage.player);
      expect(actions.map((passage) => passage.text), [
        'read the letter',
        'burn it',
      ]);
    });

    testWidgets('the drop cap opens the first narration only', (tester) async {
      final semantics = tester.ensureSemantics();
      await _pump(tester, FakeTurnProvider(turns: [_first, _second]));

      final capped = _capped(tester);
      expect(capped, hasLength(1));
      expect(capped.single.text, _first.narration);
      // The opening quote and the first letter are the drop cap.
      final spans =
          (tester.widget<Text>(find.text(_first.narration)).textSpan!
                  as TextSpan)
              .children!
              .cast<TextSpan>();
      expect(spans.first.text, '"T');
      expect(spans.first.style?.fontFamily, 'IM Fell English');
      // The narration still reads, matches and selects as one text.
      expect(find.text(_first.narration), findsOneWidget);
      expect(find.text(_second.narration), findsOneWidget);
      expect(
        find.bySemanticsLabel('Narrator: ${_first.narration}'),
        findsOneWidget,
      );
      semantics.dispose();
    });

    testWidgets('a narration does not move when its turn finishes streaming', (
      tester,
    ) async {
      final provider = _StreamingProvider();
      await _pump(tester, provider);

      await tester.enterText(find.byType(TextField), 'open the door');
      await tester.tap(find.byTooltip('Send'));
      await tester.pump();
      provider.narration.add('The door ');
      await tester.pump();
      provider.narration.add('opens.');
      await tester.pump();
      await tester.pump();

      const text = 'The door opens.';
      final streaming = tester.getRect(find.text(text));
      // The action shows above its reply while the reply streams.
      final action = tester.getRect(find.text('open the door'));
      // The first narration of the story has the drop cap while it streams.
      expect(_capped(tester).single.text, text);

      await provider.narration.close();
      await settle(tester);

      expect(provider.turns.single.narration, text);
      expect(tester.getRect(find.text(text)), streaming);
      expect(tester.getRect(find.text('open the door')), action);
      expect(_capped(tester).single.text, text);
    });
  });
}
