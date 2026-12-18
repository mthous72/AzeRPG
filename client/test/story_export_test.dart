// Exporting the story as Markdown (#548): every turn in order, the action
// labelled with the player character's name, the opening with no action,
// check lines, and nothing the play screen does not show (ADR-006). From
// the Resume campaign rows and the play screen's More menu, in both modes.
import 'dart:convert';
import 'dart:typed_data';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/screens/resume_campaign_page.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/engine_campaign.dart' show playStyleKey;
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/local_database_api.dart';
import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/portable/story_exporter.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/campaign_row_menu.dart';

import 'package:material_ui/material_ui.dart';

import 'campaign_portability_test.dart' show seedCampaign, seedEngineState;
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/settle.dart';

// This file uses MemoryDatabase only. Call useIsolatedAppStorage() here if
// a test ever opens LocalDatabase.

const _director = 'The ferryman is the cult leader in disguise.';
const _lore = 'The Tidewardens: They guard the channel.';
const _warning = 'Mara has no lantern.';
const _proposal = 'Oren secretly distrusts Mara.';

final _exported = DateTime(2026, 12, 12, 9);

/// A rolled Persuasion check, as the engine stores it.
RuleCheckResult _check() => const NarrativeCheckEngine().resolve(
  NarrativeCheckRequest.validate({
    'check_kind': 'skill',
    'ability': 'charisma',
    'skill_or_save': 'persuasion',
    'ability_score': 14,
    'dc': 12,
    'seed': 3,
    'advantage': 'normal',
    'proficient': false,
    'proficiency_bonus': 0,
    'other_modifier': 0,
  }),
);

/// Campaign [id] as [seedCampaign] and [seedEngineState] save it (an
/// outline, NPC state, facts and a journal), with an opening turn first,
/// a check, a continuity warning and a proposal on its second turn, a
/// director-only fact and hidden lore.
Future<void> _seedStory(MemoryDatabase db, String id) async {
  await seedCampaign(db, id, turns: 3);
  await seedEngineState(db, id, turns: 3);
  await db.put('turns', '$id-t1', {
    ...(await db.get('turns', '$id-t1'))!,
    'player_input': '',
    'narration': 'Lights drift over the marsh.',
    'opening': 'template',
  });
  await db.put('turns', '$id-t2', {
    ...(await db.get('turns', '$id-t2'))!,
    'rules_results': [_check().json],
    'outcomes': [
      {
        'kind': continuityOutcomeKind,
        'payload': {'message': _warning},
      },
    ],
    'proposed_updates': [
      {'kind': 'npc_state', 'summary': _proposal},
    ],
    'prompt': 'You are the narrator. Secret instructions.',
  });
  await db.put(EngineTables.campaignFacts, '$id:director', {
    'id': '$id:director',
    'campaign_id': id,
    'kind': 'world_fact',
    'owner_id': null,
    'record': {
      'id': '00000000-0000-4000-8000-000000000011',
      'statement': _director,
      'status': 'known',
      'visibility': 'director',
      'confidence': 1.0,
      'source_turn_id': null,
      'created_at': '2026-12-01T00:00:00Z',
    },
  });
  await db.put(EngineTables.campaignFacts, '$id:lore', {
    'id': '$id:lore',
    'campaign_id': id,
    'kind': 'world_fact',
    'owner_id': null,
    'record': {
      'id': '00000000-0000-4000-8000-000000000012',
      'statement': _lore,
      'status': 'known',
      'visibility': 'director',
      'confidence': 1.0,
      'source_turn_id': null,
      'created_at': '2026-12-01T00:00:00Z',
    },
    'lore': {
      'source': 'card',
      'entry': 'The Tidewardens',
      'keys': ['wardens'],
      'character_id': '$id-npc',
    },
  });
}

StoryExporter _exporter(LocalDatabaseApi db) =>
    StoryExporter(db, clock: () => _exported);

void main() {
  group('StoryExporter', () {
    late MemoryDatabase db;

    setUp(() async {
      db = MemoryDatabase();
      await _seedStory(db, 'c1');
    });

    test(
      'holds every turn in order, the action labelled with the name',
      () async {
        final story = await _exporter(db).export('c1');

        expect(story.title, 'Marsh Lights');
        final check = describeCheck(_check());
        expect(
          story.markdown,
          '# Marsh Lights\n\n'
          '*Exported 12 December 2026*\n\n'
          'Lights drift over the marsh.\n\n'
          '**Mara:** act 2\n\n'
          '*$check*\n\n'
          'story 2\n\n'
          '**Mara:** act 3\n\n'
          'story 3\n',
        );
      },
    );

    test('the opening scene has no action line', () async {
      final markdown = (await _exporter(db).export('c1')).markdown;

      final opening = markdown.indexOf('Lights drift over the marsh.');
      expect(opening, greaterThan(0));
      expect(markdown.substring(0, opening), isNot(contains('**')));
      expect('**Mara:**'.allMatches(markdown), hasLength(2));
    });

    test('leaves out director-only facts, hidden lore, the outline, NPC state, '
        'warnings, proposals and prompts (ADR-006)', () async {
      // The rows are there to leave out.
      final facts = await db.list(EngineTables.campaignFacts);
      expect(
        facts.map((f) => (f['record'] as Map)['statement']),
        containsAll([_director, _lore]),
      );
      expect(await db.list(EngineTables.outlines), isNotEmpty);
      expect(await db.list(EngineTables.npcStates), isNotEmpty);

      final markdown = (await _exporter(db).export('c1')).markdown;

      for (final hidden in [
        _director,
        _lore,
        'Tidewardens',
        _warning,
        _proposal,
        'Secret instructions',
        'Follow the lights.',
        'Find their source.',
        'Guard the marsh',
        'Met Mara at the causeway.',
        'Mara paid the ferryman.',
        'owes a favour',
        'What happened in turn',
        'recap through',
        'Lights over the marsh.',
        'eerie',
      ]) {
        expect(markdown, isNot(contains(hidden)), reason: hidden);
      }
    });

    test('a Narrative campaign shows no checks', () async {
      await db.put('campaigns', 'c1', {
        ...(await db.get('campaigns', 'c1'))!,
        playStyleKey: PlayStyle.narrative,
      });

      final markdown = (await _exporter(db).export('c1')).markdown;

      expect(markdown, isNot(contains('Persuasion')));
      expect(markdown, contains('**Mara:** act 2\n\nstory 2'));
    });

    test('names the player "Player" when the card is gone', () {
      final markdown = storyMarkdown(
        title: 'T',
        player: '',
        exported: _exported,
        turns: const [TurnRecord(id: 't', playerInput: 'wave')],
      );

      expect(markdown, contains('**Player:** wave'));
    });

    test(
      'notes to the narrator are left out; asterisks stay italics (#745)',
      () {
        final markdown = storyMarkdown(
          title: 'T',
          player: 'Mara',
          exported: _exported,
          turns: const [
            TurnRecord(
              id: 't1',
              playerInput: '*draws her sword* (make it tense) Stand back!',
              narration: 'The guard *flinches*.',
            ),
            TurnRecord(
              id: 't2',
              playerInput: '(skip to morning)',
              narration: 'Dawn comes.',
            ),
          ],
        );

        expect(markdown, isNot(contains('make it tense')));
        expect(markdown, isNot(contains('skip to morning')));
        expect(
          markdown,
          contains('**Mara:** *draws her sword* Stand back!\n\nThe guard'),
        );
        expect(markdown, contains('*flinches*'));
        // The notes-only turn has no action line, only its narration.
        expect(markdown, contains('The guard *flinches*.\n\nDawn comes.'));
      },
    );
  });

  group('file names', () {
    test('a story is named from the title, with .md', () {
      expect(
        fileNameFor('Marsh Lights', extension: StoryExporter.fileExtension),
        'marsh-lights.md',
      );
      expect(fileNameFor('!!', extension: '.md'), 'campaign.md');
    });

    test('the fallback names a file with no usable title (#561)', () {
      expect(
        fileNameFor('!!', extension: '.json', fallback: 'character'),
        'character.json',
      );
      expect(
        fileNameFor('Mara', extension: '.png', fallback: 'character'),
        'mara.png',
      );
    });

    test('a campaign export keeps its name', () {
      expect(
        fileNameFor('Marsh Lights'),
        'marsh-lights${CampaignBundle.fileExtension}',
      );
    });
  });

  group('Resume campaign', () {
    late MemoryDatabase db;
    final saved = <(String, Uint8List)>[];
    var accept = true;

    setUp(() async {
      db = MemoryDatabase();
      saved.clear();
      accept = true;
      await _seedStory(db, 'c1');
    });

    Future<void> open(WidgetTester tester, {required bool advanced}) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: storybookTheme(),
          home: ResumeCampaignPage(
            campaignStore: LocalCampaignStore.fromDatabase(db),
            play: PlayServices(
              streamClient: RecoveryProvider(offline: true).client,
              cache: SecureStorageCacheStore(MemoryStorage()),
              story: _exporter(db),
              advancedFeatures: advanced,
            ),
            saveBundle: (name, bytes) async {
              saved.add((name, bytes));
              return accept;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    for (final advanced in [false, true]) {
      final mode = advanced ? 'Advanced' : 'simple';

      testWidgets('exports the story in $mode mode', (tester) async {
        await open(tester, advanced: advanced);

        await tapRowAction(tester, 'Marsh Lights', 'Export story');
        await tester.pumpAndSettle();

        final (name, bytes) = saved.single;
        expect(name, 'marsh-lights.md');
        expect(utf8.decode(bytes), (await _exporter(db).export('c1')).markdown);
        expect(
          find.text('Exported the story of "Marsh Lights".'),
          findsOneWidget,
        );
      });
    }

    testWidgets('says nothing when the save is cancelled', (tester) async {
      accept = false;
      await open(tester, advanced: true);

      await tapRowAction(tester, 'Marsh Lights', 'Export story');
      await tester.pumpAndSettle();

      expect(saved, hasLength(1));
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('is hidden without the exporter', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: ResumeCampaignPage(
            campaignStore: LocalCampaignStore.fromDatabase(db),
            play: PlayServices(
              streamClient: RecoveryProvider(offline: true).client,
              cache: SecureStorageCacheStore(MemoryStorage()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(await rowOffers(tester, 'Marsh Lights', 'Export story'), isFalse);
    });
  });

  group('play screen', () {
    late MemoryDatabase db;
    final saved = <(String, Uint8List)>[];

    setUp(() async {
      db = MemoryDatabase();
      saved.clear();
    });

    Future<HangingProvider> open(
      WidgetTester tester, {
      required bool advanced,
      required Size size,
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.runAsync(() => _seedStory(db, 'c1'));
      final provider = HangingProvider(
        turns: [
          const TurnRecord(
            id: 't2',
            playerInput: 'act 2',
            narration: 'story 2',
          ),
        ],
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: storybookTheme(),
          home: ConversationPage(
            campaignId: 'c1',
            cache: SecureStorageCacheStore(MemoryStorage()),
            streamClient: provider.client,
            story: _exporter(db),
            saveStory: (name, bytes) async {
              saved.add((name, bytes));
              return true;
            },
            advancedFeatures: advanced,
          ),
        ),
      );
      await tester.pumpAndSettle();
      return provider;
    }

    /// Whether Export story is enabled: under More, or an icon on a wide
    /// window in Advanced mode, where every action is an icon. Not
    /// pumpAndSettle, which does not return while a turn plays.
    Future<bool> exportEnabled(WidgetTester tester) async {
      final more = find.byKey(const Key('play-more'));
      final action = find.byKey(const Key('export-story'));
      if (more.evaluate().isEmpty) {
        return tester.widget<IconButton>(action).onPressed != null;
      }
      await tester.tap(more);
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      return tester.widget<MenuItemButton>(action).onPressed != null;
    }

    for (final (advanced, size) in [
      (false, const Size(1280, 800)),
      (true, const Size(412, 915)),
      (true, const Size(1280, 800)),
    ]) {
      final name =
          '${advanced ? 'Advanced' : 'simple'} mode, '
          '${size.width.toInt()} wide';

      testWidgets('exports the story in $name', (tester) async {
        await open(tester, advanced: advanced, size: size);
        if (!advanced || size.width < 720) {
          await tester.tap(find.byKey(const Key('play-more')));
          await tester.pumpAndSettle();
          expect(
            find.widgetWithText(MenuItemButton, 'Export story'),
            findsOneWidget,
          );
          await tester.tap(find.byKey(const Key('export-story')));
        } else {
          await tester.tap(find.byTooltip('Export story'));
        }
        // The export reads the database outside the fake clock.
        await waitFor(
          tester,
          () => saved.isNotEmpty,
          reason: 'the export to be saved',
        );
        await tester.pumpAndSettle();

        final (file, bytes) = saved.single;
        expect(file, 'marsh-lights.md');
        final markdown = utf8.decode(bytes);
        expect(markdown, startsWith('# Marsh Lights\n'));
        expect(markdown, contains('**Mara:** act 2'));
        expect(markdown, isNot(contains(_director)));
        expect(
          find.text('Exported the story of "Marsh Lights".'),
          findsOneWidget,
        );
      });

      testWidgets('disables Export story while a turn plays in $name', (
        tester,
      ) async {
        await open(tester, advanced: advanced, size: size);
        expect(await exportEnabled(tester), isTrue);
        await tester.tapAt(Offset.zero);
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'open the door');
        await tester.tap(find.byTooltip('Send'));
        await tester.pump();

        expect(await exportEnabled(tester), isFalse);
      });
    }
  });
}
