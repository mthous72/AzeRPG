import 'dart:async';
import 'dart:convert';

import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/screens/resume_campaign_page.dart';
import 'package:azerpg_client/screens/widgets/new_dot.dart';
import 'package:azerpg_client/services/settings/first_use_store.dart';
import 'package:azerpg_client/screens/snapshot_restore_page.dart';
import 'package:azerpg_client/services/campaign_prompt_settings.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/campaign_row_menu.dart';

import 'package:azerpg_client/screens/campaign_characters_page.dart';
import 'package:azerpg_client/screens/character_setup_page.dart';
import 'package:azerpg_client/services/campaigns/campaign_cards.dart';
import 'package:azerpg_client/services/campaigns/campaign_cast_service.dart';
import 'package:azerpg_client/services/campaigns/campaign_characters_service.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/campaigns/campaign_deleter.dart';
import 'package:azerpg_client/services/campaigns/campaign_model_settings_service.dart';
import 'package:azerpg_client/services/campaigns/campaign_store.dart';
import 'package:azerpg_client/services/campaigns/default_models_service.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/local_repositories.dart';
import 'package:azerpg_client/services/settings/default_prompt_settings_store.dart';
import 'package:azerpg_client/services/settings/director_mode_store.dart';
import 'package:azerpg_client/services/journal/journal_service.dart';
import 'package:azerpg_client/services/outlines/outline_service.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';

import 'campaign_portability_test.dart' show seedCampaign;
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/model_router.dart';
import 'support/diagnostics.dart';

class OfflineCampaignApi extends FakeCampaignStore {
  OfflineCampaignApi();
  @override
  Future<List<CampaignSummary>> listCampaigns() async =>
      throw const CampaignApiException('offline');
  @override
  Future<List<CampaignSnapshot>> listSnapshots(String campaignId) async => [];
}

void main() {
  testWidgets('offline, the list is empty and says so', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ResumeCampaignPage(
          campaignStore: OfflineCampaignApi(),
          play: PlayServices(
            streamClient: RecoveryProvider(offline: true).client,
            cache: SecureStorageCacheStore(MemoryStorage()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Could not load campaigns from this device — showing the last saved list',
      ),
      findsOneWidget,
    );
    expect(find.text('Saved campaign'), findsNothing);
  });

  testWidgets('passes Advanced features on to the play screen (#430)', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ResumeCampaignPage(
          campaignStore: _ListedCampaigns(const [
            CampaignSummary(id: 'campaign', title: 'Saved campaign'),
          ]),
          play: PlayServices(
            streamClient: RecoveryProvider(offline: true).client,
            cache: SecureStorageCacheStore(MemoryStorage()),
            advancedFeatures: false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Saved campaign'));
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<ConversationPage>(find.byType(ConversationPage))
          .advancedFeatures,
      isFalse,
    );
  });

  testWidgets('a local-mode load failure is not called offline', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ResumeCampaignPage(
          campaignStore: OfflineCampaignApi(),
          play: PlayServices(
            streamClient: RecoveryProvider(
              offline: true,
              mode: ProviderMode.offline,
            ).client,
            cache: SecureStorageCacheStore(MemoryStorage()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Offline'), findsNothing);
    expect(
      find.text(
        'Could not load campaigns from this device — showing '
        'the last saved list',
      ),
      findsOneWidget,
    );
  });

  testWidgets('opens snapshot restore for the selected campaign', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ResumeCampaignPage(
          campaignStore: _ListedCampaigns(const [
            CampaignSummary(id: 'campaign-7', title: 'Saved campaign'),
          ]),
          play: PlayServices(
            streamClient: RecoveryProvider(offline: true).client,
            cache: SecureStorageCacheStore(MemoryStorage()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapRowAction(tester, 'Saved campaign', 'Restore snapshot');
    await tester.pumpAndSettle();
    final page = tester.widget<SnapshotRestorePage>(
      find.byType(SnapshotRestorePage),
    );
    expect(page.campaignId, 'campaign-7');
  });

  group('play screen services (#514)', () {
    const campaignId = 'resumed';
    late MemoryDatabase database;
    late DefaultPromptSettingsStore defaults;
    late CampaignModelSettingsService campaigns;
    late DefaultModelsService defaultModels;
    late DirectorModeStore directorMode;
    late CampaignCharactersService characters;

    Future<void> seed(WidgetTester tester) => tester.runAsync(() async {
      database = MemoryDatabase();
      final keys = InMemorySecureKeyStore();
      await keys.writeOpenRouterKey('sk-or-v1-resume');
      await keys.writeProviderKey('xai', 'xai-test');
      defaults = DefaultPromptSettingsStore(LocalSettingsRepository(database));
      campaigns = CampaignModelSettingsService(database);
      await saveCampaignRows(
        database,
        campaignId,
        campaign: {
          'prompt_settings': {
            'model_settings': const CampaignModelSettings().toJson(),
          },
        },
      );
      await defaults.save(
        const CampaignPromptSettings(
          storyTone: '',
          modelSettings: CampaignModelSettings(provider: 'xai'),
        ),
      );
      defaultModels = DefaultModelsService(
        defaults: defaults,
        campaigns: campaigns,
        router: testRouter(keys),
        database: database,
      );
      directorMode = DirectorModeStore(database);
      characters = CampaignCharactersService(database);
    });

    Future<void> openFromResume(WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: ResumeCampaignPage(
            campaignStore: _ListedCampaigns(const [
              CampaignSummary(id: campaignId, title: 'Resumed campaign'),
            ]),
            play: PlayServices(
              streamClient: FakeTurnProvider().client,
              cache: SecureStorageCacheStore(MemoryStorage()),
              modelSettings: campaigns,
              characters: characters,
              directorMode: directorMode,
              defaultModels: defaultModels,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Resumed campaign'));
      await tester.pumpAndSettle();
    }

    testWidgets('names the campaign in the app bar (#549)', (tester) async {
      await seed(tester);
      await openFromResume(tester);

      expect(
        tester.widget<Text>(find.byKey(const Key('play-title'))).data,
        'Resumed campaign',
      );
    });

    testWidgets('shows the default models notice (#510)', (tester) async {
      await seed(tester);
      await openFromResume(tester);

      expect(find.byType(ConversationPage), findsOneWidget);
      expect(find.byKey(const Key('model-defaults-notice')), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('model-defaults-text'))).data,
        'This campaign uses deepseek/deepseek-v4.1-flash-1214 on OpenRouter. '
        'Your default is Grok 4.3 on xAI (Grok).',
      );
    });

    testWidgets('passes director mode, the defaults and Characters', (
      tester,
    ) async {
      await seed(tester);
      await openFromResume(tester);

      final page = tester.widget<ConversationPage>(
        find.byType(ConversationPage),
      );
      expect(page.directorMode, same(directorMode));
      expect(page.defaultModels, same(defaultModels));
      expect(page.characters, same(characters));
      // Last prompt, on Behind the scenes (#956), shows only with director
      // mode passed (#471).
      await openDiagnostics(tester);
      expect(find.byKey(const Key('last-prompt')), findsOneWidget);
      await closeDiagnostics(tester);
      expect(find.byKey(const Key('open-characters')), findsOneWidget);
    });
  });

  group('book', () {
    const page0 = Key('open-book-page-0');
    const page1 = Key('open-book-page-1');
    const footer = Key('open-book-footer');
    const actions = [
      'Import campaigns',
      'Export all campaigns',
      'Refresh campaigns',
    ];

    void useSize(WidgetTester tester, Size size) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }

    Finder on(Key key, Finder finder) =>
        find.descendant(of: find.byKey(key), matching: finder);

    testWidgets('a wide window shows the intro left, the campaigns right', (
      tester,
    ) async {
      useSize(tester, const Size(1280, 800));
      await tester.pumpWidget(
        MaterialApp(
          home: ResumeCampaignPage(
            campaignStore: _ListedCampaigns(const [
              CampaignSummary(id: 'campaign', title: 'Saved campaign'),
            ]),
            play: PlayServices(
              streamClient: RecoveryProvider(offline: true).client,
              cache: SecureStorageCacheStore(MemoryStorage()),
            ),
            porter: CampaignPorter(MemoryDatabase()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(on(page0, find.text(_intro)), findsOneWidget);
      expect(on(page1, find.text('Saved campaign')), findsOneWidget);
      expect(find.byType(AppBar), findsNothing);
      expect(find.text('Resume campaign'), findsOneWidget);
      for (final action in actions) {
        expect(find.byTooltip(action), findsOneWidget, reason: action);
      }
    });

    testWidgets('the progress bar is in the footer while exporting', (
      tester,
    ) async {
      useSize(tester, const Size(1280, 800));
      final device = MemoryDatabase();
      await tester.runAsync(() => seedCampaign(device, 'c1'));
      final saving = Completer<bool>();
      await tester.pumpWidget(
        MaterialApp(
          home: ResumeCampaignPage(
            campaignStore: _ListedCampaigns(const [
              CampaignSummary(id: 'c1', title: 'Marsh Lights'),
            ]),
            play: PlayServices(
              streamClient: RecoveryProvider(offline: true).client,
              cache: SecureStorageCacheStore(MemoryStorage()),
            ),
            porter: CampaignPorter(device),
            saveBundle: (name, bytes) => saving.future,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(footer), findsNothing);

      await tester.tap(find.byTooltip('Export all campaigns'));
      await tester.pump();
      await tester.pump();

      expect(on(footer, find.byType(LinearProgressIndicator)), findsOneWidget);
      for (final action in actions) {
        expect(
          tester
              .widget<IconButton>(
                find
                    .ancestor(
                      of: find.byTooltip(action),
                      matching: find.byType(IconButton),
                    )
                    .first,
              )
              .onPressed,
          isNull,
          reason: action,
        );
      }

      saving.complete(true);
      await tester.pumpAndSettle();
      expect(find.byKey(footer), findsNothing);
      expect(find.text('Exported "Marsh Lights".'), findsOneWidget);
    });

    testWidgets('on a phone the title keeps the width of the row (#483)', (
      tester,
    ) async {
      useSize(tester, const Size(360, 800));
      final database = MemoryDatabase();
      await tester.pumpWidget(
        MaterialApp(
          theme: storybookTheme(),
          home: ResumeCampaignPage(
            campaignStore: _ListedCampaigns([
              const CampaignSummary(id: 'c1', title: "Liam's Adventure"),
            ]),
            play: PlayServices(
              streamClient: RecoveryProvider(offline: true).client,
              cache: SecureStorageCacheStore(MemoryStorage()),
              outlines: OutlineService(
                database: database,
                mode: ProviderMode.offline,
              ),
              journal: JournalService(database),
            ),
            porter: CampaignPorter(database),
            deleter: CampaignDeleter(database),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      // One trailing control, with every action labelled in its menu, and the
      // title is still on one line.
      expect(rowMenuButton("Liam's Adventure"), findsOneWidget);
      await openRowMenu(tester, "Liam's Adventure");
      for (final label in [
        'Rename',
        'Export campaign',
        'Outline',
        'Journal',
        'Restore snapshot',
        'Delete',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      await tester.tapAt(const Offset(1, 1));
      await tester.pumpAndSettle();
      // Squeezed beside the actions, the title was one letter wide and a
      // line per letter. It now has the row's width: in the test font,
      // where every letter is a 16-pixel square, it takes at most three
      // 24-pixel lines.
      final title = tester.getSize(find.text("Liam's Adventure"));
      expect(title.width, greaterThan(120));
      expect(title.height, lessThanOrEqualTo(72));
    });

    testWidgets('a phone at large text shows one page', (tester) async {
      useSize(tester, const Size(412, 915));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final database = MemoryDatabase();
      final titles = [
        for (var index = 1; index <= 8; index++)
          'The long road to the harbour of lights, part $index',
      ];
      await tester.pumpWidget(
        MaterialApp(
          theme: storybookTheme(),
          home: ResumeCampaignPage(
            campaignStore: _ListedCampaigns([
              for (final (index, title) in titles.indexed)
                CampaignSummary(id: 'c$index', title: title),
            ]),
            play: PlayServices(
              streamClient: RecoveryProvider(offline: true).client,
              cache: SecureStorageCacheStore(MemoryStorage()),
              outlines: OutlineService(
                database: database,
                mode: ProviderMode.offline,
              ),
              journal: JournalService(database),
            ),
            porter: CampaignPorter(database),
            deleter: CampaignDeleter(database),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byKey(page1), findsNothing);
      final last = find.text(titles.last);
      await tester.scrollUntilVisible(
        last,
        200,
        maxScrolls: 200,
        scrollable: on(page0, find.byType(Scrollable)).first,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final menu = rowMenuButton(titles.last);
      await tester.scrollUntilVisible(
        menu,
        100,
        maxScrolls: 200,
        scrollable: on(page0, find.byType(Scrollable)).first,
      );
      await tester.pumpAndSettle();
      expect(menu, findsOneWidget);
      expect(tester.getSize(menu).width, greaterThanOrEqualTo(48));
      expect(tester.takeException(), isNull);

      await openRowMenu(tester, titles.last);
      final restore = find.text('Restore snapshot');
      await tester.tap(restore);
      await tester.pumpAndSettle();
      final page = tester.widget<SnapshotRestorePage>(
        find.byType(SnapshotRestorePage),
      );
      expect(page.campaignId, 'c7');
      expect(tester.takeException(), isNull);
    });

    testWidgets('the ribbon goes back', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ResumeCampaignPage(
                    campaignStore: OfflineCampaignApi(),
                    play: PlayServices(
                      streamClient: RecoveryProvider(offline: true).client,
                      cache: SecureStorageCacheStore(MemoryStorage()),
                    ),
                  ),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.byType(ResumeCampaignPage), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(ResumeCampaignPage), findsNothing);
      expect(find.text('Open'), findsOneWidget);
    });
  });

  group('delete', () {
    late MemoryDatabase device;

    setUp(() => device = MemoryDatabase());

    Future<void> seed(WidgetTester tester) => tester.runAsync(() async {
      await seedCampaign(device, 'c1', title: 'Marsh Lights');
      await seedCampaign(device, 'c2', title: 'Ash Road');
    });

    Future<void> open(
      WidgetTester tester, {
      bool deleter = true,
      bool porter = true,
      bool editing = false,
      LocalCacheStore? cache,
      SaveBundle? saveBundle,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: storybookTheme(),
          home: ResumeCampaignPage(
            campaignStore: _DeviceCampaigns(device),
            play: PlayServices(
              streamClient: RecoveryProvider(offline: true).client,
              cache: cache ?? SecureStorageCacheStore(MemoryStorage()),
              cast: editing ? _castOn(device) : null,
              characters: editing ? CampaignCharactersService(device) : null,
            ),
            porter: porter ? CampaignPorter(device) : null,
            deleter: deleter ? CampaignDeleter(device) : null,
            saveBundle: saveBundle,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> tapDelete(WidgetTester tester) async {
      await tapRowAction(tester, 'Marsh Lights', 'Delete');
      await tester.pumpAndSettle();
    }

    testWidgets('shows Delete only with a deleter', (tester) async {
      await seed(tester);
      await open(tester, deleter: false);
      expect(await rowOffers(tester, 'Marsh Lights', 'Delete'), isFalse);

      await open(tester);
      expect(await rowOffers(tester, 'Marsh Lights', 'Delete'), isTrue);
    });

    testWidgets('confirming deletes the campaign, refreshes the list and '
        'confirms', (tester) async {
      await seed(tester);
      await open(tester);

      await tapDelete(tester);
      expect(find.text('Delete "Marsh Lights"?'), findsOneWidget);
      expect(find.textContaining('It cannot be undone.'), findsOneWidget);
      expect(
        find.textContaining('To keep a copy, export it first.'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('delete-confirm')));
      await tester.pumpAndSettle();

      expect(find.text('Marsh Lights'), findsNothing);
      expect(find.text('Ash Road'), findsOneWidget);
      expect(find.text('Deleted "Marsh Lights".'), findsOneWidget);
      expect(device.tables['campaigns']!.containsKey('c1'), isFalse);
      expect(
        device.tables['turns']!.values.where(
          (row) => row['campaign_id'] == 'c1',
        ),
        isEmpty,
      );
      expect(
        device.tables['characters']!.keys,
        containsAll(['c1-pc', 'c1-npc']),
      );
    });

    testWidgets('no export hint without a porter', (tester) async {
      await seed(tester);
      await open(tester, porter: false);

      await tapDelete(tester);

      expect(find.text('Delete "Marsh Lights"?'), findsOneWidget);
      expect(find.textContaining('export it first'), findsNothing);
    });

    testWidgets('cancel keeps the campaign', (tester) async {
      await seed(tester);
      await open(tester);
      final tables = jsonEncode(device.tables);
      final settings = jsonEncode(device.settings);

      await tapDelete(tester);
      await tester.tap(find.byKey(const Key('delete-cancel')));
      await tester.pumpAndSettle();

      expect(jsonEncode(device.tables), tables);
      expect(jsonEncode(device.settings), settings);
      expect(find.text('Marsh Lights'), findsOneWidget);
    });

    testWidgets('a failed delete keeps the campaign', (tester) async {
      await seed(tester);
      await open(tester);
      final tables = jsonEncode(device.tables);
      device.failNextChanges = true;

      await tapDelete(tester);
      await tester.tap(find.byKey(const Key('delete-confirm')));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Could not delete "Marsh Lights". Nothing was changed. '
          'Try again.',
        ),
        findsOneWidget,
      );
      expect(find.text('Marsh Lights'), findsOneWidget);
      expect(jsonEncode(device.tables), tables);
    });

    testWidgets('Delete is disabled while working', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await seed(tester);
      final saving = Completer<bool>();
      await open(tester, saveBundle: (name, bytes) => saving.future);
      bool deleteEnabled() => rowMenuEnabled(tester, 'Marsh Lights');
      expect(deleteEnabled(), isTrue);

      await tester.tap(find.byTooltip('Export all campaigns'));
      await tester.pump();
      await tester.pump();
      expect(deleteEnabled(), isFalse);

      saving.complete(true);
      await tester.pumpAndSettle();
      expect(deleteEnabled(), isTrue);
    });

    testWidgets('Edit characters is disabled while working (#515)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await seed(tester);
      final saving = Completer<bool>();
      await open(
        tester,
        editing: true,
        saveBundle: (name, bytes) => saving.future,
      );
      bool editEnabled() => rowMenuEnabled(tester, 'Marsh Lights');
      expect(editEnabled(), isTrue);

      await tester.tap(find.byTooltip('Export all campaigns'));
      await tester.pump();
      await tester.pump();
      expect(editEnabled(), isFalse);

      saving.complete(true);
      await tester.pumpAndSettle();
      expect(editEnabled(), isTrue);
    });

    testWidgets('while deleting, the campaigns cannot be opened, then they can '
        '(#539)', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await seed(tester);
      final deleting = Completer<void>();
      await tester.pumpWidget(
        MaterialApp(
          theme: storybookTheme(),
          home: ResumeCampaignPage(
            campaignStore: _DeviceCampaigns(device),
            play: PlayServices(
              streamClient: RecoveryProvider(offline: true).client,
              cache: SecureStorageCacheStore(MemoryStorage()),
              outlines: OutlineService(
                database: device,
                mode: ProviderMode.offline,
              ),
              journal: JournalService(device),
            ),
            deleter: _WaitingDeleter(device, deleting.future),
          ),
        ),
      );
      await tester.pumpAndSettle();
      // Outline, Journal, Restore snapshot and Rename are one menu now.
      bool opens() => rowMenuEnabled(tester, 'Ash Road');
      expect(opens(), isTrue);

      await tapDelete(tester);
      await tester.tap(find.byKey(const Key('delete-confirm')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(opens(), isFalse);
      await tester.tap(find.text('Ash Road'));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(ConversationPage), findsNothing);

      deleting.complete();
      await tester.pumpAndSettle();
      expect(find.text('Marsh Lights'), findsNothing);
      expect(opens(), isTrue);
      await tester.tap(find.text('Ash Road'));
      await tester.pumpAndSettle();
      expect(find.byType(ConversationPage), findsOneWidget);
    });
  });

  group('Advanced off (#435)', () {
    late MemoryDatabase device;

    setUp(() => device = MemoryDatabase());

    Future<void> seed(WidgetTester tester) => tester.runAsync(() async {
      await seedCampaign(device, 'c1', title: 'Marsh Lights');
      await seedCampaign(device, 'c2', title: 'Ash Road');
    });

    /// The page with every service, as the app passes them, in simple mode.
    Future<void> open(WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: storybookTheme(),
          home: ResumeCampaignPage(
            campaignStore: _DeviceCampaigns(device),
            play: PlayServices(
              streamClient: RecoveryProvider(offline: true).client,
              cache: SecureStorageCacheStore(MemoryStorage()),
              outlines: OutlineService(
                database: device,
                mode: ProviderMode.offline,
              ),
              journal: JournalService(device),
              cast: _castOn(device),
              characters: CampaignCharactersService(device),
              advancedFeatures: false,
            ),
            porter: CampaignPorter(device),
            deleter: CampaignDeleter(device),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('is titled Continue and keeps only Refresh', (tester) async {
      await seed(tester);
      await open(tester);

      expect(find.text('Continue'), findsOneWidget);
      expect(find.text('Resume campaign'), findsNothing);
      expect(find.byTooltip('Refresh campaigns'), findsOneWidget);
      expect(find.byTooltip('Import campaigns'), findsNothing);
      expect(find.byTooltip('Export all campaigns'), findsNothing);
    });

    testWidgets('each campaign has Edit characters and Delete', (tester) async {
      await seed(tester);
      await open(tester);

      expect(find.text('Marsh Lights'), findsOneWidget);
      await openRowMenu(tester, 'Marsh Lights');
      expect(find.text('Delete'), findsOneWidget);
      // In simple mode too (#515).
      expect(find.text('Edit characters'), findsOneWidget);
      expect(find.byKey(const Key('edit-characters-c1')), findsOneWidget);
      for (final hidden in [
        'Export campaign',
        'Outline',
        'Journal',
        'Restore snapshot',
      ]) {
        expect(find.text(hidden), findsNothing, reason: hidden);
      }
    });

    testWidgets('a row has one trailing control, 48 dp, with a label', (
      tester,
    ) async {
      await seed(tester);
      await open(tester);

      final tile = find.ancestor(
        of: find.text('Marsh Lights'),
        matching: find.byType(ListTile),
      );
      expect(
        find.descendant(of: tile, matching: find.byType(IconButton)),
        findsOneWidget,
      );
      final menu = rowMenuButton('Marsh Lights');
      expect(menu, findsOneWidget);
      final size = tester.getSize(menu);
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
      expect(tester.getSize(tile).height, greaterThanOrEqualTo(48));
    });

    testWidgets('each moved menu item carries a New dot until it is used '
        '(#952)', (tester) async {
      await seed(tester);
      final settings = MemoryDatabase()
        ..settings[FirstUseStore.versionKey] = '0.3.0'
        ..settings[FirstUseStore.dotsKey] = [...NewDotIds.inResumeMenu];
      final firstUse = FirstUseStore(settings);
      addTearDown(firstUse.dispose);
      await tester.runAsync(
        () => firstUse.startUp(
          releases: const [],
          currentVersion: '0.3.0',
          hasCampaigns: true,
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: storybookTheme(),
          home: ResumeCampaignPage(
            campaignStore: _DeviceCampaigns(device),
            play: PlayServices(
              streamClient: RecoveryProvider(offline: true).client,
              cache: SecureStorageCacheStore(MemoryStorage()),
              firstUse: firstUse,
              characters: CampaignCharactersService(device),
              cast: _castOn(device),
              advancedFeatures: false,
            ),
            deleter: CampaignDeleter(device),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('row-menu-new-dot-c1')), findsOneWidget);

      await openRowMenu(tester, 'Marsh Lights');
      for (final id in [NewDotIds.resumeCharacters, NewDotIds.resumeDelete]) {
        expect(find.byKey(Key('new-dot-$id')), findsOneWidget, reason: id);
      }
      await tester.tap(find.text('Edit characters'));
      await tester.pumpAndSettle();
      expect(firstUse.isNew(NewDotIds.resumeCharacters), isFalse);
      expect(firstUse.isNew(NewDotIds.resumeDelete), isTrue);
    });

    testWidgets('Delete asks first, without suggesting export', (tester) async {
      await seed(tester);
      await open(tester);

      await tapRowAction(tester, 'Marsh Lights', 'Delete');
      await tester.pumpAndSettle();
      expect(find.text('Delete "Marsh Lights"?'), findsOneWidget);
      expect(find.textContaining('It cannot be undone.'), findsOneWidget);
      expect(find.textContaining('export it first'), findsNothing);

      await tester.tap(find.byKey(const Key('delete-cancel')));
      await tester.pumpAndSettle();
      expect(find.text('Marsh Lights'), findsOneWidget);
      expect(device.tables['campaigns']!.containsKey('c1'), isTrue);

      await tapRowAction(tester, 'Marsh Lights', 'Delete');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('delete-confirm')));
      await tester.pumpAndSettle();

      expect(find.text('Marsh Lights'), findsNothing);
      expect(find.text('Ash Road'), findsOneWidget);
      expect(find.text('Deleted "Marsh Lights".'), findsOneWidget);
      expect(device.tables['campaigns']!.containsKey('c1'), isFalse);
    });

    testWidgets(
      'Edit characters edits a campaign copy without starting play (#515)',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 1600);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await seed(tester);
        await tester.runAsync(() async {
          await device.put('characters', 'bram', {
            'id': 'bram',
            'name': 'Bram',
            'role': 'npc',
            'description': 'A fisher.',
          });
          final row = (await device.get('campaigns', 'c1'))!;
          await device.put('campaigns', 'c1', {
            ...row,
            'additional_npc_ids': ['bram'],
          });
        });
        final library = jsonEncode(device.tables['characters']);
        await open(tester);

        await tapRowAction(tester, 'Marsh Lights', 'Edit characters');
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('campaign-characters-page')),
          findsOneWidget,
        );
        expect(find.text('Edit characters'), findsOneWidget);
        expect(find.text('Mara'), findsOneWidget);
        expect(find.text('Oren'), findsOneWidget);
        expect(find.text('Bram'), findsOneWidget);
        expect(find.byType(ConversationPage), findsNothing);

        await tester.tap(find.byKey(const Key('edit-character-c1-npc')));
        await tester.pumpAndSettle();
        expect(find.byType(CharacterSetupPage), findsOneWidget);
        final description = find.widgetWithText(TextFormField, 'Description');
        await tester.ensureVisible(description);
        await tester.enterText(description, 'Oren keeps the lights.');
        await tester.pump();
        await tester.ensureVisible(find.text('Save character'));
        await tester.tap(find.text('Save character'));
        await tester.pumpAndSettle();

        expect(find.byType(CharacterSetupPage), findsNothing);
        expect(find.text('Oren keeps the lights.'), findsOneWidget);
        final campaign = device.tables['campaigns']!['c1']!;
        expect(
          (campaign[characterCopiesKey] as Map)['c1-npc']['description'],
          'Oren keeps the lights.',
        );
        expect(jsonEncode(device.tables['characters']), library);

        await tester.tap(find.byKey(const Key('close-characters')));
        await tester.pumpAndSettle();
        expect(find.byType(CampaignCharactersPage), findsNothing);
        expect(find.text('Marsh Lights'), findsOneWidget);
        expect(find.byType(ConversationPage), findsNothing);
      },
    );

    testWidgets('tapping a campaign plays it', (tester) async {
      await seed(tester);
      await open(tester);

      await tester.tap(find.text('Marsh Lights'));
      await tester.pumpAndSettle();

      final page = tester.widget<ConversationPage>(
        find.byType(ConversationPage),
      );
      expect(page.campaignId, 'c1');
      expect(page.advancedFeatures, isFalse);
    });

    testWidgets('an empty list does not suggest importing', (tester) async {
      await open(tester);

      expect(find.text('No saved campaigns found.'), findsOneWidget);
      expect(find.textContaining('Import'), findsNothing);
    });

    testWidgets('a phone at large text shows the campaigns', (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await seed(tester);
      await open(tester);

      expect(tester.takeException(), isNull);
      final delete = rowMenuButton('Ash Road');
      await tester.scrollUntilVisible(
        delete,
        100,
        maxScrolls: 200,
        scrollable: find
            .descendant(
              of: find.byKey(const Key('open-book-page-0')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(delete, findsOneWidget);
      expect(find.text('Marsh Lights'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // The menu itself fits at large text too.
      await openRowMenu(tester, 'Ash Road');
      expect(find.text('Delete'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

const _intro = 'Choose a campaign to continue where you left off.';

/// The campaign NPCs service as the app builds it, on [database].
CampaignCastService _castOn(MemoryDatabase database) => CampaignCastService(
  database,
  characters: LocalCampaignStore(
    campaigns: LocalCampaignRepository(database),
    characters: LocalCharacterRepository(database),
  ),
);

/// Lists the campaigns in [database], as the local store does.
class _DeviceCampaigns extends FakeCampaignStore {
  _DeviceCampaigns(this.database);

  final MemoryDatabase database;

  @override
  Future<List<CampaignSummary>> listCampaigns() async => [
    for (final row in await database.list('campaigns'))
      CampaignSummary.fromJson(row),
  ];

  @override
  Future<List<CampaignSnapshot>> listSnapshots(String campaignId) async => [];
}

/// Deletes once [_go] completes, so a test can see the page mid-delete
/// (#539).
class _WaitingDeleter extends CampaignDeleter {
  _WaitingDeleter(super.database, this._go);

  final Future<void> _go;

  @override
  Future<void> delete(String campaignId, {bool withoutCopy = false}) async {
    await _go;
    await super.delete(campaignId, withoutCopy: withoutCopy);
  }
}

/// A store that lists [campaigns], none with snapshots.
class _ListedCampaigns extends FakeCampaignStore {
  _ListedCampaigns(this.campaigns);

  final List<CampaignSummary> campaigns;

  @override
  Future<List<CampaignSummary>> listCampaigns() async => campaigns;

  @override
  Future<List<CampaignSnapshot>> listSnapshots(String campaignId) async => [];
}
