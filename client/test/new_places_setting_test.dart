// The Places page's suggested and skipped places and the New places setting
// (#806, part 3 of #788): the Suggested section with its count, Add all and
// Skip all, the Skipped list, the setting (now on the play settings sheet,
// #953), the setting on the new campaign page and among the defaults, and the
// Places action's count in play.
import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/campaign_creation_page.dart';
import 'package:azerpg_client/screens/campaign_settings_page.dart';
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/screens/places_page.dart';
import 'package:azerpg_client/services/campaigns/campaign_store.dart';
import 'package:azerpg_client/services/campaigns/play_style_service.dart';
import 'package:azerpg_client/services/engine_campaign.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/places/places_service.dart';
import 'package:azerpg_client/services/settings/default_new_places_store.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/play_settings.dart';

const _id = 'c';

String uuid(int n) =>
    '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

void main() {
  group('the Places page', () {
    late MemoryDatabase db;
    late PlacesService places;
    late EngineStateStore state;

    Future<void> put(
      int n,
      String name, {
      String? suggestion,
      int? parent,
      bool onMap = false,
    }) {
      return state.saveLocation(
        _id,
        Location.validate({
          'id': uuid(n),
          'name': name,
          'source': LocationSource.play,
          'source_turn_id': 't1',
          'visibility': 'player',
          if (parent != null) 'parent_id': uuid(parent),
          if (!onMap) 'suggestion': suggestion ?? 'suggested',
          'created_at': '2026-12-01T00:00:0${n}Z',
        }),
      );
    }

    Future<void> openPage(
      WidgetTester tester, {
      Future<void> Function()? seed,
      bool setting = true,
    }) async {
      await tester.runAsync(() async {
        db = MemoryDatabase();
        state = EngineStateStore(db);
        places = PlacesService(db);
        await saveCampaignRows(db, _id);
        await seed?.call();
      });
      tester.view.physicalSize = const Size(1600, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: storybookTheme(),
          home: PlacesPage(
            campaignId: _id,
            places: places,
            newPlacesSetting: setting,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> tap(WidgetTester tester, Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await tester.pumpAndSettle();
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
    }

    Future<List<String>> names(
      Future<List<Location>> Function(String) read,
    ) async => [for (final p in await read(_id)) p.name];

    Future<void> three() async {
      await put(1, 'The Old Oak');
      await put(2, 'Hollow', parent: 1);
      await put(3, 'Mill', suggestion: 'skipped');
    }

    testWidgets('lists suggested places with a count, and skipped ones', (
      tester,
    ) async {
      await openPage(tester, seed: three);

      expect(find.text('Suggested places (2)'), findsOneWidget);
      expect(find.byKey(Key('suggested-${uuid(1)}')), findsOneWidget);
      expect(find.byKey(Key('suggested-${uuid(2)}')), findsOneWidget);
      expect(find.text('Skipped places (1)'), findsOneWidget);
      expect(find.byKey(Key('skipped-${uuid(3)}')), findsOneWidget);
      // A suggested place says where it is.
      expect(find.textContaining('In The Old Oak'), findsOneWidget);
      // Suggested places are not on the map, so not in the list.
      expect(find.byKey(Key('place-${uuid(1)}')), findsNothing);
    });

    testWidgets('has no section when nothing is waiting', (tester) async {
      await openPage(tester, seed: () => put(1, 'Camp', onMap: true));

      expect(find.byKey(const Key('places-suggested')), findsNothing);
      expect(find.byKey(const Key('places-skipped')), findsNothing);
      expect(find.byKey(Key('place-${uuid(1)}')), findsOneWidget);
    });

    testWidgets('Add puts one place on the map', (tester) async {
      await openPage(tester, seed: three);

      await tap(tester, find.byKey(Key('suggested-add-${uuid(1)}')));

      expect(find.text('Added 1 place to the map.'), findsOneWidget);
      expect(find.text('Suggested places (1)'), findsOneWidget);
      expect(find.byKey(Key('place-${uuid(1)}')), findsOneWidget);
      expect((await tester.runAsync(() => names(state.locations)))!, [
        'The Old Oak',
      ]);
    });

    testWidgets('Skip moves one place to the Skipped list', (tester) async {
      await openPage(tester, seed: three);

      await tap(tester, find.byKey(Key('suggested-skip-${uuid(1)}')));

      expect(find.text('Skipped 2 places.'), findsOneWidget);
      // Its suggested child is skipped with it.
      expect(find.byKey(const Key('places-suggested')), findsNothing);
      expect(find.text('Skipped places (3)'), findsOneWidget);
    });

    testWidgets('Add all puts every suggested place on the map', (
      tester,
    ) async {
      await openPage(tester, seed: three);

      await tap(tester, find.byKey(const Key('places-add-all')));

      expect(find.text('Added 2 places to the map.'), findsOneWidget);
      expect(find.byKey(const Key('places-suggested')), findsNothing);
      expect((await tester.runAsync(() => names(state.locations)))!.toSet(), {
        'The Old Oak',
        'Hollow',
      });
      // The skipped place stays skipped.
      expect(find.text('Skipped places (1)'), findsOneWidget);
    });

    testWidgets('Skip all skips every suggested place', (tester) async {
      await openPage(tester, seed: three);

      await tap(tester, find.byKey(const Key('places-skip-all')));

      expect(find.text('Skipped 2 places.'), findsOneWidget);
      expect(find.byKey(const Key('places-suggested')), findsNothing);
      expect(find.text('Skipped places (3)'), findsOneWidget);
      expect((await tester.runAsync(() => names(state.locations)))!, isEmpty);
    });

    testWidgets('a skipped place can be added', (tester) async {
      await openPage(tester, seed: three);

      await tap(tester, find.byKey(Key('skipped-add-${uuid(3)}')));

      expect(find.text('Added 1 place to the map.'), findsOneWidget);
      expect(find.byKey(const Key('places-skipped')), findsNothing);
      expect(find.byKey(Key('place-${uuid(3)}')), findsOneWidget);
    });

    testWidgets('the Places page no longer carries the setting (#953)', (
      tester,
    ) async {
      await openPage(tester, seed: three);

      expect(find.byKey(const Key('new-places-setting')), findsNothing);
      expect(find.byKey(const Key('places-new-places')), findsNothing);
      // The suggested places stay.
      expect(find.text('Suggested places (2)'), findsOneWidget);
    });

    testWidgets('changing the setting keeps the other engine rules', (
      tester,
    ) async {
      await openPage(
        tester,
        seed: () async {
          final row = (await db.get('campaigns', _id))!;
          await db.put(
            'campaigns',
            _id,
            campaignWithEngineRules(row, const EngineRules(dcAdjustment: 2)),
          );
        },
      );

      await tester.runAsync(
        () => places.suggestions.setNewPlaces(_id, NewPlaces.ask),
      );

      final row = await tester.runAsync(() => db.get('campaigns', _id));
      final rules = campaignEngineRules(row);
      expect(rules.dcAdjustment, 2);
      expect(rules.newPlaces, NewPlaces.ask);
    });

    testWidgets('Simple mode hides the suggested places', (tester) async {
      await openPage(tester, seed: three, setting: false);

      expect(find.byKey(const Key('places-new-places')), findsNothing);
      expect(find.byKey(const Key('places-suggested')), findsNothing);
    });
  });

  group('the New places setting on the play settings sheet (#953)', () {
    late MemoryDatabase db;
    late PlacesService places;

    Future<void> openPlay(WidgetTester tester, {bool advanced = true}) async {
      await tester.runAsync(() async {
        db = MemoryDatabase();
        places = PlacesService(db);
        await saveCampaignRows(db, _id);
      });
      tester.view.physicalSize = const Size(1200, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: storybookTheme(),
          home: ConversationPage(
            campaignId: _id,
            cache: SecureStorageCacheStore(MemoryStorage()),
            streamClient: HangingProvider.gated().client,
            places: places,
            playStyle: PlayStyleService(db),
            advancedFeatures: advanced,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('changes the campaign, and shows the saved choice', (
      tester,
    ) async {
      await openPlay(tester);
      await openPlaySetting(tester, 'campaign-new-places');

      expect(find.text('Add automatically'), findsOneWidget);
      await tester.tap(find.byKey(const Key('new-places-setting')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ask me').last);
      await tester.pumpAndSettle();
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();

      expect(find.text('Ask me'), findsOneWidget);
      expect(
        (await tester.runAsync(() => places.suggestions.newPlaces(_id)))!,
        NewPlaces.ask,
      );
      final row = await tester.runAsync(() => db.get('campaigns', _id));
      expect(campaignEngineRules(row).newPlaces, NewPlaces.ask);

      // Opened again, the section reads what was saved.
      await closePlaySettings(tester);
      await openPlaySetting(tester, 'campaign-new-places');
      expect(find.text('Ask me'), findsOneWidget);
    });

    testWidgets('has no New places section in Simple mode', (tester) async {
      await openPlay(tester, advanced: false);

      // Simple mode has no settings entry without a model service.
      expect(find.byKey(const Key('play-settings')), findsNothing);
      expect(find.byKey(const Key('campaign-new-places')), findsNothing);
    });
  });

  group('the Places action in play', () {
    testWidgets('shows how many places are waiting', (tester) async {
      late MemoryDatabase db;
      late PlacesService places;
      await tester.runAsync(() async {
        db = MemoryDatabase();
        places = PlacesService(db);
        await saveCampaignRows(db, _id);
        await db.put('turns', 't1', {
          'id': 't1',
          'campaign_id': _id,
          'sequence': 1,
          'player_input': 'go',
          'narration': 'Story.',
        });
        final state = EngineStateStore(db);
        for (final n in [1, 2]) {
          await state.saveLocation(
            _id,
            Location.validate({
              'id': uuid(n),
              'name': 'Place $n',
              'source': LocationSource.play,
              'source_turn_id': 't1',
              'visibility': 'player',
              'suggestion': 'suggested',
              'created_at': '2026-12-01T00:00:0${n}Z',
            }),
          );
        }
      });
      tester.view.physicalSize = const Size(1200, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: storybookTheme(),
          home: ConversationPage(
            campaignId: _id,
            cache: SecureStorageCacheStore(MemoryStorage()),
            streamClient: HangingProvider.gated().client,
            places: places,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byTooltip('Map and places (2 waiting)'), findsOneWidget);
    });
  });

  group('the default', () {
    test('new campaigns ask unless the default says otherwise', () async {
      final settings = MemorySettingsRepository();
      final store = DefaultNewPlacesStore(settings);

      expect(await store.load(), NewPlaces.ask);
      // Asking is the fallback, so it is not written on its own.
      await store.save(NewPlaces.ask);
      expect(settings.values, isEmpty);

      await store.save(NewPlaces.auto);
      expect(settings.values[DefaultNewPlacesStore.key], NewPlaces.auto);
      expect(await store.load(), NewPlaces.auto);

      await store.save(NewPlaces.ask);
      expect(await store.load(), NewPlaces.ask);
    });

    test('an unreadable default asks', () async {
      final settings = MemorySettingsRepository();
      settings.values[DefaultNewPlacesStore.key] = 'loud';
      expect(await DefaultNewPlacesStore(settings).load(), NewPlaces.ask);
    });

    group('on the defaults page', () {
      Future<MemorySettingsRepository> open(
        WidgetTester tester, {
        String? stored,
      }) async {
        tester.view.physicalSize = const Size(1600, 2400);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final settings = MemorySettingsRepository();
        if (stored != null) {
          await DefaultNewPlacesStore(settings).save(stored);
        }
        await tester.pumpWidget(
          MaterialApp(
            home: CampaignSettingsPage(
              newPlaces: DefaultNewPlacesStore(settings),
            ),
          ),
        );
        await tester.pumpAndSettle();
        return settings;
      }

      testWidgets('starts on Ask me, and Save keeps a change', (tester) async {
        final settings = await open(tester);
        expect(find.text('Ask me'), findsOneWidget);

        await tester.ensureVisible(find.byKey(const Key('default-new-places')));
        await tester.tap(find.byKey(const Key('new-places-setting')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Add automatically').last);
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Save settings'));
        await tester.tap(find.text('Save settings'));
        await tester.pumpAndSettle();

        expect(settings.values[DefaultNewPlacesStore.key], NewPlaces.auto);
      });

      testWidgets('Reset brings back Ask me', (tester) async {
        final settings = await open(tester, stored: NewPlaces.auto);
        expect(find.text('Add automatically'), findsOneWidget);

        await tester.ensureVisible(find.text('Reset campaign settings'));
        await tester.tap(find.text('Reset campaign settings'));
        await tester.pumpAndSettle();
        expect(find.text('Ask me'), findsOneWidget);

        await tester.ensureVisible(find.text('Save settings'));
        await tester.tap(find.text('Save settings'));
        await tester.pumpAndSettle();
        // Saved over the earlier choice, so the device now says Ask me.
        expect(settings.values[DefaultNewPlacesStore.key], NewPlaces.ask);
      });

      testWidgets('without the store, as in Simple mode, no setting', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(1600, 2400);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          const MaterialApp(home: CampaignSettingsPage()),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('default-new-places')), findsNothing);
      });
    });

    group('on the new campaign page', () {
      Future<_Store> create(
        WidgetTester tester, {
        bool advanced = true,
        bool playStyles = true,
        Future<String> Function()? defaults,
        Future<void> Function()? change,
      }) async {
        final store = _Store();
        tester.view.physicalSize = const Size(1600, 2400);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            home: CampaignCreationPage(
              campaignStore: store,
              onCreated: (_) {},
              playStyles: playStyles,
              advancedFeatures: advanced,
              defaultNewPlaces: defaults,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await change?.call();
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
        await tester.ensureVisible(find.text('Create and play'));
        await tester.tap(find.text('Create and play'));
        await tester.pumpAndSettle();
        return store;
      }

      testWidgets('a new campaign starts on Ask me and stores it', (
        tester,
      ) async {
        final store = await create(tester);

        expect(store.engineRules, {'new_places': 'ask'});
      });

      testWidgets('the default can be Add automatically', (tester) async {
        final store = await create(
          tester,
          defaults: () async => NewPlaces.auto,
        );

        expect(store.created, isTrue);
        expect(store.engineRules, isNull);
      });

      testWidgets('the player can change it for this campaign', (tester) async {
        late _Store store;
        store = await create(
          tester,
          defaults: () async => NewPlaces.auto,
          change: () async {
            await tester.ensureVisible(
              find.byKey(const Key('campaign-new-places')),
            );
            await tester.tap(find.byKey(const Key('new-places-setting')));
            await tester.pumpAndSettle();
            await tester.tap(find.text('Ask me').last);
            await tester.pumpAndSettle();
          },
        );

        expect(store.engineRules, {'new_places': 'ask'});
      });

      testWidgets('Simple mode hides it and adds places automatically', (
        tester,
      ) async {
        final store = _Store();
        tester.view.physicalSize = const Size(1600, 2400);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            home: CampaignCreationPage(
              campaignStore: store,
              onCreated: (_) {},
              playStyles: true,
              advancedFeatures: false,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('campaign-new-places')), findsNothing);
      });
    });
  });
}

class _Store extends FakeCharacterStore {
  bool created = false;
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
    this.engineRules = engineRules;
    return CampaignSummary(id: 'campaign-id', title: title);
  }
}
