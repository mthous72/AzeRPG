// The play screen's Last prompt view (#471): with Advanced features on in
// direct mode, the prompt the latest story turn sent, behind the
// campaign's director mode.
import 'dart:async';

import 'package:azerpg_client/engine/engine.dart' show ChatMessage, TurnPrompt;
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/services/conversation/session_cost.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/settings/director_mode_store.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:azerpg_client/services/turns/last_prompt.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/settle.dart';

const _campaignId = 'c';
const _sentinel = 'SENTINEL-drowned-chapel';

const _prompt = TurnPrompt([
  ChatMessage(
    'system',
    '[engine]\nDirect the story.\nHidden places: $_sentinel\n\n[rules]\nR.',
  ),
  ChatMessage('user', '[campaign]\nAsh Coast'),
  ChatMessage('user', 'Player action: look'),
]);

const _wide = Size(1280, 800);
const _phone = Size(412, 915);

/// Plays each turn with the next of [turns]: true sends [_prompt] and
/// narrates, false fails before sending anything. A turn that ends is
/// saved.
class _Provider extends FakeTurnProvider {
  _Provider({super.mode, this.plays = const [true]});

  final List<bool> plays;
  var _next = 0;

  @override
  Stream<TurnEvent> play(String playerInput, String? turnId) {
    if (!plays[_next++]) {
      return Stream.error(const TurnStreamException('Busy.'));
    }
    turns = [
      ...turns,
      TurnRecord(id: turnId!, playerInput: playerInput, narration: 'Rain.'),
    ];
    return Stream.fromIterable(const [
      TurnPromptSent(_prompt),
      TurnEvent.narration('Rain.'),
    ]);
  }
}

Future<void> _pumpPlay(
  WidgetTester tester, {
  Size size = _wide,
  bool advanced = true,
  bool director = false,
  bool store = true,
  FakeTurnProvider? provider,
  MemoryDatabase? database,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = database ?? MemoryDatabase();
  if (director) db.settings[DirectorModeStore.key(_campaignId)] = true;
  await tester.pumpWidget(
    MaterialApp(
      theme: storybookTheme(),
      home: ConversationPage(
        campaignId: _campaignId,
        cache: SecureStorageCacheStore(MemoryStorage()),
        streamClient: (provider ?? _Provider()).client,
        directorMode: store ? DirectorModeStore(db) : null,
        advancedFeatures: advanced,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _playTurn(WidgetTester tester, [String action = 'look']) async {
  await tester.enterText(find.byType(TextField), action);
  await tester.tap(find.byTooltip('Send'));
  // Send is still enabled for a moment after the tap, so the idle check
  // alone could pass before the turn starts: wait for its end status.
  await settle(
    tester,
    until: () => find
        .textContaining(RegExp('Status: (completed|failed)'))
        .evaluate()
        .isNotEmpty,
  );
}

Future<void> _openMore(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('play-more')));
  await tester.pumpAndSettle();
}

Future<void> _openLastPrompt(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Last prompt'));
  await tester.pumpAndSettle();
}

IconButton _copyButton(WidgetTester tester) =>
    tester.widget<IconButton>(find.byKey(const Key('last-prompt-copy')));

void main() {
  group('the action', () {
    for (final size in [_wide, _phone]) {
      testWidgets('is hidden with Advanced features off at ${size.width}', (
        tester,
      ) async {
        await _pumpPlay(tester, size: size, advanced: false);

        expect(find.byKey(const Key('last-prompt')), findsNothing);
        expect(find.byTooltip('Last prompt'), findsNothing);
        await _openMore(tester);
        expect(
          find.widgetWithText(MenuItemButton, 'Last prompt'),
          findsNothing,
        );
      });
    }

    testWidgets('is an icon on a wide window', (tester) async {
      await _pumpPlay(tester);

      expect(find.byTooltip('Last prompt'), findsOneWidget);
    });

    testWidgets(
      'is under More on a narrow window, enabled while a turn plays',
      (tester) async {
        final provider = HangingProvider();
        await _pumpPlay(tester, size: _phone, provider: provider);
        expect(find.byTooltip('Last prompt'), findsNothing);
        await tester.enterText(find.byType(TextField), 'look');
        await tester.tap(find.byTooltip('Send'));
        await tester.pump();

        await _openMore(tester);
        final item = find.widgetWithText(MenuItemButton, 'Last prompt');
        expect(item, findsOneWidget);
        expect(tester.widget<MenuItemButton>(item).onPressed, isNotNull);
        await provider.events.close();
        await tester.pumpAndSettle();
      },
    );

    testWidgets('is hidden offline', (tester) async {
      await _pumpPlay(tester, provider: _Provider(mode: ProviderMode.offline));

      expect(find.byTooltip('Last prompt'), findsNothing);
    });

    testWidgets('is hidden with no director store', (tester) async {
      await _pumpPlay(tester, store: false);

      expect(find.byTooltip('Last prompt'), findsNothing);
    });
  });

  group('the page', () {
    testWidgets('with director mode off shows the switch and no prompt', (
      tester,
    ) async {
      await _pumpPlay(tester);
      await _playTurn(tester);

      await _openLastPrompt(tester);

      expect(find.byKey(const Key('director-mode')), findsOneWidget);
      expect(
        find.text('Turn on director mode to see the prompt.'),
        findsOneWidget,
      );
      expect(find.textContaining(_sentinel), findsNothing);
      expect(find.byKey(const Key('last-prompt-total')), findsNothing);
      expect(_copyButton(tester).onPressed, isNull);
    });

    testWidgets('turning director mode on saves it and shows the prompt', (
      tester,
    ) async {
      final database = MemoryDatabase();
      await _pumpPlay(tester, database: database);
      await _playTurn(tester);
      await _openLastPrompt(tester);

      await tester.tap(find.byKey(const Key('director-mode')));
      await tester.pumpAndSettle();

      expect(database.settings[DirectorModeStore.key(_campaignId)], true);
      expect(find.byKey(const Key('last-prompt-total')), findsOneWidget);
      expect(_copyButton(tester).onPressed, isNotNull);
    });

    testWidgets('with no turn played says so', (tester) async {
      await _pumpPlay(tester, director: true);

      await _openLastPrompt(tester);

      expect(find.byKey(const Key('last-prompt-none')), findsOneWidget);
      expect(_copyButton(tester).onPressed, isNull);
    });

    testWidgets('after a turn shows the messages, layers and tokens', (
      tester,
    ) async {
      await _pumpPlay(tester, director: true);
      await _playTurn(tester);

      await _openLastPrompt(tester);

      final last = LastPrompt.of(_prompt);
      expect(
        find.text(
          'About ${SessionCost.formatTokens(last.tokens)} tokens in '
          '3 messages. Kept only while this campaign is open.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Director only'), findsOneWidget);
      expect(find.text('1. system'), findsOneWidget);
      expect(find.text('2. user'), findsOneWidget);
      expect(find.text('3. user'), findsOneWidget);
      expect(
        find.text(
          'About ${SessionCost.formatTokens(last.messages[0].tokens)} '
          'tokens',
        ),
        findsWidgets,
      );

      await tester.tap(find.text('1. system'));
      await tester.pumpAndSettle();

      final engine = last.messages[0].layers.first;
      expect(
        find.byKey(const Key('last-prompt-layer-0-engine')),
        findsOneWidget,
      );
      expect(
        find.text(
          '[engine] · about '
          '${SessionCost.formatTokens(engine.tokens)} tokens',
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('last-prompt-layer-0-rules')),
        findsOneWidget,
      );
      expect(
        find.textContaining(_sentinel, findRichText: true),
        findsOneWidget,
      );
    });

    testWidgets('Copy puts the exact prompt on the clipboard', (tester) async {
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
      await _pumpPlay(tester, director: true);
      await _playTurn(tester);
      await _openLastPrompt(tester);

      await tester.tap(find.byKey(const Key('last-prompt-copy')));
      await tester.pumpAndSettle();

      expect(copied, _prompt.text);
      expect(find.text('Prompt copied.'), findsOneWidget);
    });

    testWidgets('a failed turn after a good one keeps the earlier prompt', (
      tester,
    ) async {
      await _pumpPlay(
        tester,
        director: true,
        provider: _Provider(plays: [true, false]),
      );
      await _playTurn(tester);
      await _playTurn(tester, 'wait');
      expect(find.textContaining('Busy.'), findsWidgets);

      await _openLastPrompt(tester);

      expect(find.byKey(const Key('last-prompt-total')), findsOneWidget);
      expect(find.text('1. system'), findsOneWidget);
    });
  });
}
