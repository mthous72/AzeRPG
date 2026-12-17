// Leaving the play screen while a turn is playing asks first (#536):
// leaving disposes the controller, which would stop the turn.
import 'dart:async';

import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';
import 'support/settle.dart';

const _turnTitle = 'Stop this turn and leave?';
const _openingTitle = 'Stop the opening scene and leave?';

/// Each turn narrates what is added to [live], which the test closes to end
/// it; the turn is then saved under its turn ID. [cancelled] says whether
/// the turn's stream was stopped before it ended.
class _LiveProvider extends FakeTurnProvider {
  _LiveProvider({super.turns});

  // ignore: close_sinks - ended by the tests that drive it
  StreamController<String>? live;
  var cancelled = false;

  @override
  Stream<TurnEvent> play(String playerInput, String? turnId) {
    final opening = openings.last;
    final text = StringBuffer();
    // ignore: close_sinks - ended by the tests through live
    final source = live = StreamController<String>();
    final events = StreamController<TurnEvent>();
    late final StreamSubscription<String> chunks;
    var ended = false;
    events.onListen = () => chunks = source.stream.listen(
      (chunk) {
        text.write(chunk);
        events.add(TurnEvent.narration(chunk));
      },
      onDone: () {
        ended = true;
        turns = [
          ...turns,
          TurnRecord(
            id: turnId!,
            playerInput: opening ? '' : playerInput,
            narration: text.toString(),
          ),
        ];
        unawaited(events.close());
      },
    );
    events.onCancel = () {
      if (!ended) cancelled = true;
      return chunks.cancel();
    };
    return events.stream;
  }
}

/// Opens the play screen on top of a home page, so leaving it goes back.
Future<void> _open(
  WidgetTester tester,
  _LiveProvider provider, {
  bool playOpening = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ConversationPage(
                  campaignId: 'campaign',
                  cache: SecureStorageCacheStore(MemoryStorage()),
                  streamClient: provider.client,
                  playOpening: playOpening,
                ),
              ),
            ),
            child: const Text('Open play'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open play'));
  // An opening holds the stream open, so the page is busy by design.
  await settle(
    tester,
    until: playOpening ? () => provider.openings.isNotEmpty : null,
  );
}

/// Sends "look" and lets the turn start streaming.
Future<void> _startTurn(WidgetTester tester, _LiveProvider provider) async {
  await tester.enterText(find.byType(TextField), 'look');
  await tester.tap(find.byTooltip('Send'));
  await tester.pump();
  await tester.pump();
  provider.live!.add('You look ');
  await tester.pumpAndSettle();
}

/// Sends the stalled turn's next chunk: the stopped stream ends there
/// instead of narrating it, and the turn is not saved.
Future<void> _stalledStops(WidgetTester tester, _LiveProvider provider) async {
  provider.live!.add('more.');
  await settle(tester);
  expect(provider.cancelled, isTrue);
  expect(provider.turns, isEmpty);
}

/// The system Back: the Android back button or gesture.
Future<void> _back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Back during a turn asks first and stays on the play screen', (
    tester,
  ) async {
    final provider = _LiveProvider();
    await _open(tester, provider);
    await _startTurn(tester, provider);

    await _back(tester);
    expect(find.text(_turnTitle), findsOneWidget);
    expect(find.text('Keep playing'), findsOneWidget);
    expect(find.text('Stop and leave'), findsOneWidget);
    expect(find.byType(ConversationPage), findsOneWidget);
    expect(provider.cancelled, isFalse);

    // A second Back closes the dialog (Keep playing), not the screen.
    await _back(tester);
    expect(find.text(_turnTitle), findsNothing);
    expect(find.byType(ConversationPage), findsOneWidget);
    expect(provider.cancelled, isFalse);
  });

  testWidgets('the app bar back arrow asks too', (tester) async {
    final provider = _LiveProvider();
    await _open(tester, provider);
    await _startTurn(tester, provider);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text(_turnTitle), findsOneWidget);
    expect(find.byType(ConversationPage), findsOneWidget);
  });

  testWidgets('Keep playing keeps the turn running; it finishes and saves', (
    tester,
  ) async {
    final provider = _LiveProvider();
    await _open(tester, provider);
    await _startTurn(tester, provider);

    await _back(tester);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).autofocus,
      isTrue,
      reason: 'Keep playing is the default',
    );
    await tester.tap(find.text('Keep playing'));
    await tester.pumpAndSettle();
    expect(find.text(_turnTitle), findsNothing);
    expect(find.byType(ConversationPage), findsOneWidget);

    provider.live!.add('around.');
    await provider.live!.close();
    await settle(tester);
    expect(provider.cancelled, isFalse);
    expect(provider.turns.single.narration, 'You look around.');
    expect(find.text('You look around.'), findsOneWidget);
    expect(find.textContaining('Turn cancelled'), findsNothing);

    // With the turn done, Back leaves straight away.
    await _back(tester);
    expect(find.text(_turnTitle), findsNothing);
    expect(find.byType(ConversationPage), findsNothing);
    expect(find.text('Open play'), findsOneWidget);
  });

  testWidgets('Esc and tapping outside the dialog keep playing', (
    tester,
  ) async {
    final provider = _LiveProvider();
    await _open(tester, provider);
    await _startTurn(tester, provider);

    await _back(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text(_turnTitle), findsNothing);
    expect(find.byType(ConversationPage), findsOneWidget);

    await _back(tester);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.text(_turnTitle), findsNothing);
    expect(find.byType(ConversationPage), findsOneWidget);
    expect(provider.cancelled, isFalse);

    provider.live!.add('around.');
    await provider.live!.close();
    await settle(tester);
    expect(provider.turns.single.narration, 'You look around.');
  });

  testWidgets('Stop and leave cancels the turn and leaves', (tester) async {
    final provider = _LiveProvider();
    await _open(tester, provider);
    await _startTurn(tester, provider);

    await _back(tester);
    await tester.tap(find.text('Stop and leave'));
    await settle(tester);
    // It leaves at once, even with the stream stalled.
    expect(find.text(_turnTitle), findsNothing);
    expect(find.byType(ConversationPage), findsNothing);
    expect(find.text('Open play'), findsOneWidget);

    // The stream stops at its next event, and the turn is not saved.
    await _stalledStops(tester, provider);
    expect(find.text('Open play'), findsOneWidget);
  });

  testWidgets('Back when no turn is playing leaves straight away', (
    tester,
  ) async {
    final provider = _LiveProvider(
      turns: [
        const TurnRecord(id: 't1', playerInput: 'look', narration: 'Rain.'),
      ],
    );
    await _open(tester, provider);
    expect(find.text('Rain.'), findsOneWidget);

    await _back(tester);
    expect(find.text(_turnTitle), findsNothing);
    expect(find.byType(ConversationPage), findsNothing);
    expect(find.text('Open play'), findsOneWidget);
  });

  testWidgets('a page opened on top closes without asking', (tester) async {
    final provider = _LiveProvider();
    await _open(tester, provider);
    await _startTurn(tester, provider);

    Navigator.of(tester.element(find.byType(ConversationPage))).push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('On top')),
      ),
    );
    await tester.pumpAndSettle();
    await _back(tester);
    expect(find.text('On top'), findsNothing);
    expect(find.text(_turnTitle), findsNothing);
    expect(find.byType(ConversationPage), findsOneWidget);
    expect(provider.cancelled, isFalse);
  });

  group('the opening scene', () {
    testWidgets('Back asks with the opening wording', (tester) async {
      final provider = _LiveProvider();
      await _open(tester, provider, playOpening: true);
      expect(provider.openings, [true]);
      provider.live!.add('Edrin waves ');
      await tester.pumpAndSettle();

      await _back(tester);
      expect(find.text(_openingTitle), findsOneWidget);
      expect(find.text(_turnTitle), findsNothing);

      await tester.tap(find.text('Keep playing'));
      await tester.pumpAndSettle();
      provider.live!.add('you over.');
      await provider.live!.close();
      await settle(tester);
      expect(provider.cancelled, isFalse);
      expect(provider.turns.single.narration, 'Edrin waves you over.');
      expect(find.text('Edrin waves you over.'), findsOneWidget);
    });

    testWidgets('Stop and leave stops the opening and leaves', (tester) async {
      final provider = _LiveProvider();
      await _open(tester, provider, playOpening: true);
      provider.live!.add('Edrin waves ');
      await tester.pumpAndSettle();

      await _back(tester);
      await tester.tap(find.text('Stop and leave'));
      await settle(tester);
      expect(find.byType(ConversationPage), findsNothing);
      await _stalledStops(tester, provider);
    });
  });
}
