// Level-up during play (#572): finishing an act puts a note on the play
// screen. Skip drops it; Level up opens the character at the next level and
// the note goes once the character is saved at it.
import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/character_setup_page.dart';
import 'package:azerpg_client/screens/character_sheet_builder_page.dart';
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/services/campaigns/campaign_cast_service.dart';
import 'package:azerpg_client/services/campaigns/campaign_characters_service.dart';
import 'package:azerpg_client/services/campaigns/level_up_service.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/outlines/outline_service.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/srd_rules_loader.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'engine/srd_support.dart';
import 'level_up_test.dart' show withStatus;
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';

const _id = 'c';
const _user = 'user-c';

void main() {
  late MemoryDatabase db;

  /// A campaign whose first act is finished and whose player has a level 1
  /// fighter sheet, played on a wide window.
  Future<void> pumpPlay(
    WidgetTester tester, {
    bool finished = true,
    bool experience = false,
    int xp = 300,
  }) async {
    await tester.runAsync(() async {
      // The editor loads the rules through the shared loader: read them
      // here, outside the test's fake clock.
      await SrdRulesLoader.shared.load();
      db = MemoryDatabase();
      await saveCampaignRows(db, _id);
      final card = (await db.get('characters', _user))!;
      await db.put('characters', _user, {
        ...card,
        'extensions': {characterSheetKey: sheetJson()},
      });
      final outlines = OutlineService(database: db, mode: ProviderMode.offline);
      final draft = await outlines.generate(_id, {
        'mode': 'guided',
        'brief': 'Reach the harbour.',
        'act_count': 2,
      });
      final approved = await outlines.review(
        _id,
        draft.version,
        accept: true,
        reason: 'Good.',
      );
      if (experience) {
        // The story has awarded enough XP for level 2.
        final row = (await db.get('campaigns', _id))!;
        await db.put('campaigns', _id, {
          ...row,
          'engine_rules': {'level_up_by': 'experience'},
        });
        await EngineStateStore(db).saveMechanicalState(
          _id,
          _user,
          MechanicalState.validate({
            'hit_points_current': 10,
            'experience_points': xp,
          }),
        );
      }
      if (finished) {
        await db.applyChanges(
          LocalChanges(
            rows: [
              EngineStateStore.outlineRow(
                withStatus(approved, {0}, BeatStatus.completed),
              ),
            ],
          ),
        );
      }
    });
    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final characters = CampaignCharactersService(
      db,
      rules: () async => loadSrdRules(),
    );
    final outlines = OutlineService(database: db, mode: ProviderMode.offline);
    await tester.pumpWidget(
      MaterialApp(
        theme: storybookTheme(),
        home: ConversationPage(
          campaignId: _id,
          cache: SecureStorageCacheStore(MemoryStorage()),
          streamClient: HangingProvider.gated().client,
          cast: CampaignCastService(
            db,
            characters: LocalCampaignStore(
              campaigns: LocalCampaignRepository(db),
              characters: LocalCharacterRepository(db),
            ),
          ),
          characters: characters,
          levelUps: LevelUpService(db, outlines, characters),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final note = find.byKey(const Key('level-up-note'));

  /// Lets the editor open and load the rules, then the builder open on top.
  Future<void> openEditor(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
    }
  }

  testWidgets('a finished act puts a level-up note on the play screen', (
    tester,
  ) async {
    await pumpPlay(tester);

    expect(note, findsOneWidget);
    expect(find.textContaining('can reach level 2'), findsOneWidget);
  });

  testWidgets(
    'an XP campaign puts the note up at the threshold, not at an act',
    (tester) async {
      await pumpPlay(tester, finished: true, experience: true);

      expect(note, findsOneWidget);
      expect(find.textContaining('300 XP, enough for level 2'), findsOneWidget);
      expect(find.textContaining('story finished'), findsNothing);
    },
  );

  testWidgets(
    'an XP campaign with too little XP has no note, whatever the acts',
    (tester) async {
      await pumpPlay(tester, finished: true, experience: true, xp: 100);

      expect(note, findsNothing);
    },
  );

  testWidgets('no note while the acts are still being played', (tester) async {
    await pumpPlay(tester, finished: false);

    expect(note, findsNothing);
  });

  testWidgets('Skip drops the note and remembers the act', (tester) async {
    await pumpPlay(tester);

    await tester.tap(find.byKey(const Key('level-up-skip')));
    await tester.pumpAndSettle();

    expect(note, findsNothing);
    final campaign = (await tester.runAsync(() => db.get('campaigns', _id)))!;
    expect(rewardedActIds(campaign), hasLength(1));
  });

  testWidgets('Level up opens the sheet builder at the next level, and saving '
      'takes the level', (tester) async {
    await pumpPlay(tester);

    await tester.tap(find.byKey(const Key('level-up-take')));
    await openEditor(tester);

    expect(find.byType(CharacterSheetBuilderPage), findsOneWidget);

    await tester.tap(find.byKey(const Key('use-sheet')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save character'));
    await tester.pumpAndSettle();

    expect(find.byType(CharacterSetupPage), findsNothing);
    expect(note, findsNothing);
    final cast = await tester.runAsync(
      () => CampaignCharactersService(
        db,
        rules: () async => loadSrdRules(),
      ).load(_id),
    );
    expect(cast!.characters.first.sheet!.level, 2);
  });

  testWidgets('leaving the editor without saving keeps the note', (
    tester,
  ) async {
    await pumpPlay(tester);

    await tester.tap(find.byKey(const Key('level-up-take')));
    await openEditor(tester);
    await tester.tap(find.byKey(const Key('cancel-sheet')));
    await tester.pumpAndSettle();
    // The raised level is a change, so leaving asks first.
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    // Leave the editor without saving.
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();

    expect(note, findsOneWidget);
  });
}
