// Simple mode keeps its memory (#437, ADR-013 point 5). A campaign made
// the simple way (an adventure played in the narrative style, with no NPC,
// one or three) saves its recap, journal, places, campaign facts and NPC
// state with every turn, and the next prompt uses them, while no screen is
// open. They survive closing and reopening the database. With Advanced
// features turned on the Journal, Places, Map and NPC state screens show
// them, and turning it off and on again changes nothing that was saved.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart'
    show CampaignFact, CampaignType, Memory, PlayStyle, WorldFact;
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/screens/journal_page.dart';
import 'package:azerpg_client/screens/map_page.dart';
import 'package:azerpg_client/screens/npc_state_page.dart';
import 'package:azerpg_client/screens/places_page.dart';
import 'package:azerpg_client/screens/widgets/map_view.dart';
import 'package:azerpg_client/services/campaigns/campaign_cast_service.dart';
import 'package:azerpg_client/services/campaigns/campaign_model_settings_service.dart';
import 'package:azerpg_client/services/campaigns/campaign_title.dart';
import 'package:azerpg_client/services/campaigns/content_limits_service.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/campaigns/play_style_service.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/journal/journal_service.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/npc_state/npc_state_service.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/outlines/outline_service.dart';
import 'package:azerpg_client/services/places/places_service.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/settings/advanced_features_store.dart';
import 'package:azerpg_client/services/settings/story_text_size_store.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/current_place.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support/campaign_rows.dart';
import 'support/app_storage.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';
import 'support/message_text.dart';

const _userId = 'user-c';
const _anchor = 'The Rusty Anchor';
const _firstNight = 'The first night at sea.';
const _dusk = 'The harbour closes at dusk.';
const _ariMemory = 'Ari lost her map.';
const _brannMemory = 'Brann saw Ari at the gate.';
const _goal = 'Keep the gate shut';
const _noMainNpc = 'This campaign has no main NPC.';

const _anchorPlace = {
  'type': 'location',
  'updates': {
    'name': _anchor,
    'kind': 'building',
    'building_type': 'tavern',
    'description': 'A smoky tavern.',
    'visibility': 'player',
  },
  'reason': 'Ari walked in.',
};

const _moveToAnchor = {
  'type': 'move',
  'updates': {'name': _anchor},
  'reason': 'Ari goes inside.',
};

const _duskFact = {
  'type': 'world_fact',
  'updates': {'statement': _dusk, 'status': 'known', 'visibility': 'player'},
  'reason': 'A sign says so.',
};

const _ariMemoryFact = {
  'type': 'memory',
  'updates': {
    'character': 'Ari',
    'content': _ariMemory,
    'visibility': 'player',
  },
  'reason': 'Her pocket is empty.',
};

const _brannMemoryFact = {
  'type': 'memory',
  'updates': {
    'character': 'Brann',
    'content': _brannMemory,
    'visibility': 'player',
  },
  'reason': 'Brann was there.',
};

const _gateGoal = {
  'type': 'npc_state',
  'updates': {
    'goals': [_goal],
  },
  'reason': 'Ari was polite.',
};

/// A campaign's NPCs: its main NPC, if any, and the others in its cast.
typedef _Shape = ({String name, String? mainNpc, List<String> others});

const _Shape _noNpc = (name: 'no NPC', mainNpc: null, others: []);
const _Shape _oneNpc = (name: 'one NPC', mainNpc: 'npc-1', others: []);
const _Shape _threeNpcs = (
  name: 'three NPCs',
  mainNpc: 'npc-1',
  others: ['npc-2', 'npc-3'],
);

const _npcNames = {'npc-1': 'Edrin', 'npc-2': 'Brann', 'npc-3': 'Cora'};

String _reply(String narration, [List<Object?> proposals = const []]) =>
    jsonEncode({'narration': narration, 'proposals': proposals});

/// The model's replies to [shape]'s campaign: the opening, then the
/// player's turns 1 to 10. Each is a JSON object: a plain reply would get a
/// follow-up request for its updates (#694).
List<String> _scriptedTurns(_Shape shape) => [
  _reply('Rain lashes the quay.'),
  _reply(_firstNight, [_anchorPlace, _moveToAnchor]),
  _reply('Beat 2.', [_duskFact, _ariMemoryFact]),
  _reply('Beat 3.', [_gateGoal, if (shape.others.isNotEmpty) _brannMemoryFact]),
  for (var turn = 4; turn <= 10; turn++) _reply('Beat $turn.'),
];

/// The player's action on turn [turn].
String _action(int turn) => turn == 1 ? 'look around' : 'act $turn';

/// The text of a campaign fact.
String _factText(CampaignFact fact) => switch (fact.record) {
  Memory(:final content) => content,
  WorldFact(:final statement) => statement,
  _ => '',
};

/// One simple-mode campaign of [shape], played in direct mode against a
/// model that sends the scripted replies in order, as the app plays it.
class _Game {
  _Game(this.shape) : replies = _scriptedTurns(shape);

  final _Shape shape;
  final List<String> replies;

  /// Each request body the model was sent, in order.
  final requests = <Map<String, dynamic>>[];
  var _next = 0;
  late String campaignId;

  List<String> get _npcIds => [?shape.mainNpc, ...shape.others];

  /// Saves the cards and creates the campaign as the simple creation page
  /// does (#432): the cards' title, no premise, narrative adventure.
  Future<void> create(LocalDatabaseApi database) async {
    await database.put('characters', _userId, {
      'id': _userId,
      'name': 'Ari',
      'role': 'user',
      'description': 'A courier.',
    });
    for (final (id, description) in [
      ('npc-1', 'The harbour master.'),
      ('npc-2', 'A smith.'),
      ('npc-3', 'A pilot.'),
    ]) {
      await database.put('characters', id, {
        'id': id,
        'name': _npcNames[id],
        'role': 'npc',
        'description': description,
      });
    }
    final campaign = await LocalCampaignStore.fromDatabase(database)
        .createCampaign(
          title: defaultCampaignTitle('Ari', [
            for (final id in _npcIds) _npcNames[id]!,
          ]),
          premise: '',
          userCharacterId: _userId,
          primaryNpcId: shape.mainNpc,
          additionalNpcIds: shape.others,
          playStyle: PlayStyle.narrative,
          campaignType: CampaignType.adventure,
        );
    campaignId = campaign.id;
    await turnDrawsOff(database, campaignId);
  }

  LocalTurnStore store(LocalDatabaseApi database) =>
      LocalTurnStore(database, recapLabel: 'Recap');

  /// A direct provider on [database], as the app builds it.
  DirectTurnProvider provider(LocalDatabaseApi database) => DirectTurnProvider(
    store: store(database),
    sx5: Sx5Loader(sourceUrl: ''),
    narrativeChecks: true,
    openRouter: OpenRouterClient(
      keyStore: FakeKeyStore(key: 'sk-test'),
      httpClient: MockClient.streaming((request, body) async {
        requests.add(
          jsonDecode(await utf8.decoder.bind(body).join())
              as Map<String, dynamic>,
        );
        return sseResponse([openRouterDelta(replies[_next++]), openRouterDone]);
      }),
    ),
  );

  Future<void> _drain(
    DirectTurnProvider provider,
    String input,
    String turn, {
    bool opening = false,
  }) => provider
      .stream(
        TurnTrace('r'),
        campaignId: campaignId,
        playerInput: input,
        turnId: '$campaignId-$turn',
        opening: opening,
      )
      .drain<void>();

  /// Plays the campaign's opening.
  Future<void> open(DirectTurnProvider provider) =>
      _drain(provider, '', 'o1', opening: true);

  /// Plays the player's turn [turn].
  Future<void> play(DirectTurnProvider provider, int turn) =>
      _drain(provider, _action(turn), 't$turn');

  /// Plays the opening and the player's turns 1 to [last] on [database].
  Future<void> playThrough(LocalDatabaseApi database, int last) async {
    final playing = provider(database);
    await open(playing);
    for (var turn = 1; turn <= last; turn++) {
      await play(playing, turn);
    }
  }

  /// Every message of request [index], joined.
  String prompt(int index) => [
    for (final message in requests[index]['messages'] as List)
      messageText(message),
  ].join('\n\n');

  /// The part of request [index] that summarises the older turns.
  String storySoFar(int index) {
    final text = prompt(index);
    final start = text.indexOf('[Story so far]');
    expect(start, isNot(-1), reason: 'no [Story so far] in the prompt');
    final end = text.indexOf('[Recent turns]', start);
    return text.substring(start, end == -1 ? text.length : end);
  }

  Future<StoredRecap?> recap(LocalDatabaseApi database) =>
      LocalRecapRepository(database).read(campaignId);

  Future<List<String>> facts(LocalDatabaseApi database) async => [
    for (final fact in await EngineStateStore(
      database,
    ).campaignFacts(campaignId))
      _factText(fact),
  ];
}

/// The time limit of the reopening tests (#617). They are slow by design,
/// not stuck: each plays 11 turns through the real database file, writing it
/// at every turn, then closes it and opens it again. Alone each takes about
/// a second; on a machine running several quality gates at once the file
/// writes slowed them past 30 s, the default limit.
const _slowTest = Timeout(Duration(minutes: 2));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('a simple-mode campaign plays and remembers', () {
    for (final shape in [_noNpc, _oneNpc, _threeNpcs]) {
      test('with ${shape.name}', () async {
        final database = MemoryDatabase();
        final game = _Game(shape);
        await game.create(database);
        final provider = game.provider(database);
        final state = EngineStateStore(database);

        // Each turn stores its journal entry and a recap that covers it.
        Future<void> expectSavedThrough(int sequence) async {
          expect((await game.recap(database))?.throughSequence, sequence);
          expect(
            await database.listCampaignItems(
              EngineTables.journalEntries,
              game.campaignId,
            ),
            hasLength(sequence),
          );
        }

        await game.open(provider);
        await expectSavedThrough(1);
        for (var turn = 1; turn <= 10; turn++) {
          await game.play(provider, turn);
          await expectSavedThrough(turn + 1);
        }

        // One request a turn: narrative play asks for no check.
        expect(game.requests, hasLength(11));

        // The stored recap is current, so reading it changes nothing.
        final recaps = jsonEncode(database.tables['recaps']);
        final recap = await game.store(database).loadRecap(game.campaignId);
        expect(recap, (await game.recap(database))!.summary);
        expect(recap, contains('"look around"'));
        expect(jsonEncode(database.tables['recaps']), recaps);

        final turns = await game.store(database).listTurns(game.campaignId);
        expect(turns, hasLength(11));
        final journal = await database.listCampaignItems(
          EngineTables.journalEntries,
          game.campaignId,
        );
        expect(
          {for (final entry in journal) entry['turn_id']},
          {for (final turn in turns) turn['id']},
        );

        // The place, and the turns from t1 on are there.
        final anchor = (await state.locations(game.campaignId)).single;
        expect(anchor.name, _anchor);
        expect(anchor.playerVisible, isTrue);
        expect(turns.first.containsKey(placeKey), isFalse);
        for (final turn in turns.skip(1)) {
          expect(turn[placeKey], anchor.id, reason: '${turn['id']}');
        }

        // The facts, with the cast NPC's memory for three NPCs.
        final facts = await state.campaignFacts(game.campaignId);
        expect(
          {for (final fact in facts) _factText(fact)},
          {_dusk, _ariMemory, if (shape.others.isNotEmpty) _brannMemory},
        );
        if (shape.others.isNotEmpty) {
          expect(
            facts
                .singleWhere((fact) => _factText(fact) == _brannMemory)
                .ownerId,
            'npc-2',
          );
        }

        // NPC state goes to the main NPC, and is skipped with none.
        final npcStates = await database.listCampaignItems(
          EngineTables.npcStates,
          game.campaignId,
        );
        if (shape.mainNpc == null) {
          expect(npcStates, isEmpty);
        } else {
          expect(npcStates.single['character_id'], 'npc-1');
          expect((await state.npcState(game.campaignId, 'npc-1'))!.goals, [
            _goal,
          ]);
        }
        final t3 = turns[3];
        final proposed = [
          for (final proposal in t3['proposed_updates'] as List)
            proposal as Map,
        ];
        expect(t3['applied_update_ids'], [
          for (final proposal in proposed)
            if (proposal['type'] == 'memory' ||
                (proposal['type'] == 'npc_state' && shape.mainNpc != null))
              proposal['id'],
        ]);

        // Narrative play records no check and no continuity warning.
        for (final turn in turns) {
          expect(
            turn.containsKey('outcomes'),
            isFalse,
            reason: '${turn['id']}',
          );
          expect(
            turn.containsKey('rules_results'),
            isFalse,
            reason: '${turn['id']}',
          );
        }

        // The last turn's prompt uses what the earlier turns saved.
        final last = game.prompt(10);
        expect(game.storySoFar(10), contains(_firstNight));
        expect(last, contains(_dusk));
        expect(last, contains(_ariMemory));
        expect(last, contains('Current place: $_anchor'));
        if (shape.mainNpc == null) {
          expect(last, isNot(contains('Primary NPC:')));
        } else {
          expect(last, contains('Primary NPC: Edrin'));
        }
        if (shape.others.isNotEmpty) {
          expect(last, contains('- Brann:'));
          expect(last, contains('- Cora:'));
          expect(last, contains(_brannMemory));
        }
      });
    }
  });

  group('after closing and reopening the database', () {
    useIsolatedAppStorage(perTest: true, prefix: 'azerpg-simple-memory');

    for (final shape in [_noNpc, _threeNpcs]) {
      test('with ${shape.name}, everything is kept and still used', () async {
        var database = await LocalDatabase.open();
        final game = _Game(shape);
        await game.create(database);
        await game.playThrough(database, 9);

        // Read with services that only read.
        Future<String> recap() =>
            game.store(database).loadRecap(game.campaignId);
        Future<int> journal() async =>
            (await JournalService(database).load(game.campaignId)).length;
        Future<List<String>> places() async => [
          for (final item in (await PlacesService(
            database,
          ).load(game.campaignId)).places)
            item.place.name,
        ];
        Future<List<String>> goals() async =>
            (await NpcStateService(database).load(game.campaignId)).goals;

        final recapBefore = await recap();
        final journalBefore = await journal();
        final placesBefore = await places();
        final factsBefore = await game.facts(database);
        final goalsBefore = shape.mainNpc == null ? null : await goals();
        expect(journalBefore, 10);
        expect(placesBefore, [_anchor]);
        expect(factsBefore, hasLength(shape.others.isEmpty ? 2 : 3));
        if (goalsBefore != null) expect(goalsBefore, [_goal]);

        await database.close();
        database = await LocalDatabase.open();

        expect((await game.recap(database))?.throughSequence, 10);
        expect(await recap(), recapBefore);
        expect(await journal(), journalBefore);
        expect(await places(), placesBefore);
        expect(await game.facts(database), factsBefore);
        if (goalsBefore != null) expect(await goals(), goalsBefore);

        // The next turn, from a new provider, still uses it.
        await game.play(game.provider(database), 10);
        expect(game.requests, hasLength(11));
        expect(game.storySoFar(10), contains(_firstNight));
        expect(game.prompt(10), contains(_dusk));
        expect(game.prompt(10), contains('Current place: $_anchor'));
        expect((await game.recap(database))?.throughSequence, 11);
      }, timeout: _slowTest);
    }
  });

  group('turning Advanced features on and off', () {
    testWidgets('shows what simple play saved, and loses none of it', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final database = MemoryDatabase();
      final one = _Game(_oneNpc);
      final none = _Game(_noNpc);
      await tester.runAsync(() async {
        for (final game in [one, none]) {
          await game.create(database);
          await game.playThrough(database, 9);
        }
      });
      // MemoryDatabase keeps settings apart from its tables.
      String tables() => jsonEncode(database.tables);
      final before = tables();

      final journal = JournalService(database);
      final places = PlacesService(database);
      final npcState = NpcStateService(database);

      Future<void> show(Widget home) async {
        await tester.pumpWidget(
          MaterialApp(key: UniqueKey(), theme: storybookTheme(), home: home),
        );
        await tester.pumpAndSettle();
      }

      Future<void> showJournal(_Game game) =>
          show(JournalPage(campaignId: game.campaignId, journal: journal));

      Future<void> showPlay(bool advanced) => show(
        ConversationPage(
          campaignId: one.campaignId,
          cache: SecureStorageCacheStore(MemoryStorage()),
          streamClient: FakeTurnProvider(
            recap: 'Recap: So far.',
            turns: [
              TurnRecord(
                id: '${one.campaignId}-t1',
                playerInput: _action(1),
                narration: _firstNight,
              ),
            ],
          ).client,
          outlines: OutlineService(
            database: database,
            mode: ProviderMode.offline,
          ),
          npcState: npcState,
          journal: journal,
          places: places,
          cast: CampaignCastService(
            database,
            characters: LocalCampaignStore(
              campaigns: LocalCampaignRepository(database),
              characters: LocalCharacterRepository(database),
            ),
          ),
          playStyle: PlayStyleService(database),
          contentLimits: ContentLimitsService(database),
          modelSettings: CampaignModelSettingsService(database),
          textSize: StoryTextSizeStore(database),
          advancedFeatures: advanced,
        ),
      );

      const hidden = ['Map and places'];

      final store = AdvancedFeaturesStore(database);
      addTearDown(store.dispose);
      await store.load();
      expect(store.isOn, isFalse);
      await store.set(on: true);
      expect(store.isOn, isTrue);

      await showJournal(one);
      expect(find.text('Turn: ${_action(1)}'), findsOneWidget);
      expect(find.textContaining(_firstNight), findsOneWidget);

      await show(PlacesPage(campaignId: one.campaignId, places: places));
      expect(find.text(_anchor), findsOneWidget);

      await show(MapPage(campaignId: one.campaignId, places: places));
      final marker = find.byType(MapMarker);
      expect(marker, findsOneWidget);
      expect(
        find.descendant(of: marker, matching: find.text(_anchor)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: marker, matching: find.text('You are here')),
        findsOneWidget,
      );

      Finder within(String key, String text) => find.descendant(
        of: find.byKey(Key(key)),
        matching: find.textContaining(text),
      );
      await show(NpcStatePage(campaignId: one.campaignId, npcState: npcState));
      expect(within('npc-goals', _goal), findsOneWidget);
      expect(within('npc-facts', _dusk), findsOneWidget);

      await show(NpcStatePage(campaignId: none.campaignId, npcState: npcState));
      expect(find.text(_noMainNpc), findsOneWidget);
      await showJournal(none);
      expect(find.text('Turn: ${_action(1)}'), findsOneWidget);

      // The Advanced play screen has the actions, and Journal opens as a
      // tab of the Story page that Recap opens (#955).
      await showPlay(store.isOn);
      for (final label in hidden) {
        expect(find.byTooltip(label), findsOneWidget, reason: label);
      }
      expect(find.byTooltip('Journal'), findsNothing);
      await tester.tap(find.byTooltip('Recap'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('story-tab-journal')));
      await tester.pumpAndSettle();
      expect(find.byType(JournalPage), findsOneWidget);
      expect(find.text('Turn: ${_action(1)}'), findsOneWidget);
      // Opening the screens saved nothing.
      expect(tables(), before);

      await store.set(on: false);
      expect(tables(), before);
      await showPlay(store.isOn);
      for (final label in hidden) {
        expect(find.byTooltip(label), findsNothing, reason: label);
      }
      expect(find.byTooltip('Recap'), findsOneWidget);
      // Simple mode's Story page is the recap alone.
      await tester.tap(find.byTooltip('Recap'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('story-tab-journal')), findsNothing);
      await tester.tap(find.byKey(const Key('close-recap')));
      await tester.pumpAndSettle();

      await store.set(on: true);
      expect(tables(), before);
      await showJournal(one);
      expect(find.text('Turn: ${_action(1)}'), findsOneWidget);
      expect(find.textContaining(_firstNight), findsOneWidget);

      // Off again, play goes on with everything it saved.
      await store.set(on: false);
      await tester.runAsync(() => one.play(one.provider(database), 10));
      expect(one.requests, hasLength(11));
      expect(one.storySoFar(10), contains(_firstNight));
      expect(one.prompt(10), contains(_dusk));
      expect(one.prompt(10), contains('Current place: $_anchor'));
    });
  });
}
