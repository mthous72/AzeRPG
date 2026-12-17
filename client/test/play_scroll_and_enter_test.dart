// The play screen follows the newest text while the player is at the bottom
// (#533), holds a streaming reply in place and ends the turn with its action
// at the top (#755), and Enter in the action box sends (#534).
import 'dart:async';

import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/settings/story_text_size_store.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/settle.dart';

/// Long enough that each turn takes several lines.
const _filler =
    'The rain runs off the slate roofs and the lanterns gutter '
    'along the quay while the gulls argue over the nets. ';

/// [count] played turns, each with a long narration that starts
/// "Narration `<n>`."
List<TurnRecord> _longTurns(int count) => [
  for (var i = 0; i < count; i++)
    TurnRecord(
      id: 't$i',
      playerInput: 'Action $i.',
      narration: 'Narration $i. ${_filler * 3}',
    ),
];

/// Each turn narrates "You `<action>`." and is saved.
class _SavingProvider extends FakeTurnProvider {
  _SavingProvider({super.turns});

  @override
  Stream<TurnEvent> play(String playerInput, String? turnId) async* {
    yield TurnEvent.narration('You $playerInput.');
    turns = [
      ...turns,
      TurnRecord(
        id: turnId!,
        playerInput: playerInput,
        narration: 'You $playerInput.',
      ),
    ];
  }
}

/// Each turn is saved with a reply several screens long, and can be undone,
/// so Regenerate shows (#546).
class _LongReplyProvider extends FakeTurnProvider {
  _LongReplyProvider({super.turns}) {
    undoable = true;
  }

  @override
  Stream<TurnEvent> play(String playerInput, String? turnId) async* {
    final narration = 'Reply ${turnIds.length}. ${_filler * 12}';
    yield TurnEvent.narration(narration);
    turns = [
      ...turns,
      TurnRecord(id: turnId!, playerInput: playerInput, narration: narration),
    ];
  }
}

Future<void> _pumpPlay(
  WidgetTester tester,
  FakeTurnProvider provider, {
  StoryTextSizeStore? textSize,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: ConversationPage(
        campaignId: 'campaign',
        cache: SecureStorageCacheStore(MemoryStorage()),
        streamClient: provider.client,
        textSize: textSize,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// The story list's scroll position.
ScrollPosition _position(WidgetTester tester) =>
    tester.widget<ListView>(find.byType(ListView)).controller!.position;

/// Whether all of [finder]'s text is inside the story list's view.
bool _inView(WidgetTester tester, Finder finder) {
  if (finder.evaluate().isEmpty) return false;
  final view = tester.getRect(find.byType(ListView));
  final rect = tester.getRect(finder.last);
  return rect.top >= view.top - 0.5 && rect.bottom <= view.bottom + 0.5;
}

/// Whether the end of [finder]'s text, its newest words, is in the story
/// list's view.
bool _endInView(WidgetTester tester, Finder finder) {
  if (finder.evaluate().isEmpty) return false;
  final view = tester.getRect(find.byType(ListView));
  final rect = tester.getRect(finder.last);
  return rect.bottom > view.top && rect.bottom <= view.bottom + 0.5;
}

/// Whether [finder]'s text starts at the top of the story list's view: the
/// card's margin and padding below it (#755).
bool _atTop(WidgetTester tester, Finder finder) {
  if (finder.evaluate().isEmpty) return false;
  final view = tester.getRect(find.byType(ListView));
  final top = tester.getRect(finder.last).top - view.top;
  return top >= 0 && top <= 24;
}

/// Lets a turn end: the reload after it needs real time between frames
/// (as in the Undo tests).
Future<void> _finishTurn(WidgetTester tester) async {
  for (var round = 0; round < 3; round++) {
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await waitFor(tester, pageIdle, reason: 'the page to be idle');
  }
  await tester.pumpAndSettle();
}

/// Saves the turn [provider] is playing, as the app does before the stream
/// ends, so the reload after it shows the action.
void _saveTurn(HangingProvider provider, String input, String narration) {
  provider.turns = [
    ...provider.turns,
    TurnRecord(
      id: provider.turnIds.last!,
      playerInput: input,
      narration: narration,
    ),
  ];
}

/// The newest of the [count] long turns whose narration is in view.
Finder _aTurnInView(WidgetTester tester, int count) {
  for (var i = count - 1; i >= 0; i--) {
    final finder = find.textContaining('Narration $i.');
    if (_inView(tester, finder)) return finder;
  }
  throw StateError('no turn in view');
}

/// Whether any of the [count] long turns' narration is in view.
bool _turnInView(WidgetTester tester, int count) =>
    [for (var i = 0; i < count; i++) find.textContaining('Narration $i.')]
        .any((finder) => _inView(tester, finder));

/// Drags the story list down by [by] pixels, scrolling it up.
Future<void> _scrollUp(WidgetTester tester, double by) async {
  await tester.drag(find.byType(ListView), Offset(0, by));
  await tester.pumpAndSettle();
}

void main() {
  group('the story follows the newest text (#533)', () {
    testWidgets('with 40 long turns, the newest is in view after opening', (
      tester,
    ) async {
      await _pumpPlay(tester, FakeTurnProvider(turns: _longTurns(40)));
      expect(_inView(tester, find.textContaining('Narration 39.')), isTrue);
      final position = _position(tester);
      expect(position.pixels, position.maxScrollExtent);
      expect(find.byTooltip('Jump to latest'), findsNothing);
    });

    testWidgets(
      '"Thinking…" is followed, the reply grows in place, and the turn '
      'ends with its action at the top (#755)',
      (tester) async {
        final provider = HangingProvider(turns: _longTurns(40));
        await _pumpPlay(tester, provider);
        await tester.enterText(find.byType(TextField), 'look around');
        await tester.tap(find.byTooltip('Send'));
        await tester.pumpAndSettle();

        provider.events.add(const TurnActivity());
        await tester.pumpAndSettle();
        expect(_inView(tester, find.text('Thinking…')), isTrue);

        var streamed = 'Chunk 0. ${_filler * 3}';
        provider.events.add(TurnEvent.narration(streamed));
        await tester.pumpAndSettle();
        final pixels = _position(tester).pixels;
        final start = tester.getTopLeft(find.text(streamed)).dy;
        expect(
          start,
          lessThan(tester.getRect(find.byType(ListView)).bottom),
          reason: 'the reply starts in view',
        );
        for (var i = 1; i < 8; i++) {
          final chunk = 'Chunk $i. ${_filler * 3}';
          streamed += chunk;
          provider.events.add(TurnEvent.narration(chunk));
          await tester.pumpAndSettle();
          expect(_position(tester).pixels, pixels, reason: 'after chunk $i');
          expect(tester.getTopLeft(find.text(streamed)).dy, start);
        }

        _saveTurn(provider, 'look around', streamed);
        await provider.events.close();
        await _finishTurn(tester);
        expect(_atTop(tester, find.text('look around')), isTrue);
        expect(
          _inView(tester, find.textContaining('Chunk 7.')),
          isFalse,
          reason: 'the reply is longer than the view',
        );
        expect(
          tester.getTopLeft(find.textContaining('Chunk 0.')).dy,
          lessThan(tester.getRect(find.byType(ListView)).bottom),
        );
        expect(find.byTooltip('Jump to latest'), findsOneWidget);
      },
    );

    testWidgets('scrolled up during a stream, the text stays put and the '
        'jump button shows', (tester) async {
      final semantics = tester.ensureSemantics();
      final provider = HangingProvider(turns: _longTurns(40));
      await _pumpPlay(tester, provider);
      await tester.enterText(find.byType(TextField), 'look around');
      await tester.tap(find.byTooltip('Send'));
      await tester.pump();
      provider.events.add(const TurnEvent.narration('The fog lifts. '));
      await tester.pumpAndSettle();

      await _scrollUp(tester, 1500);
      final anchor = _aTurnInView(tester, 40);
      final top = tester.getTopLeft(anchor.last);
      final pixels = _position(tester).pixels;
      expect(find.byTooltip('Jump to latest'), findsOneWidget);
      expect(find.bySemanticsLabel('Jump to latest'), findsOneWidget);

      for (var i = 0; i < 5; i++) {
        provider.events.add(TurnEvent.narration('More $i. $_filler'));
        await tester.pumpAndSettle();
        expect(_position(tester).pixels, pixels);
        expect(tester.getTopLeft(anchor.last), top);
      }
      expect(find.byTooltip('Jump to latest'), findsOneWidget);

      // Jump to latest shows the newest text and follows it again.
      await tester.tap(find.byTooltip('Jump to latest'));
      await tester.pumpAndSettle();
      expect(_endInView(tester, find.textContaining('More 4.')), isTrue);
      expect(find.byTooltip('Jump to latest'), findsNothing);
      provider.events.add(TurnEvent.narration('Last. $_filler'));
      await tester.pumpAndSettle();
      expect(_endInView(tester, find.textContaining('Last.')), isTrue);

      await provider.events.close();
      await tester.pumpAndSettle();
      semantics.dispose();
    });

    testWidgets('the jump button shows only more than a screen above', (
      tester,
    ) async {
      await _pumpPlay(tester, FakeTurnProvider(turns: _longTurns(40)));
      final view = tester.getRect(find.byType(ListView)).height;
      await _scrollUp(tester, view / 3);
      expect(find.byTooltip('Jump to latest'), findsNothing);
      await _scrollUp(tester, view * 1.5);
      expect(find.byTooltip('Jump to latest'), findsOneWidget);
    });

    testWidgets('scrolling back to the bottom follows again', (tester) async {
      final provider = HangingProvider(turns: _longTurns(40));
      await _pumpPlay(tester, provider);
      await tester.enterText(find.byType(TextField), 'look around');
      await tester.tap(find.byTooltip('Send'));
      await tester.pump();
      await _scrollUp(tester, 1500);
      await _scrollUp(tester, -5000);
      expect(find.byTooltip('Jump to latest'), findsNothing);

      provider.events.add(TurnEvent.narration('Back. ${_filler * 4}'));
      await tester.pumpAndSettle();
      expect(_endInView(tester, find.textContaining('Back.')), isTrue);
      await provider.events.close();
      await tester.pumpAndSettle();
    });

    for (final enter in [false, true]) {
      testWidgets(
        'sending an action ${enter ? 'with Enter' : 'with Send'} while '
        'scrolled up shows the newest text',
        (tester) async {
          await _pumpPlay(tester, _SavingProvider(turns: _longTurns(40)));
          await _scrollUp(tester, 20000);
          expect(_inView(tester, find.textContaining('Narration 0.')), isTrue);

          await tester.enterText(find.byType(TextField), 'wave');
          if (enter) {
            await tester.sendKeyEvent(LogicalKeyboardKey.enter);
          } else {
            await tester.tap(find.byTooltip('Send'));
          }
          await tester.pumpAndSettle();
          expect(_inView(tester, find.text('You wave.')), isTrue);
          expect(find.byTooltip('Jump to latest'), findsNothing);
        },
      );
    }

    testWidgets('opening the keyboard at the bottom keeps the newest text', (
      tester,
    ) async {
      addTearDown(tester.view.reset);
      await _pumpPlay(tester, FakeTurnProvider(turns: _longTurns(40)));
      expect(_inView(tester, find.textContaining('Narration 39.')), isTrue);

      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      expect(_inView(tester, find.textContaining('Narration 39.')), isTrue);
      final position = _position(tester);
      expect(position.pixels, position.maxScrollExtent);
    });

    testWidgets('scrolled up, the keyboard does not move the list to the end', (
      tester,
    ) async {
      addTearDown(tester.view.reset);
      await _pumpPlay(tester, FakeTurnProvider(turns: _longTurns(40)));
      await _scrollUp(tester, 1500);
      final pixels = _position(tester).pixels;

      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      expect(_position(tester).pixels, pixels);
    });

    testWidgets('changing the text size does not jump the list', (
      tester,
    ) async {
      await _pumpPlay(
        tester,
        FakeTurnProvider(turns: _longTurns(40)),
        textSize: StoryTextSizeStore(MemoryDatabase()),
      );
      await _scrollUp(tester, 1500);
      final pixels = _position(tester).pixels;
      final anchor = _aTurnInView(tester, 40);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.equal);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();

      final position = _position(tester);
      expect(position.pixels, pixels);
      expect(position.pixels, lessThan(position.maxScrollExtent));
      expect(
        tester
            .getRect(anchor.last)
            .overlaps(tester.getRect(find.byType(ListView))),
        isTrue,
      );
    });

    testWidgets('the opening is read from its start (#755)', (tester) async {
      final provider = HangingProvider();
      await tester.pumpWidget(
        MaterialApp(
          home: ConversationPage(
            campaignId: 'campaign',
            cache: SecureStorageCacheStore(MemoryStorage()),
            streamClient: provider.client,
            playOpening: true,
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      final opening = 'Once. ${_filler * 30}';
      provider.events.add(TurnEvent.narration(opening));
      await tester.pumpAndSettle();
      expect(
        _inView(tester, find.textContaining('Once.')),
        isFalse,
        reason: 'taller than the view',
      );
      final pixels = _position(tester).pixels;
      provider.events.add(TurnEvent.narration(' More. ${_filler * 5}'));
      await tester.pumpAndSettle();
      expect(_position(tester).pixels, pixels);

      _saveTurn(provider, '', '$opening More. ${_filler * 5}');
      await provider.events.close();
      await _finishTurn(tester);
      expect(_atTop(tester, find.textContaining('Once.')), isTrue);
    });

    testWidgets('a scroll of the player\'s during the turn keeps their place', (
      tester,
    ) async {
      final provider = HangingProvider(turns: _longTurns(40));
      await _pumpPlay(tester, provider);
      await tester.enterText(find.byType(TextField), 'look around');
      await tester.tap(find.byTooltip('Send'));
      await tester.pumpAndSettle();
      final reply = 'Chunk 0. ${_filler * 12}';
      provider.events.add(TurnEvent.narration(reply));
      await tester.pumpAndSettle();

      // Up past the reply to an earlier turn; how far depends on how tall
      // the reply is set (#748).
      for (var i = 0; i < 6; i++) {
        await _scrollUp(tester, 400);
        if (_turnInView(tester, 40)) break;
      }
      final anchor = _aTurnInView(tester, 40);
      final top = tester.getTopLeft(anchor.last).dy;

      _saveTurn(provider, 'look around', reply);
      await provider.events.close();
      await _finishTurn(tester);
      expect(tester.getTopLeft(anchor.last).dy, top);
      expect(_atTop(tester, find.text('look around')), isFalse);
    });

    testWidgets('a failed turn does not jump', (tester) async {
      final provider = HangingProvider(turns: _longTurns(40));
      await _pumpPlay(tester, provider);
      await tester.enterText(find.byType(TextField), 'look around');
      await tester.tap(find.byTooltip('Send'));
      await tester.pumpAndSettle();
      provider.events.add(TurnEvent.narration('Chunk 0. ${_filler * 12}'));
      await tester.pumpAndSettle();
      final anchor = _aTurnInView(tester, 40);
      final top = tester.getTopLeft(anchor.last).dy;

      provider.events.addError(
        const TurnStreamException('The turn stream disconnected'),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('disconnected'), findsOneWidget);
      expect(tester.getTopLeft(anchor.last).dy, top);
    });

    testWidgets('Regenerate ends with the same action at the top (#755)', (
      tester,
    ) async {
      await _pumpPlay(tester, _LongReplyProvider(turns: _longTurns(40)));
      await tester.tap(find.byKey(const Key('regenerate-turn')));
      await _finishTurn(tester);

      expect(find.textContaining('Narration 39.'), findsNothing);
      expect(_atTop(tester, find.text('Action 39.')), isTrue);
      expect(
        _inView(tester, find.textContaining('Reply 1.')),
        isFalse,
        reason: 'the reply is longer than the view',
      );
    });

    testWidgets('an action of only notes ends with its reply at the top', (
      tester,
    ) async {
      final provider = _LongReplyProvider(turns: _longTurns(40));
      await _pumpPlay(tester, provider);
      await tester.enterText(find.byType(TextField), '(skip to morning)');
      await tester.tap(find.byTooltip('Send'));
      await _finishTurn(tester);

      expect(_atTop(tester, find.textContaining('Reply 1.')), isTrue);
    });
  });

  group('Enter in the action box (#534)', () {
    Future<_SavingProvider> pumpAndType(
      WidgetTester tester,
      String text,
    ) async {
      final provider = _SavingProvider();
      await _pumpPlay(tester, provider);
      await tester.enterText(find.byType(TextField), text);
      await tester.pump();
      return provider;
    }

    String fieldText(WidgetTester tester) =>
        tester.widget<TextField>(find.byType(TextField)).controller!.text;

    for (final key in [
      LogicalKeyboardKey.enter,
      LogicalKeyboardKey.numpadEnter,
    ]) {
      testWidgets('${key.keyLabel} plays the turn', (tester) async {
        final provider = await pumpAndType(tester, 'open the door');
        expect(await tester.sendKeyDownEvent(key), isTrue);
        await tester.sendKeyUpEvent(key);
        await tester.pumpAndSettle();
        expect(provider.turnIds, hasLength(1));
        expect(find.text('You open the door.'), findsOneWidget);
        expect(fieldText(tester), isEmpty);
      });
    }

    testWidgets('Shift+Enter falls through to add a new line', (tester) async {
      final provider = await pumpAndType(tester, 'first line');
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      // Not handled: the platform's text input adds the new line.
      expect(await tester.sendKeyDownEvent(LogicalKeyboardKey.enter), isFalse);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'first line\n',
          selection: TextSelection.collapsed(offset: 11),
        ),
      );
      await tester.pumpAndSettle();
      expect(provider.turnIds, isEmpty);
      expect(fieldText(tester), 'first line\n');
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.keyboardType, TextInputType.multiline);
      expect(field.maxLines, 4);
    });

    testWidgets("the keyboard's Send action plays the turn", (tester) async {
      final provider = await pumpAndType(tester, 'open the door');
      expect(
        tester.testTextInput.setClientArgs!['inputAction'],
        'TextInputAction.send',
      );
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pumpAndSettle();
      expect(provider.turnIds, hasLength(1));
      expect(find.text('You open the door.'), findsOneWidget);
    });

    testWidgets('Enter while composing does not send', (tester) async {
      final provider = await pumpAndType(tester, '');
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'ni',
          selection: TextSelection.collapsed(offset: 2),
          composing: TextRange(start: 0, end: 2),
        ),
      );
      await tester.pump();
      expect(await tester.sendKeyDownEvent(LogicalKeyboardKey.enter), isFalse);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(provider.turnIds, isEmpty);
      expect(fieldText(tester), 'ni');
    });

    for (final blank in ['', '   ']) {
      testWidgets('Enter on "$blank" does nothing', (tester) async {
        final provider = await pumpAndType(tester, blank);
        // Handled, so the platform adds no new line either.
        expect(await tester.sendKeyDownEvent(LogicalKeyboardKey.enter), isTrue);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(provider.turnIds, isEmpty);
        expect(fieldText(tester), blank);
        expect(find.text('What do you do?'), findsOneWidget);
      });
    }

    testWidgets('Enter does nothing while the Send button is disabled', (
      tester,
    ) async {
      final provider = HangingProvider();
      await _pumpPlay(tester, provider);
      await tester.enterText(find.byType(TextField), 'first');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(provider.turnIds, hasLength(1));
      expect(
        tester
            .widget<IconButton>(
              find.widgetWithIcon(IconButton, Icons.history_edu),
            )
            .onPressed,
        isNull,
      );
      expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(provider.turnIds, hasLength(1));
      await provider.events.close();
      await tester.pumpAndSettle();
    });
  });
}
