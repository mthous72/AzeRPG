// Pacing prompts (#236): a scene that has stalled is offered a suggestion
// in the conversation screen. It is optional and changes nothing by itself.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/network_timeouts.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/outlines/outline_service.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/backend_turn_provider.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/offline_turn_provider.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';

const campaignId = 'c';

const parameters = <String, dynamic>{
  'mode': 'guided',
  'brief': 'Reach the harbour.',
  'act_count': 1,
};

String reply(String narration, [List<Object?> proposals = const []]) =>
    jsonEncode({'narration': narration, 'proposals': proposals});

const finishBeat = {
  'type': 'beat_transition',
  'updates': {'status': 'completed'},
  'reason': 'Done.',
};

const stalledScene = CurrentScene(
  title: 'The Harbour Gate',
  objective: 'Get past the guard.',
  pacing: PacingPrompt(beatId: 'beat-1', message: 'Talk to the guard.'),
);

void main() {
  group('the device', () {
    late MemoryDatabase database;
    late LocalTurnStore store;
    late EngineStateStore state;
    late OutlineService outlines;

    setUp(() async {
      database = MemoryDatabase();
      store = LocalTurnStore(database, recapLabel: 'Recap');
      state = EngineStateStore(database);
      outlines = OutlineService(database: database, mode: ProviderMode.offline);
      await saveCampaignRows(database, campaignId);
    });

    Future<OutlineDraft> approve() async {
      final draft = await outlines.generate(campaignId, parameters);
      final accepted = await outlines.review(campaignId, draft.version,
          accept: true, reason: 'Good.');
      // A turn counts when it is later than the beat's start, and a test
      // plays faster than the clock ticks.
      await Future<void>.delayed(const Duration(milliseconds: 20));
      return accepted;
    }

    DirectTurnProvider direct(List<String> replies) {
      var next = 0;
      return DirectTurnProvider(
        store: store,
        sx5: Sx5Loader(sourceUrl: ''),
        openRouter: OpenRouterClient(
          keyStore: FakeKeyStore(key: 'sk-test'),
          httpClient: MockClient.streaming((request, body) async {
            await body.drain<void>();
            return sseResponse([
              openRouterDelta(replies[next++]),
              openRouterDone,
            ]);
          }),
        ),
      );
    }

    Future<void> play(TurnProvider provider, int count) async {
      for (var turn = 0; turn < count; turn++) {
        await provider
            .stream(TurnTrace('r'),
                campaignId: campaignId, playerInput: 'wait $turn')
            .drain<void>();
        // Turns are told apart by their times.
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    }

    test('offers nothing until several turns were played on the beat',
        () async {
      await approve();
      final offline = OfflineTurnProvider(store: store);
      expect((await offline.loadScene(campaignId))!.pacing, isNull);

      await play(offline, stalledTurnCount - 1);
      expect((await offline.loadScene(campaignId))!.pacing, isNull);

      await play(offline, 1);
      final scene = (await offline.loadScene(campaignId))!;
      final position =
          outlinePosition(await state.approvedOutline(campaignId))!;
      expect(scene.pacing!.beatId, position.beat.id);
      expect(scene.pacing!.message, contains(position.beat.title));
      expect(scene.pacing!.message, contains(position.beat.objective));
      expect(scene.title, position.scene.title);
    });

    test('offering it changes neither the outline nor the turns', () async {
      final approved = await approve();
      final offline = OfflineTurnProvider(store: store);
      await play(offline, stalledTurnCount);
      final turns = jsonEncode(database.tables['turns']);

      expect((await offline.loadScene(campaignId))!.pacing, isNotNull);

      expect((await state.approvedOutline(campaignId))!.json, approved.json);
      expect(jsonEncode(database.tables['turns']), turns);
    });

    test('a turn that finishes the beat ends the stall', () async {
      await approve();
      final provider = direct([
        for (var turn = 0; turn < stalledTurnCount; turn++)
          reply('Nothing $turn.'),
        reply('The gate opens.', [finishBeat]),
        reply('On the quay.'),
      ]);
      await play(provider, stalledTurnCount);
      expect((await provider.loadScene(campaignId))!.pacing, isNotNull);

      await play(provider, 1);
      expect((await provider.loadScene(campaignId))!.pacing, isNull);

      // One turn on the new beat is not a stall.
      await play(provider, 1);
      expect((await provider.loadScene(campaignId))!.pacing, isNull);
    });

    test('a restore to before the stall ends it', () async {
      await approve();
      final offline = OfflineTurnProvider(store: store);
      await play(offline, stalledTurnCount);
      expect((await offline.loadScene(campaignId))!.pacing, isNotNull);

      await database.restoreCampaignTo(campaignId, stalledTurnCount - 1);

      expect((await offline.loadScene(campaignId))!.pacing, isNull);
    });

    test('turns played before the outline was approved do not count', () async {
      final offline = OfflineTurnProvider(store: store);
      await play(offline, stalledTurnCount + 2);

      await approve();

      expect((await offline.loadScene(campaignId))!.pacing, isNull);
    });

    test('turns saved with no time do not count', () async {
      await approve();
      for (var turn = 1; turn <= stalledTurnCount; turn++) {
        await store.saveTurn(
          campaignId: campaignId,
          existing: await store.listTurns(campaignId),
          id: 't$turn',
          playerInput: 'wait',
          narration: 'Nothing.',
        );
      }

      final scene =
          await OfflineTurnProvider(store: store).loadScene(campaignId);

      expect(scene, isNotNull);
      expect(scene!.pacing, isNull);
    });

    test('the backend offers none', () async {
      expect(
          await BackendTurnProvider(
            baseUrl: 'http://backend.test',
            httpClient: MockClient((_) async => throw StateError('no call')),
            timeouts: NetworkTimeouts.standard,
          ).loadScene(campaignId),
          isNull);
    });
  });

  group('conversation screen', () {
    Future<void> open(WidgetTester tester, FakeTurnProvider provider) async {
      await tester.pumpWidget(MaterialApp(
        home: ConversationPage(
          campaignId: 'campaign',
          cache: SecureStorageCacheStore(MemoryStorage()),
          streamClient: provider.client,
        ),
      ));
      await tester.pumpAndSettle();
    }

    final prompt = find.byKey(const Key('pacing-prompt'));

    testWidgets('shows the suggestion for a stalled scene', (tester) async {
      final provider = FakeTurnProvider()..scene = stalledScene;

      await open(tester, provider);

      expect(prompt, findsOneWidget);
      expect(find.text('Suggestion: Talk to the guard.'), findsOneWidget);
      // It is advice: nothing is sent, and the player can still write.
      expect(provider.turnIds, isEmpty);
      expect(tester.widget<TextField>(find.byType(TextField)).enabled, isTrue);
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,
          isEmpty);
    });

    testWidgets('shows none when the scene is not stalled', (tester) async {
      await open(
          tester,
          FakeTurnProvider()
            ..scene = const CurrentScene(
                title: 'The Harbour Gate', objective: 'Get past the guard.'));

      expect(prompt, findsNothing);
      expect(find.byKey(const Key('current-scene')), findsOneWidget);
    });

    testWidgets('dismissing it hides it and plays nothing', (tester) async {
      final provider = FakeTurnProvider()..scene = stalledScene;
      await open(tester, provider);

      await tester.tap(find.byKey(const Key('pacing-dismiss')));
      await tester.pumpAndSettle();

      expect(prompt, findsNothing);
      expect(provider.turnIds, isEmpty);
      expect(find.byKey(const Key('current-scene')), findsOneWidget);

      // It stays away while the campaign is on the same beat.
      await tester.tap(find.byTooltip('Reload campaign'));
      await tester.pumpAndSettle();
      expect(prompt, findsNothing);
    });

    testWidgets('a dismissed suggestion returns for another beat',
        (tester) async {
      final provider = FakeTurnProvider()..scene = stalledScene;
      await open(tester, provider);
      await tester.tap(find.byKey(const Key('pacing-dismiss')));
      await tester.pumpAndSettle();

      provider.scene = const CurrentScene(
        title: 'The Quay',
        objective: 'Find the ship.',
        pacing: PacingPrompt(beatId: 'beat-2', message: 'Ask a sailor.'),
      );
      await tester.tap(find.byTooltip('Reload campaign'));
      await tester.pumpAndSettle();

      expect(find.text('Suggestion: Ask a sailor.'), findsOneWidget);
    });

    testWidgets('the player can play on with the suggestion showing',
        (tester) async {
      final provider = FakeTurnProvider()..scene = stalledScene;
      await open(tester, provider);

      await tester.enterText(find.byType(TextField), 'bribe the guard');
      await tester.tap(find.byTooltip('Send'));
      await tester.pumpAndSettle();

      expect(provider.turnIds, hasLength(1));
      expect(prompt, findsOneWidget);
    });
  });
}
