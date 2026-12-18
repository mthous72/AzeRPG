// Renaming campaigns, and the Continue list sorted by last played (#547).
import 'package:azerpg_client/screens/resume_campaign_page.dart';
import 'package:azerpg_client/services/campaigns/campaign_cards.dart';
import 'package:azerpg_client/services/campaigns/campaign_deleter.dart';
import 'package:azerpg_client/services/campaigns/campaign_model_settings_service.dart';
import 'package:azerpg_client/services/campaigns/campaign_store.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/campaigns/play_style_service.dart';
import 'package:azerpg_client/services/engine_campaign.dart'
    show additionalNpcIdsKey;
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/campaign_row_menu.dart';

import 'package:material_ui/material_ui.dart';

import 'campaign_portability_test.dart' show character, seedCampaign, turn;
import 'support/app_storage.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';

/// A clock that moves on an hour each time it is read.
DateTime Function() _hourly() {
  var now = DateTime.utc(2026, 12, 1);
  return () => now = now.add(const Duration(hours: 1));
}

List<String> _titles(List<CampaignSummary> campaigns) => [
  for (final c in campaigns) c.title,
];

void main() {
  group('CampaignSummary', () {
    test('reads a list cached before #547', () {
      final summary = CampaignSummary.fromJson({'id': 'c1', 'title': 'Old'});

      expect(summary.lastPlayed, isNull);
      expect(summary.turnCount, isNull);
      expect(summary.cast, isEmpty);
      expect(summary.toJson(), {'id': 'c1', 'title': 'Old'});
    });

    test('keeps last played, turn count and cast through JSON', () {
      final summary = CampaignSummary(
        id: 'c1',
        title: 'Marsh Lights',
        lastPlayed: DateTime.utc(2026, 12, 3, 9),
        turnCount: 4,
        cast: const ['Mara', 'Oren'],
      );

      final read = CampaignSummary.fromJson(summary.toJson());

      expect(read.lastPlayed, DateTime.utc(2026, 12, 3, 9));
      expect(read.turnCount, 4);
      expect(read.cast, ['Mara', 'Oren']);
    });
  });

  group('listing (memory database)', () {
    late MemoryDatabase db;
    late LocalCampaignStore store;

    setUp(() {
      db = MemoryDatabase()..clock = _hourly();
      store = LocalCampaignStore.fromDatabase(db);
    });

    test('puts the campaign whose latest turn is newest first', () async {
      await seedCampaign(db, 'a', title: 'Alpha');
      await seedCampaign(db, 'b', title: 'Bravo');
      expect(_titles(await store.listCampaigns()), ['Bravo', 'Alpha']);

      await db.put('turns', 'a-t3', turn('a', 3));

      expect(_titles(await store.listCampaigns()), ['Alpha', 'Bravo']);
    });

    test('a campaign with no turns uses its own save time', () async {
      await seedCampaign(db, 'a', title: 'Alpha');
      await seedCampaign(db, 'new', title: 'Fresh', turns: 0);

      final campaigns = await store.listCampaigns();

      expect(_titles(campaigns), ['Fresh', 'Alpha']);
      expect(campaigns.first.turnCount, 0);
      expect(
        campaigns.first.lastPlayed,
        db.updatedAt['campaigns']!['new']!.toUtc(),
      );
    });

    test(
      'changing the model or play style does not reorder the list',
      () async {
        await seedCampaign(db, 'a', title: 'Alpha');
        await seedCampaign(db, 'b', title: 'Bravo');
        expect(_titles(await store.listCampaigns()), ['Bravo', 'Alpha']);

        await PlayStyleService(db).set('a', 'narrative');
        await CampaignModelSettingsService(db)
            .set('a', const CampaignModelSettings(model: 'some/model'));
        await store.renameCampaign('a', 'Alpha Renamed');

        expect(_titles(await store.listCampaigns()), [
          'Bravo',
          'Alpha Renamed',
        ]);
      },
    );

    test('each campaign has its turn count and cast', () async {
      await seedCampaign(db, 'a', title: 'Alpha', turns: 3);
      await db.put('characters', 'extra', character('extra', 'npc', 'Wren'));
      final row = (await db.get('campaigns', 'a'))!;
      await db.put('campaigns', 'a', {
        ...row,
        additionalNpcIdsKey: ['extra', 'gone'],
        // The campaign's own copy of a character names it (#515).
        characterCopiesKey: {
          'a-npc': {...character('a-npc', 'npc', 'Oren the Elder')},
        },
      });

      final summary = (await store.listCampaigns()).single;

      expect(summary.turnCount, 3);
      expect(summary.cast, ['Mara', 'Oren the Elder', 'Wren']);
      expect(summary.lastPlayed, isNotNull);
    });

    test('reads each table once, whatever the number of campaigns', () async {
      for (var i = 0; i < 5; i++) {
        await seedCampaign(db, 'c$i', title: 'Campaign $i');
      }
      final counting = _CountingDatabase(db);

      final campaigns = await LocalCampaignStore.fromDatabase(counting)
          .listCampaigns();

      expect(campaigns, hasLength(5));
      expect(counting.calls, {
        'list:campaigns': 1,
        'list:characters': 1,
        'campaignActivity': 1,
      });
    });
  });

  group('rename (memory database)', () {
    late MemoryDatabase db;
    late LocalCampaignStore store;

    setUp(() async {
      db = MemoryDatabase()..clock = _hourly();
      store = LocalCampaignStore.fromDatabase(db);
      await seedCampaign(db, 'c1', turns: 3);
    });

    test('saves the trimmed title and keeps the rest of the row', () async {
      await store.renameCampaign('c1', '  Night Lights  ');

      final row = (await db.get('campaigns', 'c1'))!;
      expect(row['title'], 'Night Lights');
      expect(row['premise'], 'Lights over the marsh.');
      expect(row['prompt_settings'], {'tone': 'eerie'});
    });

    test('refuses a blank title and leaves the campaign as it was', () async {
      await expectLater(
        store.renameCampaign('c1', '   '),
        throwsA(isA<CampaignApiException>()),
      );
      expect((await db.get('campaigns', 'c1'))!['title'], 'Marsh Lights');
    });

    test('refuses a campaign that is not stored', () async {
      await expectLater(
        store.renameCampaign('missing', 'Anything'),
        throwsA(isA<CampaignApiException>()),
      );
      expect(await db.get('campaigns', 'missing'), isNull);
    });

    test('allows a title another campaign has', () async {
      await seedCampaign(db, 'c2', title: 'Other');
      await store.renameCampaign('c2', 'Marsh Lights');

      expect(_titles(await store.listCampaigns()), [
        'Marsh Lights',
        'Marsh Lights',
      ]);
    });

    test('keeps the new title through an export and import', () async {
      await store.renameCampaign('c1', 'Night Lights');
      final bytes = await CampaignPorter(db).export(['c1']);

      final other = MemoryDatabase();
      final porter = CampaignPorter(other);
      await porter.apply(await porter.plan(CampaignBundle.decode(bytes)));

      final imported = await LocalCampaignStore.fromDatabase(other)
          .listCampaigns();
      expect(_titles(imported), ['Night Lights']);
      expect(imported.single.turnCount, 3);
    });

    test('keeps the new title after a snapshot restore', () async {
      await store.renameCampaign('c1', 'Night Lights');

      await store.restoreSnapshot(
        campaignId: 'c1',
        snapshotId: 'snapshot-c1-t1',
      );

      final campaigns = await store.listCampaigns();
      expect(_titles(campaigns), ['Night Lights']);
      expect(campaigns.single.turnCount, 1);
    });

    test('a campaign copy store passes rename on', () async {
      final copies = CampaignCopyStore(store, CampaignCards(db), 'c1', 'c1-pc');

      await copies.renameCampaign('c1', 'Via Copy');

      expect((await db.get('campaigns', 'c1'))!['title'], 'Via Copy');
    });
  });

  group('local database', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    useIsolatedAppStorage(perTest: true, prefix: 'azerpg-rename');

    test('a renamed campaign keeps its title after a restart', () async {
      final first = await LocalDatabase.open();
      await seedCampaign(first, 'c1');
      await LocalCampaignStore.fromDatabase(first)
          .renameCampaign('c1', 'Night Lights');
      await first.close();

      final reopened = await LocalDatabase.open();
      final campaigns = await LocalCampaignStore.fromDatabase(reopened)
          .listCampaigns();

      expect(_titles(campaigns), ['Night Lights']);
    });

    test('last played is the latest turn, grouped per campaign', () async {
      final database = await LocalDatabase.open();
      final store = LocalCampaignStore.fromDatabase(database);
      await seedCampaign(database, 'a', title: 'Alpha', turns: 2);
      await seedCampaign(database, 'b', title: 'Bravo', turns: 1);
      await seedCampaign(database, 'empty', title: 'Empty', turns: 0);
      // Save times have microsecond precision; a pause keeps them apart.
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await database.put('turns', 'a-t3', turn('a', 3));

      final activity = await database.campaignActivity();
      expect(activity['a']!.turnCount, 3);
      expect(activity['b']!.turnCount, 1);
      expect(activity['empty']!.turnCount, 0);
      expect(_titles(await store.listCampaigns()).first, 'Alpha');

      await Future<void>.delayed(const Duration(milliseconds: 5));
      await PlayStyleService(database).set('b', 'narrative');
      await CampaignModelSettingsService(database)
          .set('b', const CampaignModelSettings(model: 'some/model'));

      expect(_titles(await store.listCampaigns()).first, 'Alpha');
    });
  });

  group('row details', () {
    final now = DateTime(2026, 12, 12, 18);

    test('last played reads as a relative day, then a date', () {
      expect(lastPlayedText(DateTime(2026, 12, 12, 0, 5), now), 'today');
      expect(lastPlayedText(DateTime(2026, 12, 11, 23, 59), now), 'yesterday');
      expect(lastPlayedText(DateTime(2026, 12, 9, 12), now), '3 days ago');
      expect(lastPlayedText(DateTime(2026, 12, 6, 12), now), '6 days ago');
      expect(lastPlayedText(DateTime(2026, 12, 5, 12), now), 'on 5 Dec 2026');
      expect(
        lastPlayedText(DateTime(2026, 12, 13, 1), now),
        'today',
        reason: 'a clock that ran ahead',
      );
    });

    test('joins last played, turns and cast, leaving out what is unknown', () {
      expect(
        campaignDetails(
          CampaignSummary(
            id: 'c1',
            title: 'T',
            lastPlayed: DateTime(2026, 12, 9, 12),
            turnCount: 12,
            cast: const ['Mara', 'Oren'],
          ),
          now,
        ),
        'Last played 3 days ago · 12 turns · Mara, Oren',
      );
      expect(
        campaignDetails(
          const CampaignSummary(id: 'c1', title: 'T', turnCount: 1),
          now,
        ),
        '1 turn',
      );
      expect(
        campaignDetails(const CampaignSummary(id: 'c1', title: 'T'), now),
        isNull,
      );
    });

    test('names the play style only when asked (#668)', () {
      const rules = CampaignSummary(
        id: 'c1',
        title: 'T',
        turnCount: 2,
        cast: ['Mara'],
        playStyle: 'rules',
      );
      const story = CampaignSummary(
        id: 'c1',
        title: 'T',
        playStyle: 'narrative',
      );
      expect(
        campaignDetails(rules, now, playStyle: true),
        '2 turns · D&D 5e · Mara',
      );
      expect(campaignDetails(story, now, playStyle: true), 'Story (no dice)');
      expect(campaignDetails(rules, now), '2 turns · Mara');
      expect(campaignDetails(story, now), isNull);
    });
  });

  group('Resume campaign page', () {
    late MemoryDatabase db;

    setUp(() async {
      db = MemoryDatabase()..clock = _hourly();
      await seedCampaign(db, 'a', title: 'Alpha', turns: 2);
      await seedCampaign(db, 'b', title: 'Bravo', turns: 1);
    });

    Future<void> open(
      WidgetTester tester, {
      bool advanced = true,
      CampaignDeleter? deleter,
    }) async {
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
              advancedFeatures: advanced,
            ),
            deleter: deleter,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    double top(WidgetTester tester, String title) =>
        tester.getTopLeft(find.text(title)).dy;

    testWidgets('lists the campaign played last first, with its details', (
      tester,
    ) async {
      await open(tester);

      expect(top(tester, 'Bravo'), lessThan(top(tester, 'Alpha')));
      final details = tester
          .widget<Text>(find.byKey(const Key('campaign-details-a')))
          .data!;
      expect(details, contains('Last played '));
      expect(details, contains('2 turns'));
      expect(details, contains('Mara, Oren'));
      expect(
        details,
        contains('D&D 5e'),
        reason: 'a row with no play style plays D&D 5e (#668)',
      );
    });

    testWidgets('shows the play style only with Advanced features (#668)', (
      tester,
    ) async {
      await db.put('campaigns', 'b', {
        ...(await db.get('campaigns', 'b'))!,
        'play_style': 'narrative',
      });
      await open(tester);
      String details(String id) =>
          tester.widget<Text>(find.byKey(Key('campaign-details-$id'))).data!;
      expect(details('b'), contains('Story (no dice)'));

      await open(tester, advanced: false);
      expect(details('a'), isNot(contains('D&D 5e')));
      expect(details('b'), isNot(contains('Story (no dice)')));
    });

    for (final advanced in [false, true]) {
      testWidgets(
        'renames a campaign in ${advanced ? 'Advanced' : 'simple'} mode',
        (tester) async {
          await open(tester, advanced: advanced);

          await tapRowAction(tester, 'Alpha', 'Rename');
          await tester.pumpAndSettle();
          expect(
            find.textContaining('The story model sees the title'),
            findsOneWidget,
          );
          await tester.enterText(
            find.byKey(const Key('rename-title')),
            '  Night Lights ',
          );
          await tester.tap(find.byKey(const Key('rename-save')));
          await tester.pumpAndSettle();

          expect(find.text('Night Lights'), findsOneWidget);
          expect(find.text('Alpha'), findsNothing);
          expect((await db.get('campaigns', 'a'))!['title'], 'Night Lights');
        },
      );
    }

    testWidgets('a blank title cannot be saved', (tester) async {
      await open(tester, advanced: false);

      await tapRowAction(tester, 'Alpha', 'Rename');
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('rename-title')), '   ');
      await tester.pump();

      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('rename-save')))
            .onPressed,
        isNull,
      );
      expect(find.text('Enter a title.'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect((await db.get('campaigns', 'a'))!['title'], 'Alpha');
    });
  });
}

/// Counts the reads [listCampaigns] makes, by method and table.
class _CountingDatabase implements LocalDatabaseApi {
  _CountingDatabase(this.inner);

  final LocalDatabaseApi inner;
  final calls = <String, int>{};

  void _count(String key) => calls[key] = (calls[key] ?? 0) + 1;

  @override
  Future<List<Map<String, dynamic>>> list(String table) {
    _count('list:$table');
    return inner.list(table);
  }

  @override
  Future<Map<String, dynamic>?> get(String table, String id) {
    _count('get:$table');
    return inner.get(table, id);
  }

  @override
  Future<List<Map<String, dynamic>>> listCampaignItems(
    String table,
    String campaignId,
  ) {
    _count('listCampaignItems:$table');
    return inner.listCampaignItems(table, campaignId);
  }

  @override
  Future<Map<String, CampaignActivity>> campaignActivity() {
    _count('campaignActivity');
    return inner.campaignActivity();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}
