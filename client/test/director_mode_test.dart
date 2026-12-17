// Director mode (#244): a per-campaign setting of this device, off by
// default, that makes the outline and NPC state screens also show the
// campaign's director-only layer.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/npc_state_page.dart';
import 'package:azerpg_client/screens/outline_review_page.dart';
import 'package:azerpg_client/screens/widgets/director_mode.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/npc_state/npc_state_service.dart';
import 'package:azerpg_client/services/outlines/outline_service.dart';
import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/settings/director_mode_store.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/campaign_rows.dart';
import 'support/memory_database.dart';
import 'support/npc_entries.dart';

const campaignId = 'c';
const npcId = 'npc-c';

const parameters = <String, dynamic>{
  'mode': 'guided',
  'brief': 'Reach the harbour.',
  'act_count': 1,
  'scenes_per_act': 1,
  'beats_per_scene': 2,
};

/// A state with something of every kind, public and not.
NpcState fullState() => NpcState.validate({
  'character_id': npcId,
  'goals': ['Keep the gate shut'],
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

const hiddenNpc = ['uncle', 'lighthouse', 'ledger', 'sell the key', 'bribe'];

/// The template outline's director notes.
const hiddenOutline = [
  'Keep the primary NPC reactive.',
  'Adjust pacing to player choices.',
  'Advance the next scene.',
];

void main() {
  late MemoryDatabase database;
  late DirectorModeStore directorMode;

  setUp(() async {
    database = MemoryDatabase();
    directorMode = DirectorModeStore(database);
    await saveCampaignRows(database, campaignId);
  });

  group('the setting', () {
    test('is off until it is turned on, and is kept', () async {
      expect(await directorMode.isOn(campaignId), isFalse);

      await directorMode.set(campaignId, on: true);

      expect(await directorMode.isOn(campaignId), isTrue);
      // Another store on the same database, as after a restart.
      expect(await DirectorModeStore(database).isOn(campaignId), isTrue);

      await directorMode.set(campaignId, on: false);
      expect(await directorMode.isOn(campaignId), isFalse);
    });

    test('is each campaign\'s own', () async {
      await directorMode.set(campaignId, on: true);

      expect(await directorMode.isOn('other'), isFalse);
    });

    test('is off when what is stored is not a yes or a no', () async {
      for (final stored in <Object>['true', 1, <String, dynamic>{}]) {
        await database.putSetting(DirectorModeStore.key(campaignId), stored);

        expect(await directorMode.isOn(campaignId), isFalse, reason: '$stored');
      }
    });

    test('the services share it', () async {
      final outlines = OutlineService(
        database: database,
        mode: ProviderMode.offline,
      );
      final npcState = NpcStateService(database);

      await outlines.directorMode.set(campaignId, on: true);

      expect(await npcState.directorMode.isOn(campaignId), isTrue);
    });

    test('does not travel in an exported campaign', () async {
      await directorMode.set(campaignId, on: true);
      final bytes = await CampaignPorter(database).export([campaignId]);
      expect(
        utf8.decode(bytes, allowMalformed: true),
        isNot(contains('director_mode')),
      );

      final other = MemoryDatabase();
      final porter = CampaignPorter(other);
      final result = await porter.apply(
        await porter.plan(CampaignBundle.decode(bytes)),
      );

      expect(result.titles, hasLength(1));
      expect(await other.get('campaigns', campaignId), isNotNull);
      expect(await DirectorModeStore(other).isOn(campaignId), isFalse);
      // The export left the setting on this device as it was.
      expect(await directorMode.isOn(campaignId), isTrue);
    });
  });

  group('NPC state', () {
    late EngineStateStore state;
    late NpcStateService service;

    setUp(() async {
      state = EngineStateStore(database);
      service = NpcStateService(database);
      await saveFullState(state);
    });

    test('off: the view holds no director-only part', () async {
      final view = await service.load(campaignId);

      expect(view.director, isFalse);
      expect(view.privateNotes, isEmpty);
      expect(view.directorRelationships, isEmpty);
      expect(view.directorMemories, isEmpty);
      expect(view.directorWorldFacts, isEmpty);
    });

    test(
      'on: the director-only parts are held apart from the public ones',
      () async {
        await directorMode.set(campaignId, on: true);

        final view = await service.load(campaignId);

        expect(view.director, isTrue);
        expect(view.privateNotes, ['Plans to sell the key']);
        expect(scores(view.directorRelationships), [
          (name: 'Secretly Ari\'s uncle', value: 0.9),
        ]);
        expect(texts(view.directorMemories), ['Took a bribe last winter.']);
        expect(texts(view.directorWorldFacts), [
          'The lighthouse is a trap.',
          'The ledger is forged.',
        ]);
        // The public parts are what they are with it off.
        expect(scores(view.relationships), [
          (name: 'Rival of the pilot', value: -0.6),
        ]);
        expect(texts(view.memories), ['Ari asked about the gate.']);
        expect(texts(view.worldFacts), ['The harbour chain is down.']);
      },
    );

    test('on: a state with only director parts is not empty', () async {
      // Only the state's private notes: no memories either.
      database.tables[EngineTables.campaignFacts]?.clear();
      await state.saveNpcState(
        campaignId,
        NpcState.validate({
          'character_id': npcId,
          'private_notes': ['Plans to sell the key'],
        }),
      );
      expect((await service.load(campaignId)).isEmpty, isTrue);

      await directorMode.set(campaignId, on: true);

      expect((await service.load(campaignId)).isEmpty, isFalse);
    });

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

    bool switchValue(WidgetTester tester) =>
        tester.widget<Switch>(find.byKey(const Key('director-mode'))).value;

    Finder within(String key, String text) => find.descendant(
      of: find.byKey(Key(key)),
      matching: find.textContaining(text),
    );

    testWidgets('the screen hides the director layer until it is turned on', (
      tester,
    ) async {
      await open(tester);

      expect(switchValue(tester), isFalse);
      expect(find.textContaining('These are spoilers'), findsOneWidget);
      for (final text in hiddenNpc) {
        expect(find.textContaining(text), findsNothing, reason: text);
      }
      expect(find.byType(DirectorOnly), findsNothing);

      await tester.tap(find.byKey(const Key('director-mode')));
      await tester.pumpAndSettle();

      expect(switchValue(tester), isTrue);
      expect(await directorMode.isOn(campaignId), isTrue);
      expect(
        within('npc-private-notes', 'Plans to sell the key'),
        findsOneWidget,
      );
      expect(
        within('npc-director-relationships', 'uncle: +0.90'),
        findsOneWidget,
      );
      expect(within('npc-director-memories', 'bribe'), findsOneWidget);
      expect(within('npc-director-facts', 'lighthouse'), findsOneWidget);
      expect(within('npc-director-facts', 'ledger'), findsOneWidget);
      // Every director-only text is marked, and the public parts are not.
      for (final text in hiddenNpc) {
        expect(
          find.textContaining(RegExp('^${DirectorOnly.label}: .*$text')),
          findsOneWidget,
          reason: text,
        );
      }
      expect(find.byType(DirectorOnly), findsNWidgets(5));
      expect(
        within('npc-memories', 'Ari asked about the gate.'),
        findsOneWidget,
      );
      expect(within('npc-memories', 'bribe'), findsNothing);
      expect(within('npc-facts', 'lighthouse'), findsNothing);
      expect(within('npc-relationships', 'uncle'), findsNothing);

      await tester.tap(find.byKey(const Key('director-mode')));
      await tester.pumpAndSettle();

      expect(await directorMode.isOn(campaignId), isFalse);
      for (final text in hiddenNpc) {
        expect(find.textContaining(text), findsNothing, reason: text);
      }
    });

    testWidgets('the screen opens with the mode the campaign has', (
      tester,
    ) async {
      await directorMode.set(campaignId, on: true);

      await open(tester);

      expect(switchValue(tester), isTrue);
      expect(find.byKey(const Key('npc-private-notes')), findsOneWidget);
    });

    testWidgets('candlelight keeps the director marking in the book', (
      tester,
    ) async {
      await directorMode.set(campaignId, on: true);
      await tester.binding.setSurfaceSize(const Size(900, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          theme: candlelightTheme(),
          home: NpcStatePage(campaignId: campaignId, npcState: service),
        ),
      );
      await tester.pumpAndSettle();

      final marked = find.descendant(
        of: find.byType(DirectorOnly),
        matching: find.byType(Text),
      );
      expect(marked, findsNWidgets(5));
      for (final text in tester.widgetList<Text>(marked)) {
        expect(
          text.style?.color,
          candlelightColors.tertiary,
          reason: text.data,
        );
      }
    });
  });

  group('outline', () {
    late OutlineService service;

    setUp(() async {
      service = OutlineService(database: database, mode: ProviderMode.offline);
      await service.generate(campaignId, parameters);
    });

    Future<void> open(WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(900, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: OutlineReviewPage(campaignId: campaignId, outlines: service),
        ),
      );
      await tester.pumpAndSettle();
    }

    bool switchValue(WidgetTester tester) =>
        tester.widget<Switch>(find.byKey(const Key('director-mode'))).value;

    testWidgets('the screen hides director notes until it is turned on', (
      tester,
    ) async {
      await open(tester);

      expect(switchValue(tester), isFalse);
      for (final text in hiddenOutline) {
        expect(find.textContaining(text), findsNothing, reason: text);
      }
      expect(find.byType(DirectorOnly), findsNothing);

      await tester.tap(find.byKey(const Key('director-mode')));
      await tester.pumpAndSettle();

      expect(switchValue(tester), isTrue);
      expect(await directorMode.isOn(campaignId), isTrue);
      // One scene and two beats, each with notes and one possible outcome.
      expect(
        find.text('${DirectorOnly.label}: Adjust pacing to player choices.'),
        findsOneWidget,
      );
      expect(
        find.text('${DirectorOnly.label}: Keep the primary NPC reactive.'),
        findsNWidgets(2),
      );
      expect(find.textContaining('Advance the next scene.'), findsWidgets);
      for (final marked in tester.widgetList<DirectorOnly>(
        find.byType(DirectorOnly),
      )) {
        expect(marked.text, isNotEmpty);
      }
      // The player's own text is still there, unmarked.
      expect(find.text('Beat 1.1.1'), findsOneWidget);
      expect(find.textContaining('Objective: '), findsWidgets);

      await tester.tap(find.byKey(const Key('director-mode')));
      await tester.pumpAndSettle();

      expect(await directorMode.isOn(campaignId), isFalse);
      for (final text in hiddenOutline) {
        expect(find.textContaining(text), findsNothing, reason: text);
      }
    });

    testWidgets('the screen opens with the mode the campaign has', (
      tester,
    ) async {
      await directorMode.set(campaignId, on: true);

      await open(tester);

      expect(switchValue(tester), isTrue);
      expect(find.byType(DirectorOnly), findsWidgets);
    });

    testWidgets('the mode is kept through an edit to the outline', (
      tester,
    ) async {
      await directorMode.set(campaignId, on: true);
      await open(tester);

      await tester.tap(find.text('Approve'));
      await tester.pumpAndSettle();

      expect(switchValue(tester), isTrue);
      expect(find.byType(DirectorOnly), findsWidgets);
    });

    testWidgets('the form for a campaign with no outline has no switch', (
      tester,
    ) async {
      database.tables[EngineTables.outlines]!.clear();

      await open(tester);

      expect(find.byKey(const Key('director-mode')), findsNothing);
    });
  });

  test('director mode does not change a turn\'s prompt', () async {
    final campaign = Campaign.validate({
      'id': campaignId,
      'title': 'Ash Coast',
      'user_character_id': 'u',
      'primary_npc_id': npcId,
      'primary_npc_state': fullState().json,
    });
    String prompt() => loadCampaignContext(
      campaign: campaign,
      user: Character.validate({
        'id': 'u',
        'name': 'Ari',
        'role': 'user',
        'description': 'A scout.',
      }),
      npc: Character.validate({
        'id': npcId,
        'name': 'Edrin',
        'role': 'npc',
        'description': 'A guard.',
      }),
      sx5Instructions: 'SX-5.',
    ).turnPrompt('open the gate').text;
    final before = prompt();

    await directorMode.set(campaignId, on: true);

    expect(prompt(), before);
    for (final text in ['uncle', 'lighthouse', 'sell the key', 'bribe']) {
      expect(before, isNot(contains(text)), reason: text);
    }
  });
}
