// The NPC state screen (#242): what the player may know of the primary
// NPC, read from the local database, with director-only parts left out.
import 'dart:async';
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/screens/npc_state_page.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/npc_state/npc_state_service.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:azerpg_client/theme/open_book.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/npc_entries.dart';
import 'support/sse.dart';
import 'support/diagnostics.dart';

const campaignId = 'c';
const npcId = 'npc-c';

/// A state with something of every kind, public and not.
NpcState fullState() => NpcState.validate({
  'character_id': npcId,
  'goals': ['Keep the gate shut'],
  'knowledge': ['The tide turns at dusk'],
  'emotions': {'trust': 0.5, 'fear': -0.25},
  'relationships': {'Ari': 0.4},
  'relationship_records': [
    {
      'subject_id': npcId,
      'object_id': 'user-c',
      'value': -0.6,
      'label': 'Rival of the pilot',
      'visibility': 'player',
    },
    {
      'subject_id': npcId,
      'object_id': 'user-c',
      'value': 0.2,
      'visibility': 'player',
    },
    {
      'subject_id': npcId,
      'object_id': 'user-c',
      'value': 0.9,
      'label': 'Secretly Ari\'s uncle',
      'visibility': 'director',
    },
  ],
  'world_facts': [
    {'statement': 'The harbour chain is down.', 'visibility': 'player'},
    {'statement': 'The lighthouse is a trap.', 'visibility': 'director'},
    {
      'statement': 'The ledger is forged.',
      'visibility': 'player',
      'status': 'private',
    },
  ],
  'private_notes': ['Plans to sell the key'],
});

/// The NPC's memories, public and not: campaign facts it owns (#600).
List<CampaignFact> fullMemories() => [
  for (final (content, visibility) in [
    ('Ari asked about the gate.', 'player'),
    ('Took a bribe last winter.', 'director'),
  ])
    CampaignFact.memory(
      campaignId,
      npcId,
      Memory.validate({'content': content, 'visibility': visibility}),
    ),
];

/// Saves [fullState] and [fullMemories].
Future<void> saveFullState(EngineStateStore state) async {
  await state.saveNpcState(campaignId, fullState());
  for (final fact in fullMemories()) {
    await state.saveCampaignFact(fact);
  }
}

const hidden = ['uncle', 'lighthouse', 'ledger', 'sell the key', 'bribe'];

void main() {
  late MemoryDatabase database;
  late EngineStateStore state;
  late NpcStateService service;

  setUp(() async {
    database = MemoryDatabase();
    state = EngineStateStore(database);
    service = NpcStateService(database);
    await saveCampaignRows(database, campaignId);
  });

  Matcher failsWith(String code) => throwsA(
    isA<NpcStateException>().having((error) => error.code, 'code', code),
  );

  group('service', () {
    test('an NPC nothing has happened to has an empty state', () async {
      final view = await service.load(campaignId);

      expect(view.name, 'Edrin');
      expect(view.isEmpty, isTrue);
    });

    test('gives what the player may know, and nothing else', () async {
      await saveFullState(state);

      final view = await service.load(campaignId);

      expect(view.isEmpty, isFalse);
      expect(view.goals, ['Keep the gate shut']);
      expect(view.knowledge, ['The tide turns at dusk']);
      expect(view.emotions, [
        (name: 'fear', value: -0.25),
        (name: 'trust', value: 0.5),
      ]);
      expect(scores(view.relationships), [
        (name: 'Ari', value: 0.4),
        (name: 'Rival of the pilot', value: -0.6),
        (name: NpcStateView.unnamedRelationship, value: 0.2),
      ]);
      expect(texts(view.memories), ['Ari asked about the gate.']);
      expect(texts(view.worldFacts), ['The harbour chain is down.']);
    });

    test('a state with only director parts is empty to the player', () async {
      await state.saveNpcState(
        campaignId,
        NpcState.validate({
          'character_id': npcId,
          'private_notes': ['Plans to sell the key'],
        }),
      );
      await state.saveCampaignFact(
        CampaignFact.memory(
          campaignId,
          npcId,
          Memory.validate({
            'content': 'Took a bribe.',
            'visibility': 'director',
          }),
        ),
      );

      expect((await service.load(campaignId)).isEmpty, isTrue);
    });

    test('reads the state as it is now each time', () async {
      expect((await service.load(campaignId)).goals, isEmpty);

      await state.saveNpcState(
        campaignId,
        NpcState.validate({
          'character_id': npcId,
          'goals': ['Wait'],
        }),
      );

      expect((await service.load(campaignId)).goals, ['Wait']);
    });

    test(
      'an NPC with no name, or no character, still has a name to show',
      () async {
        await database.put('characters', npcId, {'id': npcId, 'name': '  '});
        expect(
          (await service.load(campaignId)).name,
          NpcStateService.unnamedNpc,
        );

        database.tables['characters']!.remove(npcId);
        expect(
          (await service.load(campaignId)).name,
          NpcStateService.unnamedNpc,
        );
      },
    );

    test('does not show another campaign\'s NPC', () async {
      await saveCampaignRows(database, 'other');
      await state.saveNpcState(
        'other',
        NpcState.validate({
          'character_id': 'npc-other',
          'goals': ['Leave'],
        }),
      );

      expect((await service.load(campaignId)).isEmpty, isTrue);
    });

    test('a campaign that is not on the device is reported', () async {
      await expectLater(
        service.load('missing'),
        failsWith(NpcStateException.campaignNotFound),
      );
    });

    test(
      'a campaign with no NPC, or an unreadable state, is reported',
      () async {
        await database.put(EngineTables.npcStates, '$campaignId:$npcId', {
          'id': '$campaignId:$npcId',
          'campaign_id': campaignId,
          'character_id': npcId,
          'state': {'character_id': npcId, 'goals': 'not a list'},
        });
        await expectLater(
          service.load(campaignId),
          failsWith(NpcStateException.campaignInvalid),
        );

        await saveCampaignRows(
          database,
          campaignId,
          campaign: {'primary_npc_id': null},
        );
        await expectLater(
          service.load(campaignId),
          failsWith(NpcStateException.campaignInvalid),
        );
      },
    );

    test(
      'a campaign with no main NPC says so in a plain sentence (#432)',
      () async {
        for (final none in [null, '']) {
          await saveCampaignRows(
            database,
            campaignId,
            campaign: {'primary_npc_id': none},
          );
          await expectLater(
            service.load(campaignId),
            throwsA(
              isA<NpcStateException>().having(
                (error) => error.message,
                'message',
                'This campaign has no main NPC.',
              ),
            ),
          );
        }
        // A malformed ID is still unreadable data.
        await saveCampaignRows(
          database,
          campaignId,
          campaign: {'primary_npc_id': 7},
        );
        await expectLater(
          service.load(campaignId),
          throwsA(
            isA<NpcStateException>().having(
              (error) => error.message,
              'message',
              "This campaign's saved data could not be read.",
            ),
          ),
        );
      },
    );
  });

  test('scores are shown signed, to two places', () {
    expect(NpcStatePage.score(0.5), '+0.50');
    expect(NpcStatePage.score(-0.25), '-0.25');
    expect(NpcStatePage.score(1), '+1.00');
    expect(NpcStatePage.score(0), '0.00');
    expect(NpcStatePage.score(-0.001), '0.00');
  });

  group('screen', () {
    Future<void> open(WidgetTester tester, {NpcStateService? from}) async {
      await tester.binding.setSurfaceSize(const Size(900, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: NpcStatePage(campaignId: campaignId, npcState: from ?? service),
        ),
      );
      await tester.pumpAndSettle();
    }

    Finder within(String key, String text) => find.descendant(
      of: find.byKey(Key(key)),
      matching: find.textContaining(text),
    );

    testWidgets('shows each part of the state the player may know', (
      tester,
    ) async {
      await saveFullState(state);

      await open(tester);

      expect(
        tester.widget<Text>(find.byKey(const Key('npc-name'))).data,
        'Edrin',
      );
      expect(find.byKey(const Key('npc-empty')), findsNothing);
      expect(within('npc-goals', 'Keep the gate shut'), findsOneWidget);
      expect(within('npc-knowledge', 'The tide turns at dusk'), findsOneWidget);
      expect(within('npc-emotions', 'trust: +0.50'), findsOneWidget);
      expect(within('npc-emotions', 'fear: -0.25'), findsOneWidget);
      expect(within('npc-relationships', 'Ari: +0.40'), findsOneWidget);
      expect(
        within('npc-relationships', 'Rival of the pilot: -0.60'),
        findsOneWidget,
      );
      expect(
        within('npc-memories', 'Ari asked about the gate.'),
        findsOneWidget,
      );
      expect(within('npc-facts', 'The harbour chain is down.'), findsOneWidget);
    });

    testWidgets('never shows private notes or director-only entries', (
      tester,
    ) async {
      await saveFullState(state);

      await open(tester);

      for (final text in hidden) {
        expect(find.textContaining(text), findsNothing, reason: text);
      }
    });

    testWidgets('leaves out the parts that have nothing', (tester) async {
      await state.saveNpcState(
        campaignId,
        NpcState.validate({
          'character_id': npcId,
          'goals': ['Wait'],
        }),
      );

      await open(tester);

      expect(find.byKey(const Key('npc-goals')), findsOneWidget);
      for (final key in [
        'npc-knowledge',
        'npc-emotions',
        'npc-relationships',
        'npc-memories',
        'npc-facts',
        'npc-empty',
      ]) {
        expect(find.byKey(Key(key)), findsNothing, reason: key);
      }
    });

    testWidgets('says so when nothing is recorded yet', (tester) async {
      await open(tester);

      expect(find.byKey(const Key('npc-empty')), findsOneWidget);
      expect(find.byKey(const Key('npc-goals')), findsNothing);
      expect(find.byKey(const Key('npc-error')), findsNothing);
    });

    testWidgets('reports a state it cannot read, and tries again', (
      tester,
    ) async {
      final row = {
        'id': '$campaignId:$npcId',
        'campaign_id': campaignId,
        'character_id': npcId,
        'state': {'character_id': npcId, 'goals': 'not a list'},
      };
      await database.put(EngineTables.npcStates, '$campaignId:$npcId', row);

      await open(tester);

      expect(find.byKey(const Key('npc-error')), findsOneWidget);
      expect(
        find.text("This campaign's saved data could not be read."),
        findsOneWidget,
      );
      expect(find.byKey(const Key('npc-name')), findsNothing);

      await state.saveNpcState(
        campaignId,
        NpcState.validate({
          'character_id': npcId,
          'goals': ['Wait'],
        }),
      );
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('npc-error')), findsNothing);
      expect(within('npc-goals', 'Wait'), findsOneWidget);
    });

    testWidgets('reload shows what changed since it opened', (tester) async {
      await open(tester);
      expect(find.byKey(const Key('npc-empty')), findsOneWidget);

      await state.saveNpcState(
        campaignId,
        NpcState.validate({
          'character_id': npcId,
          'goals': ['Wait'],
        }),
      );
      await tester.tap(find.byTooltip('Reload NPC state'));
      await tester.pumpAndSettle();

      expect(within('npc-goals', 'Wait'), findsOneWidget);
    });
  });

  group('pins (#487)', () {
    String uuid(int i) =>
        '00000000-0000-4000-8000-${i.toString().padLeft(12, '0')}';

    CampaignFact worldFact(
      int i, {
      String visibility = 'player',
      String? pinnedAt,
    }) => switch (CampaignFact.worldFact(
      campaignId,
      WorldFact.validate({
        'id': uuid(i),
        'statement': 'Fact $i.',
        'visibility': visibility,
        'created_at': '2026-01-01T00:00:${i.toString().padLeft(2, '0')}Z',
      }),
    )) {
      final fact when pinnedAt != null => fact.pinnedByPlayer(pinnedAt),
      final fact => fact,
    };

    final memory = CampaignFact.memory(
      campaignId,
      npcId,
      Memory.validate({
        'id': uuid(50),
        'content': 'Ari swore an oath.',
        'visibility': 'player',
        'created_at': '2026-01-01T00:00:00Z',
      }),
    );

    Future<void> open(WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(900, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: NpcStatePage(campaignId: campaignId, npcState: service),
        ),
      );
      await tester.pumpAndSettle();
    }

    Finder pinOf(String id) => find.byKey(Key('pin-$id'));

    testWidgets('Pin pins a memory and Unpin unpins it', (tester) async {
      await state.saveCampaignFact(memory);
      await open(tester);
      expect(find.byKey(const Key('npc-pins')), findsNothing);
      expect(
        find.descendant(
          of: pinOf(memory.id),
          matching: find.byIcon(Icons.push_pin_outlined),
        ),
        findsOneWidget,
      );

      await tester.tap(pinOf(memory.id));
      await tester.pumpAndSettle();

      expect((await state.campaignFacts(campaignId)).single.pinned, isTrue);
      expect(
        find.descendant(
          of: pinOf(memory.id),
          matching: find.byIcon(Icons.push_pin),
        ),
        findsOneWidget,
      );
      expect(find.byTooltip('Unpin'), findsOneWidget);
      expect(find.text('• Ari swore an oath. · pinned'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('npc-pins'))).data,
        'Pinned facts are sent to the story in every turn, the latest '
        '$maxPinnedFacts at most. 1 of 1 pinned are sent.',
      );

      await tester.tap(pinOf(memory.id));
      await tester.pumpAndSettle();

      final unpinned = (await state.campaignFacts(campaignId)).single;
      expect(unpinned.pinned, isFalse);
      expect(unpinned.playerUnpinned, isTrue);
      expect(find.byTooltip('Pin'), findsOneWidget);
      expect(find.byKey(const Key('npc-pins')), findsNothing);
    });

    testWidgets('a hidden fact has a button only with director mode on', (
      tester,
    ) async {
      final hiddenFact = worldFact(1, visibility: 'director');
      await state.saveCampaignFact(hiddenFact);
      await state.saveCampaignFact(worldFact(2));

      await open(tester);
      expect(pinOf(hiddenFact.id), findsNothing);
      expect(pinOf(uuid(2)), findsOneWidget);

      await service.directorMode.set(campaignId, on: true);
      await tester.tap(find.byTooltip('Reload NPC state'));
      await tester.pumpAndSettle();
      expect(pinOf(hiddenFact.id), findsOneWidget);

      await tester.tap(pinOf(hiddenFact.id));
      await tester.pumpAndSettle();
      expect(
        (await state.campaignFacts(campaignId))
            .singleWhere((fact) => fact.id == hiddenFact.id)
            .pinned,
        isTrue,
      );
      expect(find.textContaining('Fact 1. · pinned'), findsOneWidget);
    });

    testWidgets('pinned facts over the limit are marked not sent', (
      tester,
    ) async {
      for (var i = 1; i <= maxPinnedFacts + 2; i++) {
        await state.saveCampaignFact(
          worldFact(
            i,
            pinnedAt: '2026-02-01T00:00:${i.toString().padLeft(2, '0')}Z',
          ),
        );
      }

      await open(tester);

      expect(
        find.textContaining('not sent (over the limit of $maxPinnedFacts)'),
        findsNWidgets(2),
      );
      expect(
        find.text(
          '• Fact 1. · pinned, not sent '
          '(over the limit of $maxPinnedFacts)',
        ),
        findsOneWidget,
      );
      expect(find.text('• Fact 3. · pinned'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('npc-pins'))).data,
        endsWith(
          '$maxPinnedFacts of ${maxPinnedFacts + 2} pinned are '
          'sent.',
        ),
      );
    });

    testWidgets('an NPC memory is a campaign fact, with a pin button (#600)', (
      tester,
    ) async {
      await saveFullState(state);
      final remembered = (await state.campaignFacts(campaignId))
          .singleWhere((fact) => fact.visibility == 'player');

      await open(tester);

      expect(find.textContaining('Ari asked about the gate.'), findsOneWidget);
      expect(find.byKey(Key('pin-${remembered.id}')), findsOneWidget);
      // The state's own entries are not facts and have none.
      expect(find.byTooltip('Pin'), findsOneWidget);
    });

    testWidgets('a memory an old state still holds is not listed (#600)', (
      tester,
    ) async {
      await state.saveNpcState(
        campaignId,
        NpcState.validate({
          'character_id': npcId,
          'memories': [
            {'content': 'A memory the upgrade missed.', 'visibility': 'player'},
          ],
        }),
      );

      await open(tester);

      expect(find.textContaining('upgrade missed'), findsNothing);
    });

    test('the service refuses a hidden fact with director mode off', () async {
      final hiddenFact = worldFact(1, visibility: 'director');
      await state.saveCampaignFact(hiddenFact);

      await expectLater(
        service.setPinned(campaignId, hiddenFact.id, pinned: true),
        throwsA(same(NpcStateService.hiddenFact)),
      );
      await expectLater(
        service.setPinned(campaignId, uuid(9), pinned: true),
        throwsA(same(NpcStateService.unknownFact)),
      );
      expect((await state.campaignFacts(campaignId)).single.pinned, isFalse);

      await service.directorMode.set(campaignId, on: true);
      await service.setPinned(campaignId, hiddenFact.id, pinned: true);
      expect((await state.campaignFacts(campaignId)).single.pinned, isTrue);
    });
  });

  group('book', () {
    const page0 = Key('open-book-page-0');
    const page1 = Key('open-book-page-1');

    void useSize(WidgetTester tester, Size size) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }

    Finder on(Key page, Finder finder) =>
        find.descendant(of: find.byKey(page), matching: finder);

    testWidgets(
      'a wide window shows the player page left, the director right',
      (tester) async {
        useSize(tester, const Size(1280, 800));
        await saveFullState(state);
        await service.directorMode.set(campaignId, on: true);
        await tester.pumpWidget(
          MaterialApp(
            home: NpcStatePage(campaignId: campaignId, npcState: service),
          ),
        );
        await tester.pumpAndSettle();

        expect(on(page0, find.byKey(const Key('npc-goals'))), findsOneWidget);
        expect(
          on(page1, find.byKey(const Key('director-mode'))),
          findsOneWidget,
        );
        expect(
          on(page1, find.byKey(const Key('npc-private-notes'))),
          findsOneWidget,
        );
        expect(find.byType(AppBar), findsNothing);
        expect(find.text('NPC state'), findsOneWidget);
      },
    );

    testWidgets('a phone at large text shows one page', (tester) async {
      useSize(tester, const Size(412, 915));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await saveFullState(state);
      await service.directorMode.set(campaignId, on: true);
      await tester.pumpWidget(
        MaterialApp(
          theme: storybookTheme(),
          home: NpcStatePage(campaignId: campaignId, npcState: service),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byKey(page1), findsNothing);
      final relationships = find.descendant(
        of: find.byKey(const Key('npc-relationships')),
        matching: find.byType(LinearProgressIndicator),
      );
      await tester.scrollUntilVisible(
        find.byKey(const Key('npc-relationships')),
        200,
        maxScrolls: 200,
        scrollable: on(page0, find.byType(Scrollable)).first,
      );
      await tester.pumpAndSettle();
      expect(relationships, findsWidgets);
      for (final bar in tester.renderObjectList<RenderBox>(relationships)) {
        expect(bar.size.width, greaterThan(0));
      }
      await tester.scrollUntilVisible(
        find.byKey(const Key('npc-director-facts')),
        200,
        maxScrolls: 200,
        scrollable: on(page0, find.byType(Scrollable)).first,
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('npc-director-facts')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows a spinner in the book while loading', (tester) async {
      final gate = Completer<void>();
      await tester.pumpWidget(
        MaterialApp(
          home: NpcStatePage(
            campaignId: campaignId,
            npcState: _GatedNpcState(database, gate),
          ),
        ),
      );
      await tester.pump();

      final book = find.byType(OpenBook);
      expect(
        find.descendant(of: book, matching: find.text('NPC state')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: book,
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );

      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byKey(const Key('npc-empty')), findsOneWidget);
    });
  });

  group('from the play screen', () {
    /// A direct provider whose model sends [reply].
    DirectTurnProvider direct(String reply) => DirectTurnProvider(
      store: LocalTurnStore(database, recapLabel: 'Recap'),
      sx5: Sx5Loader(sourceUrl: ''),
      openRouter: OpenRouterClient(
        keyStore: FakeKeyStore(key: 'sk-test'),
        httpClient: MockClient.streaming(
          (request, body) async =>
              sseResponse([openRouterDelta(reply), openRouterDone]),
        ),
      ),
    );

    Future<void> openPlay(
      WidgetTester tester, {
      NpcStateService? npcState,
    }) async {
      await tester.binding.setSurfaceSize(const Size(900, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: ConversationPage(
            campaignId: campaignId,
            cache: SecureStorageCacheStore(MemoryStorage()),
            streamClient: TurnStreamClient.withProvider(
              direct('Unused.'),
              mode: ProviderMode.direct,
            ),
            npcState: npcState,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('opens the NPC state as the last turn left it', (tester) async {
      await openPlay(tester, npcState: service);
      await tester.tap(find.byTooltip('Characters'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('npc-empty')), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // A direct turn whose reply changes the NPC's state.
      final reply = jsonEncode({
        'narration': 'Edrin nods.',
        'proposals': [
          {
            'type': 'npc_state',
            'updates': {
              'goals': ['Keep the gate shut'],
              'private_notes': ['Plans to sell the key'],
              'memory': {
                'content': 'Ari asked about the gate.',
                'visibility': 'player',
              },
            },
            'reason': 'Ari was polite.',
          },
        ],
      });
      await tester.runAsync(
        () => direct(reply)
            .stream(
              TurnTrace('r'),
              campaignId: campaignId,
              playerInput: 'ask about the gate',
            )
            .drain<void>(),
      );

      await tester.tap(find.byTooltip('Characters'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Keep the gate shut'), findsOneWidget);
      expect(find.textContaining('Ari asked about the gate.'), findsOneWidget);
      expect(find.textContaining('sell the key'), findsNothing);
    });

    testWidgets(
      'setting the relationship there shows on the status line at once '
      '(#648)',
      (tester) async {
        await saveCampaignRows(
          database,
          campaignId,
          campaign: {'campaign_type': CampaignType.relationship},
        );
        await openPlay(tester, npcState: service);
        expect(
          find.textContaining('Edrin is unsure about you'),
          findsOneWidget,
        );

        await tester.tap(find.byTooltip('Characters'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('relationship-start-wary')));
        await tester.pumpAndSettle();
        await tester.pageBack();
        await tester.pumpAndSettle();

        expect(find.byType(NpcStatePage), findsNothing);
        expect(find.textContaining('Edrin is wary of you'), findsOneWidget);
        expect(find.textContaining('unsure about you'), findsNothing);
      },
    );

    testWidgets('without an NPC state service there is no way in', (
      tester,
    ) async {
      await openPlay(tester);

      expect(find.byTooltip('Characters'), findsNothing);
      expect(await reloadOffered(tester), isTrue);
    });
  });
}

/// An NPC state service whose loads wait for [gate].
class _GatedNpcState extends NpcStateService {
  _GatedNpcState(super.database, this.gate);

  final Completer<void> gate;

  @override
  Future<NpcStateView> load(String campaignId) async {
    await gate.future;
    return super.load(campaignId);
  }
}
