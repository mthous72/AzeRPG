// The play screen's Undo and Regenerate (#546): on the latest narration
// only, when no turn is running, in simple and Advanced mode. Undo asks
// first and puts the action back in the box; Regenerate plays the action
// again, announced once; the Characters panel shows the restored state.
import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/screens/widgets/play/message_list.dart';
import 'package:azerpg_client/services/campaigns/campaign_characters_service.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/offline_turn_provider.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'campaign_characters_test.dart' show giveSheet, wizardSheet;
import 'engine/srd_support.dart';
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/settle.dart';

/// Saves each turn it plays, with a reply that names the attempt, so a
/// regenerated turn reads differently. [hold] keeps the next turn running
/// until it is completed.
class _PlayingProvider extends FakeTurnProvider {
  _PlayingProvider(List<TurnRecord> turns) : super(turns: [...turns]) {
    undoable = true;
  }

  Completer<void>? hold;

  @override
  Stream<TurnEvent> play(String playerInput, String? turnId) async* {
    if (hold case final hold?) await hold.future;
    final narration = playerInput.isEmpty
        ? 'Opening ${turnIds.length}.'
        : 'Reply ${turnIds.length}.';
    turns = [
      ...turns,
      TurnRecord(id: turnId!, playerInput: playerInput, narration: narration),
    ];
    yield TurnEvent.narration(narration);
  }
}

const _t1 = TurnRecord(id: 't1', playerInput: 'Look', narration: 'A hall.');
const _t2 = TurnRecord(
  id: 't2',
  playerInput: 'Open the door',
  narration: 'It creaks.',
  checks: ['Strength check: 15, a success.'],
);

final _undo = find.byKey(const Key('undo-turn'));
final _regenerate = find.byKey(const Key('regenerate-turn'));

Future<void> _pumpPlay(
  WidgetTester tester,
  FakeTurnProvider provider, {
  bool advanced = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: storybookTheme(),
      home: ConversationPage(
        campaignId: 'c',
        cache: SecureStorageCacheStore(MemoryStorage()),
        streamClient: provider.client,
        advancedFeatures: advanced,
      ),
    ),
  );
  await _settle(tester);
}

/// Lets a turn, an Undo and the reload after it finish. The turn's end
/// needs real time between frames: the busy bar animates until then.
Future<void> _settle(WidgetTester tester) async {
  for (var round = 0; round < 3; round++) {
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await waitFor(tester, pageIdle, reason: 'the page to be idle');
  }
  await tester.pumpAndSettle();
}

String _field(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField)).controller!.text;

void main() {
  for (final advanced in [false, true]) {
    final mode = advanced ? 'Advanced' : 'simple';

    testWidgets('$mode mode: Undo and Regenerate are on the latest narration '
        'only', (tester) async {
      await _pumpPlay(tester, _PlayingProvider([_t1, _t2]), advanced: advanced);

      expect(_undo, findsOneWidget);
      expect(_regenerate, findsOneWidget);
      // Under the latest narration, below its check.
      final latest = tester.getRect(find.text('It creaks.'));
      expect(tester.getTopLeft(_undo).dy, greaterThan(latest.bottom));
      expect(
        tester.getTopLeft(_undo).dy,
        greaterThan(tester.getRect(find.text('A hall.')).bottom),
      );
    });
  }

  testWidgets('not offered when the turn has no restore point', (tester) async {
    // As the first turn of a campaign played before #546.
    await _pumpPlay(tester, FakeTurnProvider(turns: [_t1]));

    expect(_undo, findsNothing);
    expect(_regenerate, findsNothing);
  });

  testWidgets('not offered while a turn plays', (tester) async {
    final provider = _PlayingProvider([_t1])..hold = Completer<void>();
    await _pumpPlay(tester, provider);
    expect(_undo, findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Wait');
    await tester.tap(find.byTooltip('Send'));
    await tester.pump();
    expect(_undo, findsNothing);
    expect(_regenerate, findsNothing);

    provider.hold!.complete();
    provider.hold = null;
    await _settle(tester);
    expect(_undo, findsOneWidget);
    expect(find.text('Reply 1.'), findsOneWidget);
  });

  testWidgets('Undo asks first, then removes the turn and puts the action '
      'back in the box', (tester) async {
    final provider = _PlayingProvider([_t1, _t2]);
    await _pumpPlay(tester, provider);

    await tester.tap(_undo);
    await tester.pumpAndSettle();
    expect(find.text('Undo this turn?'), findsOneWidget);
    expect(
      find.textContaining(
        'The reply is removed and your action goes back in the box.',
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining('hit points edited in Characters'),
      findsOneWidget,
    );

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(provider.undos, 0);
    expect(find.text('It creaks.'), findsOneWidget);

    await tester.tap(_undo);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-undo')));
    await _settle(tester);

    expect(provider.undos, 1);
    expect(find.text('It creaks.'), findsNothing);
    expect(find.text('Strength check: 15, a success.'), findsNothing);
    expect(find.text('A hall.'), findsOneWidget);
    expect(_field(tester), 'Open the door');
    // Turn 1 has a restore point too in this campaign.
    expect(_undo, findsOneWidget);
  });

  testWidgets('Undo keeps what the player has started typing', (tester) async {
    final provider = _PlayingProvider([_t1, _t2]);
    await _pumpPlay(tester, provider);
    await tester.enterText(find.byType(TextField), 'my draft');

    await tester.tap(_undo);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-undo')));
    await _settle(tester);

    expect(provider.undos, 1);
    expect(_field(tester), 'my draft');
  });

  testWidgets('Regenerate plays the same action again with a new turn ID, '
      'without asking, and announces the new reply once', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    try {
      final semantics = tester.ensureSemantics();
      final provider = _PlayingProvider([_t1, _t2]);
      await _pumpPlay(tester, provider);
      tester.takeAnnouncements();

      await tester.tap(_regenerate);
      await _settle(tester);

      expect(find.byType(AlertDialog), findsNothing);
      expect(provider.undos, 1);
      expect(provider.turnIds, hasLength(1));
      expect(provider.turnIds.single, isNot('t2'));
      expect(provider.turns.last.playerInput, 'Open the door');
      expect(find.text('It creaks.'), findsNothing);
      expect(find.text('Reply 1.'), findsOneWidget);
      expect(_field(tester), isEmpty);
      expect(
        [for (final said in tester.takeAnnouncements()) said.message],
        ['Reply 1.'],
      );
      expect(_undo, findsOneWidget);
      semantics.dispose();
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('the opening scene can be undone and regenerated', (
    tester,
  ) async {
    final provider = _PlayingProvider([
      const TurnRecord(id: 'o1', narration: 'The tide is out.'),
    ]);
    await _pumpPlay(tester, provider);

    await tester.tap(_regenerate);
    await _settle(tester);
    expect(provider.openings, [true]);
    expect(find.text('The tide is out.'), findsNothing);
    expect(find.text('Opening 1.'), findsOneWidget);

    await tester.tap(_undo);
    await tester.pumpAndSettle();
    expect(find.text('Undo the opening scene?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirm-undo')));
    await _settle(tester);

    expect(provider.turns, isEmpty);
    expect(find.text('Opening 1.'), findsNothing);
    expect(find.text('What do you do?'), findsOneWidget);
    expect(_field(tester), isEmpty);
  });

  testWidgets('the Characters hub shows the restored HP after Undo', (
    tester,
  ) async {
    final db = MemoryDatabase();
    final store = LocalTurnStore(db, recapLabel: 'Recap');
    await tester.runAsync(() async {
      await saveCampaignRows(db, 'c');
      await giveSheet(db, 'user-c', wizardSheet());
      final state = EngineStateStore(db);
      await state.saveMechanicalState(
        'c',
        'npc-c',
        MechanicalState.validate({
          'hit_points_current': 10,
          'hit_points_maximum': 10,
        }),
      );
      for (final (id, input) in [('t1', 'Look'), ('t2', 'Rest')]) {
        await store.saveTurn(
          campaignId: 'c',
          existing: await store.listTurns('c'),
          id: id,
          playerInput: input,
          narration: 'Reply to $input.',
        );
      }
      // Edited in Characters since the last turn (#515).
      await state.saveMechanicalState(
        'c',
        'npc-c',
        MechanicalState.validate({
          'hit_points_current': 3,
          'hit_points_maximum': 10,
        }),
      );
    });
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: storybookTheme(),
        home: ConversationPage(
          campaignId: 'c',
          cache: SecureStorageCacheStore(MemoryStorage()),
          streamClient: TurnStreamClient.withProvider(
            OfflineTurnProvider(store: store),
            mode: ProviderMode.offline,
          ),
          characters: CampaignCharactersService(
            db,
            rules: () async => loadSrdRules(),
          ),
        ),
      ),
    );
    await _settle(tester);
    await tester.tap(find.byKey(const Key('open-characters')));
    await _settle(tester);
    expect(find.text('Hit points: 3/10'), findsOneWidget);
    // The hub covers the play screen (#954): close it to Undo.
    await tester.pageBack();
    await _settle(tester);

    await tester.tap(_undo);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-undo')));
    await _settle(tester);
    await _settle(tester);

    expect(find.text('Reply to Rest.'), findsNothing);
    expect(_field(tester), 'Rest');
    await tester.tap(find.byKey(const Key('open-characters')));
    await _settle(tester);
    expect(find.text('Hit points: 3/10'), findsNothing);
    expect(find.text('Hit points: 10/10'), findsOneWidget);
  });

  group('roleplay markup (#745)', () {
    const marked = TurnRecord(
      id: 't2',
      playerInput: '*draws her sword* (make it tense) Stand back!',
      narration: 'The guard *flinches*.',
    );
    const notesOnly = TurnRecord(
      id: 't2',
      playerInput: '(skip to morning)',
      narration: 'Dawn comes.',
    );

    /// The spans of the story text that reads [plain].
    List<TextSpan> spans(WidgetTester tester, String plain) =>
        (tester.widget<Text>(find.text(plain)).textSpan! as TextSpan).children!
            .cast<TextSpan>();

    testWidgets('asterisk text is italic and notes are hidden', (tester) async {
      final semantics = tester.ensureSemantics();
      await _pumpPlay(tester, _PlayingProvider([_t1, marked]));

      expect(find.textContaining('make it tense'), findsNothing);
      final action = spans(tester, 'draws her sword Stand back!');
      expect(action.first.text, 'draws her sword');
      expect(action.first.style?.fontStyle, FontStyle.italic);
      expect(action.last.style?.fontStyle, isNull);
      final narration = spans(tester, 'The guard flinches.');
      expect(narration[1].text, 'flinches');
      expect(narration[1].style?.fontStyle, FontStyle.italic);
      // A screen reader hears neither the note nor the asterisks.
      expect(
        find.bySemanticsLabel('You: draws her sword Stand back!'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(RegExp('make it tense|\\*')), findsNothing);
      semantics.dispose();
    });

    testWidgets('an action of only notes shows nothing', (tester) async {
      await _pumpPlay(tester, _PlayingProvider([_t1, notesOnly]));

      expect(find.textContaining('skip to morning'), findsNothing);
      expect(find.text('Dawn comes.'), findsOneWidget);
      // Only the two narrations and the first action are shown.
      expect(find.byType(StoryPassage), findsNWidgets(3));
    });

    testWidgets('Undo puts the action back with its notes', (tester) async {
      await _pumpPlay(tester, _PlayingProvider([_t1, marked]));

      await tester.tap(_undo);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm-undo')));
      await _settle(tester);

      expect(_field(tester), '*draws her sword* (make it tense) Stand back!');
    });

    testWidgets('Undo of a notes-only action puts the notes back', (
      tester,
    ) async {
      await _pumpPlay(tester, _PlayingProvider([_t1, notesOnly]));

      await tester.tap(_undo);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm-undo')));
      await _settle(tester);

      expect(_field(tester), '(skip to morning)');
    });

    testWidgets('the notes are sent to the model, and again on Regenerate', (
      tester,
    ) async {
      final provider = _PlayingProvider([_t1]);
      await _pumpPlay(tester, provider);
      await tester.enterText(
        find.byType(TextField),
        '(skip to morning) *yawns*',
      );
      await tester.tap(find.byTooltip('Send'));
      await _settle(tester);
      expect(find.textContaining('skip to morning'), findsNothing);
      expect(find.text('yawns'), findsOneWidget);

      await tester.tap(_regenerate);
      await _settle(tester);
      expect(provider.turns.last.playerInput, '(skip to morning) *yawns*');
      expect(provider.turns, hasLength(2));
    });
  });
}
