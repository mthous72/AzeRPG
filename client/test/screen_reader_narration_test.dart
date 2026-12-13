// Screen readers are told who speaks each message, hear finished narration
// and failed turns once, and never streaming chunks (#538).
import 'dart:async';

import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';
import 'support/memory_database.dart';

/// Each turn's events come from [events], which the test adds to and
/// closes. Set [turns] to the saved turn before closing.
class _StreamProvider extends FakeTurnProvider {
  _StreamProvider({super.turns});

  StreamController<TurnEvent> events = StreamController<TurnEvent>();

  @override
  Stream<TurnEvent> play(String playerInput, String? turnId) => events.stream;
}

const _played = TurnRecord(
    id: 't1',
    playerInput: 'climb the rope',
    narration: 'You cannot find a rope.',
    checks: ['Athletics check: 12, a failure.'],
    warnings: ['Ari has no rope to climb with.']);

Future<void> _pumpPlay(WidgetTester tester, FakeTurnProvider provider,
    {bool playOpening = false}) async {
  await tester.pumpWidget(MaterialApp(
    home: ConversationPage(
      campaignId: 'campaign',
      cache: SecureStorageCacheStore(MemoryStorage()),
      streamClient: provider.client,
      playOpening: playOpening,
    ),
  ));
  await tester.pumpAndSettle();
}

/// Sends [action] and lets the turn start.
Future<void> _send(WidgetTester tester, String action) async {
  await tester.enterText(find.byType(TextField), action);
  await tester.tap(find.byTooltip('Send'));
  await tester.pumpAndSettle();
}

/// The labels of the hidden live region on Android: none, or the one
/// announcement.
List<String> _liveRegion(WidgetTester tester) => [
      for (final element
          in find.byKey(const Key('turn-announcement')).evaluate())
        tester.getSemantics(find.byWidget(element.widget)).label
    ];

/// The nodes a screen reader reads, in order, that name a speaker.
List<String> _spoken(WidgetTester tester) => [
      for (final node in tester.semantics.simulatedAccessibilityTraversal())
        if (RegExp('^(You|Narrator|Check|Warning|Welcome): ')
            .hasMatch(node.label))
          node.label
    ];

/// Streams a turn of three chunks for "look", saves it and ends it.
/// Returns the announcements made, and the live region, while it streamed.
/// The streaming card is labelled, and is no live region.
Future<({List<CapturedAccessibilityAnnouncement> said, List<String> live})>
    _streamTurn(WidgetTester tester, _StreamProvider provider) async {
  await _send(tester, 'look');
  provider.events.add(const TurnActivity());
  await tester.pumpAndSettle();
  final said = <CapturedAccessibilityAnnouncement>[];
  final live = <String>[];
  var soFar = '';
  for (final chunk in ['The hall ', 'is ', 'dark.']) {
    soFar += chunk;
    provider.events.add(TurnEvent.narration(chunk));
    await tester.pumpAndSettle();
    expect(tester.getSemantics(find.text(soFar).last),
        isSemantics(label: 'Narrator: $soFar', isLiveRegion: false));
    said.addAll(tester.takeAnnouncements());
    live.addAll(_liveRegion(tester));
  }
  provider.turns = [
    ...provider.turns,
    TurnRecord(
        id: provider.turnIds.last!,
        playerInput: 'look',
        narration: 'The hall is dark.'),
  ];
  await provider.events.close();
  provider.events = StreamController<TurnEvent>();
  await _settle(tester);
  return (said: said, live: live);
}

/// Lets the turn and the reload after it finish.
Future<void> _settle(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await tester.runAsync(
      () async => Future<void>.delayed(const Duration(milliseconds: 50)));
  await tester.pumpAndSettle();
}

/// A widget test run as on Windows, where announcements are sent.
void _onWindows(String description, WidgetTesterCallback body) =>
    testWidgets(description, (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      try {
        await body(tester);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

void main() {
  testWidgets('each message kind is labelled with its speaker, oldest first',
      (tester) async {
    final semantics = tester.ensureSemantics();
    await _pumpPlay(
        tester,
        FakeTurnProvider(turns: [
          _played,
          const TurnRecord(id: 't2', playerInput: 'look', narration: 'Dark.'),
        ]));

    expect(_spoken(tester), [
      'You: climb the rope',
      'Check: Athletics check: 12, a failure.',
      'Narrator: You cannot find a rope.',
      'Warning: Ari has no rope to climb with.',
      'You: look',
      'Narrator: Dark.',
    ]);
    // The notice icons say nothing: the label already does.
    expect(find.bySemanticsLabel(RegExp('casino|warning_amber')), findsNothing);
    semantics.dispose();
  });

  testWidgets('the opening welcome is labelled', (tester) async {
    final semantics = tester.ensureSemantics();
    final provider = _StreamProvider();
    await _pumpPlay(tester, provider, playOpening: true);
    provider.events.add(const TurnActivity());
    await tester.pumpAndSettle();
    expect(
        find.bySemanticsLabel('Welcome: Your story begins…'), findsOneWidget);
    expect(_liveRegion(tester), isEmpty);
    await provider.events.close();
    await _settle(tester);
    semantics.dispose();
  });

  group('on Android', () {
    testWidgets(
        'the finished narration is put in the live region once, '
        'chunks never', (tester) async {
      final semantics = tester.ensureSemantics();
      final provider = _StreamProvider(turns: [_played]);
      await _pumpPlay(tester, provider);
      expect(_liveRegion(tester), isEmpty);

      final streamed = await _streamTurn(tester, provider);

      expect(streamed.said, isEmpty);
      expect(streamed.live, isEmpty);
      expect(_liveRegion(tester), ['The hall is dark.']);
      expect(tester.getSemantics(find.byKey(const Key('turn-announcement'))),
          isSemantics(isLiveRegion: true, label: 'The hall is dark.'));
      expect(tester.takeAnnouncements(), isEmpty);
      // It comes after the story when read in order.
      final order = [
        for (final node in tester.semantics.simulatedAccessibilityTraversal())
          node.label
      ];
      expect(order.lastIndexOf('The hall is dark.'),
          greaterThan(order.indexOf('Narrator: The hall is dark.')));
      semantics.dispose();
    });

    testWidgets('a failed turn is put in the live region', (tester) async {
      final semantics = tester.ensureSemantics();
      final provider = _StreamProvider(turns: [_played]);
      await _pumpPlay(tester, provider);
      await _send(tester, 'look');
      provider.events.add(const TurnEvent.narration('The hall'));
      await tester.pumpAndSettle();
      provider.events.addError(
          const TurnStreamException('Disconnected', requestId: 'req-1'));
      await tester.pumpAndSettle();
      expect(_liveRegion(tester), ['Disconnected (Request req-1)']);
      expect(tester.takeAnnouncements(), isEmpty);
      semantics.dispose();
    });
  });

  group('on Windows', () {
    _onWindows('the finished narration is announced once, chunks never',
        (tester) async {
      final semantics = tester.ensureSemantics();
      final provider = _StreamProvider(turns: [_played]);
      await _pumpPlay(tester, provider);
      tester.takeAnnouncements();

      final streamed = await _streamTurn(tester, provider);
      expect(streamed.said, isEmpty);
      expect(tester.takeAnnouncements(),
          [isAccessibilityAnnouncement('The hall is dark.')]);
      expect(_liveRegion(tester), isEmpty);

      // A second turn is announced again, once.
      await _streamTurn(tester, provider);
      expect(tester.takeAnnouncements(),
          [isAccessibilityAnnouncement('The hall is dark.')]);
      semantics.dispose();
    });

    _onWindows('a turn that ends with no narration announces nothing',
        (tester) async {
      final semantics = tester.ensureSemantics();
      final provider = _StreamProvider(turns: [_played]);
      await _pumpPlay(tester, provider);
      tester.takeAnnouncements();
      await _send(tester, 'wait');
      await provider.events.close();
      await tester.pumpAndSettle();
      expect(tester.takeAnnouncements(), isEmpty);
      semantics.dispose();
    });

    _onWindows('a failed turn is announced with its message', (tester) async {
      final semantics = tester.ensureSemantics();
      final provider = _StreamProvider(turns: [_played]);
      await _pumpPlay(tester, provider);
      tester.takeAnnouncements();
      await _send(tester, 'look');
      provider.events.add(const TurnEvent.narration('The hall'));
      await tester.pumpAndSettle();
      provider.events.addError(
          const TurnStreamException('Disconnected', requestId: 'req-1'));
      await tester.pumpAndSettle();
      expect(tester.takeAnnouncements(),
          [isAccessibilityAnnouncement('Disconnected (Request req-1)')]);
      semantics.dispose();
    });

    _onWindows('a timed-out turn is announced', (tester) async {
      final semantics = tester.ensureSemantics();
      final provider = _StreamProvider(turns: [_played]);
      await _pumpPlay(tester, provider);
      tester.takeAnnouncements();
      await _send(tester, 'look');
      provider.events.addError(TimeoutException('silent'));
      await tester.pumpAndSettle();
      final said = tester.takeAnnouncements();
      expect(said, hasLength(1));
      expect(said.single.message, startsWith('The turn timed out.'));
      semantics.dispose();
    });

    _onWindows('a cancelled turn is announced', (tester) async {
      final semantics = tester.ensureSemantics();
      final provider = _StreamProvider(turns: [_played]);
      await _pumpPlay(tester, provider);
      tester.takeAnnouncements();
      await _send(tester, 'look');
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(tester.takeAnnouncements(), [
        isAccessibilityAnnouncement(
            'Turn cancelled. Retry or reload to check its saved state.')
      ]);
      semantics.dispose();
    });
  });
}
