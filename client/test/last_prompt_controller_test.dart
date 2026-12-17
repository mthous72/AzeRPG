// The play screen's controller holds the prompt the latest story turn sent
// (#471), in memory only.
import 'dart:async';
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/conversation/conversation_cache.dart';
import 'package:azerpg_client/services/conversation/conversation_controller.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'support/app_storage.dart';
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';

const _campaignId = 'c';

TurnPrompt _prompt(String action) => TurnPrompt([
  const ChatMessage('system', '[engine]\nDirect the story.'),
  ChatMessage('user', 'Player action: $action'),
]);

/// Plays each turn with the next of [scripted]. A turn that ends is saved.
class _Scripted extends FakeTurnProvider {
  _Scripted(this.scripted);

  final List<Stream<TurnEvent> Function()> scripted;
  var _next = 0;

  @override
  Stream<TurnEvent> play(String playerInput, String? turnId) async* {
    yield* scripted[_next++]();
    turns = [
      ...turns,
      TurnRecord(id: turnId!, playerInput: playerInput, narration: 'Done.'),
    ];
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  useIsolatedAppStorage();

  ConversationController controller(
    TurnStreamClient client, {
    MemoryStorage? storage,
  }) {
    final conversation = ConversationController(
      campaignId: _campaignId,
      streamClient: client,
      cache: ConversationCache(
        SecureStorageCacheStore(storage ?? MemoryStorage()),
        _campaignId,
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

  test('a restart discards the narration shown so far (#699)', () async {
    final events = StreamController<TurnEvent>();
    final conversation = controller(_Scripted([() => events.stream]).client);
    await conversation.reload();

    conversation.send('look');
    events.add(const TurnEvent.narration("I'm sorry, but I can't"));
    await pumpEventQueue();
    expect(conversation.partial, contains("I'm sorry"));

    events.add(const TurnEvent.restart());
    await pumpEventQueue();
    expect(conversation.partial, isEmpty);

    events.add(const TurnEvent.narration('Rain falls.'));
    await pumpEventQueue();
    expect(conversation.partial, 'Rain falls.');

    await events.close();
    await settle(conversation);
  });

  test('holds the prompt a turn sent, and the next turn replaces it', () async {
    final first = _prompt('look');
    final second = _prompt('wait');
    final conversation = controller(
      _Scripted([
        () => Stream.fromIterable([
          TurnPromptSent(first),
          const TurnEvent.narration('Rain.'),
        ]),
        () => Stream.fromIterable([
          TurnPromptSent(second),
          const TurnEvent.narration('Wind.'),
        ]),
      ]).client,
    );
    await conversation.reload();
    expect(conversation.lastPrompt, isNull);

    conversation.send('look');
    await settle(conversation);

    expect(conversation.lastPrompt!.text, first.text);
    expect(
      [for (final m in conversation.lastPrompt!.messages) m.role],
      ['system', 'user'],
    );

    conversation.send('wait');
    await settle(conversation);

    expect(conversation.lastPrompt!.text, second.text);
  });

  test('the prompt alone does not start streaming', () async {
    final narrate = Completer<void>();
    final conversation = controller(
      _Scripted([
        () async* {
          yield TurnPromptSent(_prompt('look'));
          await narrate.future;
          yield const TurnEvent.narration('Rain.');
        },
      ]).client,
    );
    await conversation.reload();

    conversation.send('look');
    for (var i = 0; i < 20 && conversation.lastPrompt == null; i++) {
      await Future<void>.delayed(Duration.zero);
    }

    expect(conversation.lastPrompt, isNotNull);
    expect(conversation.status, TurnStatus.connecting);
    narrate.complete();
    await settle(conversation);
    expect(conversation.status, TurnStatus.completed);
  });

  test('a failed turn keeps its prompt', () async {
    final prompt = _prompt('look');
    final conversation = controller(
      _Scripted([
        () async* {
          yield TurnPromptSent(prompt);
          throw const TurnStreamException('The model is down.');
        },
      ]).client,
    );
    await conversation.reload();

    conversation.send('look');
    await settle(conversation);

    expect(conversation.status, TurnStatus.failed);
    expect(conversation.lastPrompt!.text, prompt.text);
  });

  test("a cancelled run's late prompt is ignored", () async {
    final gate = Completer<void>();
    final retried = _prompt('look again');
    final conversation = controller(
      _Scripted([
        () async* {
          await gate.future;
          yield TurnPromptSent(_prompt('stale'));
        },
        () => Stream.fromIterable([
          TurnPromptSent(retried),
          const TurnEvent.narration('Rain.'),
        ]),
      ]).client,
    );
    await conversation.reload();

    conversation.send('look');
    await pumpEventQueue();
    // The cancel finishes once the waiting turn moves on.
    final cancelled = conversation.cancel();
    gate.complete();
    await cancelled;
    await pumpEventQueue();
    expect(conversation.lastPrompt, isNull);

    unawaited(conversation.retry());
    await settle(conversation);

    expect(conversation.lastPrompt!.text, retried.text);
  });

  test('a played turn leaves the prompt in no database row or cache', () async {
    final database = MemoryDatabase();
    final storage = MemoryStorage();
    await saveCampaignRows(database, _campaignId);
    final provider = DirectTurnProvider(
      store: LocalTurnStore(database, recapLabel: 'Recap'),
      sx5: Sx5Loader(sourceUrl: ''),
      openRouter: OpenRouterClient(
        keyStore: FakeKeyStore(key: 'sk-test'),
        httpClient: MockClient.streaming((request, body) async {
          await body.drain<void>();
          return sseResponse([
            openRouterDelta(
              jsonEncode({'narration': 'The gate opens.', 'proposals': []}),
            ),
            openRouterDone,
          ]);
        }),
      ),
    );
    final conversation = controller(
      TurnStreamClient.withProvider(provider, mode: ProviderMode.direct),
      storage: storage,
    );
    await conversation.reload();

    conversation.send('open the gate');
    await settle(conversation);

    expect(conversation.status, TurnStatus.completed);
    // Text that only the prompt holds: the engine's own instructions.
    const sentinel = 'You are the campaign director.';
    expect(conversation.lastPrompt!.text, contains(sentinel));
    expect(jsonEncode(database.tables), contains('The gate opens.'));
    expect(jsonEncode(database.tables), isNot(contains(sentinel)));
    expect(jsonEncode(database.settings), isNot(contains(sentinel)));
    expect(jsonEncode(storage.values), isNot(contains(sentinel)));
  });
}
