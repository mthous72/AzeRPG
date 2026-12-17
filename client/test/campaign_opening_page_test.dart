// A new campaign opens with a welcome and an opening scene (#325): the play
// screen plays the opening turn the first time a campaign with no turns is
// opened, once play is possible, and lets the player retry it or type their
// first action instead when it fails.
import 'dart:async';

import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/screens/widgets/play/message_list.dart';
import 'package:azerpg_client/services/conversation/conversation_cache.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';
import 'support/settle.dart';

const _opening = 'Edrin waves you over.';
const _welcome = Key('opening-welcome');

/// Plays the opening as [_opening] and an action as "You look.", saving
/// each under its turn ID. With [live], the turn's narration comes from it
/// instead. With [failures], that many turns fail first. With [offline],
/// loading turns fails.
class _OpeningProvider extends FakeTurnProvider {
  _OpeningProvider({super.turns, this.failures = 0, this.offline = false});

  int failures;
  bool offline;
  // ignore: close_sinks - a fake's stream, ended by the tests that drive it
  StreamController<String>? live;

  @override
  Future<List<TurnRecord>> loadTurns(String campaignId) async {
    if (offline) throw const TurnStreamException('offline');
    return turns;
  }

  @override
  Stream<TurnEvent> play(String playerInput, String? turnId) async* {
    if (failures > 0) {
      failures--;
      throw const TurnStreamException('The opening could not be played');
    }
    final opening = openings.last;
    final text = StringBuffer();
    if (live case final source?) {
      await for (final chunk in source.stream) {
        text.write(chunk);
        yield TurnEvent.narration(chunk);
      }
    } else {
      text.write(opening ? _opening : 'You look.');
      yield TurnEvent.narration(text.toString());
    }
    turns = [
      ...turns,
      TurnRecord(
        id: turnId!,
        playerInput: opening ? '' : playerInput,
        narration: text.toString(),
      ),
    ];
  }
}

void main() {
  late MemoryStorage storage;
  late InMemorySecureKeyStore keyStore;

  setUp(() {
    storage = MemoryStorage();
    keyStore = InMemorySecureKeyStore();
  });

  /// Opens the play screen. '/providers' stands in for the Providers page:
  /// it saves [keyOnProviders], if given, and closes.
  Future<void> open(
    WidgetTester tester,
    FakeTurnProvider provider, {
    bool playOpening = true,
    bool withKeyStore = false,
    String? keyOnProviders,
    bool wait = true,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        routes: {
          '/providers': (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                if (keyOnProviders != null) {
                  await keyStore.writeOpenRouterKey(keyOnProviders);
                }
                if (context.mounted) Navigator.of(context).pop();
              },
              child: const Text('Done'),
            ),
          ),
        },
        home: ConversationPage(
          campaignId: 'campaign',
          cache: SecureStorageCacheStore(storage),
          streamClient: provider.client,
          keyStore: withKeyStore ? keyStore : null,
          playOpening: playOpening,
        ),
      ),
    );
    if (wait) await settle(tester);
  }

  bool sendEnabled(WidgetTester tester) =>
      tester
          .widget<IconButton>(
            find.ancestor(
              of: find.byTooltip('Send'),
              matching: find.byType(IconButton),
            ),
          )
          .onPressed !=
      null;

  testWidgets('plays the opening with a welcome, then shows the narration', (
    tester,
  ) async {
    final provider = _OpeningProvider()..live = StreamController<String>();
    await open(tester, provider, wait: false);
    await tester.pump();
    await tester.pump();

    expect(provider.openings, [true]);
    expect(find.byKey(_welcome), findsOneWidget);
    expect(find.text('Your story begins…'), findsOneWidget);
    expect(find.text('What do you do?'), findsNothing);

    provider.live!.add('Edrin waves ');
    await tester.pump();
    await tester.pump();
    expect(find.byKey(_welcome), findsOneWidget);
    expect(find.text('Edrin waves '), findsOneWidget);

    provider.live!.add('you over.');
    await provider.live!.close();
    await settle(tester);

    expect(find.text(_opening), findsOneWidget);
    expect(find.byKey(_welcome), findsNothing);
    // No player action: the opening is narration only.
    expect(find.byType(StoryPassage), findsOneWidget);
    expect(
      tester.widget<StoryPassage>(find.byType(StoryPassage)).player,
      isFalse,
    );
    expect(provider.turns.single.playerInput, '');
    expect(sendEnabled(tester), isTrue);
  });

  testWidgets('a campaign with turns gets no opening', (tester) async {
    final provider = _OpeningProvider(
      turns: [
        const TurnRecord(id: 't1', playerInput: 'look', narration: 'Rain.'),
      ],
    );
    await open(tester, provider);

    expect(provider.turnIds, isEmpty);
    expect(find.byKey(_welcome), findsNothing);
  });

  testWidgets('without playOpening, no opening is played', (tester) async {
    final provider = _OpeningProvider();
    await open(tester, provider, playOpening: false);

    expect(provider.turnIds, isEmpty);
    expect(find.text('What do you do?'), findsOneWidget);
  });

  testWidgets('with no key, asks to connect first, then opens', (tester) async {
    final provider = _OpeningProvider();
    await open(
      tester,
      provider,
      withKeyStore: true,
      keyOnProviders: 'sk-or-test-key',
    );

    expect(find.byKey(const Key('connect-openrouter')), findsOneWidget);
    expect(provider.turnIds, isEmpty);

    await tester.tap(find.byKey(const Key('connect-openrouter-providers')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await settle(tester);

    expect(find.byKey(const Key('connect-openrouter')), findsNothing);
    expect(provider.openings, [true]);
    expect(find.text(_opening), findsOneWidget);
  });

  testWidgets('a failed opening can be retried with the same turn', (
    tester,
  ) async {
    final provider = _OpeningProvider(failures: 1);
    await open(tester, provider);

    expect(
      find.textContaining('The opening could not be played'),
      findsOneWidget,
    );
    expect(find.text('Retry'), findsOneWidget);
    expect(sendEnabled(tester), isTrue);

    await tester.tap(find.text('Retry'));
    await settle(tester);

    expect(provider.openings, [true, true]);
    expect(provider.turnIds[1], provider.turnIds[0]);
    expect(find.text(_opening), findsOneWidget);
  });

  testWidgets('after a failed opening, typing an action plays it instead', (
    tester,
  ) async {
    final provider = _OpeningProvider(failures: 1);
    await open(tester, provider);

    await tester.enterText(find.byType(TextField), 'look');
    await tester.tap(find.byTooltip('Send'));
    await settle(tester);

    expect(provider.openings, [true, false]);
    expect(provider.turnIds[1], isNot(provider.turnIds[0]));
    expect(find.text('You look.'), findsOneWidget);
    expect(find.text('look'), findsOneWidget);
    expect(provider.openings.where((opening) => opening), hasLength(1));
  });

  testWidgets('when the campaign cannot be loaded, no opening is played', (
    tester,
  ) async {
    final provider = _OpeningProvider(offline: true);
    // Offline, Send stays disabled, so wait for the error instead.
    await open(tester, provider, wait: false);
    await settle(
      tester,
      until: () => find.text('offline.').evaluate().isNotEmpty,
    );

    expect(provider.turnIds, isEmpty);
    expect(find.text('offline.'), findsOneWidget);
  });

  testWidgets('an opening interrupted by a restart can be retried', (
    tester,
  ) async {
    await ConversationCache(
      SecureStorageCacheStore(storage),
      'campaign',
    ).savePending((turnId: 't', input: ''));
    final provider = _OpeningProvider();
    await open(tester, provider);

    expect(
      find.text(
        'The opening scene was interrupted. Retry, or type your first '
        'action.',
      ),
      findsOneWidget,
    );
    expect(provider.turnIds, isEmpty);
    expect(sendEnabled(tester), isTrue);

    await tester.tap(find.text('Retry'));
    await settle(tester);

    expect(provider.turnIds, ['t']);
    expect(provider.openings, [true]);
    expect(find.text(_opening), findsOneWidget);
    expect(find.textContaining('interrupted'), findsNothing);
  });

  testWidgets('a pending opening clears once the campaign has turns', (
    tester,
  ) async {
    await ConversationCache(
      SecureStorageCacheStore(storage),
      'campaign',
    ).savePending((turnId: 't', input: ''));
    final provider = _OpeningProvider(
      turns: [const TurnRecord(id: 't', playerInput: '', narration: _opening)],
    );
    await open(tester, provider);

    expect(find.textContaining('interrupted'), findsNothing);
    expect(provider.turnIds, isEmpty);
    expect(find.text(_opening), findsOneWidget);
  });
}
