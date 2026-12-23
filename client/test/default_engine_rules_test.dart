// Default engine rules (#683): the defaults page sets the engine rules new
// D&D 5e campaigns start with, beside the default house rules, with
// Advanced features on. A campaign keeps its own copy, so changing the
// default changes no campaign already made. The 5e rules are never written
// as a default, Story (no dice) campaigns have none, and a backup carries
// the default like the default house rules.
import 'dart:async';
import 'dart:typed_data';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/campaign_creation_page.dart';
import 'package:azerpg_client/screens/campaign_settings_page.dart';
import 'package:azerpg_client/screens/widgets/engine_rules_editor.dart';
import 'package:azerpg_client/services/campaigns/campaign_store.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/engine_campaign.dart';
import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:azerpg_client/services/settings/default_engine_rules_store.dart';
import 'package:azerpg_client/services/settings/default_house_rules_store.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';
import 'support/memory_database.dart';

const harder = EngineRules(dcAdjustment: 2);
const noArmor = EngineRules(armorStealthDisadvantage: false);
const discardTitle = 'Discard unsaved changes?';

void useTallView(WidgetTester tester) {
  tester.view.physicalSize = const Size(1600, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Pumps a first route whose Open button pushes [page], and opens it, so
/// Back can be tried.
Future<void> openOver(WidgetTester tester, Widget page) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                Navigator.of(context)
                    .push(MaterialPageRoute<void>(builder: (_) => page)),
            child: const Text('Open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

/// Opens the Engine rules section of the page shown, by its [key].
Future<void> openSection(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(Key(key)));
  await tester.tap(
    find.descendant(
      of: find.byKey(Key(key)),
      matching: find.text('Engine rules'),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> chooseDc(WidgetTester tester, int adjustment) async {
  await tester.ensureVisible(find.byKey(const Key('engine-rule-dc')));
  await tester.tap(find.byKey(const Key('engine-rule-dc')));
  await tester.pumpAndSettle();
  await tester.tap(find.text(EngineRulesEditor.dcLabel(adjustment)).last);
  await tester.pumpAndSettle();
}

void main() {
  group('the store', () {
    test('a standard default changes nothing and is not written', () async {
      final settings = MemorySettingsRepository();
      final defaults = DefaultEngineRulesStore(settings);

      await defaults.save(EngineRules.standard);
      expect(settings.values, isEmpty);
      expect(await defaults.load(), EngineRules.standard);
    });

    test('keeps only what differs, and reads back', () async {
      final settings = MemorySettingsRepository();
      final defaults = DefaultEngineRulesStore(settings);

      await defaults.save(harder);
      expect(DefaultEngineRulesStore.key, 'default_engine_rules');
      expect(settings.values[DefaultEngineRulesStore.key], {
        'dc_adjustment': 2,
      });
      expect(await defaults.load(), harder);

      // Back to the 5e rules: stored as nothing changed.
      await defaults.save(EngineRules.standard);
      expect(settings.values[DefaultEngineRulesStore.key], isEmpty);
      expect(await defaults.load(), EngineRules.standard);
    });

    test('an unreadable default is the 5e rules', () async {
      final settings = MemorySettingsRepository();
      settings.values[DefaultEngineRulesStore.key] = 'loud';
      expect(
        await DefaultEngineRulesStore(settings).load(),
        EngineRules.standard,
      );
    });

    test('changing the default leaves existing campaigns unchanged', () async {
      final settings = MemorySettingsRepository();
      final defaults = DefaultEngineRulesStore(settings);
      final campaigns = MemoryCampaignRepository();
      final store = LocalCampaignStore(
        campaigns: campaigns,
        settings: settings,
      );
      await defaults.save(harder);

      await store.createCampaign(
        title: 'Ash Coast',
        premise: '',
        userCharacterId: 'u',
        primaryNpcId: 'n',
        engineRules: (await defaults.load()).toJson(),
      );
      await defaults.save(noArmor);
      await defaults.save(EngineRules.standard);

      expect(campaignEngineRules(campaigns.saved.single), harder);
      expect(await defaults.load(), EngineRules.standard);
    });
  });

  group('the new campaign page', () {
    Future<_RulesStore> openCreation(
      WidgetTester tester, {
      Future<EngineRules> Function()? defaults,
      bool advancedFeatures = true,
    }) async {
      final store = _RulesStore();
      useTallView(tester);
      await openOver(
        tester,
        CampaignCreationPage(
          campaignStore: store,
          onCreated: (_) {},
          playStyles: true,
          advancedFeatures: advancedFeatures,
          defaultEngineRules: defaults,
          // These tests are about the 5e rules, not New places.
          defaultNewPlaces: () async => NewPlaces.auto,
        ),
      );
      return store;
    }

    Future<void> create(WidgetTester tester, {bool chooseRules = false}) async {
      await tester.enterText(
        find.widgetWithText(TextField, 'Campaign title'),
        'Ash Coast',
      );
      for (final name in ['Ari', 'Edrin']) {
        final button = find.text('Set up').first;
        await tester.ensureVisible(button);
        await tester.tap(button);
        await tester.pumpAndSettle();
        await tester.enterText(find.widgetWithText(TextField, 'Name'), name);
        await tester.ensureVisible(find.text('Attach character'));
        await tester.tap(find.text('Attach character'));
        await tester.pumpAndSettle();
      }
      // Two characters make a relationship, Story (no dice), by default.
      if (chooseRules) {
        await tester.ensureVisible(find.text('D&D 5e'));
        await tester.tap(find.text('D&D 5e'));
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(find.text('Create and play'));
      await tester.tap(find.text('Create and play'));
      await tester.pumpAndSettle();
    }

    testWidgets('a default of DC +2 starts a new D&D 5e campaign at DC +2', (
      tester,
    ) async {
      final store = await openCreation(tester, defaults: () async => harder);

      expect(find.text('Your default'), findsOneWidget);
      await create(tester, chooseRules: true);
      expect(store.created, isTrue);
      expect(store.engineRules, harder.toJson());
    });

    testWidgets('the default alone is not an unsaved change', (tester) async {
      await openCreation(tester, defaults: () async => harder);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text(discardTitle), findsNothing);
      expect(find.byType(CampaignCreationPage), findsNothing);
    });

    testWidgets('the player can change them, and the campaign keeps its copy', (
      tester,
    ) async {
      final store = await openCreation(tester, defaults: () async => harder);
      await openSection(tester, 'engine-rules-section');
      await chooseDc(tester, 0);
      expect(find.text('The 5e rules as written'), findsOneWidget);

      // Now a change from how the page opened.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text(discardTitle), findsOneWidget);
      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();

      await create(tester);
      expect(store.created, isTrue);
      expect(store.engineRules, isNull);
    });

    testWidgets('a default read late does not replace the player\'s change', (
      tester,
    ) async {
      final load = Completer<EngineRules>();
      final store = await openCreation(tester, defaults: () => load.future);
      await openSection(tester, 'engine-rules-section');
      await tester.ensureVisible(find.byKey(const Key('engine-rule-armor')));
      await tester.tap(find.byKey(const Key('engine-rule-armor')));
      await tester.pumpAndSettle();

      load.complete(harder);
      await tester.pumpAndSettle();
      await create(tester);
      expect(store.engineRules, noArmor.toJson());
    });

    testWidgets('a Story (no dice) campaign is not affected', (tester) async {
      final store = await openCreation(tester, defaults: () async => harder);
      await tester.tap(find.text('Story (no dice)'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('engine-rules-section')), findsNothing);

      await create(tester);
      expect(store.created, isTrue);
      expect(store.playStyle, 'narrative');
      expect(store.engineRules, isNull);
    });

    testWidgets('with Advanced features off the default is not read', (
      tester,
    ) async {
      var read = false;
      await openCreation(
        tester,
        advancedFeatures: false,
        defaults: () async {
          read = true;
          return harder;
        },
      );
      expect(read, isFalse);
    });

    testWidgets('a default that cannot be read starts from the 5e rules', (
      tester,
    ) async {
      final store = await openCreation(
        tester,
        defaults: () async => throw StateError('unreadable'),
      );
      expect(find.text('The 5e rules as written'), findsOneWidget);
      await create(tester);
      expect(store.engineRules, isNull);
    });
  });

  group('the defaults page', () {
    Future<MemorySettingsRepository> openDefaults(
      WidgetTester tester, {
      EngineRules stored = EngineRules.standard,
    }) async {
      useTallView(tester);
      final settings = MemorySettingsRepository();
      await DefaultEngineRulesStore(settings).save(stored);
      await openOver(
        tester,
        CampaignSettingsPage(engineRules: DefaultEngineRulesStore(settings)),
      );
      return settings;
    }

    Future<void> tapSave(WidgetTester tester) async {
      await tester.ensureVisible(find.text('Save settings'));
      await tester.tap(find.text('Save settings'));
      await tester.pumpAndSettle();
    }

    testWidgets('the section is under the House rules box, closed at first', (
      tester,
    ) async {
      useTallView(tester);
      final settings = MemorySettingsRepository();
      await tester.pumpWidget(
        MaterialApp(
          home: CampaignSettingsPage(
            houseRules: DefaultHouseRulesStore(settings),
            engineRules: DefaultEngineRulesStore(settings),
          ),
        ),
      );
      await tester.pumpAndSettle();

      const section = Key('default-engine-rules-section');
      expect(
        tester.getTopLeft(find.byKey(section)).dy,
        greaterThan(tester.getTopLeft(find.byKey(const Key('house-rules'))).dy),
      );
      expect(find.byKey(const Key('engine-rules')), findsNothing);
    });

    testWidgets('Save keeps a change, and it counts as unsaved until then', (
      tester,
    ) async {
      final settings = await openDefaults(tester);
      await openSection(tester, 'default-engine-rules-section');
      await chooseDc(tester, 2);
      expect(settings.values, isEmpty);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text(discardTitle), findsOneWidget);
      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();

      await tapSave(tester);
      expect(settings.values[DefaultEngineRulesStore.key], {
        'dc_adjustment': 2,
      });
      expect(await DefaultEngineRulesStore(settings).load(), harder);

      // Saved: Back leaves without asking.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text(discardTitle), findsNothing);
      expect(find.byType(CampaignSettingsPage), findsNothing);
    });

    testWidgets('a saved default loads, and untouched leaves without asking', (
      tester,
    ) async {
      await openDefaults(tester, stored: harder);
      expect(find.text('Changed. For new D&D 5e campaigns.'), findsOneWidget);
      await openSection(tester, 'default-engine-rules-section');
      expect(find.text(EngineRulesEditor.dcLabel(2)), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text(discardTitle), findsNothing);
      expect(find.byType(CampaignSettingsPage), findsNothing);
    });

    testWidgets('Reset brings back the 5e rules, and Save keeps them', (
      tester,
    ) async {
      final settings = await openDefaults(tester, stored: harder);

      await tester.ensureVisible(find.text('Reset campaign settings'));
      await tester.tap(find.text('Reset campaign settings'));
      await tester.pumpAndSettle();
      expect(
        find.text('The 5e rules as written. For new D&D 5e campaigns.'),
        findsOneWidget,
      );

      await tapSave(tester);
      expect(
        await DefaultEngineRulesStore(settings).load(),
        EngineRules.standard,
      );
    });

    testWidgets('a standard default is not written by Save', (tester) async {
      final settings = await openDefaults(tester);
      await tapSave(tester);
      expect(settings.values, isEmpty);
    });

    testWidgets(
      'without the store, as with Advanced features off, no section',
      (tester) async {
        useTallView(tester);
        await tester.pumpWidget(
          MaterialApp(
            home: CampaignSettingsPage(
              defaults: DefaultPromptSettingsStore(MemorySettingsRepository()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('default-engine-rules-section')),
          findsNothing,
        );
      },
    );

    testWidgets('fits a phone at large text', (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final settings = MemorySettingsRepository();
      await tester.pumpWidget(
        MaterialApp(
          theme: storybookTheme(),
          home: CampaignSettingsPage(
            houseRules: DefaultHouseRulesStore(settings),
            engineRules: DefaultEngineRulesStore(settings),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // One page, which scrolls to the section.
      await tester.scrollUntilVisible(
        find.byKey(const Key('default-engine-rules-section')),
        200,
        maxScrolls: 200,
        scrollable: find
            .descendant(
              of: find.byKey(const Key('open-book-page-0')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await openSection(tester, 'default-engine-rules-section');
      await tester.ensureVisible(find.byKey(const Key('engine-rule-dc')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('engine-rule-dc')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('a backup', () {
    Future<void> restore(MemoryDatabase device, Uint8List bytes) async {
      final porter = CampaignPorter(device);
      await porter.apply(await porter.plan(CampaignBundle.decode(bytes)));
    }

    test('carries the default, restored where the device has none', () async {
      final phone = MemoryDatabase();
      phone.settings[DefaultEngineRulesStore.key] = harder.toJson();
      final bytes = (await CampaignPorter(phone).backupFile()).bytes;

      final laptop = MemoryDatabase();
      await restore(laptop, bytes);
      expect(laptop.settings[DefaultEngineRulesStore.key], {
        'dc_adjustment': 2,
      });

      // A device with a default of its own keeps it.
      final tablet = MemoryDatabase()
        ..settings[DefaultEngineRulesStore.key] = noArmor.toJson();
      await restore(tablet, bytes);
      expect(tablet.settings[DefaultEngineRulesStore.key], noArmor.toJson());
    });

    test('of a device with no default holds none', () async {
      final bytes = (await CampaignPorter(MemoryDatabase()).backupFile()).bytes;
      final laptop = MemoryDatabase();
      await restore(laptop, bytes);
      expect(laptop.settings, isNot(contains(DefaultEngineRulesStore.key)));
    });

    test('reads the default only as a map', () {
      expect(
        CampaignBundle.backupSettings,
        contains(DefaultEngineRulesStore.key),
      );
      expect(
        CampaignBundle.readsSetting(
          DefaultEngineRulesStore.key,
          <String, dynamic>{'dc_adjustment': 2},
        ),
        isTrue,
      );
      expect(
        CampaignBundle.readsSetting(DefaultEngineRulesStore.key, 'loud'),
        isFalse,
      );
    });
  });
}

/// Saves the characters set up, and records the play style and engine
/// rules the campaign is created with.
class _RulesStore extends FakeCharacterStore {
  bool created = false;
  String? playStyle;
  Map<String, dynamic>? engineRules;

  @override
  Future<SavedCharacter> saveCharacter({
    required Map<String, dynamic> character,
    required String expectedRole,
  }) async => SavedCharacter({
    ...character,
    'id': expectedRole == 'user' ? 'player-id' : 'npc-id',
  });

  @override
  Future<CampaignSummary> createCampaign({
    required String title,
    required String premise,
    required String userCharacterId,
    String? primaryNpcId,
    List<String> additionalNpcIds = const [],
    String playStyle = 'rules',
    String campaignType = 'adventure',
    Map<String, dynamic>? contentLimits,
    int? openingGreeting,
    int? openingUserGreeting,
    String houseRules = '',
    Map<String, dynamic>? engineRules,
    String relationshipStart = 'uncertain',
    String storyTone = '',
    String worldRules = '',
    Map<String, Map<String, dynamic>> characterCopies = const {},
  }) async {
    created = true;
    this.playStyle = playStyle;
    this.engineRules = engineRules;
    return CampaignSummary(id: 'campaign-id', title: title);
  }
}
