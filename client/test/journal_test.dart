// The journal (#240): each turn played on the device saves a journal
// entry that names where in the outline it was played, a restore removes
// the entries of the turns it removes, and the journal screen shows the
// campaign's turns in order as its timeline.
import 'dart:async';
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/screens/journal_page.dart';
import 'package:azerpg_client/screens/resume_campaign_page.dart';
import 'package:azerpg_client/screens/widgets/director_mode.dart';
import 'package:azerpg_client/services/campaigns/campaign_store.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/journal/journal_service.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/outlines/outline_service.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/offline_turn_provider.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:azerpg_client/theme/open_book.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/campaign_row_menu.dart';

import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';
import 'support/diagnostics.dart';

const campaignId = 'c';

const parameters = <String, dynamic>{
  'mode': 'guided',
  'brief': 'Reach the harbour.',
  'act_count': 1,
  'scenes_per_act': 2,
  'beats_per_scene': 1,
};

const finishBeat = {
  'type': 'beat_transition',
  'updates': {'status': 'completed'},
  'reason': 'Done.',
};

const npcProposal = {
  'type': 'npc_state',
  'updates': {
    'goals': ['Keep the gate shut'],
  },
  'reason': 'Ari was polite.',
};

String reply(String narration, [List<Object?> proposals = const []]) =>
    jsonEncode({'narration': narration, 'proposals': proposals});

/// A campaign store that lists one campaign.
class _ListedStore extends FakeCampaignStore {
  _ListedStore(this.id);

  final String id;

  @override
  Future<List<CampaignSummary>> listCampaigns() async => [
    CampaignSummary(id: id, title: 'Ash Coast'),
  ];
}

void main() {
  late MemoryDatabase database;
  late LocalTurnStore store;
  late EngineStateStore state;
  late OutlineService outlines;
  late JournalService journal;

  setUp(() async {
    database = MemoryDatabase();
    store = LocalTurnStore(database, recapLabel: 'Recap');
    state = EngineStateStore(database);
    outlines = OutlineService(database: database, mode: ProviderMode.offline);
    journal = JournalService(database);
    await saveCampaignRows(database, campaignId);
  });

  /// A direct provider whose model sends each of [replies] in turn.
  DirectTurnProvider direct(List<String> replies, {bool checks = false}) {
    var next = 0;
    return DirectTurnProvider(
      store: store,
      sx5: Sx5Loader(sourceUrl: ''),
      narrativeChecks: checks,
      openRouter: OpenRouterClient(
        keyStore: FakeKeyStore(key: 'sk-test'),
        httpClient: MockClient.streaming(
          (request, body) async =>
              sseResponse([openRouterDelta(replies[next++]), openRouterDone]),
        ),
      ),
    );
  }

  Future<void> play(TurnProvider provider, String input) => provider
      .stream(TurnTrace('r'), campaignId: campaignId, playerInput: input)
      .drain<void>();

  Future<OutlineDraft> approve() async {
    final draft = await outlines.generate(campaignId, parameters);
    return outlines.review(
      campaignId,
      draft.version,
      accept: true,
      reason: 'Good.',
    );
  }

  /// A turn row as an earlier version of the app saved it: no journal
  /// entry beside it.
  Future<void> oldTurn(int sequence, String input, String narration) =>
      database.put('turns', 'old-$sequence', {
        'id': 'old-$sequence',
        'campaign_id': campaignId,
        'sequence': sequence,
        'player_input': input,
        'narration': narration,
      });

  group('engine', () {
    Turn turn({
      String input = 'open the gate',
      String narration = 'The gate opens.',
      List<String> applied = const [],
    }) => Turn.validate({
      'id': 't1',
      'campaign_id': campaignId,
      'player_input': input,
      'narration': narration,
      'applied_update_ids': applied,
      'created_at': '2026-01-02T03:04:05Z',
    });

    test('an entry tells the turn in the words the player saw', () {
      final entry = turnJournalEntry(turn());

      expect(entry.campaignId, campaignId);
      expect(entry.turnId, 't1');
      expect(entry.title, 'Turn: open the gate');
      expect(entry.summary, 'The gate opens.');
      expect(entry.eventType, JournalEventType.narrative);
      expect(entry.createdAt, turn().createdAt);
      expect([entry.actId, entry.sceneId, entry.beatId], everyElement(isNull));
    });

    test('an entry names where the campaign was', () {
      final outline = startOutline(
        const DeterministicOutlineProvider().build(
          OutlineRequest.validate({...parameters, 'campaign_id': campaignId}),
        ),
        source: 'review',
        reason: 'Approved.',
      );
      final position = outlinePosition(outline)!;

      final entry = turnJournalEntry(turn(), position: position);

      expect(entry.actId, position.act.id);
      expect(entry.sceneId, position.scene.id);
      expect(entry.beatId, position.beat.id);
    });

    test('an entry has the most notable kind that applies', () {
      expect(
        turnJournalEntry(
          turn(applied: ['11111111-1111-4111-8111-111111111111']),
        ).eventType,
        JournalEventType.stateUpdate,
      );
      expect(
        turnJournalEntry(
          turn(applied: ['11111111-1111-4111-8111-111111111111']),
          beatFinished: true,
        ).eventType,
        JournalEventType.beatFinished,
      );
      expect(
        turnJournalEntry(turn(), beatFinished: true).eventType,
        JournalEventType.beatFinished,
      );
    });

    test('long text is cut, and an empty narration is worded', () {
      final long = turnJournalEntry(
        turn(input: 'a' * 300, narration: 'b' * 3000),
      );
      expect(long.title, hasLength(journalTitleMaxLength));
      expect(long.summary, hasLength(journalSummaryMaxLength));

      expect(
        turnJournalEntry(turn(narration: '   ')).summary,
        journalNoNarration,
      );
    });
  });

  group('playing a turn', () {
    test(
      'a direct turn saves its entry, at the beat it was played on',
      () async {
        final approved = await approve();
        final start = outlinePosition(approved)!;

        await play(
          direct([
            reply('The gate opens.', [npcProposal, finishBeat]),
            reply('The road is clear.'),
          ]),
          'open the gate',
        );

        final entry = (await state.journal(campaignId)).single;
        final turn = (await store.listTurns(campaignId)).single;
        expect(entry.turnId, turn['id']);
        expect(entry.title, 'Turn: open the gate');
        expect(entry.summary, 'The gate opens.');
        expect(entry.eventType, JournalEventType.beatFinished);
        // The beat the turn finished, not the one play moved to.
        expect(entry.beatId, start.beat.id);
        expect(entry.sceneId, start.scene.id);
        expect(entry.actId, start.act.id);
        expect(entry.createdAt, turn['created_at']);
      },
    );

    test('each turn has one entry, in order', () async {
      await approve();
      final provider = direct([
        reply('One.', [finishBeat]),
        reply('Two.', [npcProposal]),
        reply('Three.'),
      ]);
      for (final input in ['first', 'second', 'third']) {
        await play(provider, input);
      }

      final entries = await state.journal(campaignId);
      final turns = await store.listTurns(campaignId);
      expect(
        [for (final entry in entries) entry.turnId],
        [for (final turn in turns) turn['id']],
      );
      expect(
        [for (final entry in entries) entry.eventType],
        [
          JournalEventType.beatFinished,
          JournalEventType.stateUpdate,
          JournalEventType.narrative,
        ],
      );
      expect(entries[0].sceneId, isNot(entries[1].sceneId));
      expect(entries[1].beatId, entries[2].beatId);
    });

    test('an offline turn saves its entry too', () async {
      final approved = await approve();

      await play(OfflineTurnProvider(store: store), 'open the gate');

      final entry = (await state.journal(campaignId)).single;
      final turn = (await store.listTurns(campaignId)).single;
      expect(entry.turnId, turn['id']);
      expect(entry.title, 'Turn: open the gate');
      expect(entry.summary, turn['narration']);
      expect(entry.eventType, JournalEventType.narrative);
      expect(entry.beatId, outlinePosition(approved)!.beat.id);
    });

    test(
      'a campaign with no approved outline has entries with no place',
      () async {
        await outlines.generate(campaignId, parameters);

        await play(direct([reply('The gate opens.')]), 'open the gate');

        final entry = (await state.journal(campaignId)).single;
        expect([
          entry.actId,
          entry.sceneId,
          entry.beatId,
        ], everyElement(isNull));
      },
    );

    test(
      'an outline that cannot be read does not cost the offline turn',
      () async {
        await database.put(EngineTables.outlines, '$campaignId:1', {
          'id': '$campaignId:1',
          'campaign_id': campaignId,
          'version': 1,
          'outline': {'campaign_id': campaignId, 'acts': 'none'},
        });

        await play(OfflineTurnProvider(store: store), 'open the gate');

        expect(await store.listTurns(campaignId), hasLength(1));
        expect((await state.journal(campaignId)).single.beatId, isNull);
      },
    );

    test('a turn that cannot be saved leaves no entry', () async {
      database.failNextChanges = true;

      await expectLater(
        play(direct([reply('The gate opens.')]), 'open the gate'),
        throwsA(anything),
      );

      expect(await state.journal(campaignId), isEmpty);
      expect(await store.listTurns(campaignId), isEmpty);
    });

    test('a restore removes the entries of the turns it removes', () async {
      await approve();
      final provider = direct([reply('One.'), reply('Two.'), reply('Three.')]);
      for (final input in ['first', 'second', 'third']) {
        await play(provider, input);
      }

      await database.restoreCampaignTo(campaignId, 1);

      final entries = await state.journal(campaignId);
      expect([for (final entry in entries) entry.title], ['Turn: first']);
      expect(
        [for (final item in await journal.load(campaignId)) item.title],
        ['Turn: first'],
      );
    });
  });

  group('service', () {
    test(
      'gives one item for each turn, oldest first, with its place',
      () async {
        final approved = await approve();
        final provider = direct([
          reply('One.', [finishBeat]),
          reply('Two.'),
        ]);
        await play(provider, 'first');
        await play(provider, 'second');

        final items = await journal.load(campaignId);

        expect([for (final item in items) item.sequence], [1, 2]);
        expect(
          [for (final item in items) item.title],
          ['Turn: first', 'Turn: second'],
        );
        expect([for (final item in items) item.summary], ['One.', 'Two.']);
        expect(items.first.eventType, JournalEventType.beatFinished);
        expect(items.first.actTitle, approved.acts.first.title);
        expect(
          [for (final item in items) item.sceneTitle],
          [for (final scene in approved.scenes) scene.title],
        );
        expect(
          [for (final item in items) item.beatTitle],
          ['Beat 1.1.1', 'Beat 1.2.1'],
        );
        expect(items.first.sceneId, isNot(items.last.sceneId));
      },
    );

    test(
      'a turn saved without an entry is told from the turn itself',
      () async {
        await approve();
        await oldTurn(1, '  open the gate ', ' The gate opens. ');
        await oldTurn(2, 'wait', '');
        await database.put('turns', 'broken', {'campaign_id': campaignId});

        final items = await journal.load(campaignId);

        expect([for (final item in items) item.turnId], ['old-1', 'old-2']);
        expect(items.first.title, 'Turn: open the gate');
        expect(items.first.summary, 'The gate opens.');
        expect(items.first.eventType, JournalEventType.narrative);
        expect(items.first.sceneTitle, isNull);
        expect(items.first.beatTitle, isNull);
        expect(items.last.summary, journalNoNarration);
        // Nothing was written: the journal of an old turn is only shown.
        expect(await state.journal(campaignId), isEmpty);
      },
    );

    test('the director\'s notes are given only to the director', () async {
      await approve();
      await play(direct([reply('One.')]), 'first');

      final forPlayer = (await journal.load(campaignId)).single;
      final forDirector = (await journal.load(
        campaignId,
        director: true,
      )).single;

      expect(forPlayer.directorNotes, isEmpty);
      expect(forDirector.directorNotes, isNotEmpty);
      expect(
        forDirector.directorNotes.join(' '),
        contains('Keep the primary NPC reactive.'),
      );
      expect(forDirector.title, forPlayer.title);
      expect(forDirector.summary, forPlayer.summary);
    });

    test('an entry whose outline is gone keeps its text', () async {
      await approve();
      await play(direct([reply('One.')]), 'first');
      database.tables[EngineTables.outlines]!.clear();

      final item = (await journal.load(campaignId)).single;

      expect(item.title, 'Turn: first');
      expect(item.sceneId, isNotNull);
      expect(item.sceneTitle, isNull);
      expect(item.beatTitle, isNull);
    });

    test('an outline that cannot be read gives no titles', () async {
      await play(direct([reply('One.')]), 'first');
      await database.put(EngineTables.outlines, '$campaignId:1', {
        'id': '$campaignId:1',
        'campaign_id': campaignId,
        'version': 1,
        'outline': {'campaign_id': campaignId, 'acts': 'none'},
      });

      expect((await journal.load(campaignId)).single.title, 'Turn: first');
    });

    group('the place a turn ended at (#347)', () {
      Future<Location> savePlace(String name, {bool visible = true}) async {
        final place = Location.validate({
          'name': name,
          'source': LocationSource.card,
          'visibility': visible ? 'player' : 'director',
        });
        await state.saveLocation(campaignId, place);
        return place;
      }

      test('is named when the player may know it', () async {
        final anchor = await savePlace('The Rusty Anchor');
        final vault = await savePlace('Vault of Ashes', visible: false);
        await oldTurn(1, 'go in', 'In.');
        await oldTurn(2, 'go down', 'Down.');
        await oldTurn(3, 'wait', 'Waiting.');
        await oldTurn(4, 'dream', 'Dreams.');
        database.tables['turns']!['old-1']!['location_id'] = anchor.id;
        database.tables['turns']!['old-2']!['location_id'] = vault.id;
        database.tables['turns']!['old-4']!['location_id'] =
            '00000000-0000-4000-8000-000000000999';

        final items = await journal.load(campaignId);

        expect(
          [for (final item in items) item.placeName],
          ['The Rusty Anchor', null, null, null],
        );
      });

      test('comes from a played turn that moved', () async {
        await play(
          direct([
            reply('Ari steps in.', [
              {
                'type': 'location',
                'updates': {'name': 'The Rusty Anchor', 'visibility': 'player'},
                'reason': 'There.',
              },
              {
                'type': 'move',
                'updates': {'name': 'The Rusty Anchor'},
                'reason': 'Ari went in.',
              },
            ]),
          ]),
          'go in',
        );

        expect(
          (await journal.load(campaignId)).single.placeName,
          'The Rusty Anchor',
        );
      });
    });

    test('an empty campaign has an empty journal', () async {
      expect(await journal.load(campaignId), isEmpty);
    });

    test('a missing campaign and an unreadable entry are reported', () async {
      Matcher failsWith(String code) => throwsA(
        isA<JournalException>().having((error) => error.code, 'code', code),
      );

      await expectLater(
        journal.load('no-such-campaign'),
        failsWith(JournalException.campaignNotFound),
      );

      await database.put(EngineTables.journalEntries, 'bad', {
        'id': 'bad',
        'campaign_id': campaignId,
        'turn_id': 't1',
        'title': '',
      });
      await expectLater(
        journal.load(campaignId),
        failsWith(JournalException.campaignInvalid),
      );
    });
  });

  group('screen', () {
    Future<void> open(WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(900, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: JournalPage(campaignId: campaignId, journal: journal),
        ),
      );
      await tester.pumpAndSettle();
    }

    /// Plays [inputs] as direct turns; the first finishes its beat.
    Future<void> playTurns(WidgetTester tester, List<String> inputs) =>
        tester.runAsync(() async {
          final provider = direct([
            for (final (index, input) in inputs.indexed)
              reply('Result of $input.', [if (index == 0) finishBeat]),
          ]);
          for (final input in inputs) {
            await play(provider, input);
          }
        });

    testWidgets('says so when nothing has happened yet', (tester) async {
      await open(tester);

      expect(find.byKey(const Key('journal-empty')), findsOneWidget);
      expect(find.byType(ListTile), findsNothing);
    });

    testWidgets('shows the turns in order, under their scenes', (tester) async {
      final approved = (await tester.runAsync(approve))!;
      await playTurns(tester, ['first', 'second', 'third']);
      final turns = (await tester.runAsync(() => store.listTurns(campaignId)))!;
      await open(tester);

      final tiles = tester.widgetList<ListTile>(find.byType(ListTile)).toList();
      expect(
        [for (final tile in tiles) (tile.title! as Text).data],
        ['Turn: first', 'Turn: second', 'Turn: third'],
      );
      expect(
        [for (final tile in tiles) (tile.leading! as Text).data],
        ['1', '2', '3'],
      );
      expect(
        (tiles[0].subtitle! as Text).data,
        'Beat: Beat 1.1.1\nA beat finished\nResult of first.',
      );
      expect(
        (tiles[1].subtitle! as Text).data,
        'Beat: Beat 1.2.1\nResult of second.',
      );
      // A heading where the scene starts, and none where it goes on.
      final act = approved.acts.first.title;
      expect(
        tester
            .widget<Text>(find.byKey(Key('journal-scene-${turns[0]['id']}')))
            .data,
        '$act · ${approved.scenes[0].title}',
      );
      expect(
        tester
            .widget<Text>(find.byKey(Key('journal-scene-${turns[1]['id']}')))
            .data,
        '$act · ${approved.scenes[1].title}',
      );
      expect(find.byKey(Key('journal-scene-${turns[2]['id']}')), findsNothing);
      expect(
        find.byKey(Key('journal-entry-${turns[2]['id']}')),
        findsOneWidget,
      );
      // The director's notes are never on this screen.
      expect(
        find.textContaining('Keep the primary NPC reactive.'),
        findsNothing,
      );
    });

    testWidgets('director mode adds the notes of the director, marked', (
      tester,
    ) async {
      await tester.runAsync(approve);
      await playTurns(tester, ['first']);
      final turn = (await tester.runAsync(() => store.listTurns(campaignId)))!
          .single;
      final notes = find.byKey(Key('journal-director-${turn['id']}'));
      await open(tester);
      expect(notes, findsNothing);
      expect(find.textContaining('Director only'), findsNothing);

      await tester.tap(find.byKey(const Key('director-mode')));
      await tester.pumpAndSettle();

      expect(notes, findsOneWidget);
      expect(
        find.descendant(
          of: notes,
          matching: find.textContaining('Director only: Keep the primary'),
        ),
        findsWidgets,
      );
      expect(
        await tester.runAsync(() => journal.directorMode.isOn(campaignId)),
        isTrue,
      );
      // The entry itself is unchanged.
      expect(find.text('Turn: first'), findsOneWidget);

      await tester.tap(find.byKey(const Key('director-mode')));
      await tester.pumpAndSettle();
      expect(notes, findsNothing);
    });

    testWidgets('a turn with a check is marked', (tester) async {
      await tester.runAsync(() async {
        final provider = direct([
          '{"check": {"kind": "skill", "ability": "dexterity", '
              '"skill": "stealth", "difficulty": "moderate"}}',
          reply('You slip by.'),
        ], checks: true);
        await play(provider, 'slip past');
      });
      await open(tester);

      final tile = tester.widget<ListTile>(find.byType(ListTile));
      expect(
        (tile.subtitle! as Text).data,
        'A check was rolled'
        '${String.fromCharCode(10)}You slip by.',
      );
    });

    testWidgets('shows the place each turn ended at', (tester) async {
      await tester.runAsync(() async {
        final anchor = Location.validate({
          'name': 'The Rusty Anchor',
          'source': LocationSource.card,
          'visibility': 'player',
        });
        await state.saveLocation(campaignId, anchor);
        await oldTurn(1, 'go in', 'In.');
        database.tables['turns']!['old-1']!['location_id'] = anchor.id;
      });
      await open(tester);

      final tile = tester.widget<ListTile>(find.byType(ListTile));
      expect((tile.subtitle! as Text).data, 'Place: The Rusty Anchor\nIn.');
    });

    testWidgets('shows turns from before the journal was kept', (tester) async {
      await tester.runAsync(() => oldTurn(1, 'open the gate', 'It opens.'));
      await open(tester);

      expect(find.text('Turn: open the gate'), findsOneWidget);
      expect(find.text('It opens.'), findsOneWidget);
      expect(find.textContaining('Not in a scene'), findsNothing);
    });

    testWidgets('marks the turns played after the outline was finished', (
      tester,
    ) async {
      await tester.runAsync(approve);
      await tester.runAsync(() async {
        final provider = direct([
          reply('One.', [finishBeat]),
          reply('Two.', [finishBeat]),
          reply('Three.'),
        ]);
        for (final input in ['first', 'second', 'third']) {
          await play(provider, input);
        }
      });
      final turns = (await tester.runAsync(() => store.listTurns(campaignId)))!;
      await open(tester);

      expect(
        tester
            .widget<Text>(find.byKey(Key('journal-scene-${turns[2]['id']}')))
            .data,
        'Not in a scene of the outline',
      );
    });

    testWidgets('reports a journal it cannot read, and tries again', (
      tester,
    ) async {
      await database.put(EngineTables.journalEntries, 'bad', {
        'id': 'bad',
        'campaign_id': campaignId,
        'turn_id': 't1',
        'title': '',
      });
      await open(tester);

      expect(find.byKey(const Key('journal-error')), findsOneWidget);

      database.tables[EngineTables.journalEntries]!.clear();
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('journal-empty')), findsOneWidget);
    });

    testWidgets('reload shows the turns played since it opened', (
      tester,
    ) async {
      await open(tester);
      await playTurns(tester, ['first']);

      await tester.tap(find.byTooltip('Reload journal'));
      await tester.pumpAndSettle();

      expect(find.text('Turn: first'), findsOneWidget);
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

    /// Plays [inputs] as direct turns; the first finishes its beat.
    Future<List<Map<String, dynamic>>> playTurns(
      WidgetTester tester,
      List<String> inputs,
    ) async => (await tester.runAsync(() async {
      await approve();
      final provider = direct([
        for (final (index, input) in inputs.indexed)
          reply('Result of $input.', [if (index == 0) finishBeat]),
      ]);
      for (final input in inputs) {
        await play(provider, input);
      }
      return store.listTurns(campaignId);
    }))!;

    Future<void> open(WidgetTester tester, {ThemeData? theme}) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: JournalPage(campaignId: campaignId, journal: journal),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('a wide window continues the entries onto the right page', (
      tester,
    ) async {
      useSize(tester, const Size(1280, 800));
      final turns = await playTurns(tester, [
        'first',
        'second',
        'third',
        'fourth',
      ]);
      await open(tester);

      for (final (index, turn) in turns.indexed) {
        final page = index < 2 ? page0 : page1;
        expect(
          on(page, find.byKey(Key('journal-entry-${turn['id']}'))),
          findsOneWidget,
          reason: 'entry $index',
        );
        final heading = find.byKey(Key('journal-scene-${turn['id']}'));
        if (heading.evaluate().isNotEmpty) {
          expect(on(page, heading), findsOneWidget, reason: 'heading $index');
        }
      }
      expect(
        find.byKey(Key('journal-scene-${turns[1]['id']}')),
        findsOneWidget,
      );
      expect(find.byType(AppBar), findsNothing);
      expect(find.byTooltip('Reload journal'), findsOneWidget);
    });

    testWidgets('scene headings are chapter headings in the book face', (
      tester,
    ) async {
      useSize(tester, const Size(1280, 800));
      final turns = await playTurns(tester, ['first']);
      await open(tester, theme: storybookTheme());

      final heading = find.byKey(Key('journal-scene-${turns[0]['id']}'));
      final family = tester.widget<Text>(heading).style?.fontFamily;
      expect(family, StorybookFonts.heading);
      expect(
        family,
        Theme.of(tester.element(heading)).textTheme.titleLarge?.fontFamily,
      );
    });

    testWidgets('a phone at large text shows one page', (tester) async {
      useSize(tester, const Size(412, 915));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final turns = await playTurns(tester, ['first', 'second', 'third']);
      await tester.runAsync(
        () => journal.directorMode.set(campaignId, on: true),
      );
      await open(tester, theme: storybookTheme());

      expect(tester.takeException(), isNull);
      expect(find.byKey(page1), findsNothing);
      final last = find.byKey(Key('journal-director-${turns.last['id']}'));
      await tester.scrollUntilVisible(
        last,
        200,
        maxScrolls: 200,
        scrollable: on(page0, find.byType(Scrollable)).first,
      );
      await tester.pumpAndSettle();
      expect(last, findsOneWidget);
      expect(tester.takeException(), isNull);
      final marked = find.descendant(
        of: find.descendant(of: last, matching: find.byType(DirectorOnly)),
        matching: find.byType(Text),
      );
      expect(marked, findsWidgets);
      for (final text in tester.widgetList<Text>(marked)) {
        expect(text.style?.color, storybookColors.tertiary);
      }
    });

    testWidgets('shows a spinner in the book while loading', (tester) async {
      final gate = Completer<void>();
      await tester.pumpWidget(
        MaterialApp(
          home: JournalPage(
            campaignId: campaignId,
            journal: _GatedJournal(database, gate),
          ),
        ),
      );
      await tester.pump();

      final book = find.byType(OpenBook);
      expect(
        find.descendant(of: book, matching: find.text('Journal')),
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
      expect(find.byKey(const Key('journal-empty')), findsOneWidget);
    });

    testWidgets('the ribbon goes back', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      JournalPage(campaignId: campaignId, journal: journal),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.byType(JournalPage), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(JournalPage), findsNothing);
      expect(find.text('Open'), findsOneWidget);
    });
  });

  group('ways in', () {
    Future<void> openPlay(
      WidgetTester tester, {
      JournalService? journal,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ConversationPage(
            campaignId: campaignId,
            cache: SecureStorageCacheStore(MemoryStorage()),
            streamClient: TurnStreamClient.withProvider(
              direct(['Unused.']),
              mode: ProviderMode.direct,
            ),
            journal: journal,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> openList(
      WidgetTester tester, {
      JournalService? journal,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ResumeCampaignPage(
            campaignStore: _ListedStore(campaignId),
            play: PlayServices(
              streamClient: RecoveryProvider(offline: true).client,
              cache: SecureStorageCacheStore(MemoryStorage()),
              journal: journal,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('the play screen opens the journal', (tester) async {
      await tester.runAsync(
        () => play(direct([reply('The gate opens.')]), 'open the gate'),
      );
      await openPlay(tester, journal: journal);

      // Journal is a tab of the Story page that Recap opens (#955).
      expect(find.byTooltip('Journal'), findsNothing);
      await tester.tap(find.byTooltip('Recap'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('story-tab-journal')));
      await tester.pumpAndSettle();

      expect(find.byType(JournalPage), findsOneWidget);
      expect(find.text('Turn: open the gate'), findsOneWidget);
    });

    testWidgets('the campaign list opens the journal, beside the restore', (
      tester,
    ) async {
      await tester.runAsync(
        () => play(direct([reply('The gate opens.')]), 'open the gate'),
      );
      await openList(tester, journal: journal);
      expect(await rowOffers(tester, 'Ash Coast', 'Restore snapshot'), isTrue);

      await tapRowAction(tester, 'Ash Coast', 'Journal');
      await tester.pumpAndSettle();

      expect(find.byType(JournalPage), findsOneWidget);
      expect(find.text('Turn: open the gate'), findsOneWidget);
    });

    testWidgets('without a journal service there is no way in', (tester) async {
      await openPlay(tester);
      expect(find.byTooltip('Journal'), findsNothing);
      expect(await reloadOffered(tester), isTrue);

      await openList(tester);
      expect(await rowOffers(tester, 'Ash Coast', 'Journal'), isFalse);
      expect(await rowOffers(tester, 'Ash Coast', 'Restore snapshot'), isTrue);
    });
  });
}

/// A journal service whose loads wait for [gate].
class _GatedJournal extends JournalService {
  _GatedJournal(super.database, this.gate);

  final Completer<void> gate;

  @override
  Future<List<JournalItem>> load(
    String campaignId, {
    bool director = false,
  }) async {
    await gate.future;
    return super.load(campaignId, director: director);
  }
}
