import 'dart:async';

import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/screens/widgets/play/read_aloud.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/settings/read_aloud_settings_store.dart';
import 'package:azerpg_client/services/speech/speech_service.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_speech.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/settle.dart';

/// Each turn replies "The bell rings." and is saved.
class _ReplyProvider extends FakeTurnProvider {
  _ReplyProvider({super.turns});

  @override
  Stream<TurnEvent> play(String playerInput, String? turnId) async* {
    turns = [
      ...turns,
      TurnRecord(
        id: turnId!,
        playerInput: playerInput,
        narration: 'The bell rings.',
      ),
    ];
    yield const TurnEvent.narration('The bell rings.');
  }
}

/// Each turn fails.
class _FailingProvider extends FakeTurnProvider {
  _FailingProvider({super.turns});

  @override
  Stream<TurnEvent> play(String playerInput, String? turnId) async* {
    yield const TurnEvent.narration('Half a rep');
    throw const TurnStreamException('The turn stream disconnected');
  }
}

/// Streams "Still going" and waits.
class _HangingProvider extends FakeTurnProvider {
  _HangingProvider({super.turns});

  final gate = Completer<void>();

  @override
  Stream<TurnEvent> play(String playerInput, String? turnId) async* {
    yield const TurnEvent.narration('Still going');
    await gate.future;
  }
}

final _first = TurnRecord(
  id: 't1',
  playerInput: 'look',
  narration: 'A *lantern* swings.',
);
final _second = TurnRecord(
  id: 't2',
  playerInput: 'listen',
  narration: 'Wind in the eaves.',
);

void main() {
  late FakeSpeechEngine engine;
  late ReadAloudSettingsStore settings;
  late SpeechService speech;

  setUp(() {
    engine = FakeSpeechEngine();
    settings = ReadAloudSettingsStore(MemoryDatabase());
    speech = SpeechService(
      engine: engine,
      settings: settings,
      staleDone: Duration.zero,
    );
  });

  tearDown(() => speech.dispose());

  Future<void> open(
    WidgetTester tester,
    FakeTurnProvider provider, {
    bool withSpeech = true,
    bool advanced = true,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ConversationPage(
          campaignId: 'campaign',
          cache: SecureStorageCacheStore(MemoryStorage()),
          streamClient: provider.client,
          readAloud: withSpeech ? settings : null,
          speech: withSpeech ? speech : null,
          advancedFeatures: advanced,
        ),
      ),
    );
    await settle(tester);
  }

  Finder playButtons() => find.byTooltip('Read aloud');

  Future<void> sendAction(WidgetTester tester, String action) async {
    await tester.enterText(find.byType(TextField), action);
    await tester.tap(find.byTooltip('Send'));
    await tester.pump();
  }

  testWidgets('each finished narration has a play button that becomes stop', (
    tester,
  ) async {
    await open(tester, FakeTurnProvider(turns: [_first, _second]));
    expect(playButtons(), findsNWidgets(2));

    await tester.tap(playButtons().first);
    await tester.pump();
    expect(engine.spoken, ['A lantern swings.']);
    expect(find.byTooltip('Stop reading'), findsOneWidget);

    await tester.tap(find.byTooltip('Stop reading'));
    await tester.pump();
    expect(speech.playingKey, isNull);
    expect(find.byTooltip('Stop reading'), findsNothing);
  });

  testWidgets('starting another passage stops the first', (tester) async {
    await open(tester, FakeTurnProvider(turns: [_first, _second]));
    await tester.tap(playButtons().first);
    await tester.pump();
    await tester.tap(playButtons().last);
    await tester.pump();
    expect(engine.stops, 1);
    expect(engine.spoken.last, 'Wind in the eaves.');
    expect(find.byTooltip('Stop reading'), findsOneWidget);
  });

  testWidgets('no play buttons without speech, nor when it is unavailable', (
    tester,
  ) async {
    await open(tester, FakeTurnProvider(turns: [_first]), withSpeech: false);
    expect(playButtons(), findsNothing);

    engine = FakeSpeechEngine(voices: const []);
    speech.dispose();
    speech = SpeechService(engine: engine, settings: settings);
    await tester.pumpWidget(const SizedBox());
    await open(tester, FakeTurnProvider(turns: [_first]));
    expect(playButtons(), findsNothing);
  });

  testWidgets('the streaming reply has no play button', (tester) async {
    final provider = _HangingProvider(turns: [_first]);
    await open(tester, provider);
    await sendAction(tester, 'wait');
    await waitForFinder(tester, find.textContaining('Still going'));
    expect(playButtons(), findsOneWidget);
    provider.gate.complete();
    await settle(tester);
  });

  testWidgets('the play button is not part of the selectable text', (
    tester,
  ) async {
    await open(tester, FakeTurnProvider(turns: [_first]));
    expect(
      find.ancestor(
        of: playButtons(),
        matching: find.byType(SelectionContainer),
      ),
      findsWidgets,
    );
    final button = tester.widget<ReadAloudButton>(find.byType(ReadAloudButton));
    expect(button.text, _first.narration);
  });

  group('stops', () {
    testWidgets('on sending a turn', (tester) async {
      await open(tester, _ReplyProvider(turns: [_first]));
      await tester.tap(playButtons().first);
      await tester.pump();
      await sendAction(tester, 'ring');
      expect(speech.playingKey, isNull);
      await settle(tester);
    });

    testWidgets('on Undo and Regenerate', (tester) async {
      final provider = _ReplyProvider(turns: [_first, _second])
        ..undoable = true;
      await open(tester, provider);
      await tester.tap(playButtons().last);
      await tester.pump();
      await tester.tap(find.byKey(const Key('regenerate-turn')));
      await tester.pump();
      expect(speech.playingKey, isNull);
      await settle(tester);

      await tester.tap(playButtons().last);
      await tester.pump();
      expect(speech.playingKey, isNotNull);
      await tester.tap(find.byKey(const Key('undo-turn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm-undo')));
      await tester.pump();
      expect(speech.playingKey, isNull);
      await settle(tester);
    });

    testWidgets('on leaving the play screen', (tester) async {
      await open(tester, FakeTurnProvider(turns: [_first]));
      await tester.tap(playButtons().first);
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(speech.playingKey, isNull);
    });
  });

  group('Read new replies aloud', () {
    testWidgets('off by default: nothing is read', (tester) async {
      await open(tester, _ReplyProvider(turns: [_first]));
      await sendAction(tester, 'ring');
      await settle(tester);
      expect(engine.spoken, isEmpty);
    });

    testWidgets('on: the finished reply is read once', (tester) async {
      await settings.setAutoRead(true);
      await open(tester, _ReplyProvider(turns: [_first]));
      await sendAction(tester, 'ring');
      await settle(tester);
      expect(engine.spoken, ['The bell rings.']);
      expect(speech.playingAuto, isTrue);
      await tester.pumpAndSettle();
      expect(engine.spoken, hasLength(1));
    });

    testWidgets('on: a failed turn is not read', (tester) async {
      await settings.setAutoRead(true);
      await open(tester, _FailingProvider(turns: [_first]));
      await sendAction(tester, 'ring');
      await settle(tester);
      expect(engine.spoken, isEmpty);
    });

    testWidgets('on: nothing is read while a screen reader is on', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(accessibleNavigation: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await settings.setAutoRead(true);
      await open(tester, _ReplyProvider(turns: [_first]));
      await sendAction(tester, 'ring');
      await settle(tester);
      expect(engine.spoken, isEmpty);
    });
  });

  group('settings dialog', () {
    Future<void> openDialog(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('play-more')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('read-aloud-settings')));
      await tester.pumpAndSettle();
    }

    testWidgets('changes and saves voice, speed and auto-read', (tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await open(tester, FakeTurnProvider(turns: [_first]));
      await openDialog(tester);
      expect(find.text('Read aloud'), findsWidgets);

      // Only the app's language is offered: no French voice.
      await tester.tap(find.byKey(const Key('read-aloud-voice')));
      await tester.pumpAndSettle();
      expect(find.text('Hortense (fr-FR)'), findsNothing);
      await tester.tap(find.text('Mark (en-US)').last);
      await tester.pumpAndSettle();
      expect(settings.voice, (name: 'Mark', locale: 'en-US'));

      await tester.tap(find.text('1.25×'));
      await tester.pumpAndSettle();
      expect(settings.speedPercent, 125);

      await tester.tap(find.byKey(const Key('read-aloud-auto')));
      await tester.pumpAndSettle();
      expect(settings.autoRead, isTrue);

      await tester.tap(find.byKey(const Key('read-aloud-try')));
      await tester.pump();
      expect(engine.spoken, [ReadAloudDialog.sample]);
      expect(engine.voicesSet.last, (name: 'Mark', locale: 'en-US'));
      expect(engine.speedsSet.last, 1.25);
      await tester.tap(find.byKey(const Key('read-aloud-try')));
      await tester.pump();
      expect(speech.playingKey, isNull);

      await tester.tap(find.byKey(const Key('read-aloud-close')));
      await tester.pumpAndSettle();
    });

    testWidgets('the action is missing without speech', (tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await open(tester, FakeTurnProvider(turns: [_first]), withSpeech: false);
      await tester.tap(find.byKey(const Key('play-more')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('read-aloud-settings')), findsNothing);
    });
  });

  test('offered voices: the app language first, the saved one kept', () {
    const voices = [
      (name: 'B', locale: 'en-US'),
      (name: 'A', locale: 'en-GB'),
      (name: 'C', locale: 'fr-FR'),
    ];
    expect(ReadAloudDialog.offered(voices, 'en', null), [
      (name: 'A', locale: 'en-GB'),
      (name: 'B', locale: 'en-US'),
    ]);
    expect(
      ReadAloudDialog.offered(voices, 'en', (name: 'C', locale: 'fr-FR')),
      contains((name: 'C', locale: 'fr-FR')),
    );
    expect(ReadAloudDialog.offered(voices, 'de', null), hasLength(3));
  });
}
