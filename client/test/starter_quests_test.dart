// The starter quests (#936, step 2 of #934): the bundled content, starting a
// quest as an ordinary campaign, the first-install check, the chooser screen,
// and the first-run flow after the key is saved. Every test keeps its data in
// memory: no real storage is touched (#389, #391, #392).
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/main.dart';
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/screens/providers_page.dart';
import 'package:azerpg_client/screens/starter_quests_page.dart';
import 'package:azerpg_client/services/app_services.dart';
import 'package:azerpg_client/services/campaigns/campaign_cards.dart'
    show characterCopiesKey;
import 'package:azerpg_client/services/campaigns/campaign_store.dart';
import 'package:azerpg_client/services/engine_campaign.dart';
import 'package:azerpg_client/services/provider_catalog.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/settings/starter_quests_store.dart';
import 'package:azerpg_client/services/srd_rules_loader.dart';
import 'package:azerpg_client/services/starter_quests/starter_quests.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/settle.dart';

/// Serves the bundled files from `client/assets`, as the app's bundle does.
class _FileBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    final bytes = await File(key).readAsBytes();
    return ByteData.sublistView(Uint8List.fromList(bytes));
  }
}

List<StarterQuest> _bundled() => parseStarterQuests(
  File('assets/starter_quests/starter_quests.json').readAsStringSync(),
);

AppServices _services(
  MemoryDatabase database, {
  InMemorySecureKeyStore? keys,
}) => AppServices(
  mode: ProviderMode.direct,
  database: database,
  keyStore: keys ?? InMemorySecureKeyStore(),
  httpClient: MockClient((_) async => http.Response('', 503)),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await ProviderCatalogLoader.shared.load();
    // The bundle caches what it reads: read the quests once with real I/O,
    // outside the fake clock, so the screens find them.
    await rootBundle.loadString(starterQuestsAsset);
  });

  group('the bundled quests', () {
    test('are a D&D adventure and a relationship story', () {
      final quests = _bundled();
      expect(quests.map((q) => q.isAdventure), [isTrue, isFalse]);
      expect(quests.map((q) => q.label), [
        'A D&D adventure',
        'A relationship story',
      ]);
      expect(quests.map((q) => q.id).toSet(), hasLength(2));
    });

    test('each has a fixed hero and one NPC, with their own IDs', () {
      final quests = _bundled();
      final ids = <String>{};
      for (final quest in quests) {
        expect(quest.hero['role'], CharacterRole.user);
        expect(quest.npc['role'], CharacterRole.npc);
        expect(quest.heroName, isNotEmpty);
        expect(quest.npcName, isNotEmpty);
        expect(quest.premise.length, greaterThan(100));
        expect(quest.npc['extensions']['first_mes'], contains('{{user}}'));
        ids
          ..add(quest.hero['id'] as String)
          ..add(quest.npc['id'] as String);
      }
      expect(ids, hasLength(4));
    });

    test(
      'the relationship story starts at Strangers, as a story with no dice',
      () {
        final story = _bundled().last;
        expect(story.campaignType, CampaignType.relationship);
        expect(story.relationshipStart, RelationshipBand.uncertain);
        expect(story.playStyle, PlayStyle.narrative);
        expect(story.heroSheet, isNull);
        final limits = ContentLimits.fromJson(story.contentLimits);
        expect(limits.romance, isTrue);
        expect(limits.explicitMode, isFalse);
      },
    );

    test('every quest character has an adult age on their card', () {
      for (final quest in _bundled()) {
        for (final card in [quest.hero, quest.npc]) {
          final name = '${card['name']}';
          expect(characterAge(card), isNotNull, reason: name);
          expect(characterAge(card), greaterThanOrEqualTo(18), reason: name);
          expect(isMinor(card), isFalse, reason: name);
        }
      }
    });

    test('the D&D hero has a full, valid level 1 sheet', () {
      final quest = _bundled().first;
      final rules = SrdRules.fromJson(
        jsonDecode(File('assets/srd/srd-5.2.1.json').readAsStringSync())
            as Map<String, dynamic>,
      );
      expect(quest.playStyle, PlayStyle.rules);
      expect(quest.campaignType, CampaignType.adventure);
      expect(quest.contentLimits, isNull);

      final sheet = CharacterSheet.validate(quest.heroSheet);
      expect(checkSheet(sheet, rules), isEmpty);

      final card = starterHeroCard(quest, rules);
      final mechanical = MechanicalState.validate(card['mechanical']);
      expect(mechanical.level, 1);
      expect(mechanical.armorClass, 16);
      expect(mechanical.hitPointsMaximum, 12);
      expect(mechanical.hitPointsCurrent, 12);
      expect(mechanical.abilityScores!.json['strength'], 17);
      expect(mechanical.skills, isNotEmpty);
      expect(mechanical.inventory, contains('Chain Mail'));
      expect(card['extensions'][characterSheetKey], isA<Map>());
      expect(card['name'], 'Rurik Stroud');
    });

    test('the narrative hero has no mechanics', () {
      final card = starterHeroCard(_bundled().last, null);
      expect(card['mechanical'], isNull);
      expect(card['name'], 'Jonah Reyes');
    });

    test('a D&D hero cannot be made without the rules', () {
      expect(() => starterHeroCard(_bundled().first, null), throwsStateError);
    });

    test('the asset parses through the bundle loader', () async {
      final quests = await StarterQuestLibrary(bundle: _FileBundle()).load();
      expect(quests, hasLength(2));
    });

    test('a quest with a part missing is refused', () {
      expect(() => parseStarterQuests('{"quests": []}'), throwsFormatException);
      expect(
        () => parseStarterQuests('{"quests": [{"id": "x"}]}'),
        throwsFormatException,
      );
      expect(() => parseStarterQuests('[]'), throwsFormatException);
    });
  });

  group('starting a quest', () {
    late MemoryDatabase database;
    late AppServices services;
    late StarterQuestStarter starter;

    setUp(() {
      database = MemoryDatabase();
      services = _services(database);
      starter = StarterQuestStarter(
        store: services.campaignStore,
        rules: SrdRulesLoader(bundle: _FileBundle()),
      );
    });
    tearDown(() => services.close());

    Map<String, dynamic> campaignRow(String id) =>
        database.tables['campaigns']![id]!;

    test(
      'the adventure becomes a D&D 5e campaign with its two characters',
      () async {
        final quest = _bundled().first;
        final campaign = await starter.start(quest);

        expect(campaign.title, 'The Lantern Road');
        final row = campaignRow(campaign.id);
        expect(row[playStyleKey], PlayStyle.rules);
        expect(row[campaignTypeKey], CampaignType.adventure);
        expect(row[openingGreetingKey], 0);
        expect(row['user_character_id'], quest.hero['id']);
        expect(row['primary_npc_id'], quest.npc['id']);
        expect(row['prompt_settings']['story_tone'], quest.storyTone);

        final saved = database.tables['characters']!;
        expect(saved.keys, {quest.hero['id'], quest.npc['id']});
        expect(saved[quest.hero['id']]!['mechanical']['level'], 1);
        expect(row[characterCopiesKey], hasLength(2));
      },
    );

    test('the relationship story starts at Strangers with romance on and '
        'Explicit mode off', () async {
      final quest = _bundled().last;
      final campaign = await starter.start(quest);

      final row = campaignRow(campaign.id);
      expect(row[playStyleKey], PlayStyle.narrative);
      expect(row[campaignTypeKey], CampaignType.relationship);
      // Strangers stores nothing: it is the default.
      expect(row.containsKey(relationshipStartKey), isFalse);
      final limits = ContentLimits.fromJson(row[contentLimitsKey]);
      expect(limits.romance, isTrue);
      expect(limits.explicitMode, isFalse);
      expect(
        database.tables['characters']![quest.hero['id']]!['mechanical'],
        isNull,
      );
    });

    test('a new Harbour Lights campaign allows Romance', () async {
      final campaign = await starter.start(_bundled().last);

      final row = campaignRow(campaign.id);
      final copies = row[characterCopiesKey] as Map;
      expect(
        romanceProblem([
          for (final id in [row['user_character_id'], row['primary_npc_id']])
            Map<String, dynamic>.from(copies[id] as Map),
        ]),
        isNull,
      );
    });

    test('a started quest is an ordinary campaign in the list', () async {
      final campaign = await starter.start(_bundled().last);
      final listed = await services.campaignStore.listCampaigns();
      expect(listed.map((c) => c.id), [campaign.id]);
    });

    test('starting a quest twice makes two campaigns, not duplicate '
        'characters', () async {
      final quest = _bundled().first;
      final first = await starter.start(quest);
      final second = await starter.start(quest);

      expect(first.id, isNot(second.id));
      expect(database.tables['campaigns'], hasLength(2));
      expect(database.tables['characters'], hasLength(2));
    });
  });

  group('the first-install check', () {
    test('is true with nothing shown and no campaign', () async {
      final services = _services(MemoryDatabase());
      addTearDown(services.close);
      expect(
        await services.starterQuestsShown.isFirstRun(services.campaignStore),
        isTrue,
      );
    });

    test('is false once shown, and the mark survives a restart', () async {
      final database = MemoryDatabase();
      await StarterQuestsStore(database).markShown();
      final services = _services(database);
      addTearDown(services.close);
      expect(
        await services.starterQuestsShown.isFirstRun(services.campaignStore),
        isFalse,
      );
      expect(database.settings[StarterQuestsStore.key], isTrue);
    });

    test(
      'is false when campaigns already exist (an updated install)',
      () async {
        final database = MemoryDatabase();
        final services = _services(database);
        addTearDown(services.close);
        await StarterQuestStarter(
          store: services.campaignStore,
          rules: SrdRulesLoader(bundle: _FileBundle()),
        ).start(_bundled().last);
        expect(
          await services.starterQuestsShown.isFirstRun(services.campaignStore),
          isFalse,
        );
      },
    );

    test('an unreadable setting reads as not shown, and a failed save does '
        'not throw', () async {
      final store = StarterQuestsStore(_BrokenSettings());
      expect(await store.shown, isFalse);
      await store.markShown();
    });
  });

  group('the chooser', () {
    Future<void> pump(
      WidgetTester tester, {
      required Future<CampaignSummary> Function(StarterQuest) start,
      required void Function(CampaignSummary) onStarted,
      required VoidCallback onSkip,
      VoidCallback? onShown,
      Size size = const Size(1280, 800),
      double textScale = 1,
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final quests = _bundled();
      await tester.pumpWidget(
        MaterialApp(
          home: StarterQuestsPage(
            quests: () async => quests,
            start: start,
            onStarted: onStarted,
            onSkip: onSkip,
            onShown: onShown,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    const summary = CampaignSummary(id: 'c1', title: 'The Lantern Road');

    testWidgets('offers a D&D adventure, a relationship story and Skip', (
      tester,
    ) async {
      var shown = 0;
      await pump(
        tester,
        start: (_) async => summary,
        onStarted: (_) {},
        onSkip: () {},
        onShown: () => shown++,
      );

      expect(find.text('A D&D adventure'), findsOneWidget);
      expect(find.text('A relationship story'), findsOneWidget);
      expect(find.text('The Lantern Road'), findsOneWidget);
      expect(find.text('Harbour Lights'), findsOneWidget);
      expect(
        find.text('You play Rurik Stroud. With Sister Odalys Thorne.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('starter-quests-skip')), findsOneWidget);
      // No renaming and no setup: there is nothing to type into.
      expect(find.byType(TextField), findsNothing);
      expect(shown, 1);
    });

    testWidgets('one tap on a quest starts it', (tester) async {
      StarterQuest? started;
      CampaignSummary? opened;
      await pump(
        tester,
        start: (quest) async {
          started = quest;
          return summary;
        },
        onStarted: (campaign) => opened = campaign,
        onSkip: () {},
      );

      await tester.tap(
        find.byKey(const Key('starter-quest-romance-harbour-lights')),
      );
      await tester.pumpAndSettle();

      expect(started?.id, 'romance-harbour-lights');
      expect(opened?.id, 'c1');
    });

    testWidgets('Skip calls back and starts nothing', (tester) async {
      var skipped = false;
      var started = false;
      await pump(
        tester,
        start: (_) async {
          started = true;
          return summary;
        },
        onStarted: (_) {},
        onSkip: () => skipped = true,
      );

      await tester.tap(find.byKey(const Key('starter-quests-skip')));
      await tester.pump();

      expect(skipped, isTrue);
      expect(started, isFalse);
    });

    testWidgets('a quest that fails shows why and can be tried again', (
      tester,
    ) async {
      var calls = 0;
      CampaignSummary? opened;
      await pump(
        tester,
        start: (_) async {
          calls++;
          if (calls == 1) throw const CampaignApiException('Disk is full');
          return summary;
        },
        onStarted: (campaign) => opened = campaign,
        onSkip: () {},
      );

      final dnd = find.byKey(const Key('starter-quest-dnd-lantern-road'));
      await tester.tap(dnd);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('starter-quests-error')), findsOneWidget);
      expect(find.textContaining('Disk is full'), findsOneWidget);
      expect(opened, isNull);

      await tester.tap(dnd);
      await tester.pumpAndSettle();
      expect(opened?.id, 'c1');
      expect(find.byKey(const Key('starter-quests-error')), findsNothing);
    });

    testWidgets('while a quest starts, a second tap and Skip do nothing', (
      tester,
    ) async {
      final gate = Completer<CampaignSummary>();
      var calls = 0;
      var skipped = false;
      await pump(
        tester,
        start: (_) {
          calls++;
          return gate.future;
        },
        onStarted: (_) {},
        onSkip: () => skipped = true,
      );

      await tester.tap(find.byKey(const Key('starter-quest-dnd-lantern-road')));
      await tester.pump();
      await tester.tap(
        find.byKey(const Key('starter-quest-romance-harbour-lights')),
      );
      await tester.tap(find.byKey(const Key('starter-quests-skip')));
      await tester.pump();

      expect(calls, 1);
      expect(skipped, isFalse);
      gate.complete(summary);
      await tester.pumpAndSettle();
    });

    testWidgets('quests that cannot be loaded offer a retry', (tester) async {
      var attempts = 0;
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final quests = _bundled();
      await tester.pumpWidget(
        MaterialApp(
          home: StarterQuestsPage(
            quests: () async {
              attempts++;
              if (attempts == 1) throw const FormatException('gone');
              return quests;
            },
            start: (_) async => summary,
            onStarted: (_) {},
            onSkip: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('starter-quests-load-error')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('starter-quests-skip')), findsOneWidget);

      await tester.tap(find.byKey(const Key('starter-quests-reload')));
      await tester.pumpAndSettle();
      expect(find.text('The Lantern Road'), findsOneWidget);
    });

    testWidgets('works at large text on a narrow screen', (tester) async {
      await pump(
        tester,
        start: (_) async => summary,
        onStarted: (_) {},
        onSkip: () {},
        size: const Size(320, 568),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('starter-quests-skip')), findsOneWidget);
    });

    testWidgets('has a label a screen reader can use for each quest', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pump(
        tester,
        start: (_) async => summary,
        onStarted: (_) {},
        onSkip: () {},
      );
      expect(
        find.bySemanticsLabel(RegExp(r'^A D&D adventure\. The Lantern Road')),
        findsOneWidget,
      );
      semantics.dispose();
    });
  });

  group('the first run', () {
    Future<AppServices> start(
      WidgetTester tester,
      MemoryDatabase database, {
      required bool firstRun,
      InMemorySecureKeyStore? keys,
    }) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final services = _services(database, keys: keys);
      addTearDown(services.close);
      await tester.pumpWidget(
        AzeRpgApp(services: services, showFirstRun: firstRun),
      );
      return services;
    }

    Future<void> settleSlowly(WidgetTester tester) async {
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<void> openGetStarted(WidgetTester tester) async {
      await waitFor(
        tester,
        () => find.byKey(const Key('get-started-story')).evaluate().isNotEmpty,
        reason: 'Get started',
      );
      await settleSlowly(tester);
    }

    bool enabled(WidgetTester tester, String key) =>
        tester.widget<ButtonStyleButton>(find.byKey(Key(key))).enabled;

    Future<void> openQuests(WidgetTester tester) async {
      await openGetStarted(tester);
      await tester.tap(find.byKey(const Key('get-started-quests')));
      await waitFor(
        tester,
        () => find.byType(StarterQuestsPage).evaluate().isNotEmpty,
        reason: 'the starter quests',
      );
      await settleSlowly(tester);
    }

    InMemorySecureKeyStore savedKey() =>
        InMemorySecureKeyStore.withOpenRouterKey('sk-or-test-key-000000');

    testWidgets('a first install opens on Get started, which says the '
        'storyteller comes first and is not marked shown yet', (tester) async {
      final database = MemoryDatabase();
      await start(tester, database, firstRun: true);
      await openGetStarted(tester);

      expect(find.text('Not connected yet'), findsOneWidget);
      expect(find.text('Connect your storyteller first'), findsOneWidget);
      expect(enabled(tester, 'get-started-quests'), isFalse);
      expect(enabled(tester, 'get-started-card'), isFalse);
      expect(enabled(tester, 'get-started-campaign'), isFalse);
      expect(find.byType(ProvidersPage, skipOffstage: false), findsNothing);
      expect(find.byKey(const Key('get-started-memory')), findsOneWidget);
      expect(find.byKey(const Key('memory-model-banner')), findsNothing);
      expect(database.settings.containsKey(StarterQuestsStore.key), isFalse);
    });

    testWidgets('Connect opens the provider step', (tester) async {
      await start(tester, MemoryDatabase(), firstRun: true);
      await openGetStarted(tester);

      await tester.tap(find.byKey(const Key('get-started-connect')));
      await waitFor(
        tester,
        () => find.byType(ProvidersPage).evaluate().isNotEmpty,
        reason: 'the provider step',
      );
    });

    testWidgets('Explore first goes home, which offers Finish setting up, and '
        'the page is remembered', (tester) async {
      final database = MemoryDatabase();
      await start(tester, database, firstRun: true);
      await openGetStarted(tester);

      await tester.tap(find.byKey(const Key('get-started-explore')));
      await waitFor(
        tester,
        () => find.byKey(const Key('home-finish-setup')).evaluate().isNotEmpty,
        reason: 'Finish setting up',
      );
      await settleSlowly(tester);

      expect(find.byKey(const Key('get-started-story')), findsNothing);
      expect(database.settings[StarterQuestsStore.key], isTrue);
      await tester.tap(find.byKey(const Key('home-finish-setup')));
      await openGetStarted(tester);
    });

    testWidgets('with a key saved, the storyteller is connected and a starter '
        'quest is two taps away', (tester) async {
      final database = MemoryDatabase();
      final services = await start(
        tester,
        database,
        firstRun: true,
        keys: savedKey(),
      );
      await openQuests(tester);
      await waitFor(
        tester,
        () => find
            .byKey(const Key('starter-quest-romance-harbour-lights'))
            .evaluate()
            .isNotEmpty,
        reason: 'the quests to load',
      );

      await tester.tap(
        find.byKey(const Key('starter-quest-romance-harbour-lights')),
      );
      await waitFor(
        tester,
        () => find.byType(ConversationPage).evaluate().isNotEmpty,
        reason: 'play to open',
      );
      await settleSlowly(tester);

      final campaigns = await tester.runAsync(
        services.campaignStore.listCampaigns,
      );
      expect(campaigns, hasLength(1));
      expect(campaigns!.single.title, 'Harbour Lights');
      expect(database.settings[StarterQuestsStore.key], isTrue);
    });

    testWidgets('Skip on the quests goes to the home, with no Finish setting '
        'up once connected', (tester) async {
      await start(tester, MemoryDatabase(), firstRun: true, keys: savedKey());
      await openQuests(tester);

      await tester.tap(find.byKey(const Key('starter-quests-skip')));
      await settleSlowly(tester);

      expect(find.byType(StarterQuestsPage), findsNothing);
      expect(find.text('New campaign'), findsOneWidget);
      expect(find.byKey(const Key('home-finish-setup')), findsNothing);
    });

    testWidgets('Tools lists Get started, with the states as they are now', (
      tester,
    ) async {
      final database = MemoryDatabase()
        ..settings[StarterQuestsStore.key] = true;
      await start(tester, database, firstRun: false, keys: savedKey());
      await settleSlowly(tester);

      await tester.tap(find.text('Tools'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Get started'));
      await openGetStarted(tester);

      expect(find.text('Connected'), findsOneWidget);
      expect(enabled(tester, 'get-started-quests'), isTrue);
    });

    testWidgets('not a first run: the home opens with no chooser', (
      tester,
    ) async {
      await start(tester, MemoryDatabase(), firstRun: false);
      await settleSlowly(tester);
      expect(find.byType(StarterQuestsPage), findsNothing);
      expect(find.text('New campaign'), findsOneWidget);
    });

    testWidgets('Tools lists Starter quests, which opens the chooser again', (
      tester,
    ) async {
      final database = MemoryDatabase()
        ..settings[StarterQuestsStore.key] = true;
      final keys = InMemorySecureKeyStore.withOpenRouterKey(
        'sk-or-test-key-000000',
      );
      await start(tester, database, firstRun: false, keys: keys);
      await settleSlowly(tester);

      await tester.tap(find.text('Tools'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Starter quests'));
      await waitFor(
        tester,
        () => find.byType(StarterQuestsPage).evaluate().isNotEmpty,
        reason: 'the starter quests',
      );
      await waitFor(
        tester,
        () => find.text('A relationship story').evaluate().isNotEmpty,
        reason: 'the quests to load',
      );

      expect(find.text('A relationship story'), findsOneWidget);
    });
  });
}

/// A database whose settings can be neither read nor written.
class _BrokenSettings extends MemoryDatabase {
  @override
  Future<T?> getSetting<T>(String key) async => throw StateError('gone');

  @override
  Future<void> putSetting(String key, Object? value) async =>
      throw StateError('full');
}
