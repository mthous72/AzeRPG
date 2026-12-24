// The play screen's one settings sheet (#953, merge 4 of 7 under #938): one
// toolbar entry in place of five, a section for each setting that saves as
// its dialog did, New dots, the Director mode note, and the Model section
// opened from the play banners. Every test keeps its data in memory: no real
// storage is touched (#389, #391, #392).
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/screens/widgets/new_dot.dart';
import 'package:azerpg_client/services/campaigns/campaign_model_settings_service.dart';
import 'package:azerpg_client/services/campaigns/content_limits_service.dart';
import 'package:azerpg_client/services/campaigns/house_rules_service.dart';
import 'package:azerpg_client/services/campaigns/play_style_service.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/places/places_service.dart';
import 'package:azerpg_client/services/settings/director_mode_store.dart';
import 'package:azerpg_client/services/settings/first_use_store.dart';
import 'package:azerpg_client/services/settings/encounters_store.dart';
import 'package:azerpg_client/services/settings/narration_variety_store.dart';
import 'package:azerpg_client/services/settings/npc_intent_store.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/play_settings.dart';

const _id = 'c';

/// The toolbar entries the sheet replaced (#953).
const _oldEntries = [
  'Play style',
  'House rules',
  'Content limits',
  'Model',
  'NPC actions',
  'Narration variety',
  'Encounters',
];

/// The sections' keys, in the sheet's order.
const _sections = [
  'play-style',
  'open-house-rules',
  'content-limits',
  'campaign-model',
  'npc-actions',
  'narration-variety',
  'encounters',
  'campaign-new-places',
];

void main() {
  late MemoryDatabase database;
  late FirstUseStore firstUse;

  setUp(() async {
    database = MemoryDatabase();
    await saveCampaignRows(database, _id, draws: true);
    database.settings[FirstUseStore.versionKey] = '0.3.0';
    database.settings[FirstUseStore.dotsKey] = [
      NewDotIds.playSettings,
      ...NewDotIds.inPlaySettings,
    ];
    firstUse = FirstUseStore(database);
    addTearDown(firstUse.dispose);
    await firstUse.startUp(
      releases: const [],
      currentVersion: '0.3.0',
      hasCampaigns: true,
    );
  });

  Future<void> openPlay(
    WidgetTester tester, {
    Size size = const Size(1200, 2400),
    double textScale = 1,
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(
        theme: storybookTheme(),
        home: ConversationPage(
          campaignId: _id,
          cache: SecureStorageCacheStore(MemoryStorage()),
          streamClient: FakeTurnProvider().client,
          playStyle: PlayStyleService(database),
          houseRules: HouseRulesService(database),
          contentLimits: ContentLimitsService(database),
          modelSettings: CampaignModelSettingsService(database),
          npcIntent: NpcIntentStore(database),
          narrationVariety: NarrationVarietyStore(database),
          encounters: EncountersStore(database),
          places: PlacesService(database),
          directorMode: DirectorModeStore(database),
          firstUse: firstUse,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('one toolbar entry replaces the five', (tester) async {
    await openPlay(tester);

    expect(find.byTooltip('Play settings'), findsOneWidget);
    for (final label in _oldEntries) {
      expect(find.byTooltip(label), findsNothing, reason: label);
    }
  });

  testWidgets('the sheet has a section for each setting', (tester) async {
    await openPlay(tester);
    await openPlaySettings(tester);

    expect(find.byKey(const Key('campaign-settings-sheet')), findsOneWidget);
    for (final key in _sections) {
      expect(find.byKey(Key(key)), findsOneWidget, reason: key);
    }
    expect(find.byTooltip('Close'), findsOneWidget);
  });

  testWidgets('Director mode is explained once, on the sheet', (tester) async {
    await openPlay(tester);
    await openPlaySettings(tester);

    expect(find.text('Director mode'), findsOneWidget);
    expect(find.textContaining('These are spoilers'), findsOneWidget);
    await tester.tap(find.byKey(const Key('director-mode')));
    await tester.pumpAndSettle();
    expect(
      await tester.runAsync(() => DirectorModeStore(database).isOn(_id)),
      isTrue,
    );
  });

  group('each section saves as its dialog did', () {
    testWidgets('Play style', (tester) async {
      await openPlay(tester);
      await openPlaySetting(tester, 'play-style');

      await tester.tap(find.text('Story (no dice)'));
      await tester.pumpAndSettle();
      await tapPlaySettingSave(tester, 'play-style-save');

      expect(
        await tester.runAsync(() => PlayStyleService(database).load(_id)),
        PlayStyle.narrative,
      );
    });

    testWidgets('House rules', (tester) async {
      await openPlay(tester);
      await openPlaySetting(tester, 'open-house-rules');

      await tester.enterText(find.byKey(const Key('house-rules')), 'No luck.');
      await tapPlaySettingSave(tester, 'house-rules-save');

      expect(
        await tester.runAsync(() => HouseRulesService(database).load(_id)),
        'No luck.',
      );
    });

    testWidgets('Content limits and Model open with their Save button', (
      tester,
    ) async {
      await openPlay(tester);
      await openPlaySetting(tester, 'content-limits');
      expect(find.byKey(const Key('content-limits-save')), findsOneWidget);
      await tapPlaySettingSave(tester, 'content-limits-save');

      await expandPlaySetting(tester, 'campaign-model');
      expect(find.byKey(const Key('campaign-model-save')), findsOneWidget);
      await tapPlaySettingSave(tester, 'campaign-model-save');
      expect(tester.takeException(), isNull);
    });

    testWidgets('NPC actions', (tester) async {
      await openPlay(tester);
      await openPlaySetting(tester, 'npc-actions');

      await tester.tap(find.byKey(const Key('npc-actions-switch')));
      await tester.pumpAndSettle();
      await tapPlaySettingSave(tester, 'npc-actions-save');

      expect(
        await tester.runAsync(() => NpcIntentStore(database).isOn(_id)),
        isFalse,
      );
    });

    testWidgets('Narration variety', (tester) async {
      await openPlay(tester);
      await openPlaySetting(tester, 'narration-variety');

      await tester.tap(find.byKey(const Key('narration-variety-switch')));
      await tester.pumpAndSettle();
      await tapPlaySettingSave(tester, 'narration-variety-save');

      expect(
        await tester.runAsync(() => NarrationVarietyStore(database).isOn(_id)),
        isFalse,
      );
    });

    testWidgets('Encounters', (tester) async {
      await openPlay(tester);
      await openPlaySetting(tester, 'encounters');

      await tester.tap(find.byKey(const Key('encounters-switch')));
      await tester.pumpAndSettle();
      await tapPlaySettingSave(tester, 'encounters-save');

      expect(
        await tester.runAsync(() => EncountersStore(database).isOn(_id)),
        isTrue,
      );
    });

    testWidgets('Trigger encounter asks for one, and cancels it', (
      tester,
    ) async {
      final store = EncountersStore(database);
      Future<void> trigger() async {
        await tester.tap(find.byKey(const Key('play-more')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('trigger-encounter')));
        await tester.pumpAndSettle();
      }

      await openPlay(tester);
      await trigger();
      expect(find.textContaining('Turn on Encounters'), findsOneWidget);
      expect(await tester.runAsync(() => store.isRequested(_id)), isFalse);

      await tester.runAsync(() => store.set(_id, on: true));
      await trigger();
      expect(await tester.runAsync(() => store.isRequested(_id)), isTrue);
      await trigger();
      expect(await tester.runAsync(() => store.isRequested(_id)), isFalse);
    });

    testWidgets('Close leaves a change unsaved', (tester) async {
      await openPlay(tester);
      await openPlaySetting(tester, 'npc-actions');
      await tester.tap(find.byKey(const Key('npc-actions-switch')));
      await tester.pumpAndSettle();

      await closePlaySettings(tester);

      expect(find.byKey(const Key('campaign-settings-sheet')), findsNothing);
      expect(
        await tester.runAsync(() => NpcIntentStore(database).isOn(_id)),
        isTrue,
      );
    });
  });

  group('New dots', () {
    testWidgets('the entry carries one until it is opened once', (
      tester,
    ) async {
      await openPlay(tester);
      final dot = find.byKey(const Key('new-dot-play-settings'));
      expect(dot, findsOneWidget);

      await openPlaySettings(tester);
      await closePlaySettings(tester);

      expect(dot, findsNothing);
      expect(firstUse.isNew(NewDotIds.playSettings), isFalse);
    });

    testWidgets('each section carries one until it is opened', (tester) async {
      await openPlay(tester);
      await openPlaySettings(tester);
      for (final id in NewDotIds.inPlaySettings) {
        expect(find.byKey(Key('new-dot-$id')), findsOneWidget, reason: id);
      }

      await expandPlaySetting(tester, 'campaign-model');

      expect(find.byKey(const Key('new-dot-sheet-model')), findsNothing);
      expect(firstUse.isNew(NewDotIds.sheetModel), isFalse);
      // The others keep theirs.
      expect(find.byKey(const Key('new-dot-sheet-play-style')), findsOneWidget);
    });
  });

  for (final size in const [Size(320, 568), Size(412, 915)]) {
    testWidgets('the sheet fits a phone, $size, at large text', (tester) async {
      await openPlay(tester, size: size, textScale: 2);
      await openPlaySettings(tester);
      expect(tester.takeException(), isNull);

      for (final key in _sections) {
        await expandPlaySetting(tester, key);
        expect(tester.takeException(), isNull, reason: key);
      }
    });
  }
}
