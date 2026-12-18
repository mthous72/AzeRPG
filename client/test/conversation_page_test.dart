import 'dart:async';
import 'dart:convert';

import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/services/conversation/conversation_cache.dart';
import 'package:azerpg_client/services/conversation/conversation_controller.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:azerpg_client/services/turns/current_scene.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/local_recap.dart';
import 'package:azerpg_client/services/provider_mode.dart';

import 'support/fakes.dart';
import 'support/recap.dart';
import 'support/settle.dart';
import 'support/diagnostics.dart';

/// Plays each turn from [controller]; once [saved] is set, the turn is in
/// the history under the ID it was played with.
class _ControlledProvider extends FakeTurnProvider {
  // ignore: close_sinks - the fake's stream, ended by the tests that drive it
  final controller = StreamController<String>();
  bool saved = false;

  @override
  Future<List<TurnRecord>> loadTurns(String campaignId) async => [
    if (saved)
      TurnRecord(
        id: turnIds.last!,
        playerInput: 'open the door',
        narration: 'The door opens.',
      ),
  ];

  @override
  Stream<TurnEvent> play(String playerInput, String? turnId) =>
      controller.stream.map(TurnNarration.new);
}

/// Every turn fails at once. Set [loadFails] to make loading turns fail.
class _FailingProvider extends FakeTurnProvider {
  /// The input each turn was played with, in order.
  final inputs = <String>[];
  bool loadFails = false;

  @override
  Future<List<TurnRecord>> loadTurns(String campaignId) async {
    if (loadFails) throw const TurnStreamException('offline');
    return turns;
  }

  @override
  Stream<TurnEvent> play(String playerInput, String? turnId) async* {
    inputs.add(playerInput);
    throw const TurnStreamException('The turn stream disconnected');
  }
}

/// Plays a partial reply, then waits for [gate] before saving the turn, as
/// a direct-mode turn saves after its reply (#509).
class _GatedProvider extends FakeTurnProvider {
  final gate = Completer<void>();

  @override
  Stream<TurnEvent> play(String playerInput, String? turnId) async* {
    yield const TurnEvent.narration('partial');
    await gate.future;
    turns = [
      ...turns,
      TurnRecord(
        id: turnId!,
        playerInput: playerInput,
        narration: 'Saved narration',
      ),
    ];
    yield const TurnEvent.narration(' more');
  }
}

/// The turn is saved, then the stream drops after a partial reply, as when
/// the app is closed mid-turn.
class _RestartProvider extends FakeTurnProvider {
  bool persisted = false;

  @override
  Future<List<TurnRecord>> loadTurns(String campaignId) async => [
    if (persisted)
      TurnRecord(
        id: turnIds.last!,
        playerInput: 'look',
        narration: 'Recovered after restart',
      ),
  ];

  @override
  Future<String> loadRecap(String campaignId) async =>
      persisted ? 'Recap: Recovered recap' : '';

  @override
  Stream<TurnEvent> play(String playerInput, String? turnId) async* {
    persisted = true;
    yield const TurnEvent.narration('partial');
    throw const TurnStreamException(
      'The turn stream disconnected',
      requestId: 'restart-1',
    );
  }
}

/// Each turn makes two paid requests, then fails.
class _PaidThenFailingProvider extends FakeTurnProvider {
  _PaidThenFailingProvider({super.mode});

  @override
  Stream<TurnEvent> play(String playerInput, String? turnId) async* {
    yield const TurnUsage(
      model: 'test/model',
      promptTokens: 400,
      completionTokens: 10,
      cost: 0.0005,
    );
    yield const TurnUsage(
      model: 'test/model',
      promptTokens: 1500,
      completionTokens: 120,
      cost: 0.0031,
    );
    throw const TurnStreamException('The turn stream disconnected');
  }
}

void main() {
  group('selecting text (#461)', () {
    Future<void> showTurns(WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ConversationPage(
            campaignId: 'campaign',
            cache: SecureStorageCacheStore(MemoryStorage()),
            streamClient: FakeTurnProvider(
              turns: [
                TurnRecord(
                  id: 't1',
                  playerInput: 'read the letter',
                  narration: 'Trust him only after he says the word "harbour."',
                ),
              ],
            ).client,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('narration and the player\'s actions are selectable', (
      tester,
    ) async {
      await showTurns(tester);
      for (final text in [
        'read the letter',
        'Trust him only after he says the word "harbour."',
      ]) {
        expect(
          find.ancestor(
            of: find.text(text),
            matching: find.byType(SelectionArea),
          ),
          findsOneWidget,
        );
      }
    });

    testWidgets('a long press selects, and Copy copies the conversation', (
      tester,
    ) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await showTurns(tester);

      await tester.longPress(
        find.text('Trust him only after he says the word "harbour."'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Select all'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Copy'));
      await tester.pumpAndSettle();

      expect(copied, contains('read the letter'));
      expect(copied, contains('says the word "harbour."'));
    });
  });

  testWidgets('shows the session cost, counting what a failed turn used', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ConversationPage(
          campaignId: 'campaign',
          cache: SecureStorageCacheStore(MemoryStorage()),
          streamClient: _PaidThenFailingProvider().client,
        ),
      ),
    );
    await tester.pumpAndSettle();
    // The cost bar lives on Behind the scenes (#956).
    expect(find.byKey(const Key('session-cost')), findsNothing);
    await openDiagnostics(tester);
    expect(find.text('Session cost: \$0.00 so far'), findsOneWidget);
    await closeDiagnostics(tester);

    await tester.enterText(find.byType(TextField), 'look');
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();
    await openDiagnostics(tester);

    expect(
      find.text(
        'Session cost ≈ \$0.0036 · 2 requests · 2.0k pieces of text · '
        'test/model',
      ),
      findsOneWidget,
    );
  });

  testWidgets('an offline build shows no session cost', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ConversationPage(
          campaignId: 'campaign',
          cache: SecureStorageCacheStore(MemoryStorage()),
          streamClient: _PaidThenFailingProvider(mode: ProviderMode.offline)
              .client,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('session-cost')), findsNothing);
  });

  testWidgets('submits actions and renders streamed narration', (tester) async {
    final provider = _ControlledProvider();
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
    await tester.enterText(find.byType(TextField), 'open the door');
    await tester.tap(find.byTooltip('Send'));
    await tester.pump();
    provider.controller.add('The door');
    provider.controller.add(' opens.');
    provider.saved = true;
    await provider.controller.close();
    await settle(tester);
    expect(find.text('open the door'), findsOneWidget);
    expect(find.text('The door opens.'), findsOneWidget);
  });

  testWidgets('shows disconnected state and allows dismissal', (tester) async {
    final provider = _FailingProvider();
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
    await tester.enterText(find.byType(TextField), 'wait');
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('The turn stream disconnected (Request '),
      findsOneWidget,
    );
    await tester.tap(find.text('Dismiss'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('The turn stream disconnected (Request '),
      findsNothing,
    );
    // The action box is back, holding the action (#509).
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.enabled, true);
    expect(field.controller!.text, 'wait');
    expect(
      field.controller!.selection,
      const TextSelection.collapsed(offset: 4),
    );

    // Sending it plays a new turn; the dropped one is not played again.
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();
    expect(provider.turnIds, hasLength(2));
    expect(provider.turnIds[1], isNot(provider.turnIds[0]));
    expect(provider.inputs, ['wait', 'wait']);
  });
  testWidgets('retry keeps the turn id and discards interrupted narration', (
    tester,
  ) async {
    final provider = RecoveryProvider();
    await tester.pumpWidget(
      MaterialApp(
        home: ConversationPage(
          campaignId: 'campaign',
          streamClient: provider.client,
          cache: SecureStorageCacheStore(MemoryStorage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'look');
    await tester.tap(find.byTooltip('Send'));
    await tester.pump();
    await waitForFinder(tester, find.textContaining('Disconnected'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Disconnected'), findsOneWidget);
    expect(find.textContaining('req-1'), findsOneWidget);
    expect(find.text('partial'), findsNothing);
    await tester.tap(find.text('Retry'));
    await tester.pump();
    await waitFor(
      tester,
      () => provider.turnIds.length == 2,
      reason: 'the retry to start a second turn',
    );
    await settle(tester);
    expect(provider.turnIds.length, 2);
    expect(provider.turnIds[0], provider.turnIds[1]);
    expect(find.text('Recovered'), findsOneWidget);
  });

  testWidgets('shows no messages, read-only, when loading fails offline', (
    tester,
  ) async {
    final provider = RecoveryProvider(offline: true);
    await tester.pumpWidget(
      MaterialApp(
        home: ConversationPage(
          campaignId: 'campaign',
          streamClient: provider.client,
          cache: SecureStorageCacheStore(MemoryStorage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('offline.'), findsOneWidget);
    expect(find.textContaining('Showing saved history'), findsNothing);
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, false);
    provider.offline = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, true);
  });
  testWidgets('allows cancellation while streaming', (tester) async {
    final provider = _ControlledProvider();
    await tester.pumpWidget(
      MaterialApp(
        home: ConversationPage(
          campaignId: 'campaign',
          streamClient: provider.client,
          cache: SecureStorageCacheStore(MemoryStorage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'look');
    await tester.tap(find.byTooltip('Send'));
    await tester.pump();
    provider.controller.add('partial');
    await tester.pump();
    await tester.tap(find.byKey(const Key('stop-turn')));
    await tester.pumpAndSettle();
    await openDiagnostics(tester);
    expect(find.text('Status: cancelled'), findsOneWidget);
    await closeDiagnostics(tester);
    expect(find.text('partial'), findsNothing);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('reports an idle stream timeout', (tester) async {
    final provider = _ControlledProvider();
    await tester.pumpWidget(
      MaterialApp(
        home: ConversationPage(
          campaignId: 'campaign',
          streamClient: provider.client,
          cache: SecureStorageCacheStore(MemoryStorage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'look');
    await tester.tap(find.byTooltip('Send'));
    await tester.pump();
    provider.controller.addError(TimeoutException('idle timeout'));
    await waitForFinder(tester, find.textContaining('The turn timed out'));
    await tester.pumpAndSettle();
    await openDiagnostics(tester);
    expect(find.text('Status: timed out'), findsOneWidget);
    await closeDiagnostics(tester);
    expect(
      find.textContaining('The turn timed out. (Request '),
      findsOneWidget,
    );
  });
  testWidgets('reload resolves a pending turn already saved by the server', (
    tester,
  ) async {
    final storage = MemoryStorage();
    storage.values['campaign_pending_campaign'] =
        '{"input":"look","turnId":"saved-turn"}';
    await tester.pumpWidget(
      MaterialApp(
        home: ConversationPage(
          campaignId: 'campaign',
          streamClient: FakeTurnProvider(
            turns: [
              const TurnRecord(
                id: 'saved-turn',
                playerInput: 'look',
                narration: 'Saved narration',
              ),
            ],
            recap: 'Recap: Saved recap',
          ).client,
          cache: SecureStorageCacheStore(storage),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Saved narration'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, true);
    expect(find.text('Retry'), findsNothing);
    await openRecap(tester);
    expect(find.text('Recap: Saved recap'), findsOneWidget);
  });

  testWidgets('recovers a persisted interrupted turn after widget restart', (
    tester,
  ) async {
    final storage = MemoryStorage();
    final provider = _RestartProvider();
    await tester.pumpWidget(
      MaterialApp(
        home: ConversationPage(
          campaignId: 'campaign',
          cache: SecureStorageCacheStore(storage),
          streamClient: provider.client,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'look');
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();
    expect(find.textContaining('disconnected'), findsOneWidget);

    // Simulate the process being torn down and the app being started again.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.pumpWidget(
      MaterialApp(
        home: ConversationPage(
          campaignId: 'campaign',
          cache: SecureStorageCacheStore(storage),
          streamClient: provider.client,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Recovered after restart'), findsOneWidget);
    expect(find.textContaining('interrupted'), findsNothing);
    await openRecap(tester);
    expect(find.text('Recap: Recovered recap'), findsOneWidget);
  });

  group('the recap line shows its label once (#387)', () {
    final turns = [
      {
        'sequence': 1,
        'player_input': 'look around',
        'narration': 'A quiet road.',
      },
      {
        'sequence': 2,
        'player_input': 'walk north',
        'narration': 'The gate looms.',
      },
    ];

    Future<void> open(WidgetTester tester, FakeTurnProvider provider) async {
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
      await openRecap(tester);
    }

    for (final (mode, label) in [
      (ProviderMode.direct, 'Recap'),
      (ProviderMode.offline, 'Offline recap'),
    ]) {
      testWidgets('in ${mode.name} mode', (tester) async {
        final recap = LocalRecap.build(turns, label: label);
        await open(tester, FakeTurnProvider(recap: recap, mode: mode));

        final shown = tester.widget<Text>(find.byKey(const Key('recap'))).data!;
        expect(shown, recap);
        expect(shown, startsWith('$label: 2 turns recorded.'));
        expect(RegExp('[Rr]ecap:').allMatches(shown), hasLength(1));
      });
    }

    testWidgets('with no turns played', (tester) async {
      await open(tester, FakeTurnProvider(recap: LocalRecap.empty));

      expect(
        tester.widget<Text>(find.byKey(const Key('recap'))).data,
        'No turns have been played yet.',
      );
    });
  });

  group('the recap fly-out (#419)', () {
    Future<void> open(WidgetTester tester, FakeTurnProvider provider) async {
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

    testWidgets('is not inline until the Recap button is tapped', (
      tester,
    ) async {
      await open(tester, FakeTurnProvider(recap: 'Recap: So far.'));

      expect(find.byKey(const Key('recap')), findsNothing);
      expect(find.byTooltip('Recap'), findsOneWidget);
      await openRecap(tester);
      expect(
        tester.widget<Text>(find.byKey(const Key('recap'))).data,
        'Recap: So far.',
      );
    });

    testWidgets('the Recap button is disabled with no recap', (tester) async {
      await open(tester, FakeTurnProvider());

      expect(
        tester
            .widget<IconButton>(find.byKey(const Key('open-recap')))
            .onPressed,
        isNull,
      );
    });

    testWidgets('shows the recap of a turn just played', (tester) async {
      final provider = _RecappingProvider();
      await open(tester, provider);

      await tester.enterText(find.byType(TextField), 'walk to the mill');
      await tester.tap(find.byTooltip('Send'));
      await settle(tester);

      await openRecap(tester);
      expect(
        tester.widget<Text>(find.byKey(const Key('recap'))).data,
        'Recap: After the turn.',
      );
    });

    testWidgets('leaves the place and scene inline', (tester) async {
      await open(
        tester,
        FakeTurnProvider(recap: 'Recap: So far.')
          ..place = 'The Rusty Anchor'
          ..scene = const CurrentScene(
            title: 'The Harbour Gate',
            objective: 'Get past the guard.',
          ),
      );

      expect(find.byKey(const Key('current-place')), findsOneWidget);
      expect(find.byKey(const Key('current-scene')), findsOneWidget);
    });
  });

  group('Dismiss on a failed turn (#509)', () {
    Future<void> openPage(
      WidgetTester tester,
      FakeTurnProvider provider, {
      MemoryStorage? storage,
      bool playOpening = false,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ConversationPage(
            campaignId: 'campaign',
            cache: SecureStorageCacheStore(storage ?? MemoryStorage()),
            streamClient: provider.client,
            playOpening: playOpening,
          ),
        ),
      );
      await settle(tester);
    }

    Future<void> sendAction(WidgetTester tester, String action) async {
      await tester.enterText(find.byType(TextField), action);
      await tester.tap(find.byTooltip('Send'));
      await settle(tester);
    }

    Future<void> dismiss(WidgetTester tester) async {
      await tester.tap(find.text('Dismiss'));
      await settle(tester);
    }

    TextField field(WidgetTester tester) =>
        tester.widget<TextField>(find.byType(TextField));

    testWidgets('an edited action is sent as edited', (tester) async {
      final provider = _FailingProvider();
      await openPage(tester, provider);
      await sendAction(tester, 'wait');
      await dismiss(tester);
      expect(field(tester).controller!.text, 'wait');

      await sendAction(tester, 'wait longer');
      expect(provider.inputs, ['wait', 'wait longer']);
      expect(provider.turnIds[1], isNot(provider.turnIds[0]));
    });

    testWidgets('a turn saved before it failed is shown, not put back', (
      tester,
    ) async {
      final provider = _RestartProvider();
      await openPage(tester, provider);
      await sendAction(tester, 'look');
      expect(find.textContaining('disconnected'), findsOneWidget);

      await dismiss(tester);
      expect(find.text('Recovered after restart'), findsOneWidget);
      expect(field(tester).enabled, true);
      expect(field(tester).controller!.text, isEmpty);
      expect(provider.turnIds, hasLength(1));
    });

    testWidgets('nothing is pending after a restart', (tester) async {
      final storage = MemoryStorage();
      final provider = _FailingProvider();
      await openPage(tester, provider, storage: storage);
      await sendAction(tester, 'wait');
      await dismiss(tester);

      final pending = jsonDecode(
        storage.values['campaign_pending_campaign']!,
      ) as Map<String, dynamic>;
      expect(pending['turnId'], isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await openPage(tester, provider, storage: storage);
      expect(find.textContaining('interrupted'), findsNothing);
      expect(field(tester).enabled, true);
    });

    testWidgets('a cancelled turn gives the action back', (tester) async {
      final provider = HangingProvider.partial();
      await openPage(tester, provider);
      await tester.enterText(find.byType(TextField), 'look');
      await tester.tap(find.byTooltip('Send'));
      await tester.pump();
      await tester.pump();
      await tester.tap(find.byKey(const Key('stop-turn')));
      await settle(tester);
      await openDiagnostics(tester);
      expect(find.text('Status: cancelled'), findsOneWidget);
      await closeDiagnostics(tester);

      // Dismiss waits for the stopped turn to end before checking whether
      // it was saved.
      await dismiss(tester);
      expect(find.textContaining('Turn cancelled'), findsNothing);
      expect(field(tester).enabled, false);
      await provider.streams.single.close();
      await settle(tester);

      expect(field(tester).enabled, true);
      expect(field(tester).controller!.text, 'look');
      expect(provider.turnIds, hasLength(1));
    });

    testWidgets('text already in the field is kept', (tester) async {
      final provider = _FailingProvider();
      await openPage(tester, provider);
      await sendAction(tester, 'wait');
      field(tester).controller!.text = 'my draft';
      await tester.pump();

      await dismiss(tester);
      expect(field(tester).enabled, true);
      expect(field(tester).controller!.text, 'my draft');
    });

    testWidgets('a failed action comes back with its notes (#745)', (
      tester,
    ) async {
      final provider = _FailingProvider();
      await openPage(tester, provider);
      await sendAction(tester, '*draws her sword* (make it tense) Stand back!');
      expect(provider.inputs, [
        '*draws her sword* (make it tense) Stand back!',
      ]);

      await dismiss(tester);
      expect(
        field(tester).controller!.text,
        '*draws her sword* (make it tense) Stand back!',
      );
    });

    testWidgets('a failed opening is dropped and puts nothing in the field', (
      tester,
    ) async {
      final provider = _FailingProvider();
      await openPage(tester, provider, playOpening: true);
      expect(provider.openings, [true]);
      expect(find.textContaining('disconnected'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'my draft');
      await tester.pump();

      await dismiss(tester);
      expect(field(tester).enabled, true);
      expect(field(tester).controller!.text, 'my draft');
      // The opening is not played again.
      expect(provider.turnIds, hasLength(1));
      expect(find.text('Retry'), findsNothing);
    });

    testWidgets('offline, it only hides the message', (tester) async {
      final provider = RecoveryProvider(offline: true);
      await openPage(tester, provider);
      expect(find.text('offline.'), findsOneWidget);
      expect(field(tester).enabled, false);

      await dismiss(tester);
      expect(find.text('offline.'), findsNothing);
      expect(field(tester).enabled, false);
      expect(field(tester).controller!.text, isEmpty);
      expect(provider.turnIds, isEmpty);
    });

    group('the controller', () {
      ConversationController controller(FakeTurnProvider provider) {
        final conversation = ConversationController(
          campaignId: 'campaign',
          streamClient: provider.client,
          cache: ConversationCache(
            SecureStorageCacheStore(MemoryStorage()),
            'campaign',
          ),
        );
        addTearDown(conversation.dispose);
        return conversation;
      }

      /// Waits until [conversation] has no turn playing.
      Future<void> settle(ConversationController conversation) async {
        for (var i = 0; i < 1000 && conversation.busy; i++) {
          await Future<void>.delayed(Duration.zero);
        }
        await pumpEventQueue();
      }

      test(
        'returns the action of an unsaved failed turn and allows sending',
        () async {
          final conversation = controller(_FailingProvider());
          await conversation.reload();
          expect(conversation.send('look'), true);
          await settle(conversation);
          expect(conversation.status, TurnStatus.failed);
          expect(conversation.canSend, false);

          expect(await conversation.dismissError(), 'look');
          expect(conversation.canSend, true);
          expect(conversation.canRetry, false);
          expect(conversation.status, TurnStatus.ready);
          expect(conversation.errorMessage, isNull);
        },
      );

      test('returns null and shows a turn that was saved', () async {
        final conversation = controller(_RestartProvider());
        await conversation.reload();
        conversation.send('look');
        await settle(conversation);

        expect(await conversation.dismissError(), isNull);
        expect(
          conversation.messages.map((m) => m.text),
          contains('Recovered after restart'),
        );
        expect(conversation.canSend, true);
      });

      test('waits for a cancelled turn to finish saving', () async {
        final provider = _GatedProvider();
        final conversation = controller(provider);
        await conversation.reload();
        conversation.send('look');
        for (
          var i = 0;
          i < 1000 && conversation.status != TurnStatus.streaming;
          i++
        ) {
          await Future<void>.delayed(Duration.zero);
        }
        expect(conversation.status, TurnStatus.streaming);

        unawaited(conversation.cancel());
        var done = false;
        final dismissing = conversation.dismissError().whenComplete(
          () => done = true,
        );
        await pumpEventQueue();
        expect(done, false);

        provider.gate.complete();
        expect(await dismissing, isNull);
        expect(
          conversation.messages.map((m) => m.text),
          contains('Saved narration'),
        );
        expect(conversation.canSend, true);
        expect(provider.turnIds, hasLength(1));
      });

      test(
        'a cancelled turn ended by the idle timeout gives the action back',
        () async {
          final provider = HangingProvider.partial();
          final conversation = controller(provider);
          await conversation.reload();
          conversation.send('look');
          for (
            var i = 0;
            i < 1000 && conversation.status != TurnStatus.streaming;
            i++
          ) {
            await Future<void>.delayed(Duration.zero);
          }
          expect(conversation.status, TurnStatus.streaming);

          // The stopped turn ends with the timeout's error.
          unawaited(conversation.cancel().catchError((Object _) {}));
          final dismissing = conversation.dismissError();
          await pumpEventQueue();
          provider.streams.single.addError(TimeoutException('idle timeout'));

          expect(await dismissing, 'look');
          expect(conversation.canSend, true);
          expect(provider.turnIds, hasLength(1));
        },
      );

      test('keeps the turn when the history cannot be loaded', () async {
        final provider = _FailingProvider();
        final conversation = controller(provider);
        await conversation.reload();
        conversation.send('look');
        await settle(conversation);
        provider.loadFails = true;

        expect(await conversation.dismissError(), isNull);
        expect(conversation.status, TurnStatus.offline);
        expect(conversation.canSend, false);
        expect(conversation.canRetry, true);
      });

      test('drops a failed opening and returns null', () async {
        final provider = _FailingProvider();
        final conversation = controller(provider);
        await conversation.reload();
        expect(conversation.startOpening(), true);
        await settle(conversation);
        expect(conversation.status, TurnStatus.failed);

        expect(await conversation.dismissError(), isNull);
        expect(conversation.canSend, true);
        expect(conversation.canRetry, false);
        expect(provider.turnIds, hasLength(1));
      });
    });
  });
}

/// A campaign that has begun, whose next turn changes the recap.
class _RecappingProvider extends FakeTurnProvider {
  _RecappingProvider()
    : super(
        recap: 'Recap: Before.',
        turns: [
          const TurnRecord(
            id: 't0',
            playerInput: 'look',
            narration: 'The tavern.',
          ),
        ],
      );

  @override
  Stream<TurnEvent> play(String playerInput, String? turnId) async* {
    recap = 'Recap: After the turn.';
    yield const TurnEvent.narration('Ari walks to the mill.');
  }
}
