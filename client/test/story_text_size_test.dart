import 'dart:async';

import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/screens/widgets/story_text_size.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/settings/story_text_size_store.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';
import 'support/memory_database.dart';

/// A non-linear scaler, as Android 14+ uses: small text grows more.
class _CurvedScaler extends TextScaler {
  const _CurvedScaler();

  @override
  double scale(double fontSize) => fontSize < 20 ? fontSize * 2 : fontSize + 20;

  @override
  double get textScaleFactor => 2;
}

void main() {
  // This file uses MemoryDatabase only. Call useIsolatedAppStorage() here if
  // a test ever opens LocalDatabase.

  group('StoryTextSize', () {
    test('larger and smaller move to the neighbouring step', () {
      const steps = StoryTextSize.steps;
      for (var i = 0; i < steps.length - 1; i++) {
        expect(StoryTextSize.larger(steps[i]), steps[i + 1]);
        expect(StoryTextSize.smaller(steps[i + 1]), steps[i]);
      }
    });

    test('stops at both ends', () {
      expect(StoryTextSize.larger(200), 200);
      expect(StoryTextSize.smaller(80), 80);
    });

    test('a value between steps moves to the nearest step that way', () {
      expect(StoryTextSize.larger(133), 150);
      expect(StoryTextSize.smaller(133), 125);
    });
  });

  group('StoryTextSizeStore', () {
    test('is 100 when nothing is saved', () async {
      expect(await StoryTextSizeStore(MemoryDatabase()).load(), 100);
    });

    test('loads what was saved', () async {
      final database = MemoryDatabase();
      await StoryTextSizeStore(database).save(125);
      expect(await StoryTextSizeStore(database).load(), 125);
    });

    test('uses one global key for every campaign', () async {
      final database = MemoryDatabase();
      await StoryTextSizeStore(database).save(150);
      expect(StoryTextSizeStore.key, 'story_text_size');
      expect(database.settings, {'story_text_size': 150});
    });

    for (final stored in <Object?>['big', 1.25, 133, null]) {
      test('loads $stored as 100', () async {
        final database = MemoryDatabase()
          ..settings[StoryTextSizeStore.key] = stored;
        expect(await StoryTextSizeStore(database).load(), 100);
      });
    }
  });

  group('StoryTextScaler', () {
    test('multiplies no scaling', () {
      expect(const StoryTextScaler(TextScaler.noScaling, 1.5).scale(14), 21);
    });

    test('multiplies a linear system scale', () {
      expect(StoryTextScaler(const TextScaler.linear(2), 2).scale(16), 64);
    });

    test('scales by the system first, then multiplies', () {
      const scaler = StoryTextScaler(_CurvedScaler(), 1.5);
      expect(scaler.scale(10), 30);
      expect(scaler.scale(30), 75);
    });

    test('equal base and factor are equal', () {
      const a = StoryTextScaler(TextScaler.noScaling, 1.25);
      const b = StoryTextScaler(TextScaler.noScaling, 1.25);
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a == const StoryTextScaler(TextScaler.noScaling, 1.5), isFalse);
    });
  });

  group('play screen', () {
    testWidgets('no store: no Text size button and no shortcuts', (
      tester,
    ) async {
      await _pumpPlay(tester);
      expect(find.byTooltip('Text size'), findsNothing);
      await _press(tester, LogicalKeyboardKey.equal);
      expect(_scaleOf(tester, find.text('The door opens.')), 14);
    });

    testWidgets('the panel steps the story text and stays open', (
      tester,
    ) async {
      final database = MemoryDatabase();
      await _pumpPlay(tester, store: StoryTextSizeStore(database));
      await tester.tap(find.byTooltip('Text size'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Larger text'));
      await tester.pumpAndSettle();
      expect(
        _scaleOf(tester, find.text('The door opens.')),
        closeTo(14 * 1.1, 1e-9),
      );
      expect(
        _scaleOf(tester, find.text('open the door')),
        closeTo(14 * 1.1, 1e-9),
      );
      expect(find.text('110%'), findsOneWidget);

      await tester.tap(find.byTooltip('Smaller text'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Smaller text'));
      await tester.pumpAndSettle();
      expect(find.text('90%'), findsOneWidget);
      expect(
        _scaleOf(tester, find.text('The door opens.')),
        closeTo(14 * 0.9, 1e-9),
      );

      await tester.tap(find.byKey(const Key('story-text-size-reset')));
      await tester.pumpAndSettle();
      expect(find.text('100%'), findsOneWidget);
      expect(_enabled(tester, const Key('story-text-size-reset')), isFalse);

      for (var i = 0; i < 7; i++) {
        await tester.tap(find.byTooltip('Larger text'));
        await tester.pumpAndSettle();
      }
      expect(find.text('200%'), findsOneWidget);
      expect(_enabled(tester, const Key('story-text-size-larger')), isFalse);

      await tester.tap(find.byKey(const Key('story-text-size-reset')));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Smaller text'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Smaller text'));
      await tester.pumpAndSettle();
      expect(find.text('80%'), findsOneWidget);
      expect(_enabled(tester, const Key('story-text-size-smaller')), isFalse);
      // Still open after every tap.
      expect(find.byKey(const Key('story-text-size-value')), findsOneWidget);
    });

    testWidgets('only the story text scales', (tester) async {
      final database = MemoryDatabase()..settings[StoryTextSizeStore.key] = 150;
      await _pumpPlay(
        tester,
        store: StoryTextSizeStore(database),
        provider: FakeTurnProvider(
          turns: [
            const TurnRecord(
              id: 't1',
              playerInput: 'climb the rope',
              narration: 'You cannot find a rope.',
              checks: ['Climb check: 12, a failure.'],
              warnings: ['Ari has no rope to climb with.'],
            ),
          ],
        ),
      );
      expect(
        _scaleOf(tester, find.text('You cannot find a rope.')),
        closeTo(21, 1e-9),
      );
      expect(
        _scaleOf(tester, find.text('Climb check: 12, a failure.')),
        closeTo(21, 1e-9),
      );
      expect(
        _scaleOf(tester, find.text('Ari has no rope to climb with.')),
        closeTo(21, 1e-9),
      );
      expect(_scaleOf(tester, find.text('Play')), 14);
      expect(_scaleOf(tester, find.textContaining('Status:')), 14);

      await tester.tap(find.byTooltip('Text size'));
      await tester.pumpAndSettle();
      expect(
        _scaleOf(tester, find.byKey(const Key('story-text-size-value'))),
        14,
      );
    });

    testWidgets('the empty-state line scales', (tester) async {
      final database = MemoryDatabase()..settings[StoryTextSizeStore.key] = 150;
      await _pumpPlay(
        tester,
        store: StoryTextSizeStore(database),
        provider: FakeTurnProvider(),
      );
      expect(_scaleOf(tester, find.text('What do you do?')), closeTo(21, 1e-9));
    });

    testWidgets('the input line scales and keeps its text and focus', (
      tester,
    ) async {
      await _pumpPlay(tester, store: StoryTextSizeStore(MemoryDatabase()));
      await tester.enterText(find.byType(TextField), 'draft');
      await tester.pump();
      expect(_inputScale(tester), 16);

      await _press(tester, LogicalKeyboardKey.equal);
      expect(_inputScale(tester), closeTo(17.6, 1e-9));
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'draft',
      );
      expect(
        tester
            .widget<EditableText>(find.byType(EditableText))
            .focusNode
            .hasFocus,
        isTrue,
      );
    });

    testWidgets('the size is saved for the device and every campaign', (
      tester,
    ) async {
      final database = MemoryDatabase();
      final store = StoryTextSizeStore(database);
      await _pumpPlay(tester, store: store);
      await _press(tester, LogicalKeyboardKey.equal);
      await _press(tester, LogicalKeyboardKey.equal);
      expect(await store.load(), 125);

      await _pumpPlay(
        tester,
        store: StoryTextSizeStore(database),
        campaignId: 'other',
      );
      expect(
        _scaleOf(tester, find.text('The door opens.')),
        closeTo(14 * 1.25, 1e-9),
      );
    });

    testWidgets('stacks with the system text size', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final database = MemoryDatabase();
      await _pumpPlay(tester, store: StoryTextSizeStore(database));
      final title = _scaleOf(tester, find.text('Play'));

      for (var i = 0; i < 3; i++) {
        await _press(tester, LogicalKeyboardKey.equal);
      }
      expect(database.settings[StoryTextSizeStore.key], 150);
      expect(_scaleOf(tester, find.text('The door opens.')), closeTo(42, 1e-9));
      expect(_scaleOf(tester, find.textContaining('Status:')), 28);
      // The app bar clamps its own title; the story size does not change it.
      expect(_scaleOf(tester, find.text('Play')), title);
    });

    for (final focused in [true, false]) {
      testWidgets(
        'shortcuts work ${focused ? 'in the input line' : 'with nothing focused'}',
        (tester) async {
          final database = MemoryDatabase();
          await _pumpPlay(tester, store: StoryTextSizeStore(database));
          if (focused) {
            await tester.tap(find.byType(TextField));
            await tester.pump();
          }
          int? saved() => database.settings[StoryTextSizeStore.key] as int?;

          await _press(tester, LogicalKeyboardKey.equal);
          expect(saved(), 110);
          await _press(tester, LogicalKeyboardKey.equal, shift: true);
          expect(saved(), 125);
          await _press(tester, LogicalKeyboardKey.numpadAdd);
          expect(saved(), 150);
          await _press(tester, LogicalKeyboardKey.minus);
          expect(saved(), 125);
          await _press(tester, LogicalKeyboardKey.numpadSubtract);
          expect(saved(), 110);
          await _press(tester, LogicalKeyboardKey.digit0);
          expect(saved(), 100);
          await _press(tester, LogicalKeyboardKey.equal);
          await _press(tester, LogicalKeyboardKey.numpad0);
          expect(saved(), 100);
          expect(_scaleOf(tester, find.text('The door opens.')), 14);

          // Ctrl alone, Ctrl+Alt+= and Alt+= do nothing.
          await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
          await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
          await _press(tester, LogicalKeyboardKey.equal, alt: true);
          await _press(
            tester,
            LogicalKeyboardKey.equal,
            control: false,
            alt: true,
          );
          expect(saved(), 100);
          if (focused) {
            expect(
              tester
                  .widget<EditableText>(find.byType(EditableText))
                  .focusNode
                  .hasFocus,
              isTrue,
            );
          }
        },
      );
    }

    testWidgets('shortcuts do nothing under another page', (tester) async {
      final database = MemoryDatabase();
      await _pumpPlay(tester, store: StoryTextSizeStore(database));
      final navigator = Navigator.of(tester.element(find.text('Play')));
      unawaited(
        navigator.push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('On top')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _press(tester, LogicalKeyboardKey.equal);
      expect(database.settings[StoryTextSizeStore.key], isNull);

      navigator.pop();
      await tester.pumpAndSettle();
      await _press(tester, LogicalKeyboardKey.equal);
      expect(database.settings[StoryTextSizeStore.key], 110);
    });

    testWidgets('a change is announced on desktop', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      try {
        final database = MemoryDatabase()
          ..settings[StoryTextSizeStore.key] = 175;
        await _pumpPlay(tester, store: StoryTextSizeStore(database));
        await _press(tester, LogicalKeyboardKey.digit0);
        await _press(tester, LogicalKeyboardKey.equal);
        expect(
          tester.takeAnnouncements(),
          contains(isAccessibilityAnnouncement('Text size 110%')),
        );

        for (var i = 0; i < 6; i++) {
          await _press(tester, LogicalKeyboardKey.equal);
        }
        tester.takeAnnouncements();
        await _press(tester, LogicalKeyboardKey.equal);
        expect(
          tester.takeAnnouncements(),
          contains(isAccessibilityAnnouncement('Text size 200%')),
        );
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('on Android the readout is a live region instead', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _pumpPlay(tester, store: StoryTextSizeStore(MemoryDatabase()));
      await tester.tap(find.byTooltip('Text size'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Larger text'));
      await tester.pumpAndSettle();
      expect(tester.takeAnnouncements(), isEmpty);
      expect(
        tester.getSemantics(find.byKey(const Key('story-text-size-value'))),
        isSemantics(isLiveRegion: true, label: 'Text size 110%'),
      );
      semantics.dispose();
    });

    testWidgets('the controls have labels', (tester) async {
      final semantics = tester.ensureSemantics();
      await _pumpPlay(tester, store: StoryTextSizeStore(MemoryDatabase()));
      expect(find.byTooltip('Text size'), findsOneWidget);
      await tester.tap(find.byTooltip('Text size'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Larger text'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Smaller text'), findsOneWidget);
      expect(find.byTooltip('Larger text'), findsOneWidget);
      expect(find.bySemanticsLabel('Reset text size'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('streaming narration continues at the new size', (
      tester,
    ) async {
      final provider = _StreamingProvider();
      await _pumpPlay(
        tester,
        store: StoryTextSizeStore(MemoryDatabase()),
        provider: provider,
      );
      await tester.enterText(find.byType(TextField), 'open the door');
      await tester.tap(find.byTooltip('Send'));
      await tester.pump();
      provider.controller.add('The door');
      await tester.pump();
      await _press(tester, LogicalKeyboardKey.equal);
      provider.controller.add(' opens.');
      // One pump delivers the chunk, the next shows it.
      await tester.pump();
      await tester.pump();
      expect(
        _scaleOf(tester, find.text('The door opens.')),
        closeTo(14 * 1.1, 1e-9),
      );
      await provider.controller.close();
      await tester.pumpAndSettle();
    });

    // The phone layouts at 200%. The page is pumped without a recap, outline
    // or other app-bar services: the app bar and the rows around the story
    // at phone sizes, with every service and row shown, are covered by
    // play_screen_layout_test.dart (#424).
    for (final (size, system) in const [
      (Size(412, 915), 1.0),
      (Size(412, 915), 2.0),
      (Size(320, 568), 1.0),
    ]) {
      testWidgets('lays out at 200% on ${size.width.toInt()}x'
          '${size.height.toInt()} with system text size $system', (
        tester,
      ) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        tester.platformDispatcher.textScaleFactorTestValue = system;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final database = MemoryDatabase()
          ..settings[StoryTextSizeStore.key] = 200;
        const long =
            'The storm rolls in off the grey water and the harbor '
            'bells ring out across the docks while gulls wheel overhead.';
        await _pumpPlay(
          tester,
          store: StoryTextSizeStore(database),
          provider: FakeTurnProvider(
            turns: [
              for (var i = 0; i < 3; i++)
                TurnRecord(id: 't$i', playerInput: long, narration: long),
            ],
          ),
        );
        await tester.enterText(
          find.byType(TextField),
          'one\ntwo\nthree\nfour\nfive',
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(_inputScale(tester), closeTo(16 * system * 2, 1e-9));
      });
    }
  });
}

/// Plays each turn from [controller], and saves nothing.
class _StreamingProvider extends FakeTurnProvider {
  // ignore: close_sinks - the fake's stream, ended by the tests that drive it
  final controller = StreamController<String>();

  @override
  Stream<TurnEvent> play(String playerInput, String? turnId) =>
      controller.stream.map(TurnNarration.new);
}

/// Pumps the play screen with one turn ("open the door" / "The door
/// opens.") unless [provider] is given.
Future<void> _pumpPlay(
  WidgetTester tester, {
  StoryTextSizeStore? store,
  String campaignId = 'c',
  FakeTurnProvider? provider,
}) async {
  provider ??= FakeTurnProvider(
    turns: [
      const TurnRecord(
        id: 't1',
        playerInput: 'open the door',
        narration: 'The door opens.',
      ),
    ],
  );
  await tester.pumpWidget(
    MaterialApp(
      home: ConversationPage(
        key: ValueKey(campaignId),
        campaignId: campaignId,
        cache: SecureStorageCacheStore(MemoryStorage()),
        streamClient: provider.client,
        textSize: store,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Presses [key] with Ctrl (and Shift or Alt), releasing in reverse.
Future<void> _press(
  WidgetTester tester,
  LogicalKeyboardKey key, {
  bool control = true,
  bool shift = false,
  bool alt = false,
}) async {
  final modifiers = [
    if (control) LogicalKeyboardKey.controlLeft,
    if (shift) LogicalKeyboardKey.shiftLeft,
    if (alt) LogicalKeyboardKey.altLeft,
  ];
  for (final modifier in modifiers) {
    await tester.sendKeyDownEvent(modifier);
  }
  await tester.sendKeyDownEvent(key);
  await tester.sendKeyUpEvent(key);
  for (final modifier in modifiers.reversed) {
    await tester.sendKeyUpEvent(modifier);
  }
  await tester.pumpAndSettle();
}

/// The size a 14 px font in [finder]'s text is shown at. The paragraph is
/// read from the text's [RichText]: in a selectable area (#461) the text's
/// own render object is the mouse region around it.
double _scaleOf(WidgetTester tester, Finder finder) => tester
    .renderObject<RenderParagraph>(
      find.descendant(of: finder, matching: find.byType(RichText)),
    )
    .textScaler
    .scale(14);

/// The size a 16 px font in the input line is shown at.
double _inputScale(WidgetTester tester) =>
    MediaQuery.textScalerOf(tester.element(find.byType(EditableText)))
        .scale(16);

bool _enabled(WidgetTester tester, Key key) {
  final widget = tester.widget(find.byKey(key));
  return switch (widget) {
    IconButton(:final onPressed) => onPressed != null,
    ButtonStyleButton(:final onPressed) => onPressed != null,
    _ => throw StateError('not a button: $widget'),
  };
}
